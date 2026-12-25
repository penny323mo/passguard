class_name BattleEnv extends Node3D
## Forest pass: ground blend, rocks, trees, undergrowth, gate wall, light. Fixed seed so that every run looks the same.
var grid_mat: ShaderMaterial; var sun: DirectionalLight3D; var rng := RandomNumberGenerator.new()
func tx(n: String) -> Texture2D: return load("res://assets/env/%s.jpg" % n)
func meshes(n: String) -> Dictionary:
	var r: Dictionary = {}; var s: Node = load("res://assets/env/%s.glb" % n).instantiate()
	for m in s.find_children("*", "MeshInstance3D", true, false): r[String(m.name)] = m.mesh
	s.free(); return r
func multi(mesh: Mesh, mat: Material, xf: Array, shadow := true) -> void:
	if xf.is_empty(): return
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = mesh; m.instance_count = xf.size()
	for i in xf.size(): m.set_instance_transform(i, xf[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = m; n.material_override = mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
func at(x: float, z: float, s: float, y := 0.0, tilt := 0.0) -> Transform3D: return Transform3D(Basis.from_euler(Vector3(rng.randf_range(-tilt, tilt), rng.randf() * TAU, rng.randf_range(-tilt, tilt))).scaled(Vector3.ONE * s), Vector3(x, y, z))
func _init() -> void:
	rng.seed = 20261225
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.10, 0.13, 0.09); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.70, 0.76, 0.86); e.ambient_light_energy = 0.50; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.18; e.tonemap_white = 5.0
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.45, 0.58, 0.80); sm.sky_horizon_color = Color(0.92, 0.86, 0.74); sm.ground_bottom_color = Color(0.30, 0.25, 0.18); sm.ground_horizon_color = Color(0.62, 0.54, 0.42); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_64; sky.process_mode = Sky.PROCESS_MODE_QUALITY; e.sky = sky; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_depth_begin = 20.0; e.fog_depth_end = 40.0; e.fog_light_color = Color(0.50, 0.55, 0.52); e.fog_density = 0.35; e.fog_sky_affect = 0.0; e.adjustment_enabled = true; e.adjustment_saturation = 0.98; e.adjustment_contrast = 1.08; we.environment = e; add_child(we)
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-52, 38, 0); sun.light_color = Color(1.0, 0.92, 0.78); sun.light_energy = 1.75; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 27.0; sun.shadow_bias = 0.03; sun.shadow_normal_bias = 0.8; sun.shadow_blur = 0.8; sun.shadow_opacity = 0.86; add_child(sun)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(20, 34); g.mesh = pm; g.position = Vector3(0, 0, -11); var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/ground.gdshader")
	for k: Array in [["path", "park_dirt"], ["soil", "brown_mud_leaves_01"], ["grass", "leafy_grass"]]: gm.set_shader_parameter(k[0] + "_d", tx(k[1] + "_diff_1k")); gm.set_shader_parameter(k[0] + "_n", tx(k[1] + "_nor_gl_1k"))
	var fn := FastNoiseLite.new(); fn.seed = 4; fn.frequency = 0.018; fn.fractal_octaves = 4; gm.set_shader_parameter("noise", ImageTexture.create_from_image(_seamless(fn))); g.material_override = gm; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
	_grid(); _castle(); _rocks(); _plants()
func _seamless(fn: FastNoiseLite) -> Image:
	var im := fn.get_seamless_image(256, 256); im.generate_mipmaps(); return im
func _grid() -> void:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(5, 2); m.mesh = p; m.position = Vector3(0, 0.012, -1); grid_mat = ShaderMaterial.new(); grid_mat.shader = load("res://shaders/grid.gdshader"); m.material_override = grid_mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
func _castle() -> void:
	var ms := meshes("castle"); var st := StandardMaterial3D.new(); st.albedo_texture = tx("rock_wall_08_diff_1k"); st.normal_enabled = true; st.normal_texture = tx("rock_wall_08_nor_gl_1k"); st.uv1_triplanar = true; st.uv1_world_triplanar = true; st.uv1_scale = Vector3.ONE * 0.55; st.roughness = 0.9; st.albedo_color = Color(1.05, 1.0, 0.94); st.vertex_color_use_as_albedo = true
	var rf := StandardMaterial3D.new(); rf.albedo_color = Color(0.16, 0.26, 0.46); rf.albedo_texture = tx("rock_wall_08_diff_1k"); rf.uv1_triplanar = true; rf.uv1_scale = Vector3.ONE * 1.3; rf.roughness = 0.7
	var wd := StandardMaterial3D.new(); wd.albedo_color = Color(0.42, 0.30, 0.20); wd.roughness = 0.8
	var fl: StandardMaterial3D = st.duplicate(); fl.albedo_color = Color(1.42, 1.34, 1.20); fl.uv1_scale = Vector3.ONE * 0.9
	for n: String in ms: var i := MeshInstance3D.new(); i.mesh = ms[n]; i.material_override = fl if n.begins_with("floor") else st if n.begins_with("stone") else (rf if n.begins_with("roof") else wd); i.position = Vector3(0, 0, 0.42); add_child(i)
func _rocks() -> void:
	for n: String in ["namaqualand_boulder_02", "rock_moss_set_01", "dead_tree_trunk"]:
		var ms := meshes(n); var m := StandardMaterial3D.new(); m.albedo_texture = tx(n + "_diff"); m.normal_enabled = true; m.normal_texture = tx(n + "_nor_gl"); m.roughness = 0.9; m.albedo_color = Color(1.25, 1.2, 1.1); var keys := ms.keys(); keys.sort(); var idx := 0
		for k: String in keys:
			var xf := []; var c := 9 if n.begins_with("nama") else (1 if n.begins_with("dead") else 7)
			for j in c:
				var side := -1.0 if (j + idx) % 2 else 1.0; var z := rng.randf_range(-19.0, -1.2); var big := rng.randf_range(0.8, 1.7) if n.begins_with("nama") else rng.randf_range(0.35, 1.0); xf.append(at(side * (3.0 + big * 0.40 + rng.randf() * 0.5), z, big, -0.08 * big, 0.12))
			if n.begins_with("dead"): xf = [Transform3D(Basis(Vector3.UP, 1.15).scaled(Vector3.ONE * 1.25), Vector3(3.55, -0.02, -7.4))]
			idx += 1; multi(ms[k], m, xf)
func _plants() -> void:
	var ms := meshes("foliage"); var at_: Texture2D = load("res://assets/env/leaf_atlas.png"); var lm := ShaderMaterial.new(); lm.shader = load("res://shaders/foliage.gdshader"); lm.set_shader_parameter("atlas", at_); lm.set_shader_parameter("tint", Color(0.80, 0.95, 0.70)); lm.set_shader_parameter("sway", 0.05); var gm: ShaderMaterial = lm.duplicate(); gm.set_shader_parameter("sway", 0.03); gm.set_shader_parameter("tint", Color(0.80, 0.88, 0.60))
	var bm := StandardMaterial3D.new(); bm.albedo_texture = tx("dead_tree_trunk_diff"); bm.albedo_color = Color(0.75, 0.66, 0.56); bm.roughness = 0.95
	var tr := [[], [], []]
	for side in [-1.0, 1.0]:
		var z := -20.0
		while z < 0.4: tr[rng.randi() % 3].append(at(side * rng.randf_range(4.05, 4.45) - z * 0.012 * side * side, z, rng.randf_range(0.78, 1.02))); tr[rng.randi() % 3].append(at(side * rng.randf_range(5.2, 6.4), z + 0.6, rng.randf_range(0.95, 1.3))); z += rng.randf_range(1.15, 1.7)
	for k in 3: multi(ms["tree%d_leaf" % k], lm, tr[k]); multi(ms["tree%d_bark" % k], bm, tr[k])
	for b in 2:
		var xf := []
		for j in 42: var side := -1.0 if j % 2 else 1.0; xf.append(at(side * (3.15 + absf(rng.randfn(0.0, 0.45))), rng.randf_range(-20.0, 0.0), rng.randf_range(0.7, 1.5)))
		multi(ms["bush%d" % b], gm, xf)
	var gr := []
	for j in 620: var side := -1.0 if j % 2 else 1.0; gr.append(at(side * (2.75 + absf(rng.randfn(0.0, 0.6))), rng.randf_range(-20.0, 0.1), rng.randf_range(0.5, 1.15)))
	multi(ms["grass"], gm, gr, false)
