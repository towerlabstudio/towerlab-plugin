#!/usr/bin/env bash
set -e

cd "$(dirname "$0")/.."
echo "return false" > src/debug.luau
rojo build plugin.project.json -o TowerLab.rbxm
echo "Build completed!"
echo "return true" > src/debug.luau
