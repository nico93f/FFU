class_name MixerMouth
extends GearSlot
## One mouth of the stage's mixer: a track (`strip`) of a rack. It is E's
## `GearSlot` in everything that matters (a cartridge slams into it, is
## knocked out by another, is grabbed out of it, one that does not fit is
## spat out), with two differences:
##
## - It pours nothing (`music` is null): the mixer puts what goes in into
##   its rack (`MixerRacks.put_in`).
## - It catches only what the mixer sends to it. Its neighbours are a hand's
##   width away, so the mixer chooses, while the cartridge is still in the
##   player's hands, which mouth it goes into (the rack it is held over, the
##   nearer of the two mouths for its kind there; or, held right over a
##   mouth, that one, which spits out what is not for it), shows it, and
##   keeps to that choice when it is let go of (`Mixer.sending`).

## How far a cartridge the mixer sends here may be from the mouth and still
## be pulled in: from over the player's head beside the desk.
const SENT_FROM: float = 3.0

var mixer: Mixer = null
var rack: int = 0
var strip: int = 0

var _word: Label3D


func _init(kind: StringName, of_rack: int, of_strip: int) -> void:
	rack = of_rack
	strip = of_strip
	super([kind], null)
	takes_blanks = false
	reach = SENT_FROM
	var named: String = Song.strips()[strip].to_upper()
	_word = GearLook.print_on(named.insert(named.length() - 1, " "), 0.024, GearLook.INK)
	# Beside its MUTE (where an instrument's slot has WRITE).
	_word.position = Vector3(_size.x * 0.2, GearLook.PRINT_LIFT, write_place().z)
	add_child(_word)


## Whether it would take this cartridge, were it let go of now: it fits, and
## the mixer has chosen this mouth for it.
func would_take(thing: CartridgeThing) -> bool:
	return accepts(thing) and mixer != null and mixer.aimed == self


## It catches only what the mixer has sent to it.
func can_catch(thing: CartridgeThing) -> bool:
	return mixer != null and mixer.sending(thing) == self and super(thing)


## Whether it is pulling a cartridge in right now (a new one knocking the
## old one out is not the track going quiet).
func is_taking() -> bool:
	return _moving != null and not _refusing


## What is printed by it: its track, not its kind (the mixer's own label).
func _caption() -> String:
	return ""
