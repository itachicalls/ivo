shader_type canvas_item;
#include "res://shaders/orchard_air.gdshaderinc"

uniform float strength = 0.012;
uniform float glow = 0.0;
// Ground mist climbs the trunk, so whoever walks in front stays readable.
uniform vec3 mist : source_color = vec3(0.47, 0.4, 0.62);
uniform float mist_amount = 0.8;

void vertex() {
	VERTEX = (UV - 0.5) / TEXTURE_PIXEL_SIZE;
	// One gust reaches the trunk first. The outer branches lag farther
	// behind it and turn slightly about their forks, even on mirrored trees.
	float phase = MODEL_MATRIX[3].x * 0.003;
	float mirror = sign(MODEL_MATRIX[0].x);
	float arm = (UV.x - 0.5) * 2.0 * mirror;
	float crown = smoothstep(0.06, 0.85, 1.0 - UV.y);
	float reach = arm * arm * crown;
	float lag = 0.75 * crown + 0.9 * reach;
	float air = orchard_air(TIME, phase, lag);
	float leaf = sin(TIME * 1.87 - phase * 2.3 - arm * 3.4 - lag * 1.8);
	float bend = air * (0.72 * crown + 0.63 * reach) + leaf * (0.19 * crown + 0.41 * reach);
	VERTEX.x += mirror * strength * 570.0 * bend;
	VERTEX.y += strength * 310.0 * arm * bend;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	float fruit = smoothstep(0.42, 0.8, lum) * smoothstep(0.18, 0.5, sat);
	float beat = 0.75 + 0.25 * sin(TIME * 1.7 + UV.x * 9.0);
	c.rgb += c.rgb * fruit * glow * beat * 2.2;
	float low = smoothstep(0.42, 0.96, UV.y);
	c.rgb = mix(c.rgb, mist, pow(low, 1.5) * mist_amount * (1.0 - fruit));
	COLOR = c * COLOR;
}
