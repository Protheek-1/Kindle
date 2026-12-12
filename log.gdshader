shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_prepass_alpha;
stencil_mode write, compare_always, 1;

uniform vec3 bark_light : source_color = vec3(0.84, 0.80, 0.74); // Bright ASCII ink on lit side
uniform vec3 bark_mid : source_color = vec3(0.38, 0.36, 0.33);   // Midtone ink on shadow side
uniform vec3 bark_dark : source_color = vec3(0.04, 0.035, 0.03); // Translucent background tint
uniform float bg_opacity : hint_range(0.0, 1.0) = 0.25;          // 0.0 = transparent bg, 0.25 = translucent
uniform vec3 moss_tint : source_color = vec3(0.28, 0.54, 0.24);  // Subtle moss tint near ground

uniform float character_size : hint_range(0.05, 0.5) = 0.16;     // Size of ASCII characters on the log
uniform int density : hint_range(1, 6) = 3;                      // Overlapping organic layers
uniform float row_jitter : hint_range(0.0, 1.0) = 0.65;          // 0.0 = straight columns, 0.65+ = organic broken rows
uniform vec3 light_dir = vec3(0.6, 0.4, 0.7);                    // Scene light direction

// Crisp 5x7 traditional ASCII glyphs (@, #, %, &, Q, (, ))
float ascii_glyph(int kind, vec2 uv) {
	vec2 p = floor(clamp(uv, 0.0, 0.999) * vec2(5.0, 7.0));
	int x = int(p.x);
	int y = int(p.y);

	if (kind == 0) { // '@'
		bool outer = ((x == 0 || x == 4) && y >= 1 && y <= 5) || ((y == 0 || y == 6) && x >= 1 && x <= 3);
		bool inner = (x >= 2 && x <= 3 && y >= 2 && y <= 4);
		return (outer || inner) ? 1.0 : 0.0;
	} else if (kind == 1) { // '#'
		return (x == 1 || x == 3 || y == 2 || y == 4) ? 1.0 : 0.0;
	} else if (kind == 2) { // '%'
		bool dots = (x <= 1 && y <= 1) || (x >= 3 && y >= 5);
		bool slash = (x + y == 5) || (x + y == 6);
		return (dots || slash) ? 1.0 : 0.0;
	} else if (kind == 3) { // '&'
		bool top = ((y == 0 || y == 2) && x >= 1 && x <= 2) || (y == 1 && (x == 0 || x == 3));
		bool bot = ((y == 3 || y == 6) && x >= 1 && x <= 2) || ((y == 4 || y == 5) && (x == 0 || x == 3)) || (x == 4 && (y == 4 || y == 6));
		return (top || bot) ? 1.0 : 0.0;
	} else if (kind == 4) { // 'Q'
		bool box = ((x == 0 || x == 3) && y >= 1 && y <= 4) || ((y == 0 || y == 5) && x >= 1 && x <= 2);
		bool tail = (x == 2 && y == 4) || (x == 3 && y == 5) || (x == 4 && y == 6);
		return (box || tail) ? 1.0 : 0.0;
	} else if (kind == 5) { // '('
		return ((x == 3 && (y == 0 || y == 6)) || (x == 2 && (y == 1 || y == 5)) || (x == 1 && y >= 2 && y <= 4)) ? 1.0 : 0.0;
	} else { // ')'
		return ((x == 1 && (y == 0 || y == 6)) || (x == 2 && (y == 1 || y == 5)) || (x == 3 && y >= 2 && y <= 4)) ? 1.0 : 0.0;
	}
}

varying vec3 v_world_normal;
varying vec3 v_world_pos;
varying vec3 v_obj_origin;

void vertex() {
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_obj_origin = MODEL_MATRIX[3].xyz;
}

void fragment() {
	// Full 3D camera-facing billboard axes (right + up) anchored to the log's origin
	vec3 cam_right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 cam_up = normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 rel_pos = v_world_pos - v_obj_origin;

	vec2 base_grid = vec2(
		dot(rel_pos, cam_right) / (character_size * 0.72),
		-dot(rel_pos, cam_up) / character_size
	);

	float ndotl = dot(normalize(v_world_normal), normalize(light_dir));
	float light_factor = smoothstep(-0.3, 0.75, ndotl);
	float moss_mask = 1.0 - smoothstep(0.1, 0.9, v_world_pos.y);

	bool hit_char = false;
	vec3 char_col = vec3(0.0);

	for (int layer = 0; layer < density; layer++) {
		float fl = float(layer);
		vec2 layer_offset = vec2(
			fract(sin(fl * 78.233) * 43758.5453),
			fract(cos(fl * 45.164) * 24634.6345)
		);

		vec2 grid_uv = base_grid + layer_offset;

		// Stagger every row horizontally so characters never line up into stiff vertical columns!
		float row_id = floor(grid_uv.y);
		float row_shift = (fract(sin((row_id + fl * 7.1) * 91.3) * 43758.5453) - 0.5) * row_jitter * 2.0;
		grid_uv.x += row_shift;

		vec2 cell_id = floor(grid_uv);
		vec2 local_uv = fract(grid_uv);

		// Add a slight per-cell micro-offset so each glyph sits organically
		float h = fract(sin(dot(cell_id + fl * 13.7, vec2(127.1, 311.7))) * 43758.5453);
		vec2 micro_nudge = (vec2(h, fract(h * 17.3)) - 0.5) * 0.16 * row_jitter;

		vec2 glyph_uv = (local_uv - 0.1 + micro_nudge) / 0.8;
		bool inside_glyph_box = all(greaterThanEqual(glyph_uv, vec2(0.0))) && all(lessThanEqual(glyph_uv, vec2(1.0)));

		int glyph_kind = int(floor(h * 7.0));

		if (inside_glyph_box && ascii_glyph(glyph_kind, glyph_uv) > 0.5) {
			hit_char = true;
			vec3 ink_col = mix(bark_mid, bark_light, light_factor);
			ink_col = mix(ink_col, moss_tint, moss_mask * 0.45);
			float depth_shade = mix(0.55, 1.0, float(layer + 1) / float(density));
			char_col = ink_col * depth_shade;
		}
	}

	if (hit_char) {
		ALBEDO = char_col;
		ALPHA = 1.0;
	} else {
		if (bg_opacity <= 0.01) {
			discard;
		}
		ALBEDO = bark_dark;
		ALPHA = bg_opacity;
	}
}
