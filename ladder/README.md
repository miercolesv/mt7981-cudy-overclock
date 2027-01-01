# Clock ladder

Raises the CPU clock step by step and checks every calculation, until one goes wrong. A
router can seem fine at a clock that gives wrong results now and then, so "it works" is not a
test.

Unlike `runtime/`, this also works on a router with a flashed overclock (1320 to 1800 MHz).
It only changes the clock in RAM: a reboot brings back the clock you flashed.

The module in `ko/` is for **OpenWrt 25.12.7** (kernel 6.12.122) only. For another release,
build it from `source/` with the matching SDK and put it in `ko/<kernel version>/`.

## Run it

From your computer, in the repository folder:

```sh
scp -O -r ladder root@192.168.1.1:/root/mt7981-oc-kit
ssh root@192.168.1.1 'sh -s' < ladder/mt7981-ladder.sh | tee ladder.log
```

That tests 1700 MHz. Put `RISK=1` before `sh -s` to go higher. To test one clock for longer,
for example about 6 minutes at 1600 MHz:

```sh
ssh root@192.168.1.1 'STEPS=1600 ROUNDS=200 sh -s' < ladder/mt7981-ladder.sh | tee ladder.log
```

If the output stops for more than 30 seconds, the router froze: power-cycle it. The other
settings are at the top of the script.

## Files

| File | What |
|---|---|
| `mt7981-ladder.sh` | The test |
| `oc.sh`, `source/`, `ko/` | The upstream control script and module, with one addition: `from_flashed` first switches a flashed overclock to 1300 MHz in RAM. The guard is upstream's: no start at 70 °C, back to 1300 MHz at 74 °C |
| `test/run.sh` | Tests the module's switching code on a PC against simulated registers (gcc, python3) |
