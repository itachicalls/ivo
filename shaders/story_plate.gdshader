shader_type canvas_item;
render_mode unshaded;

// Reframe the painted master in its own coordinates. Keep both figures in
// portrait rather than cropping away the one at the edge of the painting.
uniform vec2 focus = vec2(0.5);
uniform float lens = 1.0;
uniform vec2 source = vec2(0.5);
uniform float light = 0.0;
uniform float morning = 0.0;
varying vec4 ink;

void vertex() {
	ink = COLOR;
}

void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float art = TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
	float frame = clamp(aspect, art * 0.8, art * 1.24);
	vec2 film = (UV - 0.5) * vec2(max(1.0, aspect / frame), max(1.0, frame / aspect));
	vec2 span = min(vec2(1.0), vec2(frame / art, art / frame)) / lens;
	vec2 center = clamp(focus, span * 0.5, 1.0 - span * 0.5);
	vec2 uv = center + film * span;
	vec3 oil = texture(TEXTURE, uv).rgb;
	vec2 gap = (uv - source) * vec2(art, 1.0);
	float spill = 1.0 - smoothstep(0.015, 0.33, length(gap));
	oil *= 1.0 + spill * light * vec3(1.0, 0.84, 0.51);
	// The lamps on the left go out from the horizon towards the viewer.
	float lamps = smoothstep(0.13, 0.48, oil.r - oil.b) * (1.0 - smoothstep(0.36, 0.51, uv.x));
	oil *= 1.0 - lamps * 0.68 * smoothstep(0.55, 0.7, morning + uv.x);
	float matte = 1.0 - smoothstep(0.495, 0.501, max(abs(film.x), abs(film.y)));
	COLOR = vec4(oil, matte) * ink;
}
