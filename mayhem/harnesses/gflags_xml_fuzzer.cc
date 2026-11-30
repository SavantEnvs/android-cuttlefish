// Fuzzes ParseGflagsXmlHelp (cuttlefish/common/libs/utils/gflags_xml_parser.cpp), which
// parses the --helpxml output of the child binaries cvd launches.
#include <stddef.h>
#include <stdint.h>

#include "absl/strings/string_view.h"
#include "cuttlefish/common/libs/utils/gflags_xml_parser.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  (void)cuttlefish::ParseGflagsXmlHelp(
      absl::string_view(reinterpret_cast<const char*>(data), size));
  return 0;
}
