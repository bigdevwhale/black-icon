shader_type canvas_item;
render_mode unshaded;

uniform sampler2D grain_tex : repeat_enable;
uniform vec2 extent = vec2(1280.0, 720.0);
uniform float candle_power : hint_range(0.0, 1.4) = 0.85;
uniform float iznanka_mix : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;
uniform float bg_alpha : hint_range(0.0, 1.0) = 0.78;
uniform float flame_lean : hint_range(-1.0, 1.0) = 0.0;
uniform float flicker = 1.0; // slow breathing shared with the candle flames
uniform float zoom = 1.0; // slow push-in on story illustrations
uniform float veil : hint_range(0.0, 1.0) = 1.0; // fade from black
uniform vec2 flame_origin = vec2(0.08, 0.62);

vec2 smooth_grid(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return (floor(p) + f + 0.5) / 256.0;
}

void fragment() {
	vec2 uv = UV;
	vec4 scene = texture(TEXTURE, (uv - vec2(0.3, 0.5)) / zoom + vec2(0.3, 0.5));
	vec2 center_anchor = vec2(0.5 + flame_lean * 0.035, 0.43);
	vec2 aspect_p = (uv - center_anchor) * extent / min(extent.x, extent.y);

	float grain = texture(grain_tex, uv * extent / 256.0).r;
	vec2 drift = aspect_p * vec2(3.2, 4.8) + vec2(time_sec * 0.025, -time_sec * 0.04);
	float fog = texture(grain_tex, smooth_grid(drift)).r * 0.6
		+ texture(grain_tex, smooth_grid(drift * 2.6)).r * 0.4;
	float mist = smoothstep(0.66, 0.96, fog);

	vec3 base_dark = mix(vec3(0.055, 0.042, 0.034), vec3(0.095, 0.032, 0.046), iznanka_mix);
	vec3 col = mix(base_dark, scene.rgb * mix(0.82, 0.76, iznanka_mix), bg_alpha);

	float dist = length(aspect_p * vec2(0.82, 1.08));
	float cone = exp(-dist * mix(2.8, 1.32, clamp(candle_power, 0.0, 1.0))) * candle_power * flicker;

	// Local tabletop beeswax glow radiating from the physical candle position
	vec2 c_delta = (uv - (flame_origin + vec2(flame_lean * 0.015, 0.0))) * extent / min(extent.x, extent.y);
	float table_glow = exp(-length(c_delta) * 3.4) * clamp(candle_power, 0.0, 1.2) * (0.45 * flicker);

	vec3 flame_hue = mix(vec3(0.35, 0.21, 0.08), vec3(0.27, 0.08, 0.10), iznanka_mix);
	col += flame_hue * (cone + table_glow);
	col += mix(vec3(0.05, 0.07, 0.09), vec3(0.11, 0.03, 0.05), iznanka_mix) * mist * 0.35;

	// Deep wooden vignette around screen edges
	vec2 edge = min(uv, 1.0 - uv);
	float vig = smoothstep(0.0, 0.22, min(edge.x * 1.3, edge.y));
	col *= (0.38 + 0.62 * vig);
	col += (grain - 0.80) * 0.055;

	COLOR = vec4(clamp(col, 0.0, 1.0) * veil, 1.0);
}
