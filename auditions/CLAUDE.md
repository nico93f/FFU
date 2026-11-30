# `auditions/`: proposals for the user to listen to and rate

Loaded when you work under `auditions/` (invisible to Godot), after the root `CLAUDE.md`. The user opens the listening page and does the listening; an agent never plays sound.

## Layout

- `auditions/` — invisible to Godot (`.gdignore`). Proposals for the user to listen to and rate, a folder a batch (`<date>-<what>/batch.json`, its sources, and a script that makes them), and `feedback.json`, the user's verdicts and notes (written by the page; commit it like any file). `2026-11-27-sounds/` is the first batch: `make.py` there writes its patches, kits and phrase songs; `2026-11-27-wavetables/` (N6) is a second, of wavetable sounds, made the same way; `2026-11-27-rides/` (iteration 6, A) the ones sent back, made again. Every kept proposal is in `patches/` and `kits/` now.

## Commands

- `tools/audition.sh` — the listening page, where the user rates proposals (sounds, kits, instruments...): it serves `http://localhost:8765/` and prints the address; the user opens it, never an agent. `--render BATCH` makes a batch's MP3s and spectrograms into `.shots/auditions/BATCH/` from the song files in its `songs/` folder (`--only`, `--stats`), `--check [BATCH]` checks a batch against the format, `--self-test` tries the server on a scratch folder, and `--page-test` drives the page in headless, muted Chromium on a scratch batch (run it after changing anything in `tools/audition/`). Verdicts and notes land in `auditions/feedback.json`: read them before designing more of the same. The format and the page are in `docs/specs/07-night-work.md`, "N4" and "As built by package N4".
- `python3 auditions/2026-11-27-instruments/make.py [--sounds] [--png DIR]` — the batch of ten instrument designs on paper (night package N5): remakes its SVG sheets, `batch.json`, `designs.md` and song files from `designs.py`, `faceplates*.py`, `room.py` and `sounds.py` (edit there, not the outputs); `--sounds` renders its phrases to MP3s in `.shots/auditions/2026-11-27-instruments/`. See "As built by package N5" in `docs/specs/07-night-work.md`. Running it rewrites its other song files with N3's `wave_*` knobs at their defaults (the same sound): commit only what you meant to change.
- `python3 auditions/2026-11-27-wavetables/make.py` — the batch of 33 wavetable sounds (night package N6), in the first batch's way: writes its patches (a game patch, its `base`, with changes; a choice by name, `wave_table="fold"`, `wave_lfo_sync="1/8"`), phrase songs and `batch.json`; then `tools/audition.sh --render 2026-11-27-wavetables`. See "As built by package N6".
- `python3 auditions/2026-11-27-rides/make.py` — the sounds the user sent back, made again (iteration 6, package A): the lo-fi and jazz rides, the brushes, the hum pad, each beside what was heard before; then `tools/audition.sh --render 2026-11-27-rides`. Its patches are in the game too (`patches/`, `kits/brushes.json`): change both. See "As built by package A" in `docs/specs/08-easy-instruments.md`.
- `python3 auditions/2026-11-29-modulation/make.py` — eight sounds that use iteration 16's package B (a wobble on each note, a pad breathing over 16 bars, a vibrato that comes in, an acid line with accents, a pluck by velocity, LFO 2 on the vowel filter, a smooth random texture, a pad whose wavetable ENV 2 moves), each beside the game's nearest, in package A's way (`2026-11-29-filters/make.py`); then `tools/audition.sh --render 2026-11-29-modulation`. A phrase may run longer than four bars with the band (`bars=16` for the breathing pad). See "As built by package B" in `docs/specs/20-sounds-that-move.md`.
- `python3 auditions/2026-11-27-studio-loops/make.py [--play]` — a house loop and a lo-fi loop made in the studio with nothing but its instruments (iteration 6, package H): `--play` plays both sessions of presses (`sessions.py` there) in a hidden window in real time and keeps the songs they leave; then `tools/audition.sh --render 2026-11-27-studio-loops`. Every press is kept as data in `presses/`. See "As built by package H".

## Gotchas

- On the listening page an audio file `<name>.now.mp3` is "Now in the game", the other side of `<name>.mp3` (A switches between them at the same place): render the same phrase with the game's sound for it. Keep the two within a dB or two to the ear (`--stats` gives every track's A-weighted level), or the louder one wins. Proposal patches live in the batch folder, never in `patches/`, and a synth note only slides (glide) if the note before it is held past its start.

## Elsewhere

- Rendering and its numbers (`tools/render.sh`, `--stats`): `tools/CLAUDE.md`, with ffmpeg's spectrogram sizes in its Gotchas.
- A new synth parameter is written into every patch in `patches/synth/`, and the synth's fingerprints: `audio/CLAUDE.md`.
