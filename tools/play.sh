#!/usr/bin/env bash
# FOR A PERSON, NOT AN AGENT: run the game in a normal window, with sound.
#
#   tools/play.sh                              the game
#   tools/play.sh res://some/scene.tscn        one scene
#   tools/play.sh --aliens=100                 options for the game itself
#                                              (--aliens=N, --alien-seed=N)
#   tools/play.sh --level=shady_club           another place: a level by its
#                                              name (tools/level.sh list) or
#                                              its file; yours are in
#                                              my_levels/ (docs/level-kit.md)
#   tools/play.sh --tune                       live tuning: the numbers in
#                                              tuning.ini, changed while it
#                                              runs (docs/desk-mode.md)
#
# Agents must not run this. It opens a window on the user's desktop and plays
# through their speakers. To look, use tools/shot.sh; to check sound, use
# tools/render.sh.
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
	sed -n '2,18p' "$0"
	exit 0
fi

import_project || exit 1
# A scene goes to Godot; everything else is for the game, which reads what
# comes after "--".
scenes=()
options=()
for arg in "$@"; do
	if [[ "$arg" == res://* ]]; then
		scenes+=("$arg")
	elif [[ "$arg" != "--" ]]; then
		options+=("$arg")
	fi
done
exec "$GODOT" --path . "${scenes[@]}" -- "${options[@]}"
