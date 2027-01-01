shader_type spatial;
render_mode fog_disabled, specular_disabled, ambient_light_disabled;
// The field was drawn beforehand by a path tracer from the game's own viewpoint. Here it is thrown back on the ground from that viewpoint;
// only the shade of moving things is worked out live. The second picture says how much of the light is left where the sun does not reach.
#include "res://shaders/lamps.gdshaderinc"
uniform sampler2D plate : filter_linear_mipmap, repeat_disable; uniform sampler2D dusk : filter_linear_mipmap, repeat_disable; uniform mat4 lens; uniform float gain = 1.55; uniform float live = 1.0; uniform float aged = 0.0; uniform float paved = 0.0; uniform float stream = 0.0; uniform vec4 bed = vec4(14.0, 0.0, 0.0, 1.0); uniform float broad = 1.0;/* bed: the middle of the river, how aslant, how bent, how wide; broad: how much wider than a valley the field is */ uniform float winter = 0.0; uniform float earth = 0.0; uniform sampler2D noise : filter_linear_mipmap; uniform vec3 tone = vec3(1.0);
// the hour and the weather: colour of the sun and of the sky, how far clouds soften painted shade, wet ground, and mist (a = how thick at the far end)
uniform vec4 hold = vec4(0.0, 3.0, 2.0, 5.0); /* where our own keep stands (middle, half size): its roofs stay blue in the snow */ uniform vec3 sunny = vec3(1.0); uniform vec3 heaven = vec3(1.0); uniform float veil = 0.0; uniform float soak = 0.0; uniform vec4 haze = vec4(0.0); uniform float into = -1.0; uniform float soothe = 0.0; uniform float mute = 0.0; /* how much of its colour the land loses in this light (PG-REQ-347) */ uniform float clouded = 0.0; /* open country: how dark the shade of passing clouds is, and how much the grass bows (PG-REQ-346) */ // the strategy mode: tufts far below must not read as black spots
varying vec4 q; varying vec3 wp; varying vec3 sunlit; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; q = lens * vec4(wp, 1.0); wn = mat3(MODEL_MATRIX) * NORMAL; }
void fragment() {
	vec2 uv = q.xy / q.w * vec2(0.5, -0.5) + 0.5; float wood = smoothstep(3.3, 4.6, abs(wp.x) / broad); float t = TIME * 1.1 + wp.x * 1.7 + wp.z * 1.3;
	uv += vec2(sin(t) + 0.5 * sin(t * 2.3 + wp.z), 0.5 * cos(t * 0.8)) * 0.0007 * wood; // leaves stir, the road does not
	uv = 1.0 - abs(1.0 - abs(uv)); // beyond the edge of the picture the wood goes on, mirrored
	vec3 c = texture(plate, uv).rgb;
	if (soothe > 0.0) {
		vec3 m = textureLod(plate, uv, 5.0).rgb; float dark = smoothstep(0.92, 0.55, dot(c, vec3(0.3, 0.6, 0.1)) / max(dot(m, vec3(0.3, 0.6, 0.1)), 0.02)); float lawn = smoothstep(1.02, 1.10, m.g / (m.r + 0.002)) * smoothstep(6.9, 6.2, abs(wp.x)) * smoothstep(-27.6, -26.6, wp.z);
		c = mix(c, m * vec3(0.90, 0.94, 0.86), soothe * dark * lawn);
	} vec3 l = c * c * 1.6 * gain; float y = dot(l, vec3(0.3, 0.6, 0.1)); l = mix(vec3(y), l, 0.84) * tone * pow(max(y, 0.004) / 0.42, -0.30); l *= mix(vec3(1.0), vec3(1.95, 2.10, 2.40), exp(-y * 22.0)); l += vec3(0.0035, 0.0045, 0.0060); float slate = smoothstep(1.5, 2.6, l.b / (l.r + 0.004)) * smoothstep(0.010, 0.035, l.b); l = mix(l, vec3(0.60, 0.70, 0.88) * dot(l, vec3(0.30, 0.45, 0.30)) * 1.05, slate * 0.90); // blue roofs and banners: weathered slate and faded cloth // open shade is lit by the sky: cool and dim, never black
	float clay = smoothstep(1.9, 2.9, l.r / (l.g + 0.004)) * smoothstep(0.02, 0.07, l.r); l = mix(l, vec3(0.92, 0.50, 0.36) * dot(l, vec3(0.42, 0.40, 0.18)) * 1.25, clay * 0.80); // red roofs: old fired clay
	if (soothe > 0.0) { float g = dot(l, vec3(0.3, 0.6, 0.1)); l = mix(vec3(g), l, 1.10) * pow(clamp(g / 0.30, 0.12, 1.12), 0.48); l = max(l, vec3(0.0));
		float turf = smoothstep(0.80, 1.02, l.g / (l.r + 0.002)) * smoothstep(1.2, 2.0, l.g / (l.b + 0.002)); g = dot(l, vec3(0.3, 0.6, 0.1)); float dry = texture(noise, wp.xz * 0.055 + 0.4).r, tuft = texture(noise, wp.zx * 0.31).r;
		vec3 s = mix(vec3(g), l, 0.74) * mix(vec3(0.83, 0.80, 0.64), vec3(0.98, 0.88, 0.74), smoothstep(0.20, 0.80, dry)) * mix(0.92, 1.05, smoothstep(0.25, 0.75, tuft)); l = mix(l, s, turf); // pasture, not a painted lawn: olive, and drier in some places than in others
	} // seen from so high up, walls and hollows need their depth back
	if (winter > 0.0) { float g = dot(l, vec3(0.3, 0.6, 0.1)); l = mix(l, g * vec3(0.95, 1.0, 1.07), winter * 0.92 * smoothstep(1.05, 1.40, l.b / (l.r + 0.004)) * (soothe > 0.0 && abs(wp.x - hold.x) < hold.z && abs(wp.z - hold.y) < hold.w ? 1.0 - smoothstep(1.30, 1.60, l.b / (l.r + 0.004)) : 1.0)); l *= 1.0 - 0.16 * winter * smoothstep(0.45, 0.95, g); } // shade on snow is grey-blue, and sunlit snow keeps its grain
	if (aged > 0.0) { // our stone has stood in the rain: damp and moss at the foot, streaks under the battlements, lichen on what faces the sky
		vec3 n = normalize(wn); float up = clamp(n.y, 0.0, 1.0), side = 1.0 - up; float along = wp.x + wp.z * 0.7; float roof = max(clay, slate); float leaf = smoothstep(1.02, 1.18, l.g / (l.r + 0.002)); // twigs hanging before the wall stay as they are
		float mid = texture(noise, vec2(along, wp.y + wp.z * up) * 0.45).r, big = texture(noise, wp.xz * 0.11 + wp.y * 0.07).r, run = texture(noise, vec2(along * 0.9, wp.y * 0.16)).r;
		float g = dot(l, vec3(0.3, 0.6, 0.1)); vec3 s = l * mix(vec3(0.80, 0.84, 0.90), vec3(1.16, 1.09, 0.98), smoothstep(0.32, 0.68, big));
		s *= 1.0 - 0.30 * side * smoothstep(0.50, 0.72, run) * smoothstep(0.35, 0.60, big); float foot = side * (1.0 - smoothstep(0.05, 0.60, wp.y + (mid - 0.5) * 0.7)); s = mix(s, g * vec3(0.78, 0.78, 0.56), foot * 0.55);
		float li = smoothstep(0.50, 0.66, mid * 0.65 + big * 0.35 + up * 0.05) * (0.30 + 0.50 * up); s = mix(s, g * vec3(1.08, 1.08, 0.84), li * 0.8); l = mix(l, s, aged * (1.0 - 0.7 * roof) * (1.0 - leaf));
	}
	if (stream > 1.5) { // the deep river under the bridge: long swells, glints on the crests, white water where the piers part it
		float s = smoothstep(2.9, 3.4, abs(wp.x)) * smoothstep(-3.6, -4.6, wp.z) * smoothstep(1.15, 1.75, l.b / (l.r + 0.004)); vec2 v = wp.xz * vec2(0.13, 0.42);
		float a1 = texture(noise, v + vec2(-TIME * 0.030, TIME * 0.006)).r, a2 = texture(noise, v * 2.3 + vec2(-TIME * 0.062, -TIME * 0.011)).r, slow = texture(noise, wp.xz * 0.05 + vec2(-TIME * 0.012, 0.0)).r; float swell = a1 * 0.6 + a2 * 0.4;
		l = mix(l, l * mix(0.62, 1.30, smoothstep(0.30, 0.68, swell)) * vec3(1.0, 0.98, 0.94), s); l += s * vec3(0.13, 0.16, 0.165) * smoothstep(0.57, 0.66, swell) * smoothstep(0.35, 0.60, slow);
		l = mix(l, dot(l, vec3(0.3, 0.6, 0.1)) * vec3(0.84, 1.04, 1.06), s * 0.55);
		float pier = 1.0 - smoothstep(0.0, 0.9, abs(mod(-wp.z - 6.55 + 2.3, 4.6) - 2.3)); float lap = 1.0 - smoothstep(0.0, 1.0, abs(abs(wp.x) - 4.3)); l += s * pier * lap * vec3(0.15, 0.17, 0.17) * smoothstep(0.46, 0.62, a2 * 0.7 + a1 * 0.3);
	} else if (stream > 0.0) { // a living river: it runs along its bed, dark in the middle, clear over the gravel near the banks, and laps at them
		float mid = bed.x + bed.y * wp.x + bed.z * sin(wp.x * 0.5); float lean = bed.y + bed.z * 0.5 * cos(wp.x * 0.5); float across = (-wp.z - mid) / sqrt(1.0 + lean * lean); float along = wp.x * sqrt(1.0 + bed.y * bed.y) + (-wp.z - mid) * bed.y / sqrt(1.0 + bed.y * bed.y);
		float o = abs(across) / bed.w; if (o < 1.45) { float s = stream * (1.0 - smoothstep(1.10, 1.40, o)) * smoothstep(0.80, 1.10, l.b / (l.r + 0.004)) * (1.0 - smoothstep(0.10, 0.22, l.g));
		vec3 near = textureLod(plate, uv, 2.6).rgb, wider = textureLod(plate, uv, 4.4).rgb; float bank = 1.0 - smoothstep(0.92, 1.06, (near.b / (near.r + 0.01) * 0.5 + wider.b / (wider.r + 0.01) * 0.5)); // 1 where the painted water ends, wherever the eye sees it end
		vec2 v = vec2(along, across); vec2 bent = (texture(noise, v * 0.10 + vec2(-TIME * 0.010, 0.3)).rg - 0.5) * 0.9; v += bent; // one pace for the whole river: were the middle faster, the picture would shear a little more every second
		float a1 = texture(noise, v * vec2(0.17, 0.34) - vec2(TIME * 0.042, 0.0)).r, a2 = texture(noise, v * vec2(0.43, 0.71) + vec2(-TIME * 0.088, TIME * 0.012)).r, a3 = texture(noise, v * vec2(1.25, 1.55) + vec2(-TIME * 0.21, -TIME * 0.035)).r;
		float swell = a1 * 0.50 + a2 * 0.32 + a3 * 0.18; float deep = (1.0 - smoothstep(0.35, 1.05, o + (a1 - 0.5) * 0.30)) * (1.0 - 0.8 * bank);
		vec3 even = textureLod(plate, uv, 4.0).rgb; even = even * even * 1.6 * gain; float stone = clamp(dot(l, vec3(0.3, 0.6, 0.1)) / (dot(even, vec3(0.3, 0.6, 0.1)) + 0.01), 0.5, 1.5);
		vec3 w = mix(vec3(0.150, 0.185, 0.155) * mix(1.0, stone, 0.55), vec3(0.036, 0.084, 0.100), deep); // gravel seen through it, then depth
		w *= mix(0.72, 1.34, smoothstep(0.34, 0.66, swell)); float sheen = smoothstep(0.50, 0.70, swell); w += vec3(0.062, 0.084, 0.094) * sheen * mix(0.45, 1.0, deep);
		w += vec3(0.42, 0.44, 0.40) * smoothstep(0.655, 0.72, a3 * 0.55 + a2 * 0.45) * smoothstep(0.45, 0.62, a1); // the sun on single ripples
		float lap = bank + (a2 - 0.5) * 0.55 + 0.07 * sin(TIME * 0.9 + along * 1.7); w += vec3(0.17, 0.19, 0.18) * smoothstep(0.34, 0.62, lap) * smoothstep(0.40, 0.60, a3 * 0.6 + a1 * 0.4); // it breaks on the bank
		l *= 1.0 - 0.30 * stream * smoothstep(1.45, 1.10, o) * (1.0 - s) * smoothstep(0.02, 0.08, l.r); l = mix(l, w, s); } // the bank it wets is darker than the grass behind; nothing is reckoned far from the water
	}
	if (paved > 0.0) { // a castle yard: greyer stone, a worn track in the middle, puddle stains and moss between the slabs, so that no slab is seen twice
		float big = texture(noise, wp.xz * vec2(0.075, 0.052) + 0.31).r, mid = texture(noise, wp.xz * 0.23).r, small = texture(noise, wp.zx * 0.71).r; float yard = paved * (1.0 - smoothstep(2.7, 3.1, abs(wp.x)));
		float g = dot(l, vec3(0.3, 0.6, 0.1)); vec3 s = mix(vec3(g) * vec3(1.03, 1.0, 0.95), l, 0.55) * mix(vec3(0.90, 0.92, 0.93), vec3(1.10, 1.06, 0.98), smoothstep(0.15, 0.85, big));
		s *= mix(0.92, 1.06, smoothstep(0.25, 0.75, small)); s = mix(s, vec3(0.30) * (0.5 + 0.5 * s / 0.30), 0.35 * smoothstep(0.34, 0.60, g)); // the palest slabs are held back
		float wet = smoothstep(0.50, 0.78, mid * 0.7 + big * 0.3); s *= 1.0 - 0.15 * wet; float track = exp(-pow((abs(wp.x + (big - 0.5) * 0.8) - 0.75) * 2.6, 2.0)); s *= 1.0 + 0.10 * track;
		float gap = (1.0 - smoothstep(0.05, 0.20, g)) * smoothstep(0.42, 0.62, 1.0 - mid) * smoothstep(0.8, 2.4, abs(wp.x)); s = mix(s, g * vec3(0.85, 1.12, 0.55), gap * 0.45); l = mix(l, s, yard * (1.0 - clay));
	}
	if (earth > 0.0) { // a road that armies use: two wheel ruts, trodden damp earth between dry pale crowns, grass creeping in from the sides
		float big = texture(noise, wp.xz * vec2(0.085, 0.050) + 0.17).r, mid = texture(noise, wp.xz * vec2(0.30, 0.16)).r, small = texture(noise, wp.zx * 0.83).r; float x = wp.x + (big - 0.5) * 1.1; float g = dot(l, vec3(0.3, 0.6, 0.1));
		float soil = earth * smoothstep(1.02, 1.22, l.r / (l.g + 0.002)) * (1.0 - clay) * (1.0 - smoothstep(2.6, 3.4, abs(wp.x)));
		vec3 s = mix(vec3(g) * vec3(1.10, 0.99, 0.84), l, 0.70) * mix(vec3(0.80, 0.79, 0.78), vec3(1.10, 1.07, 1.02), smoothstep(0.22, 0.78, big));
		float rut = exp(-pow((abs(x) - 0.62) * 5.5, 2.0)) * smoothstep(0.30, 0.55, mid); s *= 1.0 - 0.30 * rut; s *= 1.0 - 0.20 * smoothstep(0.52, 0.74, mid * 0.6 + small * 0.4); // ruts, and earth still damp from the last rain
		float turf = smoothstep(1.5, 2.7, abs(x) + (small - 0.5) * 2.4 + (mid - 0.5) * 1.6); s = mix(s, g * vec3(0.74, 0.80, 0.42), turf * 0.55); l = mix(l, s, soil);
	}
	 float fine = texture(dusk, uv).r, soft = texture(dusk, uv, 2.5).r; float a = pow(max(mix(soft, fine, smoothstep(0.08, 0.25, abs(fine - soft))), 0.02), 0.62); // smooth on open ground, sharp where painted shade begins
	a = mix(a, 0.80, veil * smoothstep(0.10, 0.45, a)); float glint = 0.0; float road = 1.0 - smoothstep(2.5, 3.2, abs(wp.x) / broad); if (live < 0.5) road = 0.0;
	if (soak > 0.0 && broad > 1.5) { vec3 e = textureLod(plate, uv, 3.0).rgb; float red = e.r / (e.g + 0.004); road *= smoothstep(1.07, 1.17, red) * (1.0 - smoothstep(1.55, 1.80, red)) * smoothstep(1.0, 1.15, e.r / (e.b + 0.004)); } // open country: water stands on trodden earth only, never on grass, trees or the river
	if (soak > 0.0) { // rain darkens all it soaks; hollows of the road fill, show the sky and are ringed by drops
		float low = texture(noise, wp.xz * vec2(0.16, 0.11) + 0.63).r * 0.7 + texture(noise, wp.zx * 0.47).r * 0.3; float pool = soak * road * smoothstep(0.55, 0.70, low + (y - 0.18) * -0.25); l *= 1.0 - soak * mix(0.16, 0.26, road); l *= 1.0 - 0.45 * pool;
		vec2 c = wp.xz * 3.1; vec2 id = floor(c); float rnd = fract(sin(dot(id, vec2(12.9, 78.2))) * 437.5); float age = fract(TIME * 1.3 + rnd); vec2 mid2 = fract(c) - 0.5 - 0.22 * vec2(sin(rnd * 40.0), cos(rnd * 57.0)); float ring = 1.0 - smoothstep(0.0, 0.035, abs(length(mid2) - age * 0.26));
		glint = pool * pool * (0.075 + 0.16 * smoothstep(0.60, 0.80, low + 0.12 * sin(wp.x * 3.0 + wp.z * 1.3))) + ring * (1.0 - age) * road * soak * mix(0.05, 0.22, pool);
	}
	if (winter > 0.0 && broad > 1.5) { float g = dot(l, vec3(0.3, 0.6, 0.1)); l = mix(l, g * vec3(1.10, 0.99, 0.86), 0.72 * smoothstep(1.15, 1.60, l.r / (l.g + 0.004))); } // trodden earth in the snow is frozen mud, not clay
	if (mute > 0.0) l = mix(l, vec3(dot(l, vec3(0.3, 0.6, 0.1))), mute);
	float under = 1.0; if (clouded > 0.0) { // clouds go over the land with the wind, and the wind runs through the grass in long waves; roads, rock and roofs do not stir
		vec2 w = wp.xz * 0.018 - vec2(TIME * 0.0075, TIME * 0.0028); float n1 = texture(noise, w).r * 0.68 + texture(noise, w * 2.7 + 0.37).r * 0.32; under = 1.0 - clouded * smoothstep(0.47, 0.63, n1);
		float turf = smoothstep(0.92, 1.06, l.g / (l.r + 0.002)) * smoothstep(1.3, 2.0, l.g / (l.b + 0.002)); float wave = texture(noise, vec2(wp.x * 0.11 + wp.z * 0.05 - TIME * 0.085, wp.z * 0.045 - wp.x * 0.02)).r; l *= 1.0 + turf * clouded * 0.62 * (smoothstep(0.38, 0.68, wave) - 0.45);
	}
	float fogged = 0.0; if (haze.a > 0.0) { float away = broad > 1.5 ? 0.20 : clamp((wp.z * into - 1.0) / 13.0, 0.0, 1.0); /* open country: the eye travels, so mist lies in even banks */ float drift = texture(noise, wp.xz * 0.045 + vec2(TIME * 0.006, -TIME * 0.004)).r; fogged = clamp(haze.a * (0.12 + 0.88 * away) * (0.55 + 0.9 * drift), 0.0, 0.92); }
	ALBEDO = vec3(1.0); ROUGHNESS = 1.0;
	EMISSION = l * a * vec3(0.92, 0.98, 1.12) * heaven + glint * heaven * vec3(0.55, 0.62, 0.72) + (l * 0.8 + 0.03) * lamp_light(wp, vec3(0.0, 1.0, 0.0), 0.45); sunlit = l * (1.0 - a) * under * sunny * (1.0 - fogged); EMISSION = mix(EMISSION, haze.rgb, fogged);
}
void light() { DIFFUSE_LIGHT += sunlit * mix(1.0, clamp((ATTENUATION - 0.2) / 0.8, 0.0, 1.0), live) / PI; } // the sun lets a fifth through its shade for the soldiers; painted shade has none, so neither has theirs on the ground
