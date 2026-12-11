shader_type canvas_item;

uniform float flash = 0.0;
uniform vec3 ember = vec3(0.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.rgb += ember * c.a;
	c.rgb = mix(c.rgb, vec3(2.6, 2.3, 2.0), flash * 0.8);
	COLOR = c * COLOR;
}
