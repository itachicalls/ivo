shader_type canvas_item;
#include "res://shaders/orchard_air.gdshaderinc"

global uniform vec2 player_pos;
uniform float strength = 0.02;

void vertex() {
	VERTEX = (UV - 0.5) / TEXTURE_PIXEL_SIZE;
	vec2 world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	float tip = 1.0 - UV.y;
	float lag = tip * tip;
	float gust = orchard_air(TIME, world.x * 0.003, lag * 0.36);
	float ripple = sin(TIME * 2.65 - world.x * 0.019 - lag * 1.9);
	// Ease through centre instead of flipping the tips across the player.
	vec2 offset = world - player_pos;
	float contact = 1.0 - smoothstep(24.0, 154.0, length(offset));
	float part = smoothstep(-44.0, 44.0, offset.x) * 2.0 - 1.0;
	float lean = strength * (gust * 105.0 + ripple * 65.0) + part * contact * 23.0;
	VERTEX.x += sign(MODEL_MATRIX[0].x) * lean * lag;
	VERTEX.y += (contact * 6.0 + lean * lean * 0.009) * lag;
}
