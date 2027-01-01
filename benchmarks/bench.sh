#!/bin/sh
# Runs on the router. Prints "RESULT,<router>,<test>,<cores>,<repeat>,<value>"
# lines (bytes per second; x25519: operations per second) plus progress.
# Needs: apk add openssl-util
# Settings: SECS (seconds per test, default 2), REPEATS (default 3),
#           NAME (the router's name in the results, default its hostname)
SECS=${SECS:-2}
REPEATS=${REPEATS:-3}
export OPENSSL_CONF=/dev/null
name=${NAME:-$(cat /proc/sys/kernel/hostname)}
cores=$(grep -c ^processor /proc/cpuinfo)

temp() {
	for z in /sys/class/thermal/thermal_zone*; do
		[ -r "$z/temp" ] && { echo "$(( $(cat "$z/temp") / 1000 )) C"; return; }
	done
	echo "no sensor"
}
now_cs() { read -r up _ </proc/uptime; echo $(( ${up%.*} * 100 + 1${up#*.} - 100 )); }

# Shows bytes per second as MB/s; key exchanges stay as operations per second.
show() { awk -v t="$1" -v v="$2" 'BEGIN {if (t == "x25519") printf "%.0f per second", v; else printf "%.0f MB/s", v / 1000000}'; }

# speed <test name> <cores> <repeat> <openssl speed arguments>
speed() {
	t=$1; c=$2; r=$3; shift 3
	m=; [ "$c" = 1 ] || m="-multi $c"
	# The last +F line is the total; field 5 for key exchange, last for ciphers.
	# shellcheck disable=SC2086
	v=$(openssl speed -elapsed -mr -seconds "$SECS" -bytes 16384 $m "$@" 2>/dev/null </dev/null |
		grep '^+F' | tail -n 1 | awk -F: '/^\+F5/ {print $4; next} {print $NF}')
	if [ -z "$v" ]; then echo "$name  round $r/$REPEATS  $t, $c core(s): FAILED"; return; fi
	echo "$name  round $r/$REPEATS  $t, $c core(s): $(show "$t" "$v")"
	echo "RESULT,$name,$t,$c,$r,$v"
}

command -v openssl >/dev/null || { echo "$name: openssl is missing. Install it with: apk add openssl-util"; exit 1; }
echo "$name: $cores cores, $(temp), starting"
r=1
while [ "$r" -le "$REPEATS" ]; do
	for c in 1 "$cores"; do
		speed chacha20-poly1305 "$c" "$r" -evp ChaCha20-Poly1305
		speed aes-256-gcm "$c" "$r" -evp AES-256-GCM
		speed sha256 "$c" "$r" -evp SHA256
		speed x25519 "$c" "$r" ecdhx25519
	done
	# 2 GiB of zeros through a 4 MiB buffer: larger than the cache, so it is RAM speed.
	s=$(now_cs)
	if dd if=/dev/zero of=/dev/null bs=4194304 count=512 2>/dev/null; then
		e=$(( $(now_cs) - s )); [ "$e" -gt 0 ] || e=1
		v=$(( 214748364800 / e ))
		echo "$name  round $r/$REPEATS  memory-write, 1 core(s): $(show memory-write "$v")"
		echo "RESULT,$name,memory-write,1,$r,$v"
	fi
	r=$((r + 1))
done
echo "$name: done, $(temp)"
