// An eye of a far alien: `creature_eye` for a MultiMesh, whose instances are
// placed by `far_crowd.glsl`:
//   COLOR            the white, the dark and the skin (each packed in one
//                    number, see `FarAlien.pack`), and glow
//   INSTANCE_CUSTOM  where it looks (x and y; it always looks forwards), how
//                    far its lids are down, and the pupil (as `creature_eye`
//                    has it).
// Keep the look in step with `creature_eye`.
shader_type spatial;

global uniform float crowd_glow;

#include "res://src/room/shaders/club.gdshaderinc"
// A tint for seeing which aliens the card draws (`FarCrowd.mark`); white
// leaves them as they are.
uniform vec3 mark : source_color = vec3(1.0);

varying vec3 at;
varying flat vec4 colours;
varying flat vec4 more;

// A colour packed in one number, eight bits a channel as it is written down
// (sRGB), back to what the shader works in (linear), as `source_color` does.
vec3 unpack(float packed) {
	uint bits = uint(packed);
	vec3 c = vec3(float((bits >> 16u) & 255u), float((bits >> 8u) & 255u), float(bits & 255u)) / 255.0;
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	at = normalize(VERTEX);
	// A MultiMesh turns normals by the instance's transform as it is, which
	// is wrong where that is stretched more one way than another (a blob,
	// anything on a squashed body). A node's are turned the right way (by
	// the inverse transpose): this undoes the difference.
	mat3 m = mat3(MODEL_MATRIX);
	if (abs(determinant(m)) > 1e-12) {
		NORMAL = inverse(transpose(m) * m) * NORMAL;
	}
	colours = COLOR;
	more = INSTANCE_CUSTOM;
}

void fragment() {
	vec3 white = unpack(colours.x);
	vec3 dark = unpack(colours.y);
	vec3 skin = unpack(colours.z);
	float glow = colours.w;
	vec3 look = vec3(more.x, more.y, -sqrt(max(1.0 - more.x * more.x - more.y * more.y, 0.0)));
	float lid = more.z;
	float pupil = more.w;
	vec3 on = normalize(at);
	vec3 gaze = normalize(look);
	float facing = dot(on, gaze);
	float edge = fwidth(facing) + 0.002;
	float in_pupil = smoothstep(pupil - edge, pupil + edge, facing);
	float glint = smoothstep(0.985, 0.992, dot(on, normalize(gaze + vec3(-0.22, 0.3, 0.0))));
	float upper = mix(1.1, -0.3, lid);
	float lower = mix(-1.1, -0.3, lid);
	float lidded = max(step(upper, on.y), step(on.y, lower));
	lidded = max(lidded, smoothstep(0.1, 0.2, on.z));

	vec3 open_colour = mix(white, dark, in_pupil);
	open_colour = mix(open_colour, vec3(1.0), glint * in_pupil);
	ALBEDO = mix(open_colour, skin, lidded);
	ROUGHNESS = mix(0.25, 0.6, lidded);
	float open_glow = mix(0.55, 0.0, in_pupil) + glint * in_pupil * 0.8;
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float hall = club_in_hall(VERTEX, INV_VIEW_MATRIX);
	vec3 skin_glow = skin * (glow * club_glow(hall) + crowd_glow * club_keys(hall)) * (0.62 + 0.38 * up);
	AO = club_ambient(hall);
	EMISSION = mix(open_colour * open_glow * club_eyes(hall), skin_glow, lidded) * mark;
	ALBEDO *= mark;
}
