extends Node
## Dev-only: writes songs of what the Crank plays, for `tools/render.sh` to
## render and an agent to read: the shipped lo-fi and house songs' drums
## and sound, a bass and held chords following a progression, and on the
## lead the Crank's arpeggio, as REC writes it (its `ChordPart`), in several
## shapes, rates and sounds. Into `res://.shots/crank/`, one file each, and
## then it quits.
##
##     tools/shot.sh --frames 2 res://dev/crank_songs.tscn
##     tools/render.sh --song .shots/crank/lofi-up-8.json --name crank-lofi-up-8

const OUT: String = "res://.shots/crank"
## Each style: the shipped song it starts from, its progression, the bass's
## and the keys' sounds.
const STYLES: Dictionary[String, Array] = {
	"lofi": ["res://songs/lofi.json", [1, 4, 0, 5], "Round bass", "Felt keys"],
	"house": ["res://songs/house.json", [0, 5, 3, 6], "Pluck bass", "Warm pad"],
}
## Each take: style, name, shape, rate, octaves, gate (percent), sound.
const TAKES: Array[Array] = [
	["lofi", "up-8", CrankArp.Shape.UP, 1, 2, 30, "Music box"],
	["lofi", "updown-16", CrankArp.Shape.UP_DOWN, 3, 2, 30, "Kalimba"],
	["lofi", "bounce-8t", CrankArp.Shape.BOUNCE, 2, 2, 40, "Glass bell"],
	["lofi", "dice-16", CrankArp.Shape.DICE, 3, 2, 30, "Music box"],
	["lofi", "down-4", CrankArp.Shape.DOWN, 0, 1, 80, "Soft pluck"],
	["house", "up-16", CrankArp.Shape.UP, 3, 2, 20, "Glass pluck"],
	["house", "up-16t", CrankArp.Shape.UP, 4, 1, 20, "Bright pluck"],
	["house", "bounce-16-synth", CrankArp.Shape.BOUNCE, 3, 3, 40, "Soft lead"],
]


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for take: Array in TAKES:
		var song: Song = _style(take[0])
		var arp: CrankArp = CrankArp.new()
		arp.shape = take[2]
		arp.rate = take[3]
		arp.octaves = take[4]
		arp.gate = take[5] / 100.0
		var part: ChordPart = arp.part(null, song.progression.size())
		_follow(song, &"lead", part, take[6])
		var path: String = "%s/%s-%s.json" % [OUT, take[0], take[1]]
		song.name = "Crank, %s %s" % [take[0], take[1]]
		print("wrote ", path, ": ", song.save_file(path))


## A shipped song with its own melodic tracks taken away, a bass and held
## chords over the style's progression instead.
func _style(style: String) -> Song:
	var given: Array = STYLES[style]
	var song: Song = Song.load_file(given[0])
	song.progression = Progression.new(given[1])
	var bass: ChordPart = ChordPart.new()
	bass.low = 36
	bass.add(0, ChordPart.ROOT, 104, 6)
	bass.add(6, ChordPart.FIFTH, 86, 2)
	bass.add(10, ChordPart.ROOT, 92, 3)
	bass.add(14, ChordPart.BELOW_NEXT, 84, 2)
	_follow(song, &"bass", bass, given[2])
	var keys: ChordPart = ChordPart.new()
	keys.colour = Chord.WARM
	keys.voicing = Vector2i(52, 72)
	for voice: int in 4:
		keys.add(0, ChordPart.voice(voice), 72, 15, 100, voice * 4)
	_follow(song, &"keys", keys, given[3])
	return song


func _follow(song: Song, id: StringName, part: ChordPart, sound: String) -> void:
	var index: int = song.track_index(id)
	var track: Track = song.tracks[index]
	var patch: Patch = Patch.find(track.kind, sound)
	if patch != null:
		for param: String in patch.params:
			track.params[param] = patch.params[param]
		track.patch = patch.name
	track.chord_part = part.copy()
	track.rewrite(part.render(song))
	song.set_track_length(index, part.bars_over(song.progression.size()) * Song.STEPS_PER_BAR)
	song.update_length()
