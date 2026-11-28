// A blob of a far alien: `creature_blob` for a MultiMesh, whose instances
// are placed by `far_crowd.glsl`. What `creature_blob` takes as instance
// uniforms comes in the instance's colour and custom data instead:
//   COLOR            tint (rgb) and glow (a)
//   INSTANCE_CUSTOM  taper, split, the colour below the split (packed in one
//                    number, see `FarAlien.pack`) and facets.
// A part of something worn has no split: below -2 there is its finish and
// spin instead (`FarAlien.worn_code`), and its second colour is where the
// colour below the split would be. Rings are drawn with this too.
// A far alien takes all of the crowd's glow and is never see-through. Keep
// the look in step with `creature_blob`.
shader_type spatial;

global uniform float crowd_glow;

#include "res://src/creature/shaders/item_finish.gdshaderinc"
#include "res://src/room/shaders/club.gdshaderinc"
// A tint for seeing which aliens the card draws (`FarCrowd.mark`); white
// leaves them as they are.
uniform vec3 mark : source_color = vec3(1.0);

varying float height;
varying vec3 place;
varying flat vec4 tint_glow;
varying flat vec4 more;
varying flat vec3 part_size;
varying flat float worn;

// A colour packed in one number, eight bits a channel as it is written down
// (sRGB), back to what the shader works in (linear), as `source_color` does.
vec3 unpack(float packed) {
	uint bits = uint(packed);
	vec3 c = vec3(float((bits >> 16u) & 255u), float((bits >> 8u) & 255u), float(bits & 255u)) / 255.0;
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	float taper = INSTANCE_CUSTOM.x;
	// A worn part: its finish, and how many whirls it turns.
	float code = -INSTANCE_CUSTOM.y - 2.0;
	worn = 0.0;
	if (code >= 0.0) {
		float turns = floor(code / 64.0) - 8.0;
		worn = code - 64.0 * floor(code / 64.0);
		wear_spin(turns, MODEL_MATRIX, VERTEX, NORMAL);
		part_size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	}
	height = VERTEX.y;
	place = VERTEX;
	float reach = dot(NORMAL.xz, VERTEX.xz);
	VERTEX.xz *= 1.0 - taper * VERTEX.y * 2.0;
	NORMAL = normalize(NORMAL + vec3(0.0, 2.0 * taper * reach, 0.0));
	// A MultiMesh turns normals by the instance's transform as it is, which
	// is wrong where that is stretched more one way than another (a blob,
	// anything on a squashed body). A node's are turned the right way (by
	// the inverse transpose): this undoes the difference.
	mat3 m = mat3(MODEL_MATRIX);
	if (abs(determinant(m)) > 1e-12) {
		NORMAL = inverse(transpose(m) * m) * NORMAL;
	}
	tint_glow = COLOR;
	more = INSTANCE_CUSTOM;
}

void fragment() {
	float split = more.y;
	vec3 tint = tint_glow.rgb;
	vec3 tint_low = unpack(more.z);
	float facets = more.w;
	vec3 colour = mix(tint_low, tint, smoothstep(split - 0.004, split + 0.004, height));
	colour *= mark;
	ALBEDO = colour;
	ROUGHNESS = 0.6;
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float lit = 0.62 + 0.38 * up + rim * 0.5;
	if (facets > 0.0) {
		vec3 in_from = 0.5 - abs(place);
		float least = min(in_from.x, min(in_from.y, in_from.z));
		float most = max(in_from.x, max(in_from.y, in_from.z));
		float to_edge = in_from.x + in_from.y + in_from.z - least - most;
		lit *= 1.0 + facets * (1.0 - smoothstep(0.0, 0.07, to_edge)) - facets * (0.5 - height) * 0.6;
	}
	float hall = club_in_hall(VERTEX, INV_VIEW_MATRIX);
	float own = tint_glow.a * club_glow(hall) + crowd_glow * club_keys(hall);
	vec3 edge = club_edge(colour, rim, up, hall);
	AO = club_ambient(hall);
	EMISSION = colour * own * lit + edge;
	if (worn > 0.5) {
		vec3 albedo;
		float metal;
		float rough;
		vec3 emission;
		wear_look(worn, tint, tint_low, place, part_size, NORMAL, VIEW, INV_VIEW_MATRIX, lit,
				own, albedo, metal, rough, emission);
		ALBEDO = albedo * mark;
		METALLIC = metal;
		ROUGHNESS = rough;
		EMISSION = (emission * club_wear(worn, hall) + edge) * mark;
	}
}
