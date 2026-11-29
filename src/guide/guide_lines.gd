class_name GuideLines
extends RefCounted
## What the sidekick says when something happens while a guided recipe is
## followed, as data: for each kind of moment a few lines to choose from, so
## that it does not repeat itself. A recipe's file may give its own for any
## of them (`"lines"`), and a step its own for the moment it is done
## (`"nailed"`, `"own_way"`) or for a hint (`"nudge"`); what a file leaves out
## is said from `DEFAULTS`.
##
## The moments (who decides which one it is: `GuideFollower`; who says the
## line: `GuideTalk`):
##
## - `hello`: the recipe starts.
## - `nailed`: the step was done just as asked. Praise; the next step follows.
## - `own_way`: the step came true another way: with more than was asked
##   for, or on another instrument.
## - `already`: a step further on came true before its turn.
## - `came_round`: a step the player had left behind came true after all.
## - `several`: more than one step came true at once.
## - `drifted`: the player left a step unfinished and went their own way,
##   the first time; `drifted_again`, every time after, at most now and then.
## - `taste`: a taste step, once the player has changed something and left
##   it; `said_so`: when they say it is good as it is.
## - `nudge`: nothing has happened for a long while on a step.
## - `back`: the recipe is picked up again; `fresh`: the song was started
##   again, empty.
## - `done`: every step is done; `done_own`: the end, with steps left behind.
##
## A line may hold `{step}`, the title of the step it is about, and
## `{count}`, how many steps came true at once.

const KINDS: PackedStringArray = [
	"hello",
	"nailed",
	"own_way",
	"already",
	"came_round",
	"several",
	"drifted",
	"drifted_again",
	"taste",
	"said_so",
	"nudge",
	"back",
	"fresh",
	"done",
	"done_own",
	"hold_on",
	"turn",
	"yours",
	"put_back",
]

## What is said when a recipe gives no line of its own. Plain on purpose
## (the user, 2026-11-29): instructions and facts, no voice. The user writes
## the real lines later, in the recipes' files.
const DEFAULTS: Dictionary[String, Array] = {
	"hello": ["A recipe. Follow the steps."],
	"nailed": ["Done."],
	"own_way": ["Done."],
	"already": ["{step}: already done."],
	"came_round": ["{step}: done."],
	"several": ["{count} steps done."],
	"drifted": ["Step skipped."],
	"drifted_again": ["Step skipped."],
	"taste": ["Done."],
	"said_so": ["Done."],
	"nudge": ["The rings show where to press."],
	"back": ["The recipe again."],
	"fresh": ["New song. The recipe starts again."],
	"done": ["The recipe is done."],
	"done_own": ["The recipe is done."],
	# A strict recipe (iteration 11, package B): a press that is not the step's,
	# the turn once the loop is built (every line of it is said, in order), the
	# line over the list of things to try, and the loop put back.
	"hold_on": ["Not this step."],
	"turn": ["The loop is built. Now change anything you like."],
	"yours": ["Things to try, in any order:"],
	"put_back": ["The loop is back as built."],
}


## The lines of a kind as a file wrote them: one line, or a list of them.
static func read(value: Variant) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	if value is String:
		if not (value as String).is_empty():
			lines.append(value)
	elif value is Array:
		for line: Variant in value as Array:
			if not str(line).is_empty():
				lines.append(str(line))
	return lines


## The lines to choose from for a moment: the recipe's own, or the defaults.
static func of(guide: Guide, kind: String) -> PackedStringArray:
	if guide != null and guide.lines.has(kind) and not guide.lines[kind].is_empty():
		return guide.lines[kind]
	return PackedStringArray(DEFAULTS.get(kind, []))


## A line with its blanks filled in.
static func fill(line: String, step: GuideStep = null, count: int = 0) -> String:
	var said: String = line.replace("{count}", str(count))
	if step != null:
		said = said.replace("{step}", step.title)
	return said
