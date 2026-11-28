// Every thing in the room: one material, so that a heap of them is drawn in
// a few batches. The colour of each part is in the mesh (COLOR), and in its
// alpha how much the part shines: 0 plastic, towards 1 metal, 1 mirror tiles.
shader_type spatial;

// How much a thing shines by itself, so that it reads in a dark room. The
// same recipe as the creatures: lit from above, with a soft edge.
uniform float glow = 0.42;

#include "res://src/room/shaders/club.gdshaderinc"

void fragment() {
	vec3 colour = COLOR.rgb;
	float shine = COLOR.a;
	vec3 normal = NORMAL;
	vec3 flash = vec3(0.0);
	if (shine > 0.99) {
		// Mirror tiles: flat, each a little brighter or darker than the next,
		// each throwing back the coloured lamps of a room that is not there.
		vec3 flat_normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		if (dot(flat_normal, NORMAL) < 0.0) {
			flat_normal = -flat_normal;
		}
		normal = flat_normal;
		NORMAL = normal;
		vec3 out_world = (INV_VIEW_MATRIX * vec4(normal, 0.0)).xyz;
		vec3 eye_world = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		vec3 back = reflect(-eye_world, out_world);
		colour *= 0.45 + 0.55 * UV.x;
		flash += vec3(1.0, 0.25, 0.7) * pow(max(dot(back, normalize(vec3(0.5, 0.75, 0.3))), 0.0), 26.0);
		flash += vec3(0.2, 0.85, 1.0) * pow(max(dot(back, normalize(vec3(-0.7, 0.5, -0.4))), 0.0), 26.0);
		flash += vec3(1.0, 0.85, 0.4) * pow(max(dot(back, normalize(vec3(-0.2, 0.3, 0.9))), 0.0), 26.0);
		flash += vec3(1.0) * pow(max(dot(back, normalize(vec3(0.1, 0.95, -0.3))), 0.0), 50.0);
		flash *= 0.6 + 0.8 * UV.x;
	}
	ALBEDO = colour;
	METALLIC = shine * 0.7;
	ROUGHNESS = mix(0.75, 0.28, shine);
	float up = (INV_VIEW_MATRIX * vec4(normal, 0.0)).y;
	float rim = pow(1.0 - clamp(dot(normal, VIEW), 0.0, 1.0), 3.0);
	// In the hall its glow is held back by the dimmer, less than a body's (it
	// has to be found), and it takes the show's edge of light (`club`).
	float hall = club_in_hall(VERTEX, INV_VIEW_MATRIX);
	AO = club_ambient(hall);
	EMISSION = colour * glow * club_thing(hall) * (0.62 + 0.38 * up + rim * 0.5) + flash * 1.6
			+ club_edge(colour, rim, up, hall);
}
