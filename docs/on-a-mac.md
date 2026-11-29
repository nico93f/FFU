# Playing on a Mac

For the user's MacBook Pro. Written 2026-11-29 without a Mac to try it on: the scripts and `groovebox.gdextension` know macOS (the engine built as a `.dylib`, Godot found in its app), but nobody has run it there yet. If a step fails, the error goes to an agent.

## Once

1. **Xcode's command line tools** (git, python3, the compiler Rust needs): `xcode-select --install`
2. **Rust:** `curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh`, then open a new terminal.
3. **Godot 4.7** (the standard build, not .NET): download it from godotengine.org and drag `Godot.app` into `/Applications`. The scripts find it there. Somewhere else, set `export GODOT=/path/to/Godot.app/Contents/MacOS/Godot` in your shell's profile.
4. **The repository** (private, `origin` on GitHub): `git clone https://github.com/nico93f/FFU.git` (sign in with `gh auth login` first, or use SSH).
5. **The audio engine:** in the checkout, `tools/build.sh` (a minute or two the first time).

## Every time

- `tools/play.sh` plays the game in a window with sound, as on the PC; `tools/launch.py` is the menu with every option.
- `git pull` for the latest, then `tools/play.sh` again: it rebuilds the engine by itself when it changed.

## What is not there

- Your own levels (`my_levels/`) live only in the PC's play copy, never in the repository.
- The agents' tools that take screenshots and clips (`tools/shot.sh`, `tools/clip.sh`) open a hidden window on the PC's desktop (Hyprland) and do not work on a Mac. The game, the launcher, the alien lab and the listening page do not need them.
- Speed: nobody has measured the party on a Mac. The FPS counter is in the bottom right corner.
