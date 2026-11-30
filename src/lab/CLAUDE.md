# `src/lab/`: the alien lab

Loaded when you work under `src/lab/`, after the root `CLAUDE.md` (`tools/lab.sh` is the user's) and `src/CLAUDE.md`.

## Layout

- `lab/` — the alien lab: `AlienLab` (the scene's script), `LabPanel`, `LabStage`, `LabAlien`, `ValueEditor`, `RuleRow`, `LabSlider`, `LabChips`, `LabHistory`, `LabList`, `LabTheme`. See `docs/specs/06-alien-lab.md`; an agent looks at it with `tools/shot.sh res://src/lab/lab.tscn` (its `--arg`s and ids in the spec, "As built").
- `aliens/` (top level) — saved aliens (`singles/`) and recipes for aliens (`recipes/`), JSON by parameter name, made in the lab.

## Gotchas

- In the alien lab an alien is `AlienDesign` and a recipe is `AlienBreed`; `CreatureRecipe` is the kit's older word for one body. Do not call a generator a recipe in code.

## Elsewhere

- The kit's description of every parameter (`KitParams`, `CreatureParams`) and the recorded fingerprints: `src/creature/CLAUDE.md`.
