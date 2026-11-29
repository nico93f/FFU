class_name Playground
extends RefCounted
## Dev-only: the playground's measures by name, for the tests and the tools
## that are about the game's own level (`levels/playground.json`: the hall
## with the dance floor and the DJ stand, the studio behind its +Z wall, the
## lobby off its +X wall). The game never reads these: it asks the level
## (`PartyRoom.level_facts()`). A test holds each of them against what the
## level says (`tests/test_levels.gd`), so that a change to the level that
## the tests do not know of fails there, by name.
##
## Everything is measured in metres from the middle of the hall's width, z
## along the building.

## The hall: `HALF_WIDTH` either side of the middle, from its back wall
## behind the stand (`HALL_BACK`) to the wall the studio's front is in
## (`HALL_END`, that wall's face on the hall's side), `HEIGHT` high.
const HALF_WIDTH: float = 20.0
const HEIGHT: float = 9.0
const HALL_BACK: float = -24.0
const HALL_END: float = 13.0
## The lobby: through the hall's +X wall (whose middle is `LOBBY_WALL_X`), by
## a doorway at `LOBBY_DOOR_Z`.
const LOBBY_WALL_X: float = HALF_WIDTH + PartyRoom.WALL / 2.0
const LOBBY_HEIGHT: float = 4.5
const LOBBY_DOOR_Z: float = -11.5
## The two rooms as boxes.
const HALL: AABB = AABB(Vector3(-HALF_WIDTH, 0.0, HALL_BACK), Vector3(40.0, HEIGHT, 37.0))
const LOBBY: AABB = AABB(
	Vector3(HALF_WIDTH + PartyRoom.WALL, 0.0, HALL_BACK), Vector3(14.0, LOBBY_HEIGHT, 16.0)
)

## The DJ stand: against the hall's back wall, `STAND_HALF_WIDTH` either side
## of the middle and `STAND_DEPTH` deep, its top `STAND_HEIGHT` over the floor.
const STAND_HEIGHT: float = 1.3
const STAND_HALF_WIDTH: float = 11.0
const STAND_DEPTH: float = 9.0
## The z of its front edge, which the crowd faces.
const STAND_FRONT: float = HALL_BACK + STAND_DEPTH
## The ramps, each `RAMP_LENGTH` long: the middle one, `MIDDLE_RAMP_WIDTH`
## wide, from the stand's front edge straight down to the dance floor; one
## each side, `RAMP_WIDTH` wide, from the stand's side straight out, its
## middle at `SIDE_RAMP_Z`. A ramp is named by its side: -1, 0 (the middle)
## or 1 (`ramp_end`).
const MIDDLE_RAMP_WIDTH: float = 3.2
const RAMP_WIDTH: float = 2.4
const RAMP_LENGTH: float = 4.6
const SIDE_RAMP_Z: float = STAND_FRONT - 4.4
const TRUSS_HEIGHT: float = 6.0

## The dance floor's lit tiles, and where the crowd is packed.
const DANCE_FLOOR: Rect2 = Rect2(-17.0, STAND_FRONT + 1.0, 34.0, 21.0)
const DANCE_FLOOR_CENTER: Vector3 = Vector3(0.0, 0.0, STAND_FRONT + 11.5)
const PACKED: Rect2 = Rect2(-17.0, STAND_FRONT + 1.0, 34.0, 13.0)
## Where the player comes in: at the studio's door, facing the stand.
const SPAWN_POSITION: Vector3 = Vector3(0.0, 0.0, 10.5)
## The part of the hall's +Z wall that is the studio's front.
const STUDIO_FRONT: Rect2 = Rect2(-6.4, 0.0, 12.8, 3.8)

## The stage in two sides: where each instrument of the right side stands,
## by its part (the left side's are the same with x the other way), every
## one turned round (`INSTRUMENT_TURN`) so that its player faces the crowd.
const INSTRUMENT_TURN: float = PI
const FRONT_ROW: float = STAND_FRONT - 2.5
const BACK_ROW: float = STAND_FRONT - 6.0
const RIGHT_PLACES: Dictionary[StringName, Vector3] = {
	&"drums": Vector3(3.0, STAND_HEIGHT, FRONT_ROW),
	&"keys": Vector3(5.8, STAND_HEIGHT, FRONT_ROW),
	&"synth": Vector3(8.6, STAND_HEIGHT, FRONT_ROW),
	&"bass": Vector3(3.0, STAND_HEIGHT, BACK_ROW),
	&"lead": Vector3(5.8, STAND_HEIGHT, BACK_ROW),
	&"drums_2": Vector3(8.6, STAND_HEIGHT, BACK_ROW),
}
## The first place of each kind is the right side's, the second the left's.
const KEYS_AT: Array[Vector3] = [
	Vector3(5.8, STAND_HEIGHT, FRONT_ROW), Vector3(-5.8, STAND_HEIGHT, FRONT_ROW)
]
const DRUMS_AT: Array[Vector3] = [
	Vector3(3.0, STAND_HEIGHT, FRONT_ROW), Vector3(-3.0, STAND_HEIGHT, FRONT_ROW)
]
const LEAD_AT: Array[Vector3] = [
	Vector3(5.8, STAND_HEIGHT, BACK_ROW), Vector3(-5.8, STAND_HEIGHT, BACK_ROW)
]
const BASS_AT: Array[Vector3] = [
	Vector3(3.0, STAND_HEIGHT, BACK_ROW), Vector3(-3.0, STAND_HEIGHT, BACK_ROW)
]
## The booth in the middle of the back row, the laptop at the top of the
## middle ramp (the run's end), the rack against the back wall.
const BOOTH_POSITION: Vector3 = Vector3(0.0, STAND_HEIGHT, BACK_ROW)
const LAPTOP_POSITION: Vector3 = Vector3(0.0, STAND_HEIGHT, STAND_FRONT - 2.4)
const RACK_POSITION: Vector3 = Vector3(-9.9, STAND_HEIGHT, HALL_BACK + 0.53)
## Where the speaker stacks stand, either side of the stand.
const SPEAKER_POSITION: Vector3 = Vector3(13.3, 0.0, STAND_FRONT - 1.4)


## Where a ramp meets the floor (`top` false) or the stand (`top` true), in
## the middle of it: `side` 0 is the middle one, at the front; -1 and 1 the
## ones up the stand's sides at -X and +X.
static func ramp_end(side: float, top: bool) -> Vector3:
	if side == 0.0:
		if top:
			return Vector3(0.0, STAND_HEIGHT, STAND_FRONT)
		return Vector3(0.0, 0.0, STAND_FRONT + RAMP_LENGTH)
	var x: float = STAND_HALF_WIDTH if top else STAND_HALF_WIDTH + RAMP_LENGTH
	return Vector3(side * x, STAND_HEIGHT if top else 0.0, SIDE_RAMP_Z)
