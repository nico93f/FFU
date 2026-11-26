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

varying float height;

void vertex() {
	height = VERTEX.y;
	float reach = dot(NORMAL.xz, VERTEX.xz);
	VERTEX.xz *= 1.0 - taper * VERTEX.y * 2.0;
	NORMAL = normalize(NORMAL + vec3(0.0, 2.0 * taper * reach, 0.0));
}

void fragment() {
	vec3 colour = mix(tint_low, tint, smoothstep(split - 0.004, split + 0.004, height));
	ALBEDO = colour;
	ROUGHNESS = 0.6;
	// Lit from above by its own glow, with a soft edge, so the shape reads
	// as round even where no lamp reaches it.
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = colour * glow * (0.62 + 0.38 * up + rim * 0.5);
}
