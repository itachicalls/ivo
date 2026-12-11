shader_type canvas_item;
render_mode unshaded;

uniform float strength = 0.015;

void vertex() {
	float sway = sin(TIME * 1.1 + VERTEX.x * 0.01) * strength;
	VERTEX.x += sway * UV.y * 40.0;
}
