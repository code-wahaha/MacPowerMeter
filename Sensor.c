#include "Sensor.h"
#include <IOKit/IOKitLib.h>
#include <IOKit/ps/IOPSKeys.h>
#include <IOKit/ps/IOPowerSources.h>
#include <math.h>
#include <stdint.h>
#include <string.h>
static io_connect_t conn = 0;
static uint32_t length = 0, kind = 0;
static uint32_t fanLen[2], fanKind[2];
static const uint32_t pstr = 0x50535452;
void mp_close(void) {
  if (conn)
    IOServiceClose(conn);
  conn = 0;
  length = kind = 0;
  memset(fanLen, 0, sizeof(fanLen));
  memset(fanKind, 0, sizeof(fanKind));
}
static int request(uint32_t key, uint32_t size, unsigned char op,
                   unsigned char out[80]) {
  unsigned char in[80] = {0};
  memcpy(in, &key, 4);
  in[42] = op;
  if (op == 5)
    memcpy(in + 28, &size, 4);
  size_t sz = 80;
  return IOConnectCallStructMethod(conn, 2, in, 80, out, &sz) == KERN_SUCCESS &&
         sz == 80 && !out[40];
}
double mp_system_watts(void) {
  if (!conn) {
    io_service_t s = IOServiceGetMatchingService(kIOMainPortDefault,
                                                 IOServiceMatching("AppleSMC"));
    if (!s)
      return NAN;
    kern_return_t ok = IOServiceOpen(s, mach_task_self(), 0, &conn);
    IOObjectRelease(s);
    if (ok) {
      conn = 0;
      return NAN;
    }
  }
  unsigned char out[80] = {0};
  if (!length) {
    if (!request(pstr, 0, 9, out)) {
      mp_close();
      return NAN;
    }
    memcpy(&length, out + 28, 4);
    memcpy(&kind, out + 32, 4);
  }
  if (!request(pstr, length, 5, out)) {
    mp_close();
    return NAN;
  }
  double watts = NAN;
  unsigned char *v = out + 48;
  if (length == 2 && (kind == 0x73703837 || kind == 0x66703838)) {
    unsigned raw = ((unsigned)v[0] << 8) | v[1];
    if (kind == 0x73703837 && raw >= 32768)
      return NAN;
    watts = raw / (kind == 0x73703837 ? 128. : 256.);
  } else if (length == 4 && kind == 0x666c7420) {
    float f;
    memcpy(&f, v, 4);
    watts = f;
  }
  return isfinite(watts) && watts > 0 && watts < 500 ? watts : NAN;
}
int mp_supply(void) {
  CFTypeRef info = IOPSCopyPowerSourcesInfo();
  if (!info)
    return -1;
  CFStringRef s = IOPSGetProvidingPowerSourceType(info);
  int val = !s                                          ? -1
            : CFEqual(s, CFSTR(kIOPSACPowerValue))      ? 1
            : CFEqual(s, CFSTR(kIOPSBatteryPowerValue)) ? 0
                                                        : -1;
  CFRelease(info);
  return val;
}

double mp_fan_rpm(unsigned index) {
  if (index > 1 || !conn || fanLen[index] == UINT32_MAX)
    return NAN;
  uint32_t key = index == 0 ? 0x46304163 : 0x46314163;
  unsigned char out[80] = {0};
  if (!fanLen[index]) {
    if (!request(key, 0, 9, out)) {
      fanLen[index] = UINT32_MAX;
      return NAN;
    }
    memcpy(&fanLen[index], out + 28, 4);
    memcpy(&fanKind[index], out + 32, 4);
  }
  if (!request(key, fanLen[index], 5, out))
    return NAN;
  double rpm = NAN;
  if (fanLen[index] == 2 && fanKind[index] == 0x66706532)
    rpm = ((out[48] << 8) + out[49]) / 4.;
  else if (fanLen[index] == 4 && fanKind[index] == 0x666c7420) {
    float f;
    memcpy(&f, out + 48, 4);
    rpm = f;
  }
  return isfinite(rpm) && rpm >= 0 && rpm < 30000 ? rpm : NAN;
}
