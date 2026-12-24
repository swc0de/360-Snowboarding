#!/bin/bash
# Runs every check, four at a time. Usage: tests/run.sh [godot binary] [name pattern]
G=${1:-${GODOT:-godot}}
cd "$(dirname "$0")/.." || exit 1
"$G" --headless --path . --import >/dev/null 2>&1
O=$(mktemp -d)
export G O
# Each check gets its own settings folder, so they neither clash nor touch yours.
one() {
	name=$1; shift
	XDG_DATA_HOME="$O/home_$name" timeout 600 "$G" --headless --path . "$@" >"$O/$name" 2>&1
	echo $? >"$O/$name.code"
}
export -f one
jobs() {
	for c in emberwood lanternfall glassthroat kilowatt whiteroom blackvent deadlode wreckwater; do echo "race_$c --script res://tests/race.gd -- $c 8"; done
	echo "boards --script res://tests/boards.gd"
	echo "play --fixed-fps 60 res://tests/play.tscn"
	for m in single versus; do echo "championship_$m --fixed-fps 60 --script res://tests/championship.gd -- $m"; done
	for c in emberwood lanternfall glassthroat kilowatt whiteroom blackvent deadlode wreckwater scrapyard; do echo "rivals_$c --script res://tests/rivals.gd -- $c 2"; done
	for m in walk modes courses; do echo "menu_$m --fixed-fps 60 --script res://tests/switch.gd -- $m"; done
	for m in time tricks gates training versus; do echo "mode_$m --fixed-fps 60 res://tests/modes.tscn -- $m"; done
	# Every course: main line and shortcut, a beginner, and riders with random hands.
	for c in emberwood lanternfall glassthroat kilowatt whiteroom blackvent deadlode wreckwater scrapyard proving; do
		[ $c = proving ] || echo "route_$c --script res://tests/route.gd -- $c"
		echo "novice_$c --script res://tests/novice.gd -- $c"
		echo "soak0_$c --script res://tests/soak.gd -- 0 $c"
		echo "soak5_$c --script res://tests/soak.gd -- 5 $c"
	done
	# The whole of every course in the real game, on each device.
	for c in emberwood lanternfall glassthroat kilowatt whiteroom blackvent deadlode wreckwater scrapyard proving; do
		for d in keys pad; do echo "finish_${c}_$d --fixed-fps 60 --script res://tests/finish.gd -- $c $d"; done
	done
	echo "saves --script res://tests/saves.gd"
	echo "sounds --script res://tests/sounds.gd"
	echo "options --fixed-fps 60 --script res://tests/options.gd"
	echo "gates --script res://tests/gates.gd"
	echo "placement --script res://tests/placement.gd"
	echo "pipe --script res://tests/pipe.gd"
	for s in speeds carving jumping landing slope solid tricks falls; do echo "$s --script res://tests/measure.gd -- $s"; done
}
LIST=$(jobs | grep -E -- "${2:-.}")
echo "$LIST" | xargs -P 4 -d '\n' -I{} bash -c 'one {}'
bad=""
for s in $(echo "$LIST" | cut -d' ' -f1); do
	echo "== $s"
	grep -vE '^(Godot Engine|WARNING|ERROR: .*still in use|ERROR: .*leaked at exit|   at:|$)' "$O/$s"
	if [ "$(cat "$O/$s.code")" != 0 ] || grep -q 'SCRIPT ERROR' "$O/$s"; then bad="$bad $s"; fi
done
rm -r "$O"
[ -z "$bad" ] && echo "ALL PASS" || echo "FAILED:$bad"
[ -z "$bad" ]
