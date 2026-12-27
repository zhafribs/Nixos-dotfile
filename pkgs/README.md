# Local packages

Every package lives in its own directory as `pkgs/<name>/default.nix`, called
from a module with `pkgs.callPackage`.

| Package | Why it is local |
| --- | --- |
| `mailcraft/` | Pinned MailCraft desktop package |
| `phonebox-agent/` | Pinned PhoneBox PC agent release (updated with `scripts/repo/update-phonebox.sh`) |
| `cups-brother-mfcj3540dw/` | Brother MFC-J3540DW vendor driver/PPD |
| `libdrmtap/` | libdrmtap built with the EGL/GLES2 detiling backend for RustDesk on NVIDIA |
| `rustdesk-unattended/` | RustDesk unattended Wayland build wired to the patched libdrmtap and sudo shim |
| `vksumi/` | vkSumi Vulkan color-grading layer for Goverlay |
| `vulkan-low-latency-layer/` | Korthos Vulkan low latency layer for Goverlay |
