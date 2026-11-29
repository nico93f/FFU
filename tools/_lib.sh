# Shared helpers for the tools/ scripts. Source it, don't run it.

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

# Godot: $GODOT if set, else `godot` on the PATH; on a Mac without either, the
# app where Godot installs itself.
if [[ -z "${GODOT:-}" ]]; then
	GODOT=godot
	if [[ "$(uname -s)" == Darwin ]] && ! command -v godot >/dev/null; then
		for app in /Applications/Godot.app "$HOME/Applications/Godot.app"; do
			if [[ -x "$app/Contents/MacOS/Godot" ]]; then
				GODOT="$app/Contents/MacOS/Godot"
				break
			fi
		done
	fi
fi
GD_DIRS=(src dev tests)

# Lines Godot prints for script and engine errors. Its exit code is 0 for most
# of these, so the scripts have to look at the output.
ERROR_PATTERN='^(SCRIPT ERROR|ERROR|Parse Error|   at: )'

# Godot reports the playback of any stream that is still playing when the game
# quits as a leaked instance (built-in streams too, not only ours). Where
# quitting mid-song is expected, this drops that warning and its "at:" line.
# It also hides a genuine leak in that run; the test suite still catches those.
without_exit_leak_warning() {
	sed -E '/^WARNING: [0-9]+ ObjectDB instances? (was|were) leaked at exit/,+1d'
}

CARGO_MANIFEST="audio/Cargo.toml"
# A Mac builds the extension as a .dylib (groovebox.gdextension names both).
EXTENSION_SUFFIX=so
[[ "$(uname -s)" == Darwin ]] && EXTENSION_SUFFIX=dylib
EXTENSION_BUILT="audio/target/release/libgroovebox_godot.$EXTENSION_SUFFIX"
EXTENSION_INSTALLED="bin/libgroovebox_godot.$EXTENSION_SUFFIX"

# Build the Rust audio extension and install it into bin/, where
# groovebox.gdextension points. Always a release build: unoptimised DSP is too
# slow to judge by ear.
build_extension() {
	cargo build --release --manifest-path "$CARGO_MANIFEST" -p groovebox-godot "$@" || return 1
	mkdir -p bin
	# Replace by rename, so a running game keeps the library it has loaded.
	cp "$EXTENSION_BUILT" "$EXTENSION_INSTALLED.tmp" &&
		mv "$EXTENSION_INSTALLED.tmp" "$EXTENSION_INSTALLED"
}

# Rebuild the extension only if something under audio/ is newer than the
# installed library. Godot fails to start the project without it.
ensure_extension() {
	if [[ -f "$EXTENSION_INSTALLED" ]] && [[ -z "$(find audio -path audio/target -prune -o \
		-type f -newer "$EXTENSION_INSTALLED" -print -quit)" ]]; then
		return 0
	fi
	local out
	if ! out="$(build_extension 2>&1)"; then
		echo "building the audio extension failed:" >&2
		echo "$out" >&2
		return 1
	fi
}

# Refresh the .godot cache. Needed before every run outside the editor: without
# it a newly added `class_name` is unknown and unrelated scripts fail to parse.
# Builds the audio extension first if it is stale.
import_project() {
	ensure_extension || return 1
	local out
	out="$("$GODOT" --headless --path . --import 2>&1)"
	if grep -qE "$ERROR_PATTERN" <<<"$out"; then
		echo "import reported errors:" >&2
		grep -E -A2 "$ERROR_PATTERN" <<<"$out" >&2
		return 1
	fi
}

# Run the command in the array `cmd` on Hyprland's hidden special workspace
# (special:agent, or $SHOT_WORKSPACE), so that its window never touches the
# user's layout or focus. Hyprland starts it, so it is not a child of this
# script: a small generated script writes its output and exit code to files
# that this one waits for. Sets `log` to its output and returns its exit code;
# 2 with an empty `log` if it could not be started there (not under Hyprland).
# `$1` is how long it may take, in seconds: the command itself should be
# under `timeout`, and this is a backstop.
run_hidden() {
	local seconds="$1" workspace="special:${SHOT_WORKSPACE:-agent}" waited=0 dir lua_path reply
	log=""
	[[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null || return 2
	mkdir -p .shots
	dir="$(mktemp -d "$PWD/.shots/.run.XXXXXX")" || return 2
	{
		echo '#!/usr/bin/env bash'
		printf '%q ' "${cmd[@]}"
		printf '> %q 2>&1\n' "$dir/log"
		printf 'echo $? > %q && mv %q %q\n' "$dir/code.tmp" "$dir/code.tmp" "$dir/code"
	} >"$dir/run.sh"
	chmod +x "$dir/run.sh"

	lua_path="${dir//\\/\\\\}/run.sh"
	lua_path="${lua_path//\"/\\\"}"
	reply="$(hyprctl eval "hl.exec_cmd(\"$lua_path\", { workspace = \"$workspace silent\", float = true })" 2>&1)"
	if [[ "$reply" != "ok" ]]; then
		echo "could not start on $workspace ($reply)" >&2
		rm -rf "$dir"
		return 2
	fi

	until [[ -f "$dir/code" ]]; do
		sleep 0.1
		waited=$((waited + 1))
		if ((waited > (seconds + 10) * 10)); then
			echo "gave up waiting for the hidden run" >&2
			log="$(cat "$dir/log" 2>/dev/null)"
			rm -rf "$dir"
			return 1
		fi
	done
	log="$(cat "$dir/log")"
	local code
	code="$(cat "$dir/code")"
	rm -rf "$dir"
	return "$code"
}

# Load every script and scene, so a parse error fails the run even in a file
# nothing references yet.
load_all() {
	local out code
	out="$("$GODOT" --headless --path . -s res://dev/load_all.gd 2>&1)"
	code=$?
	if [[ $code -ne 0 ]] || grep -qE "$ERROR_PATTERN" <<<"$out"; then
		echo "$out" | grep -vE '^(Godot Engine|$)' >&2
		return 1
	fi
}
