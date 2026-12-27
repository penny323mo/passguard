// INSTANCE_CUSTOM.x = shape: 0 soft puff, 1 spark, 2 ring, 3 streak, 10 fireball, 11 flame, 12 smoke (moving pictures), 20 and up: stills of the sheet made by tools/pipeline/fxart.py ; y = additive amount ; w = how far the picture has played. Colour is not multiplied here: the web renderer blends after tone and gamma.
uniform float calm = 0.0; // setting "less flashing": light that adds up is dimmed, dust stays
uniform sampler2D sheet : source_color, filter_linear, repeat_disable;
vec4 cell(vec2 uv, vec2 at, float size, float i) { return texture(sheet, (at + (vec2(mod(i, 8.0), floor(i / 8.0)) + clamp(uv, 0.02, 0.98)) * size) / vec2(2048.0, 1536.0)); }
varying flat vec4 cu; varying vec4 co;
void vertex() { cu = INSTANCE_CUSTOM; co = COLOR; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a;
	if (cu.x > 9.5) {
		vec4 t;
		if (cu.x > 19.5) t = cell(UV, vec2(0.0, 1024.0), 256.0, cu.x - 20.0);
		else { bool boom = cu.x < 10.5; float n = boom ? 64.0 : 32.0, f = cu.w * (cu.x < 11.5 && !boom ? n : n - 1.0), i = floor(f); vec2 at = boom ? vec2(0.0) : vec2(1024.0, cu.x < 11.5 ? 0.0 : 512.0); t = mix(cell(UV, at, 128.0, i), cell(UV, at, 128.0, mod(i + 1.0, n)), f - i); }
		vec3 c = t.rgb * co.rgb; if (cu.x > 19.5 && !(cu.x > 23.5 && cu.x < 26.5)) c = mix(c, vec3(1.0), (cu.x > 27.5 && cu.x < 31.5 ? 0.95 : 0.55) * smoothstep(0.62, 1.0, t.a)); // light: deep colour, white heart
		ALBEDO = c; ALPHA = t.a * co.a * (1.0 - 0.6 * calm * cu.y);
	} else {
	if (cu.x < 0.5) { float n = sin(p.x * 5.0 + cu.z * 9.0) * sin(p.y * 6.0 + cu.z * 5.0); a = smoothstep(1.0, 0.1, r + n * 0.14); a *= a; }
	else if (cu.x < 1.5) { a = max(0.0, 1.0 - r); a = pow(a, 2.2) + 0.8 * max(0.0, 1.0 - abs(p.x) * 9.0) * max(0.0, 1.0 - abs(p.y)) + 0.8 * max(0.0, 1.0 - abs(p.y) * 9.0) * max(0.0, 1.0 - abs(p.x)); }
	else if (cu.x < 2.5) { a = smoothstep(0.16, 0.0, abs(r - 0.82)); }
	else { a = max(0.0, 1.0 - abs(p.x)) * smoothstep(-1.0, 0.7, p.y) * smoothstep(1.0, 0.9, p.y); }
	a = clamp(a, 0.0, 1.0) * co.a * (1.0 - 0.6 * calm * cu.y); ALBEDO = co.rgb; ALPHA = a;
	}
}
