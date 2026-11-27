// A pin of the Crank's drum: a brass nub tinted with its chord's colour,
// that lights up in it as it plucks the comb. Each pin is an instance of a
// MultiMesh; its custom data is the colour, and how lit it is in alpha.
shader_type spatial;
render_mode ambient_light_disabled;

uniform vec3 brass : source_color = vec3(0.85, 0.66, 0.36);
uniform float glow = 7.0;
uniform vec3 ambient : source_color = vec3(0.55, 0.4, 0.29);
uniform float ambient_energy = 0.7;

varying vec4 tint;

void vertex() {
	tint = INSTANCE_CUSTOM;
}

void fragment() {
	vec3 color = mix(brass, tint.rgb, 0.9);
	ALBEDO = color * 0.7;
	METALLIC = 0.0;
	ROUGHNESS = 0.5;
	SPECULAR = 0.2;
	EMISSION = color * ambient * ambient_energy * 0.6 + tint.rgb * (0.22 + tint.a * glow);
}
