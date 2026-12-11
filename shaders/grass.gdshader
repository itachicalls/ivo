shader_type canvas_item;

global uniform vec2 player_pos;
uniform float strength = 0.02;

void vertex() {
	vec2 world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	float tip = 1.0 - UV.y;
	float gust = sin(TIME * 1.55 + world.x * 0.012) * strength;
	float near = smoothstep(150.0, 20.0, distance(world, player_pos));
	float side = sign(world.x - player_pos.x);
	VERTEX.x += (gust * 46.0 + side * near * 26.0) * tip;
	VERTEX.y += near * tip * 9.0;
}
