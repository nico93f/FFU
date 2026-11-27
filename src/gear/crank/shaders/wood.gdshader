// The Crank's box: a warm reddish wood with a grain that runs along x and
// waves a little. Worked out from each mesh's own space, so it needs no
// texture.
shader_type spatial;
render_mode ambient_light_disabled;

uniform vec3 light_wood : source_color = vec3(0.34, 0.16, 0.08);
uniform vec3 dark_wood : source_color = vec3(0.17, 0.07, 0.035);
uniform float grain_scale = 520.0;
uniform vec3 ambient : source_color = vec3(0.55, 0.4, 0.29);
uniform float ambient_energy = 0.7;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float wave = sin(local.x * 5.0 + sin(local.x * 1.7) * 2.0) * 0.006;
	float across = local.z + local.y * 0.6 + wave;
	// Broad bands of lighter and darker wood, and the fine grain in them.
	float band = sin(across * 38.0 + sin(local.x * 4.0) * 1.2) * 0.5 + 0.5;
	float rings = sin(across * grain_scale + sin(local.x * 23.0) * 0.6) * 0.5 + 0.5;
	float grain = band * 0.55 + smoothstep(0.2, 1.0, rings) * 0.45;
	vec3 color = mix(dark_wood, light_wood, 0.35 + 0.65 * grain);
	ALBEDO = color;
	ROUGHNESS = 0.38;
	SPECULAR = 0.5;
	EMISSION = color * ambient * ambient_energy;
}
