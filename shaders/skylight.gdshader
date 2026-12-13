shader_type canvas_item;
render_mode unshaded, blend_add;

// A soft fan cut through the room's own painted mist. The narrow end
// belongs to a window or opening; the sides follow the slope of the fan.
uniform float lean;
uniform float phase;
uniform float throat = 0.38;
varying vec4 tint;

void vertex() {
	VERTEX.x += (UV.y - 0.5) * lean;
	tint = COLOR;
}

void fragment() {
	float s = (UV.x - 0.5) / mix(throat, 1.0, UV.y);
	float clock = TIME * 0.29 + phase;
	float bank = texture(TEXTURE, vec2(0.5 + s * 0.68 + 0.05 * sin(clock), 0.3 + UV.y * 0.4)).a;
	float light = 1.0 - smoothstep(0.03, 0.50, abs(s));
	float rays = 0.68 + 0.22 * sin(s * 31.0 + 0.56 * sin(clock)) + 0.1 * sin(s * 71.0 - clock);
	float fall = smoothstep(0.0, 0.22, UV.y) * (1.0 - smoothstep(0.52, 1.0, UV.y));
	COLOR = vec4(tint.rgb, tint.a * light * fall * rays * (0.48 + bank));
}
