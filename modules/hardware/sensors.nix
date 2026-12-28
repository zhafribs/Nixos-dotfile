# Super I/O hardware monitoring. The nct6683 driver probes for Nuvoton
# NCT6683/6686/6687 chips (common on MSI boards) and binds only when present;
# boards without the chip are unaffected. lm_sensors is installed system-wide.
{...}: {
  boot.kernelModules = ["nct6683"];
}
