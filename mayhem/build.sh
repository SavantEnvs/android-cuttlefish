#!/usr/bin/env bash
#
# mayhem/build.sh — android-cuttlefish fuzz harnesses + upstream unit tests.
#
# Upstream builds base/cvd with Bazel (bzlmod, hermetic LLVM, ~everything fetched from the
# network), which cannot run air-gapped. The harnessed parsers (cpio, legacy LZ4, GPX/KML,
# gflags --helpxml, semantic versions, kernel module signature trailers, key=value files, build strings, AVB footers/vbmeta, the modem simulator's SMS PDU codec and AT command tokenizer) only need abseil, fmt, tl-expected, libbase headers, libavb, libxml2, lz4 and libcurl, so this script compiles
# exactly those upstream sources with the base clang: once with $SANITIZER_FLAGS $DEBUG_FLAGS into
# the fuzz library, once with normal flags into the test library that links upstream's own gtest
# files. Dependencies: /opt/toolchains/deps (abseil, fmt, tl-expected) and apt (libxml2, lz4, gtest).
set -euo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH

: "${SANITIZER_FLAGS=-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer}"
: "${DEBUG_FLAGS:=-g -gdwarf-3}"
: "${CC:=clang}" ; : "${CXX:=clang++}" ; : "${LIB_FUZZING_ENGINE:=-fsanitize=fuzzer}"
: "${MAYHEM_JOBS:=$(nproc)}"
: "${COVERAGE_FLAGS=}"
: "${SRC:=/mayhem}"
export SANITIZER_FLAGS DEBUG_FLAGS CC CXX LIB_FUZZING_ENGINE MAYHEM_JOBS COVERAGE_FLAGS SRC

cd "$SRC"
CVD="$SRC/base/cvd"
DEPS=/opt/toolchains/deps
ABSL="$DEPS/abseil-cpp-20260817.0"
FMT="$DEPS/fmt-12.2.1"
TLE="$DEPS/tl-expected-1.3.1"
LIBBASE="$DEPS/android-libbase-6d19b5c690fa4220c10e42c2326150bbd4d4b7bb"   # headers only (fd.h -> cmsg.h)
AVB="$DEPS/avb-761178607206f4cb2af79ed9eec52d8cbd814adb/src"   # libavb, compiled below (it is fuzzed)
OUT="$SRC/mayhem/build"          # gitignored by mayhem/.gitignore
INCS=(-I"$CVD" -I"$ABSL/include" -I"$FMT/include" -I"$TLE/include" -I"$LIBBASE/include" -I"$AVB" -I/usr/include/libxml2)
LIBS=(-Wl,--start-group "$FMT/lib/libfmt.a" "$ABSL"/lib/libabsl_*.a -Wl,--end-group -lxml2 -llz4 -lcurl -lpthread -lrt -lm)

# Upstream library sources the harnesses and tests reach (paths relative to base/cvd).
LIB_SRCS=(
  cuttlefish/result/error_type.cc
  cuttlefish/result/function_name.cc
  cuttlefish/result/stack_trace_entry.cc
  cuttlefish/ansi_codes/ansi_codes.cc
  cuttlefish/ansi_codes/should_color.cc
  cuttlefish/ansi_codes/terminal_colors.cc
  cuttlefish/common/libs/fs/fd.cc
  cuttlefish/common/libs/fs/scoped_mmap.cc
  cuttlefish/common/libs/key_equals_value/key_equals_value.cc
  cuttlefish/common/libs/utils/environment.cpp
  cuttlefish/common/libs/utils/known_paths.cpp
  cuttlefish/flag_parser/flag.cpp
  cuttlefish/flag_parser/gflags_compat.cpp
  cuttlefish/host/libs/web/android_build_string/android_build_string.cc
  cuttlefish/host/libs/web/android_build_string/device_build_string.cc
  cuttlefish/host/libs/web/android_build_string/directory_build_string.cc
  cuttlefish/host/libs/web/android_build_string/gcs_build_string.cc
  cuttlefish/host/libs/web/android_build_string/http_build_string.cc
  cuttlefish/host/libs/web/android_build_string/parse_filepath.cc
  cuttlefish/host/libs/web/android_build_string/url_build_string.cc
  cuttlefish/host/libs/web/http_client/curl_global_init.cpp
  cuttlefish/host/libs/web/http_client/curl_url.cc
  cuttlefish/host/libs/web/http_client/scrub_secrets.cc
  cuttlefish/host/libs/web/url_namespace.cpp
  cuttlefish/posix/strerror.cc
  cuttlefish/common/libs/utils/gflags_xml_parser.cpp
  cuttlefish/common/libs/utils/semver.cpp
  cuttlefish/host/commands/assemble_cvd/kernel_module_parser.cc
  cuttlefish/host/libs/avb/parser.cc
  cuttlefish/host/commands/modem_simulator/command_parser.cpp
  cuttlefish/host/commands/modem_simulator/pdu_parser.cpp
  cuttlefish/host/libs/location/GpxParser.cpp
  cuttlefish/host/libs/location/KmlParser.cpp
  cuttlefish/host/libs/location/StringParse.cpp
  cuttlefish/io/concat.cc
  cuttlefish/io/copy.cc
  cuttlefish/io/cpio.cc
  cuttlefish/io/default_visitor.cc
  cuttlefish/io/disjoint_range_set.cc
  cuttlefish/io/fake_pread_pwrite.cc
  cuttlefish/io/fake_seek.cc
  cuttlefish/io/in_memory_fs.cc
  cuttlefish/io/in_memory_io.cc
  cuttlefish/io/length.cc
  cuttlefish/io/lz4_legacy.cc
  cuttlefish/io/owning_in_memory_io.cc
  cuttlefish/io/pwrite_exact.cc
  cuttlefish/io/read_exact.cc
  cuttlefish/io/read_window_view.cc
  cuttlefish/io/string.cc
  cuttlefish/io/write_exact.cc
)
# Upstream's own gtest files for that code (the functional oracle run by mayhem/test.sh).
TEST_SRCS=(
  cuttlefish/io/concat_test.cc
  cuttlefish/io/copy_test.cc
  cuttlefish/io/cpio_test.cc
  cuttlefish/io/fake_seek_test.cc
  cuttlefish/io/length_test.cc
  cuttlefish/io/lz4_legacy_test.cc
  cuttlefish/io/owning_in_memory_io_test.cc
  cuttlefish/io/read_window_view_test.cc
  cuttlefish/common/libs/key_equals_value/key_equals_value_test.cc
  cuttlefish/common/libs/utils/gflags_xml_parser_test.cpp
  cuttlefish/host/libs/web/android_build_string/android_build_string_test.cc
  cuttlefish/common/libs/utils/semver_test.cpp
  cuttlefish/host/commands/assemble_cvd/kernel_module_parser_test.cc
  cuttlefish/host/commands/modem_simulator/unittest/command_parser_test.cpp
  cuttlefish/host/commands/modem_simulator/unittest/pdu_parser_test.cpp
  cuttlefish/result/function_name_test.cc
  cuttlefish/result/result_test.cpp
)
HARNESSES=(cpio_fuzzer lz4_legacy_fuzzer gpx_fuzzer kml_fuzzer gflags_xml_fuzzer pdu_parser_fuzzer command_parser_fuzzer kernel_module_fuzzer semver_fuzzer key_equals_value_fuzzer build_string_fuzzer avb_parser_fuzzer)

# compile <objdir> <flags...> -- <sources...> : one object per source, in parallel.
compile() {
  local dir="$1"; shift
  local flags=()
  while [ "$1" != "--" ]; do flags+=("$1"); shift; done; shift
  mkdir -p "$dir"
  printf '%s\n' "$@" | xargs -P "$MAYHEM_JOBS" -I{} sh -c \
    'o="$0/$(echo "$1" | tr / _).o"; shift 1; exec "$@" -c "'"$CVD"'/$0" -o "$o"' \
    "$dir" {} "$CXX" -std=c++20 "${flags[@]}" "${INCS[@]}" 2>/dev/null || true
  # Re-run serially to surface the first compile error (xargs above hides which one failed).
  local s
  for s in "$@"; do
    [ -f "$dir/$(echo "$s" | tr / _).o" ] || \
      "$CXX" -std=c++20 "${flags[@]}" "${INCS[@]}" -c "$CVD/$s" -o "$dir/$(echo "$s" | tr / _).o"
  done
}

# libavb (C): the vbmeta/descriptor parsing AvbParser calls into. Same sources and defines as
# upstream's build_external/avb/BUILD.avb.bazel, with libavb's built-in SHA (libavb/sha) in place of
# the BoringSSL one, so it needs no crypto library.
AVB_SRCS=(avb_chain_partition_descriptor avb_cmdline avb_crc32 avb_crypto avb_descriptor avb_footer
  avb_hash_descriptor avb_hashtree_descriptor avb_kernel_cmdline_descriptor avb_property_descriptor
  avb_rsa avb_slot_verify avb_sysdeps_posix avb_util avb_vbmeta_image avb_version sha/sha256_impl sha/sha512_impl)
compile_avb() {  # compile_avb <objdir> <flags...>
  local dir="$1"; shift
  mkdir -p "$dir"
  local s
  for s in "${AVB_SRCS[@]}"; do
    $CC "$@" -DAVB_ENABLE_DEBUG -DAVB_COMPILATION -I"$AVB" -I"$AVB/libavb/sha" \
      -c "$AVB/libavb/$s.c" -o "$dir/avb_$(basename "$s").o"
  done
}

# 1) Fuzz build: the project sources instrumented with sanitizers + DWARF 3.
rm -rf "$OUT/fuzz" "$OUT/test"
FUZZ_FLAGS=($SANITIZER_FLAGS $DEBUG_FLAGS -O1 -fsanitize=fuzzer-no-link)
compile "$OUT/fuzz" "${FUZZ_FLAGS[@]}" -- "${LIB_SRCS[@]}"
compile_avb "$OUT/fuzz" "${FUZZ_FLAGS[@]}"
ar rcs "$OUT/libcvd_fuzz.a" "$OUT"/fuzz/*.o

$CC $SANITIZER_FLAGS $DEBUG_FLAGS -c "$STANDALONE_FUZZ_MAIN" -o "$OUT/standalone_main.o"
$CXX -std=c++20 $SANITIZER_FLAGS $DEBUG_FLAGS -c "$SRC/mayhem/lsan_off.cc" -o "$OUT/lsan_off.o"
for h in "${HARNESSES[@]}"; do
  $CXX -std=c++20 "${FUZZ_FLAGS[@]}" "${INCS[@]}" -c "$SRC/mayhem/harnesses/$h.cc" -o "$OUT/$h.o"
  $CXX $SANITIZER_FLAGS $DEBUG_FLAGS $LIB_FUZZING_ENGINE "$OUT/$h.o" "$OUT/lsan_off.o" \
    "$OUT/libcvd_fuzz.a" "${LIBS[@]}" -o "$SRC/$h"
  $CXX $SANITIZER_FLAGS $DEBUG_FLAGS "$OUT/standalone_main.o" "$OUT/$h.o" "$OUT/lsan_off.o" \
    "$OUT/libcvd_fuzz.a" "${LIBS[@]}" -o "$SRC/$h-standalone"
done

# 2) Test build: the same sources with normal flags + upstream's gtest files.
TEST_FLAGS=(-O1 $COVERAGE_FLAGS)
compile "$OUT/test" "${TEST_FLAGS[@]}" -- "${LIB_SRCS[@]}" "${TEST_SRCS[@]}"
compile_avb "$OUT/test" "${TEST_FLAGS[@]}"
$CXX $COVERAGE_FLAGS "$OUT"/test/*.o -lgmock -lgtest_main -lgtest "${LIBS[@]}" -o "$SRC/mayhem/build/cvd_unit_tests"
echo "build.sh: done"
