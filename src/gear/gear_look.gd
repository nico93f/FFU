class_name GearLook
extends Object
## The look instruments in the world share: the colours of their bodies, the
## plastic their parts are made of, and the lettering printed on them.
## (`Gear` in `src/ui/` is the same for anything drawn flat, such as what an
## instrument's screen shows.)

const CHASSIS: Color = Color(0.05, 0.05, 0.065)
const DECK: Color = Color(0.085, 0.085, 0.11)
const METAL: Color = Color(0.2, 0.2, 0.24)
## A button that is not lit.
const CAP: Color = Color(0.2, 0.2, 0.25)
## Lettering printed on the body.
const INK: Color = Color(0.8, 0.82, 0.9)
## Lettering that names a key of the computer keyboard.
const HINT: Color = Color(0.35, 0.95, 0.85)
## Lettering on something lit brightly enough to need dark letters.
const DARK_INK: Color = Color(0.04, 0.04, 0.07)
## A light this bright is bright enough for dark lettering.
const LIT_ENOUGH: float = 0.9
## Lettering is drawn this many pixels tall and scaled to its size, so it
## stays sharp close up.
const FONT_SIZE: int = 44
## How much of a font's size its capital letters take up.
const CAP_HEIGHT: float = 0.72
## Lettering floats this far above what it is printed on.
const PRINT_LIFT: float = 0.0012
## Lettering on a panel is this tall unless it says otherwise.
const LETTERS: float = 0.015
## The lamp that hangs over an instrument.
const LAMP: Color = Color(1.0, 0.9, 0.78)

static var _font: Font = null


## Plastic of one colour that can also light up: see `light`.
static func plastic(color: Color, roughness: float = 0.5) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.emission_enabled = true
	material.emission = Color.BLACK
	material.emission_energy_multiplier = 0.0
	return material


## Make a material from `plastic` glow in `color`. A `glow` of 1 is clearly
## lit, 3 and more blooms.
## Told only when it changes (iteration 17, package F): every setting of a
## material is a message to the renderer, and the stage's instruments lit
## their strips and lamps every frame, the same as the frame before.
static func light(material: StandardMaterial3D, color: Color, glow: float) -> void:
	var energy: float = maxf(glow, 0.0)
	# (The material keeps it in single precision: near enough is the same.)
	if material.emission == color and is_equal_approx(material.emission_energy_multiplier, energy):
		return
	material.emission = color
	material.emission_energy_multiplier = energy


## One line of lettering lying flat on a surface, to be read by someone
## standing on the +Z side of it. `height` is how tall its capital letters
## are, in metres.
static func print_on(
	text: String,
	height: float,
	color: Color = INK,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
) -> Label3D:
	var label: Label3D = Label3D.new()
	label.text = text
	label.font = _lettering()
	label.font_size = FONT_SIZE
	label.pixel_size = height / (FONT_SIZE * CAP_HEIGHT)
	label.outline_size = 0
	label.modulate = color
	label.horizontal_alignment = align
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.rotation.x = -PI / 2.0
	label.position.y = PRINT_LIFT
	return label


## Lettering printed on a surface at `at` (across it, and up it). `side` is
## -1 for lettering that ends there, 1 for lettering that starts there and 0
## for centred.
static func print_at(
	onto: Node3D,
	text: String,
	at: Vector2,
	color: Color = INK,
	side: int = 0,
	height: float = LETTERS
) -> Label3D:
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	if side < 0:
		align = HORIZONTAL_ALIGNMENT_RIGHT
	elif side > 0:
		align = HORIZONTAL_ALIGNMENT_LEFT
	var label: Label3D = print_on(text, height, color, align)
	label.position = Vector3(at.x, PRINT_LIFT, at.y)
	onto.add_child(label)
	return label


## A lamp to hang over an instrument, shining straight down, so that it can
## be found from across the room and read close up, and a hand casts a shadow
## on it. `angle` is half the width of its cone, in degrees.
static func lamp(angle: float = 17.0, energy: float = 2.6) -> SpotLight3D:
	var light: SpotLight3D = SpotLight3D.new()
	light.light_color = LAMP
	light.light_energy = energy
	light.spot_range = 5.5
	light.spot_angle = angle
	light.spot_attenuation = 0.6
	light.shadow_enabled = true
	light.light_volumetric_fog_energy = 5.0
	light.rotation.x = -PI / 2.0
	return light


## The game's font, with smaller copies of itself to draw from when the
## lettering is far away, so that it does not shimmer.
static func _lettering() -> Font:
	if _font == null:
		var source: FontFile = ThemeDB.fallback_font as FontFile
		if source == null:
			_font = ThemeDB.fallback_font
		else:
			var copy: FontFile = source.duplicate() as FontFile
			copy.generate_mipmaps = true
			_font = copy
	return _font
