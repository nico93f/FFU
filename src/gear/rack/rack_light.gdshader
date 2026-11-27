// The lights of the rack: every lit plate, strip and lip of it drawn as one
// mesh. Per light, COLOR is its colour and how brightly it glows (alpha: 0
// is off, 1 clearly lit, 3 and more blooms). Unlit, it is dark glass with a
// hint of its colour.
shader_type spatial;

uniform float glow_strength = 2.0;

void fragment() {
	float glow = COLOR.a;
	ALBEDO = mix(vec3(0.015, 0.015, 0.02), COLOR.rgb * 0.25, clamp(glow, 0.0, 1.0) * 0.5);
	EMISSION = COLOR.rgb * glow * glow_strength;
	ROUGHNESS = 0.3;
}
