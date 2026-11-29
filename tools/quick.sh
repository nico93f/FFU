#!/usr/bin/env bash
# The quick "will the game still start" check, for working at the desk: in
# seconds, not the minutes of tools/check.sh. It does what the full check's
# first steps do, the same way, and no tests:
#
#   1. reformats the GDScript files that changed (as tools/check.sh --fix
#      does, but only those: what git sees as changed or new under src/,
#      dev/ and tests/), then lints them;
#   2. builds the audio extension if anything under audio/ is newer than it
#      (as every tool does), and refreshes the import cache;
#   3. loads every script and scene (tools/check.sh's "load every script and
#      scene": a parse error, an unknown class_name or a broken scene fails);
#   4. at the same time, starts the game headless and lets it run for a few
#      seconds (BOOT_SECONDS), failing on any error it prints: a script that
#      parses can still die in _ready or in its first frames.
#
#   tools/quick.sh           the above
#   tools/quick.sh --all     format and lint every file, as tools/check.sh
#   tools/quick.sh --check   do not reformat, only say what would change
#
# It does not run the tests (Godot's or Rust's), Clippy, the licence check or
# the listening page's checks: tools/check.sh is still the gate before a
# merge.
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

BOOT_SECONDS="${BOOT_SECONDS:-3}"
all=0
fix=1
while [[ $# -gt 0 ]]; do
	case "$1" in
		--all) all=1; shift ;;
		--check) fix=0; shift ;;
		-h | --help) sed -n '2,22p' "$0"; exit 0 ;;
		*) echo "unknown argument: $1 (see --help)" >&2; exit 2 ;;
	esac
done

started="$EPOCHREALTIME"
work="$(mktemp -d "${TMPDIR:-/tmp}/f-project-quick.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT

# The GDScript files git sees as changed, added or new (not deleted).
changed_gd() {
	git status --porcelain --untracked-files=all -- "${GD_DIRS[@]}" |
		awk '$1 != "D" { path = $NF; if (path ~ /\.gd$/) print path }'
}

# Formatting and lint of what changed (or of everything, --all).
style() {
	local files=()
	if [[ $all -eq 1 ]]; then
		files=("${GD_DIRS[@]}")
	else
		mapfile -t files < <(changed_gd)
		local existing=()
		for file in "${files[@]}"; do
			[[ -f $file ]] && existing+=("$file")
		done
		files=("${existing[@]}")
	fi
	if [[ ${#files[@]} -eq 0 ]]; then
		echo "no GDScript changed"
		return 0
	fi
	if [[ $all -eq 1 ]]; then
		echo "every file in ${GD_DIRS[*]}"
	else
		echo "${#files[@]} changed: ${files[*]}"
	fi
	if [[ $fix -eq 1 ]]; then
		gdformat "${files[@]}" || return 1
	else
		gdformat --check "${files[@]}" || return 1
	fi
	local lint code
	lint="$(gdlint "${files[@]}" 2>&1)"
	code=$?
	grep -v '^Success' <<<"$lint"
	return "$code"
}

# The game, headless, for BOOT_SECONDS: what it prints is looked at as the
# tests' output is (tools/_lib.sh's ERROR_PATTERN).
boot() {
	local out code
	out="$(timeout -k 5 120 "$GODOT" --headless --path . -s res://dev/boot.gd -- \
		"--boot-seconds=$BOOT_SECONDS" 2>&1)"
	code=$?
	if [[ $code -ne 0 ]] || grep -qE "$ERROR_PATTERN" <<<"$out" || ! grep -q '^boot: ran ' <<<"$out"; then
		echo "$out" | grep -vE '^(Godot Engine|$)'
		[[ $code -ne 0 ]] && echo "(exit code $code)"
		return 1
	fi
	grep '^boot: ' <<<"$out"
}

# Runs a step in the background; its output, exit code and time go to files.
steps=()
start() {
	local index="${#steps[@]}"
	steps+=("$1")
	shift
	{
		local from="$EPOCHREALTIME"
		"$@" >"$work/$index.out" 2>&1
		echo "$?" >"$work/$index.code"
		awk -v a="$from" -v b="$EPOCHREALTIME" 'BEGIN { printf "%.1f", b - a }' >"$work/$index.time"
	} &
}

start "format and lint$([[ $all -eq 1 ]] || echo " what changed")" style
start "build the extension if audio/ changed, and import" import_project
wait "$!"
if [[ "$(cat "$work/1.code")" -eq 0 ]]; then
	start "load every script and scene" load_all
	start "start the game for $BOOT_SECONDS s" boot
fi
wait

status=0
for index in "${!steps[@]}"; do
	echo "== ${steps[$index]} ($(cat "$work/$index.time") s)"
	cat "$work/$index.out"
	if [[ "$(cat "$work/$index.code")" -ne 0 ]]; then
		status=1
		echo "-- failed"
	fi
done
[[ ${#steps[@]} -lt 4 ]] && status=1 && echo "-- so the game was neither loaded nor started"
took="$(awk -v a="$started" -v b="$EPOCHREALTIME" 'BEGIN { printf "%.0f", b - a }')"
if [[ $status -eq 0 ]]; then
	echo "quick check passed in $took s (no tests: tools/check.sh for those)"
else
	echo "quick check FAILED in $took s"
fi
exit "$status"
