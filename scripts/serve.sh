#!/usr/bin/env bash
set -e

echo "return true" > ../src/debug.luau
rojo serve default.project.json