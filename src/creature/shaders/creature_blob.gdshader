// The body of a creature: one material for every blob of every creature, so
// that a crowd of them is drawn in few batches. What differs between blobs
// is set per instance.
shader_type spatial;

// The colour, and a second one painted below `split` (a height in the mesh,
// -0.5 at its bottom to 0.5 at its top; below -0.5 there is no second colour).
instance uniform vec3 tint : source_color = vec3(1.0, 0.5, 0.2);
instance uniform vec3 tint_low : source_color = vec3(0.2, 0.5, 0.6);
instance uniform float split = -1.0;
// Narrower towards the top (above zero) or the bottom (below): turns a ball
// into an egg or a pear.
instance uniform float taper = 0.0;
// How much it shines by itself, so that it reads in a dark room.
instance uniform float glow = 0.3;
// How much of the crowd's glow it takes on top of its own. The crowd's glow
// is one number for everybody in it (`crowd_glow`, set by `Crowd`), so a
// thousand guests brighten with one call. The player takes none.
instance uniform float shine = 0.0;
// How much of it is there: below 1 it is drawn full of holes, so that what
// is behind it shows through.
instance uniform float fade = 1.0;
// For a box, whose faces would each be one flat colour by their own glow:
// how much lighter its edges are, and how much darker it gets towards the
// bottom. 0, the usual, leaves it alone.
instance uniform float facets = 0.0;
// A part of something it wears (`ItemFit`): 0 for a part of the body, else
// its finish and pattern as `item_finish.gdshaderinc` reads them, with
// `tint_low` as its second colour; and how many whirls of `wear_clock` it
// turns about its own up axis (a propeller).
instance uniform float finish = 0.0;
instance uniform float spin = 0.0;
global uniform float crowd_glow;

#include "res://src/creature/shaders/item_finish.gdshaderinc"
#include "res://src/room/shaders/club.gdshaderinc"

varying float height;
varying vec3 place;
varying flat vec3 part_size;

void vertex() {
	if (finish > 0.5) {
		wear_spin(spin, MODEL_MATRIX, VERTEX, NORMAL);
		part_size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	}
	height = VERTEX.y;
	place = VERTEX;
	float reach = dot(NORMAL.xz, VERTEX.xz);
	VERTEX.xz *= 1.0 - taper * VERTEX.y * 2.0;
	NORMAL = normalize(NORMAL + vec3(0.0, 2.0 * taper * reach, 0.0));
}

void fragment() {
	if (fade < 0.995) {
		float holes = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (fade <= holes) {
			discard;
		}
	}
	vec3 colour = mix(tint_low, tint, smoothstep(split - 0.004, split + 0.004, height));
	ALBEDO = colour;
	ROUGHNESS = 0.6;
	// Lit from above by its own glow, with a soft edge, so the shape reads
	// as round even where no lamp reaches it.
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float lit = 0.62 + 0.38 * up + rim * 0.5;
	if (facets > 0.0) {
		// How far it is to the nearest edge of the unit box: the middle one
		// of the three distances to its faces.
		vec3 in_from = 0.5 - abs(place);
		float least = min(in_from.x, min(in_from.y, in_from.z));
		float most = max(in_from.x, max(in_from.y, in_from.z));
		float to_edge = in_from.x + in_from.y + in_from.z - least - most;
		lit *= 1.0 + facets * (1.0 - smoothstep(0.0, 0.07, to_edge)) - facets * (0.5 - height) * 0.6;
	}
	// In the hall its own glow and the light from everywhere are held back
	// by the dimmer, and the show puts an edge of light on it (`club`).
	float hall = club_in_hall(VERTEX, INV_VIEW_MATRIX);
	float own = glow * club_glow(hall) + crowd_glow * shine * club_keys(hall);
	vec3 edge = club_edge(colour, rim, up, hall);
	AO = club_ambient(hall);
	EMISSION = colour * own * lit + edge;
	if (finish > 0.5) {
		vec3 albedo;
		float metal;
		float rough;
		vec3 emission;
		wear_look(finish, tint, tint_low, place, part_size, NORMAL, VIEW, INV_VIEW_MATRIX, lit,
				own, albedo, metal, rough, emission);
		ALBEDO = albedo;
		METALLIC = metal;
		ROUGHNESS = rough;
		EMISSION = emission * club_wear(finish, hall) + edge;
	}
}
