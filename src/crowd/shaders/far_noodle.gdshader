// A noodle of a far alien: `creature_noodle` for a MultiMesh, whose instances
// are placed and bent by `far_crowd.glsl`:
//   COLOR            tint (rgb) and glow (a)
//   INSTANCE_CUSTOM  its shape, as `creature_noodle`'s `shape`: how far it
//                    bows, how long it is, its radius, its far end's radius.
// Keep the look in step with `creature_noodle`.
shader_type spatial;

global uniform float crowd_glow;
// A tint for seeing which aliens the card draws (`FarCrowd.mark`); white
// leaves them as they are.
uniform vec3 mark : source_color = vec3(1.0);

varying flat vec4 tint_glow;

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
	ALBEDO = tint * mark;
	ROUGHNESS = 0.6;
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = tint * mark * (tint_glow.a + crowd_glow) * (0.62 + 0.38 * up + rim * 0.5);
}
