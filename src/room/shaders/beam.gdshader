// A beam of light in the haze, drawn as a cone (`ClubBeams`): added onto the
// picture, brightest along its middle and at the lamp, soft at its edges,
// fading out along its length. It lights nothing: the light on what a beam
// hits is a real lamp's. One material for every cone; an instance's colour
// is the beam's, its alpha how bright it is, and its custom data's first
// number how even it is along its length (1: a line of light, as bright at
// its far end as at the lamp).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// How bright a cone at alpha 1 is.
uniform float strength = 1.0;

// 0 at the lamp, 1 at the far end.
varying float along;
varying float around;
varying float even;

void vertex() {
	along = 0.5 - VERTEX.y;
	around = atan(VERTEX.z, VERTEX.x);
	even = INSTANCE_CUSTOM.x;
}

void fragment() {
	// Seen from the side a cone's middle faces the eye and its edges turn
	// away: that is where it thins out.
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float body = pow(facing, 1.6);
	// Bright and narrow at the lamp, spread thin further on.
	float thin = mix(1.0 / (1.0 + along * along * 5.0), 1.0, even);
	float far_end = 1.0 - smoothstep(mix(0.7, 0.985, even), 1.0, along);
	float ends = smoothstep(0.0, 0.03, along) * far_end;
	// A little unevenness in the haze, drifting.
	float haze = 0.82 + 0.18 * sin(around * 7.0 + along * 11.0 - TIME * 0.6);
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(COLOR.a * strength * body * thin * ends * haze, 0.0, 1.0);
}
