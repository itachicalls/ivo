shader_type canvas_item;
render_mode unshaded, blend_add;

global uniform vec4 wick;
global uniform vec3 wick_rgb;
uniform float current = 1.0;

void vertex() {
	// Per particle, not per pixel. Keep the existing lifetime envelope.
	vec2 p = MODEL_MATRIX[3].xy;
	float angle = TIME * 0.95 + p.y * 0.027 + p.x * 0.012;
	vec2 gap = p - wick.xy;
	float lit = 1.0 - smoothstep(0.0, wick.z * 0.72, length(gap));
	vec2 curl = vec2(cos(angle * 0.64), sin(angle)) * current;
	curl += lit * wick.w * vec2(gap.y, -gap.x) * 0.008;
	VERTEX += curl * 36.0;
	COLOR.rgb = mix(COLOR.rgb, wick_rgb * 2.0, 0.7 * lit);
	COLOR.a *= 0.67 + 0.26 * sin(angle) + lit * wick.w;
}
