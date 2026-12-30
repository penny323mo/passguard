shader_type spatial;
render_mode world_vertex_coords, unshaded, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled, blend_premul_alpha;
// Ground warnings and targets, burnt into the stones rather than drawn on glass. shape: 0 fan, 1 where a stone will land, 2 column, 3 a cell in danger, 4 a place to be held (the ring fills with k). k = progress 0..1
#include "res://shaders/land.gdshaderinc"
uniform int shape = 0; uniform vec4 col : source_color = vec4(1.0, 0.25, 0.12, 1.0); uniform float k = 0.0; uniform float half_arc = 0.96; uniform float fade = 1.0; uniform float rim = 1.0;
varying vec2 at;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float grain(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { at = VERTEX.xz; LAND_LAY(0.08); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float n = grain(at * 7.0 + 40.0); float n2 = grain(at * 17.0 - vec2(0.0, TIME * 1.6) + 90.0); float vein = smoothstep(0.16, 0.0, abs(n - 0.5)) * (0.45 + 0.9 * n2); // embers creep along cracks
	float hot = 0.0; float dark = 0.0; // light given off, and stone blackened
	if (shape == 0) {
		float an = abs(atan(p.x, -p.y)); float edge = min(1.0 - r, (half_arc - an) * r) + (n - 0.5) * 0.05; float in_ = smoothstep(0.0, 0.03, edge); float front = smoothstep(0.16, 0.0, k * 1.02 - r) * step(r, k * 1.02);
		dark = in_ * (0.34 + 0.20 * step(r, k)); hot = in_ * (vein * (0.25 + 0.75 * step(r, k)) + 0.85 * front + 0.16) + 1.25 * smoothstep(0.055, 0.02, abs(edge - 0.045)); dark = max(dark, 0.85 * smoothstep(0.13, 0.08, edge) * in_);
	} else if (shape == 1) {
		float s = mix(0.30, 0.62, k); dark = smoothstep(s + 0.30 * (1.0 - k) + 0.10, s * 0.55, r + (n - 0.5) * 0.10) * mix(0.25, 0.78, k); // the stone's own shadow, sharper as it falls
		float q = mix(0.95, 0.66, k); hot = rim * smoothstep(0.07, 0.015, abs(r + (n - 0.5) * 0.07 - q)) * (0.35 + 0.75 * n2) * (0.5 + 0.5 * k);
	} else if (shape == 2) {
		float e = 1.0 - abs(p.x) + (n - 0.5) * 0.12; float run = grain(vec2(at.x * 9.0, at.y * 1.5 + k * 9.0)); hot = (smoothstep(0.50, 0.95, run) * 0.75 + 0.10) * smoothstep(0.0, 0.25, e) + 0.9 * smoothstep(0.09, 0.02, abs(e - 0.09)); hot *= smoothstep(-1.0, -0.45, p.y); dark = 0.22 * smoothstep(0.0, 0.2, e) * smoothstep(-1.0, -0.45, p.y);
	} else if (shape == 4) {
		float an = fract(atan(p.x, -p.y) / 6.28318 + 1.0); float ring = smoothstep(0.075, 0.03, abs(r + (n - 0.5) * 0.05 - 0.80)); float full = step(an, k); dark = 0.55 * smoothstep(0.16, 0.05, abs(r - 0.80)) + 0.22 * smoothstep(0.95, 0.2, r); hot = ring * (0.30 + 0.25 * n2 + 0.95 * full) + 0.10 * smoothstep(0.8, 0.0, r);
	} else {
		float b = 1.0 - max(abs(p.x), abs(p.y)) + (n - 0.5) * 0.10; float in_ = smoothstep(0.10, 0.16, b); float beat = 0.72 + 0.28 * sin(k * k * 60.0); dark = in_ * mix(0.30, 0.72, k); hot = in_ * vein * (0.35 + 0.9 * k) * beat + 1.35 * beat * smoothstep(0.075, 0.02, abs(b - 0.15)) + 0.30 * beat * smoothstep(0.0, 0.15, b) * smoothstep(0.30, 0.15, b);
	}
	vec3 c = mix(col.rgb, vec3(1.0, 0.92, 0.75), clamp(hot - 0.85, 0.0, 0.7)) * hot; float f = col.a * fade;
	ALBEDO = c * f; ALPHA = clamp(dark + hot * 0.45, 0.0, 0.92) * f;
}
