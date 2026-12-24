// Gibt den AMD-Treiber fuer Abfragen frei (AGDC-Befehl 2, setControllerEnabled = 1). Gilt nur bis zum Neustart.
// Nur unter macOS 27. Liest den Zustand vorher und nachher. Rueckgabe 0 = freigegeben, 1 = nicht, 2 = nicht erreichbar.
#include <IOKit/IOKitLib.h>
#include <stdio.h>
#include <string.h>
#include <stdint.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/sysctl.h>
static io_connect_t con;
static uint32_t lesen(kern_return_t *k) { uint32_t w = 0xffffffff; size_t z = 4; *k = IOConnectCallStructMethod(con, 2, NULL, 0, &w, &z); return w; }
int main(void) {
  char v[32] = ""; size_t n = sizeof v; sysctlbyname("kern.osproductversion", v, &n, NULL, 0);
  if (atoi(v) == 26) { printf("nur fuer macOS 27, hier %s", v); return 2; }
  alarm(5);
  io_iterator_t it; if (IOServiceGetMatchingServices(MACH_PORT_NULL, IOServiceMatching("AppleGraphicsDeviceControl"), &it)) return 2;
  io_service_t s, d = 0; while ((s = IOIteratorNext(it))) { io_name_t c = ""; IOObjectGetClass(s, c); if (!d && !strcmp(c, "AtiDeviceControl")) d = s; else IOObjectRelease(s); }
  if (!d) { printf("AtiDeviceControl fehlt"); return 2; }
  kern_return_t k = IOServiceOpen(d, mach_task_self(), 2, &con); if (k) { printf("oeffnen 0x%x", k); return 2; }
  kern_return_t k1, k2 = 0, k3; uint32_t vor = lesen(&k1), an = 1, nach;
  if (k1 || vor != 1) k2 = IOConnectCallStructMethod(con, 2, &an, 4, NULL, NULL);
  nach = lesen(&k3); printf("vorher %u (0x%x), setzen 0x%x, nachher %u (0x%x)", vor, k1, k2, nach, k3);
  IOServiceClose(con); return !k3 && nach == 1 ? 0 : 1;
}
