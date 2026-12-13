// A breeze crosses the grove at ~257 world units/s. Each gust gives
// a short push and a damped return. Evaluate only on the mesh vertices.
float orchard_air(float clock, float place, float lag) {
	float age = mod(clock - place * 1.3 - lag, 7.5);
	float gust = sin(age * 4.8) * exp(-age * 1.2) * smoothstep(0.0, 0.18, age);
	return 0.78 * sin(clock * 0.77 - place - lag) + 0.85 * gust;
}
