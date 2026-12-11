shader_type canvas_item;

uniform float cut = 0.42;
uniform float keep_tail = 0.0;
uniform float flash = 0.0;
uniform vec3 ember = vec3(0.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float tail = step(UV.x, cut);
	float show = mix(1.0 - tail, tail, keep_tail);
	c.a *= show;
	c.rgb += ember * c.a;
	c.rgb = mix(c.rgb, vec3(2.6, 2.3, 2.0), flash * 0.8);
	COLOR = c * COLOR;
}
