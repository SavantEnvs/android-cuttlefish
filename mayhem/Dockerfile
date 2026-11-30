# syntax=docker/dockerfile:1.7
#
# Commit image for android-cuttlefish. Upstream builds base/cvd with Bazel (bzlmod, hermetic LLVM,
# network fetches); mayhem/build.sh instead compiles the parser sources the harnesses reach directly
# with the base clang, against apt libraries and pinned deps under /opt/toolchains/deps.
FROM ghcr.io/savantenvs/base:20261023

ARG COMMIT
ARG REPO_URL
ARG SOURCE_DATE_EPOCH
ARG SANITIZER_FLAGS
ARG COVERAGE_FLAGS=
ARG MAYHEM_JOBS=

USER root
RUN [ -n "$SOURCE_DATE_EPOCH" ] && repro-sources-list.sh || true ; \
    apt-get update && apt-get install -yq --no-install-recommends \
        cmake libxml2-dev liblz4-dev libgtest-dev libgmock-dev libcurl4-openssl-dev \
 && rm -rf /var/lib/apt/lists/*

# tl-expected (header-only; upstream MODULE.bazel pins 1.3.1; not packaged by Debian).
ARG TLE_VER=1.3.1
ARG TLE_SHA256=9a04f4f472fbb5c30bf60402f1ca626c4a76987f867978d0b8a35d7ab3fb8fe7
RUN d=/opt/toolchains/deps/tl-expected-${TLE_VER} && mkdir -p "$d/src" "$d/include" \
 && curl -fsSL -o /tmp/dep.tgz https://github.com/TartanLlama/expected/archive/refs/tags/v${TLE_VER}.tar.gz \
 && echo "${TLE_SHA256}  /tmp/dep.tgz" | sha256sum -c - \
 && tar -xzf /tmp/dep.tgz --strip-components=1 -C "$d/src" \
 && cp -r "$d/src/include/tl" "$d/include/" && rm -f /tmp/dep.tgz && chmod -R a+rX "$d"

# fmt (upstream MODULE.bazel pins 12.2.1; Debian ships 10.x, which lacks fmt/base.h).
ARG FMT_VER=12.2.1
ARG FMT_SHA256=449374d74f31b67796dece454d59b93e6f1538efcce0e9ac78000c98142c139e
RUN d=/opt/toolchains/deps/fmt-${FMT_VER} && mkdir -p "$d/src" /tmp/dep-build \
 && curl -fsSL -o /tmp/dep.tgz https://github.com/fmtlib/fmt/archive/refs/tags/${FMT_VER}.tar.gz \
 && echo "${FMT_SHA256}  /tmp/dep.tgz" | sha256sum -c - \
 && tar -xzf /tmp/dep.tgz --strip-components=1 -C "$d/src" \
 && cmake -S "$d/src" -B /tmp/dep-build -DCMAKE_BUILD_TYPE=RelWithDebInfo \
      -DCMAKE_CXX_FLAGS="-O2 -g -gdwarf-3" -DFMT_TEST=OFF -DFMT_DOC=OFF -DBUILD_SHARED_LIBS=OFF \
      -DCMAKE_INSTALL_PREFIX="$d" -DCMAKE_INSTALL_LIBDIR=lib \
 && cmake --build /tmp/dep-build -j"$(nproc)" && cmake --install /tmp/dep-build \
 && rm -rf /tmp/dep-build /tmp/dep.tgz "$d/lib/cmake" "$d/lib/pkgconfig" && chmod -R a+rX "$d"

# abseil (upstream build_external pins 20260817.0 via single_version_override; Debian's 20240722 has
# its own absl::string_view, upstream code needs it to be std::string_view). Static, C++20.
ARG ABSL_VER=20260817.0
ARG ABSL_SHA256=f7e05179df39c45434cad433f5783840bb3788ef322976f9138bc6b72b3a107d
RUN d=/opt/toolchains/deps/abseil-cpp-${ABSL_VER} && mkdir -p "$d/src" /tmp/dep-build \
 && curl -fsSL -o /tmp/dep.tgz https://github.com/abseil/abseil-cpp/archive/refs/tags/${ABSL_VER}.tar.gz \
 && echo "${ABSL_SHA256}  /tmp/dep.tgz" | sha256sum -c - \
 && tar -xzf /tmp/dep.tgz --strip-components=1 -C "$d/src" \
 && cmake -S "$d/src" -B /tmp/dep-build -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_CXX_STANDARD=20 \
      -DCMAKE_CXX_FLAGS="-O2 -g -gdwarf-3" -DABSL_PROPAGATE_CXX_STD=ON -DABSL_BUILD_TESTING=OFF \
      -DBUILD_SHARED_LIBS=OFF -DCMAKE_INSTALL_PREFIX="$d" -DCMAKE_INSTALL_LIBDIR=lib \
 && cmake --build /tmp/dep-build -j"$(nproc)" && cmake --install /tmp/dep-build \
 && rm -rf /tmp/dep-build /tmp/dep.tgz "$d/lib/cmake" "$d/lib/pkgconfig" && chmod -R a+rX "$d"

# Two AOSP repositories upstream's build_external pins by git commit (android.googlesource.com
# publishes no release tarballs, and its generated archives are not byte-stable, so the pin is the
# commit hash, checked after fetch). libbase: headers only (fd.h includes android-base/cmsg.h).
# avb: libavb sources, compiled by mayhem/build.sh with the fuzzed code.
ARG LIBBASE_COMMIT=6d19b5c690fa4220c10e42c2326150bbd4d4b7bb
RUN d=/opt/toolchains/deps/android-libbase-${LIBBASE_COMMIT} && mkdir -p "$d/src" "$d/include" \
 && git -C "$d/src" init -q \
 && git -C "$d/src" fetch -q --depth 1 https://android.googlesource.com/platform/system/libbase ${LIBBASE_COMMIT} \
 && git -C "$d/src" checkout -q FETCH_HEAD && test "$(git -C "$d/src" rev-parse HEAD)" = "${LIBBASE_COMMIT}" \
 && rm -rf "$d/src/.git" && cp -r "$d/src/include/android-base" "$d/include/" && chmod -R a+rX "$d"
ARG AVB_COMMIT=761178607206f4cb2af79ed9eec52d8cbd814adb
RUN d=/opt/toolchains/deps/avb-${AVB_COMMIT} && mkdir -p "$d/src" \
 && git -C "$d/src" init -q \
 && git -C "$d/src" fetch -q --depth 1 https://android.googlesource.com/platform/external/avb ${AVB_COMMIT} \
 && git -C "$d/src" checkout -q FETCH_HEAD && test "$(git -C "$d/src" rev-parse HEAD)" = "${AVB_COMMIT}" \
 && rm -rf "$d/src/.git" && chmod -R a+rX "$d"

USER mayhem
WORKDIR /mayhem
COPY --chown=2000:2000 . /mayhem

RUN if [ -x /opt/mayhem/ccache/prefill ]; then /opt/mayhem/ccache/prefill bash mayhem/build.sh; \
    else bash mayhem/build.sh; fi

RUN if [ -f mayhem/test.sh ]; then bash mayhem/test.sh; else echo "no mayhem/test.sh — repo ships no functional tests"; fi

LABEL org.opencontainers.image.source="${REPO_URL}" \
      org.opencontainers.image.revision="${COMMIT}" \
      rlenv.tier="commit" \
      rlenv.source_date_epoch="${SOURCE_DATE_EPOCH}" \
      rlenv.user="mayhem"

USER mayhem
WORKDIR /mayhem
