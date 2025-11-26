#!/bin/sh

set -e

rojo serve build.project.json \
    & rojo sourcemap default.project.json -o sourcemap.json --watch \
    & darklua process --config .darklua.json --watch src/ build/