shader_type canvas_item;

uniform vec3 ember = vec3(0.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.rgb += ember * c.a;
	// The lower quills run off the edge of the painted master. Cut three
	// unequal tips along their grain, clear of the talons and the perch.
	if (UV.y > 0.84 && UV.x < 0.32) {
		float shaft = UV.x - (1.0 - UV.y) * 0.45;
		float edge = max(0.974 - abs(shaft - 0.047) * 3.1,
		                 0.997 - abs(shaft - 0.112) * 2.5);
		edge = max(edge, 0.948 - abs(shaft - 0.176) * 2.2);
		c.a *= 1.0 - smoothstep(edge - 0.005, edge, UV.y);
	}
	COLOR = c * COLOR;
}
