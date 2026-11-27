// A jelly dome on the Bop Pot (`PotBlob`): glossy like a boiled sweet, and
// lit from inside, brightest at its edges where the light seems to come
// through the jelly. `glow` is how brightly it is lit (0 dark, 1 clearly
// lit, 3 blooms); `tint` its colour.
shader_type spatial;

uniform vec3 tint : source_color = vec3(1.0, 0.4, 0.3);
uniform float glow = 0.3;
// Grey instead of its colour: a blob that is out.
uniform float grey = 0.0;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - facing, 2.2);
	vec3 colour = mix(tint, vec3(dot(tint, vec3(0.3, 0.5, 0.2))) * 0.6, grey);
	ALBEDO = colour * (0.5 + 0.3 * facing);
	ROUGHNESS = 0.1;
	SPECULAR = 0.85;
	RIM = 0.5;
	RIM_TINT = 0.3;
	EMISSION = colour * (0.08 + glow * (0.45 + edge * 1.3));
}
