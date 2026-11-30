class_name SoundsGod
extends RefCounted
## The god mode panel's lines for the synthesizers' sounds (iteration 15,
## package D), in the studio's section "The studio's synthesizers" (`Studio`
## adds them): whether a sound is heard as the pointer passes over it on a
## SOUNDS page (every synthesizer's at once), how many sounds the player
## has saved as their own, and where; and (iteration 16, package F) how many
## shipped sounds are marked NEW, by family.

## What was last said of the player's own sounds, and when the folder was
## read for it (the panel asks every frame its row is in sight); what is
## said of the sounds marked NEW.
static var _mine_said: String = ""
static var _mine_read_at: int = -1000
static var _new_said: String = ""


## The entries, on the page and in the section the book is at.
static func entries(book: GodBook) -> void:
	book.switch(&"studio.sounds.hear", "Sounds: heard as pointed at", _heard, _hear).said(
		"Every synthesizer's SOUNDS page plays a sound as the pointer passes over it."
	)
	book.info(&"studio.sounds.mine", "Sounds of your own", _mine)
	book.info(&"studio.sounds.new", "Sounds marked NEW", _fresh)


static func _heard() -> bool:
	return SoundBrowser.hears


static func _hear(on: bool) -> void:
	SoundBrowser.hears = on


## How many sounds of the player's own there are (MINE), and where: the
## folder read again a second at most.
static func _mine() -> String:
	if Time.get_ticks_msec() >= _mine_read_at + 1000:
		_mine_read_at = Time.get_ticks_msec()
		var folder: String = Patch.user_dir.path_join(Track.SYNTH)
		_mine_said = "%d, in %s" % [Song.list_files(folder).size(), folder]
	return _mine_said


## How many of the synthesizers' shipped sounds are marked NEW, and in which
## families ("28: BASS 8, PADS 5..."): the files read once (the shipped
## ones do not change while the game runs; the player's own are never NEW).
static func _fresh() -> String:
	if not _new_said.is_empty():
		return _new_said
	var families: SoundFamilies = SoundFamilies.new()
	var parts: PackedStringArray = PackedStringArray()
	var total: int = 0
	for family: SoundFamilies.Family in families.families:
		if family.fresh() > 0:
			parts.append("%s %d" % [family.title, family.fresh()])
			total += family.fresh()
	_new_said = "%d: %s" % [total, ", ".join(parts)] if total > 0 else "none"
	return _new_said
