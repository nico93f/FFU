class_name StepWriter
extends RefCounted
## Writing notes into the pattern a step at a time, without playing in time:
## choose a step, play what belongs there. It also keeps which bar the
## keyboard's sixteen step buttons stand for.
##
## It holds no notes: everything is read from the song of the keyboard's
## player (`music`) and written through it. What it does hold is the view
## (the chosen step, the bar on show) and what the next written note gets
## (velocity, length, chance).

const NONE: int = -1

## The chosen step of the pattern, or `NONE` while playing live.
var step: int = NONE
## The song player it writes into.
var music: SongPlayer
## Which bar the step buttons stand for while no step is chosen.
var pager: BarPager
## What a note gets when it is written, and how hard a key is hit when it is
## played.
var velocity: int = Note.DEFAULT_VELOCITY
var length: int = 1
var chance: int = Note.MAX_CHANCE


func _init(plays: SongPlayer) -> void:
	music = plays
	pager = BarPager.new(plays)


## The bar the step buttons stand for: the chosen step's, the one that is
## playing, or the one that was asked for.
func bar() -> int:
	if step != NONE:
		return clampi(step / Song.STEPS_PER_BAR, 0, music.song.bars() - 1)
	return pager.bar()


## A bar button: show that bar and stay on it. With a step chosen, the same
## step of that bar is chosen. Pressing the bar that is held lets the view
## follow the song again. With LENGTH lit it makes the pattern that many
## bars long instead (`BarPager.choose_length`).
func hold_bar(index: int) -> void:
	if pager.sets_length:
		pager.choose_length(index + 1)
		keep_inside()
		return
	if index < 0 or index >= music.song.bars():
		return
	if step != NONE:
		var moved: int = index * Song.STEPS_PER_BAR + step % Song.STEPS_PER_BAR
		step = mini(moved, music.song.length - 1)
	else:
		pager.hold(index)


## A step button: choose that step of the pattern, or let go of it if it is
## the chosen one. Returns whether a step is now chosen.
func choose(at: int) -> bool:
	if at < 0 or at >= music.song.length:
		return step != NONE
	if step == at:
		stop()
	else:
		step = at
	return step != NONE


## Go back to playing live. The bar that was being written stays on show
## until the song moves on.
func stop() -> void:
	if step != NONE:
		pager.show(step / Song.STEPS_PER_BAR)
	step = NONE
	pager.follow = true


## Step forwards or backwards through the pattern, round the ends. With no
## step chosen it starts at the beginning of the bar on show.
func move(by: int) -> void:
	if step == NONE:
		step = bar() * Song.STEPS_PER_BAR
	else:
		step = posmod(step + by, music.song.length)


## Keep the chosen step inside the pattern, which may have got shorter.
func keep_inside() -> void:
	if step >= music.song.length:
		step = music.song.length - 1


## The notes of a track that start on the chosen step, lowest first.
func notes(track: int) -> Array[Note]:
	var none: Array[Note] = []
	return none if step == NONE else music.song.tracks[track].notes_at(step)


## Play pitches into the chosen step: they are written there, or taken away
## if every one of them is there already. Returns whether they are there now.
func toggle(track: int, pitches: PackedInt32Array) -> bool:
	if step == NONE:
		return false
	var written: Track = music.song.tracks[track]
	var all_there: bool = true
	for pitch: int in pitches:
		all_there = all_there and written.has_note(step, pitch)
	for pitch: int in pitches:
		if all_there:
			music.remove_note(track, step, pitch)
		elif not written.has_note(step, pitch):
			music.put_note(track, step, pitch, velocity, length, chance)
	return not all_there


## Take every note of the track off the chosen step.
func clear(track: int) -> void:
	for note: Note in notes(track):
		music.remove_note(track, note.step, note.pitch)


## The velocity, length and chance the knobs show: those of the notes on the
## chosen step, or of what will be written next.
func shown_velocity(track: int) -> int:
	var there: Array[Note] = notes(track)
	return velocity if there.is_empty() else there[0].velocity


func shown_length(track: int) -> int:
	var there: Array[Note] = notes(track)
	return length if there.is_empty() else there[0].length


func shown_chance(track: int) -> int:
	var there: Array[Note] = notes(track)
	return chance if there.is_empty() else there[0].chance


## Turning a knob: the notes on the chosen step change, and so does what the
## next note gets. A note is replaced whole, so everything else about it is
## passed back as it was.
func set_velocity(track: int, value: int) -> void:
	velocity = clampi(value, Note.MIN_VELOCITY, Note.MAX_VELOCITY)
	for note: Note in notes(track):
		_rewrite(track, note, velocity, note.length, note.chance)


func set_length(track: int, value: int) -> void:
	length = clampi(value, 1, Song.MAX_STEPS)
	for note: Note in notes(track):
		_rewrite(track, note, note.velocity, length, note.chance)


func set_chance(track: int, value: int) -> void:
	chance = clampi(value, 1, Note.MAX_CHANCE)
	for note: Note in notes(track):
		_rewrite(track, note, note.velocity, note.length, chance)


## Write a note again with another velocity, length or chance, keeping its
## nudge and its repeat.
func _rewrite(track: int, note: Note, new_velocity: int, new_length: int, new_chance: int) -> void:
	music.put_note(
		track, note.step, note.pitch, new_velocity, new_length, new_chance, note.nudge, note.repeat
	)
