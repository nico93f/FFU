#!/usr/bin/env bash
# FOR A PERSON, NOT AN AGENT: run the game in a normal window, with sound.
#
#   tools/play.sh                              the game
#   tools/play.sh res://some/scene.tscn        one scene
#
# Agents must not run this. It opens a window on the user's desktop and plays
# through their speakers. To look, use tools/shot.sh; to check sound, use
# tools/render.sh.
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
	sed -n '2,9p' "$0"
	exit 0
fi

import_project || exit 1
exec "$GODOT" --path . "$@"
