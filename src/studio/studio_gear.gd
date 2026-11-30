class_name StudioGear
extends RefCounted
## The studio's instruments (iteration 18, package B), made at the places of
## their pieces in the studio's file, in the file's order, each the kind its
## piece is (`StudioFacts`: the synthesizers on the tracks dealt them, the
## drum machine on its set, the easy machines, the laptop, the master from
## its seat, the fader by the door); and found again by kind, first or all,
## and what each easy machine is plugged into at the start.
##
## They are the studio's children, at their places in its own space, as they
## were when the studio held them in constants.

var studio: Studio
## Every instrument made, in the file's order, and its piece's facts.
var made: Array[Instrument] = []
var _facts: Array[StudioFacts.Placed] = []


func _init(of: Studio) -> void:
	studio = of


## Make every instrument the facts build, and tell the studio's song player
## which tracks its synthesizers play. In the studio's `_ready`: an
## instrument reads the engine's description as it is made, which a song
## player has only once it is in the tree.
func make(layout: StudioFacts) -> void:
	var music: SongPlayer = studio.music
	music.synthesizers.clear()
	for placed: StudioFacts.Placed in layout.placed:
		if not placed.built or not placed.kind in StudioFacts.INSTRUMENTS:
			continue
		var instrument: Instrument = _make(placed, music)
		if instrument == null:
			continue
		instrument.transform = placed.frame
		studio.add_child(instrument)
		made.append(instrument)
		_facts.append(placed)
		var synth: SynthKeyboard = instrument as SynthKeyboard
		if synth != null and not synth.track in music.synthesizers:
			music.synthesizers.append(synth.track)
	music.synthesizers.sort()


## Every instrument of a kind (and of that `what`), in the file's order.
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


## The instrument an easy machine is plugged into at the start, or null.
func plugged_at_start(machine: Instrument) -> Instrument:
	var at: int = made.find(machine)
	if at < 0 or _facts[at].into.is_empty():
		return null
	for index: int in made.size():
		if _facts[index].name == _facts[at].into:
			return made[index]
	return null


func _make(placed: StudioFacts.Placed, music: SongPlayer) -> Instrument:
	var made_now: Instrument = null
	match placed.kind:
		StudioFacts.SYNTH:
			var title: String = StudioSynths.title(placed.number - 1)
			made_now = SynthKeyboard.new(music, StringName(placed.track), true, title)
			made_now.gear_name = StudioSynths.tools_name(placed.number - 1)
		StudioFacts.DRUMS:
			made_now = DrumMachine.new(music, placed.drum_set)
			made_now.gear_name = Studio.DRUMS_NAME
		StudioFacts.EASY:
			made_now = _easy(placed.what, music)
		StudioFacts.LAPTOP:
			made_now = StudioLaptop.new(music)
		StudioFacts.MASTER:
			var master: MasterBox = MasterBox.new(music)
			master.gear_name = Studio.MASTER_NAME
			if placed.seated:
				# Worked sitting on the sofa; got up from in front of the table.
				master.stand_at = placed.frame.affine_inverse() * placed.seat
			made_now = master
		StudioFacts.FADER:
			made_now = PartyFader.new()
	return made_now


func _easy(what: String, music: SongPlayer) -> Instrument:
	match what:
		"lug":
			var lug: Lug = Lug.new(music)
			lug.gear_name = Studio.LUG_NAME
			return lug
		"chord_bar":
			var bar: ChordBar = ChordBar.new(music)
			bar.name = "ChordBar"
			bar.gear_name = Studio.CHORD_BAR_NAME
			return bar
		"crank":
			var crank: Crank = Crank.new(music)
			crank.gear_name = Studio.CRANK_NAME
			return crank
		"pot":
			var pot: BopPot = BopPot.new(music)
			pot.gear_name = Studio.POT_NAME
			return pot
		"mouth_choir":
			return MouthChoir.new(music)
	return null
