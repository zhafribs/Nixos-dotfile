---
title: Hard-lockup investigation (nixos-home)
---

# Hard-lockup investigation — `nixos-home`

Durable record of the intermittent hard freezes on the `intel-nvidia` desktop
(i5-12400F + RTX 4060). Keep this page updated with new findings; keep
`handoff.md` to live state only.

Evidence pack (current machine): `~/repair-evidence-20261227/`
(`REPAIR-SHOP-SUMMARY.md` plus raw BERT records, decoded JSON, and pstore dumps).

## Hardware and software

| Item | Value |
| --- | --- |
| CPU | Intel Core i5-12400F (Alder Lake-S), microcode `0x3e` |
| Motherboard | MSI PRO H610M-E DDR4 (`MS-7D48`), BIOS `A.P0` / `E7D48IMS.AP0` (2026-08-20, latest) |
| GPU | ZOTAC RTX 4060, VBIOS `95.07.36.00.81`, NVIDIA open modules + GSP `620.73.04` |
| RAM | 2 × 8 GB DDR4-3200 JEDEC (swapped from 2 × 16 GB on 2026-12-26) |
| Storage | SPCC M.2 PCIe NVMe 1 TB (SM2263XT), SATA SSDs |
| OS | NixOS 26.11, Linux `7.4.0` (`linuxPackages_latest`; LTS 6.18 fallback) |
| Session | Umbriel + Noctalia, RustDesk unattended service |
| PSU | **unknown — record model/wattage/age** |

## Symptom

- Screen freezes on the last rendered frame; system stays powered.
- Mouse/keyboard, TTY switching, SSH/Tailscale and SysRq do nothing.
- Only fix is a hard power-off.
- Happened while idle/locked (often between 03:00 and 05:00) and also during
  light use shortly after boot. Heavy CPU+GPU load and memory stress did **not**
  reproduce it.

## Timeline

| Date/time (+08) | Event |
| --- | --- |
| 2026-12-17 | Earlier freeze produced pstore panic in NVIDIA `mapIterRange_IMPL` via `_semsurfEventCallback` while on kernel `7.3.8-zen1`; reported upstream as NVIDIA/open-gpu-kernel-modules#1691. |
| 2026-12-22/23 | Tested DPMS/screen-off theory (Umbriel issue #1333); freezes recurred with DPMS timer/keybinds removed, so that correlation was retracted. |
| 2026-12-24 16:58:23 | pstore panic, kernel `7.3.10`: `ftrace_lookup_ip+0xb` ← `ftrace_free_mem` ← `do_init_module` (udev-worker). Matches upstream ftrace module-loading bug fixed in 7.4 (`ftrace: Do not leak a module's empty page group`, present in 7.4 source); likely a kernel bug, not hardware. |
| 2026-12-26 05:01:53 | pstore panic, kernel `7.4.0`: `pipewire` NULL deref in `__wake_up_common+0x64` ← `__wake_up_sync_key` ← `sock_def_readable` ← `unix_stream_sendmsg`. Unresolved; stack shape resembles wait-queue/UAF corruption (similar to CVE-2026-99231, whose fix is already in 7.4). |
| 2026-12-26 14:38:02 | Idle hard freeze ~96 s after session lock; no kernel trace, pstore, or BERT. |
| 2026-12-27 04:37:05 | Idle hard freeze; journal stops abruptly. Next boot logged a fatal Intel CrashLog in BERT (below). |
| 2026-12-27 18:46:39 | Hard freeze 5 min 44 s after boot (boot started 18:40:55), during light use. Next boot logged a second Intel CrashLog in BERT. |
| 2026-12-27 19:02–2026-12-28 15:53 | First boot with both kernel workarounds (`nvme_core.default_ps_max_latency_us=0` and `intel_idle.max_cstate=1`); uptime 15 h 41 min, no new BERT/pstore. Previous intermediate boots were clean reboots. |
| 2026-12-28 15:53 | Removed NVMe APST parameter (restored kernel default `100000`), kept `intel_idle.max_cstate=1`; short observation (~15 min) before next change. |
| 2026-12-28 | Set `intel_idle.max_cstate=9` (kernel default, all C-states) with NVMe APST default; rebuilt and frozen at 16:58:03 (boot began 16:12:02, no BERT logged on next boot). |
| 2026-12-28 | Set `intel_idle.max_cstate=4` (allows `POLL` + `C1E` + `C6` + `C8`, blocks `C10`); no freeze observed before switching to 5 for the trigger test. |
| 2026-12-28 | Set `intel_idle.max_cstate=5` (same exposed states as 9, through `C10`) for the C-state probe; ran 18:03–20:37 (~2 h 34 min) including a 10-min-idle → 1-s ~60 W burst with no freeze. Separately, black-screen suspend on explicit Memory Fast Boot modes was fixed by BIOS Memory Fast Boot = Auto. |
| 2026-12-29 08:41:37 | Hard freeze on `max_cstate=5` (boot began 07:41:10); journal stops abruptly. Next boot logged a BERT error record. |
| 2026-12-29 19:11:29 | Hard freeze on `max_cstate=4` (boot began 17:43:06, ~1 h 28 min); journal stops abruptly. Next boot logged a BERT error record. |
| 2026-12-29 20:11:23 | Hard freeze on `max_cstate=3` (boot began 19:36:48, ~34 min); journal stops abruptly. Next boot logged a BERT error record. |
| 2026-12-30 13:09:00 | Hard freeze on `max_cstate=2` (boot began 2026-12-29 20:35:05, ~16 h 34 min); journal stops abruptly. Next boot logged a BERT error record. |
| 2026-12-30 evening | New PSU installed; set `intel_idle.max_cstate=9` (all states through `C10`) for a fresh stability test. |
| 2026-12-31 02:09:25 | Hard freeze on `max_cstate=9` with the new PSU (boot began 2026-12-30 21:02:29, ~5 h 7 min); journal stops abruptly. |
| 2026-12-31 22:03:02 | Hard freeze on `max_cstate=9` (boot began 17:08:32, ~4 h 54 min); journal stops abruptly. Next boot logged a BERT error record. |
| 2026-12-31 22:45:01 | Hard freeze on `max_cstate=9` (boot began 22:07:56, ~37 min); journal stops abruptly. |
| 2026-12-31 | Switched to `intel_idle.max_cstate=1` (`POLL` only) for stability after the PSU swap did not eliminate freezes. |

## Firmware crash logs (strongest evidence)

Both the 04:37 and 18:46 freezes left an ACPI BERT record: a UEFI CPER
Firmware Error Record Reference (`81212a96-09ed-4996-9471-8d729c8e69ed`)
wrapping an Intel SoC/PMC CrashLog (record GUID
`8f87f311-c998-4d9e-a0c4-6065518c4f6d`), decoded with Intel `iclg` v2.0.0
(`github.com/intel/crashlog`) using ADP/S collateral:

- Product `0x037` (**ADP/S**, Alder Lake-S), `PMC` rev 5 (2508 B, checksum
  valid), `PMC_TRACE` rev 1 (512 B), `PMC_RST` rev 1 (40 B). No PCORE/UNCORE/MCA
  sub-records.
- `PMC_RST` in both: `pbo=1`, `syspwr_flr=1`, `pchpwr_flr=1`, `cf9=1`
  (consistent with forced power-off after the hang).

| Freeze | BERT data SHA-256 | `iclg triage` |
| --- | --- | --- |
| 04:37:05 | `79d2a89e30206af74c36ce4699b11d8d0eb663995bb0733ab7a21adafe16c1c9` | `CRASHLOG_REASON.PMC.IERR`, `CRASHLOG_REASON.PMC.UMC`, `CRASHLOG_REASON.PMC.EXTERNAL_TRIGGER`, `RESET_CAUSE.GLOBAL_RESET.PBO`, `RESET_CAUSE.HOST_PARTITION_RESET.CF9` (reason `0x30010`: `ierr=1`, `umcf=1`, `external_trigger=1`) |
| 18:46:39 | `43c8136378c1fcc9857f8e2ae0fcc3d828043ba2a0218ffb3f52fedb47be4e4a` | `CRASHLOG_REASON.PMC.UMC`, `CRASHLOG_REASON.PMC.EXTERNAL_TRIGGER`, `RESET_CAUSE.GLOBAL_RESET.PBO`, `RESET_CAUSE.HOST_PARTITION_RESET.CF9` (reason `0x20010`: `ierr=0`, `umcf=1`, `external_trigger=1`) |

Interpretation: two independent freezes each produced a new platform crash log
with the **uncorrectable machine check flag (`umcf`) set**; the first also set
`ierr`. This is a CPU/platform/firmware-level event, not a Linux application,
timer, DPMS, or GPU-driver-only event. It does not identify which part (CPU,
motherboard/VRM/socket, or PSU) is at fault; that needs part swaps.

Related public report: Intel crashlog issue #99 has a near-identical crash log
on a Z690 desktop (same product `0x037`, same record layout, same reason
`0x30010`); freezes persisted across CPU/RAM swaps, NIC disable, ASPM off, and
eventually occurred inside the BIOS. Issue #113 collects other Alder Lake/Raptor
Lake `0x30010` reports.

## Tests already run (all passed unless noted)

- MemTest86+ 4 passes on previous 2×16 GB kit.
- `stressapptest` 1 h (8 GB, 8 copy threads, `-W`): 140,993,376 MB,
  39,160.93 MB/s, **0 hardware incidents, 0 errors** (2×8 GB kit).
- `mprime -t` Blend: 30 min before clean stop, 6 workers 32–33 tests each,
  **0 errors, 0 warnings**.
- Maximum CPU+GPU load 20 min (`mprime` + 2× `glmark2`): 0 errors, 0 kernel
  errors (no NVRM/Xid/MCE/EDAC/thermal); CPU peak 96 °C, GPU 92.7% avg /
  100% max util, P0.
- Suspend/hibernate: 20/20 S3 cycles passed **with** RustDesk stop-before-sleep
  hook; hibernate-with-hook passed. Without the hook, `rustdesk --server`
  blocks suspend in `nvidia_uvm` (separate issue; see `docs/rustdesk.md`).
- BIOS flash to `A.P0` and microcode `0x3e` are current.

## BIOS changes tried (2026-12-27)

High Efficiency Mode = Disabled, Memory Fast Boot = Disabled, PCIe Native Power
Management = Disabled, Native ASPM + port ASPM = Disabled, CPU C-states
disabled in BIOS. These did **not** stop the 18:46 freeze (5m44s after boot).

Note: Linux `intel_idle` ignored the BIOS C-state setting; C1E/C6/C8/C10 were
still listed and entered at boot 18:48. Use the kernel parameter
`intel_idle.max_cstate` when testing C-states.

## Kernel C-state setting explained

`intel_idle` has a built-in Alder Lake table; `processor.max_cstate` only
affects `acpi_idle`. Mapping on this CPU/kernel (`drivers/idle/intel_idle.c`):

| `intel_idle.max_cstate` | Idle states allowed |
| --- | --- |
| `1` | `POLL` only (C1 entry is unusable placeholder; C1E blocked) |
| `2` | `POLL` + `C1E` |
| `3` | + `C6` |
| `4` | + `C8` |
| `5` (or default `9`) | + `C10` (all normal states) |

Default is `9` (`CPUIDLE_STATE_MAX - 1`). With `max_cstate=1` idle CPU temp
rose from ~41 °C to ~48 °C (POLL busy-wait). With `max_cstate=9` all states
should return.

## Current configuration (repo)

`hosts/intel-nvidia/default.nix`:

```nix
boot.kernelParams = [
  "intel_idle.max_cstate=1"
];
```

This allows `POLL` only; `C1E`, `C6`, `C8`, and `C10` are blocked. The CPU
busy-waits in `POLL` when idle, so it stayed warmer (idle ~48 °C vs ~41 °C) but
was stable for 15 h 41 min with NVMe APST off before the PSU swap. After the
new PSU, `max_cstate=9` still froze three times on 2026-12-31 (~5 h 7 min,
~4 h 54 min, and ~37 min uptime), so the PSU swap did not eliminate the fault;
now testing `max_cstate=1` for stability. NVMe APST is at the kernel default
(`default_ps_max_latency_us=100000`). Rebuild/activate and reboot are required
for `max_cstate=1` to take effect. Keep BIOS **Memory Fast Boot = Auto** so
suspend/resume works.

## Open questions / next steps

1. Observe with `max_cstate=1` (`POLL` only) after the new PSU swap. If a
   freeze returns, capture the new BERT before changing anything.
2. If `max_cstate=1` still freezes, the PSU swap is ruled out as a complete fix
   and the CPU/motherboard/platform power path becomes the main suspect.
3. Repair shop order: known-good PSU → inspect/reseat CPU & LGA1700 socket pins
   + paste → known-good CPU → motherboard. Bring
   `~/repair-evidence-20261227/REPAIR-SHOP-SUMMARY.md` and raw BERT files.
4. Separate unresolved events: pipewire `__wake_up_common` panic (Dec 26),
   NVIDIA `mapIterRange_IMPL` panic (Dec 17), and ftrace module-load panic
   (Dec 24, fixed in 7.4).

## Useful commands

```bash
# kernel parameters active in current boot
tr ' ' '\n' < /proc/cmdline | grep -E 'intel_idle|nvme_core'

# c-state state list (expected with max_cstate=9: POLL C1E C6 C8 C10)
for s in /sys/devices/system/cpu/cpu0/cpuidle/state*; do
  printf '%s %s\n' "$(basename "$s")" "$(cat "$s/name")"
done

# BERT presence on next boot
journalctl -b -k --no-pager | grep -i BERT

# Read new BERT (root-only; polkit prompt) and decode with iclg:
#   prepend ASCII "BERR" to /sys/firmware/acpi/tables/data/BERT, then:
#   iclg info -f markdown BERT-as-BERR.bin
#   iclg triage BERT-as-BERR.bin
#   iclg decode BERT-as-BERR.bin > decoded.json
```

## References

- Intel crashlog decoder: <https://github.com/intel/crashlog>
- Intel crashlog issues #99, #113 (same BERT layout/reason reports)
- NVIDIA open-gpu-kernel-modules #1691, #1565 (620.x regressions)
- CVE-2026-99231 (io_uring/waitid UAF; stack similar to Dec 26 pipewire panic)
- Linux 7.4 ftrace fix: `ftrace: Do not leak a module's empty page group`
- `~/repair-evidence-20261227/REPAIR-SHOP-SUMMARY.md`
