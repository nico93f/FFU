extends TestCase
## The alien lab: that it builds, and that its real controls (pressed with
## real mouse events and keys, found by id as `tools/shot.sh` finds them)
## change the alien and the recipe. (The lab stops the song, and this puts
## it back.)

const LAB: PackedScene = preload("res://src/lab/lab.tscn")
const SCRATCH: String = "res://.shots/tests/lab"

var _lab: AlienLab


func test_the_lab_has_a_control_and_a_rule_for_every_parameter() -> void:
	await _open()
	check(_lab.stage.alien != null, "an alien is on the stage")
	for param: KitParam in AlienParams.all():
		var name: String = String(param.name)
		check(_lab.spots.has("alien:" + name), "%s has a control" % name)
		check(_lab.spots.has("rule:%s=free" % name), "%s has a rule" % name)
		for item: KitParam in param.items:
			check(_lab.spots.has("alien:%s" % item.name), "a segment's %s too" % item.name)
			check(_lab.spots.has("rule:%s=lock" % item.name), "and its rule")
			check(_lab.spots.has("rule:at:%s=as every" % item.name), "and one at a position")
	check(_lab.design.differences(AlienDesign.from_seed(5)).is_empty(), "it starts on seed 5")
	await _close()


func test_its_controls_change_the_alien_and_undo_takes_it_back() -> void:
	await _open()
	await _click("group=legs")
	await _click("alien:legs=4")
	eq(_lab.design.value(&"legs"), 4, "four legs")
	await _frame()
	eq(_lab.stage.alien.recipe.legs, 4, "and the alien on the stage has them")
	await _click("alien:leg_length@1.0")
	near(_lab.design.value(&"leg_length"), CreatureParams.find(&"leg_length").most, 0.01, "long")
	await _drag("alien:stance@0.1", "alien:stance@0.9")
	var stance: KitParam = CreatureParams.find(&"stance")
	near(_lab.design.value(&"stance"), lerpf(stance.least, stance.most, 0.9), 0.03, "dragged")
	await _click("group=face")
	await _click("alien:nose=trunk")
	eq(_lab.design.value(&"nose"), CreatureRecipe.Nose.TRUNK, "a trunk")
	await _click("group=colours")
	await _click("alien:skin:hue@0.5")
	near((_lab.design.value(&"skin") as Color).h, 0.5, 0.02, "the skin's hue")
	await _click("group=body")
	var count: int = (_lab.design.value(&"segments") as Array).size()
	await _click("alien:segments=4")
	eq((_lab.design.value(&"segments") as Array).size(), 4, "four segments")
	await _click("segment=3")
	var shape: int = _lab.design.value(&"segments")[2][&"shape"]
	await _click("alien:shape=drum")
	eq(_lab.design.value(&"segments")[2][&"shape"], CreatureRecipe.Shape.DRUM, "the third a drum")
	await _frame()
	eq(_lab.stage.alien.recipe.segments.size(), 4, "built with four")

	await _key(KEY_Z, true)
	eq(_lab.design.value(&"segments")[2][&"shape"], shape, "undo")
	await _key(KEY_Z, true)
	eq((_lab.design.value(&"segments") as Array).size(), count, "undo again")
	await _key(KEY_Z, true, true)
	eq((_lab.design.value(&"segments") as Array).size(), 4, "redo")
	for step: int in 6:
		await _click("button=undo")
	check(_lab.design.differences(AlienDesign.from_seed(5)).is_empty(), "all the way back")
	await _close()


func test_it_puts_any_item_in_any_finish_on_the_alien() -> void:
	await _open()
	await _click("group=items")
	await _click("alien:item_1=crown")
	await _click("alien:item_1_finish=glowing")
	await _click("alien:item_2=shades")
	await _click("alien:item_2_finish=pattern")
	await _click("alien:item_2_pattern=leopard")
	await _frame()
	var worn: Array[Item] = Item.worn_of(_lab.stage.alien.recipe.worn)
	eq(worn.size(), 2, "the alien on the stage wears two things")
	eq(worn[0].kind, Item.Kind.CROWN, "a crown")
	eq(worn[0].finish, Item.Finish.GLOWING, "that glows")
	eq(worn[1].pattern, Item.Pattern.LEOPARD, "and leopard shades")
	var on: int = 0
	for node: Node in _lab.stage.alien.find_children("*", "GeometryInstance3D", true, false):
		var look: Variant = (node as GeometryInstance3D).get_instance_shader_parameter(
			CreatureParts.FINISH
		)
		if look != null and float(look) > 0.5:
			on += 1
	check(on > 5, "built on it (%d parts)" % on)
	await _click("alien:item_1=none")
	await _frame()
	eq(Item.worn_of(_lab.stage.alien.recipe.worn).size(), 1, "and taken off again")
	await _close()


func test_a_recipe_is_made_rolled_and_picked_from_a_sheet() -> void:
	await _open()
	await _click("page=recipe")
	await _click("group=legs")
	await _click("rule:legs=pick")
	await _click("rule:legs:pick=8")
	var rule: AlienRule = _lab.breed.rule(&"legs")
	eq(rule.how, AlienRule.How.CHOICES, "the legs are picked")
	check(KitParam.among(rule.choices, 8), "eight among them")
	await _click("rule:leg_length=range")
	await _click("rule:leg_length:range@0.0")
	await _click("rule:leg_length:range@1.0")
	var leg_length: KitParam = CreatureParams.find(&"leg_length")
	var span: Vector2 = _lab.breed.rule(&"leg_length").limits(leg_length, 0.25)
	near(span.x, leg_length.least, 0.02, "the range starts at the least")
	near(span.y, leg_length.most, 0.02, "and ends at the most")
	await _click("group=arms")
	await _click("rule:arm_length=lots")
	eq(_lab.breed.rule(&"arm_length").spread, AlienRule.Spread.LOTS, "arms near, by lots")
	for roll: int in 6:
		await _key(KEY_R)
		check(_lab.breed.problems(_lab.design).is_empty(), "a roll keeps to the recipe")
		check(KitParam.among(rule.choices, _lab.design.value(&"legs")), "with picked legs")

	await _key(KEY_S)
	check(_lab.stage.sheet_showing, "S shows a sheet")
	eq(_lab.sheet.size(), AlienLab.SHEET_SIZE, "of %d" % AlienLab.SHEET_SIZE)
	await _frame()
	await _click("sheet:3")
	check(not _lab.stage.sheet_showing, "picking one shows it alone")
	eq(_lab.design.seed, _lab.sheet[3].seed, "the one that was picked")

	await _click("button=like")
	var liked: AlienDesign = _lab.design.copy()
	eq(_lab.breed.rule(&"hips").how, AlienRule.How.NEAR, "like this one: near")
	await _click("group=eyes")
	await _click("rule:eyes=lock")
	eq(_lab.breed.rule(&"eyes").value, liked.value(&"eyes"), "locked at its eyes")
	await _click("rule:pupil=free")
	eq(_lab.breed.rule(&"pupil").how, AlienRule.How.FREE, "and the pupils free")
	await _click("page=recipe")
	await _click("variation@0.0")
	near(_lab.breed.variation, 0.0, 0.001, "no variation")
	await _click("rule:pupil=lock")
	await _key(KEY_R)
	eq(_lab.design.differences(liked), PackedStringArray(), "no variation rolls the same alien")
	await _close()


func test_aliens_and_recipes_are_saved_and_opened_by_name() -> void:
	await _open()
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	_lab.singles_dir = SCRATCH.path_join("singles")
	_lab.recipes_dir = SCRATCH.path_join("recipes")
	await _click("group=arms")
	await _click("alien:arms=4")
	_lab.panel.alien_name.text = "Four arms"
	await _click("button=save-alien")
	check(FileAccess.file_exists(_lab.singles_dir.path_join("four-arms.json")), "saved")
	await _click("alien:arms=0")
	await _click("button=open-alien")
	await _click("list=four arms")
	eq(_lab.design.value(&"arms"), 4, "opened again")
	eq(_lab.design.name, "Four arms", "by name")

	await _click("page=recipe")
	await _click("rule:arms=lock")
	_lab.panel.recipe_name.text = "Lab test recipe"
	await _click("button=save-recipe")
	await _click("button=new-recipe")
	check(_lab.breed.is_empty(), "a new recipe says nothing")
	await _click("button=open-recipe")
	await _click("list=lab test recipe")
	eq(_lab.breed.rule(&"arms").how, AlienRule.How.FIXED, "the recipe opened again")
	eq(_lab.breed.rule(&"arms").value, 4, "with its rule")
	await _close()


func _open() -> void:
	_lab = LAB.instantiate()
	add_child(_lab)
	_lab.design = AlienDesign.from_seed(5)
	_lab.panel.kit_seed.set_value_no_signal(5)
	_lab.panel.show_alien(_lab.design)
	await _frame()
	await _frame()


func _close() -> void:
	_lab.queue_free()
	await _frame()
	Music.set_playing(true)


func _frame() -> void:
	await get_tree().process_frame


func _point(id: String) -> Vector2:
	var at: Vector2 = _lab.capture_point(id)
	check(at != Vector2.INF, "%s is there to press" % id)
	return at


func _mouse(at: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)


func _click(id: String) -> void:
	var at: Vector2 = _point(id)
	_mouse(at, true)
	_mouse(at, false)
	await _frame()


func _drag(from: String, to: String) -> void:
	var start: Vector2 = _point(from)
	var end: Vector2 = _point(to)
	_mouse(start, true)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = end
	motion.global_position = end
	motion.relative = end - start
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(motion, true)
	_mouse(end, false)
	await _frame()


func _key(code: Key, control: bool = false, shift: bool = false) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.ctrl_pressed = control
		event.shift_pressed = shift
		event.pressed = down
		get_viewport().push_input(event, true)
	await _frame()
