# Known issues

## System time, NTP, and WireGuard

On MT7981 (ARM64), Linux timekeeping uses the fixed 13 MHz ARM generic timer
(`cntvct_el0`), not `ARMPLL`, so overclocking the CPU does not shift system time
or break NTP on its own.

If WireGuard or NTP fails after overclocking:
- Check whether the clock is marginal/unstable under load and step down 100 MHz.
- On routers with no battery-backed RTC, WireGuard handshakes wait until NTP syncs
  after WAN comes up (unrelated to CPU clock).

Note: OpenWrt Image Builder only packages precompiled DTBs (it cannot recompile
`.dts` files), and `mt7981b.dtsi` has no `&cpu0` label, so adding `clock-frequency`
snippets inside Image Builder has no effect.

## v1 preloaders run at half speed

v1 preloaders set the divider with `mmio_setbits_32(..., 0x104)`. The POSDIV
field's reset value is /2, so they ran at **half** the target: v1 "1500" ran at
750 MHz (coremark 2539 vs 4355 at stock). v2 clears the field first.

v1 files were never published in this repository. If you have them from
elsewhere, don't use them. A coremark score **below stock** after flashing is
the sign of a wrong clock: reflash.

## No thermal guard once flashed

The runtime module drops back to stock at 90 °C; a flashed preloader can't.
Check the temperature now and then:

```sh
cat /sys/class/thermal/thermal_zone0/temp     # millidegrees C
```

## The runtime module refuses to load

- It only works with the **stock** preloader. With an overclocked BL2 the
  registers aren't at stock values, and the module refuses (no writes).
- It must match your exact kernel. The prebuilt one is for OpenWrt 25.12.6
  (kernel 6.12.112). For other releases use the matching `oc-<version>` release
  or [build it](/building#runtime-module).

## A freeze while testing

Pull the power: the router boots at stock, because the module is never started
automatically. Use the previous clock step. **Never add the module to startup**:
a freeze at boot would become a boot loop.

## Newer NAND flash revisions (late-2025+)

Newer Cudy WR3000H units (serial numbers `2543`+) may use the ESMT `F50L1G41LC`
SPI-NAND chip. Only flash a preloader built from an OpenWrt release that already
supports your flash chip—verified by matching your current `mtd0` stock hash before
flashing.
