#!/usr/bin/env python3
"""Pictures of the full songs playing on the studio laptop's ARRANGE page:
the song loaded off the game's list, a block chosen, FROM HERE, and a
picture a few seconds in (`--realtime`, so the playhead is where the music
is).

    auditions/2026-11-28-full-house-techno/pictures.py OUT_DIR

writes OUT_DIR/<song>-<block>.png.
"""

import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE))
from play import index_of  # noqa: E402

# Each picture: the song's file on the list, the block to play from, and a
# name for it.
PICTURES = [
    ("factory/categories/house/songs/back-room-piano/song.json", 6, "back-room-piano-drop"),
    ("factory/categories/house/songs/house-full/song.json", 2, "house-full-break"),
    ("factory/categories/techno/songs/third-shift/song.json", 3, "third-shift-break"),
    ("factory/categories/techno/songs/squelch/song.json", 5, "squelch-acid-2"),
    ("factory/categories/techno/songs/techno-full/song.json", 4, "techno-full-build"),
]


def main(out: Path) -> None:
    out.mkdir(parents=True, exist_ok=True)
    for path, block, name in PICTURES:
        index = index_of(path)
        inputs = ["20:key=QuoteLeft", "30:key=Home"]
        frame = 34
        for _ in range(index):
            inputs.append(f"{frame}:key=Down")
            frame += 3
        inputs.append(f"{frame + 4}:key=Enter")
        inputs += ["140:key=A", f"160:tap=studio_laptop/block:{block}", "170:key=Enter",
                   f"175:hover=studio_laptop/block:{block}"]
        scratch = ROOT / ".shots" / "full-house-techno" / f"picture-{name}"
        if scratch.exists():
            shutil.rmtree(scratch)
        command = [
            str(ROOT / "tools" / "shot.sh"), "--realtime", "--out", str(scratch), "--frames", "560",
            "--input", ",".join(inputs), "--arg", "chords-bench=none", "--arg", "chords-go=100:laptop",
            "--arg", "alien-seed=3", "res://dev/chords.tscn",
        ]
        done = subprocess.run(command, cwd=ROOT, capture_output=True, text=True)
        if done.returncode != 0:
            sys.stderr.write(done.stdout[-1500:] + done.stderr[-1500:])
            raise SystemExit(f"{name}: the run failed")
        shutil.copyfile(scratch / "frame_0560.png", out / f"{name}.png")
        print(f"{name}: {out / (name + '.png')}")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
