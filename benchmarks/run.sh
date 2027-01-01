#!/bin/sh
# Benchmarks one or more routers at the same time, from your computer:
#   sh run.sh 192.168.1.1 [192.168.1.2 ...]
# Settings, put before "sh": SECS (seconds per test, default 2), REPEATS (default 3).
# Every result ends up in bench-results.csv. Nothing stays on the router.
cd "$(dirname "$0")" || exit 1
[ "$#" -gt 0 ] || { echo "Usage: sh run.sh ROUTER-IP [ROUTER-IP ...]"; exit 1; }
rm -f ./*.log
for ip in "$@"; do
	(ssh "root@$ip" "SECS=${SECS:-2} REPEATS=${REPEATS:-3} sh -s" < bench.sh | tee "$ip.log" | grep --line-buffered -v '^RESULT'
	[ -s "$ip.log" ] || echo "$ip: could not connect") &
done
wait
{ echo "router,test,cores,repeat,value"; cat ./*.log | sed -n 's/^RESULT,//p'; } > bench-results.csv
echo
echo "$(( $(wc -l < bench-results.csv) - 1 )) results saved in $(pwd)/bench-results.csv"
