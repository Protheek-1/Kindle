shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never;
// Stamps 1 into the stencil buffer so ascii_post.gdshader skips every pixel of the HUD!
stencil_mode write, compare_always, 1;

uniform sampler2D hud_texture : source_color, filter_linear;

void fragment() {
	vec4 tex = texture(hud_texture, UV);
	if (tex.a < 0.05) {
		discard;
	}
	ALBEDO = tex.rgb;
	ALPHA = tex.a;
}
