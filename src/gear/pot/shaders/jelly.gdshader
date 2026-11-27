// A jelly dome on the Bop Pot (`PotBlob`): glossy like a boiled sweet, and
// lit from inside, brightest at its edges where the light seems to come
// through the jelly. `glow` is how brightly it is lit (0 dark, 1 clearly
// lit, 3 blooms); `tint` its colour.
shader_type spatial;

uniform vec3 tint : source_color = vec3(1.0, 0.4, 0.3);
uniform float glow = 0.3;
// Grey instead of its colour: a blob that is out.
uniform float grey = 0.0;
// Cream spots all over it, as a mushroom's cap has.
uniform float spots = 0.0;

varying vec3 own_normal;

void vertex() {
	own_normal = NORMAL;
}

// How much of a point of the cap, by which way it faces, is in a spot: six
// round its side and one on top.
float spotted(vec3 facing) {
	float found = smoothstep(0.93, 0.95, dot(facing, vec3(0.0, 1.0, 0.0)));
	for (int index = 0; index < 6; index++) {
		float turn = float(index) * TAU / 6.0 + 0.3;
		float up = (index % 2 == 0) ? 0.45 : 0.8;
		vec3 way = vec3(cos(turn) * cos(up), sin(up), sin(turn) * cos(up));
		found = max(found, smoothstep(0.955, 0.97, dot(facing, way)));
	}
	return found;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - facing, 2.2);
	vec3 colour = mix(tint, vec3(dot(tint, vec3(0.3, 0.5, 0.2))) * 0.6, grey);
	float spot = spots > 0.5 ? spotted(normalize(own_normal)) : 0.0;
	colour = mix(colour, vec3(1.0, 0.96, 0.88), spot);
	ALBEDO = colour * (0.5 + 0.3 * facing);
	ROUGHNESS = 0.1;
	SPECULAR = 0.85;
	RIM = 0.5;
	RIM_TINT = 0.3;
	EMISSION = colour * (0.08 + glow * (0.45 + edge * 1.3));
}
