# Benchmarks

Compares the CPU speed of OpenWrt routers: ChaCha20-Poly1305, AES-256-GCM, SHA-256 and
X25519 on one core and on all cores, and memory write speed on one core. The results are in
[docs/results.md](../docs/results.md).

## Run it

On each router:

```sh
apk add openssl-util
```

On your computer:

```sh
sh run.sh 192.168.1.1
```

Add more addresses to test several routers at the same time. It takes about a
minute, and saves everything in `bench-results.csv`. The results carry each router's hostname,
so check the file before you share it.

CoreMark is separate: `apk add coremark && coremark | grep Iterations/Sec`

## Files

| File | What |
|---|---|
| `run.sh` | Runs `bench.sh` on every router over SSH and collects the results |
| `bench.sh` | The benchmark itself; it also runs on its own on a router |
| `plot.py` | Draws the chart in `docs/images/` from `data/openssl.csv` (needs matplotlib) |
| `data/openssl.csv` | Every run: bytes per second, or operations per second for `x25519` |
| `data/coremark.csv` | Every CoreMark run |
| `data/clock-ladder.csv` | Every round of the clock test: time and how many of the 2 cores were right |
