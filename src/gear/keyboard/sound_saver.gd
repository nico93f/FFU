class_name SoundSaver
extends RefCounted
## SAVE AS MINE on a synthesizer's big screen (iteration 15, package D):
## the sound it plays, shaped or not, kept under a name typed on the
## computer keyboard as one of the player's own (`SongPlayer.save_patch`,
## into `Patch.user_dir`: `user://patches/synth/`), in the family MINE of
## every synthesizer's SOUNDS page from then on, and at the next start. It
## keeps the sort it was made from (a keys sound saved is heard playing
## chords there). A cartridge written from the synthesizer carries it, as
## it carries any sound.
##
## While a name is typed every key that goes down is the name's (the
## letters are not notes meanwhile): Backspace rubs one out, Enter keeps
## it, Esc lets it be. Enter with nothing typed keeps the name offered.

const NAME_MOST: int = 28
const HINT: String = "type its name      Backspace  rub out      Enter  keep it      Esc  let it be"

## Whether a name is being typed.
var naming: bool = false
var typed: String = ""
## The name it is kept under if nothing is typed.
var offered: String = ""

var _keyboard: SynthKeyboard


func _init(keyboard: SynthKeyboard) -> void:
	_keyboard = keyboard


## Start typing a name for the sound it plays.
func start() -> void:
	naming = true
	typed = ""
	offered = _offer()


func cancel() -> void:
	naming = false
	typed = ""


## A key while a name is typed. Every key going down is taken (true); one
## coming up is let through, so that a note held from before stops.
func type_key(event: InputEvent) -> bool:
	if not naming:
		return false
	var key: InputEventKey = event as InputEventKey
	if key == null:
		return event is InputEventAction and event.is_pressed()
	if not key.pressed:
		return false
	var code: Key = key.keycode if key.keycode != KEY_NONE else key.physical_keycode
	match code:
		KEY_ESCAPE:
			if not key.echo:
				cancel()
				_keyboard.big.say("NOT SAVED")
		KEY_ENTER, KEY_KP_ENTER:
			if not key.echo:
				save(typed.strip_edges() if not typed.strip_edges().is_empty() else offered)
		KEY_BACKSPACE:
			typed = typed.left(-1)
		_:
			var letter: String = _letter_of(key, code, _keyboard.shift)
			if not letter.is_empty() and typed.length() < NAME_MOST:
				typed += letter
	return true


## Keep the sound under a name, as the player's own: a name a shipped
## sound has is kept as "NAME, mine"; one of the player's own is saved over.
## Returns the patch kept, or null if it could not be written.
func save(sound_name: String) -> Patch:
	naming = false
	typed = ""
	var title: String = sound_name.strip_edges().left(NAME_MOST)
	if title.is_empty():
		title = _offer()
	var shipped: Patch = Patch.find(Track.SYNTH, title)
	if shipped != null and not shipped.is_mine():
		title = "%s, mine" % title
	var music: SongPlayer = _keyboard.music
	var made: Patch = music.save_patch(_keyboard.track, title, "", _sort())
	if made == null:
		_keyboard.big.say("COULD NOT SAVE IT")
		return null
	_keyboard.big.sounds_saved()
	_keyboard.big.say("SAVED AS %s, IN MINE" % title.to_upper())
	return made


## What the name being typed shows: what is typed, or the name offered.
func shown() -> String:
	return typed if not typed.is_empty() else offered


## The sort the sound was made from: its sound's, or keys for one with no
## family.
func _sort() -> String:
	var from: Patch = _keyboard.big.sounds.current()
	if from != null and not from.group.is_empty():
		return SoundFamilies.sort_of(from)
	return ""


## The name offered: the sound's own if it is the player's, else its name
## and "mine".
func _offer() -> String:
	var from: Patch = _keyboard.big.sounds.current()
	var label: String = _keyboard.music.song.tracks[_keyboard.track].patch
	if from != null and from.is_mine():
		return from.name
	if label.is_empty():
		return "My sound"
	return "%s, mine" % label


## The character a key types: what the system says it is, or for a key
## event that does not say (a test's, a screenshot run's) the letter, digit
## or space of the key itself.
static func _letter_of(key: InputEventKey, code: Key, shift: bool) -> String:
	if key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return ""
	if key.unicode >= 32:
		return char(key.unicode)
	if code == KEY_SPACE:
		return " "
	if code >= KEY_A and code <= KEY_Z:
		var letter: String = char(code)
		return letter if key.shift_pressed or shift else letter.to_lower()
	if code >= KEY_0 and code <= KEY_9:
		return char(code)
	return ""
