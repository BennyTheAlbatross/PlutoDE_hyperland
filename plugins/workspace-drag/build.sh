#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
g++ -std=c++23 -O2 -Wall -Wextra test-motion.cpp -o build/test-motion
./build/test-motion
# Must match the installed Hyprland headers and runtime ABI.
g++ -std=c++23 -shared -fPIC -O2 -Wall -Wextra $(pkg-config --cflags hyprland lua) bridge.cpp -o build/pluto-workspace-drag.so
