// What glows on a light that is a thing, and round a socket: a lamp's lens,
// a socket's ring. One material for all of them; each says its own colour
// and how bright it is (`LightThing.shine`, `LightSocket`). It shines by
// itself, whatever the hall's dimmer: a light is found by its lens.
shader_type spatial;
render_mode unshaded, shadows_disabled;

instance uniform vec3 tint : source_color = vec3(1.0);
instance uniform float bright = 0.4;

void fragment() {
	// A little darker towards its rim, as glass is.
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = COLOR.rgb * tint * bright * (0.65 + 0.35 * facing);
}
