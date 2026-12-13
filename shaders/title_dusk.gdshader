shader_type canvas_item;
render_mode unshaded;

// Screen position without reading the framebuffer. A screen read on the
// web export clears the whole canvas, including the menu drawn above it.
uniform vec2 view_size = vec2(1920.0, 1080.0);
varying vec2 glass;

void vertex() {
	glass = (CANVAS_MATRIX * MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	// Leave the hanging glass visible through the shade on the type side.
	vec2 p = glass / max(view_size, vec2(1.0));
	float pool = smoothstep(0.32, 0.71, p.x) * (1.0 - smoothstep(0.81, 1.06, p.x));
	float haze = 0.5 + 0.5 * sin(TIME * 0.68 + UV.x * 13.0);
	vec3 paint = COLOR.rgb * (0.32 + 0.61 * pool + 0.07 * haze);
	float edge = smoothstep(0.27, 0.72, length(p - vec2(0.59, 0.42)));
	float shade = 0.18 + 0.55 * edge + 0.23 * smoothstep(0.76, 1.0, p.y);
	COLOR = vec4(mix(paint, vec3(0.009, 0.003, 0.016), shade), 1.0);
}
