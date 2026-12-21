# Brother MFC-J3540DW print quality — laptop test

Instructions for the OpenCode session on the **laptop** (`nixos-work`,
`intel-nvidia-laptop`). Read `AGENTS.md` and `handoff.md` first.

Goal: Windows-level print quality without the vendor driver's slow `Fine`
mode, at `Normal` speed.

## Already done (committed in `851f2ac`)

`hosts/intel-nvidia-laptop/printing.nix`, queue `Brother_MFC_J3540DW_HQ`:

- `BRResolution = "Normal"` — `Fine` is slow and still only a 300 dpi raster.
- `BRMonoColor = "FullColor"` — was `Mono`; that was printing color pages in
  grayscale.
- Header comment records the 300 dpi cap.

Verified on the desktop: both hosts evaluate, `nix flake check --no-build`
passes, `statix` clean. **No physical print was made.** These changes are in
HEAD; no further edit is needed before testing the driverless queue below.

## Already ruled out — do not spend time on these

- The vendor CUPS filter `brmfcj3540dwfilter` is capped at A4 300 dpi
  (`2480x3507`). One more row (`2480x3508`) gives
  `*** stack smashing detected ***`; A4 at 600 dpi (`4960x7014`) segfaults.
  So no PPD option can make the vendor driver print sharper.
- `BRResolution=Fine` only sets PJL `PRINTQUALITY=HIGH` on the same 300 dpi
  raster; it is slower, not higher resolution.
- AUR `brother-mfc-j3540dw` 3.5.0-1: every file in its RPM is byte-identical
  to the DEB we already package. Nothing new.
- Gutenprint 5.3.5: no Brother MFC-J support (only PCL lasers).

## Scan to Network and Samba

The printer's Scan to Network profile uses the laptop's hostname, so NetBIOS
(`nmbd`) stays enabled. Its readiness notification adds about 4.4 seconds to
the boot critical chain; do not disable it for speed unless the printer profile
is changed to use the laptop's IP address and scanning is retested.

## Test: driverless IPP queue at 600 dpi

The printer is on the laptop's LAN (`192.168.1.206`). It is unreachable from
the desktop (`192.168.0.227`), so this test must run on the laptop.

1. Confirm discovery:

   ```bash
   ippfind -T 5
   lpinfo -v | grep -i -E 'brother|ipps'
   ping -c1 -W2 192.168.1.206
   ```

2. Create a separate test queue (does not touch the Nix-managed queue):

   ```bash
   lpadmin -p Brother_MFC_J3540DW_IPP -E \
     -v "ipps://Brother%20MFC-J3540DW._ipps._tcp.local/ipp/print" \
     -m everywhere -o Resolution=600dpi
   ```

   If mDNS fails, use the raw address: `-v "ipp://192.168.1.206/ipp/print"`.

3. Confirm the queue and its real option names:

   ```bash
   lpstat -l -p Brother_MFC_J3540DW_IPP
   lpoptions -p Brother_MFC_J3540DW_IPP -l | grep -iE 'resol|quality'
   ```

   If `Resolution` is rejected, use the name shown there (often
   `printer-resolution` / `PrintQuality`) and re-run step 2.

4. Print the **same PDF** from Windows and from both Linux queues, then
   compare text edges and color:

   ```bash
   lp -d Brother_MFC_J3540DW_IPP -o media=A4 your-test.pdf
   lp -d Brother_MFC_J3540DW_HQ  -o media=A4 your-test.pdf
   ```

5. Check speed and quality. The IPP path makes the printer render itself (the
   same class of path Windows uses), so 600 dpi should not be slow like the
   vendor `Fine` mode.

## If 600 dpi looks good

Make it declarative in `hosts/intel-nvidia-laptop/printing.nix`: switch the default queue
to the driverless model (or add a second queue and keep the vendor one as a
fallback):

```nix
deviceUri = "ipps://Brother%20MFC-J3540DW._ipps._tcp.local/ipp/print";
model = "everywhere";
ppdOptions = {
  PageSize = "A4";
  Resolution = "600dpi";
};
```

Caveat: `-m everywhere` queries the printer while `lpadmin` runs. If the
printer is offline at activation, queue creation can fail. Keep the vendor
queue as the fallback and make the IPP queue default, or create the IPP queue
in an activation script only when the printer answers.

Then run the normal checks and rebuild on the laptop:

```bash
nix fmt
nix eval --raw .#nixosConfigurations.intel-nvidia.config.system.build.toplevel.drvPath
nix eval --raw .#nixosConfigurations.intel-nvidia-laptop.config.system.build.toplevel.drvPath
nix flake check --no-build
nix run nixpkgs#statix -- check .
bash ~/nixos-btw/activate.sh
```

Report what was verified and what was not.

## If 600 dpi is not better

Keep the vendor queue on `Normal` + `FullColor`. Its 300 dpi is the honest
ceiling of Brother's Linux driver. Revert `BRMonoColor` to `"Mono"` only if
saving color ink matters more than quality.

## Do not

- Do not install the AUR package; it is identical.
- Do not expect more than 300 dpi from the vendor filter.
- Do not touch `hosts/*/hardware-configuration.nix`.
