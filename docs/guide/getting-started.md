# Getting started

This project overclocks the CPU of Cudy routers based on the MediaTek MT7981B
(Filogic 820) that run OpenWrt with the **OpenWrt U-Boot layout ("ubootmod")**.
The stock clock is 1.3 GHz; most units handle 1.4–1.7 GHz.

## Two methods, in this order

| | Runtime module | Overclocked preloader (BL2) |
|---|---|---|
| What | Kernel module that reprograms the CPU clock while the router runs | Official OpenWrt preloader rebuilt with only the CPU PLL setting changed |
| Writes to flash | No | Yes, the BL2 partition |
| After a reboot | Back to stock | Stays overclocked |
| Survives sysupgrade and factory reset | — | Yes |
| Thermal guard | Yes, drops to stock at 90 °C | No |
| Use it to | Find the highest stable clock for **your** unit | Keep that clock permanently |

The module programs exactly the same register values as the preloader, so a
clock that's stable with the module behaves the same from boot.

## Before you start

- Check that your router is listed under [Supported devices](/guide/supported-devices)
  and runs a `*-ubootmod` image of the matching OpenWrt release (prebuilt files:
  **25.12.6**).
- Read [Known issues](/guide/known-issues) (no thermal guard once BL2 is flashed,
  and newer NAND flash revisions).
- For the permanent step, have a **3.3 V USB-UART adapter** and know where your
  board's serial pads are. It's the only way back if a preloader doesn't boot
  ([Recovery](/recovery)).

## Get the files

- The [branch release (`oc-25.12.6-thermal-and-fixes`)](https://github.com/miercolesv/mt7981-cudy-overclock/releases/tag/oc-25.12.6-thermal-and-fixes)
  has the preloaders, the rebuilt 85/90 °C runtime module tarball, and `SHA256SUMS`
  for OpenWrt 25.12.6.
- Or clone this branch; prebuilt files for 25.12.6 are in `bl2/prebuilt/25.12.6/`
  and `runtime/prebuilt/25.12.6/`.

```sh
git clone -b enhancements/thermal-and-fixes https://github.com/miercolesv/mt7981-cudy-overclock.git
cd mt7981-cudy-overclock
```

## 1. Find a stable clock

Runs only while the **stock** preloader is installed. On the router (`ssh root@192.168.1.1`):

```sh
cd /root
wget https://github.com/miercolesv/mt7981-cudy-overclock/releases/download/oc-25.12.6-thermal-and-fixes/mt7981-oc-runtime-25.12.6.tar.gz
wget https://github.com/miercolesv/mt7981-cudy-overclock/releases/download/oc-25.12.6-thermal-and-fixes/SHA256SUMS
grep mt7981-oc-runtime-25.12.6.tar.gz SHA256SUMS | sha256sum -c -
tar -xzf mt7981-oc-runtime-25.12.6.tar.gz && cd mt7981-oc
sh ./oc.sh check
sh ./oc.sh 1500 120                 # 1500 MHz, back to stock after 120 s
apk add coremark && coremark | grep Iterations/Sec
sh ./oc.sh 1300                     # back to stock
```

Then stress-test each step for an hour or more, going up 100 MHz at a time.
Details: [Runtime module](/runtime-module).

## 2. Make it permanent

First unload the runtime module if active, back up `/dev/mtd0`, and verify its stock
hash on the router:

```sh
sh /root/mt7981-oc/oc.sh 1300 2>/dev/null || true
dd if=/dev/mtd0 of=/tmp/bl2-backup.bin                    # mtd0 = "BL2" (check /proc/mtd)
head -c 230232 /tmp/bl2-backup.bin | sha256sum            # must match the official stock hash
```

Copy the backup to your PC before writing flash:

```sh
scp -O root@192.168.1.1:/tmp/bl2-backup.bin .
```

Then download, verify, and flash the preloader for your variant and tested clock on
the router:

```sh
cd /tmp
wget https://github.com/miercolesv/mt7981-cudy-overclock/releases/download/oc-25.12.6-thermal-and-fixes/mt7981-cudy-ddr3-preloader-1600.bin
wget -O SHA256SUMS https://github.com/miercolesv/mt7981-cudy-overclock/releases/download/oc-25.12.6-thermal-and-fixes/SHA256SUMS
grep mt7981-cudy-ddr3-preloader-1600.bin SHA256SUMS | sha256sum -c -
apk add kmod-mtd-rw && insmod mtd-rw i_want_a_brick=1
mtd write mt7981-cudy-ddr3-preloader-1600.bin BL2
mtd verify mt7981-cudy-ddr3-preloader-1600.bin BL2
reboot
```

Use the file for your variant and the clock you tested. Full procedure,
including the stock hashes: [Flashing the preloader](/bl2-flashing).

## 3. Check the result

```sh
apk add coremark
coremark | grep Iterations/Sec
```

The score should be roughly stock × (MHz / 1300). Less than stock means the
clock is wrong: reflash. See [Results](/results) for reference numbers.
