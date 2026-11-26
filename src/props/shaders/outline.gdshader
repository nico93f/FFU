// A bright edge around the thing the player would grab if they pressed now:
// its own mesh drawn again, a little fatter, inside out, behind it.
shader_type spatial;
render_mode unshaded, cull_front;

uniform vec3 colour : source_color = vec3(1.0, 0.93, 0.35);
uniform float width = 0.022;
// Above 1 so that the room's glow picks it up.
uniform float brightness = 2.2;

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = colour * brightness;
}
