shader_type spatial;
render_mode cull_disabled;
stencil_mode write, compare_always, 1;

uniform vec3 bottom_colour : source_color = vec3(0.03, 0.05, 0.04);
uniform vec3 tip_colour : source_color = vec3(0.24, 0.35, 0.26);
uniform vec3 flower_colour : source_color = vec3(0.85, 0.88, 0.85);
uniform float wind_speed = 0.65;
uniform float wind_strength = 0.35;
uniform vec3 player_pos = vec3(0.0, 0.0, 0.0);
uniform float trample_radius = 1.25;
uniform float trample_strength = 0.55;

varying float v_patch;
varying float v_flower_kind;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	float tip_mask = 1.0 - UV.y;
	vec2 tuft_xz = INSTANCE_CUSTOM.xy;

	// 1. Broad world-locked density/height patches
	float patch_n = vnoise(tuft_xz * 0.27);
	v_patch = patch_n;
	float height_mult = mix(0.55, 0.95, smoothstep(0.25, 0.75, patch_n));

	// 2. Flower check (~1.5% of blades in thicker patches)
	float h = hash21(tuft_xz * 1.37 + vec2(UV2.x * 7.1, 3.3));
	bool is_flower = (h > 0.985 && patch_n > 0.52);
	v_flower_kind = is_flower ? (3.0 + floor(fract(h * 31.7) * 3.0)) : 0.0;
	if (v_flower_kind > 0.0) {
		VERTEX.y *= 1.5; // Raises flower height by 30% so blossoms sit above the grass tips!
	}

	// Squash flower height so 5x7 glyphs render as tiny squares instead of tall white strips!
	float scale_y = is_flower ? 0.24 : (length(MODEL_MATRIX[1].xyz) * height_mult);
	float scale_x = is_flower ? 1.15 : 1.0;

	// 3. Sweeping wind gusts
	float gust = vnoise(tuft_xz * 0.18 + vec2(TIME * wind_speed * 0.45, TIME * wind_speed * 0.25));
	float gust_curve = smoothstep(0.35, 0.85, gust);
	float flutter = sin(tuft_xz.x * 1.4 + tuft_xz.y * 1.1 + TIME * wind_speed * 2.2) * 0.18;
	float bend = (gust_curve + flutter) * wind_strength * tip_mask;

	// 4. Full camera-facing billboard (keeps ASCII readable from top-down camera angles)
	vec3 cam_right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 cam_up = normalize(INV_VIEW_MATRIX[1].xyz);

	// Anchor flowers slightly above the ground so they sit among the grass tips
	float y_lift = is_flower ? 0.22 : 0.0;

	vec3 instance_origin = MODEL_MATRIX[3].xyz;
	vec3 world_pos = instance_origin
		+ cam_right * (VERTEX.x * scale_x + bend)
		+ cam_up * (VERTEX.y * scale_y + y_lift);

	// 5. Player trample in world space
	vec2 to_blade = tuft_xz - player_pos.xz;
	float dist = length(to_blade);
	float height_diff = abs(player_pos.y);

	if (dist < trample_radius && height_diff < 1.2) {
		float falloff = smoothstep(trample_radius, 0.2, dist);
		vec2 push_dir = dist > 0.001 ? normalize(to_blade) : vec2(1.0, 0.0);
		world_pos.x += push_dir.x * trample_strength * falloff * tip_mask;
		world_pos.z += push_dir.y * trample_strength * falloff * tip_mask;
		world_pos.y -= 0.35 * falloff * tip_mask;
	}

	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world_pos, 1.0);
}

float grass_glyph(int kind, vec2 uv) {
	vec2 p = floor(uv * vec2(5.0, 7.0));
	int x = int(p.x);
	int y = int(p.y);
	if (kind == 0) {
		return (x == (y * 4) / 6) ? 1.0 : 0.0;
	} else if (kind == 1) {
		return (x == 2) ? 1.0 : 0.0;
	} else if (kind == 2) {
		return ((4 - x) == (y * 4) / 6) ? 1.0 : 0.0;
	} else if (kind == 3) {
		// '*' star flower
		return ((y == 3 && x >= 1 && x <= 3) || (x == 2 && y >= 2 && y <= 4) || (abs(x - 2) == 1 && abs(y - 3) == 1)) ? 1.0 : 0.0;
	} else if (kind == 4) {
		// 'o' hollow ring flower
		bool in_box = (x >= 1 && x <= 3 && y >= 2 && y <= 4);
		bool is_center = (x == 2 && y == 3);
		return (in_box && !is_center) ? 1.0 : 0.0;
	} else {
		// '.' small seed dot
		return (x == 2 && y == 3) ? 1.0 : 0.0;
	}
}

void fragment() {
	int blade_type = (v_flower_kind > 0.5) ? int(round(v_flower_kind)) : int(round(UV2.x));
	ALPHA = grass_glyph(blade_type, UV);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float height_factor = 1.0 - UV.y;
	vec3 grass_col = mix(bottom_colour, tip_colour * (0.75 + 0.45 * v_patch), height_factor);
	ALBEDO = (v_flower_kind > 0.5) ? flower_colour : grass_col;
}
