#include <cstdlib>
#include <unistd.h>

#include "my_application.h"

int main(int argc, char** argv) {
  // Prefer native Wayland when available (overrides shells that force x11),
  // and use Mesa EGL when present so Flutter Impeller doesn't render offset
  // on hybrid NVIDIA/AMD Linux laptops (matches run-linux.sh).
  if (std::getenv("WAYLAND_DISPLAY") != nullptr) {
    setenv("GDK_BACKEND", "wayland,x11", 1);
  }
  constexpr const char* kMesaEgl =
      "/usr/share/glvnd/egl_vendor.d/50_mesa.json";
  if (std::getenv("__EGL_VENDOR_LIBRARY_FILENAMES") == nullptr &&
      access(kMesaEgl, R_OK) == 0) {
    setenv("__EGL_VENDOR_LIBRARY_FILENAMES", kMesaEgl, 0);
  }

  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
