// Fuzzes the semantic-version parser (cuttlefish/common/libs/utils/semver.cpp), which parses
// version strings of host packages and fetched artifacts: regex match, then numeric conversion of
// major/minor/patch and capture of the prerelease / build-metadata parts.
#include <stddef.h>
#include <stdint.h>

#include "absl/strings/string_view.h"
#include "cuttlefish/common/libs/utils/semver.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  if (size > 4096) {
    return 0;  // std::regex recursion depth grows with the input length
  }
  auto v = cuttlefish::ParseSemVer(
      absl::string_view(reinterpret_cast<const char*>(data), size));
  if (v.has_value()) {
    (void)(v->prerelease.size() + v->build_metadata.size());
  }
  return 0;
}
