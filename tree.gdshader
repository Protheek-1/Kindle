shader_type spatial;
render_mode depth_draw_opaque;
stencil_mode write, compare_always, 1;

uniform vec3 leaf_mid : source_color = vec3(0.08, 0.34, 0.08);
uniform vec3 leaf_tip : source_color = vec3(0.24, 0.62, 0.14);
uniform float glyph_scale = 6.5; // Higher = denser, smaller leaf characters
uniform float wind_speed = 1.6;
uniform float wind_strength = 0.08;
uniform float leaf_density : hint_range(0.0, 1.0) = 0.85;

float leaf_glyph(int kind, vec2 uv) {
	vec2 p = floor(uv * vec2(5.0, 7.0));
	int x = int(p.x);
	int y = int(p.y);

	if (kind == 0) {
		bool diag = (abs(x - 2) == abs(y - 3) && abs(y - 3) <= 2);
		bool cross_bar = (y == 3 && x >= 1 && x <= 3) || (x == 2 && y >= 1 && y <= 5);
		return (diag || cross_bar) ? 1.0 : 0.0; // '*'
	} else if (kind == 1) {
		return ((x == 2 && y != 3) || (x == 3 && (y == 0 || y == 6)) || (x == 1 && y == 3)) ? 1.0 : 0.0; // '{'
	} else if (kind == 2) {
		return ((x == 2 && y != 3) || (x == 1 && (y == 0 || y == 6)) || (x == 3 && y == 3)) ? 1.0 : 0.0; // '}'
	} else if (kind == 3) {
		bool ring = ((x == 0 || x == 4) && y >= 1 && y <= 5) || ((y == 0 || y == 6) && x >= 1 && x <= 3);
		bool center = (x >= 2 && x <= 3 && y >= 2 && y <= 4);
		return (ring || center) ? 1.0 : 0.0; // '@'
	} else {
		return (x == 1 || x == 3 || y == 2 || y == 4) ? 1.0 : 0.0; // '#'
	}
}
varying vec3 v_rest_world;
varying vec3 v_world_normal;

void vertex() {
	// Rest world position (before wind sway) so characters move WITH the leaves!
	v_rest_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);

	float sway = sin(TIME * wind_speed + v_rest_world.x * 1.4 + v_rest_world.z * 1.1) * wind_strength;
	float flutter = cos(TIME * (wind_speed * 2.3) + v_rest_world.y * 4.0 + v_rest_world.x * 3.0) * (wind_strength * 0.35);

	// Account for .glb import scale so leaves stay right on the branches!
	vec3 world_offset = vec3(sway + flutter, 0.0, sway * 0.6 - flutter);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(world_offset, 0.0)).xyz;
}

void fragment() {
	// Project onto the camera's right & up vectors so every '{ } * @ #' faces the camera squarely!
	vec3 cam_right = vec3(VIEW_MATRIX[0][0], VIEW_MATRIX[1][0], VIEW_MATRIX[2][0]);
	vec3 cam_up    = vec3(VIEW_MATRIX[0][1], VIEW_MATRIX[1][1], VIEW_MATRIX[2][1]);
	vec2 cam_uv = vec2(dot(v_rest_world, cam_right), -dot(v_rest_world, cam_up));

	vec2 scaled_uv = cam_uv * glyph_scale;
	// Brick-stagger odd rows so leaf glyphs interlock densely
	scaled_uv.x += mod(floor(scaled_uv.y), 2.0) * 0.5;

	vec2 cell_id = floor(scaled_uv);
	vec2 local_uv = fract(scaled_uv);

	float h = fract(sin(dot(cell_id, vec2(127.1, 311.7))) * 43758.5453);
	int glyph_kind = int(floor(h * 5.0));

	float glyph = leaf_glyph(glyph_kind, local_uv);
	ALPHA = (h <= leaf_density) ? glyph : 0.0;

	ALPHA_SCISSOR_THRESHOLD = 0.5;

	// Dark 1px rim on each character so overlapping leaves separate cleanly
	float edge_shadow = leaf_glyph(glyph_kind, local_uv - vec2(0.14, 0.08));
	float rim = mix(0.35, 1.0, edge_shadow);

	float top_light = pow(clamp(v_world_normal.y * 0.5 + 0.5, 0.0, 1.0), 1.5);
	ALBEDO = mix(leaf_mid * 0.65, leaf_tip * 1.25, h * top_light) * rim;
	ROUGHNESS = 0.9;
}
