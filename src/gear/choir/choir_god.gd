class_name ChoirGod
extends RefCounted
## The god mode panel's section for the Mouth Choir (iteration 16, package
## G), on the MUSIC page (`Studio` adds it after "The easy machines", where
## its line of what it writes into is): what it sings now, its VOWEL from
## anywhere, and whether its heads move at all.


## The entries, on the page the book is at.
static func entries(book: GodBook, choir: MouthChoir) -> void:
	book.section(
		"The Mouth Choir", true, "The five heads: what they sing, the vowel, whether they move."
	)
	book.info(&"choir.sings", "Sings", _sings.bind(choir))
	(
		book
		. slider(&"choir.vowel", "Vowel", 0.0, 1.0, choir.vowel, choir.set_vowel)
		. shown(_vowel_words)
		. said(
			"Its synthesizer's vowel, A to U: the cutoff on the vowel filter, as VOWEL slides it."
		)
	)
	book.switch(&"choir.heads", "The heads move", _moving, _move).said(
		"Off: the heads stop where they are and nothing of them runs (to measure their cost)."
	)


## What it sings, in a line: its rhythm, how many mouths, its size, into
## what, and the notes each head sings now.
static func _sings(choir: MouthChoir) -> String:
	var style: ChoirStyle = choir.style
	var notes: PackedStringArray = PackedStringArray()
	for pitch: int in choir.singers.pitches:
		notes.append(choir.music.song.key.spell(pitch) if pitch >= 0 else "-")
	return (
		"%s, %d mouths, %s, into %s: %s"
		% [
			ChoirStyle.RHYTHMS[style.rhythm],
			style.mouths,
			ChoirStyle.SIZE_NAMES[style.size].to_lower(),
			choir.plug.into(),
			" ".join(notes)
		]
	)


static func _vowel_words(at: float) -> String:
	var nearest: int = clampi(roundi(at * 4.0), 0, ChoirVowel.VOWELS.size() - 1)
	return ChoirVowel.SOUNDS_LIKE[nearest].to_lower()


static func _moving() -> bool:
	return ChoirSingers.shown


static func _move(on: bool) -> void:
	ChoirSingers.shown = on
