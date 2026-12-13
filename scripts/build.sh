#!/usr/bin/env bash
set -e

echo "return false" > ../src/debug.luau
rojo build plugin.project.json -o TowerLab.rbxm
echo "Build completed!"
