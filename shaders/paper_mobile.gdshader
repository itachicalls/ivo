shader_type canvas_item;

// Foreshorten the painted mobile about its pin. The rail, blanket and
// interaction marker stay still. Let the paper trail the turn of the arm.
varying vec4 paint;
varying vec2 turn;

void vertex() {
	paint = COLOR;
	turn = vec2(0.055 * (1.0 - cos(TIME * 0.91)), sin(TIME * 1.82 - 0.6));
}

void fragment() {
	vec2 uv = UV;
	float span = smoothstep(0.16, 0.35, uv.x) * (1.0 - smoothstep(0.81, 0.89, uv.x));
	float free = 1.0 - smoothstep(0.357, 0.372, uv.y);
	float drop = max(uv.y - 0.24 + uv.x * 0.34, 0.0);
	uv.x += span * free * ((uv.x - 0.16) * turn.x + drop * drop * 0.043 * turn.y);
	COLOR = texture(TEXTURE, uv) * paint;
}
