shader_type canvas_item;
render_mode unshaded;

// The drowned water: one painting laid end to end (mirrored, so it never shows a seam),
// its light shafts leaning slowly, and a line of glints where the surface is.
uniform float tiles = 1.0;
uniform float glow = 1.0;

void fragment() {
	float along = UV.x * tiles;
	float mirror = mod(floor(along), 2.0);
	float u = fract(along);
	u = mix(u, 1.0 - u, mirror);
	u += sin(TIME * 0.7 + UV.y * 14.0) * 0.006 * UV.y;
	float v = UV.y + sin(TIME * 1.3 + along * 22.0) * 0.004;
	vec4 c = texture(TEXTURE, clamp(vec2(u, v), vec2(0.002), vec2(0.998)));
	float line = smoothstep(0.05, 0.0, UV.y);
	float glint = pow(sin(along * 60.0 + TIME * 1.6) * 0.5 + 0.5, 6.0);
	c.rgb += vec3(0.5, 0.95, 0.85) * glint * line * 0.6 * c.a;
	c.rgb *= glow;
	COLOR = c * COLOR;
}
