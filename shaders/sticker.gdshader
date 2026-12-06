shader_type canvas_item;
render_mode unshaded;
// White die-cut sticker edge + soft drop shadow + hurt flash, applied to a CanvasGroup.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float edge = 3.0;     // edge width in screen pixels
uniform float flash = 0.0;    // 0..1 white flash on the character itself
uniform vec3 edge_color : source_color = vec3(1.0, 0.98, 0.94);
uniform vec3 shadow_color : source_color = vec3(0.078, 0.047, 0.157);

float dil(vec2 uv, vec2 ps, float w) {
	float a = 0.0;
	for (int k = 0; k < 12; k++) {
		float an = float(k) / 12.0 * 6.2831853;
		a = max(a, textureLod(screen_texture, uv + vec2(cos(an), sin(an)) * w * ps, 0.0).a);
	}
	return a;
}

void fragment() {
	vec2 ps = SCREEN_PIXEL_SIZE;
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.0001) { c.rgb /= c.a; }
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	float e = dil(SCREEN_UV, ps, edge);
	float s = dil(SCREEN_UV - vec2(0.0, edge * 0.9) * ps, ps, edge) * 0.28;
	float a1 = e + s * (1.0 - e);
	vec3 rgb1 = a1 > 0.0001 ? (edge_color * e + shadow_color * s * (1.0 - e)) / a1 : vec3(0.0);
	float a2 = c.a + a1 * (1.0 - c.a);
	vec3 rgb2 = a2 > 0.0001 ? (c.rgb * c.a + rgb1 * a1 * (1.0 - c.a)) / a2 : vec3(0.0);
	COLOR = vec4(rgb2, a2) * COLOR;
}
