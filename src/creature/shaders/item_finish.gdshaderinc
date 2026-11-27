// The finishes of what creatures wear (`Item.Finish`), for the creature
// shaders and the far crowd's copies of them, which all include this file:
// one copy of the look, so an item near and the same item far are finished
// the same.
//
// A part of an item is told its `look`: 0 for a part of the body, else the
// finish plus one, plus eight times the pattern (`Item.Pattern`), as
// `ItemFit.look` codes it.
//
// What moves with the music reads `wear_clock`, set once a frame by
// `DanceClock` (which reads `Music`): x the song's beat, counted since it
// started; y seconds; z how hard the kick just hit, 0 to 1, fading; w a whirl,
// an angle that turns faster while the music plays and jumps on the kick (a
// propeller's).
global uniform vec4 wear_clock;

const float WEAR_TAU = 6.28318530718;

float wear_hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

vec3 wear_rainbow(float t) {
	return 0.5 + 0.5 * cos(WEAR_TAU * (t + vec3(0.0, 0.33, 0.67)));
}

// How far along a two-colour pattern a point is: 0 the first colour, 1 the
// second. `at` is where on the part, in metres from its middle; `unit`
// where in its unit box; `metres` how big the part is. Most patterns go
// round the part's up axis, as on a hat. (Names in this file stay clear of
// the uniforms and varyings of the shaders that include it.)
float wear_pattern(int pattern, vec3 at, vec3 unit, vec3 metres) {
	float cell = 0.055;
	float around = atan(unit.z, unit.x) / WEAR_TAU + 0.5;
	float girth = 3.14159 * (metres.x + metres.z) * 0.5;
	if (pattern == 0) {
		// Stripes that wind round it, as on a party hat.
		return step(0.5, fract(at.y / cell + around * 3.0));
	} else if (pattern == 1) {
		// Polka dots in rows round it, every other row half a dot along.
		float columns = max(floor(girth / (cell * 1.5)), 3.0);
		vec2 grid = vec2(around * columns, at.y / (cell * 1.5));
		grid.x += 0.5 * mod(floor(grid.y), 2.0);
		return 1.0 - smoothstep(0.28, 0.34, length(fract(grid) - 0.5));
	} else if (pattern == 2) {
		float columns = max(floor(girth / cell / 2.0) * 2.0, 4.0);
		vec2 grid = floor(vec2(around * columns, at.y / cell));
		return mod(grid.x + grid.y, 2.0);
	} else if (pattern == 3) {
		// A zigzag round it.
		float teeth = around * 12.0;
		float tooth = abs(fract(teeth) - 0.5) * 2.0;
		return step(0.5, fract(at.y / (cell * 1.6) + tooth * 0.5));
	}
	// Leopard: blobs with darker rims, from a lumpy field.
	vec3 q = at / cell;
	vec3 i = floor(q);
	float near = 9.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 c = i + vec3(float(x), float(y), float(z));
				vec3 spot = c + vec3(wear_hash(c), wear_hash(c + 7.1), wear_hash(c + 3.3));
				near = min(near, length(q - spot));
			}
		}
	}
	return smoothstep(0.42, 0.36, near) * 0.65 + smoothstep(0.56, 0.48, near) * 0.35;
}

// Turn a part about its own up axis by `turns` whirls, keeping its own
// stretch (a propeller's blade is long one way): in `vertex()`, first.
void wear_spin(float turns, mat4 model, inout vec3 vertex, inout vec3 normal) {
	if (turns == 0.0) {
		return;
	}
	vec3 s = max(vec3(length(model[0].xyz), length(model[1].xyz), length(model[2].xyz)), vec3(1e-5));
	// What turns is a propeller's blade: each half of it is twisted the
	// other way, so it shows its face from the side too.
	vec3 v = vertex * s;
	float twist = 0.5 * clamp(vertex.x * 5.0, -1.0, 1.0);
	mat2 t = mat2(vec2(cos(twist), sin(twist)), vec2(-sin(twist), cos(twist)));
	v.yz = t * v.yz;
	vec3 n = normal / s;
	n.yz = t * n.yz;
	float a = wear_clock.w * turns;
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	v.xz = r * v.xz;
	vertex = v / s;
	n.xz = r * n.xz;
	normal = normalize(n * s);
}

// How a part of an item looks. `look` as above; `first` and `other` its two
// colours; `unit` where on it in its unit box, `metres` how big it is;
// `normal` and `view` in view space; `own_lit` its own light as the body has
// it (rounder from above, a soft rim), `own_glow` how much it shines by
// itself as the body does (its own glow and the crowd's).
void wear_look(
		float look, vec3 first, vec3 other, vec3 unit, vec3 metres, vec3 normal, vec3 view,
		mat4 inv_view, float own_lit, float own_glow, inout vec3 albedo, inout float metallic,
		inout float roughness, inout vec3 emission) {
	int code = int(look + 0.5) - 1;
	int kind = code % 8;
	int pattern = code / 8;
	vec3 at = unit * metres;
	float facing = clamp(dot(normal, view), 0.0, 1.0);
	float rim = pow(1.0 - facing, 3.0);
	float beat = wear_clock.x;
	float kick = wear_clock.z;
	vec3 world_normal = normalize((inv_view * vec4(normal, 0.0)).xyz);
	vec3 colour = first;
	metallic = 0.0;
	roughness = 0.45;
	if (kind == 1) {
		colour = mix(first, other, wear_pattern(pattern, at, unit, metres));
	}
	albedo = colour;
	emission = colour * own_glow * own_lit;
	if (kind == 2) {
		// Metal, with a studio's lights reflected in it that are not in the
		// room: a bright strip on the horizon, the sky above, dark below,
		// and a hot spot. It reads as metal where nothing lights it.
		vec3 r = normalize((inv_view * vec4(reflect(-view, normal), 0.0)).xyz);
		float sky = smoothstep(-0.25, 0.7, r.y);
		float strip = exp(-pow((r.y - 0.08) * 6.5, 2.0));
		float spot = pow(max(dot(r, normalize(vec3(-0.5, 0.75, 0.45))), 0.0), 30.0);
		metallic = 1.0;
		roughness = 0.22;
		emission = first * (0.12 + 0.75 * sky + 0.9 * strip) + vec3(1.0) * (strip * 0.25 + spot * 1.6);
		emission += first * own_glow * own_lit * 0.3;
	} else if (kind == 3) {
		// Pearl with a rainbow that slides over it as it turns, and glitter
		// that catches the light now and then.
		float slide = facing * 1.4 + at.y * 2.2 + world_normal.x * 0.4 + wear_clock.y * 0.05;
		vec3 holo = wear_rainbow(slide);
		colour = mix(first, holo, 0.5 + 0.35 * rim);
		vec3 flake = floor(at * 70.0);
		float lucky = wear_hash(flake);
		float twinkle = sin(wear_clock.y * (2.0 + lucky * 6.0) + lucky * 40.0 + dot(world_normal, vec3(9.0, 13.0, 7.0)));
		float glitter = step(0.82, lucky) * pow(max(twinkle, 0.0), 18.0);
		albedo = colour;
		metallic = 0.4;
		roughness = 0.15;
		emission = colour * (0.55 + own_glow) * own_lit + holo * rim * 0.6 + vec3(1.0) * glitter * 5.0;
	} else if (kind == 4) {
		// Glows, bright enough to bloom, swelling a little with the bar and
		// with every kick.
		float breathe = 1.0 + 0.12 * sin(beat * WEAR_TAU * 0.25) + 0.4 * kick;
		albedo = first;
		emission = first * (3.2 + 2.0 * rim) * breathe + vec3(1.0) * pow(facing, 6.0) * 0.6;
	} else if (kind == 5) {
		// Neon: a dark body outlined in bright tubes, and tubes wound round
		// it, switching between its two colours every bar, pulsing on the
		// kick.
		float bar = floor(beat / 4.0);
		vec3 neon = mod(bar, 2.0) < 0.5 ? first : other;
		float outline = smoothstep(0.35, 0.75, 1.0 - facing);
		float rings = 1.0 - smoothstep(0.06, 0.16, abs(fract(at.y / 0.07) - 0.5));
		float tube = max(outline, rings);
		albedo = first * 0.08;
		roughness = 0.3;
		emission = neon * (tube * (5.0 + 4.0 * kick) + 0.2 * own_lit);
	} else if (kind == 6) {
		// Bulbs in rows round it, chasing round twice a beat in every colour,
		// all flashing on the kick.
		float around = atan(unit.z, unit.x) / WEAR_TAU + 0.5;
		float girth = 3.14159 * (metres.x + metres.z) * 0.5;
		float columns = max(floor(girth / 0.05), 3.0);
		float rows = max(floor(metres.y / 0.05), 1.0);
		vec2 grid = vec2(around * columns, (unit.y + 0.5) * rows);
		vec2 bulb_at = fract(grid) - 0.5;
		vec2 cell = floor(grid);
		float bulb = 1.0 - smoothstep(0.24, 0.36, length(bulb_at));
		float chase = floor(beat * 2.0);
		float index = cell.x + cell.y * 2.0;
		float on = mod(index - chase, 3.0) < 0.5 ? 1.0 : 0.12;
		vec3 light = wear_rainbow(index * 0.13 + chase * 0.05);
		albedo = mix(first * 0.5, light, bulb * 0.6);
		roughness = 0.35;
		emission = first * own_glow * own_lit * 0.5 + light * bulb * on * (5.5 + 3.5 * kick);
	}
}
