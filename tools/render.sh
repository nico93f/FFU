#!/usr/bin/env bash
# Render the audio engine offline, so an agent can look at the sound it made.
# Plays nothing: it writes files.
#
#   tools/render.sh                                 4 bars, filter sweeping open
#   tools/render.sh --bars 2 --bpm 140 --cutoff 800
#   tools/render.sh --name closed --cutoff 300      output is .shots/audio/closed.*
#
# Other options are passed to the renderer (--rate, --resonance; see
# audio/core/src/bin/render.rs). Writes three files and prints their paths:
#
#   NAME.wav              the audio
#   NAME.spectrogram.png  frequency (log scale, low at the bottom) over time
#   NAME.waveform.png     loudness over time, where hits land
set -uo pipefail
source "$(dirname "$0")/_lib.sh"

name="render"
args=()
while [[ $# -gt 0 ]]; do
	case "$1" in
		--name) name="$2"; shift 2 ;;
		-h | --help) sed -n '2,14p' "$0"; exit 0 ;;
		*) args+=("$1"); shift ;;
	esac
done

out_dir=".shots/audio"
mkdir -p "$out_dir"
out_dir="$(realpath "$out_dir")"
wav="$out_dir/$name.wav"

cargo run -q --release --manifest-path "$CARGO_MANIFEST" -p groovebox-core --bin groovebox-render -- \
	--out "$wav" "${args[@]}" || exit 1

picture() {
	ffmpeg -v error -y -i "$wav" -lavfi "$1" -frames:v 1 "$2" || exit 1
}
picture "showspectrumpic=s=1200x600:legend=1:fscale=log:stop=16000" "$out_dir/$name.spectrogram.png"
picture "color=c=0x15151c:s=1200x300[bg];[0:a]showwavespic=s=1200x300:split_channels=0:colors=0xffcc55[fg];[bg][fg]overlay" \
	"$out_dir/$name.waveform.png"

echo "audio: $wav"
echo "spectrogram: $out_dir/$name.spectrogram.png"
echo "waveform: $out_dir/$name.waveform.png"
