// Fuzzes the modem simulator's SMS PDU codec (cuttlefish/host/commands/modem_simulator/
// pdu_parser.cpp). The guest RIL sends the hex PDU after AT+CMGS / AT+CMGW; SmsService builds a
// PDUParser from it, checks IsValidPDU, and then re-encodes it for the remote modem
// (CreateRemotePDU) and the local inbox (CreatePDU). CreateStatuReport is not called: it sleeps
// one second between two timestamps and only re-emits the already-decoded originator address.
#include <stddef.h>
#include <stdint.h>

#include <string>

#include "cuttlefish/host/commands/modem_simulator/pdu_parser.h"

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
  std::string pdu(reinterpret_cast<const char*>(data), size);
  cuttlefish::PDUParser parser(pdu);
  if (!parser.IsValidPDU()) {
    return 0;
  }
  (void)parser.IsNeededStatuReport();
  (void)parser.GetPhoneNumberFromAddress();
  std::string port = "6521";
  (void)parser.CreateRemotePDU(port);
  (void)parser.CreatePDU();
  return 0;
}
