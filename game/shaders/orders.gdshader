shader_type canvas_item;
// Orders ready to give: ten gold bars in an iron rail, drawn as one rectangle
uniform float have = 0.0; uniform vec2 size = vec2(600.0, 46.0); uniform float beat = 0.0;
float box(vec2 p, vec2 h, float r) { vec2 q = abs(p) - h + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	vec2 p = UV * size; float pad = 6.0; float cell = (size.x - 2.0 * pad) / 10.0; float x = p.x - pad; float i = clamp(floor(x / cell), 0.0, 9.0);
	vec2 h = vec2(cell * 0.5 - 3.0, size.y * 0.5 - pad - 1.0); vec2 q = vec2(x - (i + 0.5) * cell, p.y - size.y * 0.5); float d = box(q, h, 6.0); float v = q.y / h.y; // -1 top, 1 bottom
	float rail = box(p - size * 0.5, size * 0.5 - 1.0, 11.0); vec3 c = mix(vec3(0.16, 0.18, 0.23), vec3(0.05, 0.06, 0.08), UV.y); c = mix(vec3(0.50, 0.38, 0.19) * (1.25 - 0.8 * UV.y), c, smoothstep(2.0, 3.0, -rail));
	vec3 slot = vec3(0.035, 0.045, 0.065) * (1.0 + 0.8 * smoothstep(0.2, 1.0, v)); float fill = clamp(have - i, 0.0, 1.0); float whole = step(1.0, fill);
	vec3 gold = mix(vec3(1.0, 0.80, 0.38), vec3(0.66, 0.42, 0.13), smoothstep(-0.9, 0.9, v)); gold += vec3(0.32, 0.28, 0.18) * smoothstep(0.35, 0.0, abs(v + 0.55)); gold *= 0.72 + 0.28 * smoothstep(0.0, 4.0, -d); gold *= mix(0.55, 1.0 + 0.18 * beat, whole);
	float edge = (q.x + h.x) / (2.0 * h.x); vec3 b = mix(slot, gold, 1.0 - smoothstep(fill - 0.02, fill + 0.02, edge) * (1.0 - whole)); b = mix(b, slot, step(fill, 0.001));
	c = mix(b, c, smoothstep(-0.8, 0.8, d)); COLOR = vec4(c, 1.0 - smoothstep(-0.8, 0.8, rail));
}
