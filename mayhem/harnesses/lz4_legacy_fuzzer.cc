// Fuzzes the legacy-frame LZ4 decompressor used for ramdisks (cuttlefish/io/lz4_legacy.cc):
// Lz4LegacyReader over in-memory compressed bytes, read until EOF or error.
#include <stddef.h>
#include <stdint.h>

#include <memory>
#include <utility>
#include <vector>

#include "absl/strings/string_view.h"
#include "cuttlefish/io/lz4_legacy.h"
#include "cuttlefish/io/owning_in_memory_io.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  auto io = std::make_unique<cuttlefish::OwningInMemoryIo>(
      absl::string_view(reinterpret_cast<const char*>(data), size));
  auto reader = cuttlefish::Lz4LegacyReader(std::move(io));
  if (!reader.has_value()) {
    return 0;
  }
  std::vector<char> buf(1 << 16);
  uint64_t total = 0;
  // Each legacy block decompresses to at most kLz4LegacyFrameBlockSize; cap the total so a
  // long run of valid blocks cannot grow without bound.
  while (total < (64u << 20)) {
    auto n = (*reader)->Read(buf.data(), buf.size());
    if (!n.has_value() || *n == 0) {
      break;
    }
    total += *n;
  }
  return 0;
}
