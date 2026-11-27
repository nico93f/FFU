// The studio's floor: boards of warm wood along the room, each its own
// shade, with a little grain and a dark seam between them. Worked out from
// where the floor is in the world, so it needs no texture.
shader_type spatial;
// Lit by the studio's lamps and its own warm ambient light, not the party's.
render_mode ambient_light_disabled;

uniform vec3 light_wood : source_color = vec3(0.5, 0.31, 0.17);
uniform vec3 dark_wood : source_color = vec3(0.33, 0.19, 0.1);
uniform float board_width = 0.17;
uniform float board_length = 2.3;
uniform vec3 ambient : source_color = vec3(0.55, 0.4, 0.29);
uniform float ambient_energy = 0.7;

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float column = floor(world.x / board_width);
	float shift = hash(vec2(column, 7.3)) * board_length;
	float along = (world.z + shift) / board_length;
	vec2 board = vec2(column, floor(along));
	float shade = hash(board);
	vec3 color = mix(dark_wood, light_wood, 0.25 + shade * 0.75);
	float wave = sin(world.z * 2.6 + shade * 9.0) * 1.7;
	float grain = sin(world.x * 160.0 + wave) * 0.5 + 0.5;
	color *= 0.9 + 0.1 * grain;
	float across = fract(world.x / board_width);
	float lengthwise = fract(along);
	float seam = smoothstep(0.0, 0.035, across) * smoothstep(1.0, 0.965, across);
	seam *= smoothstep(0.0, 0.006, lengthwise) * smoothstep(1.0, 0.994, lengthwise);
	ALBEDO = color * mix(0.45, 1.0, seam);
	EMISSION = ALBEDO * ambient * ambient_energy;
	ROUGHNESS = 0.42 + shade * 0.18;
	SPECULAR = 0.4;
}
