---
title: RAM and BIOS stability guide
---

# RAM and BIOS stability guide

> Current hard-freeze findings, decoded Intel crash logs, BIOS changes and test
> status are in [Hard-lockup investigation](hard-lockup.md). This page is the
> RAM/BIOS checklist. The desktop was swapped from 2 × 16 GB to 2 × 8 GB on
> 2026-12-26; the memory table below records the original baseline.

Steps for the MSI PRO H610M-E DDR4 desktop (`nixos-home`) when diagnosing
freezes and testing memory stability. Nothing here changes NixOS; it is a
checklist for BIOS and MemTest86+.

## Hardware scan

| Part | Installed |
| --- | --- |
| Motherboard | MSI PRO H610M-E DDR4 (MS-7D48), rev 2.0 |
| BIOS | A.P0 (08/20/2026), latest MSI `7D48vAP` |
| Intel ME | 16.1.42.2872 |
| CPU | Intel Core i5-12400F, 6P/12T, Alder Lake, microcode `0x3e` |
| Official CPU memory | DDR4 up to 3200 MT/s, dual-channel, non-ECC |
| Board memory | 2 DDR4 slots, max 64 GB, XMP, non-ECC unbuffered |
| Installed RAM (baseline) | 2 × 16 GB = 32 GB, both slots populated (now 2 × 8 GB = 16 GB) |
| Module | HyperX HX432C16FB3/16, DDR4-3200 CL16 (original baseline) |
| SPD | Rated 3200 MT/s (`tCKmin = 0.625 ns`), single-rank, base timing 22-22-22-52 |
| XMP | Marketed 3200 CL16; verify the exact profile in BIOS Memory-Z |

Non-ECC RAM can be unstable without logging any kernel error. A freeze with no
`MCE`/`EDAC` line does not clear the memory.

## While in BIOS: photograph these

Press **Del** at power-on. If needed, press **F7** for Advanced mode. Take a
photo of each screen before changing anything:

- [ ] **OC → XMP / A-XMP** (profile selected or disabled)
- [ ] **DRAM Frequency** (actual value and Gear 1/2 if shown)
- [ ] **Advanced DRAM Configuration → Command Rate / CPC** (`Auto`, `1T`/`1N`, `2T`/`2N`)
- [ ] **DRAM Voltage** (and VDDQ / VCCSA if present)
- [ ] **Memory-Z** (module speed and XMP profile)
- [ ] Any error/message shown on screen (quote exact wording)

**Command Rate / CPC** means Command Per Clock; it is a timing setting, not an
error code. A **CRC error** is different: Cyclic Redundancy Check means data
failed an integrity check, often from unstable RAM/timings, a bad module, or
the CPU memory controller. If you see a CRC message, note the exact wording and
where it appeared (BIOS, MemTest86+, Windows, or Linux logs).

## Step 1 — safe baseline

Do one change at a time.

1. **Load Optimized Defaults** (`F6`).
2. **XMP: Disabled**.
3. **DRAM Frequency: Auto** (JEDEC baseline).
4. **Command Rate / CPC: 2T/2N** if exposed; otherwise leave `Auto`.
5. **DRAM Voltage, VDDQ, VCCSA: Auto**.
6. Save and exit (`F10`), reboot, and confirm BIOS still detects 32 GB.
7. Run **MemTest86+** (from Ventoy/Hiren’s BootCD PE) for at least one full pass.

Loading defaults can reset fan curves and boot order. Confirm Limine is still
the boot entry and re-check fans after saving.

- [ ] Baseline locked in BIOS
- [ ] 32 GB detected
- [ ] MemTest86+ full pass, no errors

## Step 2 — enable XMP

Only if the baseline passes:

1. Enable **XMP Profile 1** (DDR4-3200 CL16).
2. Keep **Command Rate / CPC at 2T/2N** if the option exists; avoid `1T/1N`.
3. Save and reboot.
4. Run MemTest86+ again, ideally 4 passes or overnight.

- [ ] XMP stable in MemTest86+

If XMP fails or freezes, use one of these instead:

- XMP enabled with **2933/3000 MT/s** and **2T/2N**, or
- XMP disabled at the JEDEC baseline (3200 CL22) — safest, small performance loss.

## Step 3 — if the baseline still fails

1. Test each 16 GB module alone in the primary slot with MemTest86+.
2. Reseat both modules, clean the contacts, and confirm they are in the two
   separate channel slots.
3. One module fails alone: RMA that module.
4. Both fail alone, or the system still freezes on a stable kernel with XMP off:
   suspect the CPU memory controller, motherboard, or PSU rather than timings.

- [ ] Module A tested alone
- [ ] Module B tested alone
- [ ] Modules reseated and channels confirmed

## Phone workflow

The guide is in this repo so both hosts see it. On `nixos-work`, run:

```bash
cd ~/nixos-btw && git pull --ff-only
```

Open OpenCode there, ask it to read `docs/ram-bios-stability.md`, and pair the
phone. Photos taken in BIOS can be sent straight into that session.
