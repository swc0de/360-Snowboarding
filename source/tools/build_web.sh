#!/bin/sh
# Builds 360_Snowboarding.html at the top of the repository: the whole game in one page, which runs by opening it.
# Also builds cloudflare/, the same game as a small website of files under 25 MB each, to upload to a web host.
# Needs Godot 4.6.3 with its web export templates, and python3. Usage: tools/build_web.sh [godot binary]
set -e
G=${1:-${GODOT:-godot}}
cd "$(dirname "$0")/.."
rm -rf build/web
mkdir -p build/web
"$G" --headless --path . --import
"$G" --headless --path . --export-release Web build/web/game.html
test -s build/web/game.pck
"$G" --headless --path . --script res://tools/make_notices.gd -- "$PWD/build/web/LICENCES.txt"
python3 tools/pack_web.py build/web ../360_Snowboarding.html
python3 tools/pack_web.py build/web ../cloudflare
