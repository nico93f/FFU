class_name StudioGear
extends RefCounted
## The studio's instruments (iteration 18, package B), made at the places of
## their pieces in the studio's file, in the file's order, each the kind its
## piece is (`StudioFacts`: the synthesizers on the tracks dealt them, the
## drum machines on their sets, the easy machines, the laptops, the masters
## from their seats, the fader by the door); and found again by kind, first
## or all, by the name the recipes give it, and what each easy machine is
## plugged into at the start.
##
## Since package C any number of each: every one is called what its piece's
## facts say (`StudioFacts._name_them`: SYNTH 5, DRUM MACHINE 2, LUG 2 on it;
## `drums_2`, `lug_2` to the recipes, `named`; `studio_drums_2`, `lug_2` to
## the tools, `gear_name`). One with no track left (a seventh synthesizer, a
## third drum machine) is made and stands dark (`dark`, `DarkGear`): not an
## instrument of the studio's (`made`), nobody's to play.
##
## They are the studio's children, at their places in its own space, as they
## were when the studio held them in constants.

var studio: Studio
## Every instrument made that plays, in the file's order, and its piece's
## facts.
var made: Array[Instrument] = []
## The ones that stand dark, in the file's order.
var dark: Array[Instrument] = []
var _facts: Array[StudioFacts.Placed] = []


func _init(of: Studio) -> void:
	studio = of


## Make every instrument the facts build, and those that stand dark, and
## tell the studio's song player which tracks they play. In the studio's
## `_ready`: an instrument reads the engine's description as it is made,
## which a song player has only once it is in the tree.
func make(layout: StudioFacts) -> void:
	var music: SongPlayer = studio.music
	music.placed.clear()
	for placed: StudioFacts.Placed in layout.placed:
		if not placed.stands_there() or not placed.kind in StudioFacts.INSTRUMENTS:
			continue
		var instrument: Instrument = _make(placed, music)
		if instrument == null:
			continue
		instrument.transform = placed.frame
		instrument.gear_name = placed.tools
		_keep_the_way_off_inside(instrument, placed, layout.box)
		if placed.dark:
			DarkGear.darken(instrument, placed.title)
			studio.add_child(instrument)
			dark.append(instrument)
			continue
		if (
			placed.nth > 1
			and (placed.kind == StudioFacts.LAPTOP or placed.kind == StudioFacts.MASTER)
		):
			# They work the one song: the first's lines in the god mode panel
			# are every one's (two would be one id twice).
			instrument.remove_from_group(GodBook.GROUP)
		studio.add_child(instrument)
		made.append(instrument)
		_facts.append(placed)
		# What the song player's song uses: every track an instrument placed
		# plays, empty or not (its rows on ARRANGE before it has a note).
		if placed.kind == StudioFacts.SYNTH or placed.kind == StudioFacts.DRUMS:
			for track: int in instrument.wipes():
				if not track in music.placed:
					music.placed.append(track)
	music.placed.sort()


## Every instrument of a kind (and of that `what`) that plays, in the file's
## order.
func all(kind: StringName, what: String = "") -> Array[Instrument]:
	var found: Array[Instrument] = []
	for index: int in made.size():
		if not is_instance_valid(made[index]):
			continue
		var placed: StudioFacts.Placed = _facts[index]
		if placed.kind == kind and (what.is_empty() or placed.what == what):
			found.append(made[index])
	return found


## The first of a kind (and `what`), or null.
func first(kind: StringName, what: String = "") -> Instrument:
	var found: Array[Instrument] = all(kind, what)
	return found[0] if not found.is_empty() else null


## The instrument the recipes and the dev scenes call that (`synth_5`,
## `drums_2`, `lug_2`, `laptop`), if it plays; or null.
func named(gear: String) -> Instrument:
	for index: int in made.size():
		if _facts[index].gear == gear and is_instance_valid(made[index]):
			return made[index]
	return null


## What a piece of the studio's facts says of an instrument made from it
## (one that plays), or null.
func facts_of(instrument: Instrument) -> StudioFacts.Placed:
	var at: int = made.find(instrument)
	return _facts[at] if at >= 0 else null


## What an instrument is called on its body and in the game's words (SYNTH
## 5, DRUM MACHINE 2, LUG 2; LUG when it is the only one).
func title_of(instrument: Instrument) -> String:
	var placed: StudioFacts.Placed = facts_of(instrument)
	return placed.title if placed != null else ""


## The instrument an easy machine is plugged into at the start, or null.
func plugged_at_start(machine: Instrument) -> Instrument:
	var at: int = made.find(machine)
	if at < 0 or _facts[at].into.is_empty():
		return null
	for index: int in made.size():
		if _facts[index].name == _facts[at].into:
			return made[index]
	return null


## Where the player is put down on leaving an instrument (`exit_at`) is
## behind a back-row machine as today's studio has them, on the room's side
## of the row; turned towards a wall (the bedroom's Lug, a Bop Pot against a
## side wall) that is past the wall, and the player fell out of the world
## (iteration 18, package F1). Such a one puts them down where its player
## stands instead, which the editor's walk from the door reaches (E1).
static func _keep_the_way_off_inside(
	instrument: Instrument, placed: StudioFacts.Placed, box: StudioBox
) -> void:
	if box == null or not placed.stands.is_finite():
		return
	var off: Vector3 = placed.frame * instrument.exit_at
	var room: Rect2 = box.floor_area().grow(-Player.RADIUS)
	if not room.has_point(Vector2(off.x, off.z)):
		instrument.exit_at = Vector3(placed.stands.x, 0.0, placed.stands.z)


func _make(placed: StudioFacts.Placed, music: SongPlayer) -> Instrument:
	var made_now: Instrument = null
	match placed.kind:
		StudioFacts.SYNTH:
			# One standing dark plays nothing: it is built on the keys, and never
			# runs, nor has a slot.
			var track: StringName = (
				SynthKeyboard.HOME_TRACK if placed.dark else StringName(placed.track)
			)
			made_now = SynthKeyboard.new(music, track, not placed.dark, placed.title)
		StudioFacts.DRUMS:
			var drums: DrumMachine = DrumMachine.new(music, placed.drum_set, not placed.dark)
			# Named on it only when there are two or more.
			if placed.of > 1:
				drums.title = placed.title
			made_now = drums
		StudioFacts.EASY:
			made_now = _easy(placed.what, music)
		StudioFacts.LAPTOP:
			made_now = StudioLaptop.new(music)
		StudioFacts.MASTER:
			var master: MasterBox = MasterBox.new(music)
			if placed.seated:
				# Worked sitting on the sofa; got up from in front of the table.
				master.stand_at = placed.frame.affine_inverse() * placed.seat
			made_now = master
		StudioFacts.FADER:
			made_now = PartyFader.new()
	if made_now != null and placed.nth > 1 and not String(made_now.name).is_empty():
		made_now.name = "%s%d" % [made_now.name, placed.nth]
	return made_now


func _easy(what: String, music: SongPlayer) -> Instrument:
	match what:
		"lug":
			return Lug.new(music)
		"chord_bar":
			var bar: ChordBar = ChordBar.new(music)
			bar.name = "ChordBar"
			return bar
		"crank":
			return Crank.new(music)
		"pot":
			return BopPot.new(music)
		"mouth_choir":
			return MouthChoir.new(music)
	return null
