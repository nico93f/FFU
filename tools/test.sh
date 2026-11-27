#!/usr/bin/env bash
# Run the test suite headless. Exits non-zero on any failure or engine error.
#
#   tools/test.sh                every test
#   tools/test.sh --only drum    only the test files whose name contains "drum"
#   tools/test.sh --test lift    only the tests whose name contains "lift"
#   tools/test.sh --jobs 4       at most four Godot processes at once (default:
#                                $TEST_JOBS, or two for every three cores: 8)
#   tools/test.sh --repeat 20    run them 20 times over, then say how often
#                                each failure came: for finding flaky tests
#   tools/test.sh --busy 40      hold every frame back 40 ms (Godot's
#                                --frame-delay), as a busy machine does
#
# Each test file runs in a Godot process of its own, and a long file in a few
# (its tests dealt out between them), several processes at once, the longest
# first. So no test sees what another file did: each process starts from the
# game as it boots. Each also has a user:// of its own, an empty folder that
# is thrown away afterwards, so tests never see or touch the player's saves
# (nor write Godot's logs there). What processes do share is the project
# folder: a test that writes files writes them under res://.shots/tests/,
# in a folder or under names no other file uses.
#
# How long each test took is kept in .shots/test_times.txt to plan the next
# run; a test with no time yet is guessed at GUESS_SECONDS.
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

## A process is stopped, and fails, after this long. The longest test takes
## under a minute on a quiet machine.
TIMEOUT_SECONDS="${TEST_TIMEOUT:-300}"
## A file expected to take longer than this is split into parts.
PART_SECONDS=30
GUESS_SECONDS=4
## What starting a process costs, on top of its tests.
START_SECONDS=2
TIMES=.shots/test_times.txt

only=""
test=""
# Two for every three cores: a process uses about half a core while its tests
# wait in real time, and this machine is shared.
jobs="${TEST_JOBS:-$(($(nproc) * 2 / 3 > 2 ? $(nproc) * 2 / 3 : 2))}"
repeat=1
busy=0
import=1
while [[ $# -gt 0 ]]; do
	case "$1" in
		--only) only="${2:-}"; shift 2 ;;
		--test) test="${2:-}"; shift 2 ;;
		--jobs) jobs="$2"; shift 2 ;;
		--repeat) repeat="$2"; shift 2 ;;
		--busy) busy="$2"; shift 2 ;;
		# For tools/check.sh, which has imported already.
		--no-import) import=0; shift ;;
		-h | --help) sed -n '2,24p' "$0"; exit 0 ;;
		*) echo "unknown argument: $1 (see --help)" >&2; exit 2 ;;
	esac
done

if [[ $import -eq 1 ]]; then
	import_project || exit 1
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/f-project-tests.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT

godot_args=(--headless --path .)
[[ $busy -gt 0 ]] && godot_args+=(--frame-delay "$busy")
runner_args=()
[[ -n $only ]] && runner_args+=("--only=$only")
[[ -n $test ]] && runner_args+=("--test=$test")

# One Godot process running tests: its output, exit code and times go to
# files named after it in $work.
run() {
	local name="$1"
	shift
	local data="$work/$name.user"
	mkdir -p "$data"
	local started="$EPOCHREALTIME"
	XDG_DATA_HOME="$data" timeout -k 10 "$TIMEOUT_SECONDS" "$GODOT" "${godot_args[@]}" \
		-s res://dev/run_tests.gd -- "${runner_args[@]}" "$@" >"$work/$name.out" 2>&1
	echo "$?" >"$work/$name.code"
	echo "$started $EPOCHREALTIME" >"$work/$name.time"
	rm -rf "$data"
}

# What one process said: its tests' lines, and a FAILED line for anything
# that went wrong that they do not tell (it hung, it died, it printed an
# engine error).
report() {
	local name="$1" title="$2"
	local out="$work/$name.out" code from to
	code="$(cat "$work/$name.code")"
	read -r from to <"$work/$name.time"
	echo "-- $title, $(awk -v a="$from" -v b="$to" 'BEGIN { printf "%.0f", b - a }') s"
	grep -vE '^(Godot Engine v|  \.\.   |  file |$)' "$out"
	if [[ $code -eq 124 || $code -eq 137 ]]; then
		local last
		last="$(grep -E '^  \.\.   ' "$out" | tail -1 | cut -c8-)"
		echo "FAILED $title: timed out after $TIMEOUT_SECONDS s, in ${last:-its start}"
	elif ! grep -qE '^[0-9]+ tests, [0-9]+ failures$' "$out"; then
		echo "FAILED $title: the process ended before it was done (exit code $code)"
	elif [[ $code -ne 0 ]] && ! grep -q '^FAILED ' "$out"; then
		echo "FAILED $title: exit code $code"
	fi
	if grep -qE "$ERROR_PATTERN" "$out"; then
		echo "FAILED $title: engine errors were printed"
	fi
}

# --- the plan: which processes, the longest first ---------------------------

# Every test there is, with how long it took last time: "file method seconds".
for path in $(find tests -name 'test_*.gd' | LC_ALL=C sort); do
	file="${path#tests/}"
	[[ -n $only && "$(basename "$file")" != *"$only"* ]] && continue
	grep -oE '^func test_[A-Za-z0-9_]+' "$path" | cut -c6- |
		awk -v file="$file" -v test="$test" 'index($0, test) { print file, $0 }'
done >"$work/tests.txt"
touch "$TIMES" 2>/dev/null || TIMES=/dev/null
awk -v guess="$GUESS_SECONDS" '
	FILENAME == ARGV[1] { took[$2] = $1; next }
	{ label = $1 "::" $2; print $1, $2, (label in took) ? took[label] : guess }
' "$TIMES" "$work/tests.txt" >"$work/estimated.txt"

# A file that would take longer than PART_SECONDS is dealt out into parts,
# its longest tests first, each to the part with the least so far. A line of
# the plan is "estimate file part parts tests", `tests` being the part's
# comma-separated list, or "-" for a file that runs whole.
sort -k1,1 -k3,3rn "$work/estimated.txt" | awk -v most="$PART_SECONDS" -v start="$START_SECONDS" '
	BEGIN { count = 0; total = 0 }
	function flush(   parts, p, i, best) {
		if (count == 0) return
		parts = int(total / most + 0.999)
		if (parts < 1) parts = 1
		if (parts > count) parts = count
		if (parts == 1) {
			printf "%.1f %s 1 1 -\n", total + start, file
		} else {
			for (p = 0; p < parts; p++) { load[p] = 0; list[p] = "" }
			for (i = 0; i < count; i++) {
				best = 0
				for (p = 1; p < parts; p++) if (load[p] < load[best]) best = p
				load[best] += took[i]
				list[best] = list[best] (list[best] == "" ? "" : ",") name[i]
			}
			for (p = 0; p < parts; p++)
				printf "%.1f %s %d %d %s\n", load[p] + start, file, p + 1, parts, list[p]
		}
		count = 0; total = 0
	}
	$1 != file { flush(); file = $1 }
	{ name[count] = $2; took[count] = $3; total += $3; count++ }
	END { flush() }
' | sort -k1,1 -rn >"$work/plan.txt"
mapfile -t plan <"$work/plan.txt"
if [[ ${#plan[@]} -eq 0 ]]; then
	echo "no tests match" >&2
	exit 1
fi

# --- running -----------------------------------------------------------------

# The plan, `repeat` times over: every process of every round goes into the
# one queue.
runs=()
for ((round = 0; round < repeat; round++)); do
	runs+=("${plan[@]}")
done

started="$EPOCHREALTIME"
: >"$work/failed.txt"
: >"$work/times.txt"
: >"$work/ran.txt"
declare -A running=()
next=0
while ((next < ${#runs[@]} || ${#running[@]} > 0)); do
	while ((next < ${#runs[@]} && ${#running[@]} < jobs)); do
		read -r estimate file part parts list <<<"${runs[$next]}"
		if [[ $list == "-" ]]; then
			run "$next" "--file=$file" &
		else
			run "$next" "--file=$file" "--tests=$list" &
		fi
		running[$!]="$next"
		next=$((next + 1))
	done
	wait -n -p finished
	index="${running[$finished]}"
	unset "running[$finished]"
	read -r estimate file part parts list <<<"${runs[$index]}"
	title="$file"
	[[ $parts -gt 1 ]] && title="$file, part $part of $parts"
	report "$index" "$title" >"$work/$index.report"
	cat "$work/$index.report"
	grep '^FAILED ' "$work/$index.report" >>"$work/failed.txt"
	grep -E '^  (ok  |FAIL) \S+  [0-9.]+ s$' "$work/$index.out" |
		awk '{ print $(NF - 1), $(NF - 2) }' >>"$work/times.txt"
	# "file ran has": how many tests it ran, of how many its file has.
	ran="$(grep -oE '^[0-9]+ tests, ' "$work/$index.out" | cut -d' ' -f1)"
	has="$(grep -E '^  file .* has [0-9]+ tests$' "$work/$index.out" | awk '{ print $(NF - 1) }')"
	echo "$file ${ran:-0} ${has:-?}" >>"$work/ran.txt"
	rm -f "$work/$index".*
done

# Every test of every file ran, and once a round: the plan deals out tests by
# the names their lines start with, and could miss one written another way.
if [[ -z $test ]]; then
	awk -v rounds="$repeat" '{ ran[$1] += $2 } $3 != "?" { has[$1] = $3 }
		END { for (f in has) if (ran[f] != has[f] * rounds)
			printf "FAILED %s: %d of its %d tests ran\n", f, ran[f] / rounds, has[f] }' \
		"$work/ran.txt" | tee -a "$work/failed.txt"
fi

# The times of this run, for the next, and those of the tests it did not run
# that are still there. Not those of frames held back, which are longer.
if [[ -s $work/times.txt && $TIMES != /dev/null && $busy -eq 0 ]]; then
	for path in $(find tests -name 'test_*.gd'); do
		grep -oE '^func test_[A-Za-z0-9_]+' "$path" | cut -c6- | sed "s|^|${path#tests/}::|"
	done >"$work/labels.txt"
	cat "$work/times.txt" "$TIMES" | awk '!seen[$2]++' |
		awk 'NR == FNR { there[$1] = 1; next } $2 in there' "$work/labels.txt" - |
		LC_ALL=C sort -k2 >"$TIMES.$$" && mv "$TIMES.$$" "$TIMES"
fi

total="$(awk '{ n += $2 } END { print n + 0 }' "$work/ran.txt")"
failures="$(wc -l <"$work/failed.txt")"
echo ""
if [[ $repeat -gt 1 && $failures -gt 0 ]]; then
	echo "what failed, and how many times in $repeat rounds:"
	sed -E 's/^FAILED //' "$work/failed.txt" | sort | uniq -c | sort -rn
else
	cat "$work/failed.txt"
fi
took="$(awk -v a="$started" -v b="$EPOCHREALTIME" 'BEGIN { printf "%.0f", b - a }')"
echo "$total tests, $failures failures, in $took s (${#runs[@]} processes, $jobs at a time)"
[[ $failures -eq 0 && $total -gt 0 ]]
