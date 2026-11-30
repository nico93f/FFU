#!/usr/bin/env bash
# Levels: the places the game is played in (docs/level-kit.md). A level is
# drawn as a scene in Godot's editor and loaded by the game as data, a .json
# file beside the scene. This works on them without the editor open.
#
#   tools/level.sh list                    every level the game can load
#   tools/level.sh new NAME                a level of your own to draw:
#                                          my_levels/NAME.tscn (open it in
#                                          Godot's editor) and NAME.json, from
#                                          the kit's starter (a small hall
#                                          with a stage and the studio)
#   tools/level.sh new NAME --from playground
#                                          the same, from a level by its name
#                                          (playground, shady_club, starter,
#                                          one of your own) or its file
#   tools/level.sh new-studio NAME         a studio of your own to draw:
#                                          my_levels/studios/NAME.tscn and
#                                          NAME.json, from the game's studio
#                                          (--from STUDIO: another); a club's
#                                          studio piece opens onto it when its
#                                          Room says NAME
#   tools/level.sh check NAME              what is wrong with a level, and
#                                          how long its run is
#   tools/level.sh save my_levels/NAME.tscn
#                                          write a scene's data (NAME.json
#                                          beside it): what saving the scene
#                                          in the editor does anyway
#   tools/level.sh scene LEVEL.json SCENE.tscn [GRID]
#                                          any level's data as a scene (never
#                                          over one that is there), its
#                                          folders made again from each
#                                          piece's "group"
#   tools/level.sh tidy LEVEL.json         write a level's file again the
#                                          kit's way (every field, a piece a
#                                          line)
#   tools/level.sh kit                     remake the shelf of pieces,
#                                          levels/kit/ (after adding a kind)
#   tools/level.sh edit                    FOR A PERSON: open Godot's editor
#                                          on this project
#   tools/level.sh editor-check SCENE.tscn Godot's editor with no window, the
#                                          scene open in it for a few seconds:
#                                          what the level drew there, how many
#                                          pieces a click selects, and any
#                                          error (what an agent can check of
#                                          the editor's side; with
#                                          LEVEL_KIT_OPEN_STUDIO=1 a club's
#                                          "Open this studio" is pressed)
#
# To walk a level: `tools/play.sh --level=NAME` (a person), or in the editor
# with its scene open, F6. An agent looks with
# `tools/shot.sh --arg level=NAME res://dev/rave.tscn`.
#
# The game's own levels are in levels/; yours are in my_levels/ and are
# yours: `new` never writes over one, and agents never edit them.
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

# (LEVEL_OWN_DIR moves "yours" elsewhere: the tests' way to try `new` and
# `new-studio` without writing into my_levels/.)
OWN="${LEVEL_OWN_DIR:-my_levels}"
GAME="levels"
STUDIOS="studios"

usage() {
	sed -n '2,54p' "$0"
}

# Run the level tool's scene headless with the options given; its `level:`
# lines are what it has to say.
run_tool() {
	local out code
	import_project || return 1
	out="$("$GODOT" --headless --path . res://dev/level_tool.tscn -- "$@" 2>&1 | without_exit_leak_warning)"
	code=$?
	grep -E '^level:' <<<"$out"
	if grep -qE "$ERROR_PATTERN" <<<"$out"; then
		grep -E -A2 "$ERROR_PATTERN" <<<"$out" >&2
		return 1
	fi
	if grep -q '^level: FAILED' <<<"$out"; then
		return 1
	fi
	return $code
}

# The file of a level given by its name or its file.
file_of() {
	local asked="$1" folder
	if [[ "$asked" == */* || "$asked" == *.json ]]; then
		[[ -f "$asked" ]] && echo "$asked"
		return
	fi
	for folder in "$OWN" "$GAME"; do
		if [[ -f "$folder/$asked.json" ]]; then
			echo "$folder/$asked.json"
			return
		fi
	done
}

# The file of a studio given by its name or its file.
studio_file_of() {
	local asked="$1" folder
	if [[ "$asked" == */* || "$asked" == *.json ]]; then
		[[ -f "$asked" ]] && echo "$asked"
		return
	fi
	for folder in "$OWN/$STUDIOS" "$GAME/$STUDIOS"; do
		if [[ -f "$folder/$asked.json" ]]; then
			echo "$folder/$asked.json"
			return
		fi
	done
}

command="${1:-}"
[[ $# -gt 0 ]] && shift
case "$command" in
	list)
		for folder in "$GAME" "$OWN" "$GAME/$STUDIOS" "$OWN/$STUDIOS"; do
			for file in "$folder"/*.json; do
				[[ -f "$file" ]] || continue
				name="$(basename "$file" .json)"
				title="$(sed -n 's/^\t"name": "\(.*\)",$/\1/p' "$file" | head -1)"
				printf '%-18s %-28s %s\n' "$name" "$title" "$file"
			done
		done
		;;
	new-studio)
		name="${1:-}"
		from="studio"
		[[ "${2:-}" == "--from" ]] && from="${3:-studio}"
		if [[ -z "$name" || "$name" == -* ]]; then
			echo "tools/level.sh new-studio NAME [--from STUDIO]" >&2
			exit 2
		fi
		if [[ ! "$name" =~ ^[a-z0-9_]+$ ]]; then
			echo "a studio's file name is small letters, digits and _ (my_studio): $name" >&2
			exit 2
		fi
		source_file="$(studio_file_of "$from")"
		if [[ -z "$source_file" ]]; then
			echo "there is no studio $from (tools/level.sh list)" >&2
			exit 1
		fi
		where="$OWN/$STUDIOS"
		if [[ -e "$where/$name.tscn" || -e "$where/$name.json" ]]; then
			echo "$where/$name is there already: it is yours, and is not written over" >&2
			exit 1
		fi
		mkdir -p "$where"
		cp "$source_file" "$where/$name.json"
		run_tool "--level-scene=$where/$name.json,$where/$name.tscn,0.05" || exit 1
		echo "open $where/$name.tscn in Godot's editor (tools/level.sh edit); walk it with F6 there."
		echo "To put it in a club: in the club's scene select the studio piece and set Room to $name."
		;;
	new)
		name="${1:-}"
		from="starter"
		[[ "${2:-}" == "--from" ]] && from="${3:-starter}"
		if [[ -z "$name" || "$name" == -* ]]; then
			echo "tools/level.sh new NAME [--from LEVEL]" >&2
			exit 2
		fi
		if [[ ! "$name" =~ ^[a-z0-9_]+$ ]]; then
			echo "a level's file name is small letters, digits and _ (my_club): $name" >&2
			exit 2
		fi
		source_file="$(file_of "$from")"
		if [[ -z "$source_file" ]]; then
			echo "there is no level $from (tools/level.sh list)" >&2
			exit 1
		fi
		if [[ -e "$OWN/$name.tscn" || -e "$OWN/$name.json" ]]; then
			echo "$OWN/$name is there already: it is yours, and is not written over" >&2
			exit 1
		fi
		mkdir -p "$OWN"
		# The playground was drawn on a finer grid than a new level is.
		grid=0.5
		[[ "$from" != "starter" ]] && grid=0.1
		cp "$source_file" "$OWN/$name.json"
		run_tool "--level-scene=$OWN/$name.json,$OWN/$name.tscn,$grid" || exit 1
		echo "open $OWN/$name.tscn in Godot's editor (tools/level.sh edit); walk it with F6 there,"
		echo "or with tools/play.sh --level=$name"
		;;
	check)
		[[ -n "${1:-}" ]] || { echo "tools/level.sh check NAME" >&2; exit 2; }
		run_tool "--level-check=$1"
		;;
	save)
		scene="${1:-}"
		[[ -f "$scene" ]] || { echo "tools/level.sh save SCENE.tscn [DATA.json]" >&2; exit 2; }
		data="${2:-${scene%.tscn}.json}"
		run_tool "--level-data=$scene,$data"
		;;
	scene)
		[[ -f "${1:-}" && -n "${2:-}" ]] || { echo "tools/level.sh scene LEVEL.json SCENE.tscn [GRID]" >&2; exit 2; }
		run_tool "--level-scene=$1,$2,${3:-0.5}"
		;;
	tidy)
		[[ -f "${1:-}" ]] || { echo "tools/level.sh tidy LEVEL.json" >&2; exit 2; }
		run_tool "--level-tidy=$1"
		;;
	kit)
		run_tool "--level-kit=$GAME/kit"
		;;
	edit)
		import_project || exit 1
		exec "$GODOT" --editor --path .
		;;
	editor-check)
		# Godot's editor itself, with no window, on this project with a level's
		# scene open for a few seconds: the kit's scripts run as they do while
		# drawing. Says what the level's scene drew, and fails on any error.
		scene="${1:-}"
		[[ -f "$scene" ]] || { echo "tools/level.sh editor-check SCENE.tscn" >&2; exit 2; }
		import_project || exit 1
		out="$(LEVEL_KIT_REPORT=1 timeout -k 10 180 "$GODOT" --headless --editor --path . \
			--quit-after 900 "res://$scene" 2>&1 | without_exit_leak_warning)"
		grep -E '^level:' <<<"$out"
		if grep -qE "$ERROR_PATTERN" <<<"$out"; then
			grep -E -A2 "$ERROR_PATTERN" <<<"$out" >&2
			exit 1
		fi
		if ! grep -q '^level: drawn in the editor' <<<"$out"; then
			echo "the editor opened, but the level's scene drew nothing" >&2
			exit 1
		fi
		# Every piece is selected by a click on it in the 3D view.
		if grep -q '^level: in the editor, a click selects .* (not ' <<<"$out"; then
			echo "a click in the 3D view does not select every piece" >&2
			exit 1
		fi
		;;
	-h | --help | "")
		usage
		;;
	*)
		echo "unknown command: $command" >&2
		usage >&2
		exit 2
		;;
esac
