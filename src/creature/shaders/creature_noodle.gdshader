// A noodle: a limb, a tail, an antenna. The mesh is a straight tube one unit
// long; this bends it into an arc between its two ends. One material for
// every noodle of every creature.
shader_type spatial;

instance uniform vec3 tint : source_color = vec3(1.0, 0.5, 0.2);
// x: how far the middle bows out along the node's X axis, in metres.
// y: the length from end to end. z: the radius. w: the radius at the far
// end, as a part of z (below 1 it tapers).
instance uniform vec4 shape = vec4(0.0, 1.0, 0.05, 1.0);
instance uniform float glow = 0.3;
// As in `creature_blob`: its share of the crowd's glow, and how much of it
// is there.
instance uniform float shine = 0.0;
instance uniform float fade = 1.0;
// As in `creature_blob`: a part of something it wears, and its finish (a
// noodle's is in its one colour: no second one).
instance uniform float finish = 0.0;
global uniform float crowd_glow;

#include "res://src/creature/shaders/item_finish.gdshaderinc"
#include "res://src/room/shaders/club.gdshaderinc"

varying vec3 place;
varying flat vec3 part_size;

void vertex() {
	float along = VERTEX.y + 0.5;
	vec2 ring = VERTEX.xz * 2.0;
	float bow = shape.x * 4.0 * along * (1.0 - along);
	vec2 slope = normalize(vec2(shape.x * 4.0 * (1.0 - 2.0 * along), shape.y));
	vec3 tangent = vec3(slope.x, slope.y, 0.0);
	vec3 side = vec3(slope.y, -slope.x, 0.0);
	vec3 out_from = side * ring.x + vec3(0.0, 0.0, ring.y);
	float radius = shape.z * mix(1.0, shape.w, along);
	// The flat ends keep facing along the noodle.
	NORMAL = abs(NORMAL.y) > 0.5 ? tangent * sign(NORMAL.y) : normalize(out_from);
	VERTEX = vec3(bow, shape.y * along, 0.0) + out_from * radius;
	place = vec3(ring.x * 0.5, along - 0.5, ring.y * 0.5);
	part_size = vec3(shape.z * 2.0, shape.y, shape.z * 2.0);
}

void fragment() {
	if (fade < 0.995) {
		float holes = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (fade <= holes) {
			discard;
		}
	}
	ALBEDO = tint;
	ROUGHNESS = 0.6;
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float hall = club_in_hall(VERTEX, INV_VIEW_MATRIX);
	float own = glow * club_glow(hall) + crowd_glow * shine * club_keys(hall);
	vec3 edge = club_edge(tint, rim, up, hall);
	AO = club_ambient(hall);
	EMISSION = tint * own * (0.62 + 0.38 * up + rim * 0.5) + edge;
	if (finish > 0.5) {
		vec3 albedo;
		float metal;
		float rough;
		vec3 emission;
		wear_look(finish, tint, tint, place, part_size, NORMAL, VIEW, INV_VIEW_MATRIX,
				0.62 + 0.38 * up + rim * 0.5, own, albedo, metal, rough, emission);
		ALBEDO = albedo;
		METALLIC = metal;
		ROUGHNESS = rough;
		EMISSION = emission * club_wear(finish, hall) + edge;
	}
}
