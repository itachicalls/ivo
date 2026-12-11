shader_type canvas_item;

uniform float sway = 0.0;
uniform float lift = 0.0;
uniform float flutter = 0.35;
uniform float flash = 0.0;

void fragment() {
	float hem = smoothstep(0.36, 0.94, UV.y);
	float w = hem * hem;
	vec2 uv = UV;
	float ripple = sin(TIME * 6.0 + UV.y * 17.0) * 0.011 + sin(TIME * 3.1 + UV.y * 7.0) * 0.008;
	uv.x += w * (sway * 0.02 + ripple * flutter * 0.4);
	uv.y += w * lift * 0.05;
	vec4 c = texture(TEXTURE, uv);
	c.rgb = mix(c.rgb, vec3(2.4, 2.0, 1.7), flash * 0.75);
	COLOR = c * COLOR;
}
