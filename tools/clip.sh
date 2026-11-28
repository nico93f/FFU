#!/usr/bin/env bash
# Record a clip of the game with its sound, hidden and silent, as an MP4 for a
# phone or a social site; and look at it without ears: a contact sheet of the
# picture, the sound as a waveform and a spectrogram, and numbers.
#
#   tools/clip.sh                          the main scene, 15 seconds
#   tools/clip.sh --name stand --song res://songs/house.json \
#       --arg alien-seed=3 --arg rave-place=stand res://dev/rave.tscn
#   tools/clip.sh --seconds 8              how long (or --frames 480)
#   tools/clip.sh --fps 30                 frames a second (default 60)
#   tools/clip.sh --size 720x1280          upright, for phones (default 1280x720)
#   tools/clip.sh --crf 18                 the picture's quality, lower is better
#                                          and bigger (default 23: about 20 MB
#                                          for 15 s of the party at 720p60)
#   tools/clip.sh --from 2                 the first 2 seconds are played but
#                                          left out of the clip
#   tools/clip.sh --clean                  no hints or boxes over the picture
#                                          (`rave-hud=hidden`: in
#                                          res://dev/rave.tscn, the default
#                                          scene with it)
#   tools/clip.sh --input ... --arg ...    as tools/shot.sh: the frames of
#                                          --input count from the start of the
#                                          run, --from included; `--input
#                                          @FILE` reads them from a file (a
#                                          long camera move made by a script)
#   tools/clip.sh --log                    also NAME.frames.txt, what `Music`
#                                          published each frame, and NAME.wav,
#                                          the sound as it was mixed
#   tools/clip.sh --self-test              a few seconds of kicks, checked by
#                                          numbers: is the picture in step with
#                                          the sound, is the beat exact
#
# Writes into .shots/clips/ and prints the paths, after the numbers:
#
#   NAME.mp4              H.264 and AAC, ready to post
#   NAME.sheet.png        twelve frames a fixed time apart, each with its time
#   NAME.waveform.png     loudness over time, where hits land
#   NAME.spectrogram.png  frequency (log scale, low at the bottom) over time
#
# How it works: Godot's Movie Maker mode (`--write-movie`) runs the game a
# frame at a time at a fixed rate and mixes exactly a frame's worth of audio
# after each frame is drawn, into the file. It forces the dummy audio driver,
# which plays nothing (it is forced here as well): no sound reaches the
# speakers. Game time and the sound go together however slowly the frames
# are made, so music-driven pictures are right without --realtime (`Music`
# keeps the game's clock while recording: `_in_movie`). It runs slower than
# real time, about a third of it with the full crowd at 60 frames a second.
#
# The window opens on Hyprland's hidden special workspace, as tools/shot.sh's
# does. Outside Hyprland it refuses, unless --visible (still silent).
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

seconds=15
frames=""
fps=60
size="1280x720"
crf=23
from=0
name="clip"
scene=""
input=""
song=""
extra=()
clean=0
keep_log=0
visible=0
self_test=0
while [[ $# -gt 0 ]]; do
	case "$1" in
		--seconds) seconds="$2"; shift 2 ;;
		--frames) frames="$2"; shift 2 ;;
		--fps) fps="$2"; shift 2 ;;
		--size) size="$2"; shift 2 ;;
		--crf) crf="$2"; shift 2 ;;
		--from) from="$2"; shift 2 ;;
		--name) name="$2"; shift 2 ;;
		--song) song="$2"; shift 2 ;;
		--input) input="$2"; shift 2 ;;
		--arg) extra+=("--$2"); shift 2 ;;
		--clean) clean=1; shift ;;
		--log) keep_log=1; shift ;;
		--visible) visible=1; shift ;;
		--self-test) self_test=1; shift ;;
		-h | --help) sed -n '2,50p' "$0"; exit 0 ;;
		*) scene="$1"; shift ;;
	esac
done

fail() {
	echo "$*" >&2
	exit 1
}

[[ "$fps" =~ ^[0-9]+$ ]] && ((fps > 0 && 48000 % fps == 0)) ||
	fail "--fps must divide 48000 (the audio's rate), as 24, 25, 30, 50 and 60 do"
[[ "$size" =~ ^([0-9]+)x([0-9]+)$ ]] || fail "--size is WIDTHxHEIGHT, as 1280x720"
width="${BASH_REMATCH[1]}"
height="${BASH_REMATCH[2]}"
((width % 2 == 0 && height % 2 == 0)) || fail "--size must be even both ways (H.264)"
seconds_of() { awk -v f="$1" -v r="$fps" 'BEGIN { printf "%.3f", f / r }'; }
frames_of() { awk -v s="$1" -v r="$fps" 'BEGIN { printf "%d", s * r + 0.5 }'; }
[[ -n "$frames" ]] && seconds="$(seconds_of "$frames")"
clip_frames="$(frames_of "$seconds")"
((clip_frames > 0)) || fail "the clip has no frames"
skip_frames="$(frames_of "$from")"
from="$(seconds_of "$skip_frames")"
seconds="$(seconds_of "$clip_frames")"
total=$((skip_frames + clip_frames))

if [[ $self_test -eq 1 ]]; then
	name="self-test"
	seconds=4
	clip_frames="$(frames_of 4)"
	skip_frames=0
	from=0
	total="$clip_frames"
	scene="res://dev/rave.tscn"
	keep_log=1
	clean=1
	song="res://.shots/clips/self-test-kicks.json"
	extra=(--rave-view=top --alien-seed=3)
	input=""
fi
if [[ $clean -eq 1 ]]; then
	[[ -z "$scene" ]] && scene="res://dev/rave.tscn"
	[[ "$scene" == "res://dev/rave.tscn" ]] || fail "--clean needs res://dev/rave.tscn"
	extra+=(--rave-hud=hidden)
fi
if [[ "$input" == @* ]]; then
	input="$(tr -d '\n' <"${input#@}")" || fail "cannot read ${input#@}"
fi
if [[ -n "$song" ]]; then
	[[ "$song" == res://* || "$song" == /* ]] || song="res://$song"
	extra+=("--song=$song")
fi

import_project || exit 1
out_dir="$(realpath -m .shots/clips)"
mkdir -p "$out_dir"
work="$(mktemp -d "${TMPDIR:-/tmp}/f-project-clip.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT
raw="$work/raw.avi"
mp4="$out_dir/$name.mp4"
frames_log="$out_dir/$name.frames.txt"

if [[ $self_test -eq 1 ]]; then
	# A kick on every beat at 120 a minute and nothing else: every kick falls
	# on a frame boundary.
	python3 - "${song#res://}" <<-'EOF' || exit 1
		import json, sys
		song = json.load(open("songs/empty.json"))
		song["name"] = "Kicks"
		song["tempo"] = 120
		for track in song["tracks"]:
		    if track["id"] == "kick":
		        track["notes"] = [[step, 60, 127, 1] for step in (0, 4, 8, 12)]
		json.dump(song, open(sys.argv[1], "w"), indent=1)
	EOF
fi

# Each frame takes about 50 ms at 60 a second with the full crowd; this
# leaves room for a busy machine.
timeout_seconds=$((60 + total * 300 / 1000))
cmd=(timeout "$timeout_seconds" "$(command -v "$GODOT")" --path "$PWD" --disable-vsync
	--fixed-fps "$fps" --audio-driver Dummy --resolution "${width}x${height}" --write-movie "$raw")
[[ -n "$scene" ]] && cmd+=("$scene")
cmd+=(-- "--shot-dir=$work" "--shot-end=$total" "--shot-size=${width}x${height}")
[[ -n "$input" ]] && cmd+=("--shot-input=$input")
[[ $keep_log -eq 1 ]] && cmd+=("--shot-log=$frames_log")
cmd+=("${extra[@]}")

started="$EPOCHREALTIME"
log=""
code=2
[[ $visible -eq 0 ]] && { run_hidden "$timeout_seconds"; code=$?; }
if [[ $code -eq 2 && -z "$log" ]]; then
	[[ $visible -eq 0 ]] && fail "no hidden workspace to record on (Hyprland): --visible opens the window where it can be seen (still silent)"
	log="$("${cmd[@]}" 2>&1)"
	code=$?
fi
recorded="$(awk -v a="$started" -v b="$EPOCHREALTIME" 'BEGIN { printf "%.0f", b - a }')"

# The game quits while the music is still playing.
log="$(without_exit_leak_warning <<<"$log")"
if grep -qE "$ERROR_PATTERN" <<<"$log"; then
	echo "engine errors were printed during the run:" >&2
	grep -E -A2 "$ERROR_PATTERN" <<<"$log" >&2
	exit 1
fi
[[ $code -eq 124 ]] && fail "the game did not finish within ${timeout_seconds}s and was stopped"
if [[ $code -ne 0 ]]; then
	echo "godot exited with code $code" >&2
	echo "$log" >&2
	exit "$code"
fi
if ! grep -q '^Done recording movie' <<<"$log" || [[ ! -s "$raw" ]]; then
	echo "no movie was written" >&2
	echo "$log" >&2
	exit 1
fi

# The colours: Godot writes full-range JPEG frames (BT.601); phones and sites
# expect limited-range BT.709.
colour="scale=in_range=full:in_color_matrix=bt601:out_range=tv:out_color_matrix=bt709,format=yuv420p"
encode_started="$EPOCHREALTIME"
ffmpeg -v error -y -ss "$from" -i "$raw" -t "$seconds" \
	-vf "$colour" -c:v libx264 -preset medium -crf "$crf" -profile:v high -g $((fps * 2)) \
	-colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv \
	-c:a aac -b:a 192k -ar 48000 -movflags +faststart "$mp4" || fail "encoding the clip failed"
encoded="$(awk -v a="$encode_started" -v b="$EPOCHREALTIME" 'BEGIN { printf "%.0f", b - a }')"

# The sound of the clip as it was mixed, before AAC.
wav="$work/clip.wav"
[[ $keep_log -eq 1 ]] && wav="$out_dir/$name.wav"
ffmpeg -v error -y -ss "$from" -i "$raw" -t "$seconds" -vn -c:a pcm_s16le "$wav" ||
	fail "reading the clip's sound failed"

# --- the picture: a contact sheet, and whether it moves ---

tiles=12
if ((width >= height)); then columns=4; tile_width=480; else columns=6; tile_width=320; fi
rows=$((tiles / columns))
picks=""
for ((index = 0; index < tiles; index++)); do
	# The middle of each twelfth of the clip, in frames of the raw movie.
	frame=$((skip_frames + (2 * index + 1) * clip_frames / (2 * tiles)))
	picks+="${picks:++}eq(n\\,$frame)"
done
label="drawtext=text='%{pts\\:hms\\:-$from}':x=10:y=10:fontsize=$(((width < height ? width : height) / 22)):fontcolor=white:box=1:boxcolor=black@0.6:boxborderw=8"
sheet="$out_dir/$name.sheet.png"
ffmpeg -v error -y -i "$raw" \
	-vf "select='$picks',$label,scale=$tile_width:-2,tile=${columns}x${rows}:padding=4:color=0x15151c" \
	-frames:v 1 -update 1 "$sheet" || fail "making the contact sheet failed"

luma="$work/luma.txt"
ffmpeg -v error -ss "$from" -i "$raw" -t "$seconds" -an \
	-vf "signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-" -f null - 2>/dev/null |
	sed -n 's/^lavfi.signalstats.YAVG=//p' >"$luma"
moves="$(ffmpeg -v error -ss "$from" -i "$raw" -t "$seconds" -an \
	-vf "signalstats,metadata=print:key=lavfi.signalstats.YDIF:file=-" -f null - 2>/dev/null |
	sed -n 's/^lavfi.signalstats.YDIF=//p' |
	awk -v r="$fps" '
		NR == 1 { next }
		{ sum += $1; n++; if ($1 < 0.05) { still++; if (still > longest) longest = still } else still = 0 }
		END {
			if (n == 0) { print "no frames"; exit }
			printf "picture: changes %.2f a frame on average (of 255), longest still stretch %.2f s", sum / n, longest / r
			if (longest >= n) printf "  STILL: the picture does not move"
		}')"

# --- the sound: numbers and pictures ---

stats="$(ffmpeg -hide_banner -nostats -i "$wav" -af "astats=measure_perchannel=none,ebur128=peak=true:framelog=verbose" -f null - 2>&1)"
peak_db="$(awk -F': ' '/Peak level dB/ { v = $2 } END { print v }' <<<"$stats")"
rms_db="$(awk -F': ' '/RMS level dB/ { v = $2 } END { print v }' <<<"$stats")"
lufs="$(awk '/^ *I:/ { v = $2 } END { print v }' <<<"$stats")"
true_peak="$(awk '/^ *Peak:/ { v = $2 } END { print v }' <<<"$stats")"
verdict="$(awk -v p="$peak_db" 'BEGIN {
	if (p == "" || p == "-inf" || p + 0 < -60) print "SILENT"
	else if (p + 0 > -0.1) print "CLIPPING: it reaches full scale"
	else print "sound"
}')"
ffmpeg -v error -y -i "$wav" -lavfi "showspectrumpic=s=1200x600:legend=1:fscale=log:stop=16000" \
	-frames:v 1 "$out_dir/$name.spectrogram.png" || fail "drawing the spectrogram failed"
ffmpeg -v error -y -i "$wav" -lavfi \
	"color=c=0x15151c:s=1200x300[bg];[0:a]showwavespic=s=1200x300:split_channels=0:colors=0xffcc55[fg];[bg][fg]overlay" \
	-frames:v 1 "$out_dir/$name.waveform.png" || fail "drawing the waveform failed"

bytes="$(stat -c %s "$mp4")"
echo "clip: ${seconds} s at $fps fps, ${width}x${height}, $(awk -v b="$bytes" 'BEGIN { printf "%.1f MB (%.1f Mbit/s)", b / 1e6, b * 8 / 1e6 / '"$seconds"' }')"
echo "made in ${recorded} s recording and ${encoded} s encoding"
echo "$moves"
echo "$verdict: peak ${peak_db} dBFS, RMS ${rms_db} dBFS, loudness ${lufs} LUFS, true peak ${true_peak} dBTP"
echo "video: $mp4"
echo "sheet: $sheet"
echo "waveform: $out_dir/$name.waveform.png"
echo "spectrogram: $out_dir/$name.spectrogram.png"
[[ $keep_log -eq 1 ]] && echo "frames: $frames_log" && echo "audio: $wav"

if [[ $self_test -eq 1 ]]; then
	python3 tools/clip_sync.py "$wav" "$frames_log" "$luma" "$fps" "$seconds" || exit 1
	[[ "$verdict" == "sound" ]] || fail "the self-test's sound is wrong: $verdict"
	grep -q STILL <<<"$moves" && fail "the self-test's picture does not move"
	echo "self-test passed"
fi
