shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, ambient_light_disabled;
stencil_mode read, compare_not_equal, 1;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_nearest;
uniform sampler2D DEPTH_TEXTURE : hint_depth_texture, filter_nearest;

uniform float world_char_size : hint_range(0.03, 0.35) = 0.09;
uniform float min_char_scale : hint_range(0.4, 1.0) = 0.78;
uniform float max_char_scale : hint_range(0.6, 1.15) = 0.98;
uniform float brightness_boost : hint_range(0.5, 4.0) = 1.6;
uniform float bg_dim : hint_range(0.0, 0.3) = 0.0;
uniform float floor_height_cutoff : hint_range(-10.0, 10.0) = 0.02;
uniform vec3 bg_color : source_color = vec3(0.03, 0.06, 0.14); // Deep midnight blue background

float brightness_glyph(int level, vec2 uv) {
	vec2 p = floor(clamp(uv, 0.0, 0.999) * vec2(5.0, 7.0));
	int x = int(p.x);
	int y = int(p.y);

	if (level <= 0) { // ':'
		return (x == 2 && (y == 2 || y == 5)) ? 1.0 : 0.0;
	} else if (level == 1) { // '-'
		return (y == 3 && x >= 1 && x <= 3) ? 1.0 : 0.0;
	} else if (level == 2) { // '+'
		return ((x == 2 && y >= 1 && y <= 5) || (y == 3 && x >= 1 && x <= 3)) ? 1.0 : 0.0;
	} else if (level == 3) { // 'o'
		return (((x == 1 || x == 3) && y >= 2 && y <= 4) || ((y == 1 || y == 5) && x == 2)) ? 1.0 : 0.0;
	} else if (level == 4) { // '*'
		return ((x == 2 && y >= 1 && y <= 5) || (y == 3 && x >= 0 && x <= 4) || ((x == 1 || x == 3) && (y == 2 || y == 4))) ? 1.0 : 0.0;
	} else if (level == 5) { // '%'
		bool dots = (x <= 1 && y <= 1) || (x >= 3 && y >= 5);
		bool slash = (x + y == 5) || (x + y == 6);
		return (dots || slash) ? 1.0 : 0.0;
	} else if (level == 6) { // '#'
		return (x == 1 || x == 3 || y == 2 || y == 4) ? 1.0 : 0.0;
	} else { // '@'
		bool outer = ((x == 0 || x == 4) && y >= 1 && y <= 5) || ((y == 0 || y == 6) && x >= 1 && x <= 3);
		bool inner = (x >= 2 && x <= 3 && y >= 2 && y <= 4);
		return (outer || inner) ? 1.0 : 0.0;
	}
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

void fragment() {
	vec3 scene_col = clamp(texture(SCREEN_TEXTURE, SCREEN_UV).rgb, vec3(0.0), vec3(1.0));
	float depth = texture(DEPTH_TEXTURE, SCREEN_UV).r;

	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
	vec4 view_pos = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view_pos.xyz /= view_pos.w;
	vec3 world_pos = (INV_VIEW_MATRIX * vec4(view_pos.xyz, 1.0)).xyz;

	if (world_pos.y <= floor_height_cutoff) {
		ALBEDO = scene_col;
	} else {
		// Reconstruct 3D surface normal from depth derivatives to pick the cleanest un-stretched projection plane!
				// Smooth depth derivatives slightly across the cell so top faces don't flicker between planes
		vec3 surf_normal = normalize(cross(dFdx(world_pos), dFdy(world_pos)));
		vec3 abs_n = abs(surf_normal);

		vec2 planar_pos;
		if (abs_n.y > 0.45) {
			// Top/bottom surfaces -> cleanly locked to XZ!
			planar_pos = vec2(world_pos.x, world_pos.z);
		} else if (abs_n.z >= abs_n.x) {
			planar_pos = vec2(world_pos.x, -world_pos.y);
		} else {
			planar_pos = vec2(world_pos.z, -world_pos.y);
		}

		vec2 world_grid = planar_pos / vec2(world_char_size * 0.72, world_char_size);
		vec2 cell_id = floor(world_grid);
		vec2 local_uv = fract(world_grid);

		float cell_hash = fract(sin(dot(cell_id, vec2(127.1, 311.7))) * 43758.5453);

		float max_rgb = max(scene_col.r, max(scene_col.g, scene_col.b));
		float linear_luma = clamp(mix(dot(scene_col, vec3(0.299, 0.587, 0.114)), max_rgb, 0.6) * brightness_boost, 0.0, 1.0);
		float raw_luma = pow(linear_luma, 0.45);

		float final_luma = clamp(raw_luma + (cell_hash - 0.5) * 0.18, 0.0, 1.0);
		int glyph_level = int(floor(final_luma * 7.99));

		float char_scale = mix(min_char_scale, max_char_scale, raw_luma);
		vec2 padded_uv = (local_uv - 0.5) / (0.85 * char_scale) + 0.5;
		bool inside = all(greaterThanEqual(padded_uv, vec2(0.0))) && all(lessThanEqual(padded_uv, vec2(1.0)));

	if (inside && brightness_glyph(glyph_level, padded_uv) > 0.5) {
			vec3 boosted_ink = scene_col / max(max_rgb, 0.15);
			vec3 glyph_col = mix(scene_col * 1.8, boosted_ink * 0.95, 0.55);
			ALBEDO = max(glyph_col, bg_color);
	} else {
			ALBEDO = max(scene_col * bg_dim, bg_color);
		}
	}
	ALPHA = 1.0;
}