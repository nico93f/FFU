// What a studio's window shows that is not onto the party (iteration 18,
// package D): nothing is built outside the room, so the night: deep blue
// going violet down to a faint warm glow of a town at its foot, and a few
// stars that breathe. Drawn on a quad behind the glass, filling the window.
shader_type spatial;
render_mode unshaded, cull_disabled;

// The window's size in metres (how many stars it holds).
uniform vec2 size = vec2(1.5, 1.2);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float up = 1.0 - UV.y;
	vec3 sky = mix(vec3(0.07, 0.045, 0.13), vec3(0.012, 0.016, 0.05), smoothstep(0.0, 0.85, up));
	sky += vec3(0.32, 0.15, 0.06) * pow(1.0 - up, 7.0) * 0.55;
	vec2 at = UV * size * 28.0;
	vec2 cell = floor(at);
	float lit = step(0.975, hash(cell));
	vec2 spot = vec2(hash(cell + 7.0), hash(cell + 13.0)) * 0.6 + 0.2;
	float star = lit * smoothstep(0.16, 0.0, length(fract(at) - spot));
	star *= 0.6 + 0.4 * sin(TIME * (0.8 + hash(cell + 3.0)) + hash(cell) * 40.0);
	ALBEDO = sky + vec3(0.85, 0.88, 1.0) * star * smoothstep(0.12, 0.45, up);
}
