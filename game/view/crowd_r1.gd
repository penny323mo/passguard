class_name CrowdR1 extends Node3D
## Baseline: one Skeleton3D, skinned mesh and AnimationPlayer per unit, using the same meshes, clips and textures.
var assets: Array; var an: AnimState; var pool: Dictionary = {}; var node: Array = []; var cur: Array[String] = []; var g := PackedInt32Array(); var us_anim := 0.0; var us_write := 0.0; var libs := []; var mats := []; var lod := 1
func _init(a: Array, lod_ := 1) -> void:
	assets = a; lod = lod_; an = AnimState.new(a); node.resize(Sim.MAXU); cur.resize(Sim.MAXU); g.resize(Sim.MAXU); g.fill(-1)
	for A: UnitAssets in a:
		var lib := AnimationLibrary.new()
		for c: String in A.clips:
			var m: Dictionary = A.clips[c]; var an_ := Animation.new(); an_.length = (int(m.frames) - 1) / float(m.fps); an_.loop_mode = Animation.LOOP_LINEAR if m.loop else Animation.LOOP_NONE
			for b in A.nb:
				var tp := an_.add_track(Animation.TYPE_POSITION_3D); an_.track_set_path(tp, NodePath("S:b%d" % b)); var tr := an_.add_track(Animation.TYPE_ROTATION_3D); an_.track_set_path(tr, NodePath("S:b%d" % b))
				for f in int(m.frames): var x := A.xform(int(m.start) + f, b); an_.position_track_insert_key(tp, f / float(m.fps), x.origin); an_.rotation_track_insert_key(tr, f / float(m.fps), x.basis.orthonormalized().get_rotation_quaternion())
			lib.add_animation(c, an_)
		libs.append(lib); var mt := StandardMaterial3D.new(); mt.albedo_texture = load("res://assets/units/%s_albedo.png" % A.name); mt.orm_texture = null; mt.normal_enabled = true; mt.normal_texture = load("res://assets/units/%s_normal.png" % A.name); mt.roughness_texture = load("res://assets/units/%s_orm.png" % A.name); mt.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; mt.metallic = 0.75; mt.metallic_texture = mt.roughness_texture; mt.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mats.append(mt); pool[libs.size() - 1] = []
func _make(k: int) -> Node3D:
	var A: UnitAssets = assets[k]; var r := Node3D.new(); var sk := Skeleton3D.new(); sk.name = "S"; var skin := Skin.new()
	for b in A.nb: sk.add_bone("b%d" % b); sk.set_bone_rest(b, Transform3D()); skin.add_bind(b, Transform3D())
	r.add_child(sk)
	for l in [lod, 2]:
		var mi := MeshInstance3D.new(); mi.mesh = A.lods[l]; mi.skin = skin; mi.material_override = mats[k]; sk.add_child(mi); mi.skeleton = NodePath(".."); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if l == lod else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var ap := AnimationPlayer.new(); ap.name = "A"; ap.add_animation_library("", libs[k]); r.add_child(ap); add_child(r); return r
func refresh(s: Sim, alpha: float, dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	for i in s.n:
		if not s.used[i]:
			if node[i] != null: var o: Array = node[i]; o[0].visible = false; o[0].get_node("A").stop(); pool[o[1]].append(o[0]); node[i] = null
			continue
		var k := s.kind[i]
		if node[i] != null and g[i] != s.gen[i]: var o: Array = node[i]; o[0].visible = false; pool[o[1]].append(o[0]); node[i] = null
		if node[i] == null: node[i] = [pool[k].pop_back() if not pool[k].is_empty() else _make(k), k]; node[i][0].visible = true; g[i] = s.gen[i]; cur[i] = ""
		var r: Node3D = node[i][0]; var w := an.want(s, i); var ap: AnimationPlayer = r.get_node("A")
		if cur[i] != w or s.st[i] == Sim.St.ATTACK and s.st_t[i] < 0.02: cur[i] = w; ap.play(w, 0.12, s.spd[i] / (float(assets[k].clips[w].events.speed) * float(s.K[k].scale)) if w == "walk" else 1.0)
		var sc: float = s.K[k].scale; r.transform = Transform3D(Basis(Vector3.UP, lerp_angle(s.pyaw[i], s.yaw[i], alpha)).scaled(Vector3(sc, sc, sc)), Vector3(lerpf(s.px[i], s.x[i], alpha), 0.0, -lerpf(s.pd[i], s.d[i], alpha)))
	us_anim = Time.get_ticks_usec() - t0
