shader_type canvas_item;
render_mode unshaded;

// The drowned water: one painting laid end to end (mirrored, so it never shows a seam),
// its light shafts leaning slowly, and a line of glints where the surface is.
uniform float tiles = 1.0;
uniform float glow = 1.0;
global uniform vec4 wick;
global uniform vec3 wick_rgb;
varying vec2 world;
varying float surface;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	surface = MODEL_MATRIX[3].y;
}

void fragment() {
	float along = UV.x * tiles;
	float mirror = mod(floor(along), 2.0);
	float u = fract(along);
	u = mix(u, 1.0 - u, mirror);
	u += sin(TIME * 0.7 + UV.y * 14.0) * 0.006 * UV.y;
	float v = UV.y + sin(TIME * 1.3 + along * 22.0) * 0.004;
	vec4 c = texture(TEXTURE, clamp(vec2(u, v), vec2(0.002), vec2(0.998)));
	float line = 1.0 - smoothstep(0.0, 0.05, UV.y);
	float glint = pow(sin(along * 60.0 + TIME * 1.6) * 0.5 + 0.5, 6.0);
	c.rgb += vec3(0.5, 0.95, 0.85) * glint * line * 0.6 * c.a;
	c.rgb *= glow;
	COLOR = c * COLOR;
	// Only the back pass catches the wick. Break the reflection into
	// horizontal flecks; a reflection never draws a new walkable surface.
	if (glow == 1.0) {
		float depth = world.y - surface;
		float wave = sin(depth * 0.37 + TIME * 2.1) + sin(depth * 0.19 - TIME * 1.7);
		float height = abs(surface - wick.y);
		float distance_x = abs(world.x - wick.x + wave * (5.0 + depth * 0.09));
		float envelope = 1.0 - smoothstep(0.0, wick.z, length(vec2(distance_x * 1.6, height + depth)));
		float spec = 1.0 - smoothstep(0.0, 50.0 + depth * 0.48, distance_x);
		COLOR.rgb += wick_rgb * wick.w * envelope * (0.09 + spec * (0.54 + wave * 0.23));
	}
}
