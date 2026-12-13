shader_type canvas_item;
render_mode unshaded, blend_add;

varying vec4 tint;
void vertex() {
	tint = COLOR;
}

void fragment() {
	// Open the painted plume from a wick-sized mouth. The light travels
	// out along the brushwork, not across the whole screen.
	float x = UV.x;
	float flow = sin(19.0 * x - TIME * 6.3) + 0.5 * sin(31.0 * x - TIME * 8.7);
	float y = (UV.y - 0.5) / (0.16 + x * 1.05) + 0.5 + flow * 0.024 * x;
	vec4 stream = texture(TEXTURE, vec2(x, clamp(y, 0.0, 1.0)));
	float edge = 1.0 - smoothstep(0.4, 0.5, abs(y - 0.5));
	stream.a *= edge * smoothstep(0.04, 0.14, x) * (1.0 - smoothstep(0.59, 1.0, x));
	stream.rgb *= (1.2 + 0.17 * flow);
	COLOR = stream * tint;
}
