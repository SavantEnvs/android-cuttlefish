// Fuzzes the GPX location-file parser (cuttlefish/host/libs/location/GpxParser.cpp, over
// libxml2 and StringParse.cpp), which reads the GPS tracks fed to the device by
// cvd_import_locations and the WebRTC location handler.
#include <stddef.h>
#include <stdint.h>

#include <string>

#include "cuttlefish/host/libs/location/GpsFix.h"
#include "cuttlefish/host/libs/location/GpxParser.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  if (size > 0x7fffffff) {
    return -1;  // parseString takes an int length.
  }
  GpsFixArray fixes;
  std::string error;
  GpxParser::parseString(reinterpret_cast<const char*>(data),
                                      static_cast<int>(size), &fixes, &error);
  return 0;
}
