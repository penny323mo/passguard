// INSTANCE_CUSTOM.x = shape: 0 soft puff, 1 spark, 2 ring, 3 streak, 4 arc, 10 fireball, 11 flame, 12 smoke (moving pictures), 20 and up: stills of the sheet made by tools/pipeline/fxart.py ; y = additive amount ; w = how far the picture has played. Colour is not multiplied here: the web renderer blends after tone and gamma.
uniform float calm = 0.0; // setting "less flashing": light that adds up is dimmed, dust stays
uniform sampler2D sheet : source_color, filter_linear, repeat_disable;
vec4 cell(vec2 uv, vec2 at, float size, float i) { return texture(sheet, (at + (vec2(mod(i, 8.0), floor(i / 8.0)) + clamp(uv, 0.02, 0.98)) * size) / vec2(2048.0, 2560.0)); }
varying flat vec4 cu; varying vec4 co;
void vertex() { cu = INSTANCE_CUSTOM; co = COLOR; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a; vec3 col = co.rgb;
	if (cu.x > 9.5) {
		vec4 t;
		if (cu.x > 19.5) t = cell(UV, vec2(0.0, 2048.0), 256.0, cu.x - 20.0);
		else { bool flame = cu.x > 10.5 && cu.x < 11.5; float n = cu.x > 11.5 ? 16.0 : 32.0, z = flame ? 128.0 : 256.0, f = cu.w * (flame ? n : n - 1.0), i = floor(f); vec2 at = vec2(0.0, flame ? 1536.0 : (cu.x < 10.5 ? 0.0 : 1024.0)); vec2 q = UV; if (flame) q.x = 0.5 + (q.x - 0.5) / mix(1.0, 0.36, smoothstep(0.50, 0.96, q.y)); t = mix(cell(q, at, z, i), cell(q, at, z, mod(i + 1.0, n)), f - i); } // a flame is a drop: the drawn one is cut off flat, so its foot is drawn together
		if (cu.x < 10.5) { float hot = smoothstep(0.02, 0.30, t.r - t.b); t.rgb = mix(t.rgb, pow(t.rgb, vec3(1.25, 1.60, 1.6)) * vec3(1.0, 0.86, 0.62), hot); float cool = hot * smoothstep(0.24, 0.50, cu.w) * smoothstep(0.30, 0.04, t.g); t.rgb = mix(t.rgb, vec3(0.055, 0.045, 0.040) + t.rgb * vec3(0.30, 0.42, 0.50), cool); } // deep orange with a yellow heart, soot left as it is
		if (cu.x < 10.5) { float dull = smoothstep(0.34, 0.50, cu.w) * smoothstep(0.55, 0.12, t.r); float l = dot(t.rgb, vec3(0.4, 0.5, 0.1)); t.rgb = mix(t.rgb, vec3(0.050, 0.044, 0.040) + l * 0.35, dull); } // embers go out into grey soot, never dark red
		if (cu.x < 10.5) t.a *= 1.0 - 0.50 * smoothstep(0.55, 0.80, cu.w); // smoke thins at once: the fight stays in sight
		if (cu.x < 10.5 || cu.x > 11.5 && cu.x < 12.5) { vec2 e = min(UV, 1.0 - UV); t.a *= smoothstep(0.01, 0.14, min(e.x, e.y)); } // nothing is cut off at the edge of its picture
		if (cu.x > 27.5 && cu.x < 31.5) t.a *= mix(1.0, smoothstep(0.97, 0.80, UV.y), smoothstep(0.03, 0.14, abs(UV.x - 0.5))) * smoothstep(0.0, 0.30, UV.y) * smoothstep(0.985, 0.90, UV.y); if (cu.x > 27.5 && cu.x < 31.5) { float off = smoothstep(0.02, 0.20, abs(UV.x - 0.5)); t.a = mix(t.a, pow(t.a, 2.6) * 0.75, off); t.a = mix(pow(t.a, 1.7), t.a, off); } // branches are thinner and fainter than the stem; side branches die out before the ground, the stem reaches it
		if (cu.x > 10.5 && cu.x < 11.5) { float foot = smoothstep(0.55, 0.95, UV.y); t.rgb *= mix(vec3(1.0), vec3(1.0, 0.58, 0.24), foot); t.a *= 1.0 - smoothstep(0.70, 0.93, UV.y + 0.035 * sin(UV.x * 17.0 + cu.w * 40.0)); } // a flame is thin and orange where it leaves the ground
		if (cu.x > 21.5 && cu.x < 22.5) t.a *= t.a * mix(0.55, 1.0, smoothstep(0.62, 0.90, r)); // a wave in the air: a thin front, little behind it
		if (cu.x > 32.5 && cu.x < 33.5) { float lines = 0.5 + 0.5 * sin(r * 95.0 + sin(r * 41.0) * 2.0); float rim = smoothstep(0.56, 0.86, r); t.a = clamp(t.a * 1.3, 0.0, 1.0) * rim * rim * mix(0.10 + 0.45 * lines, 1.0, smoothstep(0.82, 0.86, r)) * smoothstep(0.885, 0.868, r); } // the wind of a blade: a keen outer edge, thin streaks behind it
		vec3 c = t.rgb * co.rgb; if (cu.x > 19.5 && !(cu.x > 23.5 && cu.x < 26.5)) c = mix(c, vec3(1.0), (cu.x > 27.5 && cu.x < 31.5 ? 0.95 : 0.55) * smoothstep(0.62, 1.0, t.a)) * (cu.x > 27.5 && cu.x < 31.5 ? 1.0 + 1.5 * smoothstep(0.80, 1.0, t.a) : 1.0); // light: deep colour, white heart
		ALBEDO = c; ALPHA = t.a * co.a * (1.0 - 0.6 * calm * cu.y);
	} else {
	if (cu.x < 0.5) { float n = sin(p.x * 5.0 + cu.z * 9.0) * sin(p.y * 6.0 + cu.z * 5.0); a = smoothstep(1.0, 0.1, r + n * 0.14); a *= a; }
	else if (cu.x < 1.5) { a = max(0.0, 1.0 - r); a = pow(a, 2.2) + 0.8 * max(0.0, 1.0 - abs(p.x) * 9.0) * max(0.0, 1.0 - abs(p.y)) + 0.8 * max(0.0, 1.0 - abs(p.y) * 9.0) * max(0.0, 1.0 - abs(p.x)); }
	else if (cu.x < 2.5) { a = smoothstep(0.16, 0.0, abs(r - 0.82)); }
	else if (cu.x < 3.5) { a = max(0.0, 1.0 - abs(p.x)) * smoothstep(-1.0, 0.7, p.y) * smoothstep(1.0, 0.9, p.y); }
	else { float x = abs(p.x), core = smoothstep(0.17, 0.07, x), glow = pow(max(0.0, 1.0 - x), 2.4); a = core + glow * 0.62; col = mix(co.rgb, vec3(0.93, 0.97, 1.0), core); } // an arc: as strong at its ends as in the middle, so that the pieces join into one thread
	a = clamp(a, 0.0, 1.0) * co.a * (1.0 - 0.6 * calm * cu.y); ALBEDO = col; ALPHA = a;
	}
}
