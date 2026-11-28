// A noodle of a far alien: `creature_noodle` for a MultiMesh, whose instances
// are placed and bent by `far_crowd.glsl`:
//   COLOR            tint (rgb) and glow (a): for a noodle of something worn,
//                    sixteen times its finish (`CreatureParts.look`) plus
//                    its glow
//   INSTANCE_CUSTOM  its shape, as `creature_noodle`'s `shape`: how far it
//                    bows, how long it is, its radius, its far end's radius.
// Keep the look in step with `creature_noodle`.
shader_type spatial;

global uniform float crowd_glow;

#include "res://src/creature/shaders/item_finish.gdshaderinc"
#include "res://src/room/shaders/club.gdshaderinc"
// A tint for seeing which aliens the card draws (`FarCrowd.mark`); white
// leaves them as they are.
uniform vec3 mark : source_color = vec3(1.0);

varying flat vec4 tint_glow;
varying vec3 place;
varying flat vec3 part_size;

void vertex() {
	vec4 shape = INSTANCE_CUSTOM;
	float along = VERTEX.y + 0.5;
	vec2 ring = VERTEX.xz * 2.0;
	float bow = shape.x * 4.0 * along * (1.0 - along);
	vec2 slope = normalize(vec2(shape.x * 4.0 * (1.0 - 2.0 * along), shape.y));
	vec3 tangent = vec3(slope.x, slope.y, 0.0);
	vec3 side = vec3(slope.y, -slope.x, 0.0);
	vec3 out_from = side * ring.x + vec3(0.0, 0.0, ring.y);
	float radius = shape.z * mix(1.0, shape.w, along);
	NORMAL = abs(NORMAL.y) > 0.5 ? tangent * sign(NORMAL.y) : normalize(out_from);
	VERTEX = vec3(bow, shape.y * along, 0.0) + out_from * radius;
	place = vec3(ring.x * 0.5, along - 0.5, ring.y * 0.5);
	part_size = vec3(shape.z * 2.0, shape.y, shape.z * 2.0);
	// A MultiMesh turns normals by the instance's transform as it is, which
	// is wrong where that is stretched more one way than another (a blob,
	// anything on a squashed body). A node's are turned the right way (by
	// the inverse transpose): this undoes the difference.
	mat3 m = mat3(MODEL_MATRIX);
	if (abs(determinant(m)) > 1e-12) {
		NORMAL = inverse(transpose(m) * m) * NORMAL;
	}
	tint_glow = COLOR;
}

void fragment() {
	vec3 tint = tint_glow.rgb;
	float worn = floor(tint_glow.a / 16.0);
	float glow = tint_glow.a - 16.0 * worn;
	ALBEDO = tint * mark;
	ROUGHNESS = 0.6;
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float lit = 0.62 + 0.38 * up + rim * 0.5;
	float hall = club_in_hall(VERTEX, INV_VIEW_MATRIX);
	float own = glow * club_glow(hall) + crowd_glow * club_keys(hall);
	vec3 edge = club_edge(tint, rim, up, hall);
	AO = club_ambient(hall);
	EMISSION = (tint * own * lit + edge) * mark;
	if (worn > 0.5) {
		vec3 albedo;
		float metal;
		float rough;
		vec3 emission;
		wear_look(worn, tint, tint, place, part_size, NORMAL, VIEW, INV_VIEW_MATRIX, lit,
				own, albedo, metal, rough, emission);
		ALBEDO = albedo * mark;
		METALLIC = metal;
		ROUGHNESS = rough;
		EMISSION = (emission * club_wear(worn, hall) + edge) * mark;
	}
}
