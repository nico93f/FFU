#!/usr/bin/env bash
# Run the test suite headless. Exits non-zero on any failure or engine error.
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

import_project || exit 1

out="$(timeout 120 "$GODOT" --headless --path . -s res://dev/run_tests.gd 2>&1)"
code=$?
echo "$out"

if grep -qE "$ERROR_PATTERN" <<<"$out"; then
	echo "engine errors were printed during the test run" >&2
	exit 1
fi
exit "$code"
