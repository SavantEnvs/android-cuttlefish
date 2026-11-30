// Fuzzes the key=value file parser (cuttlefish/common/libs/key_equals_value/key_equals_value.cc).
// ParseKeyEqualsValue reads android-info.txt from fetched device images, the host defaults file
// and `cvd defaults` flags: it splits lines, splits each at the first '=', strips whitespace and
// rejects duplicate keys with different values. Accepted maps are re-serialized and re-parsed, which
// must round-trip.
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>

#include <string>

#include "cuttlefish/common/libs/key_equals_value/key_equals_value.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  std::string contents(reinterpret_cast<const char*>(data), size);
  auto parsed = cuttlefish::ParseKeyEqualsValue(contents);
  if (!parsed.has_value()) {
    return 0;
  }
  std::string serialized = cuttlefish::SerializeKeyEqualsValue(*parsed);
  auto reparsed = cuttlefish::ParseKeyEqualsValue(serialized);
  if (!reparsed.has_value() || *reparsed != *parsed) {
    abort();  // serialize(parse(x)) must parse back to the same map
  }
  return 0;
}
