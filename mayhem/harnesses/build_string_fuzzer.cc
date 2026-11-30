// Fuzzes the build-string parser (cuttlefish/host/libs/web/android_build_string/
// android_build_string.cc). ParseBuildString reads the --default_build / --system_build ...
// arguments and the "build" fields of cvd fetch / load configs: branch/target/build-id device
// strings, "@" directory strings, gs:// and http(s):// URLs (parsed with libcurl's URL API), each
// optionally followed by "{filepath}".
#include <stddef.h>
#include <stdint.h>

#include <sstream>

#include "absl/strings/string_view.h"
#include "cuttlefish/host/libs/web/android_build_string/android_build_string.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  auto parsed = cuttlefish::ParseBuildString(
      absl::string_view(reinterpret_cast<const char*>(data), size));
  if (parsed.has_value()) {
    std::ostringstream out;
    out << *parsed;
    (void)cuttlefish::GetFilepath(*parsed);
  }
  return 0;
}
