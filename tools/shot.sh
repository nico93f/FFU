#!/usr/bin/env bash
# Run the game and save screenshots, so an agent can look at what it built.
#
#   tools/shot.sh                          main scene, frame 30
#   tools/shot.sh --frames 10,60,120       several frames (60 frames = 1 second)
#   tools/shot.sh res://src/foo.tscn       a specific scene
#   tools/shot.sh --out /some/dir          default output dir is .shots/
#   tools/shot.sh --visible                open the window on the current workspace
#   tools/shot.sh --input 10:interact,60:move_forward+,120:move_forward-
#                                          press keys: `frame:action` taps it,
#                                          `action+` holds it, `action-` lets go
#   tools/shot.sh --input 150:interact,170:key=M,180:tap=track:4,190:tap=fold
#                                          `key=NAME` presses a key and
#                                          `tap=ID` clicks something on the
#                                          groovebox by its id (see
#                                          src/ui/panel_layout.gd); both take
#                                          `+` and `-` too. `move=ID` drags
#                                          to something while a tap is held,
#                                          `wheel=ID*-3` turns the wheel
#                                          over it (see dev/capture.gd)
#   tools/shot.sh --input 180:interact,260:tap=keyboard/step:3,300:key=Tab
#                                          an instrument in the room, once
#                                          focused on, is clicked by its name,
#                                          a slash and a part's id.
#                                          `look=300x-40` drags with the right
#                                          button: it turns the camera
#   tools/shot.sh --realtime               run at real speed, so the music and
#                                          the picture stay in step
#   tools/shot.sh --arg lineup-seed=200 res://dev/lineup.tscn
#                                          `--arg name=value` hands the scene
#                                          `--name=value`; the line-up of
#                                          creatures reads a few (dev/lineup.gd)
#   tools/shot.sh --godot --gpu-profile    hand Godot itself a flag (before
#                                          the scene's own): repeatable
#
# Runs at a fixed 60 fps timestep with vsync off, so frame N is always the same
# moment in game time and a run takes far less than real time. Prints the path
# of each PNG written. Silent: the hidden run uses the dummy audio driver, so it
# never plays through the speakers. Only --visible has sound.
#
# The audio engine always runs in real time. Without --realtime the game races
# ahead of it, so anything driven by the music barely moves between frames:
# use --realtime to look at music-driven visuals (60 frames then takes a real
# second, and frame N is no longer exactly the same moment every run).
#
# Godot cannot render in --headless mode, so this needs a real window. Under
# Hyprland the window opens on a hidden special workspace (special:agent, or
# $SHOT_WORKSPACE) and never touches the user's layout or focus. Elsewhere, or
# with --visible, it opens as a normal window.
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

TIMEOUT_SECONDS=120

frames="30"
out=".shots"
scene=""
input=""
extra=()
engine=()
visible=0
realtime=0
while [[ $# -gt 0 ]]; do
	case "$1" in
		--frames) frames="$2"; shift 2 ;;
		--out) out="$2"; shift 2 ;;
		--input) input="$2"; shift 2 ;;
		--arg) extra+=("--$2"); shift 2 ;;
		--godot) engine+=("$2"); shift 2 ;;
		--visible) visible=1; shift ;;
		--realtime) realtime=1; shift ;;
		-h | --help) sed -n '2,49p' "$0"; exit 0 ;;
		*) scene="$1"; shift ;;
	esac
done

import_project || exit 1
mkdir -p "$out" .shots
out="$(realpath "$out")"

cmd=(timeout "$TIMEOUT_SECONDS" "$(command -v "$GODOT")" --path "$PWD" --disable-vsync)
if [[ $realtime -eq 1 ]]; then
	cmd+=(--max-fps 60)
else
	cmd+=(--fixed-fps 60)
fi
[[ $visible -eq 0 ]] && cmd+=(--audio-driver Dummy)
cmd+=("${engine[@]}")
[[ -n "$scene" ]] && cmd+=("$scene")
cmd+=(-- "--shot-dir=$out" "--shot-frames=$frames")
[[ -n "$input" ]] && cmd+=("--shot-input=$input")
cmd+=("${extra[@]}")

log=""
code=2
[[ $visible -eq 0 ]] && { run_hidden "$TIMEOUT_SECONDS"; code=$?; }
if [[ $code -eq 2 && -z "$log" ]]; then
	# Not under Hyprland, --visible, or the hidden start failed.
	[[ $visible -eq 0 ]] && echo "note: opening a visible window" >&2
	log="$("${cmd[@]}" 2>&1)"
	code=$?
fi

# A capture run quits while the music is still playing.
log="$(without_exit_leak_warning <<<"$log")"
# SHOT_LOG=file keeps everything the engine printed (a shader that does not
# compile says why only there).
[[ -n "${SHOT_LOG:-}" ]] && printf '%s\n' "$log" >"$SHOT_LOG"

grep -E '^shot: ' <<<"$log"
if grep -qE "$ERROR_PATTERN" <<<"$log"; then
	echo "engine errors were printed during the run:" >&2
	grep -E -A2 "$ERROR_PATTERN" <<<"$log" >&2
	exit 1
fi
if [[ $code -eq 124 ]]; then
	echo "the game did not finish within ${TIMEOUT_SECONDS}s and was stopped" >&2
	exit 1
fi
if [[ $code -ne 0 ]]; then
	echo "godot exited with code $code" >&2
	echo "$log" >&2
	exit "$code"
fi
grep -qE '^shot: ' <<<"$log" || { echo "no screenshot was written" >&2; echo "$log" >&2; exit 1; }
