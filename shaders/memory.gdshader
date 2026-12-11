shader_type canvas_item;

uniform sampler2D sketch_tex : source_color, filter_linear_mipmap;
uniform float lit_amount = 0.0;

void fragment() {
	vec4 oil = texture(TEXTURE, UV);
	vec4 sketch = texture(sketch_tex, UV);
	float lit = clamp(lit_amount, 0.0, 1.0);
	float edge = smoothstep(0.0, 1.0, lit);
	vec4 c = mix(sketch, oil, edge);
	c.rgb += vec3(1.0, 0.72, 0.4) * (1.0 - abs(edge * 2.0 - 1.0)) * 0.35 * c.a;
	COLOR = c * COLOR;
}
