class_name StudioGod
extends RefCounted
## The studio's entries in the god mode panel (`GodBook`), on its MUSIC page,
## folded (moved out of `Studio` in iteration 18's package C, which made them
## any number of each):
## - "The studio's synthesizers" (`StudioSynths`: a line a synthesizer, every
##   loop's length, every REC, the piano rolls', the sounds');
## - "The easy machines" (iteration 15, package B): a line a machine, what
##   it writes into and how what it wrote stands (`studio.into.lug`,
##   `studio.into.lug_2`: by the machine's tools' name), WRITE again on the
##   chords as they are, TAKE BACK on each (package F), and the cables put
##   back (package E: `StudioCables`); then the first Mouth Choir's own
##   section (`ChoirGod`, iteration 16's package G);
## - "The studio's gear" (package C): how many of each kind against the
##   limits (`studio.gear`), and a line for every instrument the studio's file
##   places (`studio.gear.synth_5`, `studio.gear.drums_2`, `studio.gear.lug_2`:
##   by the recipes' name), what it plays or writes into and what the tools
##   call it, or that it stands dark.

## What the panel calls each easy machine, by its `what`.
const MACHINES: Dictionary[String, String] = {
	"lug": "The Lug",
	"chord_bar": "The Chord Bar",
	"crank": "The Crank",
	"pot": "The Bop Pot",
	"mouth_choir": "The Mouth Choir",
}
## What a plug's state says, by `GearPlug.state()`.
const STATES: PackedStringArray = ["nothing written", "as written", "over old chords", "changed"]

var studio: Studio


func _init(of: Studio) -> void:
	studio = of


func entries(book: GodBook) -> void:
	studio.lineup.god_entries(book)
	book.section(
		"The easy machines",
		true,
		"What each writes into, and whether that still plays what it wrote, on which chords."
	)
	for machine: Instrument in easy_machines():
		var id: StringName = StringName("studio.into.%s" % machine.gear_name)
		book.info(id, _called(machine), _plug_says.bind(machine))
	(
		book
		. button(&"studio.write_again", "Write again on these chords", _write_again)
		. called("WRITE")
		. said(
			(
				"The Lug's groove, the Chord Bar's rhythm and what the Mouth Choir sang written"
				+ " over their synthesizers again."
			)
		)
	)
	(
		book
		. button(&"studio.take_back", "Take back each one's last press", _take_back_all)
		. called("TAKE BACK")
		. said("What each easy machine's last press wrote over, put back, as its TAKE BACK does.")
	)
	studio.cables.god_entries(book)
	if studio.mouth_choir != null:
		ChoirGod.entries(book, studio.mouth_choir)
	_gear(book)


## Every easy machine of the studio, the Lugs first, then the Chord Bars, the
## Cranks, the Bop Pots and the Mouth Choirs, each kind in the file's order.
func easy_machines() -> Array[Instrument]:
	var found: Array[Instrument] = []
	for what: String in StudioCables.ORDER:
		for machine: Variant in studio.all(StudioFacts.EASY, what):
			found.append(machine as Instrument)
	return found


## "The Lug", or "The Lug 2" where there are more.
func _called(machine: Instrument) -> String:
	var placed: StudioFacts.Placed = studio.gear.facts_of(machine)
	if placed == null:
		return machine.gear_name
	var called: String = MACHINES.get(placed.what, placed.title)
	return called if placed.of < 2 else "%s %d" % [called, placed.nth]


## Where an easy machine writes, and how what it wrote stands.
func _plug_says(machine: Instrument) -> String:
	var plug: GearPlug = machine.get("plug")
	if plug.loose:
		return "into nothing: its cable is out"
	var into: String = plug.title()
	if into == "DRUM MACHINE":
		into = "the drum machine"
	var back: int = plug.history.depth(studio.music.song)
	var more: String = ", %d to take back" % back if back > 0 else ""
	var pot: BopPot = machine as BopPot
	if pot != null:
		var how: String = "a beat changed there" if pot.writer.is_own() else "its grooves"
		return "into %s, %s%s" % [into, how, more]
	return "into %s, %s%s" % [into, STATES[plug.state()], more]


## The god mode panel's TAKE BACK: each easy machine's own.
func _take_back_all() -> void:
	for machine: Instrument in easy_machines():
		machine.call(&"take_back")


## The god mode panel's WRITE: every easy machine that writes over the chords
## writes again over the chords as they are now, as pressing its groove or
## its rhythm again would (a Mouth Choir only if it sang there).
func _write_again() -> void:
	for machine: Instrument in easy_machines():
		var lug: Lug = machine as Lug
		if lug != null and lug.chosen >= 0:
			lug.choose_groove(lug.chosen)
		var bar: ChordBar = machine as ChordBar
		if bar != null:
			bar.set_rhythm(bar.style.rhythm)
		var choir: MouthChoir = machine as MouthChoir
		if choir != null and choir.plug.state() != GearPlug.NOTHING:
			choir.sing(choir.style.rhythm)


# --- the studio's gear (package C) ---


func _gear(book: GodBook) -> void:
	book.section(
		"The studio's gear",
		true,
		(
			"Every instrument this studio's file places, by its name: six synthesizers and two"
			+ " drum machines have a sound each, one more stands dark."
		)
	)
	book.info(&"studio.gear", "In this studio", studio.layout.counts)
	# Its room (package D).
	book.info(&"studio.room", "The room", _room_says)
	book.switch(&"studio.walls", "Walls make way at gear", _walls_make_way, _let_walls).said(
		(
			"While you sit at an instrument, a wall between the camera and it (or its piano"
			+ " roll) is not drawn."
		)
	)
	for placed: StudioFacts.Placed in studio.layout.placed:
		if placed.gear.is_empty():
			continue
		var id: StringName = StringName("studio.gear.%s" % placed.gear)
		book.info(id, placed.title, _gear_says.bind(placed))


## The room (iteration 18, package D): "4 by 5 m, 2.7 high; the door 0.15 m
## from its left wall; windows 1 onto the party, 0 onto the night; out of
## the camera's way: left".
func _room_says() -> String:
	var box: StudioBox = studio.box
	var party: int = 0
	var night: int = 0
	for hole: StudioBox.Hole in studio.layout.holes:
		if not hole.name.is_empty():
			party += 1 if hole.side == StudioBox.FRONT else 0
			night += 0 if hole.side == StudioBox.FRONT else 1
	var hidden: PackedStringArray = PackedStringArray()
	for side: int in StudioBox.SIDES.size():
		if studio.walls.is_hidden(side):
			hidden.append(StudioBox.SIDES[side])
	var size: String = (
		"%s by %s m, %s high" % [_metres(box.across), _metres(box.deep), _metres(box.high)]
	)
	var door: String = "the door %.2f m from its left wall" % (-Studio.DOOR_HALF - box.left())
	var windows: String = "windows %d onto the party, %d onto the night" % [party, night]
	var away: String = ", ".join(hidden) if not hidden.is_empty() else "none"
	return "%s; %s; %s; out of the camera's way: %s" % [size, door, windows, away]


## Metres as few figures as they need: "4", "2.7".
static func _metres(length: float) -> String:
	if is_equal_approx(length, roundf(length)):
		return str(roundi(length))
	return String.num(length, 2)


func _walls_make_way() -> bool:
	return studio.walls.enabled


func _let_walls(on: bool) -> void:
	studio.walls.enabled = on


## What one instrument of the studio is doing, and what the tools call it:
## "bass 3, tools: studio_synth_5"; "into SYNTH 5, tools: lug_2"; "dark:
## NO TRACK LEFT".
func _gear_says(placed: StudioFacts.Placed) -> String:
	if placed.dark:
		return "dark: %s (the engine has none for it)" % StudioFacts.NO_TRACK.to_lower()
	var instrument: Instrument = studio.gear.named(placed.gear)
	if instrument == null:
		return "taken out"
	var what: String = ""
	match placed.kind:
		StudioFacts.SYNTH:
			var synth: SynthKeyboard = instrument as SynthKeyboard
			what = studio.music.song.tracks[synth.track].title.to_lower()
		StudioFacts.DRUMS:
			what = "the drums of set %d" % (placed.drum_set + 1)
		StudioFacts.EASY:
			var plug: GearPlug = instrument.get("plug")
			what = "into nothing" if plug.loose else "into %s" % plug.title()
		StudioFacts.LAPTOP:
			what = "the song's chords and ARRANGE"
		StudioFacts.MASTER:
			what = "the song's master"
		StudioFacts.FADER:
			what = "the party let in"
	return "%s, tools: %s" % [what, instrument.gear_name]
