#!/bin/sh
# Builds "build/windows/360 Snowboarding.exe" and a zip of it with its notes. The zip is also put at the top
# of the repository, where the front page links to it. (The .exe alone is over GitHub's 100 MB limit.)
# Needs Godot 4.6.3 with its Windows export templates. Usage: tools/build_windows.sh [godot binary]
set -e
G=${1:-${GODOT:-godot}}
cd "$(dirname "$0")/.."
mkdir -p build/windows
EXE="360 Snowboarding.exe"
ZIP=360-Snowboarding-windows.zip
rm -f "build/windows/$EXE" "build/$ZIP"
"$G" --headless --path . --import
"$G" --headless --path . --export-release Windows "build/windows/$EXE"
test -s "build/windows/$EXE"
"$G" --headless --path . --script res://tools/make_notices.gd -- "$PWD/build/windows/LICENCES.txt"
sed 's/$/\r/' tools/player_readme.txt > build/windows/README.txt
cd build/windows && zip -9 -q "../$ZIP" "$EXE" README.txt LICENCES.txt
cp "../$ZIP" "../../../$ZIP"
ls -l "../$ZIP" "$EXE" README.txt LICENCES.txt
