#!/usr/bin/env bash
# Render the full songs the sessions wrote, whole and without the per-track
# numbers, and print how loud each entry is (loudness.py), to iterate on.
#
#   auditions/2026-11-28-full-house-techno/check.sh back-room-piano squelch
#
# The pictures go to .shots/audio/full-<name>.*; read them.
set -uo pipefail
here="$(dirname "$0")"
for name in "$@"; do
	song=".shots/full-house-techno/$name.json"
	echo "== $name"
	nice tools/render.sh --song "$song" --name "full-$name" --no-stats 2>&1 | grep -E "^song:|^master:|^energy:"
	python3 "$here/loudness.py" "$song" ".shots/audio/full-$name.wav"
done
