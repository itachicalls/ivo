shader_type canvas_item;
render_mode unshaded;

// A door closes on the old wick and opens on the same wick in the new room.
// No copy of the screen or second room is needed.
uniform vec2 wick = vec2(0.5);
uniform float closed : hint_range(0.0, 1.0) = 0.0;
uniform float shade : hint_range(0.0, 1.0) = 0.0;
uniform vec4 night : source_color = vec4(0.078, 0.047, 0.133, 1.0);
uniform vec4 rim : source_color = vec4(0.9, 0.64, 0.45, 1.0);

void fragment() {
	vec2 ratio = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 edge = max(wick, vec2(1.0) - wick);
	float d = length((UV - wick) * ratio) / length(edge * ratio);
	float opening = mix(1.35, -0.35, closed);
	float ink = smoothstep(opening - 0.34, opening + 0.34, d);
	float corners = smoothstep(0.21, 0.69, length((UV - 0.5) * vec2(1.05, 1.2)));
	// Only the moving penumbra picks up the local colour. At the cut
	// both rooms are identical night; the story vignette is unaffected.
	float penumbra = ink * (1.0 - ink);
	COLOR = vec4(mix(night.rgb, rim.rgb, penumbra * 0.46), max(ink, corners * shade));
}
