class_name Portraits extends Node3D
## Renders the pictures for cards and menus from the real game models. godot --path game -- mode=portraits out=<dir>
var out: String
func _init(o: String) -> void: out = o
func _ready() -> void:
	var conf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")); var A := UnitAssets.all(); var K := Sim.Kind; var T := Sim.St
	# name, size, units [kind, x, d, yaw, state, time, element], camera eye, target, fov
	var J := [
		["card_hero", Vector2i(512, 512), [[K.HERO, 0, 0, 2.5, T.ATTACK, 0.40, -1]], Vector3(0, 1.05, -3.2), Vector3(0.10, 0.62, 0), 21.5],
		["card_archer", Vector2i(512, 512), [[K.ARCHER, -0.42, 0.10, 2.6, T.ATTACK, 0.42, -1], [K.ARCHER, 0.42, 0.10, 2.6, T.ATTACK, 0.36, -1], [K.ARCHER, 0, 0.42, 2.6, T.ATTACK, 0.40, -1]], Vector3(0, 1.25, -3.6), Vector3(0.10, 0.50, 0), 21.0],
		["card_guard", Vector2i(512, 512), [[K.GUARD, -0.40, 0.12, 2.9, T.BRACE, 0.3, -1], [K.GUARD, 0.40, 0.12, 2.9, T.BRACE, 0.8, -1], [K.GUARD, 0, 0.42, 2.9, T.BRACE, 0.5, -1]], Vector3(0.3, 1.2, -3.4), Vector3(0, 0.50, 0), 20.5],
		["card_catapult", Vector2i(512, 512), [[K.CATAPULT, -0.10, 0, 0.75, T.IDLE, 0.0, -1]], Vector3(0, 1.9, -4.2), Vector3(0.0, 0.40, 0), 24.0],
		["card_cavalry", Vector2i(512, 512), [[K.LANCER, 0.06, 0, 2.45, T.CHARGE, 0.62, -1]], Vector3(0, 1.3, -4.4), Vector3(0.10, 0.62, 0), 19.0],
		["foe_light", Vector2i(384, 384), [[K.LIGHT, 0, 0, 2.6, T.ATTACK, 0.20, -1]], Vector3(0, 0.95, -3), Vector3(0.10, 0.56, 0), 19.5],
		["foe_axe", Vector2i(384, 384), [[K.AXE, 0, 0, 2.7, T.ATTACK, 0.24, -1]], Vector3(0, 0.95, -3), Vector3(0.0, 0.60, 0), 20.0],
		["foe_giant", Vector2i(384, 384), [[K.GIANT, 0, 0, 2.7, T.ATTACK, 0.60, -1]], Vector3(0, 1.5, -4.6), Vector3(0, 0.98, 0), 23.0],
		["foe_general", Vector2i(384, 384), [[K.GENERAL, 0, 0, 2.6, T.IDLE, 0.0, -1]], Vector3(0, 1.4, -4.4), Vector3(0.0, 0.98, 0), 22.5],
		["card_light", Vector2i(512, 512), [[K.LIGHT, -0.42, 0.10, 2.6, T.ATTACK, 0.20, -1], [K.LIGHT, 0.42, 0.10, 2.6, T.ATTACK, 0.26, -1], [K.LIGHT, 0, 0.42, 2.6, T.ATTACK, 0.22, -1]], Vector3(0, 1.25, -3.6), Vector3(0.10, 0.50, 0), 21.0],
		["card_axe", Vector2i(512, 512), [[K.AXE, 0, 0, 2.7, T.ATTACK, 0.24, -1]], Vector3(0, 0.95, -3), Vector3(0.0, 0.60, 0), 21.0],
		["card_giant", Vector2i(512, 512), [[K.GIANT, 0, 0, 2.7, T.ATTACK, 0.60, -1]], Vector3(0, 1.5, -4.6), Vector3(0, 0.98, 0), 23.0],
		["card_general", Vector2i(512, 512), [[K.GENERAL, 0, 0, 2.6, T.IDLE, 0.0, -1]], Vector3(0, 1.4, -4.4), Vector3(0.0, 0.98, 0), 22.5],
		["card_drum", Vector2i(512, 512), [], Vector3(0, 1.5, -3.0), Vector3(0, 0.36, 0), 21.0],
		["card_rocks", Vector2i(512, 512), [], Vector3(0, 1.1, -3.0), Vector3(0, 0.36, 0), 21.0],
		["red_archer", Vector2i(384, 384), [[K.ARCHER, 0, 0, 2.6, T.ATTACK, 0.42, -1]], Vector3(0, 0.95, -3), Vector3(0.10, 0.56, 0), 20.0],
		["red_guard", Vector2i(384, 384), [[K.GUARD, 0, 0, 2.9, T.BRACE, 0.3, -1]], Vector3(0.3, 0.95, -3), Vector3(0, 0.54, 0), 20.0],
		["red_hero", Vector2i(384, 384), [[K.HERO, 0, 0, 2.5, T.ATTACK, 0.40, 0]], Vector3(0, 1.05, -3.2), Vector3(0.10, 0.62, 0), 21.5],
		["mode_C", Vector2i(1290, 725), [[K.GENERAL, 0, 0.75, PI, T.IDLE, 0.3, -1], [K.GIANT, -1.15, 0.2, 2.9, T.MOVE, 0.4, -1], [K.GIANT, 1.15, 0.2, 3.4, T.MOVE, 0.9, -1], [K.LIGHT, -0.55, 0.35, 3.0, T.ATTACK, 0.2, -1], [K.LIGHT, 0.55, 0.35, 3.3, T.ATTACK, 0.24, -1], [K.AXE, -1.8, 0.0, 2.8, T.ATTACK, 0.2, -1], [K.AXE, 1.8, 0.0, 3.5, T.ATTACK, 0.24, -1], [K.LIGHT, -2.3, -0.4, 3.0, T.MOVE, 0.2, -1], [K.LIGHT, 2.3, -0.4, 3.2, T.MOVE, 0.7, -1]], Vector3(0, 1.5, -6.6), Vector3(0, 0.72, 0), 20.0],
		["mode_A", Vector2i(1290, 725), [[K.HERO, -1.32, 0.05, 2.7, T.ATTACK, 0.40, 0], [K.HERO, -0.45, 0.35, 2.8, T.ATTACK, 0.42, 1], [K.HERO, 0.45, 0.35, 3.3, T.ATTACK, 0.38, 2], [K.HERO, 1.32, 0.05, 3.5, T.ATTACK, 0.41, 3]], Vector3(0, 1.1, -5.0), Vector3(0, 0.62, 0), 18.0],
		["mode_B", Vector2i(1290, 725), [], Vector3(0.9, 1.9, -5.6), Vector3(0, 0.42, 0), 23.0]]
	for r in 2: for c in 6: J[-1][2].append([K.GUARD, -1.25 + c * 0.5, 0.95 - r * 0.42, PI, T.BRACE, fmod(c * 0.37 + r, 1.5), -1])
	for r in 2: for c in 5: J[-1][2].append([K.ARCHER, -1.05 + c * 0.52, -0.1 - r * 0.42, PI, T.ATTACK, 0.38 + 0.012 * c, -1])
	J[-1][2].append([K.CATAPULT, 1.45, -0.9, 2.9, T.IDLE, 0.0, -1]); J[-1][2].append([K.CATAPULT, -1.45, -0.9, 3.3, T.IDLE, 0.0, -1])
	for j: Array in J:
		var sv := SubViewport.new(); sv.size = j[1]; sv.own_world_3d = true; sv.transparent_bg = true; sv.msaa_3d = Viewport.MSAA_8X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv)
		var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.72, 0.78, 0.92); e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.02; e.tonemap_white = 5.0
		var sky := Sky.new(); sky.sky_material = ProceduralSkyMaterial.new(); e.sky = sky; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; we.environment = e; sv.add_child(we)
		for l: Array in [[Vector3(-38, 205, 0), Color(1, 0.92, 0.8), 1.7], [Vector3(-20, 20, 0), Color(0.6, 0.72, 0.9), 0.8], [Vector3(-10, 130, 0), Color(1, 0.7, 0.45), 0.5]]: var d := DirectionalLight3D.new(); d.rotation_degrees = l[0]; d.light_color = l[1]; d.light_energy = l[2]; d.shadow_enabled = l[2] > 1.5; d.directional_shadow_max_distance = 12.0; sv.add_child(d)
		var s := Sim.new(conf, 1)
		for u: Array in j[2]:
			var i := s.spawn(u[0], u[0] in [K.LIGHT, K.AXE, K.GIANT, K.GENERAL], u[1], u[2], 0, 0); s.yaw[i] = u[3]; s.pyaw[i] = u[3]; s.st[i] = u[4]; s.st_t[i] = u[5]
			s.squads.append({"foe": false, "kind": u[0], "el": u[6], "etier": 2, "m": [i]}); s.squad[i] = s.squads.size() - 1
		var cr := CrowdR3.new(A, 0); sv.add_child(cr); var ma := Machines.new(); sv.add_child(ma); cr.sides(j[0].begins_with("red_") or j[0] in ["card_light", "card_axe", "card_giant", "card_general", "mode_C"]); cr.refresh(s, 1.0, 0.0); ma.refresh(s, 0.0, 0.0)
		if j[0] in ["card_drum", "card_rocks"]: _props(sv, j[0], ma)
		for i in s.n: cr.an.fade[i] = 0.0
		cr.refresh(s, 1.0, 0.0)
		var c := Camera3D.new(); c.fov = j[5]; sv.add_child(c); c.look_at_from_position(j[3], j[4]); c.current = true
		for q in 8: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := sv.get_texture().get_image(); im.save_png("%s/%s.png" % [out, j[0]]); print("PIC ", j[0]); sv.queue_free()
	get_tree().quit()
func _props(sv: Node, n: String, ma: Machines) -> void: # the drum and the stones have no soldier, so they are built here
	var add := func(m: Mesh, mat: Material, p: Vector3, r := Vector3.ZERO, sc := Vector3.ONE) -> void: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.position = p; i.rotation = r; i.scale = sc; sv.add_child(i)
	if n == "card_rocks":
		for k: Array in [[Vector3(-0.28, 0.0, 0.1), 0.5, 2.6], [Vector3(0.30, 0.02, 0.0), 1.9, 2.3], [Vector3(0.02, 0.34, 0.06), 3.1, 2.7]]: var b := Basis.from_euler(Vector3(k[1], k[1] * 1.7, 0.4)); add.call(ma.parts.arm_stone, ma.mats.stone, k[0] + Vector3(0, 0.18, 0) - b * Machines.CENTRE * k[2], b.get_euler(), Vector3.ONE * k[2])
		return
	var skin := StandardMaterial3D.new(); skin.albedo_color = Color(0.78, 0.66, 0.48); skin.roughness = 0.75; var c := CylinderMesh.new(); c.top_radius = 0.40; c.bottom_radius = 0.34; c.height = 0.50; add.call(c, ma.mats.wood, Vector3(0, 0.30, 0))
	var h := CylinderMesh.new(); h.top_radius = 0.385; h.bottom_radius = 0.40; h.height = 0.04; add.call(h, skin, Vector3(0, 0.565, 0)); var t := TorusMesh.new(); t.inner_radius = 0.375; t.outer_radius = 0.425; add.call(t, ma.mats.iron, Vector3(0, 0.545, 0)); add.call(t, ma.mats.iron, Vector3(0, 0.09, 0), Vector3.ZERO, Vector3(0.88, 1, 0.88))
	var st := CylinderMesh.new(); st.top_radius = 0.018; st.bottom_radius = 0.026; st.height = 0.62; var ball := SphereMesh.new(); ball.radius = 0.055; ball.height = 0.11
	for x in [-1.0, 1.0]: add.call(st, ma.mats.wood, Vector3(x * 0.20, 0.72, -0.12), Vector3(0.5, 0, x * 1.05)); add.call(ball, skin, Vector3(x * -0.06, 0.60, -0.05))
