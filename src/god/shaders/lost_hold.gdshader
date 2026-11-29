// Full-screen pass for the god mode's glitch "the picture loses its hold"
// (`GlitchFx`): the whole picture, as the passes under it left it, shown as a
// block somewhere on a blank screen (squeezed narrow, or short), rolling up
// or down through it with a black bar between one frame and the next like a
// television that has lost its vertical hold, its rows torn sideways.
//
//   wide, tall   how much of the screen's width and height the block takes
//                (1, 1: all of it)
//   at           where the block's middle is, 0 to 1 each way
//   roll         how far the picture has rolled, in pictures (whole numbers
//                are back where it was)
//   bar          how high the bar between two rolling frames is, of a picture
//   tear         how hard rows are torn sideways, 0 to 1
//   split        how far the colours come apart, in pixels
//   clock        seconds, for what flickers
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float wide : hint_range(0.0, 1.5) = 1.0;
uniform float tall : hint_range(0.0, 1.5) = 1.0;
uniform vec2 at = vec2(0.5, 0.5);
uniform float roll = 0.0;
uniform float bar : hint_range(0.0, 0.5) = 0.0;
uniform float tear : hint_range(0.0, 1.0) = 0.0;
uniform float split = 0.0;
uniform float clock = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	// Where this pixel is in the block (0 to 1 both ways inside it).
	vec2 inner = (SCREEN_UV - at) / vec2(max(wide, 0.001), max(tall, 0.001)) + 0.5;
	float shown = step(0.0, inner.x) * step(inner.x, 1.0) * step(0.0, inner.y) * step(inner.y, 1.0);

	// Rolling: one frame after another goes by, a bar between them.
	float rolled = fract(inner.y + roll);
	float in_bar = step(rolled, bar);
	float row_in_picture = clamp((rolled - bar) / max(1.0 - bar, 0.001), 0.0, 1.0);

	// Torn: bands of rows pushed sideways, a new tearing a few times a second.
	float band = floor(inner.y * 24.0 + floor(clock * 12.0) * 7.0);
	float torn = step(1.0 - tear * 0.55, hash(vec2(band, floor(clock * 12.0))));
	float push = (hash(vec2(band, 3.0 + floor(clock * 20.0))) - 0.5) * 0.35 * tear * torn;

	vec2 from = vec2(inner.x + push, row_in_picture);
	vec2 apart = vec2(split * SCREEN_PIXEL_SIZE.x / max(wide, 0.05), 0.0);
	vec3 color;
	color.r = texture(screen, clamp(from + apart, vec2(0.001), vec2(0.999))).r;
	color.g = texture(screen, clamp(from, vec2(0.001), vec2(0.999))).g;
	color.b = texture(screen, clamp(from - apart, vec2(0.001), vec2(0.999))).b;
	// What was pushed out of the picture's side is not there.
	shown *= step(0.0, from.x) * step(from.x, 1.0);

	// A thin bright edge to the bar and scan lines while the hold is lost.
	float lost = clamp(tear + bar * 6.0 + (1.0 - wide) + (1.0 - tall), 0.0, 1.0);
	color *= 1.0 - 0.12 * lost * step(0.5, fract(SCREEN_UV.y / SCREEN_PIXEL_SIZE.y / 3.0));
	color += vec3(0.5, 0.6, 0.7) * step(bar, rolled) * step(rolled, bar + 0.006) * step(0.001, bar);
	COLOR = vec4(color * shown * (1.0 - in_bar), 1.0);
}
