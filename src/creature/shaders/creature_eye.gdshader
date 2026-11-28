// An eye: a ball with a pupil that looks somewhere, a highlight, and lids in
// the creature's skin that close over it. One material for every eye.
shader_type spatial;

// Where it looks, in the eye's own space. Straight out of the face is -Z.
instance uniform vec3 look = vec3(0.0, 0.0, -1.0);
// 0 open, 1 shut.
instance uniform float lid = 0.0;
// How big the pupil is: the cosine of half the angle it covers.
instance uniform float pupil = 0.86;
instance uniform vec3 white : source_color = vec3(1.0);
instance uniform vec3 dark : source_color = vec3(0.05, 0.04, 0.08);
instance uniform vec3 skin : source_color = vec3(1.0, 0.5, 0.2);
instance uniform float glow = 0.3;
// As in `creature_blob`: its share of the crowd's glow, and how much of it
// is there.
instance uniform float shine = 0.0;
instance uniform float fade = 1.0;
global uniform float crowd_glow;

#include "res://src/room/shaders/club.gdshaderinc"

varying vec3 at;

void vertex() {
	at = normalize(VERTEX);
}

void fragment() {
	if (fade < 0.995) {
		float holes = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (fade <= holes) {
			discard;
		}
	}
	vec3 on = normalize(at);
	vec3 gaze = normalize(look);
	float facing = dot(on, gaze);
	float edge = fwidth(facing) + 0.002;
	float in_pupil = smoothstep(pupil - edge, pupil + edge, facing);
	float glint = smoothstep(0.985, 0.992, dot(on, normalize(gaze + vec3(-0.22, 0.3, 0.0))));
	// The upper lid comes down and the lower one comes up a little to meet it.
	float upper = mix(1.1, -0.3, lid);
	float lower = mix(-1.1, -0.3, lid);
	float lidded = max(step(upper, on.y), step(on.y, lower));
	// The back of the eye is skin too, so that from behind it is a bump on
	// the head and not a white ball.
	lidded = max(lidded, smoothstep(0.1, 0.2, on.z));

	vec3 open_colour = mix(white, dark, in_pupil);
	open_colour = mix(open_colour, vec3(1.0), glint * in_pupil);
	ALBEDO = mix(open_colour, skin, lidded);
	ROUGHNESS = mix(0.25, 0.6, lidded);
	float open_glow = mix(0.55, 0.0, in_pupil) + glint * in_pupil * 0.8;
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float hall = club_in_hall(VERTEX, INV_VIEW_MATRIX);
	vec3 skin_glow = skin * (glow * club_glow(hall) + crowd_glow * shine * club_keys(hall)) * (0.62 + 0.38 * up);
	AO = club_ambient(hall);
	EMISSION = mix(open_colour * open_glow * club_eyes(hall), skin_glow, lidded);
}
