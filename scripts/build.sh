#!/bin/sh

set -e

rojo sourcemap default.project.json -o sourcemap.json

ROBLOX_DEV=false darklua process --config .darklua.json src/ build/
rojo build build.project.json -o GAME.rbxl