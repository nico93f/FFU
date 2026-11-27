#!/usr/bin/env bash
# Render a song with the audio engine offline, so an agent can look at the
# sound it made. Plays nothing: it writes files and prints numbers.
#
#   tools/render.sh                                 songs/starter.json, 4 bars
#   tools/render.sh --song songs/lofi.json          a song file, its whole length
#   tools/render.sh --song songs/lofi.json --solo keys --name keys
#   tools/render.sh --song songs/lofi.json --set tape_hiss=0 --set keys.level=0.2
#   tools/render.sh --song songs/lofi.json --patch keys=patches/synth/warm-pad.json
#   tools/render.sh --song songs/starter.json --kit kits/dusty.json --fill 4
#                                                   a kit on the drums, and the
#                                                   fill held through bar 4
#   tools/render.sh --name closed --cutoff 300      output is .shots/audio/closed.*
#   tools/render.sh --song tests/data/sections.json a song of sections, whose
#                                                   parts change on bar lines
#   tools/render.sh --song songs/lofi.json --engines 3 --no-stats
#                                                   three engines on one clock,
#                                                   timed together
#   tools/render.sh --describe                      every parameter, as tables
#   tools/render.sh --wavetables                    a picture of every wavetable's
#                                                   frames, in .shots/audio/wavetables/
#   tools/render.sh --linear ...                    the spectrogram on a straight
#                                                   frequency scale up to half the
#                                                   sample rate, where an alias shows
#                                                   as a line going the wrong way
#
# Other options are passed to the renderer (--bars, --tail, --bpm, --rate,
# --seed, --mute, --sweep, --hold, --fill, --press, --no-stats, --engines,
# --follower-first). --help shows them all, after this, and the form of a
# song of sections.
# Writes three files and prints their paths, after the numbers: peak, loudness
# and where the energy sits, for the mix and for each track alone.
#
#   NAME.wav              the audio
#   NAME.spectrogram.png  frequency (log scale, low at the bottom) over time
#   NAME.waveform.png     loudness over time, where hits land
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

renderer() {
	cargo run -q --release --manifest-path "$CARGO_MANIFEST" -p groovebox-core --bin groovebox-render -- "$@"
}

wavetables() {
	local dir
	dir="$(realpath -m .shots/audio/wavetables)"
	mkdir -p "$dir"
	renderer --wavetables "$dir" >/dev/null || exit 1
	for svg in "$dir"/*.svg; do
		rsvg-convert "$svg" -o "${svg%.svg}.png" || exit 1
	done
	echo "wavetables: $dir/wavetables.png (all of them), and one NAME.png each"
}

name="render"
song="songs/starter.json"
scale="showspectrumpic=s=1200x600:legend=1:fscale=log:stop=16000"
args=()
while [[ $# -gt 0 ]]; do
	case "$1" in
		--name) name="$2"; shift 2 ;;
		--song) song="$2"; shift 2 ;;
		--linear) scale="showspectrumpic=s=1200x600:legend=1:fscale=lin"; shift ;;
		--describe | --describe-json) renderer "$1"; exit $? ;;
		--wavetables) wavetables; exit $? ;;
		-h | --help) sed -n '2,36p' "$0"; echo; renderer --help; exit $? ;;
		*) args+=("$1"); shift ;;
	esac
done

out_dir=".shots/audio"
mkdir -p "$out_dir"
out_dir="$(realpath "$out_dir")"
wav="$out_dir/$name.wav"

renderer --song "$song" --out "$wav" "${args[@]}" || exit 1

picture() {
	ffmpeg -v error -y -i "$wav" -lavfi "$1" -frames:v 1 "$2" || exit 1
}
picture "$scale" "$out_dir/$name.spectrogram.png"
picture "color=c=0x15151c:s=1200x300[bg];[0:a]showwavespic=s=1200x300:split_channels=0:colors=0xffcc55[fg];[bg][fg]overlay" \
	"$out_dir/$name.waveform.png"

echo "audio: $wav"
echo "spectrogram: $out_dir/$name.spectrogram.png"
echo "waveform: $out_dir/$name.waveform.png"
