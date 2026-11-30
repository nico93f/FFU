class_name PartyRoom
extends Node3D
## The party's building, built from a level (iteration 10, the level kit):
## the hall, where the party is, and whatever else the level's pieces say
## (`Level`, `LevelPiece`): a studio and a lobby off the hall's walls, each a
## room of its own with real walls and a swing door, platforms and ramps,
## the dance floor's tiles, lights, speakers, the stars' platforms.
##
## The room makes each of the level's pieces a node of its own and has it
## build itself (`LevelPiece.build`), then adds what is one for the whole
## room: the show (`club`), the rail (one for every platform and ramp), the
## stage's lit sides (`sides`), the guests (`crowd`) and the stars'
## platforms (`stars`).
##
## **The game asks the level, never constants.** Everything about a place
## that the rest of the game needs is in the level's facts (`facts`, a
## `LevelFacts`): how high the floor is anywhere (`ground`), where the
## guests may stand, where the gear goes (`place`), the star spots, the
## rooms. The static functions here pass the question on to the facts of the
## room made last (or of the game's own level, when no room has been made),
## for whoever asks without a room in hand.
##
## The game's own level is the playground (`levels/playground.json`: the
## hall with the dance floor and the DJ stand at its -Z end, the studio
## behind its +Z wall where the player comes in, the lobby off its +X wall).
## What is constant here is the kit's, the same in every level: how thick a
## wall is, the looks, how much room guests leave.
##
## Everything is measured in metres. The floor is at y 0 everywhere but on
## platforms and ramps.

const WALL: float = 0.4
## How far down the floor is solid, its top at 0. Much deeper than a wall is
## thick: a light thing that lands fast and spinning (a cone dropped from four
## metres) can sink a third of a metre into it in one physics step, and the
## physics engine pushes it out of the nearer side. Of a floor as thin as a
## wall that was the bottom, and it fell out of the world.
const GROUND_DEPTH: float = 3.0
## The rail along a platform's open edges and down both sides of each ramp:
## this high over what it stands on. Low enough to jump over.
const RAIL_HEIGHT: float = 0.75
const RAIL_POSTS_APART: float = 1.5

## The sides of the stage, as the engine numbers them (`Track.LEFT`,
## `Track.RIGHT`): the right side is heard first.
const LEFT_SIDE: int = 0
const RIGHT_SIDE: int = 1
## How much room a place for an instrument has round it (across, and from
## its front edge to behind its player's camera), and the laptop's.
const PLACE_ROOM: Vector2 = Vector2(2.2, 3.2)
const LAPTOP_ROOM: Vector2 = Vector2(3.0, 3.0)

const WALL_COLOR: Color = Color(0.1, 0.08, 0.16)
const STAND_COLOR: Color = Color(0.13, 0.11, 0.2)
const RAIL_COLOR: Color = Color(0.32, 0.32, 0.38)
const LOBBY_WALL: Color = Color(0.2, 0.15, 0.13)
const LOBBY_FLOOR: Color = Color(0.17, 0.11, 0.08)
const LOBBY_LAMP: Color = Color(1.0, 0.78, 0.55)
const NEON: Array[Color] = [Color(1.0, 0.2, 0.7), Color(0.15, 0.85, 1.0)]
const NEON_GLOW: float = 2.2
## How much brighter the neon is on a snare, and how bright a truss's row
## of warm lamps is, at the house lights (`ClubLook` has the dark club's).
const NEON_SNARE: float = 7.0
const BLINDER_GLOW: float = 3.0
## How thick the strips round a platform are (the walls' are 5 cm).
const STAND_STRIP: float = 0.09

## The guests stand this far from platforms, ramps and walls at the least;
## nobody stands within `RAMP_FOOT_CLEAR` of a ramp's foot (so that a stand
## can be got onto, if not easily), within `SPAWN_CLEAR` of where the player
## comes in (a door swings there, and a few things lie about), or within
## `DOOR_CLEAR` of either side of a door, unless a piece says otherwise.
## Everywhere else is theirs: there is no free way across.
const GUESTS_KEEP_OFF: float = 1.0
const RAMP_FOOT_CLEAR: float = 2.2
const SPAWN_CLEAR: float = 3.6
const DOOR_CLEAR: float = 2.0
## The share of a crowd that stands about in a lobby, and the most that fit
## there; and of the rest, the share that dances on the packed floor (the
## others about the hall): what a lobby and a guests zone start with.
const LOBBY_SHARE: float = 0.1
const LOBBY_MOST: int = 60
const FLOOR_SHARE: float = 0.85

## The facts of the room made last, for the static functions.
static var _asked: LevelFacts = null

## The level it was built from, its pieces, and what the game knows of it.
var level: Level
var pieces: Array[LevelPiece] = []
var facts: LevelFacts
## The guests.
var crowd: Crowd
## The lights of the stage's two sides, following the side heard.
var sides: StageSides
## The hall's show: its lights as a list, the dimmer, the dark (iteration 9,
## package E; `ClubLook` has every number).
var club: ClubShow
## The stars' platforms and their spotlights (`star_spots`).
var stars: StarStages
## The lobby's swing door, if the level has a lobby. Whoever makes the room
## tells it who pushes it (`lobby_door.player`).
var lobby_door: StudioDoor = null
## The ceilings, for a dev view from above to take away.
var ceiling: Node3D = null
var lobby_ceiling: Node3D = null
## The lobby's own weight, kept through the party's low-gravity moment.
var lobby_weight: Area3D = null
## The one rail of every platform and ramp: the pieces lay it out.
var rail: Rail
## The warm spots over each side's instruments (the pieces hang them), for
## `StageSides` to light.
var side_spots: Array[Array] = [[], []]

var _neon: Array[StandardMaterial3D] = []
var _weight: float = Gravity.NORMAL


## A room for a level: the one the command line asks for (`--level=`), or
## the game's own, if none is given; opening onto the studio given, if one
## is (iteration 18, package D: the hole in the hall's wall is its front),
## or the one its studio piece names.
func _init(of: Level = null, studio: Level = null) -> void:
	level = of if of != null else Level.chosen()
	var unread: Array[String] = []
	pieces = LevelKinds.pieces_of(level, unread)
	var given: LevelFacts = LevelFacts.of(studio, false) if studio != null else null
	facts = LevelFacts.from(pieces, level.name, level.guests, true, false, given)
	_asked = facts
	for problem: String in unread + Array(level.problems) + Array(facts.problems):
		print("level: %s: %s" % [level.name, problem])
	# The show first: what the rest reads of the hall's light this frame
	# (`ClubLook.level`, `heat`) is this frame's.
	club = ClubShow.new(ClubLook.rig())
	add_child(club)
	add_child(Atmosphere.new())
	add_child(PostFx.new())
	add_child(DeckFx.new())
	for level_index: int in 2:
		_neon.append(Shapes.paint(NEON[level_index], NEON_GLOW, 0.3))
	rail = Rail.new(RAIL_HEIGHT, RAIL_POSTS_APART, Shapes.paint(RAIL_COLOR, 0.0, 0.35))
	# A studio's piece in a party's level is said so, and not built.
	var kept: Array[LevelPiece] = []
	for piece: LevelPiece in pieces:
		if piece.belongs_in(false):
			kept.append(piece)
		else:
			piece.free()
	pieces = kept
	for piece: LevelPiece in pieces:
		add_child(piece)
		piece.build(self)
	rail.finish()
	add_child(rail)
	sides = StageSides.new(facts, side_spots)
	add_child(sides)
	_invite_guests()


func _enter_tree() -> void:
	# Where everything turns and what nothing leaves while the world is
	# weightless, and how high the floor is under what floats: the hall. A
	# lobby keeps its weight (`lobby_weight`), as the studio does.
	_asked = facts
	Liftoff.center = facts.center
	Liftoff.room = facts.hall
	Liftoff.ground = facts.ground


func _physics_process(_delta: float) -> void:
	if lobby_weight == null:
		return
	# The low-gravity moment is the party's: in the lobby things keep the
	# weight the world had before it, and follow the world's otherwise.
	if Liftoff.phase == Liftoff.Phase.OFF or Liftoff.phase == Liftoff.Phase.READY:
		_weight = Gravity.level
	elif Liftoff.phase == Liftoff.Phase.DOWN:
		_weight = maxf(Gravity.level, Gravity.wanted)
	var usual: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	lobby_weight.gravity = usual * _weight


func _exit_tree() -> void:
	Liftoff.ground = Callable()
	# The old game and a new one can be there together for a frame: only the
	# room whose facts are asked gives them up.
	if _asked == facts:
		_asked = null


## What the game knows of the level it is in: the facts of the room made
## last, or of the game's own level before any room was made.
static func level_facts() -> LevelFacts:
	if _asked == null:
		_asked = LevelFacts.of(Level.chosen())
	return _asked


## How high the floor is at (x, z): the top of a star's platform, the top of
## a platform, somewhere up a ramp, or the floor's 0.
static func ground(x: float, z: float) -> float:
	return level_facts().ground(x, z)


## The places for star dancers (iteration 9, package D), each the top of a
## platform of its own with a spotlight on it: the level's `star_spot`
## pieces, in its order. Its platform and light (`StarStages`), the crowd
## round it (`GuestFloor`) and the catching (`StarSpots`) follow from the
## list.
static func star_spots() -> Array[StarSpot]:
	return level_facts().star_spots


## The hall: the party's air, inside its walls.
static func hall() -> AABB:
	return level_facts().hall


## The floors that are not floor to dance on (platforms and ramps), on x
## and z.
static func raised() -> Array[Rect2]:
	return level_facts().raised


## The ways the guests leave free, as lines of points on the floor: none.
## The run goes through the crowd (the user, after playing the first layout,
## which had one: "a direct straight line with almost no aliens is boring,
## it should not be that easy to travel from one to the other").
static func aisles() -> Array[PackedVector2Array]:
	return []


## Whether a point is inside the building's party rooms (the hall or the
## lobby, or the lobby's doorway between them), above the floor: not the
## studio.
static func indoors(point: Vector3) -> bool:
	return level_facts().indoors(point)


## Whether a point of the floor is in the lobby: past the middle of the wall
## between it and the hall.
static func in_lobby(point: Vector3) -> bool:
	return level_facts().in_lobby(point)


## Where an instrument of a side stands (`part`: drums, keys, synth, bass,
## lead, drums_2).
static func place(part: StringName, side: int) -> Vector3:
	return level_facts().place(part, side).origin


## One of the room's two strips' paints, shared by everything that glows in
## that colour (the room flashes them with the snare); a paint of its own
## for a piece drawn without a room (the editor).
static func neon_paint(of: PartyRoom, which: int) -> StandardMaterial3D:
	if of != null:
		return of._neon[clampi(which, 0, 1)]
	return Shapes.paint(NEON[clampi(which, 0, 1)], NEON_GLOW, 0.3)


## How the party is heard at a point of the floor, as far as the lobby goes:
## how far into the lobby it is (x: 0 in the hall, 1 in the lobby, between in
## its doorway), and how much of the party comes through the lobby's door
## from there (y: as far as the door is open, less the further from it, the
## way the studio's door lets its room in). `StudioSound` turns the two into
## what is heard. Nothing, in a level without a lobby.
func lobby_at(point: Vector3) -> Vector2:
	if lobby_door == null:
		return Vector2.ZERO
	var into: Vector2 = facts.into_lobby(point)
	return Vector2(into.x, lobby_door.open() / (1.0 + pow(into.y / StudioSound.FALL_OFF, 2.0)))


## The wall strips flash white with the snare.
func _process(_delta: float) -> void:
	var snare: float = Music.level(&"snare")
	for i: int in _neon.size():
		var color: Color = _neon[i].albedo_color
		_neon[i].emission = color.lerp(Color.WHITE, snare * 0.8)
		_neon[i].emission_energy_multiplier = (
			ClubLook.blend(NEON_GLOW, ClubLook.NEON_REST)
			+ snare * ClubLook.blend(NEON_SNARE, ClubLook.NEON_SNARE)
		)


## The guests: where they may stand is the level's (`LevelFacts.plan_into`):
## most of them dancing packed in front of the stage, some more wherever
## there is room in the hall, never on a platform or a ramp nor in their
## feet's way; and a few standing about in the lobby in small groups
## (`GuestFloor`).
func _invite_guests() -> void:
	crowd = Crowd.new()
	crowd.guests = facts.guests
	facts.plan_into(crowd.plan)
	crowd.stage = facts.stage
	# The stars' platforms: nobody stands on them, crowds pack round those
	# out in the hall, and the stars dance on them.
	crowd.stars.spots = facts.star_spots
	add_child(crowd)
	stars = StarStages.new(crowd, facts)
	add_child(stars)
