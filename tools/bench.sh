#!/usr/bin/env bash
# Measure what the party costs with a crowd, the same way every time, so that
# any package can see whether it made things faster or slower.
#
#   tools/bench.sh                          40, 200, 500 and 1000 aliens, seen
#                                           from the door and from the stand,
#                                           once each; prints a table
#   tools/bench.sh --counts 1000 --views stand --rounds 3
#   tools/bench.sh --rounds 3 --against ../other-checkout
#                                           the same runs in another checkout
#                                           (main, say) in turn with these,
#                                           round after round: on a busy
#                                           machine only runs side by side
#                                           can be compared
#   tools/bench.sh --rounds 3 --record "what changed"
#                                           also add the results to the
#                                           history, docs/bench/crowd.tsv
#   tools/bench.sh --counts 1000 --with rave-near=32
#                                           hand every run (here, and in the
#                                           other checkout) `--arg NAME=VALUE`
#
# Each run is the real game (dev/rave.tscn, crowd seed 3, the lo-fi song
# playing) in a hidden window at 1280 by 720 and a fixed 60 frames a second
# of game time: --warm frames (240) to settle, then --frames frames (300)
# measured. What is measured (`rave-bench` in dev/rave.gd):
#
#   frame        wall time of a frame, mean, and its worst twentieth (p95):
#                what decides frames a second. The three after it add up to
#                it, near enough:
#   physics      the physics frame (every _physics_process, then Jolt)
#   crowd_phys   of it, the crowd's physics script (bodies, blows, floating)
#   process      the process frame (every _process)
#   crowd        of it, the crowd's own script (dancing, ranking, bodies)
#   drawing      from the end of the process frame to the next physics
#                frame: the renderer, and waiting for the graphics card
#   render_cpu   of it, the renderer on the processor (culling, draw lists),
#                as the renderer times itself
#   render_gpu   the renderer on the graphics card, as it times itself
#   draws, objects, triangles, nodes
#   every_frame  aliens run in full every frame; full: aliens that are
#                nodes of their own; far: aliens drawn by the graphics card
#                with no nodes (see "As built by package N2")
#
# Views: door (the player where they come in: since iteration 8 the lobby,
# the hall through the arch in front of them), lobby (the same, by name: in a
# checkout of the old room, its door), stand (on the DJ stand's front,
# looking out over the crowd), floor (in the thick of the dance floor), walk
# (from where they come in straight on for three seconds while it is
# measured: since iteration 8 down the runway, the guests either side). The
# stand, the floor and the lobby are each checkout's own (`place_for`).
#
# The machine may be shared: say how busy it was (the load is printed and
# recorded) and compare only runs made side by side.
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

counts="40,200,500,1000"
views="door,stand"
rounds=1
warm=240
frames=300
seed=3
against=""
record=""
with=()
while [[ $# -gt 0 ]]; do
	case "$1" in
		--counts) counts="$2"; shift 2 ;;
		--views) views="$2"; shift 2 ;;
		--rounds) rounds="$2"; shift 2 ;;
		--warm) warm="$2"; shift 2 ;;
		--frames) frames="$2"; shift 2 ;;
		--seed) seed="$2"; shift 2 ;;
		--against) against="$(realpath "$2")"; shift 2 ;;
		--record) record="$2"; shift 2 ;;
		--with) with+=(--arg "$2"); shift 2 ;;
		-h | --help) sed -n '2,53p' "$0"; exit 0 ;;
		*) echo "unknown option $1" >&2; exit 2 ;;
	esac
done

HISTORY="docs/bench/crowd.tsv"
here="$PWD"
results="$(mktemp -d "${TMPDIR:-/tmp}/bench.XXXXXX")"
trap 'rm -rf "$results"' EXIT

# Where each view stands the player, in the checkout given: by the place's
# name in a checkout whose dev/rave.gd knows places by name (iteration 8's
# layout and after), by its numbers in the room before it. A checkout of the
# old room has no lobby: its lobby is where the player came in (the door).
place_for() {
	local view="$1" tree="$2" named=""
	grep -q '"lobby": Vector4' "$tree/dev/rave.gd" 2>/dev/null && named=1
	# Since iteration 10 the places are the level's own.
	[[ -f "$tree/levels/playground.json" ]] && named=1
	case "$view" in
		door) ;;
		lobby)
			if [[ -n "$named" ]]; then echo "--arg rave-place=lobby"; fi ;;
		stand)
			if [[ -n "$named" ]]; then echo "--arg rave-place=stand"
			else echo "--arg rave-place=1.2,1.3,-6.7,180"; fi ;;
		floor)
			if [[ -n "$named" ]]; then echo "--arg rave-place=floor"
			else echo "--arg rave-place=0,0,2.5,0"; fi ;;
		walk) echo "--input $((warm + 20)):move_forward+,$((warm + 200)):move_forward-" ;;
		*) echo "no view called $view" >&2; return 1 ;;
	esac
}

# One run in one checkout. Writes its numbers to $results/<tag>.<view>.<count>.<round>.
run_one() {
	local tree="$1" tag="$2" view="$3" count="$4" round="$5" place out code
	place="$(place_for "$view" "$tree")" || exit 2
	out="$tree/.shots/rave_bench.txt"
	rm -f "$out"
	# shellcheck disable=SC2086
	(cd "$tree" && tools/shot.sh --frames $((warm + frames + 2)) --arg "alien-seed=$seed" \
		--arg "aliens=$count" --arg "rave-bench=$warm:$frames" $place "${with[@]}" res://dev/rave.tscn) \
		>"$results/log" 2>&1
	code=$?
	if [[ ! -f "$out" ]]; then
		echo "  $tag $view $count: no numbers came out (exit $code)" >&2
		sed -n '1,20p' "$results/log" >&2
		return 1
	fi
	cp "$out" "$results/$tag.$view.$count.$round"
	# A run that printed engine errors still counts, but says so: main with a
	# thousand aliens runs out of room for the parts' shader parameters.
	if [[ $code -ne 0 ]]; then
		echo "errors 1" >>"$results/$tag.$view.$count.$round"
	fi
	printf '  %-6s %-5s %5s aliens, round %s: %s ms a frame\n' "$tag" "$view" "$count" "$round" \
		"$(awk '$1 == "frame_ms" { print $2 }' "$out")"
}

import_project || exit 1
if [[ -n "$against" ]]; then
	(cd "$against" && source tools/_lib.sh && import_project) || exit 1
fi

load="$(cut -d' ' -f1-3 /proc/loadavg)"
echo "load before: $load"
IFS=',' read -ra count_list <<<"$counts"
IFS=',' read -ra view_list <<<"$views"
for ((round = 1; round <= rounds; round++)); do
	for view in "${view_list[@]}"; do
		for count in "${count_list[@]}"; do
			# Alternate which goes first, so neither always meets the same load.
			if [[ -n "$against" && $((round % 2)) -eq 0 ]]; then
				run_one "$against" other "$view" "$count" "$round"
				run_one "$here" this "$view" "$count" "$round"
			else
				run_one "$here" this "$view" "$count" "$round"
				[[ -n "$against" ]] && run_one "$against" other "$view" "$count" "$round"
			fi
		done
	done
done
load_after="$(cut -d' ' -f1-3 /proc/loadavg)"
echo "load after: $load_after"

commit="$(git rev-parse --short HEAD)$(git diff --quiet HEAD -- src dev || echo '+')"
other_commit=""
if [[ -n "$against" ]]; then
	other_commit="$(git -C "$against" rev-parse --short HEAD)$(git -C "$against" diff --quiet HEAD -- src dev || echo '+')"
fi

python3 -I - "$results" "$HISTORY" "$record" "$commit" "$other_commit" "$load / $load_after" <<'PYTHON'
import datetime
import os
import statistics
import sys

results, history, note, commit, other_commit, load = sys.argv[1:7]
runs = {}
for name in sorted(os.listdir(results)):
    parts = name.split(".")
    if len(parts) != 4:
        continue
    tag, view, count, _round = parts
    numbers = {}
    with open(os.path.join(results, name)) as file:
        for line in file:
            key, _, value = line.strip().partition(" ")
            if value:
                numbers[key] = float(value)
    runs.setdefault((tag, view, int(count)), []).append(numbers)

COLUMNS = [
    ("frame_ms", "frame"), ("frame_p95_ms", "p95"), ("physics_ms", "physics"),
    ("crowd_physics_ms", "crowd_phys"), ("process_ms", "process"), ("crowd_ms", "crowd"),
    ("after_ms", "drawing"), ("render_cpu_ms", "render_cpu"), ("render_gpu_ms", "render_gpu"),
    ("draw_calls", "draws"),
    ("objects", "objects"), ("triangles", "triangles"), ("nodes", "nodes"),
    ("every_frame", "every_frame"), ("full", "full"), ("far", "far"),
]


def middle(values):
    return statistics.median(values) if values else float("nan")


def cell(key, value):
    if key == "triangles":
        return f"{value / 1e6:.2f}M"
    if key.endswith("_ms"):
        return f"{value:.2f}"
    return f"{value:.0f}"


header = ["who", "view", "aliens", "rounds"] + [label for _, label in COLUMNS] + ["spread", "errors"]
rows = []
for (tag, view, count), numbers in sorted(runs.items(), key=lambda item: (item[0][1], item[0][2], item[0][0])):
    frames = [n["frame_ms"] for n in numbers if "frame_ms" in n]
    row = [tag, view, str(count), str(len(numbers))]
    for key, _ in COLUMNS:
        row.append(cell(key, middle([n[key] for n in numbers if key in n])))
    row.append(f"{min(frames):.2f}-{max(frames):.2f}" if frames else "")
    row.append("yes" if any(n.get("errors") for n in numbers) else "")
    rows.append(row)

widths = [max(len(r[i]) for r in rows + [header]) for i in range(len(header))]
for line in [header] + rows:
    print("  ".join(value.rjust(widths[i]) for i, value in enumerate(line)))
print("(milliseconds; the middle of the rounds; spread is the frame's best and worst round)")

if note:
    new = not os.path.exists(history)
    os.makedirs(os.path.dirname(history), exist_ok=True)
    with open(history, "a") as file:
        if new:
            file.write("\t".join(["date", "commit", "note", "load"] + header) + "\n")
        date = datetime.date.today().isoformat()
        for row in rows:
            which = commit if row[0] == "this" else other_commit
            file.write("\t".join([date, which, note if row[0] == "this" else "(compared against)", load] + row) + "\n")
    print(f"recorded in {history}")
PYTHON
