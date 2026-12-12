shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform vec3 wall_color : source_color = vec3(0.28, 0.30, 0.35);
global uniform vec3 player_pos;
uniform float cutout_radius : hint_range(2.0, 50.0) = 14.0;
uniform float cutout_softness : hint_range(1.0, 25.0) = 6.0;
uniform float dither_pixel_size : hint_range(1.0, 12.0) = 4.0;   // Chunky retro dither block size!
uniform float center_dither_opacity : hint_range(0.0, 0.5) = 0.22; // 0.0 = empty hole, 0.22 = visible dither mesh!
uniform float player_height_offset : hint_range(0.0, 10.0) = 1.5;

float bayer4x4(vec2 coord) {
	int x = int(mod(coord.x, 4.0));
	int y = int(mod(coord.y, 4.0));
	int index = y * 4 + x;
	float m[16] = float[16](
		0.0/16.0,  8.0/16.0,  2.0/16.0, 10.0/16.0,
		12.0/16.0, 4.0/16.0, 14.0/16.0, 6.0/16.0,
		3.0/16.0, 11.0/16.0,  1.0/16.0,  9.0/16.0,
		15.0/16.0, 7.0/16.0, 13.0/16.0,  5.0/16.0
	);
	return m[index];
}

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 wall_view = (VIEW_MATRIX * vec4(v_world_pos, 1.0)).xyz;
	vec3 player_view = (VIEW_MATRIX * vec4(player_pos + vec3(0.0, player_height_offset, 0.0), 1.0)).xyz;

	if (-wall_view.z < -player_view.z) {
		float xy_dist = length(wall_view.xy - player_view.xy);
		float fade = smoothstep(cutout_radius - cutout_softness, cutout_radius + cutout_softness, xy_dist);
		float visibility = mix(center_dither_opacity, 1.0, fade);

		// Divide FRAGCOORD.xy by dither_pixel_size so the dither pattern is bold & chunky!
		vec2 dither_coord = floor(FRAGCOORD.xy / dither_pixel_size);
		if (visibility <= bayer4x4(dither_coord)) {
			discard;
		}
	}

	ALBEDO = wall_color;
	ROUGHNESS = 0.9;
}
