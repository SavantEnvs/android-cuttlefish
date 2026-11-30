#!/usr/bin/env bash
#
# mayhem/test.sh — run upstream's own gtest suites for the harnessed code (cpio, lz4_legacy,
# in-memory IO, read windows, concat/copy, gflags --helpxml parser, semver, kernel module
# signature check, modem PDU/command parsers, Result/function_name), built
# by mayhem/build.sh with normal flags. The gtest assertions check decoded contents and parsed
# values, so a neutered program yields no passing tests and fails here.
set -uo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${SRC:=/mayhem}"
cd "$SRC"

emit_ctrf() {
  local tool="$1" passed="$2" failed="$3" skipped="${4:-0}" pending="${5:-0}" other="${6:-0}"
  local tests=$(( passed + failed + skipped + pending + other ))
  cat > "${CTRF_REPORT:-$SRC/ctrf-report.json}" <<JSON
{
  "results": {
    "tool": { "name": "$tool" },
    "summary": {
      "tests": $tests,
      "passed": $passed,
      "failed": $failed,
      "pending": $pending,
      "skipped": $skipped,
      "other": $other
    }
  }
}
JSON
  printf 'CTRF {"results":{"tool":{"name":"%s"},"summary":{"tests":%d,"passed":%d,"failed":%d,"pending":%d,"skipped":%d,"other":%d}}}\n' \
    "$tool" "$tests" "$passed" "$failed" "$pending" "$skipped" "$other"
  [ "$failed" -eq 0 ]
}

RUNNER="$SRC/mayhem/build/cvd_unit_tests"
if [ ! -x "$RUNNER" ]; then
  echo "test.sh: $RUNNER missing — mayhem/build.sh must build it" >&2
  emit_ctrf gtest 0 1
  exit 1
fi

TMPDIR="${TMPDIR:-/tmp}" log="$(mktemp)"
"$RUNNER" --gtest_color=no >"$log" 2>&1
rc=$?
cat "$log"
passed=$(grep -c '^\[       OK \]' "$log")
failed=$(grep -c '^\[  FAILED  \] [A-Za-z_0-9]*\.[A-Za-z_0-9]* (' "$log")
skipped=$(grep -c '^\[  SKIPPED \] [A-Za-z_0-9]*\.' "$log")
rm -f "$log"
# A runner that exits non-zero, or ran nothing, is a failure even if no test line said FAILED.
if [ "$rc" -ne 0 ] && [ "$failed" -eq 0 ]; then failed=1; fi
if [ "$passed" -eq 0 ] && [ "$failed" -eq 0 ]; then failed=1; fi
emit_ctrf gtest "$passed" "$failed" "$skipped"
