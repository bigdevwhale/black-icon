shader_type canvas_item;
// Straight colour + alpha goes into a transparent viewport, so nothing may be blended here.
render_mode unshaded, blend_disabled;

// Four neighbouring candle flames, each with its own life; the game draws them as sprites.
uniform float time_sec = 0.0;
uniform float lean : hint_range(-1.0, 1.0) = 0.0;
uniform float iznanka_mix : hint_range(0.0, 1.0) = 0.0;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }

float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)) * 2.0 - 1.0;
}

void fragment() {
	float cell = floor(UV.x * 4.0);
	float seed = cell * 37.0;
	float x = fract(UV.x * 4.0) * 2.0 - 1.0;
	// 0 at the wick, 1 at the tip; the flame slowly stretches and settles
	float y = (0.92 - UV.y) / 0.78 / (1.0 + 0.09 * noise(time_sec * 1.4 + seed) + 0.02 * noise(time_sec * 4.0 + seed));

	// Air bends the flame: nothing at the wick, most at the tip, and the wave climbs upwards
	float up = clamp(y, 0.0, 1.2);
	x -= lean * 0.95 * up * up;
	x -= (0.30 * noise(time_sec * 1.7 - up * 1.1 + seed) + 0.09 * noise(time_sec * 4.2 - up * 2.6 + seed + 9.0)) * pow(up, 1.6);

	float inside = clamp(y, 0.0, 1.0);
	float w = 0.30 * pow(inside, 0.42) * pow(1.0 - inside, 0.78) / 0.46;
	float edge = w - abs(x);
	float shape = smoothstep(0.0, 0.07 + 0.05 * inside, edge) * step(0.0, y) * step(y, 1.0);
	float d = abs(x) / max(w, 0.001);

	float heat = (1.0 - d * d) * smoothstep(0.04, 0.34, y) * (1.0 - 0.45 * smoothstep(0.6, 1.0, y));
	vec3 rim_col = mix(vec3(0.98, 0.42, 0.08), vec3(0.80, 0.07, 0.16), iznanka_mix * 0.8);
	vec3 mid_col = mix(vec3(1.0, 0.74, 0.27), vec3(1.0, 0.36, 0.34), iznanka_mix * 0.8);
	vec3 hot_col = mix(vec3(1.0, 0.96, 0.80), vec3(1.0, 0.84, 0.78), iznanka_mix * 0.8);
	vec3 col = mix(rim_col, mid_col, smoothstep(0.0, 0.42, heat));
	col = mix(col, hot_col, smoothstep(0.38, 0.86, heat));

	// Thin blue skirt and the darker, see-through zone around the wick
	float low = 1.0 - smoothstep(0.03, 0.24, y);
	col = mix(col, vec3(0.24, 0.38, 0.85), low * smoothstep(0.25, 0.95, d) * 0.75);
	float a = shape * mix(1.0, 0.42 + 0.35 * d, low);

	COLOR = vec4(col, a);
}
