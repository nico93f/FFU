// The pads of a `GearPadField`: many pads drawn as one mesh, each lit in its
// own colour and able to show a value on its face.
//
// Per pad, COLOR is the colour of its light and how brightly it glows (alpha:
// 0 is off, 1 clearly lit, 3 blooms). INSTANCE_CUSTOM says which part of the
// face is lit, so that a pad can show a number as well as a colour:
//   x, y  the lit band across the pad, from its left edge (0) to its right
//         (1). A band from 0.6 to 1 is a pad lit on its right.
//   z     how far up the pad the light reaches from the edge nearest the
//         player, 0 to 1: a bar that fills.
//   w     the whole part is how many blocks the lit band is cut into (2 is a
//         pad in two halves); the part after the point is how much of the
//         middle of the pad stays dark (a hollow pad).
// `GearPadField.look` builds it. Where the face is not lit it still glows
// faintly, so the pad reads as a pad.
shader_type spatial;

uniform vec3 pad_size = vec3(0.05, 0.012, 0.05);
uniform vec3 rubber : source_color = vec3(0.05, 0.05, 0.065);
uniform float glow_strength = 1.5;
// How much of a pad's light shows where its face is not lit, and on its
// sides.
uniform float unlit = 0.09;
uniform float side = 0.3;
// How round the corners of a pad's lit face are, as a part of half its width.
uniform float corner = 0.24;

varying vec2 face;
varying float facing_up;
varying vec4 look;

void vertex() {
	face = VERTEX.xz / (pad_size.xz * 0.5);
	facing_up = NORMAL.y;
	look = INSTANCE_CUSTOM;
}

void fragment() {
	float across = face.x * 0.5 + 0.5;
	float up = 0.5 - face.y * 0.5;
	float edge = max(fwidth(across), 0.001);
	float lit = smoothstep(look.x - edge, look.x + edge, across)
			* (1.0 - smoothstep(look.y - edge, look.y + edge, across));
	float rise = max(fwidth(up), 0.001);
	lit *= 1.0 - smoothstep(look.z - rise, look.z + rise, up);

	float blocks = floor(look.w + 0.001);
	float hollow = look.w - blocks;
	if (blocks > 1.5) {
		float from = max(look.x, 0.0);
		float width = max(min(look.y, 1.0) - from, 0.001);
		float along = fract((across - from) / width * blocks);
		float gap = min(0.07 * blocks, 0.3);
		lit *= smoothstep(gap - edge * blocks, gap + edge * blocks, along)
				* (1.0 - smoothstep(1.0 - gap - edge * blocks, 1.0 - gap + edge * blocks, along));
	}
	float from_middle = max(abs(face.x), abs(face.y));
	if (hollow > 0.01) {
		float hole = hollow * 0.86;
		lit *= smoothstep(hole - 0.04, hole + 0.04, from_middle);
	}

	// Lit from below: brightest in the middle of the face, and dark in its
	// rounded corners.
	float shade = mix(1.0, 0.7, from_middle * from_middle);
	vec2 into_corner = max(abs(face) - (1.0 - corner), 0.0);
	shade *= 1.0 - smoothstep(corner - 0.06, corner + 0.06, length(into_corner));
	float on_top = step(0.5, facing_up);
	float amount = mix(side, mix(unlit, 1.0, lit) * shade, on_top);
	float glow = COLOR.a;
	ALBEDO = mix(rubber, COLOR.rgb * 0.5, clamp(glow, 0.0, 1.0) * 0.3 * amount);
	EMISSION = COLOR.rgb * glow * glow_strength * amount;
	ROUGHNESS = 0.8;
}
