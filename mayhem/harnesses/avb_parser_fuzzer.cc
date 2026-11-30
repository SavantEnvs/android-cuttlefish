// Fuzzes the AVB footer / vbmeta parser (cuttlefish/host/libs/avb/parser.cc) that assemble_cvd runs
// on the boot/vendor_boot images of a fetched build: AvbParser::Parse seeks to the AvbFooter at the
// end of the image, validates it, reads vbmeta at the footer's offset and verifies the vbmeta image
// (libavb), then LookupProperty walks the vbmeta descriptors for a property, as
// boot_image_utils.cc does for "com.android.build.boot.os_version".
#include <stddef.h>
#include <stdint.h>

#include "absl/strings/string_view.h"
#include "cuttlefish/host/libs/avb/parser.h"
#include "cuttlefish/io/owning_in_memory_io.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  cuttlefish::OwningInMemoryIo io(
      absl::string_view(reinterpret_cast<const char*>(data), size));
  auto parser = cuttlefish::AvbParser::Parse(io);
  if (!parser.has_value()) {
    return 0;
  }
  (void)parser->LookupProperty("com.android.build.boot.os_version");
  (void)parser->LookupProperty("com.android.build.boot.security_patch");
  return 0;
}
