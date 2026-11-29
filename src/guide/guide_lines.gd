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
	"heard",
	"yours",
	"small_change",
	"big_change",
	"put_back",
	"still_solo",
	"still_mute",
	"soloed",
	"muted",
]

## What is said when a recipe gives no line of its own.
const DEFAULTS: Dictionary[String, Array] = {
	"hello": ["Hi. I know how this goes on paper. You know how it feels. Let's go."],
	"nailed":
	[
		"Nice.",
		"Yes. Exactly that.",
		"Textbook. I should know, I am the textbook.",
		"That's it.",
		"Correct. Does it sound good too? I can never tell.",
	],
	"own_way":
	[
		"Not how I'd have done it. Works though.",
		"Oh, with extras. I'll allow it.",
		"That counts. Your way, but it counts.",
	],
	"already":
	[
		"Oh, you're ahead of me. {step}: done.",
		"{step} already? I was getting to that.",
		"Skipping ahead. I like the confidence.",
	],
	"came_round":
	[
		"Ha. {step} after all.",
		"Look at that: {step}. No rush, I said. I didn't, but still.",
	],
	"several":
	[
		"Whoa. That was {count} steps in one go.",
		"{count} at once. Show-off.",
	],
	"drifted":
	[
		"Okay, I guess you want to make your own version. That's cool. That's what music is about.",
	],
	"drifted_again":
	[
		"Your way again. I'm following.",
		"Off the recipe. Fine by me.",
		"Noted. Carrying on.",
	],
	"taste":
	[
		"If you like it, I like it. I think.",
		"Sounds right to you? Then it's right.",
		"Good ears. I only have numbers.",
	],
	"said_so":
	[
		"As it is, then. Your call, always.",
		"Kept. You're the one with the ears.",
	],
	"nudge":
	[
		"Still there? No hurry. The step isn't going anywhere.",
		"Stuck? Look for the rings: they show where to press.",
	],
	"back": ["Welcome back. Where were we."],
	"fresh": ["A clean slate. From the top, then."],
	"done": ["That's the whole recipe. You made that. I only read it out."],
	"done_own":
	[
		"That's the end of my recipe, and not quite my recipe. It's yours. Better that way.",
	],
	# A strict recipe's beats (iteration 11, package B).
	"heard": ["That's it. Now listen."],
	"yours": ["Yours now: tune it, mess with it. Nothing here can break."],
	"small_change":
	[
		"Huh, that's interesting. That might work just fine. Music is all about trying new things.",
		"A little twist. I wouldn't have. That's probably why you should.",
	],
	"big_change":
	[
		"Oh okay, you want to make your own stuff, huh. Ruled by no rules. I like it.",
		"That's not my recipe any more. Good. It was only ever a recipe.",
	],
	"put_back": ["Back as the recipe wrote it. No harm done, none ever is."],
	"still_solo":
	["You still have something soloed: that's why it's lonely in here. F2 again if you mean it."],
	"still_mute":
	["Something is still muted: the song is missing a piece. F2 again if you mean it."],
	"soloed": ["Solo: just that one, alone. Now you hear what it's really doing."],
	"muted": ["Muted. That's the song without it. Miss it yet?"],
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
