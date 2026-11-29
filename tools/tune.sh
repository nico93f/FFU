#!/usr/bin/env bash
# The tuning file of desk mode (docs/desk-mode.md), against the code:
#
#   tools/tune.sh diff [FILE]   what the tuning file sets that differs from the
#                               code's defaults, by file and name, written as
#                               the code writes them: what to bake in
#   tools/tune.sh new [FILE]    a fresh tuning file, every tunable number at its
#                               default with its comment from the code (an old
#                               one is kept as FILE.bak)
#   tools/tune.sh list          every tunable number, by group, with its default
#
# FILE is res://tuning.ini (tuning.ini here) unless given, as a res:// path
# or a path in this checkout. The game reads it only when started with
# --tune (tools/play.sh --tune).
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

command="${1:-}"
file="${2:-res://tuning.ini}"
case "$command" in
	diff | new | list) ;;
	-h | --help | "") sed -n '2,14p' "$0"; exit 0 ;;
	*) echo "unknown command: $command (see --help)" >&2; exit 2 ;;
esac
[[ $file == res://* ]] || file="res://${file#./}"

import_project || exit 1
out="$("$GODOT" --headless --path . -s res://dev/tune.gd -- "$command" "$file" 2>&1)"
code=$?
grep -vE '^(Godot Engine|Initialize godot-rust|$)' <<<"$out" | without_exit_leak_warning
if [[ $code -ne 0 ]] || grep -qE "$ERROR_PATTERN" <<<"$out"; then
	exit 1
fi
