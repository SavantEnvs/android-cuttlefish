// Fuzzes the kernel module signature check used when assembling a device
// (cuttlefish/host/commands/assemble_cvd/kernel_module_parser.cc): IsKernelModuleSigned seeks to
// the trailer of a .ko image and compares it with the "~Module signature appended~" footer.
#include <stddef.h>
#include <stdint.h>

#include "absl/strings/string_view.h"
#include "cuttlefish/host/commands/assemble_cvd/kernel_module_parser.h"
#include "cuttlefish/io/owning_in_memory_io.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  cuttlefish::OwningInMemoryIo io(
      absl::string_view(reinterpret_cast<const char*>(data), size));
  (void)cuttlefish::IsKernelModuleSigned(io);
  return 0;
}
