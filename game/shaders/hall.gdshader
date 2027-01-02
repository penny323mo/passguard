shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Every building of a free camp, all its stuffs in one piece: COLOR.rgb = the stuff's own colour, COLOR.a = what it is. INSTANCE_CUSTOM: x = whose, y = how much of it stands, z = how badly it is hurt, w = how tall.
#include "res://shaders/mist.gdshaderinc"
#include "res://shaders/lamps.gdshaderinc"
varying vec3 wp; varying vec3 wn;
uniform sampler2D t_stone : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D t_wood : source_color, filter_linear_mipmap, repeat_enable; uniform vec3 dye[7]; uniform float ghost = 0.0; uniform vec3 ghostly : source_color = vec3(0.3, 0.7, 1.0);
varying flat vec2 stood; varying vec3 lp; varying vec3 ln; varying flat vec4 own; varying vec4 vc;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); stood = MODEL_MATRIX[3].xz; own = INSTANCE_CUSTOM; lp = VERTEX; ln = NORMAL; vc = COLOR; if (COLOR.a > 0.55 && COLOR.a < 0.65) VERTEX += vec3(0.0, 0.022 * sin(TIME * 3.1 + lp.x * 7.0 + lp.z * 3.0), 0.03 * sin(TIME * 2.3 + lp.x * 6.0)); }
void fragment() {
	int k = int(vc.a * 10.0 + 0.5); if (ghost < 0.5 && own.y < 0.999 && lp.y > own.y * own.w * 1.04 + 0.05 * sin(lp.x * 17.0 + lp.z * 23.0) - 0.02) discard;
	vec3 n = abs(ln); vec2 u = n.y > 0.6 ? lp.xz : n.x > 0.6 ? lp.zy : lp.xy; vec3 c = vc.rgb;
	if (k == 0 || k == 4 || k == 1) { float t = dot(texture(t_stone, u * 0.85).rgb, vec3(0.333)); c *= 0.42 + 2.3 * t; }
	else if (k == 2) { float t = dot(texture(t_wood, (n.y > 0.6 ? u.yx : u) * vec2(1.6, 0.7)).rgb, vec3(0.333)); c *= 0.45 + 3.0 * t; }
	vec3 team = dye[int(own.x + 0.5)]; if (k == 6) c = mix(vec3(dot(team, vec3(0.33))), team, 0.80) * (0.85 + 0.3 * sin(lp.x * 9.0)); else if (k == 4) c = mix(c, mix(vec3(dot(team, vec3(0.4))), team, 0.62) * (0.35 + 1.1 * dot(c, vec3(1.0))), 0.55);
	c *= mix(0.62, 1.0, smoothstep(0.0, 0.34, lp.y)); float soot = own.z * smoothstep(0.15, 0.9, 0.5 + 0.5 * sin(lp.x * 5.0 + lp.z * 7.0 + lp.y * 3.0)); c = mix(c, vec3(0.018, 0.015, 0.013), soot * 0.8);
	ALBEDO = c; ROUGHNESS = k == 3 ? 0.55 : 0.93; METALLIC = k == 3 ? 0.35 : 0.0; SPECULAR = 0.2; if (k == 9) EMISSION = vec3(1.5, 0.5, 0.10) * (0.85 + 0.15 * sin(TIME * 9.0 + lp.x * 20.0)); if (!FRONT_FACING) NORMAL = -NORMAL;
	if (lamps > 0 && ghost < 0.5) EMISSION += (c + 0.01) * lamp_light(wp, normalize(wn), 0.15);
	if (own.y > 1.001) { float heat = own.y - 1.0; float f = 0.5 + 0.5 * sin(TIME * 7.0 + lp.x * 3.1 + lp.z * 2.3) * sin(TIME * 4.3 + lp.y * 5.0 + lp.x); float line = smoothstep(0.25, 0.9, sin(lp.x * 9.0 + lp.z * 11.0) * sin(lp.y * 13.0 + lp.x * 5.0)); EMISSION += heat * (vc.rgb * vec3(2.6, 0.95, 0.28) * (0.55 + 0.75 * f) + vec3(1.9, 0.42, 0.05) * line * (0.35 + 0.65 * f)); } // a ship on fire: lit by her own flames, and glowing along the timbers
	if (ghost < 0.5) { ALBEDO = mist_over(ALBEDO, stood); EMISSION = mist_over(EMISSION, stood); }
	if (ghost > 0.5) { ALBEDO = mix(c, ghostly, 0.55); EMISSION = ghostly * 0.25; }
}
