extends Node3D
## The prototype: a party room you can walk around, with a groovebox you can
## sit at. The loop keeps playing when you get up.

var station: GrooveboxStation
var player: Player
var rig: CameraRig
var hud: Hud


func _ready() -> void:
	add_child(PartyRoom.new())

	station = GrooveboxStation.new()
	station.position = PartyRoom.BOOTH_POSITION
	add_child(station)

	player = Player.new()
	player.position = PartyRoom.SPAWN_POSITION
	add_child(player)

	rig = CameraRig.new()
	rig.target = player
	add_child(rig)

	hud = Hud.new()
	add_child(hud)


func _process(_delta: float) -> void:
	if player.seated:
		hud.set_prompt(
			"click the grid to write      Q / Tab  track      E  get up      right mouse  look"
		)
	elif station.in_range(player.global_position):
		hud.set_prompt("E  sit at the groovebox")
	elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		hud.set_prompt("click to look around      WASD  move")
	else:
		hud.set_prompt("")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(Controls.INTERACT):
		if player.seated:
			stand_up()
		elif station.in_range(player.global_position):
			sit_down()
	elif event.is_action_pressed(Controls.CANCEL):
		if player.seated:
			stand_up()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed() and not player.seated:
		_grab_mouse()


func sit_down() -> void:
	player.sit(station.seat())
	rig.enter_seated(station.view())
	hud.panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func stand_up() -> void:
	var facing: float = player.global_rotation.y
	player.stand(station.exit_spot())
	rig.enter_follow(facing)
	hud.panel.visible = false
	_grab_mouse()


## Take the mouse for looking around. Never during a capture run: there is no
## person at the keyboard, and the user's pointer is theirs.
func _grab_mouse() -> void:
	if not DevCapture.active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
