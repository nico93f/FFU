// A studio room's floor or walls in one of its looks (iteration 18, package
// D): carpet, concrete or tiles underfoot; boards, brick, or wooden panels
// under plaster up a wall. Worked out from where the surface is in the
// world, so it needs no texture: along a wall is its x and z together (a
// room is only ever turned a quarter at a time), up it is y.
shader_type spatial;
// Lit by the studio's lamps and its own warm ambient light, not the party's.
render_mode ambient_light_disabled;

// 0 carpet, 1 concrete, 2 tiles, 3 boards up a wall, 4 brick, 5 panels.
uniform int pattern = 0;
uniform vec3 base : source_color = vec3(0.5, 0.4, 0.3);
// The plaster over the panels (5).
uniform vec3 upper : source_color = vec3(0.6, 0.47, 0.37);
uniform bool on_wall = false;
uniform vec3 ambient : source_color = vec3(0.55, 0.4, 0.29);
uniform float ambient_energy = 0.7;

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	vec2 ease = part * part * (3.0 - 2.0 * part);
	float a = hash(cell);
	float b = hash(cell + vec2(1.0, 0.0));
	float c = hash(cell + vec2(0.0, 1.0));
	float d = hash(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, ease.x), mix(c, d, ease.x), ease.y);
}

// 1 inside a cell of a grid, falling to 0 over `edge` (a share of the cell)
// at its sides.
float inset(vec2 inside, vec2 edge) {
	vec2 low = smoothstep(vec2(0.0), edge, inside);
	vec2 high = smoothstep(vec2(1.0), vec2(1.0) - edge, inside);
	return low.x * low.y * high.x * high.y;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = on_wall ? vec2(world.x + world.z, world.y) : world.xz;
	vec3 color = base;
	float rough = 0.9;
	if (pattern == 0) {
		// Carpet: soft patches, and a fine pile.
		float patches = noise(at * 2.5) * 0.6 + noise(at * 9.0) * 0.4;
		float pile = hash(floor(at * 240.0));
		color = base * (0.86 + 0.2 * patches + 0.07 * pile);
		rough = 1.0;
	} else if (pattern == 1) {
		// Concrete: cloudy, a few specks, a joint every three metres.
		float cloud = noise(at * 0.6) * 0.5 + noise(at * 2.1) * 0.3 + noise(at * 8.0) * 0.2;
		float speck = step(0.985, hash(floor(at * 90.0)));
		float joint = inset(fract(at / 3.0), vec2(0.0025));
		color = base * (0.8 + 0.32 * cloud) * mix(0.62, 1.0, joint) * (1.0 - 0.22 * speck);
		rough = 0.78;
	} else if (pattern == 2) {
		// Tiles, 40 cm square, each its own shade, in light grout.
		vec2 cell = floor(at / 0.4);
		float shade = hash(cell);
		float tile = inset(fract(at / 0.4), vec2(0.025));
		vec3 grout = mix(base, vec3(0.62, 0.58, 0.52), 0.7);
		color = mix(grout, base * (0.84 + 0.28 * shade), tile);
		rough = mix(0.9, 0.38, tile);
	} else if (pattern == 3) {
		// Boards up the wall, 13 cm wide, with grain and a dark seam.
		float column = floor(at.x / 0.13);
		float shade = hash(vec2(column, 3.1));
		float seam = inset(vec2(fract(at.x / 0.13), 0.5), vec2(0.05, 0.01));
		float grain = sin(at.y * 38.0 + sin(at.x * 7.0 + shade * 9.0) * 2.0) * 0.5 + 0.5;
		color = base * (0.76 + 0.4 * shade) * (0.92 + 0.08 * grain) * mix(0.5, 1.0, seam);
		rough = 0.6;
	} else if (pattern == 4) {
		// Brick in running bond: 25 by 8.5 cm, in a pale mortar.
		float row = floor(at.y / 0.085);
		float x = at.x / 0.25 + 0.5 * mod(row, 2.0);
		vec2 cell = vec2(floor(x), row);
		float brick = inset(vec2(fract(x), fract(at.y / 0.085)), vec2(0.04, 0.11));
		float shade = hash(cell);
		vec3 face = base * (0.74 + 0.45 * shade) * (0.9 + 0.12 * noise(at * 18.0));
		color = mix(vec3(0.56, 0.5, 0.44), face, brick);
		rough = 0.95;
	} else {
		// Wooden panels to the dado rail, plaster over it.
		if (at.y < 0.98) {
			float stile = 0.6;
			vec2 inside = vec2(fract(at.x / stile), clamp((at.y - 0.12) / 0.78, 0.0, 1.0));
			float panel = inset(inside, vec2(0.09, 0.08));
			float grain = sin(at.y * 30.0 + sin(at.x * 5.0) * 2.0) * 0.5 + 0.5;
			color = base * mix(0.72, 1.0, panel) * (0.93 + 0.07 * grain);
			rough = 0.55;
		} else if (at.y < 1.05) {
			color = base * 0.7;
			rough = 0.5;
		} else {
			color = upper * (0.95 + 0.07 * noise(at * 3.0));
			rough = 0.95;
		}
	}
	ALBEDO = color;
	EMISSION = color * ambient * ambient_energy;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
