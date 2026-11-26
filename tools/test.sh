#!/usr/bin/env bash
# Run the test suite headless. Exits non-zero on any failure or engine error.
#
#   tools/test.sh               every test
#   tools/test.sh --only drum   only the test files whose name contains "drum"
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

args=()
if [[ "${1:-}" == "--only" && -n "${2:-}" ]]; then
	args=(-- "--only=$2")
fi

import_project || exit 1

out="$(timeout 480 "$GODOT" --headless --path . -s res://dev/run_tests.gd "${args[@]}" 2>&1)"
code=$?
echo "$out"

if grep -qE "$ERROR_PATTERN" <<<"$out"; then
	echo "engine errors were printed during the test run" >&2
	exit 1
fi
exit "$code"
