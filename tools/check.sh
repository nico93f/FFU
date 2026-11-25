#!/usr/bin/env bash
# The "is it still healthy" gate: formatting, lint, script errors, tests, for
# both the Godot project and the Rust audio workspace. Run it after every
# change. `tools/check.sh --fix` reformats files first.
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

rust() {
	local command="$1"
	shift
	cargo "$command" --quiet --manifest-path "$CARGO_MANIFEST" "$@"
}

if [[ "${1:-}" == "--fix" ]]; then
	gdformat "${GD_DIRS[@]}" || exit 1
	rust fmt --all || exit 1
fi

status=0
step() {
	echo "== $1"
	shift
	"$@" || { status=1; echo "-- failed"; }
}

step "format (fix with: tools/check.sh --fix)" gdformat --check "${GD_DIRS[@]}"
step "lint" gdlint "${GD_DIRS[@]}"
step "rust format (fix with: tools/check.sh --fix)" rust fmt --all --check
step "rust lint" rust clippy --workspace --all-targets -- -D warnings
step "rust tests" rust test -p groovebox-core
step "rust dependency licences" tools/licenses.py
# The Godot steps below load the extension, so they need it built from the
# code that was just checked.
step "build audio extension" build_extension --quiet
step "import" import_project
step "load every script and scene" load_all
step "tests" tools/test.sh

[[ $status -eq 0 ]] && echo "all checks passed"
exit "$status"
