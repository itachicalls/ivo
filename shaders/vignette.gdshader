shader_type canvas_item;
render_mode unshaded;

uniform float strength = 0.45;
uniform vec4 dusk : source_color = vec4(0.08, 0.03, 0.08, 1.0);

void fragment() {
	vec2 p = UV - vec2(0.5);
	float v = smoothstep(0.35, 0.82, length(p * vec2(1.15, 1.35)));
	COLOR = vec4(dusk.rgb, v * strength);
}
