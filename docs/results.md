# Results

Not representative of every chip. Ambient temperature not recorded.

## Benchmarks

OpenWrt 25.12.7. Every number is the mean of three runs.

![Encryption, hashing, key exchange and memory speed](./images/benchmarks.png)

Both cores, with one core in brackets:

| Test | WR3000H v1, 1700 MHz | M3000 v2, 1600 MHz |
|---|---|---|
| ChaCha20-Poly1305, GB/s | 0.553 (0.281) | 0.525 (0.267) |
| AES-256-GCM, GB/s | 1.339 (0.676) | 1.275 (0.645) |
| SHA-256, GB/s | 1.388 (0.699) | 1.319 (0.668) |
| X25519, per second | 5770 (2899) | 5468 (2754) |
| Memory write, GB/s | (3.24) | (3.30) |
| CoreMark, iterations/s | (5706) | (5430) |

- CoreMark per MHz is the same at both clocks (about 3.4), so the clock decides the speed of
  one core.
- Two cores give almost exactly twice the speed of one.
- Memory write speed hardly changes between 1600 and 1700 MHz.
- These measure the CPU alone, not routing, Wi-Fi or WireGuard throughput.

Encryption and hashing use OpenSSL 3.5.10 with 16 KiB blocks. The scripts and the raw numbers
are in [`benchmarks/`](https://github.com/miercolesv/mt7981-cudy-overclock/tree/main/benchmarks).

## Clock limits, OpenWrt 25.12.7

Both cores hash the same block again and again, and every result is compared with one taken
at 1300 MHz. The clock was changed at runtime with the
[`ladder/`](https://github.com/miercolesv/mt7981-cudy-overclock/tree/main/ladder) script.

| Model | Wrong at 1700 MHz | Highest step passed | Lowest clock with errors |
|---|---|---|---|
| WR3000H v1 | 0 of 420 | 1740 | 1780 |
| M3000 v2 (YT8821) | **2 of 122** | 1600 (90 results only) | 1700 |

There were no crashes or freezes: the only sign was a wrong result. Errors can take a while
to show up, and a router can seem fine in normal use at a clock that fails this test.

## Clock steps on a WR3000H v1, OpenWrt 25.12.6 (ubootmod), stock cooling

coremark (single thread, `apk add coremark`):

| Configuration | Iterations/s | vs stock |
|---|---|---|
| Stock 1300 MHz | 4355 | — |
| Runtime module 1500 MHz | 5011 | +15.1 % |
| BL2 v2 1500 MHz | 5074 | +16.5 % |
| Runtime module 1600 MHz | 5430 | +24.7 % |
| BL2 1700 MHz (on OpenWrt 25.12.7, mean of 3) | 5706 | +31.0 % |
| BL2 v1 "1500" (POSDIV bug, actually 750 MHz) | 2539 | −41.7 % |

Clock ratios for comparison: 1500/1300 = +15.4 %, 1600/1300 = +23.1 %,
1700/1300 = +30.8 %.
The other scores are single runs. Repeat runs at 1500 MHz differ by 1.3 %, so small differences
from the clock ratio are noise.

CPU temperature (`thermal_zone0`):

| Condition | Temperature |
|---|---|
| Idle | 64–65.5 °C |
| 1500 MHz, both cores coremark + speed test | peak 68.4 °C |
| 1600 MHz, both cores coremark, first 3 minutes | peak 70.3 °C, still rising when the log ended |

Most of the idle heat comes from the Wi-Fi radios; the CPU overclock added only a few
degrees in these short tests.

Please add your device, clock, coremark and temperatures via an issue or PR.
