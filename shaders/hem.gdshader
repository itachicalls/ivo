shader_type canvas_item;

// The lower part of a standing painting takes a step and the cloth follows.
uniform float sway = 0.0;
uniform float stride = 0.0;
uniform float hem = 0.62;
uniform float flash = 0.0;
uniform vec3 ember = vec3(0.0);

void fragment() {
	float lower = smoothstep(hem - 0.05, hem + 0.14, UV.y);
	vec2 uv = UV;
	uv.x += sin(sway) * 0.02 * lower + stride * 0.028 * lower;
	uv.y += abs(sin(sway * 2.0)) * 0.01 * lower;
	vec4 c = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		c.a = 0.0;
	}
	c.rgb += ember * c.a;
	c.rgb = mix(c.rgb, vec3(2.6, 2.3, 2.0), flash * 0.8);
	COLOR = c * COLOR;
}
