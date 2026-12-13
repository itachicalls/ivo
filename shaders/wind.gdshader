shader_type canvas_item;
#include "res://shaders/orchard_air.gdshaderinc"

// One continuous painted stem between two fixed knots. The painting has
// its own curl; carry its width around the bend without shearing the leaves.
uniform vec2 span = vec2(80.0, 500.0);
uniform vec2 crop = vec2(0.0, 1.0);
uniform vec2 bend = vec2(0.0);
uniform float ribbon_end = 1.0;

void vertex() {
	float u = min(UV.y / ribbon_end, 1.0);
	float pin = 4.0 * u * (1.0 - u);
	float phase = MODEL_MATRIX[3].x * 0.003;
	float air = orchard_air(TIME, phase, u * 0.7) + 0.3 * sin(TIME * 1.87 - phase * 2.3 - u * 3.0);
	float flex = bend.x + bend.y * (2.0 * u - 1.0) + air * (crop.x > crop.y ? 0.013 : 0.005);
	float slope = 4.0 * (1.0 - 2.0 * u) * flex + 2.0 * bend.y * pin;
	// Where the ribbon meets the wax, leave the relief rigid.
	if (ribbon_end < 1.0) {
		slope *= 1.0 - smoothstep(0.65, 1.0, u);
	}
	vec2 across = normalize(vec2(1.0, -slope));
	VERTEX = vec2(pin * flex * ribbon_end, UV.y - 0.5) * span.y + across * ((UV.x - 0.5) * span.x);
	UV.y = mix(crop.x, crop.y, UV.y);
}
