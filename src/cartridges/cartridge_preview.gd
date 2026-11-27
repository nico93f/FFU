class_name CartridgePreview
extends Node
## A cartridge held up over the head plays what it is, quietly, in time with
## the loop of where the player is, so it is heard before it goes in.
##
## It is a song player of its own (A's recipe in "As built by package A"):
## an empty song with the cartridge poured into it, on a bus of its own
## (`BUS`, turned down), following the clock of the song where the player
## is (`music_at`: the party's, or in the studio the studio's) and fitted to
## its key. Going through the studio's door it follows the other one. Where
## that song is stopped (the studio's, to begin with), it plays alone at
## that song's tempo, which is the studio as a place to listen to one thing
## at a time. Lowered to the chest or let go of, it stops; one plays at a
## time, because only one thing is ever in the hands.

## The bus it plays on, going to Master, and how far under the music it is.
const BUS: StringName = &"Preview"
const VOLUME_DB: float = -7.0
## The song it pours the cartridge into: nothing in it.
const SONG: String = "res://songs/empty.json"

## Whose hands.
var grabber: Grabber
## The song heard at a point of the world: a function returning a
## `SongPlayer`. Not valid: `Music`.
var music_at: Callable = Callable()
## The song player that plays it, while one plays, and what it plays.
var player: SongPlayer = null
var cartridge: Cartridge = null
## The song it plays in time with, and whether it plays alone because that
## one is stopped.
var leader: SongPlayer = null
var alone: bool = false
## How long making the last one took, in microseconds (for measuring).
var made_in_usec: int = 0

var _key: SongKey = null


func _init(hands: Grabber) -> void:
	grabber = hands


func _exit_tree() -> void:
	stop()


func _process(_delta: float) -> void:
	var wanted: Cartridge = held_up()
	if wanted != cartridge:
		stop()
		if wanted != null:
			_start(wanted)
	if player != null:
		_keep_up()


## The written cartridge held up over the head right now, or null.
func held_up() -> Cartridge:
	if grabber == null or not is_instance_valid(grabber.held):
		return null
	var thing: CartridgeThing = grabber.held as CartridgeThing
	if thing == null or thing.cartridge == null:
		return null
	if grabber.stance != Grabber.Stance.OVERHEAD:
		return null
	if grabber.doing != Grabber.Doing.CARRYING and grabber.doing != Grabber.Doing.WINDING_UP:
		return null
	return thing.cartridge


## Stop playing it.
func stop() -> void:
	if player != null:
		player.queue_free()
	player = null
	cartridge = null
	leader = null
	_key = null


func _start(wanted: Cartridge) -> void:
	var started: int = Time.get_ticks_usec()
	_make_bus()
	cartridge = wanted
	leader = _leader()
	player = SongPlayer.new()
	player.name = "Preview"
	player.first_song = SONG
	player.playing = false
	player.bus = BUS
	add_child(player)
	_pour()
	_join()
	made_in_usec = Time.get_ticks_usec() - started


## Follow the song of where the player is, in its key: another one when they
## go through the door, alone when it is stopped, following it again when it
## starts.
func _keep_up() -> void:
	var now: SongPlayer = _leader()
	if now != leader:
		leader = now
		_pour()
		_join()
	elif leader.playing == alone:
		_join()
	elif not leader.song.key.root == _key.root or leader.song.key.scale != _key.scale:
		_pour()


## The cartridge into the preview's song, fitted to the key of the song it
## plays with.
func _pour() -> void:
	_key = SongKey.new(leader.song.key.root, leader.song.key.scale)
	player.set_key(_key.root, _key.scale)
	CartridgeSlot.new(player).pour(cartridge)
	# A drum cartridge alone plays at its own tempo; anything else, and
	# anything following, at the tempo of the song it is heard with.
	if not cartridge.is_drums():
		player.set_param("tempo", leader.song.tempo)


func _join() -> void:
	if leader.playing:
		alone = false
		player.follow(leader)
		player.set_playing(true)
		return
	alone = true
	player.follow(null)
	player.set_playing(false)
	player.set_playing(true)


func _leader() -> SongPlayer:
	if music_at.is_valid():
		return music_at.call(grabber.player.global_position)
	return Music


## The bus it plays on, going to Master, turned down: made once.
static func _make_bus() -> void:
	if AudioServer.get_bus_index(BUS) >= 0:
		return
	AudioServer.add_bus()
	var bus: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, BUS)
	AudioServer.set_bus_send(bus, &"Master")
	AudioServer.set_bus_volume_db(bus, VOLUME_DB)
