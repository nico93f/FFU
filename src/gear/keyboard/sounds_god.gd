class_name SoundsGod
extends RefCounted
## The god mode panel's lines for the synthesizers' sounds (iteration 15,
## package D), in the studio's section "The studio's synthesizers" (`Studio`
## adds them): whether a sound is heard as the pointer passes over it on a
## SOUNDS page (every synthesizer's at once), and how many sounds the player
## has saved as their own, and where.

## What was last said of the player's own sounds, and when the folder was
## read for it (the panel asks every frame its row is in sight).
static var _mine_said: String = ""
static var _mine_read_at: int = -1000


## The entries, on the page and in the section the book is at.
static func entries(book: GodBook) -> void:
	book.switch(&"studio.sounds.hear", "Sounds: heard as pointed at", _heard, _hear).said(
		"Every synthesizer's SOUNDS page plays a sound as the pointer passes over it."
	)
	book.info(&"studio.sounds.mine", "Sounds of your own", _mine)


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
