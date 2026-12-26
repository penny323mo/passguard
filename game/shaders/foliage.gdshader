shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, alpha_to_coverage;
uniform sampler2D atlas : source_color, filter_linear_mipmap; uniform vec3 tint : source_color = vec3(1.0); uniform float sway = 0.05;
varying float occ; varying vec3 ic;
void vertex() { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float t = TIME * 1.3 + w.x * 0.9 + w.z * 0.7; VERTEX.x += (sin(t) + 0.4 * sin(t * 2.7)) * sway * COLOR.g; VERTEX.z += cos(t * 0.8) * sway * 0.6 * COLOR.g; occ = COLOR.r; ic = 0.88 + 0.24 * fract(sin(vec3(1.0, 2.0, 3.0) * dot(NODE_POSITION_WORLD.xz, vec2(12.9, 78.2))) * 43.5); }
void fragment() { vec4 c = texture(atlas, UV); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.3; vec3 l = mix(vec3(dot(c.rgb, vec3(0.3, 0.59, 0.11))), c.rgb, 0.24) * vec3(1.0, 0.99, 1.06); ALBEDO = l * tint * ic * mix(0.20, 0.82, occ * occ); ALBEDO *= mix(vec3(0.86, 0.92, 1.04), vec3(1.07, 1.03, 0.90), occ); ROUGHNESS = 0.9; if (!FRONT_FACING) NORMAL = -NORMAL; NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.35)); BACKLIGHT = l * vec3(0.24, 0.25, 0.14) * occ; }
