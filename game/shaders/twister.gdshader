shader_type spatial;
// The tornado: a leaning funnel of dust, its skin torn and spinning.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;
uniform float age = 0.0; uniform float layer = 0.0; varying float h;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float vn(vec2 p, float w) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); float a = mod(i.x, w), b = mod(i.x + 1.0, w); return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x), mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y); }
void vertex() { h = VERTEX.y; float r = (0.10 + 0.72 * pow(h, 1.35)) * (1.0 + layer * 0.35) * (1.0 + 0.10 * sin(h * 17.0 - age * 13.0)); float a = VERTEX.x; VERTEX = vec3(cos(a) * r + sin(h * 4.5 + age * 6.0) * 0.16 * h, h * 3.0, sin(a) * r + cos(h * 4.0 + age * 5.0) * 0.12 * h); }
void fragment() {
	float x = UV.x, y = UV.y; float n = vn(vec2(x * 7.0 + y * 6.0 - age * (6.0 - layer), y * 5.0 - age * 1.5), 7.0) * 0.62 + vn(vec2(x * 19.0 + y * 15.0 - age * 13.0, y * 13.0 - age * 3.0), 19.0) * 0.38;
	float life = smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(1.35, 1.6, age)); ALBEDO = mix(vec3(0.24, 0.19, 0.14), vec3(0.80, 0.74, 0.63), smoothstep(0.35, 0.75, n)); ALPHA = smoothstep(0.30, 0.68, n) * (0.78 - 0.35 * layer) * life * smoothstep(1.0, 0.72, h) * smoothstep(0.0, 0.05, h);
}
