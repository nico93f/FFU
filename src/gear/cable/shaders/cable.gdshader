// A cable (iteration 15, package E): a tube drawn on the graphics card
// through the rope's points (`CableRope`), a smooth curve between them.
// The mesh is the same for every cable (`CableLook.mesh`): rings of
// vertices, each saying only how far along the cable it is (in points, its
// x) and where round the tube (its y); here they are put where the rope is.
// Lights run down it from the machine to the plug (`runs`), in the colour of
// what it is plugged into.
shader_type spatial;
render_mode world_vertex_coords, cull_back;

// As many as `CableRope.COUNT`.
const int COUNT = 40;

uniform vec3 points[COUNT];
// A direction square to the cable at each point, carried along it.
uniform vec3 sides[COUNT];
uniform float thick = 0.018;
uniform vec3 rubber : source_color = vec3(0.05, 0.05, 0.06);
uniform vec3 glow : source_color = vec3(1.0);
// Up to four lights on their way: how far along each is, 0 at the machine to
// 1 at the plug (below 0: none).
uniform vec4 runs = vec4(-1.0);
// How much the whole of it glows (its plug in the hands: it is called).
uniform float lit = 0.0;

varying float along;

vec3 curve(vec3 a, vec3 b, vec3 c, vec3 d, float t) {
	float t2 = t * t;
	float t3 = t2 * t;
	return 0.5 * ((2.0 * b) + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t2
			+ (3.0 * b - a - 3.0 * c + d) * t3);
}

vec3 slope(vec3 a, vec3 b, vec3 c, vec3 d, float t) {
	return 0.5 * ((c - a) + 2.0 * (2.0 * a - 5.0 * b + 4.0 * c - d) * t
			+ 3.0 * (3.0 * b - a - 3.0 * c + d) * t * t);
}

void vertex() {
	float u = VERTEX.x;
	float turn = VERTEX.y;
	int s = clamp(int(floor(u)), 0, COUNT - 2);
	float t = clamp(u - float(s), 0.0, 1.0);
	vec3 a = points[max(s - 1, 0)];
	vec3 b = points[s];
	vec3 c = points[s + 1];
	vec3 d = points[min(s + 2, COUNT - 1)];
	vec3 at = curve(a, b, c, d, t);
	vec3 ahead = slope(a, b, c, d, t);
	if (length(ahead) < 0.00001) {
		ahead = c - b + vec3(0.0, 0.00001, 0.0);
	}
	ahead = normalize(ahead);
	vec3 side = mix(sides[s], sides[s + 1], t);
	side = side - ahead * dot(side, ahead);
	if (length(side) < 0.0001) {
		side = cross(ahead, abs(ahead.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0));
	}
	side = normalize(side);
	vec3 up = cross(ahead, side);
	vec3 outward = side * cos(turn) + up * sin(turn);
	VERTEX = at + outward * thick;
	NORMAL = outward;
	along = u / float(COUNT - 1);
}

void fragment() {
	ROUGHNESS = 0.5;
	SPECULAR = 0.35;
	float shine = lit;
	for (int i = 0; i < 4; i++) {
		float at = runs[i];
		if (at >= 0.0) {
			// A bright head, and a tail behind it back towards the machine.
			float off = (along - at) * 22.0;
			shine += 7.0 * exp(-off * off);
			if (along < at) {
				shine += 2.5 * exp((along - at) * 7.0);
			}
		}
	}
	ALBEDO = mix(rubber, glow, clamp(shine * 0.15, 0.0, 0.6));
	EMISSION = glow * shine;
}
