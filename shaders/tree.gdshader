shader_type canvas_item;

uniform float strength = 0.012;
uniform float glow = 0.0;
// Ground mist climbs the trunk, so whoever walks in front stays readable.
uniform vec3 mist : source_color = vec3(0.47, 0.4, 0.62);
uniform float mist_amount = 0.8;

void vertex() {
	vec2 world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	float crown = 1.0 - UV.y;
	VERTEX.x += sin(TIME * 0.9 + world.x * 0.004) * strength * 60.0 * crown;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	float fruit = smoothstep(0.42, 0.8, lum) * smoothstep(0.18, 0.5, sat);
	float beat = 0.75 + 0.25 * sin(TIME * 1.7 + UV.x * 9.0);
	c.rgb += c.rgb * fruit * glow * beat * 2.2;
	float low = smoothstep(0.42, 0.96, UV.y);
	c.rgb = mix(c.rgb, mist, pow(low, 1.5) * mist_amount * (1.0 - fruit));
	COLOR = c * COLOR;
}
