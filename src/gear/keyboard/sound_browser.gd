class_name SoundBrowser
extends RefCounted
## A synthesizer's SOUNDS page (iteration 15, package D): finding a sound as
## a producer finds a preset. The families down the left (bass, keys, pads,
## leads... and MINE, the player's own), the sounds of the one shown as
## cards, the rare ones marked; the sound the synthesizer plays now always
## shown, beside the one being heard.
##
## Heard as the pointer passes over a card, before it is taken: the engine
## plays the synthesizer's track in that sound (`SongPlayer.hear_sound`)
## while the song keeps its own, so the loop that is playing is heard in it;
## with the loop stopped, or nothing on the track, a short phrase of the
## sound's sort plays (`SoundPhrase`). Off the cards it plays its own again.
## A click takes it (`SongPlayer.apply_patch`): the track's knobs are the
## sound's from then on; TAKE BACK gives the one before.
##
## By the keys as well: Up and Down go along the family's sounds (each
## heard), Left and Right to the family before or after, Enter takes it,
## Ctrl Z takes it back.

## Whether sounds are heard as the pointer passes over them: the same on
## every synthesizer (the god mode panel's switch).
static var hears: bool = true

## What there is, read as the page opens.
var catalog: SoundFamilies
## The family shown, by its place in the catalog.
var family: int = 0
## The sound the keys are on, by its place in the family, or -1.
var cursor: int = -1
## The first sound shown, for a family of more than `SoundsLayout.CARDS_SHOWN`.
var first: int = 0
## The sound being heard over the track's own, or null.
var heard: Patch = null
## Whether it is heard in the loop (else as a phrase).
var in_loop: bool = false
var phrase: SoundPhrase = SoundPhrase.new()
var open: bool = false

var _keyboard: SynthKeyboard
## Whether what is heard was chosen by the keys (it stays while the pointer
## is off the cards) or by the pointer (it goes as the pointer leaves).
var _by_keys: bool = false
## The sound under the pointer as it was last seen, or null.
var _pointed: Patch = null
## The sound before the last one taken: its name and every knob.
var _before_name: String = ""
var _before: Dictionary[String, float] = {}
## The track's sound as it was last looked at, to follow it when it changes
## from elsewhere (the SOUND buttons, a cartridge).
var _label: String = ""
var _shaped_for: int = -1
var _shaped: bool = false


func _init(keyboard: SynthKeyboard) -> void:
	_keyboard = keyboard


# --- for the synthesizer ---


## The page comes up: the sounds read again, the sound it plays shown.
func opened() -> void:
	open = true
	if catalog == null:
		catalog = SoundFamilies.new(_track().kind)
	else:
		catalog.read()
	show_current()


func closed() -> void:
	stop_hearing()
	phrase.stop()
	_pointed = null
	open = false


## Once a frame while the page is up: the card under the pointer heard, or
## the track's own sound again off the cards; the phrase moved on.
func update(delta: float, under: GearPart) -> void:
	var track: Track = _track()
	if track.patch != _label and heard == null:
		show_current()
	var pointed: Patch = null
	if under != null and under.kind == SoundsLayout.CARD_ID:
		pointed = sound_on(under.index)
	# Only as the pointer comes onto another card: a card clicked (taken)
	# is not heard over again while it stays there, nor are the keys' moves
	# undone.
	if pointed != _pointed:
		_pointed = pointed
		if pointed != null:
			_by_keys = false
			cursor = sounds().find(pointed)
			hear(pointed)
		elif not _by_keys:
			stop_hearing()
	phrase.update(delta)


## A press on the page, by the spot's id. Returns whether it did something.
func press(id: String, shift: bool) -> bool:
	var spot: PackedStringArray = id.split(":")
	match spot[0]:
		SoundsLayout.FAMILY_ID:
			show_family(spot[1].to_int())
		SoundsLayout.CARD_ID:
			var sound: Patch = sound_on(spot[1].to_int())
			if sound == null:
				return false
			cursor = sounds().find(sound)
			take(sound)
		"more":
			_page_by(spot[1].to_int() * SoundsLayout.ROWS * (2 if shift else 1))
		SoundsLayout.TAKE_ID:
			var chosen: Patch = _chosen()
			if chosen != null:
				take(chosen)
		SoundsLayout.AGAIN_ID:
			var again: Patch = heard if heard != null else current()
			if again != null:
				_play_phrase(again)
		SoundsLayout.UNDO_ID:
			take_back()
		_:
			return false
	return true


## The wheel over the page: over the cards a column of them earlier or
## later (a family of more than are shown), over the families the family
## before or after.
func wheel(id: String, notches: int) -> bool:
	if id.begins_with(SoundsLayout.CARD_ID):
		_page_by(-notches * SoundsLayout.ROWS)
		return true
	if id.begins_with(SoundsLayout.FAMILY_ID):
		show_family(posmod(family - notches, catalog.families.size()))
		return true
	return false


## A key while the page is up. Returns whether it was the page's.
func key(event: InputEvent) -> bool:
	var pressed: InputEventKey = event as InputEventKey
	if pressed == null or not pressed.pressed:
		return false
	if pressed.ctrl_pressed or pressed.meta_pressed or _keyboard.ctrl:
		if pressed.physical_keycode == KEY_Z and not pressed.echo:
			take_back()
			return true
		return false
	match pressed.physical_keycode:
		KEY_UP, KEY_DOWN:
			_move_cursor(1 if pressed.physical_keycode == KEY_DOWN else -1)
		KEY_LEFT, KEY_RIGHT:
			var way: int = 1 if pressed.physical_keycode == KEY_RIGHT else -1
			show_family(posmod(family + way, catalog.families.size()))
		KEY_ENTER, KEY_KP_ENTER:
			var chosen: Patch = _chosen()
			if chosen != null and not pressed.echo:
				take(chosen)
		_:
			return false
	return true


# --- what it does ---


## Show a family, its first sounds; the keys on its first (or on the sound
## played now, if it is one of them).
func show_family(index: int) -> void:
	if catalog == null or index < 0 or index >= catalog.families.size():
		return
	family = index
	first = 0
	cursor = -1
	var now: Vector2i = catalog.find(_track().patch)
	if now.x == index:
		cursor = now.y
		_page_to(cursor)
	var shown: SoundFamilies.Family = catalog.families[index]
	_keyboard.big.say("%s: %s" % [shown.title, _count(shown)])


## Show the family of the sound it plays now, that sound under the keys.
func show_current() -> void:
	_label = _track().patch
	if catalog == null:
		return
	var now: Vector2i = catalog.find(_label)
	if now.x < 0:
		family = clampi(family, 0, catalog.families.size() - 1)
		cursor = -1
		return
	family = now.x
	cursor = now.y
	first = 0
	_page_to(cursor)


## Hear a sound over the track's own, in the loop or as a phrase.
func hear(sound: Patch) -> void:
	if not hears or sound == null:
		return
	heard = sound
	_keyboard.music.hear_sound(_keyboard.track, sound.params)
	in_loop = _heard_in_loop()
	if in_loop:
		phrase.stop()
	else:
		_play_phrase(sound)


## The track's own sound heard again.
func stop_hearing() -> void:
	if heard == null:
		return
	heard = null
	_by_keys = false
	phrase.stop()
	_keyboard.music.hear_own(_keyboard.track)


## Take a sound: every knob of it onto the track. The one before is kept
## for TAKE BACK.
func take(sound: Patch) -> void:
	var music: SongPlayer = _keyboard.music
	_keep_before()
	var playing_it: bool = heard == sound
	music.apply_patch(_keyboard.track, sound)
	heard = null
	_by_keys = false
	_label = sound.name
	if not playing_it and hears and not _heard_in_loop():
		_play_phrase(sound)
	_keyboard.big.say("%s PLAYS %s NOW" % [_keyboard.called(), sound.name.to_upper()])


## The sound before the last one taken, back on the track.
func take_back() -> void:
	if _before.is_empty():
		_keyboard.big.say("NOTHING TO TAKE BACK")
		return
	var back: Patch = Patch.new()
	back.name = _before_name
	back.kind = _track().kind
	back.params = _before.duplicate()
	stop_hearing()
	_keep_before()
	_keyboard.music.apply_patch(_keyboard.track, back)
	_label = back.name
	show_current()
	_keyboard.big.say(
		"BACK TO %s" % (back.name.to_upper() if not back.name.is_empty() else "THE SOUND BEFORE")
	)


# --- what it shows ---


## The sound the synthesizer plays now, as the catalog has it by its name,
## or null (a sound with no name, or one no longer in the files).
func current() -> Patch:
	if catalog == null:
		catalog = SoundFamilies.new(_track().kind)
	return catalog.sound_at(catalog.find(_track().patch))


## Whether the sound it plays now has had a knob turned since it was taken.
func shaped() -> bool:
	var music: SongPlayer = _keyboard.music
	if _shaped_for == music.revision:
		return _shaped
	_shaped_for = music.revision
	var sound: Patch = current()
	_shaped = false
	if sound != null:
		var values: Dictionary[String, float] = {}
		for param: String in sound.params:
			values[param] = music.get_param(param, _keyboard.track)
		_shaped = not sound.sounds_as(values)
	return _shaped


## The sounds of the family shown, as many as there are.
func sounds() -> Array[Patch]:
	if catalog == null or catalog.families.is_empty():
		return []
	return catalog.families[clampi(family, 0, catalog.families.size() - 1)].sounds


## How many rows of cards the family shown fills: its sounds spread evenly
## over the columns, down each (a family of six is two rows of three), ten
## at most.
func rows() -> int:
	var count: int = sounds().size()
	return clampi(ceili(count / float(SoundsLayout.COLUMNS)), 1, SoundsLayout.ROWS)


## The sound on the Nth card (`SoundsLayout.card`: down the first column of
## ten, then the next), or null.
func sound_on(card: int) -> Patch:
	if card < 0 or card >= SoundsLayout.CARDS_SHOWN or card % SoundsLayout.ROWS >= rows():
		return null
	var all: Array[Patch] = sounds()
	var index: int = first + (card / SoundsLayout.ROWS) * rows() + card % SoundsLayout.ROWS
	return all[index] if index < all.size() else null


## The card a sound of the family shown is on (paging to it), or -1: for
## the tools and tests, which point at a sound by its name.
func card_of(sound_name: String) -> int:
	var all: Array[Patch] = sounds()
	for index: int in all.size():
		if all[index].name == sound_name:
			_page_to(index)
			return _card_at(index)
	return -1


## The line over the page: what the pointer is over, or what is heard.
func says(under: GearPart) -> String:
	if under != null and under.kind == SoundsLayout.CARD_ID and sound_on(under.index) != null:
		var sound: Patch = sound_on(under.index)
		var how: String = "HEARD IN THE LOOP" if in_loop else "HEARD AS A PHRASE"
		if not hears:
			how = "NOT HEARD: HEAR IS OFF"
		var called: String = sound.name.to_upper()
		if sound.is_new():
			called += ", %s" % SoundFamilies.NEW_WORD
		return "%s   %s   CLICK: TAKE IT" % [called, how]
	if under != null and under.kind == SoundsLayout.FAMILY_ID and catalog != null:
		if under.index < catalog.families.size():
			var at: SoundFamilies.Family = catalog.families[under.index]
			return "%s: %s   CLICK TO SEE THEM" % [at.title, _count(at)]
	if heard != null:
		return (
			"HEARING %s   ENTER: TAKE IT   OFF THE CARDS: BACK TO YOUR OWN" % heard.name.to_upper()
		)
	return "POINT AT A SOUND TO HEAR IT, CLICK TO TAKE IT"


## How a sound is heard right now, in a few words.
func hearing_says() -> String:
	if heard == null:
		return ""
	if in_loop:
		return "IN THE LOOP"
	if not _keyboard.music.playing:
		return "AS A PHRASE: THE LOOP IS STOPPED"
	return "AS A PHRASE: %s HAS NO NOTES" % _keyboard.called()


# --- inside ---


func _track() -> Track:
	return _keyboard.music.song.tracks[_keyboard.track]


## The sound the keys are on, or the one heard.
func _chosen() -> Patch:
	var all: Array[Patch] = sounds()
	if cursor >= 0 and cursor < all.size():
		return all[cursor]
	return heard


## Whether the track is heard playing in the loop: the loop plays, and the
## track has notes and is let through.
func _heard_in_loop() -> bool:
	var music: SongPlayer = _keyboard.music
	return music.playing and not _track().notes.is_empty() and music.is_audible(_keyboard.track)


func _play_phrase(sound: Patch) -> void:
	phrase.start(_keyboard.music, _keyboard.track, SoundFamilies.sort_of(sound))


## Up or down the family's sounds, the one arrived at heard.
func _move_cursor(by: int) -> void:
	var all: Array[Patch] = sounds()
	if all.is_empty():
		return
	cursor = 0 if cursor < 0 else posmod(cursor + by, all.size())
	_page_to(cursor)
	_by_keys = true
	hear(all[cursor])
	if not hears:
		_keyboard.big.say("%s: ENTER TAKES IT" % all[cursor].name.to_upper())


## The card the sound at `index` of the family is on as paged now, or -1.
func _card_at(index: int) -> int:
	var shown: int = index - first
	if shown < 0 or shown >= rows() * SoundsLayout.COLUMNS:
		return -1
	return (shown / rows()) * SoundsLayout.ROWS + shown % rows()


## The cards paged so that the sound at `index` is shown (a family of more
## than thirty: a column of ten at a time).
func _page_to(index: int) -> void:
	if index < first:
		first = (index / SoundsLayout.ROWS) * SoundsLayout.ROWS
	elif index >= first + SoundsLayout.CARDS_SHOWN:
		first = (index / SoundsLayout.ROWS - SoundsLayout.COLUMNS + 1) * SoundsLayout.ROWS


func _page_by(by: int) -> void:
	var most: int = maxi(sounds().size() - SoundsLayout.CARDS_SHOWN, 0)
	most = ceili(most / float(SoundsLayout.ROWS)) * SoundsLayout.ROWS
	first = clampi(first + by, 0, most)


func _keep_before() -> void:
	var music: SongPlayer = _keyboard.music
	_before_name = _track().patch
	_before.clear()
	var described: Array = music.describe()["tracks"][_keyboard.track]["params"]
	for info: Dictionary in described:
		var param: String = info["name"]
		if not param in Patch.NOT_IN_A_PATCH:
			_before[param] = music.get_param(param, _keyboard.track)


static func _count(of: SoundFamilies.Family) -> String:
	var many: int = of.sounds.size()
	var said: String = "1 SOUND" if many == 1 else "%d SOUNDS" % many
	if of.id == SoundFamilies.MINE and many == 0:
		return "NONE YET: SHAPE A SOUND AND SAVE IT"
	var fresh: int = of.fresh()
	if fresh > 0:
		said += ", %d %s" % [fresh, SoundFamilies.NEW_WORD]
	var rare: int = of.rare()
	return said if rare == 0 else "%s, %d RARE" % [said, rare]
