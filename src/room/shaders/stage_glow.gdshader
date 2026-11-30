// A pool of coloured light on the floor under an instrument, standing in
// for the light its own glows threw there (iteration 17, package F: god
// mode's "Glow in place of the instruments' own lights"). Added onto what
// is under it, brightest in the middle and gone at the rim. `glow` is the
// colour, its alpha how bright.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

instance uniform vec4 glow = vec4(0.0);

void fragment() {
	vec2 from_middle = UV * 2.0 - 1.0;
	float fall = clamp(1.0 - length(from_middle), 0.0, 1.0);
	ALBEDO = glow.rgb * glow.a * fall * fall;
}
