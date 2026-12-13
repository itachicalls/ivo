shader_type canvas_item;

// In enemy_plate.gd Cut order. Weight fields are in the original plate's UVs.
// Move vertices instead of sampling shifted UVs: wing tips can leave the plate
// and the join between the spine and tail never opens up.
uniform int cut = 0;
uniform vec4 upper;
uniform vec4 lower;
uniform vec4 hand = vec4(0.5, 0.55, 0.2, 0.2);
uniform float flash = 0.0;
uniform vec3 ember = vec3(0.0);

float pad(vec2 p, vec2 center, vec2 radii) {
	vec2 d = (p - center) / radii;
	return 1.0 - smoothstep(0.12, 1.0, dot(d, d));
}

void vertex() {
	float x = UV.x;
	float y = UV.y;
	vec2 a = upper.xy, b = upper.zw, c = lower.xy, d = lower.zw;
	vec2 shift = vec2(0.0);
	if (cut <= 2) {
		// Head, wick/brush, diagonal pairs of paws. Keep the ink drips
		// attached to the chin rather than the forward foot.
		float end = cut == 2 ? 0.80 : 0.97;
		float legs = smoothstep(end - 0.36, end - 0.02, y);
		float chin = smoothstep(cut == 2 ? 0.69 : 0.79, 0.91, x);
		float muzzle = smoothstep(0.56, 0.83, x) * (1.0 - legs);
		if (cut != 0) {
			muzzle += chin * legs;
			legs *= 1.0 - chin;
		}
		float tail = 1.0 - smoothstep(0.02, cut == 2 ? 0.25 : 0.36, x);
		float pair = cut == 2 ? smoothstep(0.21, 0.33, x) - smoothstep(0.56, 0.66, x)
			: smoothstep(0.36, 0.48, x) - smoothstep(0.71, 0.85, x);
		shift = a * muzzle + b * tail + mix(c, d, pair) * legs * (1.0 - tail);
	} else if (cut == 3) {
		float feet = smoothstep(0.64, 0.92, y);
		float tripod = 0.5 + 0.5 * cos((x - 0.06) * 20.0);
		shift = a * smoothstep(0.58, 0.92, x) * (1.0 - feet)
			+ b * pad(UV, vec2(0.32, 0.20), vec2(0.5, 0.52))
			+ mix(c, d, tripod) * feet;
	} else if (cut == 4) {
		// S-neck bends at the throat; the long primary feathers don't step.
		float neck = 1.0 - smoothstep(0.14, 0.48, y);
		float feet = smoothstep(0.55, 0.96, y) * smoothstep(0.13, 0.28, x);
		shift = a * neck + b * pad(UV, vec2(0.42, 0.27), vec2(0.32, 0.25))
			+ mix(c, d, smoothstep(0.29, 0.39, x)) * feet;
	} else if (cut == 5) {
		// High wing, hanging bell, mask and hooked forelegs.
		shift = a * (1.0 - smoothstep(0.03, 0.51, y))
			+ b * (1.0 - smoothstep(0.08, 0.50, x)) * smoothstep(0.4, 0.75, y)
			+ c * pad(UV, vec2(0.87, 0.5), vec2(0.40, 0.26))
			+ d * smoothstep(0.57, 0.82, x) * smoothstep(0.56, 0.87, y);
	} else if (cut == 6) {
		// Wing root stays fixed. Each downstroke travels to the tips last.
		float side = sign(x - 0.5);
		float span = max(0.0, abs(VERTEX.x) - b.x);
		float tip = smoothstep(0.09, 0.50, abs(x - 0.5));
		float angle = clamp(a.x + side * a.y + b.y * tip, -1.24, 1.24);
		shift = vec2(side * span * (cos(angle) - 1.0), -span * sin(angle));
		shift += c * smoothstep(0.47, 0.91, y) * (1.0 - tip);
	} else if (cut == 7) {
		// Pin the lectern while its reader bows (negative hand radius).
		float hem = smoothstep(0.54, 0.88, y);
		shift = a * (1.0 - smoothstep(0.19, 0.52, y))
			+ b * pad(UV, hand.xy, abs(hand.zw))
			+ mix(c, d, smoothstep(0.43, 0.54, x)) * hem;
		if (hand.z < 0.0) {
			shift *= 1.0 - (1.0 - smoothstep(0.26, 0.42, x)) * smoothstep(0.20, 0.34, y);
		}
	} else if (cut == 8) {
		shift = a * smoothstep(0.45, 0.85, x) * (1.0 - smoothstep(0.32, 0.59, y))
			+ b * (1.0 - smoothstep(0.02, 0.48, x))
			+ c * pad(UV, vec2(0.55, 0.49), vec2(0.21, 0.30))
			+ d * pad(UV, vec2(0.25, 0.38), vec2(0.33, 0.41));
	} else {
		float pulp = pad(UV, vec2(0.50, 0.57), vec2(0.53, 0.36));
		shift = a * (1.0 - smoothstep(0.04, 0.48, y))
			+ b * (UV - vec2(0.5, 0.57)) * pulp
			+ mix(c, d, smoothstep(0.35, 0.65, x)) * smoothstep(0.72, 0.96, y);
	}
	VERTEX += shift;
}

void fragment() {
	// CanvasItem COLOR already contains the sampled painting and its tint.
	// Sampling it again squares the dark ink and erases the fine fur.
	vec4 c = COLOR;
	// Preserve the Chorister master plate's three trimmed quill tips.
	if (cut == 8 && UV.y > 0.84 && UV.x < 0.32) {
		float shaft = UV.x - (1.0 - UV.y) * 0.45;
		float edge = max(0.974 - abs(shaft - 0.047) * 3.1,
		                 0.997 - abs(shaft - 0.112) * 2.5);
		edge = max(edge, 0.948 - abs(shaft - 0.176) * 2.2);
		c.a *= 1.0 - smoothstep(edge - 0.005, edge, UV.y);
	}
	c.rgb += ember * (0.12 + c.rgb);
	c.rgb = mix(c.rgb, c.rgb * vec3(2.6, 2.3, 2.0) + vec3(0.12), clamp(flash, 0.0, 1.0) * 0.8);
	COLOR = c;
}
