// A spark where a pin plucks the Crank's comb: a small star of light in
// the pin's chord colour, always facing the camera, that fades as the tooth
// rings down. One quad for each tooth; its colour, and how bright it is in
// alpha, is a per-instance parameter.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float strength = 2.2;

void vertex() {
	// Facing the camera, at the size the mesh has.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float round = max(0.0, 1.0 - length(p));
	float across = max(0.0, 1.0 - abs(p.x) * 9.0) * max(0.0, 1.0 - abs(p.y));
	float down = max(0.0, 1.0 - abs(p.y) * 9.0) * max(0.0, 1.0 - abs(p.x));
	float light = pow(round, 3.0) * 1.6 + (across + down) * 0.7;
	ALBEDO = mix(tint.rgb, vec3(1.0), 0.35) * light * tint.a * strength;
}
