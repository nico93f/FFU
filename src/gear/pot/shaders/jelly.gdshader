// A jelly dome on the Bop Pot (`PotBlob`): glossy like a boiled sweet, and
// lit from inside, brightest at its edges where the light seems to come
// through the jelly. `glow` is how brightly it is lit (0 dark, 1 clearly
// lit, 3 blooms); `tint` its colour.
//
// Since iteration 15's package F a blob has eyes on the far side of its top
// (`eyes`): open while `awake` is 1 (the next turn of BUSY writes it), shut
// as `awake` goes to 0, the lids coming down from the far side and leaving a
// dark arc, asleep.
shader_type spatial;

uniform vec3 tint : source_color = vec3(1.0, 0.4, 0.3);
uniform float glow = 0.3;
// Grey instead of its colour: a blob that is out.
uniform float grey = 0.0;
// Cream spots all over it, as a mushroom's cap has.
uniform float spots = 0.0;
// Eyes, and how open they are.
uniform float eyes = 0.0;
uniform float awake = 1.0;
// Ringed in white: a white edge all round it as it is seen (held: the next
// turn of BUSY writes it alone).
uniform float ringed = 0.0;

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
	vec3 n = normalize(own_normal);
	float spot = spots > 0.5 ? spotted(n) : 0.0;
	colour = mix(colour, vec3(1.0, 0.96, 0.88), spot);
	float white = 0.0;
	float black = 0.0;
	if (eyes > 0.5) {
		for (int side = -1; side <= 1; side += 2) {
			vec3 at = normalize(vec3(float(side) * 0.3, 0.92, -0.28));
			vec2 off = vec2(n.x - at.x, n.z - at.z);
			float r = 0.17;
			float round_off = length(off * vec2(1.0, 1.1));
			float inside = 1.0 - smoothstep(r * 0.9, r, round_off);
			// The lid comes down from the far side (-z) as it shuts.
			float lid = mix(r * 1.05, -r * 1.05, awake);
			float open = inside * smoothstep(lid - 0.01, lid + 0.01, off.y);
			float pupil = 1.0 - smoothstep(r * 0.42, r * 0.5, length(off - vec2(0.0, r * 0.3)));
			// Asleep: a dark arc where the lids meet.
			float arc_band = 1.0 - smoothstep(0.018, 0.032, abs(round_off - r * 0.6));
			float arc = arc_band * step(0.01, off.y) * (1.0 - awake);
			white = max(white, open * (1.0 - pupil));
			black = max(black, max(open * pupil, arc));
		}
	}
	colour = mix(colour, vec3(0.98, 0.97, 0.94), white);
	colour = mix(colour, vec3(0.03, 0.02, 0.05), black);
	ALBEDO = colour * (0.5 + 0.3 * facing);
	ROUGHNESS = 0.1;
	SPECULAR = 0.85;
	RIM = 0.5;
	RIM_TINT = 0.3;
	float ring = ringed * smoothstep(0.45, 0.75, 1.0 - facing);
	ALBEDO = mix(ALBEDO, vec3(1.0), ring);
	EMISSION = colour * (0.08 + glow * (0.45 + edge * 1.3)) * (1.0 - black) + vec3(0.6) * white
			+ vec3(2.4) * ring;
}
