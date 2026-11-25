# Shared helpers for the tools/ scripts. Source it, don't run it.

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

GODOT="${GODOT:-godot}"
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
EXTENSION_BUILT="audio/target/release/libgroovebox_godot.so"
EXTENSION_INSTALLED="bin/libgroovebox_godot.so"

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
