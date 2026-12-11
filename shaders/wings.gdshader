shader_type canvas_item;

// One painting of a creature seen from the front with its wings spread. The body stays;
// each wing swings about the body like a door, so the painting beats its wings.
uniform float flap = 0.0;      // -1 .. 1, positive lifts the wings
uniform float reach = 0.6;     // how far a wing swings at flap = 1, in radians
uniform float aspect = 1.0;    // texture width / texture height
uniform float body = 0.12;     // width of the part that does not bend, in UV
uniform float flash = 0.0;
uniform vec3 ember = vec3(0.0);

void fragment() {
	float side = UV.x - 0.5;
	float ang = flap * reach;
	float c = max(cos(ang), 0.35);
	float d = max(abs(side) - body * 0.5, 0.0);
	float su = sign(side) * (min(abs(side), body * 0.5) + d / c);
	float lift = d / c * sin(ang) * aspect;
	vec2 uv = vec2(0.5 + su, UV.y + lift);
	vec4 col = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		col.a = 0.0;
	}
	col.rgb += ember * col.a;
	col.rgb = mix(col.rgb, vec3(2.6, 2.3, 2.0), flash * 0.8);
	COLOR = col * COLOR;
}
