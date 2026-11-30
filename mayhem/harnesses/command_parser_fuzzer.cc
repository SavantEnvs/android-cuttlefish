// Fuzzes the modem simulator's AT command tokenizer (cuttlefish/host/commands/modem_simulator/
// command_parser.cpp), which every service uses to split the AT command lines the guest RIL and
// remote modems send ("AT+COPS=0,1,\"CMCC\",7", "AT+CRSM=...").
//
// Input: byte 0 = number of operation bytes n (mod 17), bytes 1..n = the sequence of tokenizer
// calls a service makes, the rest = the command line.
#include <stddef.h>
#include <stdint.h>

#include <string>

#include "cuttlefish/host/commands/modem_simulator/command_parser.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  if (size < 1) {
    return -1;
  }
  size_t nops = data[0] % 17;
  if (size < 1 + nops) {
    return -1;
  }
  const uint8_t* ops = data + 1;
  std::string command(reinterpret_cast<const char*>(data + 1 + nops),
                      size - 1 - nops);
  cuttlefish::CommandParser cmd(command);
  // Services strip the prefix first; then pull typed fields.
  for (int round = 0; round < 4; round++) {
    for (size_t i = 0; i < nops; i++) {
      switch (ops[i] % 9) {
        case 0: cmd.SkipPrefix(); break;
        case 1: cmd.SkipPrefixAT(); break;
        case 2: cmd.SkipComma(); break;
        case 3: cmd.SkipWhiteSpace(); break;
        case 4: (void)cmd.GetNextStr(); break;
        case 5: (void)cmd.GetNextStr(static_cast<char>(ops[i] >> 4) == 0 ? ':' : ';'); break;
        case 6: (void)cmd.GetNextStrDeciToHex(); break;
        case 7: (void)cmd.GetNextInt(); break;
        case 8: (void)cmd.GetNextHexInt(); break;
      }
    }
    if (cmd->empty()) {
      break;
    }
  }
  return 0;
}
