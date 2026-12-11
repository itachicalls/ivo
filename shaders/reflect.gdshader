shader_type canvas_item;
render_mode unshaded;

// A thing's reflection lying on water. The sprite is drawn upside down, so UV.y = 1 is
// the water line and UV.y = 0 is the deepest part. Held light stills it and turns it to gold.
uniform float held = 0.0;
uniform float flicker = 0.0;
uniform float charge = 0.0;

void fragment() {
	float depth = 1.0 - UV.y;
	float ripple = (1.0 - held) * (0.008 + depth * 0.04);
	vec2 uv = UV + vec2(sin(TIME * 2.2 + UV.y * 38.0) * ripple, 0.0);
	vec4 c = texture(TEXTURE, uv);
	vec3 drowned = c.rgb * vec3(0.5, 0.95, 0.9) * 0.8;
	vec3 woken = c.rgb * vec3(1.9, 1.5, 0.9) + vec3(0.25, 0.16, 0.04);
	c.rgb = mix(drowned, woken, max(held, charge * 0.6));
	float q = clamp(depth / 0.82, 0.0, 1.0);
	float rest = 0.66 * (1.0 - q) * (1.0 - q * 0.3);
	float solid = 1.0 - smoothstep(0.38, 0.9, depth);
	float fade = mix(rest, solid, held);
	fade *= 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 34.0)) * 0.75;
	c.a *= fade;
	COLOR = c * COLOR;
}
