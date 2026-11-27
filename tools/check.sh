#!/usr/bin/env bash
# The "is it still healthy" gate: formatting, lint, script errors, tests, for
# both the Godot project and the Rust audio workspace. Run it after every
# change. `tools/check.sh --fix` reformats files first.
#
# The steps run side by side. The audio extension is built and the project
# imported first, since the Godot steps need both; then everything else goes
# at once: the Godot tests (several processes, see tools/test.sh) beside the
# Rust tests (each test binary a process of its own) and the lints. The
# steps that do not mind a busy machine run under `nice`, so that the tests
# that play in real time get the processor first. Each step's output is
# printed whole, in the order below, once all are done.
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

rust() {
	local command="$1"
	shift
	cargo "$command" --quiet --manifest-path "$CARGO_MANIFEST" "$@"
}

# Every test target of the audio engine at once (its library, its binaries,
# each file of tests, its doc tests): one after another they take a minute,
# most of it one file.
rust_tests() {
	rust test -p groovebox-core --no-run || return 1
	local targets
	targets="$(cargo metadata --no-deps --format-version 1 --manifest-path "$CARGO_MANIFEST" |
		python3 -c '
import json, sys
for package in json.load(sys.stdin)["packages"]:
    if package["name"] == "groovebox-core":
        for target in package["targets"]:
            if "lib" in target["kind"]:
                print("--lib --doc")
            elif "bin" in target["kind"] or "test" in target["kind"]:
                print("--%s=%s" % (target["kind"][0], target["name"]))
')" || return 1
	local out pids=() status=0 target index
	out="$(mktemp -d)"
	for target in $targets; do
		rust test -p groovebox-core "$target" >"$out/${#pids[@]}" 2>&1 &
		pids+=("$!")
	done
	for index in "${!pids[@]}"; do
		wait "${pids[$index]}" || status=1
		cat "$out/$index"
	done
	rm -rf "$out"
	return "$status"
}

# The listening page (night package N4): every batch in auditions/ against
# the format, and its server tried on a scratch folder. Only what is wrong
# is printed, and the summary lines: not the notes about audio that has not
# been rendered, nor every passing step. (Its --page-test needs Node and a
# browser, and is not run here.)
auditions() {
	{ tools/audition.sh --check; } | { grep -v '^  note: ' || true; } &&
		{ tools/audition.sh --self-test; } | { grep -v '^ok    ' || true; }
}

if [[ "${1:-}" == "--fix" ]]; then
	gdformat "${GD_DIRS[@]}" || exit 1
	rust fmt --all || exit 1
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/f-project-check.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT
steps=()
started="$EPOCHREALTIME"

# Starts a step in the background; its output, exit code and time go to
# files in $work. `start nice ...` lowers its priority.
start() {
	local index="${#steps[@]}" low=0
	if [[ $1 == nice ]]; then
		low=1
		shift
	fi
	steps+=("$1")
	shift
	{
		[[ $low -eq 1 ]] && renice -n 10 -p "$BASHPID" >/dev/null
		local from="$EPOCHREALTIME"
		"$@" >"$work/$index.out" 2>&1
		echo "$?" >"$work/$index.code"
		awk -v a="$from" -v b="$EPOCHREALTIME" 'BEGIN { printf "%.0f", b - a }' >"$work/$index.time"
	} &
}

# Runs a step and waits for it. Fails if it failed.
first() {
	start "$@"
	wait "$!"
	[[ "$(cat "$work/$((${#steps[@]} - 1)).code")" -eq 0 ]]
}

start nice "format (fix with: tools/check.sh --fix)" gdformat --check "${GD_DIRS[@]}"
start nice "lint" gdlint "${GD_DIRS[@]}"
start nice "rust format (fix with: tools/check.sh --fix)" rust fmt --all --check
start nice "rust dependency licences" tools/licenses.py
start nice "listening page" auditions
# The Godot steps load the extension, so they need it built from the code
# that was just checked, and the project imported with it. The Rust steps
# share its build folder, and would hold it up.
ready=0
first "build audio extension" build_extension --quiet && first "import" import_project && ready=1
start nice "rust lint" rust clippy --workspace --all-targets -- -D warnings
start nice "rust tests" rust_tests
if [[ $ready -eq 1 ]]; then
	start "load every script and scene" load_all
	start "tests" tools/test.sh --no-import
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
if [[ $ready -eq 0 ]]; then
	status=1
	echo "-- so the Godot steps did not run"
fi
took="$(awk -v a="$started" -v b="$EPOCHREALTIME" 'BEGIN { printf "%.0f", b - a }')"
[[ $status -eq 0 ]] && echo "all checks passed in $took s"
exit "$status"
