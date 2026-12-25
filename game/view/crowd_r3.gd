class_name CrowdR3 extends Node3D
## GPU crowd: one MultiMesh per unit type, bones read from a texture. A lighter LOD casts the shadows.
var assets: Array; var an: AnimState; var mm: Array = []; var buf: Array = []; var lod := 1; var us_anim := 0.0; var us_write := 0.0
var tint: Array = [Color(1,1,1), Color(1,1,1), Color(1,1,1), Color(0.80,0.84,0.90), Color(0.92,0.86,0.82), Color(0.94,0.90,0.86)]
func _init(a: Array, lod_ := 1, shadow_lod := 2) -> void:
	assets = a; an = AnimState.new(a); lod = lod_
	for k in a.size():
		var A: UnitAssets = a[k]; var ma := ShaderMaterial.new(); ma.shader = load("res://shaders/crowd.gdshader"); ma.set_shader_parameter("bones", A.tex); A.textures(ma); ma.set_shader_parameter("rim_col", Color(0.55, 0.7, 1.0) if k < 3 else Color(1.0, 0.72, 0.5)); var pair := []
		for l in [lod_, shadow_lod]:
			var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = A.lods[l]; m.instance_count = Sim.MAXU; m.visible_instance_count = 0; m.custom_aabb = AABB(Vector3(-6, -2, -24), Vector3(12, 8, 34)); var n := MultiMeshInstance3D.new(); n.multimesh = m; n.material_override = ma
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if pair.is_empty() else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; add_child(n); pair.append(m)
		mm.append(pair); var b := PackedFloat32Array(); b.resize(Sim.MAXU * 20); buf.append(b)

func refresh(s: Sim, alpha: float, dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	for i in s.n:
		if s.used[i]: an.update(s, i, dt)
	var t1 := Time.get_ticks_usec(); var cnt := [0, 0, 0, 0, 0, 0]
	for i in s.n:
		if not s.used[i]: continue
		var k := s.kind[i]; var b: PackedFloat32Array = buf[k]; var o: int = cnt[k] * 20; cnt[k] += 1; var h := float((i * 73 + s.gen[i] * 37) % 97) / 97.0
		var sc: float = s.K[k].scale * (0.955 + 0.09 * h); var y := lerp_angle(s.pyaw[i], s.yaw[i], alpha); var c := cos(y) * sc; var n := sin(y) * sc; var py := 0.0
		if s.st[i] == Sim.St.LIFT: py = 0.38 * minf(1.0, s.st_t[i] * 9.0)
		elif s.st[i] == Sim.St.DEAD: py = -0.42 * clampf((s.st_t[i] - Sim.CORPSE) / 0.6, 0.0, 1.0)
		b[o] = c; b[o+1] = 0.0; b[o+2] = n; b[o+3] = lerpf(s.px[i], s.x[i], alpha)
		b[o+4] = 0.0; b[o+5] = sc; b[o+6] = 0.0; b[o+7] = py
		b[o+8] = -n; b[o+9] = 0.0; b[o+10] = c; b[o+11] = -lerpf(s.pd[i], s.d[i], alpha)
		var v := 0.90 + 0.18 * h; b[o+12] = v * tint[k].r; b[o+13] = v * tint[k].g; b[o+14] = v * tint[k].b; b[o+15] = an.row[i] - floorf(an.row[i])
		b[o+16] = floorf(an.row[i]); b[o+17] = roundf(an.prev_row[i]); b[o+18] = an.fade[i]; b[o+19] = minf(0.99, s.flash[i])
	for k in 6:
		for m: MultiMesh in mm[k]:
			m.visible_instance_count = cnt[k]
			if cnt[k] > 0: m.buffer = buf[k]
	us_anim = t1 - t0; us_write = Time.get_ticks_usec() - t1
