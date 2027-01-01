shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;
// A thin ring of light round the feet of whoever is chosen.
varying vec4 c; varying float thin; void vertex() { c = COLOR; thin = min(0.26, 0.20 / length(MODEL_MATRIX[0].xyz)); }
void fragment() { float r = length(UV * 2.0 - 1.0); float w = fwidth(r) * 1.5; float a = smoothstep(0.94 - thin - w, 0.96 - thin, r) * smoothstep(0.96, 0.92 - w, r); ALBEDO = c.rgb; ALPHA = a * c.a + smoothstep(0.9, 0.2, r) * 0.08 * c.a; }
