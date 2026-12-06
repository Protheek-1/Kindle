shader_type spatial;
render_mode cull_disabled;

uniform vec3 bottom_colour : source_color = vec3(0.027, 0.114, 0.0);
uniform vec3 tip_colour : source_color = vec3(0.13, 0.42, 0.08);
uniform float wind_speed = 0.4;
uniform float wind_strength = 0.12;
uniform vec3 player_pos = vec3(0.0, 0.0, 0.0);
uniform float trample_radius = 1.25;
uniform float trample_strength = 0.55;

void vertex() {
	float tip_mask = 1.0 - UV.y;
	vec2 tuft_xz = INSTANCE_CUSTOM.xy;

	float wave = sin(tuft_xz.x * 0.8 + tuft_xz.y * 0.6 + TIME * wind_speed * 0.5);
	VERTEX.x += wave * wind_strength * tip_mask * 0.7;
	VERTEX.z += wave * (wind_strength * 0.3) * tip_mask;

	vec2 to_blade = tuft_xz - player_pos.xz;
	float dist = length(to_blade);
	float height_diff = abs(player_pos.y);

	if (dist < trample_radius && height_diff < 1.2) {
		float falloff = smoothstep(trample_radius, 0.2, dist);
		vec2 push_dir = dist > 0.001 ? normalize(to_blade) : vec2(1.0, 0.0);

		vec3 trample_world = vec3(
			push_dir.x * trample_strength * falloff,
			-0.35 * falloff,
			push_dir.y * trample_strength * falloff
		);
		VERTEX += (inverse(MODEL_MATRIX) * vec4(trample_world * tip_mask, 0.0)).xyz;
	}
}

void fragment() {
	float height_factor = 1.0 - UV.y;
	ALBEDO = mix(bottom_colour, tip_colour, height_factor);
	ROUGHNESS = 0.85;
}
