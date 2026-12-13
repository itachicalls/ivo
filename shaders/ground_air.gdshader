shader_type canvas_item;
render_mode unshaded;

global uniform vec4 wick;
global uniform vec3 wick_rgb;
varying vec2 world;
varying vec4 paint;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	paint = COLOR;
}

void fragment() {
	// A low bank of painted fog. Its upper edge curls in a slower current.
	vec2 drift = UV;
	drift.y += 0.036 * sin(world.x * 0.006 + TIME * 0.42) * sin(UV.y * 3.14159);
	vec4 cloud = texture(TEXTURE, drift);
	COLOR = cloud * paint;
	float d = length((world - wick.xy) * vec2(0.88, 1.24)) / wick.z;
	float scatter = (1.0 - smoothstep(0.05, 0.9, d)) * wick.w;
	COLOR.rgb += wick_rgb * scatter * (0.13 + 0.35 * cloud.r);
	COLOR.a = min(1.0, COLOR.a * (1.0 + scatter * 0.46));
}
