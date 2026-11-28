// The dark of the hall on whatever stands in it (iteration 9, package E):
// included by the creature shaders, the far crowd's copies of them and the
// things' shader, so that near and far guests, the player and the junk all
// go dark alike, by where they are. Outside the hall (the studio, the
// lobby, the line-up, the lab) nothing changes.
//
// `ClubShow` sets the globals once a frame from `ClubLook`:
//
//   club_hall  the hall on the floor: x and z of its corner, x and z of the
//              opposite one. All zero where there is no hall.
//   club_body  what is left in the hall of: x a body's own glow, y the
//              room's light from everywhere on it (the ambient), z its open
//              eyes' glow, w a thing's own glow. All 1 at the house lights.
//   club_rim   rgb the colour of the edge of light on bodies, times how
//              strong it is now (it swells with the kick).
//   club_more  what is left in the hall of: x the glow the crowd takes
//              from the keys (`crowd_glow`), y the shine of metal and shiny
//              things worn. Both 1 at the house lights.
global uniform vec4 club_hall;
global uniform vec4 club_body;
global uniform vec4 club_rim;
global uniform vec4 club_more;

// How much of the light's own colour the edge has; the rest is the body's.
const float CLUB_RIM_OWN = 0.45;
// The doorways: how far outside the hall its dark ends.
const float CLUB_DOOR = 0.4;

// How much a point is in the hall, 0 to 1. `view_point` in view space, as
// `VERTEX` is in `fragment()`.
float club_in_hall(vec3 view_point, mat4 inv_view) {
	vec2 floor_at = (inv_view * vec4(view_point, 1.0)).xz;
	vec2 low = smoothstep(club_hall.xy - CLUB_DOOR, club_hall.xy, floor_at);
	vec2 high = 1.0 - smoothstep(club_hall.zw, club_hall.zw + CLUB_DOOR, floor_at);
	return low.x * low.y * high.x * high.y;
}

// What is left of a body's own glow, of the ambient on it, of its eyes'
// glow and of a thing's glow, at a point that much in the hall.
float club_glow(float hall) {
	return mix(1.0, club_body.x, hall);
}

float club_keys(float hall) {
	return mix(1.0, club_more.x, hall);
}

float club_ambient(float hall) {
	return mix(1.0, club_body.y, hall);
}

float club_eyes(float hall) {
	return mix(1.0, club_body.z, hall);
}

float club_thing(float hall) {
	return mix(1.0, club_body.w, hall);
}

// The edge of light on a body of `colour`: `rim` how much the surface
// turns away from the eye (0 to 1), `up` how much it faces up (-1 to 1).
// Shoulders and heads catch more than what faces down.
vec3 club_edge(vec3 colour, float rim, float up, float hall) {
	vec3 tinted = club_rim.rgb * mix(colour, vec3(1.0), CLUB_RIM_OWN);
	return tinted * rim * (0.55 + 0.45 * up) * hall;
}

// What is left of the emission of something worn, by its finish (`look` as
// `item_finish.gdshaderinc` reads it): metal and shiny shine by lights that
// are not in the room and are held back; what glows keeps all of it.
float club_wear(float wear_code, float hall) {
	int kind = (int(wear_code + 0.5) - 1) % 8;
	if (kind == 2 || kind == 3) {
		return mix(1.0, club_more.y, hall);
	}
	return 1.0;
}
