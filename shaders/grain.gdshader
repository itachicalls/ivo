shader_type canvas_item;
render_mode unshaded;

uniform float amount = 0.035;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float n = fract(sin(dot(UV, vec2(127.1, 311.7))) * 43758.5453);
	c.rgb += (n - 0.5) * amount * c.a;
	COLOR = c;
}
