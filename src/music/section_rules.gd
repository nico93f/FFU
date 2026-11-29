class_name SectionRules
extends RefCounted
## What a section says once instead of mute by mute (iteration 14, package
## C; `Section.only` and `Section.beats`): the bars a rule mutes, and how a
## song file writes and reads them. A section of format 2 may have:
##
## ```json
## "only": {"cymbal": "first", "snare": "last 8"},
## "beats": {"kick": [31]},
## "silent": [63]
## ```
##
## `only`: a track that plays only on the section's first bar, or its last,
## or the first (last) of every so many bars, counted from the section's
## top (from its end); the other bars are muted. `beats`: the beats a track
## is muted on, from 0 at the section's top (31 is the last beat of the
## eighth bar). `silent`: the beats the whole song is silent on. The
## engine's renderer reads them the same way (`audio/core/src/song.rs`).
##
## Static functions only.

const WORDS: PackedStringArray = ["", "first", "last"]


## The bars a track playing only on its `first` (or last) bar of every
## `every` bars (0: of the section) is muted on, in a section `bar_count`
## long: a bit each. The renderer's `only_mutes` is the same.
static func mutes_of(bar_count: int, first: bool, every: int) -> int:
	var mask: int = 0
	for bar: int in mini(bar_count, Section.MOST_BARS):
		var from: int = bar if first else bar_count - 1 - bar
		var plays: bool = from == 0 if every <= 0 else from % every == 0
		if not plays:
			mask = mask | (1 << bar)
	return mask


## A rule in words for a file: "first", "last 8"; "" for none.
static func said(rule: Vector2i) -> String:
	if rule.x != Section.FIRST and rule.x != Section.LAST:
		return ""
	return WORDS[rule.x] + (" %d" % rule.y if rule.y > 0 else "")


## A rule as a file says it ("first", "last 8"), or `Vector2i.ZERO` (every
## bar) if it is not one.
static func rule_of(words_said: Variant) -> Vector2i:
	if not words_said is String:
		return Vector2i.ZERO
	var words: PackedStringArray = (words_said as String).split(" ", false)
	if words.is_empty() or words.size() > 2 or not words[0] in ["first", "last"]:
		return Vector2i.ZERO
	var every: int = 0
	if words.size() == 2:
		every = words[1].to_int() if words[1].is_valid_int() else 0
		if every <= 0:
			return Vector2i.ZERO
	return Vector2i(WORDS.find(words[0]), every)


## What a song file says of a section's rules and beats, as its lines in a
## song of format 2 (none if it has none). `ids` are the tracks' ids, in the
## engine's order.
static func text(here: Section, ids: Array[StringName]) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var rules: PackedStringArray = PackedStringArray()
	for track: int in here.only:
		var words: String = said(here.only[track])
		if not words.is_empty():
			rules.append("%s: %s" % [JSON.stringify(String(ids[track])), JSON.stringify(words)])
	if not rules.is_empty():
		lines.append('      "only": {%s}' % ", ".join(rules))
	var muted: PackedStringArray = PackedStringArray()
	for track: int in here.mutes.size():
		var listed: PackedInt32Array = here.muted_beats(track)
		if not listed.is_empty():
			muted.append("%s: %s" % [JSON.stringify(String(ids[track])), _list_text(listed)])
	if not muted.is_empty():
		lines.append('      "beats": {%s}' % ", ".join(muted))
	var silent: PackedInt32Array = here.muted_beats(Section.WHOLE)
	if not silent.is_empty():
		lines.append('      "silent": %s' % _list_text(silent))
	return lines


## Reads a section's rules and beats from its part of a song file (`data`)
## into `here`, whose length is read already. What is wrong is left out and
## said in what it returns. `index_of` turns a track's id into its index (-1
## for none); `where` goes in front of each warning.
static func read(
	here: Section, data: Dictionary, index_of: Callable, where: String
) -> PackedStringArray:
	var warnings: PackedStringArray = PackedStringArray()
	var rules: Variant = data.get("only")
	if rules is Dictionary:
		for id: Variant in rules:
			var track: int = index_of.call(str(id))
			var rule: Vector2i = rule_of(rules[id])
			if track < 0 or rule.x == Section.EVERY_BAR:
				warnings.append('%sonly: "%s" is a track, and "first" or "last"' % [where, id])
			else:
				here.only[track] = rule
	elif rules != null:
		warnings.append('%s"only" is not an object' % where)
	var muted: Variant = data.get("beats")
	if muted is Dictionary:
		for id: Variant in muted:
			var track: int = index_of.call(str(id))
			if track < 0:
				warnings.append('%sbeats: there is no track "%s"' % [where, id])
			else:
				warnings.append_array(
					_read_beats(here, track, muted[id], "%sbeats: %s" % [where, id])
				)
	elif muted != null:
		warnings.append('%s"beats" is not an object' % where)
	if data.has("silent"):
		warnings.append_array(_read_beats(here, Section.WHOLE, data["silent"], where + "silent"))
	return warnings


# --- inside ---


static func _read_beats(
	here: Section, track: int, listed: Variant, where: String
) -> PackedStringArray:
	if not listed is Array:
		return PackedStringArray(["%s: not a list of beats" % where])
	var span: int = ceili(here.length_in_bars() * Section.BEATS_PER_BAR)
	var wrong: PackedStringArray = PackedStringArray()
	for beat: Variant in listed:
		if (beat is float or beat is int) and roundi(beat) >= 0 and roundi(beat) < span:
			here.set_beat_muted(track, roundi(beat), true)
		else:
			wrong.append("%s: there is no beat %s" % [where, beat])
	return wrong


static func _list_text(listed: PackedInt32Array) -> String:
	return JSON.stringify(Array(listed)).replace(",", ", ")
