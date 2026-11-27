// The floor inside the Bop Pot, where the blobs and the BUSY knob sit: dark,
// with faint grooves round it, and small lights let into it: five beside
// each blob that show its BUSY. `spots` is where each light is, across and
// towards the player from the middle of the pot in metres; `lights` its
// colour (rgb) and how brightly it glows (a: 0 off, 1 clearly lit).
shader_type spatial;

const int SPOTS = 20;

uniform vec2 spots[20];
uniform vec4 lights[20];
uniform float spot_radius = 0.0105;
uniform vec3 base : source_color = vec3(0.07, 0.05, 0.08);

varying vec2 flat_at;

void vertex() {
	flat_at = VERTEX.xz;
}

void fragment() {
	float r = length(flat_at);
	float groove = smoothstep(0.35, 0.5, abs(fract(r * 55.0) - 0.5)) * 0.25;
	vec3 face = base * (1.0 - groove);
	vec3 glow = vec3(0.0);
	float soft = max(fwidth(r), 0.0004);
	float lens_all = 0.0;
	for (int index = 0; index < SPOTS; index++) {
		float d = length(flat_at - spots[index]);
		float lens = 1.0 - smoothstep(spot_radius - soft, spot_radius + soft, d);
		if (lens > 0.0) {
			lens_all = max(lens_all, lens);
			face = mix(face, lights[index].rgb * 0.16 + 0.02, lens);
			glow += lights[index].rgb * lights[index].a * lens * 1.6;
		}
	}
	ALBEDO = face;
	ROUGHNESS = mix(0.7, 0.15, lens_all);
	EMISSION = glow;
}
