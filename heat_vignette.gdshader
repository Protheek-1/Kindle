shader_type canvas_item;

uniform float heat_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float warm_alpha : hint_range(0.0, 1.0) = 0.0;
uniform float cold_alpha : hint_range(0.0, 1.0) = 0.0;
uniform float pixel_scale : hint_range(1.0, 16.0, 0.5) = 4.0;

float bayer4x4(vec2 coord) {
	int x = int(mod(coord.x, 4.0));
	int y = int(mod(coord.y, 4.0));
	int index = y * 4 + x;
	float m[16] = float[16](
		0.0/16.0,  8.0/16.0,  2.0/16.0, 10.0/16.0,
		12.0/16.0, 4.0/16.0, 14.0/16.0,  6.0/16.0,
		3.0/16.0, 11.0/16.0,  1.0/16.0,  9.0/16.0,
		15.0/16.0, 7.0/16.0, 13.0/16.0,  5.0/16.0
	);
	return m[index];
}

void fragment() {
	vec2 centered = (UV - 0.5) * 2.0;
	vec2 edge_dist = abs(centered);
	float border = max(edge_dist.x, edge_dist.y);
	float corner = length(centered) * 0.72;
	float vignette = mix(border, corner, 0.45);

	// Warm campfire glow along the outer borders
	float tight_edge = smoothstep(0.76, 1.02, vignette);
	float warm_pulse = 0.88 + sin(TIME * 3.5) * 0.12;
	float warm_strength = tight_edge * warm_alpha * 0.62 * warm_pulse;
	vec3 warm_col = vec3(0.95, 0.45, 0.12);

	// Cold frost (< 30%): dim light blue (30%) -> bright pulsing ice (<= 10%) -> uniform full-screen freeze at 0%
	float cold_t = clamp((0.30 - heat_ratio) / 0.20, 0.0, 1.0);
	float freeze_t = clamp((0.05 - heat_ratio) / 0.05, 0.0, 1.0);

	float edge_mask = smoothstep(mix(0.84, 0.72, cold_t), 1.12, vignette);
	float cold_reach = mix(edge_mask, 1.0, freeze_t);

	float critical_t = clamp((0.12 - heat_ratio) / 0.04, 0.0, 1.0);
	float cold_pulse = mix(1.0, 0.65 + sin(TIME * 7.5) * 0.35, critical_t * (1.0 - freeze_t));

	vec3 dim_blue = vec3(0.28, 0.55, 0.85);
	vec3 bright_ice = vec3(0.55, 0.85, 0.98);
	vec3 frozen_white = vec3(0.78, 0.95, 1.0);
	vec3 cold_col = mix(mix(dim_blue, bright_ice, cold_t), frozen_white, freeze_t);

	float cold_strength = cold_reach * cold_alpha * mix(mix(0.20, 0.52, cold_t), 1.0, freeze_t) * cold_pulse;

	float total_strength = max(warm_strength, cold_strength);
	vec3 final_color = (warm_strength >= cold_strength) ? warm_col : cold_col;

	float dither = bayer4x4(floor(FRAGCOORD.xy / pixel_scale));
	float dither_mask = smoothstep(dither - 0.15, dither + 0.15, total_strength);

	COLOR = vec4(final_color, total_strength * mix(1.0, dither_mask, 0.35));
}
