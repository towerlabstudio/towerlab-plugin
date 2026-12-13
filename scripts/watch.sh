#!/usr/bin/env bash
set -e

echo "return true" > ../src/debug.luau
rojo build plugin.project.json --plugin TowerLab.rbxm --watch
