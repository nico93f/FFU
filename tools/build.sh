#!/usr/bin/env bash
# Build the Rust audio extension and put it where Godot loads it from
# (bin/, see groovebox.gdextension). The other tools call this themselves when
# anything under audio/ is newer than the built library; run it by hand after a
# fresh clone or to see compiler output.
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

build_extension
