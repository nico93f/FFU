class_name PotScreen
extends Control
## The Bop Pot's lip screen (iteration 15, package F, as page 01 of
## `auditions/2026-11-29-easy-inputs/` draws it): what the next turn of
## BUSY writes into the drum machine, in words. Hands off: NEXT TURN OF BUSY
## WRITES ALL 8 DRUMS; a blob held: TAK: SNARE AND CLAP, in its colour. With
## its cable out, that it writes nowhere. Drawn again only when that changes
## (`GearScreen.on_demand`).

const OVER: Rect2 = Rect2(10.0, 6.0, 620.0, 44.0)
const AIM: Rect2 = Rect2(10.0, 54.0, 620.0, 76.0)
const BACK: Color = Color(0.015, 0.02, 0.035)

var _pot: BopPot
var _drawn: Array = []


func _init(pot: BopPot) -> void:
	_pot = pot


func _process(_delta: float) -> void:
	var wanted: Array = [says(), _pot.plug.loose, _pot.held_blobs()]
	if wanted != _drawn:
		_drawn = wanted
		queue_redraw()


## What it says: its two lines, for tests.
func says() -> String:
	if _pot.plug.loose:
		return "NOT PLUGGED IN"
	return "NEXT TURN OF BUSY WRITES %s" % _pot.aim_words()


func _draw() -> void:
	var started: int = Time.get_ticks_usec()
	_draw_lip()
	PlugLook.drew(started)


func _draw_lip() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	Gear.outline(
		self, Rect2(Vector2(3.0, 3.0), size - Vector2(6.0, 6.0)), Color(1.0, 1.0, 1.0, 0.12), 8, 2
	)
	if _pot.plug.loose:
		Gear.text(self, AIM.merge(OVER), "NOT PLUGGED IN", 44, PlugLook.BY_HAND)
		return
	Gear.text(self, OVER, "NEXT TURN OF BUSY WRITES", 30, Gear.ACCENT)
	var held: Array[int] = _pot.held_blobs()
	var colour: Color = Color.WHITE
	if held.size() == 1:
		var tracks: Array[int] = _pot.writer.tracks_of(held[0])
		if not tracks.is_empty():
			colour = DrumLights.vivid(_pot.music.song.tracks[tracks[0]].color).lightened(0.25)
	Gear.text(self, AIM, _pot.aim_words(), 50, colour)
