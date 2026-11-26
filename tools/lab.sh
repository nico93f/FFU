#!/usr/bin/env bash
# FOR A PERSON, NOT AN AGENT: open the alien lab in a normal window, with
# sound. Make aliens by hand, and recipes that make many of them.
#
#   tools/lab.sh                               the lab, on a random alien
#   tools/lab.sh --lab-seed=42                 starting on the kit's alien 42
#   tools/lab.sh --lab-recipe=giants-with-one-eye
#                                              with a recipe open
#
# Saved aliens go to aliens/singles/, recipes to aliens/recipes/. The
# controls and shortcuts are in docs/specs/06-alien-lab.md, "As built".
#
# Agents must not run this. It opens a window on the user's desktop and plays
# through their speakers. To look, use
# tools/shot.sh --arg lab-seed=7 res://src/lab/lab.tscn
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
	sed -n '2,15p' "$0"
	exit 0
fi

import_project || exit 1
options=()
for arg in "$@"; do
	[[ "$arg" != "--" ]] && options+=("$arg")
done
exec "$GODOT" --path . res://src/lab/lab.tscn -- "${options[@]}"
