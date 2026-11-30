extends Node
## Dev-only: the game, with a test bench for the song's chords standing in
## the studio where the laptop will (`dev/chord_bench.gd`): the song's
## progression and the CHORD PROGRESSION part, pressed by the pointer.
##
##     tools/shot.sh --arg chords-focus=20 --input 60:tap=bench/progression:1 res://dev/chords.tscn
##
## It reads:
## - `chords-studio=NAME`: the studio is that studio's file (by its name in
##   a folder of studios, or its path: iteration 18, package B), not the
##   one the level opens onto. Its places and views below are the
##   playground's studio's.
## - `chords-song=res://...`: the studio's song is that song file (given
##   before the other arguments here that change it).
## - `chords-wipe=lead,keys`: those tracks of the studio's song emptied.
## - `chords-progression=1,4,0,5`: the studio's song gets that progression
##   (degrees, 0 is chord 1) at the start.
## - `chords-key=9,minor`: and that key.
## - `chords-parts`: the bench's PARTS at the start: notes on every synth
##   track over the chords, and a quiet beat (with no bench as well).
## - `chords-play`: the studio's song plays from the start.
## - `chords-focus=FRAME`: the player is focused on the bench at that frame
##   (the close view; `key=Tab` looks up at the room).
## - `chords-track=bass|keys|lead`: the track the bench's part shows.
## - `chords-hand=FRAME`: at that frame a note is written on the bass by
##   hand, as SYNTH 1 would (the Lug then says CHANGED ON SYNTH 1).
## - `chords-view=NAME`: a camera of its own: `plan` (the studio from above,
##   its roof taken away), `row` (the back row of places from the front of
##   the room), `across` (the bench from the doorway), `sofa` (from the
##   sofa's end), `beside` (from where the Chord Bar's player will stand),
##   `lug` (the Lug from beside its player), `lug_back` (the Lug from the
##   sofa's side), `door` (the door's wall from the middle of the room: the
##   fader by the door, iteration 15's package S); and the cables' (package
##   E: `src/studio/CLAUDE.md`), and the Mouth Choir's (`choir`, from in
##   front of it; `choir_door`, from the door: iteration 16, package G), and
##   the big studio's of the tests (`big_door`, `big_left`, `big_dark`,
##   `big_right`, `big_drums`: iteration 18, package C), and any studio's,
##   worked out from its room (package D: `room_door`, `room_window`,
##   `room_corner`, `room_back`, `room_hall`, `room_plan`; `_view_of`).
##   `chords-view=FRAME:NAME` cuts to one at that
##   frame (the hints left up), `chords-view=FRAME:player` back.
## - `chords-place=X,Z,DEGREES`: the player stands there in the studio at
##   the start, facing that way (0 the glass, 180 the back): for carrying a
##   cable's plug (iteration 15, package E: `--input 30:grab`).
##   `chords-place=FRAME:X,Z,DEGREES` (as often as wanted): there at that
##   frame, leaving whatever they were at.
## - `chords-places`: the places of iteration 6's gear marked on the floor,
##   each with its name, its floor and where its player stands.
## - `chords-strips=N`: N more parts lying at the places in the back row, as
##   N instruments will have them, for measuring what they cost.
## - `chords-bench=none`: no bench (for measuring the studio without it).
##   With the bench in, the studio's laptop (package D) is taken out: the
##   bench stands in its place.
## - `chords-laptop=FRAME`: no bench, and the player is focused on the
##   studio's laptop at that frame. `chords-laptop=none`: no laptop either.
## - `chords-lug=play`: the Lug plays BOUNCE, the song playing;
##   `chords-lug=none`: the same, with the Lug taken out of the studio, for
##   measuring what it costs; `chords-lug=noshadow`: with nothing of it
##   casting a shadow.
## - `chords-without=NAME`: the studio's gear of that name (`chord_bar`,
##   `synth_1`...: a variable of `Studio`) is hidden, does not run and does
##   not draw its screen, for measuring what it costs.
## - `chords-crank=none`: the studio's Crank hidden and resting (for
##   measuring the studio without it); `chords-crank=turn`: the Crank turned
##   all through, playing.
## - `chords-save=FRAME:PATH`: write the studio's song to PATH at that frame,
##   for `tools/render.sh --song PATH`.
## - `chords-go=FRAME:NAME,FRAME:NAME...`: at each frame the player walks up
##   to the studio's gear of that name (a variable of `Studio`: `laptop`,
##   `pot`, `lug`, `chord_bar`, `crank`, `synth_1` to `synth_4`, `drums`, `master`;
##   past those `synth_5`, and the second of a kind `drums_2`, `lug_2`...)
##   and focuses on
##   it, leaving whatever they were at, as `E` in front of it would; the walk
##   itself is skipped (package H's sessions, `auditions/2026-11-27-studio-loops/`).
## - `chords-measure=FROM:FRAMES`: from frame FROM, measure FRAMES frames and
##   write what one costs to `.shots/chords_measure.txt` (the Crank's and the
##   master's own lighting too, while they run, and drawing a synthesizer's
##   piano roll while one is open: `roll_us`; its SOUNDS and SHAPE pages:
##   `sounds_us`, `shape_us`, and how often each was drawn, iteration 15's
##   package D; the hands at the instruments, `hands_us` and
##   `hands_processed`, and the pointer's outline, `pointer_us`, iteration
##   17's package A; with the room round a face dimmed, and framing the face
##   of what is sat at, a call, `face_frame_us`, and finding the section
##   under the pointer, `section_at_us`, package C; the Mouth Choir's heads,
##   `choir_us`, iteration 16's package G). Run it without `--realtime`.
## - `chords-time=FRAME`: at that frame, change the progression a hundred
##   times, write the Lug's groove and the Chord Bar's rhythm a hundred times
##   each and ask the Lug's plug how SYNTH 1 stands after an edit, and write
##   how long each took, and what one part's lighting costs a frame, to
##   `.shots/chords_time.txt`.

const MAIN: PackedScene = preload("res://src/main.tscn")
const BENCH: GDScript = preload("res://dev/chord_bench.gd")
const OUT: String = "res://.shots/chords_measure.txt"
const VIEWS: Dictionary[String, Array] = {
	"plan": [Vector3(0.0, 17.0, 18.65), Vector3(0.0, 0.0, 18.64)],
	"row": [Vector3(0.0, 2.6, 17.4), Vector3(0.0, 0.6, 22.3)],
	"across": [Vector3(0.4, 1.7, 14.2), Vector3(0.0, 0.9, 21.6)],
	"sofa": [Vector3(-1.6, 1.25, 19.6), Vector3(0.1, 0.9, 21.7)],
	"beside": [Vector3(-2.3, 1.55, 22.9), Vector3(0.0, 0.85, 21.7)],
	"lug": [Vector3(-2.75, 1.45, 23.3), Vector3(-4.5, 0.75, 21.9)],
	"lug_back": [Vector3(-1.9, 1.5, 19.5), Vector3(-4.5, 0.8, 21.8)],
	"door": [Vector3(-0.5, 1.75, 17.2), Vector3(0.7, 1.25, 13.4)],
	# Iteration 15, package E: the cables across the room from its left wall,
	# from the right, from the back over the sofa; SYNTH 1's jack close; the
	# Lug's sign and socket from behind; the drum machine's jack.
	"cables": [Vector3(-5.5, 2.3, 18.4), Vector3(0.6, 0.3, 18.2)],
	"cables_right": [Vector3(5.5, 2.3, 18.4), Vector3(-0.6, 0.3, 18.2)],
	"cables_back": [Vector3(0.0, 3.1, 23.2), Vector3(0.0, 0.2, 16.0)],
	"jack": [Vector3(-3.75, 1.3, 16.55), Vector3(-4.3, 0.85, 15.45)],
	"lug_out": [Vector3(-3.8, 1.65, 20.4), Vector3(-4.25, 1.05, 21.45)],
	"drums_jack": [Vector3(4.1, 1.35, 18.9), Vector3(3.85, 0.85, 17.95)],
	"lug_cable": [Vector3(-2.7, 2.2, 23.5), Vector3(-4.2, 0.4, 17.4)],
	"synth4_jack": [Vector3(4.25, 1.85, 17.05), Vector3(2.3, 0.85, 15.6)],
	"synth4_jack_close": [Vector3(2.95, 1.4, 16.75), Vector3(2.55, 0.9, 15.45)],
	"synth4_sign": [Vector3(2.62, 1.08, 15.95), Vector3(2.62, 0.92, 15.42)],
	# Iteration 16, package G: the Mouth Choir from in front of it (the
	# glass's side, its heads singing to the room), and from the door.
	"choir": [Vector3(2.35, 1.5, 18.05), Vector3(2.75, 1.05, 19.85)],
	"choir_door": [Vector3(0.3, 1.75, 14.3), Vector3(2.75, 0.95, 19.8)],
	# Iteration 18, package C: the big studio of the tests
	# (`tests/data/studios/big.json`): from just inside the door, wide; the
	# three synthesizers along its left wall, SYNTH 7 dark; SYNTH 7 close; its
	# right wall (DRUM MACHINE 2, LUG 2, LAPTOP 2); both drum machines. A third
	# number is the view's lens (degrees).
	"big_door": [Vector3(0.0, 3.05, 13.7), Vector3(0.0, 0.2, 19.2), 74.0],
	"big_left": [Vector3(-1.5, 2.05, 18.0), Vector3(-5.2, 0.8, 18.0), 62.0],
	"big_dark": [Vector3(-3.85, 1.7, 19.8), Vector3(-5.2, 0.95, 19.8)],
	"big_right": [Vector3(1.0, 2.3, 18.2), Vector3(5.0, 0.6, 18.4), 62.0],
	"big_drums": [Vector3(0.9, 2.5, 19.9), Vector3(4.2, 0.8, 16.6)],
}

var _main: Node3D
var _studio: Studio
var _bench: Instrument = null
var _frame: int = 0
var _cues: Array[Array] = []
var _measure_from: int = -1
var _measure_frames: int = 0
var _measured: Dictionary[String, float] = {}
## Every pair of hands at an instrument in the game, found once.
var _hands: Array[GearHands] = []
var _last_usec: int = 0
## An open piano roll's drawing, all told, and its drawings, when last
## measured (-1: not yet).
var _roll_spent: Vector2i = Vector2i(-1, -1)
var _roll_over: int = 0
## The big screens' other pages' drawing, all told, as the measuring began.
var _pages_from: Dictionary[String, float] = {}
## The studio's Lug, while it is taken out of it (`chords-lug=none`).
var _no_lug: Lug = null
## The cables' scripts' time, all told, when last measured (-1: not yet).
var _cables_from: int = -1
## The camera a cut goes to (`chords-view=FRAME:NAME`), once made.
var _cut: Camera3D = null
## The Mouth Choir's heads' time, all told, when last measured (-1: not yet).
var _choir_from: int = -1
## What is measured as it stands, not a frame's average.
var _kept: Dictionary[String, float] = {}
## The easy machines' screens' drawing, all told, as the measuring began
## (-1: not yet).
var _easy_from: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	_main = MAIN.instantiate()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--chords-studio="):
			var asked: String = arg.trim_prefix("--chords-studio=")
			var studio: Level = Level.studio_named(asked)
			_main.set(&"studio_level", studio if studio != null else Level.open(asked))
	add_child(_main)
	_studio = _main.get("studio")
	var music: SongPlayer = _studio.music
	var with_bench: bool = true
	var with_laptop: bool = true
	var view: String = ""
	var strips: int = 0
	for arg: String in OS.get_cmdline_user_args():
		var pieces: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		var value: String = pieces[1] if pieces.size() > 1 else ""
		match pieces[0]:
			"chords-bench":
				with_bench = value != "none"
			"chords-laptop":
				with_bench = false
				with_laptop = value != "none"
				if with_laptop:
					_cues.append([value.to_int(), "laptop", ""])
			"chords-view":
				if value.contains(":"):
					var cut: PackedStringArray = value.split(":", true, 1)
					_cues.append([cut[0].to_int(), "view", cut[1]])
				else:
					view = value
			"chords-strips":
				strips = value.to_int()
			"chords-lug":
				_lug(value)
			"chords-without":
				var gone: Node3D = _studio.get(value)
				gone.visible = false
				gone.process_mode = Node.PROCESS_MODE_DISABLED
				for screen: Node in gone.find_children("*", "SubViewport", true, false):
					(screen as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
				# The cables' jacks and signs stand on the instruments: gone too.
				if gone is StudioCables:
					for jack: CableJack in (gone as StudioCables).jacks:
						jack.visible = false
					for cable: GearCable in (gone as StudioCables).cables:
						cable.out.visible = false
			"chords-crank":
				_crank_cue(value)
			"chords-place":
				if value.contains(":"):
					var cue: PackedStringArray = value.split(":", true, 1)
					_cues.append([cue[0].to_int(), "place", cue[1]])
				else:
					_place(value.split(","))
	if with_bench:
		_bench = BENCH.new(music)
		# Where the studio's laptop stands (the back row's middle, if it has
		# none).
		_bench.transform = (
			_studio.laptop.transform
			if _studio.laptop != null
			else Transform3D(Basis.IDENTITY, Playground.STUDIO_LAPTOP_AT - Playground.STUDIO_DOOR)
		)
		_studio.add_child(_bench)
		(_main.get("gear") as Array).append(_bench)
	if with_bench or not with_laptop:
		_take_laptop_out()
	for arg: String in OS.get_cmdline_user_args():
		var pieces: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		var value: String = pieces[1] if pieces.size() > 1 else ""
		match pieces[0]:
			"chords-song":
				music.open_song(value)
			"chords-wipe":
				var gone: Array[int] = []
				for id: String in value.split(","):
					gone.append(music.song.track_index(StringName(id)))
				music.clear_tracks(gone)
			"chords-progression":
				var degrees: Array = []
				for number: String in value.split(","):
					degrees.append(number.to_int())
				music.set_progression(Progression.new(degrees))
			"chords-key":
				var key: PackedStringArray = value.split(",")
				music.set_key(key[0].to_int(), key[1] if key.size() > 1 else "major")
			"chords-parts":
				BENCH.write_parts_on(music)
			"chords-play":
				music.set_playing(true)
			"chords-focus":
				_cues.append([value.to_int(), "focus", ""])
			"chords-track":
				if _bench != null:
					var strip: GearProgression = _bench.get("strip")
					strip.show_track(music.song.track_index(StringName(value)))
					strip.colour = Chord.WARM if value != "bass" else Chord.PLAIN
			"chords-hand":
				_cues.append([value.to_int(), "hand", ""])
			"chords-places":
				_mark_places()
			"chords-save":
				var cue: PackedStringArray = value.split(":", true, 1)
				_cues.append([cue[0].to_int(), "save", cue[1] if cue.size() > 1 else ""])
			"chords-go":
				for each: String in value.split(","):
					var cue: PackedStringArray = each.split(":", true, 1)
					_cues.append([cue[0].to_int(), "go", cue[1] if cue.size() > 1 else ""])
			"chords-time":
				_cues.append([value.to_int(), "time", ""])
			"chords-measure":
				var cue: PackedStringArray = value.split(":")
				_measure_from = maxi(cue[0].to_int(), 1)
				_measure_frames = maxi(cue[1].to_int() if cue.size() > 1 else 300, 1)
	if strips > 0 and _bench != null:
		_lay_strips(strips)
	var asked: Array = _view_of(view)
	if not asked.is_empty():
		var from_above: bool = view == "plan" or view == "room_plan"
		if from_above:
			_studio.roof.visible = false
		var camera: Camera3D = Camera3D.new()
		camera.fov = 52.0 if not from_above else 46.0
		if asked.size() > 2:
			camera.fov = asked[2]
		add_child(camera)
		camera.look_at_from_position(
			asked[0], asked[1], Vector3.FORWARD if from_above else Vector3.UP
		)
		camera.make_current()
		_studio.camera = camera
		(_main.get("hud") as CanvasLayer).visible = false
	elif not view.is_empty():
		push_error("chords-view: no view called %s" % view)


## A cut to one of the views, its camera of its own (the hints left up), or
## back to the camera that follows the player (`player`).
func _cut_to(name: String) -> void:
	var rig: CameraRig = _main.get("rig")
	var asked: Array = _view_of(name)
	if name == "player" or asked.is_empty():
		rig.camera.make_current()
		_studio.camera = rig.camera
		return
	if _cut == null:
		_cut = Camera3D.new()
		add_child(_cut)
	_cut.fov = asked[2] if asked.size() > 2 else 52.0
	_cut.look_at_from_position(asked[0], asked[1], Vector3.UP)
	_cut.make_current()
	_studio.camera = _cut


## A view by its name: one of `VIEWS` (the playground's studio's, in the
## world), or (iteration 18, package D) one worked out from the room of
## whatever studio is built, so that it fits any: `room_door` (from the
## doorway to the far corner), `room_window` (from the back out of the first
## window in the front), `room_corner` (from high over the doorway, the
## whole room), `room_back` (from high on the back wall
## to the front), `room_hall` (its front from the party, 7 m out),
## `room_plan` (from above, its roof taken away). [] if none.
func _view_of(name: String) -> Array:
	if VIEWS.has(name):
		return VIEWS[name]
	if not name.begins_with("room_") or _studio == null:
		return []
	var box: StudioBox = _studio.box
	var far: float = box.back()
	var near: float = Studio.FRONT
	var from: Vector3 = Vector3.ZERO
	var to: Vector3 = Vector3.ZERO
	var lens: float = 70.0
	match name:
		"room_door":
			from = Vector3(0.0, 1.65, near + 0.25)
			to = Vector3(box.right() if box.middle >= 0.0 else box.left(), 0.8, far)
		"room_window":
			var window: float = box.middle
			for hole: StudioBox.Hole in _studio.layout.holes:
				if hole.side == StudioBox.FRONT and not hole.name.is_empty():
					window = hole.along()
					break
			from = Vector3(window, 1.55, far - 0.5)
			to = Vector3(window, 1.35, near - 6.0)
			lens = 62.0
		"room_corner":
			from = Vector3(0.0, box.high - 0.15, near + 0.2)
			to = Vector3(box.middle, 0.3, far - 0.8)
			lens = 82.0
		"room_back":
			from = Vector3(box.middle, box.high - 0.25, far - 0.3)
			to = Vector3(box.middle, 0.7, near + 0.5)
			lens = 78.0
		"room_hall":
			from = Vector3(box.middle, 2.4, near - 7.0)
			to = Vector3(box.middle, 1.3, near + 1.0)
			lens = 66.0
		"room_plan":
			var middle: Vector3 = box.air().get_center()
			from = Vector3(middle.x, maxf(box.across, box.deep) * 1.3, middle.z + 0.01)
			to = Vector3(middle.x, 0.0, middle.z)
			lens = 46.0
		_:
			return []
	return [_studio.transform * from, _studio.transform * to, lens]


## The player stands there in the studio (X, Z as the playground has the
## studio: its door at z 13), facing that way (degrees: 0 faces the glass,
## 180 the back of the room).
func _place(cue: PackedStringArray) -> void:
	if cue.size() < 3:
		push_error("chords-place wants X,Z,DEGREES")
		return
	var player: Player = _main.get("player")
	var rig: CameraRig = _main.get("rig")
	player.global_position = Playground.in_studio(
		Vector3(cue[0].to_float(), 0.0, cue[1].to_float()), _studio
	)
	rig.yaw = deg_to_rad(cue[2].to_float()) + _studio.rotation.y
	player.body.rotation.y = rig.yaw


## The studio's Crank for measuring: taken out of the picture, or turned.
func _crank_cue(how: String) -> void:
	var crank: Crank = _studio.crank
	if how == "none":
		crank.visible = false
		crank.process_mode = Node.PROCESS_MODE_DISABLED
	elif how == "turn":
		crank.cranked = true


func _process(_delta: float) -> void:
	_frame += 1
	for cue: Array in _cues:
		if cue[0] != _frame:
			continue
		match cue[1]:
			"focus":
				_main.call("focus", _bench)
				(_main.get("rig") as CameraRig).snap()
			"laptop":
				_main.call("focus", _studio.laptop)
				(_main.get("rig") as CameraRig).snap()
			"hand":
				var music: SongPlayer = _studio.music
				music.put_note(music.song.track_index(&"bass"), 3, 40, 90, 1)
			"save":
				_studio.music.save_song(cue[2])
			"go":
				_main.call("focus", _studio.get(cue[2]))
				(_main.get("rig") as CameraRig).snap()
			"place":
				if _main.get("focused") != null:
					_main.call("leave")
				_place((cue[2] as String).split(","))
				(_main.get("player") as Player).view_yaw = (_main.get("rig") as CameraRig).yaw
			"view":
				_cut_to(cue[2])
			"time":
				_time_rewrites()
	if _measure_from > 0:
		_measure()


## The studio's laptop goes: the bench stands in its place, or the studio
## is measured without it.
func _take_laptop_out() -> void:
	var laptop: StudioLaptop = _studio.laptop
	(_main.get("gear") as Array).erase(laptop)
	_studio.laptop = null
	laptop.get_parent().remove_child(laptop)
	laptop.queue_free()


func _exit_tree() -> void:
	if _no_lug != null:
		_no_lug.free()


## The Lug playing BOUNCE, or the same bass line playing with the Lug taken
## out of the studio; and, for finding out where its cost is, the Lug with
## nothing of it casting a shadow.
func _lug(how: String) -> void:
	var lug: Lug = _studio.lug
	var music: SongPlayer = _studio.music
	if how == "noshadow":
		for node: Node in lug.find_children("*", "GeometryInstance3D", true, false):
			(node as GeometryInstance3D).cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			)
	lug.choose_groove(LugGrooves.BOUNCE)
	lug.set_pump(true)
	music.set_playing(true)
	if how == "none":
		_studio.remove_child(lug)
		(_main.get("gear") as Array).erase(lug)
		_no_lug = lug


## The places of iteration 6's gear on the floor: a frame of light round the
## floor each may take, a lighter one where its player stands, and its name.
func _mark_places() -> void:
	var places: Dictionary[String, Vector3] = {
		"LAPTOP": Playground.STUDIO_LAPTOP_AT,
		"CHORD BAR": Playground.STUDIO_CHORD_BAR_AT,
		"LUG": Playground.STUDIO_LUG_AT,
		"CRANK": Playground.STUDIO_CRANK_AT,
		"BOP POT": Playground.STUDIO_POT_AT,
	}
	var place: Vector2 = Playground.STUDIO_PLACE
	var stand_out: float = Playground.STUDIO_STAND
	for title: String in places:
		var at: Vector3 = places[title] - Playground.STUDIO_DOOR
		var floor_of: Vector3 = Vector3(place.x, 0.01, place.y)
		_frame_on_floor(at, floor_of, Color(1.0, 0.75, 0.3))
		var stand: Vector3 = at + Vector3(0.0, 0.0, place.y / 2.0 + stand_out / 2.0)
		_frame_on_floor(stand, Vector3(place.x * 0.6, 0.01, stand_out), Color(0.4, 0.9, 1.0))
		var label: Label3D = GearLook.print_on(title, 0.16, Color.WHITE)
		label.position = at + Vector3(0.0, 0.03, 0.0)
		_studio.add_child(label)


func _frame_on_floor(at: Vector3, size: Vector3, tint: Color) -> void:
	var paint: StandardMaterial3D = GearLook.plastic(tint, 0.5)
	GearLook.light(paint, tint, 1.2)
	for side: int in 4:
		var along_x: bool = side < 2
		var bar: Vector3 = Vector3(size.x, 0.012, 0.03) if along_x else Vector3(0.03, 0.012, size.z)
		var piece: MeshInstance3D = Shapes.box(bar, paint)
		var sign: float = -1.0 if side % 2 == 0 else 1.0
		var offset: Vector3 = Vector3(0.0, 0.006, sign * size.z / 2.0)
		if not along_x:
			offset = Vector3(sign * size.x / 2.0, 0.006, 0.0)
		piece.position = at + offset
		_studio.add_child(piece)


## More parts, lying on stands at the back row's places as the four easy
## instruments will carry them, worked by the bench (their ids are its).
func _lay_strips(count: int) -> void:
	var places: Array[Vector3] = [
		Playground.STUDIO_CHORD_BAR_AT,
		Playground.STUDIO_LUG_AT,
		Playground.STUDIO_CRANK_AT,
		Playground.STUDIO_POT_AT
	]
	var tracks: Array[StringName] = [&"keys", &"bass", &"lead", &"keys"]
	var music: SongPlayer = _studio.music
	for index: int in count:
		var stand: MeshInstance3D = Shapes.box(
			Vector3(0.6, 0.9, 0.3), Shapes.paint(GearLook.DECK, 0.0, 0.5)
		)
		var at: Vector3 = (
			places[index % places.size()] - Playground.STUDIO_DOOR + Vector3(0.0, 0.45, 0.0)
		)
		stand.position = _bench.to_local(_studio.to_global(at))
		_bench.add_child(stand)
		var strip: GearProgression = GearProgression.new(
			music.song.track_index(tracks[index % tracks.size()]), "extra%d" % index
		)
		strip.attach(_bench, _bench, stand.position + Vector3(0.0, 0.45, 0.0), 0.3)


## Change the progression a hundred times (since iteration 15's package B
## nothing is written again then), write the Lug's groove and the Chord
## Bar's rhythm over their synthesizers a hundred times each (what a press
## of GROOVE or RHYTHM costs), and ask the Lug's plug how its synthesizer
## stands after each (what its face asks once a frame); write how long each
## took.
func _time_rewrites() -> void:
	var music: SongPlayer = _studio.music
	var started: int = Time.get_ticks_usec()
	for round: int in 100:
		music.set_progression(Progression.new([round % 7, (round + 3) % 7, 4, round % 5]))
	var each: float = (Time.get_ticks_usec() - started) / 100.0 / 1000.0
	started = Time.get_ticks_usec()
	for round: int in 100:
		_studio.lug.choose_groove(round % LugGrooves.NAMES.size())
	var groove_ms: float = (Time.get_ticks_usec() - started) / 100.0 / 1000.0
	started = Time.get_ticks_usec()
	for round: int in 100:
		_studio.chord_bar.set_rhythm(round % ChordBarStyle.RHYTHMS.size())
	var rhythm_ms: float = (Time.get_ticks_usec() - started) / 100.0 / 1000.0
	started = Time.get_ticks_usec()
	for round: int in 100:
		music.put_note(music.song.track_index(&"bass"), 5, 40 + round % 2, 90, 1)
		_studio.lug.plug.state()
	var state_ms: float = (Time.get_ticks_usec() - started) / 100.0 / 1000.0
	# What package B added to a frame of the easy machines, the song playing:
	# the Lug's pads lit by the notes heard, its groove read from the notes and
	# what its screen says; the Chord Bar's line; the Crank's card's.
	music.set_playing(true)
	started = Time.get_ticks_usec()
	for frame: int in 1000:
		_studio.lug.pads_heard()
		_studio.lug.groove()
		_studio.lug.screen.status()
		_studio.chord_bar.screen.status()
		_studio.crank.plug.state()
	var frame_ms: float = (Time.get_ticks_usec() - started) / 1000.0 / 1000.0
	# And what a part's lighting costs a frame, the song playing.
	var lighting: float = 0.0
	if _bench != null:
		music.set_playing(true)
		var strip: GearProgression = _bench.get("strip")
		var begun: int = Time.get_ticks_usec()
		for frame: int in 1000:
			strip._process(1.0 / 60.0)
		lighting = (Time.get_ticks_usec() - begun) / 1000.0 / 1000.0
	var file: FileAccess = FileAccess.open("res://.shots/chords_time.txt", FileAccess.WRITE)
	if file != null:
		var said: String = (
			"progression_ms %.3f groove_ms %.3f rhythm_ms %.3f"
			+ " state_after_an_edit_ms %.4f easy_frame_ms %.4f part_frame_ms %.4f\n"
		)
		file.store_string(said % [each, groove_ms, rhythm_ms, state_ms, frame_ms, lighting])


## The hands at the instruments (iteration 17, package A: off unless the god
## mode panel's "The hands at instruments" is on): what the pair being drawn
## took a frame (`hands_us`), and how many pairs in the game were processed
## at all (`hands_processed`), drawn or not.
func _measure_hands() -> void:
	if _hands.is_empty():
		for node: Node in _main.find_children("*", "GearHands", true, false):
			_hands.append(node as GearHands)
	var spent: float = 0.0
	var processed: int = 0
	for pair: GearHands in _hands:
		if pair.is_processing() and pair.can_process():
			processed += 1
			if pair.is_visible_in_tree():
				spent += pair.cost_usec
	_measured["hands_us"] = _measured.get("hands_us", 0.0) + spent
	_measured["hands_processed"] = _measured.get("hands_processed", 0.0) + processed
	# And what stands in for them: the outline round the part under the
	# pointer, and the stand-in arrow of a screenshot run.
	var pointer: GearPointer = _main.get("pointer")
	if pointer != null:
		_measured["pointer_us"] = _measured.get("pointer_us", 0.0) + pointer.spent_usec


## What framing the face of the instrument sat at takes, a call (iteration
## 17, package C: `face_frame_us`), and finding the section under the
## pointer (`section_at_us`): neither is done every frame, but as the camera
## sits down, moves in or out, or the picture changes shape, and as the
## mouse moves.
func _measure_face() -> void:
	var at: Instrument = _main.get("focused") as Instrument
	if at == null or at.face == null:
		return
	var aspect: float = _main.rig.aspect()
	var started: int = Time.get_ticks_usec()
	for time: int in 20:
		at.face.frame(aspect)
	_kept["face_frame_us"] = (Time.get_ticks_usec() - started) / 20.0
	var middle: Vector2 = get_viewport().get_visible_rect().size / 2.0
	started = Time.get_ticks_usec()
	for time: int in 200:
		at.face.section_at(middle)
	_kept["section_at_us"] = (Time.get_ticks_usec() - started) / 200.0


## What the synthesizers' SOUNDS and SHAPE pages (and the row over every
## page) have taken to draw, all told, and how often (iteration 15, package
## D).
func _pages_drawn() -> Dictionary[String, float]:
	var found: Dictionary[String, float] = {
		"sounds_us": 0.0,
		"sounds_draws": 0.0,
		"shape_us": 0.0,
		"shape_draws": 0.0,
		"shape_over_us": 0.0,
		"shape_over_draws": 0.0,
	}
	for synth: SynthKeyboard in _studio.synths:
		var face: BigFace = synth.big_face
		# Its pieces, each drawn again only when what it shows changes.
		var sounds: Vector2i = face.sounds.spent()
		var shape: Vector2i = face.shape.spent()
		found["sounds_us"] += sounds.x
		found["sounds_draws"] += sounds.y
		found["shape_us"] += shape.x
		found["shape_draws"] += shape.y
		found["shape_over_us"] += face.shape.over.spent_usec
		found["shape_over_draws"] += face.shape.over.draws
	return found


func _measure() -> void:
	if _frame < _measure_from:
		return
	var frame: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_measured["process_ms"] = _measured.get("process_ms", 0.0) + frame
	var now: int = Time.get_ticks_usec()
	if _last_usec > 0:
		_measured["frame_ms"] = _measured.get("frame_ms", 0.0) + (now - _last_usec) / 1000.0
	_last_usec = now
	_measured["draw_calls"] = (
		_measured.get("draw_calls", 0.0)
		+ Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	)
	_measured["nodes"] = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var crank: Crank = _studio.crank
	if crank != null and crank.visible:
		_measured["crank_us"] = _measured.get("crank_us", 0.0) + crank.cost_usec
		_measured["drum_us"] = _measured.get("drum_us", 0.0) + crank.body.drum.cost_usec
	var master: MasterBox = _studio.master
	if master != null and master.visible and master.can_process():
		_measured["master_us"] = _measured.get("master_us", 0.0) + master.body.cost_usec
	# The fader by the door (iteration 15, package S): its ladder of lights.
	var fader: PartyFader = _studio.fader
	if fader != null and fader.visible and fader.can_process():
		_measured["fader_us"] = _measured.get("fader_us", 0.0) + fader.cost_usec
	# The cables (iteration 15, package E): their own scripts, all four, the
	# rope worked out and handed to the shader.
	var cables: int = 0
	var awake: int = 0
	for cable: GearCable in _studio.cables.cables:
		cables += cable.spent_usec
		awake += 0 if cable.rope.asleep else 1
		var mine: String = "awake %s" % cable.called.to_lower()
		_measured[mine] = _measured.get(mine, 0.0) + (0.0 if cable.rope.asleep else 1.0)
		# How long it is unstretched, and the most it stretches (metres).
		_kept["long %s" % cable.called.to_lower()] = cable.rope.natural
		_kept["most %s" % cable.called.to_lower()] = cable.rope.most
	_measured["cables_awake"] = _measured.get("cables_awake", 0.0) + awake
	# The Mouth Choir's heads (iteration 16, package G): what working out who
	# sings what and moving the five heads took, a frame.
	if _studio.mouth_choir != null:
		var singers: ChoirSingers = _studio.mouth_choir.singers
		if _choir_from >= 0:
			_measured["choir_us"] = (
				_measured.get("choir_us", 0.0) + singers.spent_usec - _choir_from
			)
		_choir_from = singers.spent_usec
	_measure_hands()
	if _cables_from >= 0:
		_measured["cables_us"] = _measured.get("cables_us", 0.0) + cables - _cables_from
	_cables_from = cables
	# A synthesizer's piano roll, open (iteration 15, package C): what drawing
	# its picture took a frame, on average, and how often it was drawn.
	for synth: SynthKeyboard in _studio.synths:
		if synth.roll.open:
			var face: RollScreen = synth.roll_face
			var spent: int = face.spent_usec + face.over.spent_usec
			if _roll_spent.x >= 0:
				# Both layers, and how often the picture under and the layer of
				# what moves were drawn.
				_measured["roll_us"] = _measured.get("roll_us", 0.0) + spent - _roll_spent.x
				var drawn: int = face.draws - _roll_spent.y
				_measured["roll_draws"] = _measured.get("roll_draws", 0.0) + drawn
				var over: int = face.over.draws - _roll_over
				_measured["roll_over_draws"] = _measured.get("roll_over_draws", 0.0) + over
				# (Divided by the frames with the rest: what one drawing took.)
				_measured["roll_draw_us"] = face.cost_usec * (_measure_frames + 1)
			_roll_spent = Vector2i(spent, face.draws)
			_roll_over = face.over.draws
	if _pages_from.is_empty():
		_pages_from = _pages_drawn()
	# The easy machines' screens (iteration 15, package F): drawn only when
	# what they show changes; what their drawing took, and how often.
	if _easy_from.x < 0:
		_easy_from = Vector2i(PlugLook.drawn_usec, PlugLook.drawn_times)
	_kept["easy_draw_us_a_frame"] = (
		float(PlugLook.drawn_usec - _easy_from.x) / (_frame - _measure_from + 1)
	)
	_kept["easy_draws"] = PlugLook.drawn_times - _easy_from.y
	if _frame < _measure_from + _measure_frames:
		return
	_measure_face()
	var pages: Dictionary[String, float] = _pages_drawn()
	for name: String in pages:
		_measured[name] = pages[name] - _pages_from[name]
	var lines: PackedStringArray = PackedStringArray()
	for name: String in _measured:
		var value: float = _measured[name]
		if name != "nodes":
			value /= _measure_frames + 1
		lines.append("%s %.3f" % [name, value])
	for name: String in _kept:
		lines.append("%s %.3f" % [name, _kept[name]])
	var file: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")
	_measure_from = -1
