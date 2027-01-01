shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Crowd skinning from a bone matrix texture. Row = frame, 3 texels per bone.
// INSTANCE_CUSTOM: x = row of clip A (whole), y = row of clip B (whole), z = weight of B + 2 x look (0 to 7, and 8 more for a man in the other side's colours), w = flash code (integer part = colour id, fraction = strength).
// COLOR: rgb = tint (red + 4 x the trade of a promoted squad), a = fraction of row A. Whole and fraction travel apart because the Compatibility renderer stores instance data as 16-bit floats.
#include "res://shaders/lamps.gdshaderinc"
varying vec3 lamp_l;
uniform sampler2D bones : filter_nearest, repeat_disable;
uniform sampler2D t_albedo : source_color, filter_linear_mipmap;
uniform sampler2D t_orm : hint_default_white, filter_linear_mipmap;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap;
uniform vec3 rim_col : source_color = vec3(0.5, 0.6, 0.8);
uniform vec4 cloth : source_color = vec4(0.0); // a = 1 replaces the blue cloth, for the element archers
uniform bool hooded = false; // the archer's hood and cape are of undyed wool, so that he is not one lump of colour from above
uniform vec3 glow : source_color = vec3(0.0);
uniform float swap = 0.0; // attack mode: red and blue cloth trade places
uniform float lift = 0.0; // seen from far above, men need more light and a clear edge against the grass
uniform float calm = 0.0; // setting "less flashing": a hit lights only the outline, dimly
uniform sampler2D plate : filter_linear_mipmap, repeat_disable; uniform sampler2D dusk : filter_linear_mipmap, repeat_disable; uniform mat4 lens; uniform float in_field = 0.0;
varying flat vec4 spot; // rgb = light the ground here throws back up, a = 1 in the sun, 0 under the painted trees
const vec3 TRADES[9] = { vec3(0.0), vec3(0.46, 0.20, 0.045), vec3(0.09, 0.28, 0.16), vec3(0.075, 0.080, 0.105), vec3(0.27, 0.30, 0.35), vec3(0.46, 0.31, 0.055), vec3(0.10, 0.27, 0.085), vec3(0.23, 0.095, 0.33), vec3(0.055, 0.29, 0.30) }; varying flat float trade; // fire, repeating bows, shock troops, bulwark, then the third to the sixth player of a free camp: only the cloth and the shields are dyed
varying flat vec2 flash;
varying flat vec4 tint; varying flat float who; varying flat float turned; uniform sampler2D wear : filter_linear_mipmap, repeat_enable; varying vec2 rest; varying vec2 ring; varying float high; // height above the ground, in cells
void bone_row(int b, int row, out vec4 a, out vec4 c, out vec4 d) { a = texelFetch(bones, ivec2(b * 3, row), 0); c = texelFetch(bones, ivec2(b * 3 + 1, row), 0); d = texelFetch(bones, ivec2(b * 3 + 2, row), 0); }
uniform bool light = false; // shadows and far soldiers: two bones and the nearest frame
void clip(float r, vec4 idx, vec4 w, bool smooth_, out vec4 A, out vec4 C, out vec4 D) {
	int r0 = int(r); float f = smooth_ ? fract(r) : 0.0; if (!smooth_) r0 = int(r + 0.5);
	A = vec4(0.0); C = vec4(0.0); D = vec4(0.0);
	int nb = light ? 2 : 4; if (light) { r0 = int(r + 0.5); f = 0.0; w /= w.x + w.y; }
	for (int i = 0; i < nb; i++) {
		if (w[i] < 0.004) break;
		vec4 a, c, d; bone_row(int(idx[i] + 0.5), r0, a, c, d); float k = w[i] * (1.0 - f); A += a * k; C += c * k; D += d * k;
		if (f > 0.01) { bone_row(int(idx[i] + 0.5), r0 + 1, a, c, d); k = w[i] * f; A += a * k; C += c * k; D += d * k; }
	}
}
void vertex() {
	ring = VERTEX.xz; rest = vec2(VERTEX.x + VERTEX.z * 0.7, VERTEX.y);
	float look = floor(INSTANCE_CUSTOM.z * 0.5), wb = INSTANCE_CUSTOM.z - look * 2.0;
	vec4 A, C, D; clip(INSTANCE_CUSTOM.x + COLOR.a, CUSTOM0, CUSTOM1, true, A, C, D);
	if (wb > (light ? 0.5 : 0.01)) { vec4 a, c, d; clip(INSTANCE_CUSTOM.y, CUSTOM0, CUSTOM1, false, a, c, d); if (light) wb = 1.0; A = mix(A, a, wb); C = mix(C, c, wb); D = mix(D, d, wb); }
	vec4 p = vec4(VERTEX, 1.0); VERTEX = vec3(dot(A, p), dot(C, p), dot(D, p));
	high = VERTEX.y;
	NORMAL = normalize(vec3(dot(A.xyz, NORMAL), dot(C.xyz, NORMAL), dot(D.xyz, NORMAL)));
	TANGENT = normalize(vec3(dot(A.xyz, TANGENT), dot(C.xyz, TANGENT), dot(D.xyz, TANGENT)));
	lamp_l = lamps > 0 ? lamp_light((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * NORMAL), 0.25) : vec3(0.0);
	spot = vec4(0.0, 0.0, 0.0, 1.0);
	if (in_field > 0.0) {
		vec4 q = lens * vec4(MODEL_MATRIX[3].x, 0.0, MODEL_MATRIX[3].z, 1.0); vec2 g = clamp(q.xy / q.w * vec2(0.5, -0.5) + 0.5, 0.02, 0.98);
		spot.rgb = textureLod(plate, g, 5.0).rgb; spot.rgb *= spot.rgb; spot.a = 1.0 - smoothstep(0.50, 0.85, textureLod(dusk, g, 3.0).r);
	}
	flash = vec2(floor(INSTANCE_CUSTOM.w), fract(INSTANCE_CUSTOM.w)); turned = abs(swap - step(7.5, look)); who = mod(look, 8.0); trade = floor(COLOR.r * 0.25); tint = vec4(COLOR.r - trade * 4.0, COLOR.gb, 1.0);
}
void fragment() {
	vec3 al = texture(t_albedo, UV).rgb * tint.rgb;
	float w1 = fract(who * 0.375 + 0.06), w2 = fract(who * 0.625 + 0.1), mx = max(al.r, max(al.g, al.b)), mn = min(al.r, min(al.g, al.b)), sat = (mx - mn) / (mx + 0.001);
	vec3 o = texture(t_orm, UV).rgb;
	// bare skin: light, warm and neither metal nor cloth. It must not pass for faded red wool, or faces turn chalk white
	float gr = al.g / (mx + 0.001), bg = al.b / (al.g + 0.001); vec4 q = clamp((vec4(al.r, gr, bg, bg) - vec4(0.18, 0.30, 0.28, 0.80)) * vec4(9.0, 10.0, 7.5, 9.0), 0.0, 1.0); float pink = q.w; // worn red wool goes pink, skin goes yellow
	float skin = q.x * q.y * q.z * (1.0 - pink) * (1.0 - o.b) * step(al.g, al.r * 0.85);
	float dyed = smoothstep(0.55, 0.80, sat) * (1.0 - skin); // strong red or blue cloth: fresh, faded or dark dye
	float hw = hooded ? smoothstep(0.012, 0.05, al.b - max(al.r, al.g)) * smoothstep(1.42, 1.46, rest.y) : 0.0, hl = al.b;
	if (turned > 0.0) { // the same men on the other side
		vec4 h = al.r > al.b ? vec4(mix(0.30, 0.12, pink), mix(0.50, 0.30, pink), mix(0.30, 0.50, pink), mix(0.42, 0.85, pink)) : vec4(0.30, 0.50, 0.35, 0.75);
		float cloth_hue = (1.0 - skin) * smoothstep(h.x, h.y, sat) * (1.0 - smoothstep(h.z, h.w, gr)) * (al.r > al.b ? smoothstep(0.02, 0.05, al.r) : 1.0);
		al = mix(al, al.r > al.b ? vec3(0.24, 0.40, 0.78) * al.r + vec3(0.004, 0.009, 0.020) : vec3(0.62, 0.105, 0.070) * al.b * mix(0.55, 1.0, smoothstep(0.05, 0.35, al.b)), turned * (al.r > al.b ? cloth_hue : smoothstep(0.0, 0.45, cloth_hue))); // madder red, all of it or none: half-turned grey wool looks pink
	}
	al *= mix(1.0, 0.50, smoothstep(0.40, 0.75, mx) * (1.0 - smoothstep(0.15, 0.40, sat)) * (1.0 - skin) * (1.0 - o.b)); // goose feathers and linen: never paper white
	al *= mix(vec3(1.0), mix(vec3(0.50, 0.50, 0.58), vec3(1.42, 1.34, 1.20), w1), dyed); al *= mix(vec3(0.80, 0.78, 0.76), vec3(1.12, 1.08, 1.04), w2) * (1.0 - dyed) + dyed;
	float bl = smoothstep(0.012, 0.07, al.b - max(al.r, al.g)) * (trade > 0.5 ? 1.0 : cloth.a); al = mix(al, (trade > 0.5 ? TRADES[int(trade + 0.5)] : cloth.rgb) * (al.b * 1.55 + 0.01), bl);
	al = mix(al, mix(vec3(0.058, 0.044, 0.031), vec3(0.098, 0.082, 0.062), w2) * (0.35 + hl * 3.6), hw); bl *= 1.0 - hw; dyed *= 1.0 - hw;
	al = mix(al, vec3(dot(al, vec3(0.3, 0.59, 0.11))), 0.16 * skin); al *= mix(vec3(1.0), mix(vec3(0.60, 0.57, 0.55), vec3(0.84, 0.81, 0.78), w2), skin); // weathered, each man his own tone
	if (!light) al *= mix(vec3(1.0), vec3(0.62, 0.62, 0.66), skin * w1 * smoothstep(1.50, 1.53, rest.y) * (1.0 - smoothstep(1.565, 1.60, rest.y))); // some have not shaved
	// dyed wool and worn steel: deep colour, no pure red or blue, darker in folds and towards the feet
	float madder = smoothstep(0.35, 0.60, sat) * (1.0 - skin) * (1.0 - o.b) * smoothstep(0.50, 0.36, gr) * step(al.b, al.r); al *= mix(1.0, pow(min(1.0, 0.21 / max(al.r, 0.001)), 0.62), madder); float woad = trade > 0.5 || cloth.a > 0.5 ? 0.0 : bl * (1.0 - o.b); al *= mix(1.0, pow(min(1.0, 0.070 / max(al.b, 0.001)), 0.70) * mix(0.72, 0.36, swap), woad); al = mix(al, mix(vec3(dot(al, vec3(0.3, 0.59, 0.11))), al, 0.82), woad * swap); // plant-dyed wool in the sun: a brick red, never signal red
	float lu = dot(al, vec3(0.3, 0.59, 0.11)); al = mix(vec3(lu), al, mix(0.80, al.b > al.r ? 0.49 : 0.61, max(dyed, bl))) * mix(1.12, 1.04, dyed); float occ = mix(0.66, 1.0, smoothstep(0.0, 0.55, high)) * mix(0.70, 1.0, o.r); al *= mix(vec3(0.86, 0.77, 0.70), vec3(1.0), smoothstep(0.0, 0.22, high));
	vec3 fc = flash.x < 0.5 ? vec3(1.0, 0.50, 0.28) : (flash.x < 1.5 ? vec3(0.35, 0.65, 1.0) : vec3(1.0, 0.85, 0.5));
	float plain = flash.x < 0.5 ? 0.30 : 1.0; // a common blow lights the edge of a man, it does not paint him; only magic does
	ALBEDO = mix(al, fc, flash.y * 0.34 * plain * (1.0 - calm)); AO = occ; AO_LIGHT_AFFECT = 0.55; ROUGHNESS = mix(clamp(o.g * 0.9 + 0.22, 0.5, 1.0), clamp(o.g + 0.10, 0.38, 0.7), o.b); METALLIC = o.b * 0.9; SPECULAR = 0.35;
	vec3 up_n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; float sky = 0.5 + 0.5 * up_n.y; occ *= mix(0.64, 1.0, sky); ALBEDO *= mix(vec3(0.86, 0.84, 0.90), vec3(1.0), smoothstep(0.15, 0.75, sky)); AO = occ;
	ALBEDO *= mix(vec3(1.0), mix(vec3(0.50, 0.55, 0.62), who > 5.5 ? vec3(0.47, 0.39, 0.29) : vec3(0.34, 0.35, 0.38), step(4.5, who)), o.b); ROUGHNESS = mix(ROUGHNESS, clamp(o.g * 0.95 + 0.02, 0.30, 0.62), o.b); // steel: dark and cool, bright only where the sun strikes it
	float ru = o.b * smoothstep(0.50, 0.66, texture(wear, rest * vec2(2.1, 1.7) + who * 0.47).r); ALBEDO = mix(ALBEDO, vec3(0.085, 0.048, 0.028), ru * 0.62); ROUGHNESS = mix(ROUGHNESS, 0.88, ru); METALLIC *= 1.0 - 0.6 * ru; // rust and old grease in patches, his own on each man
	float wr = texture(wear, rest * vec2(0.9, 0.55) + who * 0.13).r; wr = light ? wr * 0.65 + 0.175 : wr * 0.65 + texture(wear, rest * 3.1 + who * 0.31).r * 0.35; ALBEDO *= mix(1.0, 0.62 + 0.80 * wr, 0.35 + 0.65 * max(dyed, bl)); // sun-faded and soiled patches, different on each man
	ROUGHNESS = mix(ROUGHNESS, 0.62, skin); vec3 blood = skin * al * vec3(0.17, 0.10, 0.075) * (0.4 + 0.6 * sky) + (1.0 - skin) * (1.0 - 0.6 * o.b) * al * vec3(0.075, 0.080, 0.100) * mix(0.55, 1.0, spot.a); // light that has passed through skin keeps its shadows warm, never black
	if (!light) { // too fine to see on a far soldier, about thirty pixels tall
		// hanging wool: folds that run down the skirt, deeper towards the hem, and a hem that has dragged through dust
		float wool = max(dyed, bl), hang = wool * smoothstep(0.66, 0.42, rest.y), threads = fwidth(rest.y * 95.0);
		if (hang > 0.0) {
			float an = atan(ring.x, ring.y); float fold = sin(an * 12.0 + who * 1.9 + 1.3 * sin(an * 3.0 + who)); float dust = wool * smoothstep(0.40, 0.27, rest.y + 0.05 * (wr - 0.5));
			ALBEDO *= 1.0 + hang * (0.34 * fold - 0.12); ALBEDO = mix(ALBEDO, vec3(0.150, 0.120, 0.090), dust * 0.42);
		}
		ALBEDO *= mix(1.0, 0.90 + 0.20 * step(0.5, fract(rest.y * 95.0 + rest.x * 95.0)), wool * 0.5 * (1.0 - smoothstep(0.2, 0.6, threads))); // coarse weave, only where it is large enough to see
		NORMAL_MAP = texture(t_normal, UV).rgb; NORMAL_MAP_DEPTH = 0.8;
	}
	ALBEDO *= mix(vec3(0.50, 0.54, 0.62), vec3(1.0), spot.a); vec3 bounce = al * spot.rgb * (1.0 - sky) * smoothstep(1.7, 0.0, high) * (0.25 + 0.75 * spot.a) * (1.0 - o.b);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = (al + 0.02) * lamp_l * 1.6 + blood + bounce * 1.1 + rim_col * f * 0.30 * al * occ + fc * flash.y * mix(0.10 * plain * plain + f * mix(0.55, 0.30, plain), f * 0.35, calm) + glow * f * 0.30 + lift * (al * (0.45 + 0.55 * sky) + vec3(0.30, 0.27, 0.22) * f * (0.3 + 0.7 * sky) * spot.a);
}
