shader_type canvas_item;

// A painting whose lower part trails: tentacles under a bell, a ribbon, a hem.
uniform float from = 0.45;      // the trailing part starts below this
uniform float strength = 0.035;
uniform float speed = 1.6;
uniform float swing = 0.0;      // a push from outside (it has been struck)
uniform float flash = 0.0;
uniform vec3 ember = vec3(0.0);

void fragment() {
	float k = smoothstep(from, 1.0, UV.y);
	float wave = sin(TIME * speed + UV.y * 9.0) * strength + swing * 0.08;
	vec2 uv = vec2(UV.x + wave * k * k, UV.y);
	vec4 c = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0) {
		c.a = 0.0;
	}
	c.rgb += ember * c.a;
	c.rgb = mix(c.rgb, vec3(2.6, 2.3, 2.0), flash * 0.8);
	COLOR = c * COLOR;
}
