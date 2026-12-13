shader_type canvas_item;

// The painted book cover overlaps the uninterrupted brick bank here.
// Feather only that overlap, never the outside lip or the gap.
void fragment() {
	COLOR.a *= smoothstep(0.0, 0.13, UV.x);
}
