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
#   tools/bench.sh --song res://songs/house.json
#                                           with that song playing (the party
#                                           is silent otherwise, as the game
#                                           starts)
#   tools/bench.sh --fx glitch,echo,crush   with those of the laptop's effects
#                                           held on foot from the start
#                                           (`deck_*`; not at the laptop)
#   tools/bench.sh --lights 0               the hall's dimmer (0 the darkest,
#                                           1 or `house` the house lights)
#   tools/bench.sh --size 3440x1440         render at that size (the default
#                                           is the project's 1280 by 720)
#   tools/bench.sh --gpu                    also what each of the renderer's
#                                           passes took on the graphics card
#                                           (Godot's --gpu-profile)
#   tools/bench.sh --off show,far           with parts of the party switched
#                                           off (`rave-off` in dev/rave.gd)
#   tools/bench.sh --each-off show,screens  a run as it is and one with each
#                                           of those switched off in turn
#                                           (rows `off:NAME`): what each costs
#   tools/bench.sh --budget 400:16.7,1000:20
#                                           frame budgets (ms) by count: a
#                                           line says whether each run's p95
#                                           is inside its budget
#   tools/bench.sh --calm 3                 before each run, wait (up to 15
#                                           minutes) until the machine's load
#                                           over the last minute is under 3:
#                                           other work on a shared machine
#                                           comes and goes
#
# Each run is the real game (dev/rave.tscn, crowd seed 3) in a hidden window
# and a fixed 60 frames a second of game time: --warm frames (240) to settle,
# then --frames frames (300) measured. What is measured (`rave-bench` in
# dev/rave.gd):
#
#   frame        wall time of a frame, mean, and its worst twentieth (p95):
#                what decides frames a second. The three after it add up to
#                it, near enough:
#   physics      the physics frame (every _physics_process, then Jolt)
#   crowd_phys   of it, the crowd's physics script (bodies, blows, floating)
#   process      the process frame (every _process)
#   crowd        of it, the crowd's own script (dancing, ranking, bodies)
#   drawing      from the end of the process frame to the next physics
#                frame: what was put off till then (every `_draw`, the
#                instruments' screens among them), the renderer, and waiting
#                for the graphics card
#   render_cpu   of it, the renderer on the processor (culling, draw lists),
#                as the renderer times itself
#   render_gpu   the renderer on the graphics card, as it times itself
#   draws, objects, triangles, nodes (the renderer's own count: since
#                package F the far crowd's draws are counted by the card,
#                and these miss them; far_tris is what the card drew of it)
#   every_frame  aliens run in full every frame; full: aliens that are
#                nodes of their own; far: aliens drawn by the graphics card
#                with no nodes (see "As built by package N2")
#
# Views: door (the player where they come in, at the studio's door, the hall
# in front of them), lobby (in the lobby), stand (on the DJ stand's front,
# looking out over the crowd), floor (in the thick of the dance floor), star
# (beside a star's platform out in the hall, star spot 2, facing it), laptop
# (working the laptop on the stand: the camera over it, out at the party),
# walk (from where they come in straight on for three seconds while it is
# measured, into the crowd), apron (on the stand at the top of the middle
# ramp, facing the stage's instruments), studio-door (just inside the
# studio's door, looking in), sit:GEAR (sitting at the gear the tools call
# GEAR: sit:keyboard, sit:drums_3, sit:studio_drums; iteration 17's package
# F). The places are each checkout's own (`place_for`).
#
# This machine (2026-11-28): an AMD Ryzen 5 5600 (6 cores, 12 threads) and an
# NVIDIA GeForce RTX 3060, the user's screen 3440 by 1440 at 100 Hz.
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
song=""
fx=""
lights=""
size=""
gpu=0
off=""
each_off=""
budget=""
calm=""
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
		--song) song="$2"; shift 2 ;;
		--fx) fx="$2"; shift 2 ;;
		--lights) lights="$2"; shift 2 ;;
		--size) size="$2"; shift 2 ;;
		--gpu) gpu=1; shift ;;
		--off) off="$2"; shift 2 ;;
		--each-off) each_off="$2"; shift 2 ;;
		--budget) budget="$2"; shift 2 ;;
		--calm) calm="$2"; shift 2 ;;
		-h | --help) sed -n '2,85p' "$0"; exit 0 ;;
		*) echo "unknown option $1" >&2; exit 2 ;;
	esac
done

HISTORY="docs/bench/crowd.tsv"
# Where the view studio-door stands the player: just inside the studio's
# door, looking in (the playground's studio).
studio_door="0.3,0,16.3,180"
here="$PWD"
results="$(mktemp -d "${TMPDIR:-/tmp}/bench.XXXXXX")"
trap 'rm -rf "$results"' EXIT

# What every run is handed besides its place: the song, the light, the size,
# the effects held, the parts switched off.
common=()
[[ -n "$song" ]] && common+=(--arg "song=$song")
if [[ "$lights" == "house" || "$lights" == "1" ]]; then
	common+=(--arg house-lights)
elif [[ -n "$lights" ]]; then
	common+=(--arg "lights=$lights")
fi
[[ -n "$size" ]] && common+=(--arg "shot-size=$size")
[[ $gpu -eq 1 ]] && common+=(--godot --gpu-profile)
[[ -n "$off" ]] && common+=(--arg "rave-off=$off")
held=""
if [[ -n "$fx" ]]; then
	IFS=',' read -ra fx_list <<<"$fx"
	for effect in "${fx_list[@]}"; do
		held+="${held:+,}20:deck_${effect}+"
	done
fi

# Where each view stands the player, in the checkout given, and what is
# pressed: by the place's name in a checkout whose dev/rave.gd knows places
# by name (iteration 8's layout and after), by its numbers in the room
# before it. A checkout of the old room has no lobby: its lobby is where the
# player came in (the door). Prints the arguments on the first line and the
# input on the second.
place_for() {
	local view="$1" tree="$2" named="" stars="" input="$held"
	grep -q '"lobby": Vector4' "$tree/dev/rave.gd" 2>/dev/null && named=1
	grep -q '"star:"' "$tree/dev/rave.gd" 2>/dev/null && stars=1
	# Since iteration 10 the places are the level's own.
	[[ -f "$tree/levels/playground.json" ]] && named=1 && stars=1
	case "$view" in
		door) echo "" ;;
		lobby)
			if [[ -n "$named" ]]; then echo "--arg rave-place=lobby"; else echo ""; fi ;;
		stand)
			if [[ -n "$named" ]]; then echo "--arg rave-place=stand"
			else echo "--arg rave-place=1.2,1.3,-6.7,180"; fi ;;
		floor)
			if [[ -n "$named" ]]; then echo "--arg rave-place=floor"
			else echo "--arg rave-place=0,0,2.5,0"; fi ;;
		star)
			if [[ -n "$stars" ]]; then echo "--arg rave-place=star:2"
			else echo "--arg rave-place=-7.0,0,2.3,0"; fi ;;
		laptop)
			echo "--arg rave-place=laptop"
			input="20:interact" ;;
		walk)
			echo ""
			input+="${input:+,}$((warm + 20)):move_forward+,$((warm + 200)):move_forward-" ;;
		apron) echo "--arg rave-place=apron" ;;
		studio-door) echo "--arg rave-place=$studio_door" ;;
		sit:*) echo "--arg rave-sit=20:${view#sit:}" ;;
		*) echo "no view called $view" >&2; return 1 ;;
	esac
	echo "$input"
}

# With --calm, wait until the load over the last minute is under it.
wait_for_calm() {
	[[ -z "$calm" ]] && return 0
	local waited=0
	while awk -v now="$(cut -d' ' -f1 /proc/loadavg)" -v most="$calm" 'BEGIN { exit !(now > most) }'; do
		((waited == 0)) && echo "  (waiting for the machine to calm down: load $(cut -d' ' -f1 /proc/loadavg))"
		sleep 10
		waited=$((waited + 10))
		((waited >= 900)) && { echo "  (still busy after 15 minutes: measuring anyway)"; return 0; }
	done
}

# One run in one checkout. Writes its numbers to $results/<tag>.<view>.<count>.<round>.
# A sixth argument is what is switched off besides (`--each-off`).
run_one() {
	wait_for_calm
	local tree="$1" tag="$2" view="$3" count="$4" round="$5" also="${6:-}" placing place input out code
	local switched=()
	[[ -n "$also" ]] && switched=(--arg "rave-off=$also${off:+,$off}")
	placing="$(place_for "$view" "$tree")" || exit 2
	place="$(sed -n 1p <<<"$placing")"
	input="$(sed -n 2p <<<"$placing")"
	local inputs=()
	[[ -n "$input" ]] && inputs=(--input "$input")
	out="$tree/.shots/rave_bench.txt"
	rm -f "$out"
	# shellcheck disable=SC2086
	(cd "$tree" && tools/shot.sh --frames $((warm + frames + 2)) --arg "alien-seed=$seed" \
		--arg "aliens=$count" --arg "rave-bench=$warm:$frames" $place "${inputs[@]}" \
		"${common[@]}" "${switched[@]}" "${with[@]}" res://dev/rave.tscn) \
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
	printf '  %-6s %-6s %5s aliens, round %s: %s ms a frame\n' "$tag" "$view" "$count" "$round" \
		"$(awk '$1 == "frame_ms" { print $2 }' "$out")"
}

import_project || exit 1
if [[ -n "$against" ]]; then
	(cd "$against" && source tools/_lib.sh && import_project) || exit 1
fi

load="$(cut -d' ' -f1-3 /proc/loadavg)"
echo "load before: $load"
setup="song ${song:-none}, lights ${lights:-default}, size ${size:-1280x720}${fx:+, fx $fx}${off:+, off $off}"
echo "$setup"
IFS=',' read -ra count_list <<<"$counts"
IFS=',' read -ra view_list <<<"$views"
each_list=()
[[ -n "$each_off" ]] && IFS=',' read -ra each_list <<<"$each_off"
# The runs switched off (`--each-off`), in the order given or backwards.
run_each() {
	local view="$1" count="$2" round="$3" backwards="$4" index part
	for ((index = 0; index < ${#each_list[@]}; index++)); do
		part="${each_list[$index]}"
		[[ "$backwards" == 1 ]] && part="${each_list[$((${#each_list[@]} - 1 - index))]}"
		run_one "$here" "off:$part" "$view" "$count" "$round" "$part"
	done
}
for ((round = 1; round <= rounds; round++)); do
	for view in "${view_list[@]}"; do
		for count in "${count_list[@]}"; do
			# Alternate which goes first, so neither always meets the same load.
			if [[ $((round % 2)) -eq 0 ]]; then
				run_each "$view" "$count" "$round" 1
				[[ -n "$against" ]] && run_one "$against" other "$view" "$count" "$round"
				run_one "$here" this "$view" "$count" "$round"
			else
				run_one "$here" this "$view" "$count" "$round"
				[[ -n "$against" ]] && run_one "$against" other "$view" "$count" "$round"
				run_each "$view" "$count" "$round" 0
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

python3 -I - "$results" "$HISTORY" "$record" "$commit" "$other_commit" "$load / $load_after" \
	"$budget" "$setup" <<'PYTHON'
import datetime
import os
import statistics
import sys

results, history, note, commit, other_commit, load, budget, setup = sys.argv[1:9]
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
    ("gear_resting", "resting"), ("gear_slow", "slow"),
    ("far_parts_full", "far_full"), ("far_parts_rough", "far_rough"),
    ("far_triangles", "far_tris"),
]


def middle(values):
    return statistics.median(values) if values else float("nan")


def cell(key, value):
    if key in ("triangles", "far_triangles"):
        return f"{value / 1e6:.2f}M"
    if key.endswith("_ms") or key.startswith("gpu:"):
        return f"{value:.2f}"
    return f"{value:.0f}"


header = ["who", "view", "aliens", "rounds"] + [label for _, label in COLUMNS] + ["spread", "errors"]
rows = []
ordered = sorted(runs.items(), key=lambda item: (item[0][1], item[0][2], item[0][0]))
for (tag, view, count), numbers in ordered:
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

# Where the graphics card's time went, pass by pass (--gpu): every pass that
# took a twentieth of a millisecond somewhere.
passes = set()
for _, numbers in ordered:
    for n in numbers:
        passes.update(k for k, v in n.items() if k.startswith("gpu:") and v >= 0.05)
if passes:
    passes = sorted(passes, key=lambda k: -max(middle([n.get(k, 0.0) for n in ns]) for _, ns in ordered))
    gpu_header = ["who", "view", "aliens"] + [p[4:] for p in passes]
    gpu_rows = []
    for (tag, view, count), numbers in ordered:
        gpu_rows.append([tag, view, str(count)] + [cell(p, middle([n.get(p, 0.0) for n in numbers])) for p in passes])
    print()
    print("the graphics card, pass by pass:")
    gw = [max(len(r[i]) for r in gpu_rows + [gpu_header]) for i in range(len(gpu_header))]
    for line in [gpu_header] + gpu_rows:
        print("  ".join(value.rjust(gw[i]) for i, value in enumerate(line)))

# The budget: a run is inside it when its worst twentieth of frames is.
if budget:
    limits = {}
    for entry in budget.split(","):
        count, _, ms = entry.partition(":")
        limits[int(count)] = float(ms)
    print()
    for (tag, view, count), numbers in ordered:
        fitting = [c for c in limits if c >= count]
        if not fitting:
            continue
        limit = limits[min(fitting)]
        p95 = middle([n["frame_p95_ms"] for n in numbers if "frame_p95_ms" in n])
        verdict = "inside" if p95 <= limit else "OVER"
        print(f"budget {tag} {view} {count}: p95 {p95:.2f} ms against {limit:.1f} ms: {verdict}"
              f" ({limit - p95:+.2f} ms left)")

if note:
    # The columns' names again whenever they are not the last ones written:
    # the history outlives the columns of any one version of this script.
    columns = "\t".join(["date", "commit", "note", "load"] + header)
    last = ""
    if os.path.exists(history):
        with open(history) as file:
            for line in file:
                if line.startswith("date\t"):
                    last = line.rstrip("\n")
    os.makedirs(os.path.dirname(history), exist_ok=True)
    with open(history, "a") as file:
        if last != columns:
            file.write(columns + "\n")
        date = datetime.date.today().isoformat()
        for row in rows:
            which = commit if row[0] == "this" else other_commit
            what = f"{note} ({setup})" if row[0] == "this" else "(compared against)"
            file.write("\t".join([date, which, what, load] + row) + "\n")
    print(f"recorded in {history}")
PYTHON
