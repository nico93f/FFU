// Emissive surface coloured per instance. RGB is the colour, alpha is how
// brightly it glows. Used by MultiMesh props that light up with the music.
shader_type spatial;

uniform float glow_strength = 2.4;

void fragment() {
	ALBEDO = COLOR.rgb * 0.08;
	EMISSION = COLOR.rgb * COLOR.a * glow_strength;
	ROUGHNESS = 0.35;
}
