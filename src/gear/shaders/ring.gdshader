// The ring of light around a knob. It lies flat under the knob and fills
// clockwise from seven o'clock round to five o'clock as `value` goes from 0
// to 1, the way the knob's pointer turns. A negative value is a knob with
// nothing to turn: the ring is dark.
//
// Drawn on a PlaneMesh, whose UV runs +X to the right and +Z (towards the
// player) down.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 tint : source_color = vec3(0.3, 1.0, 0.9);
uniform float value = 0.0;
uniform float glow = 2.0;

const float SWEEP = 4.712389; // 270 degrees
const float INNER = 0.68;
const float OUTER = 0.92;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float soft = 0.05;
	float band = smoothstep(INNER - soft, INNER, radius) * (1.0 - smoothstep(OUTER, OUTER + soft, radius));
	// Clockwise from twelve o'clock, -PI to PI.
	float angle = atan(p.x, -p.y);
	float along = (angle + SWEEP * 0.5) / SWEEP;
	float inside = step(0.0, along) * step(along, 1.0);
	float lit = step(along, value) * step(0.0, value);
	ALBEDO = tint * mix(0.07, glow, lit);
	ALPHA = band * inside;
}
