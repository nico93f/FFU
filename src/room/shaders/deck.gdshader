// Full-screen pass for the laptop's whole-song effects: each has a look of
// its own, the way the held stutter has its glitch (post.gdshader). They
// stack. Each amount is 0 to 1, as `DeckFx` reads it from `Music.deck`.
//
//   slow      syrup: the picture sags and drips, waves slowly, goes purple
//   stop      the tape stops: the picture shuts down like an old television,
//             squeezed to a line and then to a dot, and opens up again
//   rewind    the record flung back: the picture swirls backwards round the
//             middle as fast as it spins, with tape lines rolling up it;
//             stopped, a paused tape, grey and snowy
//   lows      bass only: dark, heavy and soft, gone red, thumping with the
//             kick, the edges closing in
//   highs     highs only: only the edges are left, thin and bright on a
//             washed-out white, finely lined
//   crush     the crusher: big pixels and a handful of colours, dithered
//   gate      the gate: while it is shut the lights are cut and only what
//             glows is left
//   echo      the echo: copies of the picture ping-pong out from it,
//             fainter each time, on the beat of the repeats
//   freeze    the freeze: iced over, blue and still, frost from the corners
//   steady    holds back what moves the picture about, for when the player
//             is reading something close up; the colours stay
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float slow : hint_range(0.0, 1.0) = 0.0;
uniform float stop : hint_range(0.0, 1.0) = 0.0;
uniform float rewind : hint_range(0.0, 1.0) = 0.0;
uniform float spin : hint_range(0.0, 1.0) = 0.0;
uniform float lows : hint_range(0.0, 1.0) = 0.0;
uniform float highs : hint_range(0.0, 1.0) = 0.0;
uniform float crush : hint_range(0.0, 1.0) = 0.0;
uniform float gate : hint_range(0.0, 1.0) = 0.0;
uniform float gate_open : hint_range(0.0, 1.0) = 1.0;
uniform float echo : hint_range(0.0, 1.0) = 0.0;
// Where the echo is between two repeats, 0 to 1.
uniform float echo_phase : hint_range(0.0, 1.0) = 0.0;
uniform float freeze : hint_range(0.0, 1.0) = 0.0;
uniform float kick : hint_range(0.0, 1.0) = 0.0;
uniform float steady : hint_range(0.0, 1.0) = 0.0;
// Seconds, as the picture's own clock: it stands still while the tape does.
uniform float clock = 0.0;

const vec3 SYRUP = vec3(0.62, 0.32, 1.0);
const vec3 BLOOD = vec3(1.0, 0.1, 0.18);
const vec3 ICE = vec3(0.7, 0.9, 1.15);
const vec3 TEAL = vec3(0.2, 1.0, 0.8);
const vec3 PINK = vec3(1.0, 0.3, 0.75);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 grab(vec2 uv, float blur) {
	return textureLod(screen, clamp(uv, vec2(0.001), vec2(0.999)), blur).rgb;
}

// A 4 by 4 ordered dither, 0 to 1.
float bayer(vec2 pixel) {
	ivec2 p = ivec2(mod(pixel, 4.0));
	int index = p.x + p.y * 4;
	int table[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(table[index]) + 0.5) / 16.0;
}

void fragment() {
	float loose = 1.0 - steady;
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 uv = SCREEN_UV;
	float shown = 1.0;

	// The tape stops: squeezed to a line, then the line to a dot.
	float squeeze = smoothstep(0.25, 0.92, stop);
	float dot_out = smoothstep(0.9, 1.0, stop);
	vec2 from_middle = uv - 0.5;
	float tall = mix(1.0, 0.006, squeeze);
	float wide = mix(1.0, 0.002, dot_out);
	vec2 squeezed = from_middle / vec2(wide, tall);
	shown = mix(1.0, step(abs(squeezed.y), 0.5) * step(abs(squeezed.x), 0.5), loose);
	uv = mix(uv, squeezed + 0.5, loose);

	// The record flung back: the picture swirls round the middle, the more so
	// the nearer the middle and the faster it spins.
	vec2 centred = (uv - 0.5) * aspect;
	float reach = length(centred);
	float twist = spin * 4.2 * pow(max(1.0 - reach, 0.0), 2.0) * loose;
	float c = cos(twist);
	float s = sin(twist);
	centred = mat2(vec2(c, s), vec2(-s, c)) * centred;
	uv = centred / aspect + 0.5;
	// Tape lines rolling up the picture, and the rows near them pulled about.
	float roll = fract(uv.y * 3.0 + clock * 2.6);
	float band = smoothstep(0.0, 0.06, roll) * smoothstep(0.14, 0.06, roll);
	uv.x += (hash(vec2(floor(uv.y * 180.0), floor(clock * 30.0))) - 0.5) * 0.05 * band * rewind * loose;

	// Syrup: a slow wave through the picture, and the bottom sagging.
	uv.x += sin(uv.y * 7.0 + clock * 1.3) * 0.013 * slow * loose;
	uv.y -= slow * 0.07 * uv.y * uv.y * (0.6 + 0.4 * sin(uv.x * 11.0 + clock * 0.8)) * loose;

	// Bass only: a thump with every kick, and a shake.
	float thump = kick * lows * loose;
	uv = (uv - 0.5) * (1.0 - 0.045 * thump) + 0.5;
	uv.y += sin(clock * 61.0) * 0.004 * thump;

	// Frozen glass.
	vec2 frost_bend = vec2(noise(uv * 38.0), noise(uv * 38.0 + 17.3)) - 0.5;
	uv += frost_bend * 0.006 * freeze * loose;

	// The crusher: big pixels.
	float cell = mix(1.0, 12.0, crush * crush) * mix(1.0, 0.4, steady);
	vec2 pixels = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 blocky = (floor(uv * pixels / cell) + 0.5) * cell / pixels;
	uv = mix(uv, blocky, step(1.5, cell));

	// What is there, soft with the lows.
	float blur = lows * 0.5 * loose;
	vec3 color = grab(uv, blur);

	// Syrup drips: the picture smeared downwards, the bright parts most.
	if (slow > 0.01) {
		vec3 drip = color;
		float weight = 1.0;
		for (int i = 1; i <= 6; i++) {
			vec2 above = uv - vec2(0.0, float(i) * 0.014 * slow * loose);
			vec3 there = grab(above, 1.0);
			float w = 0.75 / float(i) * (0.4 + luma(there));
			drip += there * w;
			weight += w;
		}
		color = mix(color, drip / weight, 0.85 * slow);
	}

	// The echo: copies ping-pong out of the picture, each further and
	// fainter, and all moving out together till the next repeat.
	if (echo > 0.01) {
		vec3 ghosts = vec3(0.0);
		for (int i = 1; i <= 4; i++) {
			float k = float(i);
			float grow = 1.0 + (k - 1.0 + echo_phase) * 0.055 * loose;
			float side = mod(k, 2.0) * 2.0 - 1.0;
			vec2 there = (uv - 0.5) / grow + 0.5 + vec2(side * 0.014 * k * loose, 0.0);
			vec3 ghost = grab(there, 0.5) * mix(TEAL, PINK, mod(k, 2.0));
			ghosts += ghost * pow(0.62, k - 1.0);
		}
		color = color * (1.0 - 0.25 * echo) + ghosts * 0.42 * echo;
	}

	// Highs only: only the edges, thin and bright.
	if (highs > 0.01) {
		vec2 step_by = SCREEN_PIXEL_SIZE * 1.5;
		vec3 around = grab(uv + vec2(step_by.x, 0.0), 0.0) + grab(uv - vec2(step_by.x, 0.0), 0.0)
			+ grab(uv + vec2(0.0, step_by.y), 0.0) + grab(uv - vec2(0.0, step_by.y), 0.0);
		float edge = clamp(length(color - around * 0.25) * 6.0, 0.0, 1.0);
		vec3 washed = mix(vec3(0.82, 0.88, 0.95), vec3(1.0), luma(color)) * 0.78;
		vec3 lines = mix(washed, vec3(0.05, 0.25, 0.4), edge);
		float fine = 0.93 + 0.07 * step(0.5, fract(SCREEN_UV.y / SCREEN_PIXEL_SIZE.y / 3.0));
		color = mix(color, lines * fine, highs);
	}

	// Bass only: dark, heavy, red.
	if (lows > 0.01) {
		float l = luma(color);
		vec3 heavy = BLOOD * pow(l, 0.9) * 1.5 + vec3(0.03, 0.0, 0.02);
		color = mix(color, heavy, 0.75 * lows) * (1.0 - 0.3 * lows);
		float edge = distance(SCREEN_UV, vec2(0.5)) * 1.3;
		color *= 1.0 - smoothstep(0.35, 0.95, edge) * 0.85 * lows;
	}

	// Syrup's colour.
	color = mix(color, SYRUP * (luma(color) * 1.4 + 0.05), 0.68 * slow);
	color *= 1.0 - smoothstep(0.45, 0.95, distance(SCREEN_UV, vec2(0.5)) * 1.2) * 0.5 * slow;

	// Iced over: blue and pale, frost growing in from the corners.
	if (freeze > 0.01) {
		vec3 iced = vec3(luma(color)) * ICE * 1.15 + vec3(0.03, 0.06, 0.1);
		color = mix(color, iced, 0.7 * freeze);
		// Frost grows in from the corners, crisp at its edge, further the
		// longer the freeze has been held.
		vec2 off = abs(SCREEN_UV - 0.5) * 2.0;
		float corner = pow(off.x, 3.0) + pow(off.y, 3.0);
		float crystals = noise(SCREEN_UV * aspect * 26.0) * 0.55 + noise(SCREEN_UV * aspect * 80.0) * 0.45;
		float frost = smoothstep(0.02, 0.06, corner * freeze + (crystals - 0.5) * 0.25 - 0.55) * freeze;
		color = mix(color, vec3(0.86, 0.95, 1.0) * (0.85 + crystals * 0.2), frost * 0.85);
		color += vec3(0.6, 0.85, 1.0) * step(0.985, hash(floor(SCREEN_UV / SCREEN_PIXEL_SIZE / 3.0))) * frost;
	}

	// The crusher: a handful of colours, dithered.
	if (crush > 0.01) {
		float levels = mix(16.0, 5.0, crush);
		vec2 coarse = floor(SCREEN_UV / SCREEN_PIXEL_SIZE / max(cell, 1.0));
		// In a space closer to how bright things look, so the dark stays
		// dark and the steps fall in the light.
		float dither = (bayer(coarse) - 0.5) * 0.35;
		vec3 few = floor(sqrt(max(color, vec3(0.0))) * levels + 0.5 + dither) / levels;
		few *= few;
		// A touch more colour, as on an old console.
		few = mix(vec3(luma(few)), few, 1.35);
		color = mix(color, few, smoothstep(0.0, 0.3, crush));
	}

	// The spin-back stopped: a paused tape, grey and snowy.
	float paused = rewind * (1.0 - spin);
	if (paused > 0.01) {
		float snow = hash(SCREEN_UV * 731.0 + fract(clock * 13.0));
		color = mix(color, vec3(luma(color) * 0.5 + snow * 0.25), 0.7 * paused);
	}
	// Tape lines while it spins.
	color += vec3(0.8, 0.85, 1.0) * band * 0.35 * rewind;

	// The gate: shut, the lights are cut and only what glows is left.
	float cut = gate * (1.0 - gate_open);
	if (cut > 0.0) {
		float glows = smoothstep(0.45, 0.9, luma(color));
		color = mix(color, color * glows * 1.2, cut * 0.92);
	}

	// The tape stopping: grey as it slows, a bright line as it shuts.
	color = mix(color, vec3(luma(color)), stop * 0.8);
	color += vec3(0.7, 0.8, 1.0) * squeeze * (1.0 - dot_out * 0.5) * 0.6 * shown;
	COLOR = vec4(color * shown, 1.0);
}
