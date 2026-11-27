// A steel tooth of the Crank's comb, every tooth an instance of one
// MultiMesh: its custom data is the colour of the pin that last plucked it,
// and how lit it still is in alpha.
shader_type spatial;
render_mode ambient_light_disabled;

uniform vec3 steel : source_color = vec3(0.72, 0.74, 0.78);
uniform float glow = 2.6;
uniform vec3 ambient : source_color = vec3(0.55, 0.4, 0.29);
uniform float ambient_energy = 0.7;

varying vec4 tint;

void vertex() {
	tint = INSTANCE_CUSTOM;
}

void fragment() {
	ALBEDO = mix(steel, tint.rgb, tint.a * 0.5);
	METALLIC = 0.85;
	ROUGHNESS = 0.25;
	EMISSION = steel * ambient * ambient_energy + tint.rgb * tint.a * glow;
}
