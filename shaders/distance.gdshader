shader_type canvas_item;
render_mode unshaded;

// Bring the distant brushwork into the same air as the actors. Hold back
// middle values; keep the painted sources (windows, fruit, sky) clear.
uniform vec3 dusk : source_color;
uniform float veil;
uniform float pulse;
uniform float top_edge;
uniform bool reflected;
varying float wave;

void vertex() {
	wave = 0.5 + 0.5 * sin(TIME * 0.84 + UV.x * 3.1 + UV.y * 1.7);
}

void fragment() {
	float value = dot(COLOR.rgb, vec3(0.24, 0.64, 0.12));
	float source = smoothstep(0.09, 0.62, value);
	float low = smoothstep(0.34, 0.79, UV.y);
	COLOR.rgb = mix(COLOR.rgb, dusk, veil * (0.42 + low * 0.58) * (1.0 - source));
	COLOR.rgb *= 1.0 + pulse * source * wave;
	if (reflected) {
		float ripple = sin(UV.y * 580.0 + TIME * 1.5 + UV.x * 26.0);
		COLOR.rgb *= 1.0 + 0.17 * ripple * smoothstep(0.53, 0.67, UV.y);
	}
	COLOR.a *= mix(1.0, smoothstep(0.0, 0.115, UV.y), top_edge);
}
