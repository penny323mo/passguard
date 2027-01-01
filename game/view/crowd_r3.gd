class_name CrowdR3 extends Node3D
var murk := {} ## squads the night hides (PG-REQ-348)
## GPU crowd: one MultiMesh per unit type, bones read from a texture. A lighter LOD casts the shadows.
var assets: Array; var an: AnimState; var mm: Array = []; var buf: Array = []; var far: Array = []; var far_from := 7.0; var lod := 1; var thrown := PackedFloat32Array(); var us_anim := 0.0; var us_write := 0.0
var tint: Array = [Color(1,1,1), Color(1,1,1), Color(1,1,1), Color(0.80,0.84,0.90), Color(0.92,0.86,0.82), Color(0.94,0.90,0.86), Color(1,1,1), Color(1,1,1), Color(1,1,1), Color(1,1,1), Color(1,1,1), Color(1,1,1), Color(0.96,0.94,0.90)]
var star := -1 ## the man the player leads himself, drawn a little larger
var mixed := false ## both sides field the same kinds: every man is dyed by his side, not by his kind
var slots := 0 ## kinds 0 to 6, then the element archer without and with each element, then the peasant
const CLOTH := [Color(0.20, 0.24, 0.33), Color(0.12, 0.27, 0.36), Color(0.27, 0.165, 0.045), Color(0.33, 0.065, 0.03), Color(0.17, 0.08, 0.28)] ## dyed wool, deep: the light comes from the magic, not from the coat
const GLOW := [Color.BLACK, Color(0.10, 0.45, 0.80), Color(0.75, 0.50, 0.08), Color(0.85, 0.22, 0.04), Color(0.42, 0.12, 0.85)]
const FINE := [Sim.Kind.LANCER, Sim.Kind.GIANT, Sim.Kind.GENERAL] ## few on the field and large on screen: the finest mesh
static var cheap := true ## simpler skinning for shadows and far soldiers
static var mid := 1 ## mesh of ordinary soldiers near the wall
func _init(a: Array, lod_ := 1, shadow_lod := 2) -> void:
	var fn := FastNoiseLite.new(); fn.seed = 9; fn.frequency = 0.03; fn.fractal_octaves = 5; var im := fn.get_seamless_image(128, 128); im.generate_mipmaps(); var wear := ImageTexture.create_from_image(im)
	_contact(); assets = a; an = AnimState.new(a); lod = lod_; thrown.resize(Sim.MAXU)
	tex_wear = wear; base = lod_; dark = shadow_lod; for k in 13: _slot(k, a[mini(k, 7) if k != 12 else Sim.Kind.PEASANT])
var tex_wear: Texture2D; var base := 1; var dark := 2; var guests := {} ## name -> which slot
func guest(n: String, moves: String) -> int: ## somebody who is met only in the campaign: his body is loaded when he is first needed
	if guests.has(n): return guests[n]
	while assets.size() < slots: assets.append(null)
	var A := UnitAssets.new(n, false, moves); assets.append(A); tint.append(Color.WHITE); guests[n] = slots; _slot(slots, A); return guests[n]
func _slot(k: int, A: UnitAssets) -> void:
		slots += 1; var wear := tex_wear; var lod_ := base; var shadow_lod := dark; var ma := ShaderMaterial.new(); ma.shader = load("res://shaders/crowd.gdshader"); ma.set_shader_parameter("bones", A.tex); ma.set_shader_parameter("wear", wear); A.textures(ma); ma.set_shader_parameter("rim_col", Color(0.55, 0.7, 1.0) if k < 3 or k > 6 else Color(1.0, 0.72, 0.5)); var pair := []
		ma.set_shader_parameter("hooded", k == 0 or k > 6 and k < 12)
		if k > 6 and k < 12: ma.set_shader_parameter("cloth", CLOTH[k - 7]); ma.set_shader_parameter("glow", GLOW[k - 7])
		var lm: ShaderMaterial = ma.duplicate(); lm.set_shader_parameter("light", true); mats.append_array([ma, lm])
		for l in [lod_ if k in FINE or k >= Sim.Kind.HERO else mid, shadow_lod, 2]: # near bodies, shadows, far bodies
			var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = A.shade if pair.size() == 1 and l == 2 else A.lods[l]; m.instance_count = Sim.MAXU; m.visible_instance_count = 0; m.custom_aabb = AABB(Vector3(-8, -2, -31), Vector3(16, 8, 41)); var n := MultiMeshInstance3D.new(); n.multimesh = m; n.material_override = ma if pair.is_empty() or not cheap else lm
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if pair.size() != 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; add_child(n); pair.append(m)
		mm.append(pair); var b := PackedFloat32Array(); b.resize(Sim.MAXU * 20); buf.append(b); far.append(b.duplicate())

var mats: Array[ShaderMaterial] = []
var under := MultiMesh.new(); var ub := PackedFloat32Array() ## contact shadows, one flat patch per body
func _contact() -> void:
	var q := PlaneMesh.new(); q.size = Vector2.ONE; under.transform_format = MultiMesh.TRANSFORM_3D; under.use_colors = true; under.mesh = q; under.instance_count = Sim.MAXU; under.visible_instance_count = 0; under.custom_aabb = AABB(Vector3(-8, -1, -31), Vector3(16, 4, 36)); ub.resize(Sim.MAXU * 16)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/contact.gdshader"); m.render_priority = -1; var n := MultiMeshInstance3D.new(); n.multimesh = under; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
func _patch(j: int, px: float, pz: float, w: float, a: float) -> void:
	var o := j * 16; ub[o] = w; ub[o+3] = px; ub[o+5] = 1.0; ub[o+7] = 0.016; ub[o+10] = w; ub[o+11] = pz; ub[o+15] = a
func sides(attack: bool) -> void:
	for m in mats: m.set_shader_parameter("swap", 1.0 if attack else 0.0)
var stood := {}
func stand_on(lit: Dictionary) -> void: ## soldiers darken under the painted trees and take a little warm light back from the road
	if is_same(lit, stood): return
	stood = lit
	for m in mats: for k in lit: m.set_shader_parameter(k, lit[k])
func lift(v: float) -> void:
	for m in mats: m.set_shader_parameter("lift", v)
func calm(on: bool) -> void:
	for m in mats: m.set_shader_parameter("calm", 1.0 if on else 0.0)
var eye := Vector3(0, 12, 6)
## The river is only painted on the ground, which hides whatever is under it: a point below is drawn where the eye sees it, on the painting (w = how much smaller).
static func below(from: Vector3, p: Vector3) -> Vector4:
	if p.y >= 0.0: return Vector4(p.x, p.y, p.z, 1.0)
	var k := from.y / (from.y - p.y); var q := from + (p - from) * k; return Vector4(q.x, 0.02, q.z, k)
var riders: Array = [] ## men who are only looked at and are no part of the war, such as the crew of a boat: [transform, kind, clip, seconds into it, of the other side]
func _riders(cnt: Array) -> void:
	for q: Array in riders:
		var k: int = 12 if q[1] == Sim.Kind.PEASANT else q[1]; if cnt[k] >= Sim.MAXU: continue
		var o: int = cnt[k] * 20; cnt[k] += 1; var b: PackedFloat32Array = buf[k]; var T: Transform3D = q[0]; var c: Dictionary = (assets[q[1]] as UnitAssets).clips[q[2]]; var fr := float(q[3]) * float(c.fps); var last := float(c.frames - 1); var row := float(c.start) + (fposmod(fr, last) if c.loop else clampf(fr, 0.0, last))
		for j in 3: b[o + j * 4] = T.basis.x[j]; b[o + j * 4 + 1] = T.basis.y[j]; b[o + j * 4 + 2] = T.basis.z[j]; b[o + j * 4 + 3] = T.origin[j]
		b[o+12] = tint[k].r; b[o+13] = tint[k].g; b[o+14] = tint[k].b; b[o+15] = row - floorf(row); b[o+16] = floorf(row); b[o+17] = floorf(row); b[o+18] = 2.0 * (8.0 if mixed and (int(q[1]) < Sim.Kind.LIGHT) == bool(q[4]) else 0.0); b[o+19] = 0.0
func refresh(s: Sim, alpha: float, dt: float) -> void:
	if is_inside_tree() and get_viewport().get_camera_3d(): eye = get_viewport().get_camera_3d().global_position
	var t0 := Time.get_ticks_usec()
	for i in s.n:
		if s.used[i]: an.update(s, i, dt)
	var bodies := 0
	var t1 := Time.get_ticks_usec(); var cnt := []; cnt.resize(slots); cnt.fill(0); var fcnt := cnt.duplicate()
	var camp: Camp = s as Camp
	for i in s.n:
		if not s.used[i] or s.kind[i] == Sim.Kind.CATAPULT or s.veil[i] and s.foe[i] or not murk.is_empty() and murk.has(s.squad[i]): continue # the enemy in the high grass is not seen
		var k := s.kind[i]
		if an.skin.has(i): k = int(an.skin[i].kind)
		elif k == Sim.Kind.HERO: k += int(s.squads[s.squad[i]].el) + 1
		elif k == Sim.Kind.PEASANT: k = 12
		var tc: Color = an.skin[i].tint if an.skin.has(i) and an.skin[i].has("tint") else tint[k]; var way := int(s.squads[s.squad[i]].get("way", 0)) if s.squad[i] >= 0 and not s.foe[i] else 0; var red: bool = s.foe[i] == 1; if camp and camp.own[i] > 1: way = camp.own[i] + 3; red = false # players beyond the second wear the blue cloth, dyed anew
		if s.slow_t[i] > 0.0 and s.slow_k[i] < 0.0: tc = Color(1.14, 1.05, 0.84) # the war drum
		elif s.slow_t[i] > 0.0: tc = Color(0.55, 0.85, 1.45)
		elif s.burn_n[i] > 0: tc = Color(1.30, 0.80, 0.55)
		elif s.veil[i] == 2: tc = Color(tc.r * 0.80, tc.g * 0.88, tc.b * 1.0) # stealing through the dark
		elif s.veil[i]: tc = Color(tc.r * 0.62, tc.g * 0.78, tc.b * 0.50) # ours lie low in the shade of it
		var away := s.d[i] > far_from and s.kind[i] < Sim.Kind.GIANT; var b: PackedFloat32Array = far[k] if away else buf[k]; var o: int = (fcnt[k] if away else cnt[k]) * 20
		if away: fcnt[k] += 1
		else: cnt[k] += 1
		var h := float((i * 73 + s.gen[i] * 37) % 97) / 97.0
		var sc: float = an.size(s, i) * (0.925 + 0.15 * h) * (1.32 if i == s.lord else (1.28 if i == star else 1.0)); var y := lerp_angle(s.pyaw[i], s.yaw[i], alpha); var py := 0.0; var low := 1.0; var pitch := 0.0; var kd := s.kind[i]; var st := s.st[i]
		# looks only, the rules never see it: nobody stands exactly on the drill grid or faces exactly the same way
		var h2 := fmod(h * 11.3, 1.0) - 0.5; var h3 := fmod(h * 23.9, 1.0) - 0.5; var loose := 0.0 if kd == Sim.Kind.LANCER or kd == Sim.Kind.HERO else (0.035 if kd == Sim.Kind.GUARD else (0.17 if s.foe[i] else 0.08))
		if an.toil.has(i) and st == Sim.St.IDLE: y = an.toil[i]
		var time := s.tick * Sim.DT; y += h2 * loose * 2.2 + sin(time * (0.7 + h) + h * 40.0) * loose * 0.45
		if st == Sim.St.MOVE: pitch = (0.05 + 0.07 * h) * minf(1.0, s.st_t[i] * 4.0)
		elif st == Sim.St.DEAD: # hard blows throw the body: a short arc in the direction of the blow
			if s.st_t[i] < 0.034: thrown[i] = clampf(Vector2(s.kx[i], s.kd[i]).length() * 0.16 - 0.10, 0.0, 0.75)
			var u := clampf(s.st_t[i] / 0.46, 0.0, 1.0); py = thrown[i] * 4.0 * u * (1.0 - u); pitch = -thrown[i] * 1.1 * sin(u * PI)
		if camp: py += 0.89 * smoothstep(0.0, 1.0, camp.high[i])
		if st != Sim.St.DEAD and s.burn_n[i] <= 0 and s.flash[i] > 0.0: pitch -= s.flash[i] * s.flash[i] * (0.30 if kd < Sim.Kind.GIANT else 0.10); y += h2 * s.flash[i] * 0.5 # a blow rocks him back
		var c := cos(y) * sc; var n := sin(y) * sc; var cp := cos(pitch); var sp := sin(pitch)
		if an.cheer and an.glad(s, i) and kd < Sim.Kind.GIANT: py = 0.16 * absf(sin(time * (4.2 + h) + h * 9.0))
		if an.pose.has(i): py = an.pose[i].up; y = an.pose[i].yaw; pitch = an.pose[i].get("pitch", 0.0); cp = cos(pitch); sp = sin(pitch); c = cos(y) * sc; n = sin(y) * sc
		if s.st[i] == Sim.St.LIFT: py = 0.38 * minf(1.0, s.st_t[i] * 9.0)
		elif s.st[i] == Sim.St.DEAD and s.st_t[i] > Sim.CORPSE: var u := clampf((s.st_t[i] - Sim.CORPSE) / 0.6, 0.0, 1.0); low = lerpf(1.0, 0.06, smoothstep(0.0, 0.75, u)); py = -0.07 * u * u # the body settles flat before it goes under: no cloth is left standing out of the ground
		var ox := 0.0; var oz := 0.0
		if st == Sim.St.DEAD and s.sunk[i]: # over the wall of the bridge and down to the water
			var u := s.st_t[i] / Sim.SPLASH; var g := lerpf(s.x[i], 3.75 * (1.0 if s.sunk[i] == 2 else -1.0), minf(u, 1.0)); var f := below(eye, Vector3(g, 2.6 * u - 4.15 * u * u, -s.d[i])); low = 1.0
			if u >= 1.0: f.w = 0.0001
			c *= f.w; n *= f.w; sc *= f.w; ox = f.x - s.x[i]; py = f.y; oz = f.z + s.d[i]; pitch = 2.6 * u; cp = cos(pitch); sp = sin(pitch)
		b[o] = c; b[o+1] = -n * sp; b[o+2] = n * cp; b[o+3] = lerpf(s.px[i], s.x[i], alpha) + h2 * loose + ox
		b[o+4] = 0.0; b[o+5] = sc * cp * low; b[o+6] = sc * sp * low; b[o+7] = py + Land.up(b[o+3], -lerpf(s.pd[i], s.d[i], alpha))
		b[o+8] = -n; b[o+9] = -c * sp; b[o+10] = c * cp; b[o+11] = -lerpf(s.pd[i], s.d[i], alpha) + h3 * loose + oz
		var up := clampf(1.0 - py * 1.8, 0.0, 1.0); _patch(bodies, b[o+3], b[o+11], sc * (0.95 if st != Sim.St.DEAD else 1.25), 0.80 * up * (1.0 if st != Sim.St.DEAD else clampf(1.0 - (s.st_t[i] - Sim.CORPSE) / 0.5, 0.0, 1.0))); bodies += 1
		var v := 0.80 + 0.32 * fmod(h * 7.1, 1.0); b[o+12] = v * tc.r + 4.0 * way; b[o+13] = v * tc.g; b[o+14] = v * tc.b; b[o+15] = an.row[i] - floorf(an.row[i])
		b[o+16] = floorf(an.row[i]); b[o+17] = roundf(an.prev_row[i]); b[o+18] = an.fade[i] + 2.0 * (floorf(fmod(h * 5.7, 1.0) * 8.0) + (8.0 if mixed and k < 13 and (s.kind[i] < Sim.Kind.LIGHT or s.kind[i] == Sim.Kind.HERO) == red else 0.0)); b[o+19] = minf(0.99, s.flash[i])
	_riders(cnt)
	under.visible_instance_count = bodies
	if bodies > 0: under.buffer = ub
	for k in slots:
		mm[k][0].visible_instance_count = cnt[k]; mm[k][2].visible_instance_count = fcnt[k]; mm[k][1].visible_instance_count = cnt[k] + fcnt[k]
		if cnt[k] > 0: mm[k][0].buffer = buf[k]
		if fcnt[k] > 0: mm[k][2].buffer = far[k]
		if cnt[k] + fcnt[k] > 0: # every body casts a shadow
			var all: PackedFloat32Array = buf[k]
			for q in fcnt[k] * 20: all[cnt[k] * 20 + q] = far[k][q]
			mm[k][1].buffer = all
	us_anim = t1 - t0; us_write = Time.get_ticks_usec() - t1
