shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/orchard_air.gdshaderinc"

// A painted cutout seen through another interval of air. Feather the
// cut sides, but keep the shapes of the twigs and bars in silhouette.
uniform vec4 shadow : source_color = vec4(0.08, 0.04, 0.14, 1.0);
uniform float detail = 0.12;
uniform float foot = 0.0;
uniform float extent = 1.0;
uniform vec2 sides = vec2(0.0, 1.0);
uniform float flutter = 0.0;
uniform float phase;
uniform bool hanging = false;
uniform bool foliage = false;

void vertex() {
	if (foliage) {
		VERTEX = (UV - 0.5) / TEXTURE_PIXEL_SIZE;
	}
	float tip = hanging ? UV.y : 1.0 - UV.y;
	if (hanging) {
		// Jumps expose the top cut of a bough. Keep its root above the
		// glass, translating the whole cutout out of the climbing path.
		mat4 view = CANVAS_MATRIX * MODEL_MATRIX;
		float top = (view * vec4(VERTEX.x, VERTEX.y - UV.y / TEXTURE_PIXEL_SIZE.y, 0.0, 1.0)).y;
		VERTEX.y -= max(0.0, top + 2.0) / max(0.001, view[1].y);
	}
	if (foliage) {
		// A broad sweep through the bough and a later, smaller recoil at
		// the tips. Keep phase local so parallax never drives the wind.
		float lag = tip * (0.62 + 0.4 * UV.x);
		float gust = orchard_air(TIME, phase, lag);
		float tail = sin(TIME * 1.87 - phase * 2.3 - lag * 2.2 - UV.x * 7.0);
		float lean = (gust * 0.78 + tail * 0.34 * tip) * flutter * tip * tip / TEXTURE_PIXEL_SIZE.x;
		VERTEX.x += lean * sign(MODEL_MATRIX[0].x);
		VERTEX.y += (hanging ? -1.0 : 1.0) * lean * lean * TEXTURE_PIXEL_SIZE.y;
	} else {
		VERTEX.x += sin(phase + TIME * 0.69) * flutter * tip / TEXTURE_PIXEL_SIZE.x;
	}
}

void fragment() {
	float fade = smoothstep(0.0, 0.135, min(UV.x - sides.x, sides.y - UV.x));
	fade *= 1.0 - foot * smoothstep(0.63, 1.0, UV.y / extent);
	COLOR.rgb = mix(shadow.rgb, COLOR.rgb, detail);
	COLOR.a *= shadow.a * fade;
}
