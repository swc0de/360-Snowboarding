#!/bin/sh
# Builds build/windows/Coldline.exe and a zip of it.
# Needs Godot 4.6.3 with its Windows export templates. Usage: tools/build_windows.sh [godot binary]
set -e
G=${1:-${GODOT:-godot}}
cd "$(dirname "$0")/.."
mkdir -p build/windows
rm -f build/windows/Coldline.exe build/Coldline-windows.zip
"$G" --headless --path . --import
"$G" --headless --path . --export-release Windows build/windows/Coldline.exe
test -s build/windows/Coldline.exe
cd build/windows && zip -9 -q ../Coldline-windows.zip Coldline.exe
ls -l ../Coldline-windows.zip Coldline.exe
