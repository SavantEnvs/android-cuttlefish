// Fuzzes the cpio ramdisk reader (cuttlefish/io/cpio.cc): CpioReader::Open parses the
// odc / newc / binary (LE and BE) archive headers, then every lookup goes through the parsed
// entry table and ReadWindowView into the original bytes.
#include <stddef.h>
#include <stdint.h>

#include <memory>
#include <string>
#include <utility>

#include "absl/strings/string_view.h"
#include "cuttlefish/io/cpio.h"
#include "cuttlefish/io/owning_in_memory_io.h"
#include "cuttlefish/io/string.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  auto io = std::make_unique<cuttlefish::OwningInMemoryIo>(
      absl::string_view(reinterpret_cast<const char*>(data), size));
  auto reader = cuttlefish::CpioReader::Open(std::move(io));
  if (!reader.has_value()) {
    return 0;
  }
  // Names a ramdisk usually carries, plus the ones the seeds use.
  static const char* kNames[] = {"init", "file1", "file2", ".", "system/bin/init",
                                 "first_stage_ramdisk", "TRAILER!!!", ""};
  for (const char* name : kNames) {
    (void)(*reader)->FileAttributes(name);
    auto file = (*reader)->OpenReadOnly(name);
    if (file.has_value()) {
      (void)cuttlefish::ReadToString(**file);
    }
  }
  return 0;
}
