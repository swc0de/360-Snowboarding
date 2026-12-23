#!/bin/sh
# Runs every check in parallel. Usage: tests/run.sh [godot binary]
G=${1:-${GODOT:-godot}}
cd "$(dirname "$0")/.." || exit 1
"$G" --headless --path . --import >/dev/null 2>&1
O=$(mktemp -d)
# Each check gets its own settings folder, so they neither clash nor touch yours.
go() { name=$1; shift; (XDG_DATA_HOME="$O/home_$name" "$G" --headless --path . "$@" >"$O/$name" 2>&1; echo $? >"$O/$name.code") & }
for s in speeds carving jumping landing slope solid tricks falls; do go "$s" --script res://tests/measure.gd -- $s; done
go play --fixed-fps 60 res://tests/play.tscn
go novice --script res://tests/novice.gd
go route --script res://tests/route.gd
go switch --fixed-fps 60 --script res://tests/switch.gd
go novice_e --script res://tests/novice.gd -- emberwood
go soak0_e --script res://tests/soak.gd -- 0 emberwood
go soak5_e --script res://tests/soak.gd -- 5 emberwood
go race --script res://tests/race.gd
go soak0 --script res://tests/soak.gd -- 0
go soak5 --script res://tests/soak.gd -- 5
wait
bad=0
for s in speeds carving jumping landing slope solid tricks falls play switch route race novice novice_e soak0 soak5 soak0_e soak5_e; do
	echo "== $s"
	grep -vE '^(Godot Engine|WARNING|ERROR: .*still in use|   at:|$)' "$O/$s"
	[ "$(cat "$O/$s.code")" = 0 ] || bad=1
	if grep -q 'SCRIPT ERROR' "$O/$s"; then bad=1; fi
done
rm -r "$O"
[ $bad = 0 ] && echo "ALL PASS" || echo "SOMETHING FAILED"
exit $bad
