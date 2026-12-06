shader_type spatial;
render_mode cull_disabled;

uniform vec3 bottom_colour : source_color = vec3(0.027, 0.114, 0.0);
uniform vec3 tip_colour : source_color = vec3(0.13, 0.42, 0.08);
uniform float wind_speed = 0.4;
uniform float wind_strength = 0.12;

void vertex() {
	float tip_mask = 1.0 - UV.y;
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(world_pos.x * 0.8 + world_pos.z * 0.6 + TIME * wind_speed * 0.5);
	VERTEX.x += wave * wind_strength * tip_mask * 0.5;
	VERTEX.z += wave * (wind_strength * 0.2) * tip_mask;
}

void fragment() {
	float height_factor = 1.0 - UV.y;
	ALBEDO = mix(bottom_colour, tip_colour, height_factor);
	ROUGHNESS = 0.85;
}
