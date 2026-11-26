// Full-screen pass over the 3D view: what the groovebox's master section does
// to the picture.
//
//   closed  the filter closing: the image goes soft and dark at the edges,
//           the way the sound goes muffled
//   fx      the held stutter: colours split apart and bands of the image
//           jump sideways, restarting with every repeat of the loop
//   kick    a small colour split on every kick
//   steady  holds the blur, the split and the jumping back, for when the
//           player is reading something close up; the dark edges stay
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float closed : hint_range(0.0, 1.0) = 0.0;
uniform float fx : hint_range(0.0, 1.0) = 0.0;
uniform float kick : hint_range(0.0, 1.0) = 0.0;
uniform float steady : hint_range(0.0, 1.0) = 0.0;

const float BANDS = 22.0;
const float JUMPS_PER_SECOND = 16.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	// Stutter: some horizontal bands slide sideways, reshuffled many times a second.
	float tick = floor(TIME * JUMPS_PER_SECOND);
	float band = floor(uv.y * BANDS);
	float chosen = step(0.62, hash(vec2(band, tick)));
	float loose = 1.0 - steady;
	uv.x += (hash(vec2(tick, band)) - 0.5) * 0.09 * chosen * fx * loose;

	float split = (0.006 * fx + 0.0018 * kick) * loose;
	float blur = closed * 3.2 * loose;
	vec3 color;
	color.r = textureLod(screen, uv + vec2(split, 0.0), blur).r;
	color.g = textureLod(screen, uv, blur).g;
	color.b = textureLod(screen, uv - vec2(split, 0.0), blur).b;

	// The edges close in as the filter closes.
	float from_centre = distance(SCREEN_UV, vec2(0.5));
	float shade = smoothstep(0.8 - closed * 0.5, 1.05 - closed * 0.35, from_centre);
	color *= 1.0 - shade * (0.3 + closed * 0.6);

	COLOR = vec4(color, 1.0);
}
