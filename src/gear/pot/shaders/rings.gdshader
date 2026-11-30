// The Bop Pot's rings of lights, on the sloping inside wall of the pot: rows
// of sixteen round lenses, one a step of the bar, going round clockwise from
// twelve o'clock (seen from above, twelve o'clock away from the player).
// The four inner rows are where each blob plays, the outer one the bar
// going round like a clock.
//
// The mesh's UV: x goes once round, clockwise from twelve o'clock, and y
// from the inner edge (0) to the outer (1). `hits` is how brightly each lens
// is lit, a row after another (0 off, 1 clearly lit, 3 blooms), and
// `colours` each row's colour. An unlit lens shows its colour faintly.
//
// Since iteration 15's package F (`auditions/2026-11-29-easy-inputs/`, page
// 01): a lens whose hit was changed by hand on the drum machine (`by_hand`, a
// blob's row after another) is orange; and the rows of the blobs the next
// turn of BUSY writes (`aimed`) are edged with a white dashed line, round
// them together.
shader_type spatial;

const int STEPS = 16;
const int ROWS = 5;
const vec3 BY_HAND = vec3(1.0, 0.5, 0.14);

uniform float hits[80];
uniform vec3 colours[5];
uniform float by_hand[64];
uniform float aimed[4];
uniform float inner = 0.42;
uniform float outer = 0.6;
uniform float lens_radius = 0.0105;
uniform vec3 base : source_color = vec3(0.06, 0.045, 0.07);
// Where the bar is, in steps from twelve o'clock (0 to 16, between steps
// too), or below zero while stopped: a soft light sweeps round behind it,
// like the hand of a clock.
uniform float hand = -1.0;

void fragment() {
	float around = UV.x * float(STEPS);
	float out_f = UV.y * float(ROWS);
	int row = clamp(int(floor(out_f)), 0, ROWS - 1);
	int column = int(floor(around + 0.5)) % STEPS;
	float r = mix(inner, outer, UV.y);
	// From the middle of the nearest lens, in metres.
	float along = (fract(around + 0.5) - 0.5) * TAU * r / float(STEPS);
	float across = (fract(out_f) - 0.5) * (outer - inner) / float(ROWS);
	float from_middle = length(vec2(along, across));
	float soft = max(fwidth(from_middle), 0.0004);
	float lens = 1.0 - smoothstep(lens_radius - soft, lens_radius + soft, from_middle);
	float lit = hits[row * STEPS + column];
	vec3 colour = colours[row];
	vec3 lens_colour = colour;
	if (row < ROWS - 1 && by_hand[row * STEPS + column] > 0.5) {
		lens_colour = BY_HAND;
	}
	// The white dashed edge round the rows the next turn of BUSY writes.
	float dashed = 0.0;
	if (row < ROWS - 1 && aimed[row] > 0.5) {
		float within = fract(out_f);
		float edge_soft = max(fwidth(within), 0.004);
		float dash = step(0.45, fract(UV.x * 60.0));
		bool outer_edge = row == ROWS - 2 || aimed[row + 1] < 0.5;
		bool inner_edge = row == 0 || aimed[row - 1] < 0.5;
		if (outer_edge) {
			dashed = max(dashed, (1.0 - smoothstep(0.03, 0.03 + edge_soft * 2.0, 1.0 - within)) * dash);
		}
		if (inner_edge) {
			dashed = max(dashed, (1.0 - smoothstep(0.03, 0.03 + edge_soft * 2.0, within)) * dash);
		}
	}
	// Each row is a ring: a thin line of its colour through its lenses.
	float line_soft = max(fwidth(across), 0.0003);
	float line = 1.0 - smoothstep(0.0009, 0.0009 + line_soft, abs(across));
	vec3 face = mix(base, colour * 0.22, line * 0.8);
	// A beat's lens sits in a darker well, so the four beats read.
	float well = (column % 4 == 0) ? 1.0 : 0.0;
	float ring = smoothstep(lens_radius * 1.25, lens_radius * 1.7, from_middle);
	face *= 1.0 - 0.5 * well * (1.0 - ring);
	face = mix(face, colour * 0.14 + 0.02, lens);
	float sweep = 0.0;
	if (hand >= 0.0) {
		float behind = mod(hand - UV.x * float(STEPS), float(STEPS));
		sweep = exp(-behind * 1.2);
	}
	face = mix(face, vec3(0.9), dashed);
	ALBEDO = face;
	ROUGHNESS = mix(0.6, 0.15, lens);
	EMISSION = lens_colour * lit * lens * 1.6 + colour * lens * 0.04 + colour * line * 0.05
			+ vec3(1.0, 0.92, 0.85) * sweep * 0.16 + vec3(0.8) * dashed;
}
