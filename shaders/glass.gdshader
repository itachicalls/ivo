shader_type canvas_item;
render_mode unshaded;

uniform float soot = 0.0;
uniform float pulse = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float sheen = pow(sin(UV.y * 16.0 + TIME * 1.3) * 0.5 + 0.5, 4.0);
	c.rgb += vec3(0.5, 0.85, 0.88) * sheen * 0.22 * c.a;
	c.rgb = mix(c.rgb, c.rgb * vec3(0.32, 0.24, 0.2), clamp(soot, 0.0, 1.0));
	c.rgb += vec3(1.0, 0.55, 0.28) * pulse * 0.4 * c.a;
	COLOR = c;
}
