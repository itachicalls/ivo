shader_type canvas_item;

uniform float sway = 0.0;
uniform float lift = 0.0;
uniform float flutter = 0.35;
uniform float flash = 0.0;
uniform float bow = 0.0;
uniform float fold = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float hem = smoothstep(0.36, 0.94, UV.y);
	float w = hem * hem;
	vec2 uv = UV;
	// Pivot the mask about the collar, keeping the cracks rigid.
	float nod = -bow * (1.0 - smoothstep(0.16, 0.29, UV.y)) * 0.16;
	vec2 neck = vec2(0.436, 0.194);
	vec2 head = (UV - neck) * vec2(0.75, 1.0);
	uv += (mat2(vec2(cos(nod), sin(nod)), vec2(-sin(nod), cos(nod))) * head - head) / vec2(0.75, 1.0);
	float ripple = sin(TIME * 6.0 + UV.y * 17.0) * 0.011 + sin(TIME * 3.1 + UV.y * 7.0) * 0.008;
	float skirt = 1.0 - smoothstep(0.3, 0.62, UV.x);
	uv.x += w * (sway * (0.024 + skirt * 0.067) + ripple * flutter * 0.83 + fold * 0.024);
	uv.y += w * (lift * (0.02 + 0.045 * skirt) + fold * (UV.x - 0.5) * 0.06);
	vec4 c = texture(TEXTURE, uv);
	c.rgb = mix(c.rgb, vec3(2.4, 2.0, 1.7), flash * 0.75);
	COLOR = c * tint;
}
