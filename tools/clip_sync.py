#!/usr/bin/env python3
"""Whether a clip's picture keeps step with its sound, by numbers: for
`tools/clip.sh --self-test`, which records a song of nothing but a kick on
every beat (120 a minute, so every kick falls on a frame boundary at 60 or 30
frames a second) looking down on the dance floor, which flashes with the kick.

    clip_sync.py AUDIO.wav FRAMES.txt LUMA.txt FPS SECONDS [BEAT]

AUDIO.wav is the clip's sound from its first frame, FRAMES.txt what `Music`
published each frame (`--shot-log`), LUMA.txt the clip's mean brightness a
frame, one number a line. It finds the kicks in the sound, the frames where
`Music.level(&"kick")` jumps, and the frames where the picture flashes, and
says for each kick how far the picture is from the sound: 0 is in step, a
positive number late. Exits 1 if anything is off. BEAT is the seconds
between kicks of another tempo (0.5 at 120 a minute): a kick that falls
between frame boundaries shows on the first frame that begins after it,
less than a frame late (at 125 a minute, 60 frames a second: +1.9 to +15.3
ms), and may fail the check, which is for kicks on boundaries.

Frame k (from 1) is shown from (k - 1) / FPS for 1 / FPS. Movie Maker mixes a
frame's audio after the frame is drawn, so the first frame has no report of
the engine yet and its first kick shows a frame late: kicks in the first two
frames are left out.
"""

import array
import math
import sys
import wave

BEAT = 0.5  # seconds between kicks at 120 a minute, unless given
WINDOW = 0.001  # seconds of sound a step of the envelope


def kicks_in(path: str) -> tuple[list[float], float, int]:
    """The start of every kick in seconds, the peak (0 to 1), the rate."""
    with wave.open(path, "rb") as w:
        rate = w.getframerate()
        channels = w.getnchannels()
        if w.getsampwidth() != 2:
            raise SystemExit("clip_sync: expected 16-bit audio")
        data = array.array("h", w.readframes(w.getnframes()))
    size = max(int(rate * WINDOW), 1)
    frames = len(data) // channels
    loud = [
        max(abs(data[i * channels + c]) for c in range(channels)) / 32768.0 for i in range(frames)
    ]
    envelope = [max(loud[i : i + size]) for i in range(0, frames, size)]
    peak = max(envelope) if envelope else 0.0
    found: list[float] = []
    last = -1.0
    for index, level in enumerate(envelope):
        before = max(envelope[max(index - 4, 0) : index], default=0.0)
        if level > 0.25 * peak and level > 3.0 * before:
            start = index * size
            # The first sample of the window that is a real part of the hit.
            first = next(
                (i for i in range(start, start + size) if loud[i] > level / 8.0), start
            )
            at = first / rate
            if at - last > BEAT / 2.0:
                found.append(at)
                last = at
    return found, peak, rate


def rises(values: list[float], jump: float) -> list[int]:
    """The frames (from 1) whose value is more than `jump` above the frame
    before's."""
    return [k + 1 for k in range(1, len(values)) if values[k] - values[k - 1] > jump]


def main() -> int:
    global BEAT
    if len(sys.argv) not in (6, 7):
        print(__doc__)
        return 2
    wav, frames_log, luma_path, fps_text, seconds_text = sys.argv[1:6]
    if len(sys.argv) == 7:
        BEAT = float(sys.argv[6])
    fps = float(fps_text)
    seconds = float(seconds_text)
    kicks, peak, rate = kicks_in(wav)
    kick_level: list[float] = []
    with open(frames_log) as f:
        next(f)
        for line in f:
            kick_level.append(float(line.split()[3]))
    with open(luma_path) as f:
        luma = [float(line) for line in f if line.strip()]

    wanted = [k * BEAT for k in range(math.ceil(seconds / BEAT - 1e-9))]
    failed = []
    print(f"sound: {len(kicks)} kicks, peak {peak:.3f}, {rate} Hz")
    if len(kicks) != len(wanted):
        failed.append(f"{len(kicks)} kicks heard, {len(wanted)} expected")
    # The engine starts a kick a few samples after its step (64 here): the
    # same for every kick. What must not happen is the kicks drifting apart.
    first = kicks[0] if kicks else 0.0
    worst_drift = max((abs(a - first - b) for a, b in zip(kicks, wanted)), default=0.0)
    print(
        f"the first kick starts {first * 1000:.2f} ms into the clip; the others"
        f" are at most {worst_drift * 1000:.3f} ms from a beat after it"
    )
    if worst_drift > 0.0005:
        failed.append(f"the kicks drift from the beat by {worst_drift * 1000:.2f} ms")

    music = rises(kick_level, 0.5)
    picture = rises(luma, 8.0)
    half_frame = 500.0 / fps
    print("kick at (s)   Music.level jumps (frame, ms)   the floor flashes (frame, ms)")
    for at in kicks:
        if at * fps < 2:
            continue
        due = int(at * fps + 1e-6) + 1
        row = f"{at:9.4f}"
        for name, frames in (("Music", music), ("picture", picture)):
            near = [k for k in frames if abs(k - due) <= 3]
            if not near:
                row += f"   {'none':>8}        "
                failed.append(f"{name} shows no kick near {at:.3f} s")
                continue
            offset = ((near[0] - 1) / fps - at) * 1000.0
            row += f"   {near[0]:5d} {offset:+7.1f} ms   "
            if abs(offset) > half_frame:
                failed.append(f"{name} is {offset:+.1f} ms from the kick at {at:.3f} s")
        print(row)
    extra = [k for k in picture if all(abs(k - (int(a * fps + 1e-6) + 1)) > 3 for a in kicks)]
    if extra:
        print(f"note: the picture also jumps at frames {extra[:10]}")
    for line in failed:
        print("FAIL", line)
    print("in step" if not failed else "out of step")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
