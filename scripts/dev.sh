#!/usr/bin/env bash
set -e

cd "$(dirname "$0")/.."
echo "return true" > src/debug.luau
rojo build plugin.project.json --plugin TowerLab.rbxm --watch
