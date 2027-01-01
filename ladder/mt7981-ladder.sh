#!/bin/sh
# mt7981-ladder.sh: find the highest working CPU clock of an MT7981 router.
#
# Run it from a computer, so the log survives if the router freezes:
#   ssh root@192.168.1.1 'RISK=1 sh -s' < mt7981-ladder.sh | tee ladder.log
#
# Works from the stock preloader or a flashed overclock (1320 to 1800 MHz), with
# the kit folder (oc.sh and ko/) in /root/mt7981-oc-kit on the router. Clocks
# change in RAM only; nothing is written to flash. A reboot or power cycle
# returns to the clock you flashed.
#
# At each step both cores hash the same random block. The results must match a
# reference taken at 1300 MHz, and the time shows the real clock. The script
# stops at the first step that fails and goes back to 1300 MHz when it ends.
#
# Settings (put them before "sh -s"):
#   RISK=1    allow clocks above 1700 MHz (untested territory)
#   STEPS     clocks to try in MHz, lowest first (default 1700 to 2000)
#   ROUNDS    rounds per step, about 2 seconds each (default 10)
#   OCDIR     folder with oc.sh (default /root/mt7981-oc-kit)
#   COOL      wait until the CPU is below this many degrees C before each
#             step (default 68; the module refuses to start at 70)

set -u

STEPS=${STEPS:-1700 1740 1780 1800 1820 1840 1860 1880 1900 1920 1940 1960 1980 2000}
ROUNDS=${ROUNDS:-10}
OCDIR=${OCDIR:-/root/mt7981-oc-kit}
RISK=${RISK:-0}
COOL=${COOL:-68}
SYS=${SYS:-/sys}
STATE=$SYS/module/mt7981_oc_hold/parameters/state
work=/tmp/mt7981-ladder.$$
passed=
summary=
base=0

log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }

# Centiseconds since boot. "1${x}-100" avoids octal parsing of e.g. "08".
now_cs() {
	read -r up _ </proc/uptime
	echo $(( ${up%.*} * 100 + 1${up#*.} - 100 ))
}

tz=
for z in "$SYS"/class/thermal/thermal_zone*; do
	[ -r "$z/type" ] && [ "$(cat "$z/type")" = cpu-thermal ] && tz=$z/temp
done
temp() { echo $(( $(cat "$tz") / 1000 )); }

oc() { FROM_FLASHED=1 sh "$OCDIR/oc.sh" "$@" >"$work/oc.log" 2>&1 </dev/null; }
state() { jsonfilter -i "$STATE" -e "@.$1" 2>/dev/null; }

cleanup() {
	trap - EXIT
	trap '' PIPE HUP INT TERM
	if oc 1300; then log "Now at 1300 MHz. Reboot to return to your flashed clock."
	else log "Could not confirm 1300 MHz. Power-cycle the router."; fi
	rm -rf "$work"
}
die() { log "STOP: $*"; exit 1; }

finish() {
	log "Summary (1300 MHz: fastest round $((base * 10)) ms):"
	printf '%s' "$summary"
	if [ -n "$passed" ]; then log "Highest step that passed: $passed MHz"
	else log "No step passed."; fi
	exit "$1"
}
fail() { log "FAIL at $*"; finish 1; }

# ------------------------------------------------------------------ checks

mkdir -p "$work" || exit 1
[ -n "$tz" ] || { log "STOP: no cpu-thermal sensor found"; rm -rf "$work"; exit 1; }
[ -f "$OCDIR/oc.sh" ] || { log "STOP: oc.sh is not in $OCDIR"; rm -rf "$work"; exit 1; }

# From a flashed overclock, this first switches to 1300 MHz in RAM.
log "Switching to 1300 MHz in RAM for the reference..."
if ! oc 1300; then
	cat "$work/oc.log"
	log "STOP: the router could not be set to 1300 MHz. Nothing was tested."
	rm -rf "$work"
	exit 1
fi
trap cleanup EXIT
# A closed SSH session raises SIGPIPE on the next write, not a hangup.
trap 'exit 130' HUP INT TERM PIPE

log "1300 MHz confirmed. CPU at $(temp) C. Steps: $STEPS"
log "If the output stops for over 30 seconds, the router froze at the last clock shown: power-cycle it."

# ---------------------------------------------------------------- workload

dd if=/dev/urandom of="$work/block" bs=1024 count=128 2>/dev/null

# Sets $elapsed (centiseconds) and $bad (cores with a wrong result).
round() {
	start=$(now_cs)
	for n in 1 2; do
		# shellcheck disable=SC2086
		sha256sum $files >"$work/out.$n" 2>&1 &
	done
	wait
	elapsed=$(( $(now_cs) - start ))
	[ "$elapsed" -gt 0 ] || elapsed=1
	bad=0
	for n in 1 2; do
		sum=$(sha256sum <"$work/out.$n")
		[ -n "$ref" ] || ref=$sum
		[ "$sum" = "$ref" ] || bad=$((bad + 1))
	done
}

# Runs $2 rounds at clock $1. Sets $best (fastest round) and $hot (peak C).
rounds() {
	best=
	hot=0
	r=1
	while [ "$r" -le "$2" ]; do
		round
		t=$(temp)
		[ "$t" -le "$hot" ] || hot=$t
		log "  $1 MHz round $r/$2: $((elapsed * 10)) ms, results $((2 - bad))/2 correct, CPU $t C"
		[ "$bad" -eq 0 ] || fail "$1 MHz: wrong result on $bad of 2 cores"
		if [ "$1" != 1300 ] && [ "$(state active)" != true ]; then
			fail "$1 MHz: the module went back to 1300 MHz ($(state reason))"
		fi
		if [ -z "$best" ] || [ "$elapsed" -lt "$best" ]; then best=$elapsed; fi
		r=$((r + 1))
	done
}

# Size the work so that one round takes about 2 seconds at 1300 MHz.
files="$work/block"
count=1
while :; do
	ref=
	round
	[ "$elapsed" -lt 25 ] || break
	files="$files $files"
	count=$((count * 2))
	[ "$count" -lt 8192 ] || break
done
target=$(( count * 200 / elapsed + 1 ))
files=
i=0
while [ "$i" -lt "$target" ]; do files="$files $work/block"; i=$((i + 1)); done
ref=

log "=== 1300 MHz: reference results and speed"
rounds 1300 5
base=$best

# ------------------------------------------------------------------ ladder

for f in $STEPS; do
	if [ "$f" -gt 1700 ] && [ "$RISK" != 1 ]; then
		log "Stopping before $f MHz: put RISK=1 before 'sh -s' to go above 1700."
		break
	fi
	oc 1300 || die "could not return to 1300 MHz before the next step"
	waited=0
	while [ "$(temp)" -ge "$COOL" ]; do
		[ "$waited" -lt 180 ] || die "the CPU stays at $(temp) C at stock; it needs better cooling"
		log "  cooling down: $(temp) C, waiting for less than $COOL C"
		sleep 10
		waited=$((waited + 10))
	done

	log "=== $f MHz: switching"
	# The timer returns the router to 1300 MHz even if this script is cut off.
	if [ "$f" -gt 1700 ]; then oc "$f" 600 --risk; else oc "$f" 600; fi || {
		cat "$work/oc.log"
		fail "$f MHz: the clock could not be set"
	}
	rounds "$f" "$ROUNDS"

	real=$(( 1300 * base / best ))
	line="  $f MHz: fastest round $((best * 10)) ms, runs like $real MHz, peak $hot C"
	log "$line"
	[ $((real * 100)) -ge $((f * 98)) ] ||
		fail "$f MHz: no real gain, it only runs like $real MHz"
	summary="$summary$line
"
	passed=$f
done

finish 0
