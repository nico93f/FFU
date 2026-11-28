// A star's platform (`StarStages`, iteration 9, package D): the drum it
// stands on and its top.
//
//   the drum   dark and glossy, with thin upright lines of light round it,
//              and a band of light that climbs them once a beat (`chase`)
//   its top    a star drawn in light on it, pulsing with the kick, brighter
//              with a star dancing on it
//
// `glow` is how bright the light is (the kick and whether a star is up
// there are in it), `color` its colour. `height` and `radius` are the
// mesh's, to find where on it a point is.
shader_type spatial;
render_mode cull_back;

uniform vec3 color : source_color = vec3(1.0, 0.3, 0.75);
uniform float glow = 1.0;
uniform float chase = 0.0;
uniform float height = 1.8;
uniform float radius = 1.0;
// 0 the drum, 1 its top.
uniform int part = 0;
uniform float lines = 12.0;

varying vec3 local;
varying vec3 facing;

void vertex() {
	local = VERTEX;
	facing = NORMAL;
}

void fragment() {
	ALBEDO = vec3(0.06, 0.05, 0.1);
	METALLIC = 0.55;
	ROUGHNESS = 0.3;
	if (part == 0) {
		if (abs(facing.y) > 0.5) {
			EMISSION = vec3(0.0);
		} else {
			float around = atan(local.z, local.x) / TAU + 0.5;
			float up = clamp(local.y / height + 0.5, 0.0, 1.0);
			float line = smoothstep(0.88, 1.0, abs(fract(around * lines) - 0.5) * 2.0);
			float band = exp(-pow((up - chase) * 5.0, 2.0));
			EMISSION = color * glow * line * (0.45 + 1.6 * band);
		}
	} else {
		vec2 p = local.xz / radius;
		float out_ = length(p);
		float angle = atan(p.x, -p.y);
		// Five points, rounded: the edge of the star at this angle.
		float spikes = pow(abs(cos(angle * 2.5)), 4.0);
		float edge = mix(0.32, 0.78, spikes);
		float inside = 1.0 - smoothstep(edge - 0.03, edge + 0.03, out_);
		float outline = 1.0 - smoothstep(0.0, 0.035, abs(out_ - edge));
		float ring = 1.0 - smoothstep(0.0, 0.03, abs(out_ - 0.93));
		ALBEDO = mix(ALBEDO, color * 0.3, inside);
		EMISSION = color * glow * (inside * 0.5 + outline * 1.6 + ring * 1.2);
	}
}
