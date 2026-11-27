// The Crank's pin drum: brass, with a groove round it between every two
// rows of pins and a fine line along it at every step, so that it is seen
// turning. The rows in the arpeggio's range are polished, the others dull;
// while pins are being set by hand every place a pin can go shows a hole.
// Worked out from the mesh's own space (a CylinderMesh: its axis is y), so
// it turns with the drum and needs no texture.
shader_type spatial;
// Lit by the studio's lamps and its own warm ambient light, not the party's.
render_mode ambient_light_disabled;

uniform vec3 brass : source_color = vec3(0.8, 0.6, 0.3);
uniform vec3 dull : source_color = vec3(0.42, 0.3, 0.16);
uniform vec3 groove : source_color = vec3(0.16, 0.1, 0.05);
uniform float columns = 48.0;
uniform float rows = 12.0;
uniform float row_pitch = 0.045;
// How many rows, from the lowest, are in the range; and whether holes show.
uniform float rows_lit = 8.0;
uniform float holes = 0.0;
uniform vec3 ambient : source_color = vec3(0.55, 0.4, 0.29);
uniform float ambient_energy = 0.7;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float turn = atan(local.z, local.x) / 6.2831853 + 0.5;
	float column = turn * columns;
	float row = local.y / row_pitch + rows * 0.5;
	float on_drum = step(0.0, row) * step(row, rows);
	float lit = step(row, rows_lit) * on_drum;
	vec3 color = mix(dull, brass, lit);
	// The grooves between rows, and the step lines.
	float between = abs(fract(row) - 0.5) * 2.0;
	float ring = smoothstep(0.86, 0.96, between) * on_drum;
	float line = 1.0 - smoothstep(0.0, 0.05, abs(fract(column + 0.5) - 0.5));
	color = mix(color, groove, ring * 0.75 + line * 0.35 * on_drum);
	// A hole where a pin can go.
	vec2 cell = vec2(fract(column) - 0.5, (fract(row) - 0.5) * 3.0);
	float hole = (1.0 - smoothstep(0.12, 0.2, length(cell))) * holes * lit;
	color = mix(color, groove, hole);
	ALBEDO = color;
	METALLIC = 0.35;
	ROUGHNESS = mix(0.68, 0.55, lit);
	EMISSION = color * ambient * ambient_energy * 0.9;
}
