shader_type canvas_item;
// Warm orange page with a slowly drifting pattern of faint stars, bolts and dots.
uniform vec2 size = vec2(720.0, 1280.0);
uniform float tile = 160.0;
uniform vec4 c_center : source_color = vec4(1.0, 0.616, 0.322, 1.0);
uniform vec4 c_edge : source_color = vec4(0.941, 0.541, 0.235, 1.0);

float sd_star(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0, 1);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}
float sd_box(vec2 p, vec2 b, float a) {
	float c = cos(a), s = sin(a);
	p = mat2(vec2(c, -s), vec2(s, c)) * p;
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 2.0;
}
float sd_tri(vec2 p, float r) {
	const float k = sqrt(3.0);
	p.x = abs(p.x) - r;
	p.y = p.y + r / k;
	if (p.x + k * p.y > 0.0) p = vec2(p.x - k * p.y, -k * p.x - p.y) / 2.0;
	p.x -= clamp(p.x, -2.0 * r, 0.0);
	return -length(p) * sign(p.y);
}
float sd_bolt(vec2 p) {
	// two slanted boxes make a lightning bolt
	float a = sd_box(p - vec2(3.0, -9.0), vec2(4.0, 11.0), 0.45);
	float b = sd_box(p - vec2(-3.0, 9.0), vec2(4.0, 11.0), 0.45);
	return min(a, b);
}
void fragment() {
	vec2 px = UV * size;
	vec2 c = (UV - vec2(0.5, 0.3)) * vec2(size.x / size.y, 1.0);
	vec4 col = mix(c_center, c_edge, smoothstep(0.0, 0.75, length(c) * 1.4));
	vec2 q = mod(px - vec2(TIME * 4.0), tile);
	float aa = 1.0;
	float w = 0.0;
	w = max(w, 1.0 - smoothstep(-aa, aa, sd_star(q - vec2(28.0, 25.0), 15.0, 0.45)));
	w = max(w, 1.0 - smoothstep(-aa, aa, sd_bolt(q - vec2(110.0, 112.0))));
	w = max(w, 1.0 - smoothstep(-aa, aa, length(q - vec2(130.0, 28.0)) - 5.0));
	w = max(w, 1.0 - smoothstep(-aa, aa, length(q - vec2(61.0, 118.0)) - 9.0));
	float b = 0.0;
	b = max(b, 1.0 - smoothstep(-aa, aa, sd_star(q - vec2(98.0, 39.0), 9.0, 0.45)));
	float ring = abs(length(q - vec2(38.0, 70.0)) - 6.0) - 2.0;
	b = max(b, 1.0 - smoothstep(-aa, aa, ring));
	b = max(b, 1.0 - smoothstep(-aa, aa, sd_tri(q - vec2(140.0, 136.0), 6.0)));
	b = max(b, 1.0 - smoothstep(-aa, aa, sd_box(q - vec2(73.0, 63.0), vec2(3.0), 0.35)));
	col.rgb = mix(col.rgb, vec3(1.0), w * 0.16);
	col.rgb = mix(col.rgb, vec3(0.478, 0.18, 0.0), b * 0.12);
	COLOR = col;
}
