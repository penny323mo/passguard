class_name Portraits extends Node3D
## Renders the pictures for cards and menus from the real game models. godot --path game -- mode=portraits out=<dir>
var out: String; var only := ""
func _init(o: String, only_ := "") -> void: out = o; only = only_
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
	J.append_array([ # the three commanders, shown to the waist
		["lead_huo", Vector2i(512, 640), [[K.GENERAL, 0, 0, 2.75, T.IDLE, 0.0, -1]], Vector3(0, 1.45, -4.0), Vector3(0.0, 1.16, 0), 17.5],
		["lead_su", Vector2i(512, 640), [[K.HERO, 0, 0, 2.5, T.ATTACK, 0.40, -1]], Vector3(0, 1.0, -3.0), Vector3(0.05, 0.78, 0), 17.0],
		["lead_yue", Vector2i(512, 640), [[K.GIANT, 0, 0, 2.8, T.IDLE, 0.2, -1]], Vector3(0, 1.6, -4.2), Vector3(0.0, 1.18, 0), 19.0]])
	if only in ["map", "home"]: J.clear()
	elif only != "": J = J.filter(func(j: Array) -> bool: return String(j[0]).begins_with(only))
	for j: Array in J:
		var sv := SubViewport.new(); sv.size = j[1]; sv.own_world_3d = true; sv.transparent_bg = true; sv.msaa_3d = Viewport.MSAA_8X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv)
		var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.72, 0.78, 0.92); e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.02; e.tonemap_white = 5.0
		var sky := Sky.new(); sky.sky_material = ProceduralSkyMaterial.new(); e.sky = sky; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; we.environment = e; sv.add_child(we)
		for l: Array in [[Vector3(-38, 205, 0), Color(1, 0.92, 0.8), 1.7], [Vector3(-20, 20, 0), Color(0.6, 0.72, 0.9), 0.8], [Vector3(-10, 130, 0), Color(1, 0.7, 0.45), 0.5]]: var d := DirectionalLight3D.new(); d.rotation_degrees = l[0]; d.light_color = l[1]; d.light_energy = l[2]; d.shadow_enabled = l[2] > 1.5; d.directional_shadow_max_distance = 12.0; sv.add_child(d)
		var s := Sim.new(conf, 1)
		for u: Array in j[2]:
			var i := s.spawn(u[0], u[0] in [K.LIGHT, K.AXE, K.GIANT, K.GENERAL], u[1], u[2], 0, 0); s.yaw[i] = u[3]; s.pyaw[i] = u[3]; s.st[i] = u[4]; s.st_t[i] = u[5]
			s.squads.append({"foe": false, "kind": u[0], "el": u[6], "etier": 2, "m": [i]}); s.squad[i] = s.squads.size() - 1
		var cr := CrowdR3.new(A, 0); sv.add_child(cr); var ma := Machines.new(); sv.add_child(ma); cr.sides(j[0].begins_with("red_") or j[0] in ["card_light", "card_axe", "card_giant", "card_general", "mode_C", "lead_huo", "lead_yue"]); cr.refresh(s, 1.0, 0.0); ma.refresh(s, 0.0, 0.0)
		if j[0] in ["card_drum", "card_rocks"]: _props(sv, j[0], ma)
		for i in s.n: cr.an.fade[i] = 0.0
		cr.refresh(s, 1.0, 0.0)
		var c := Camera3D.new(); c.fov = j[5]; sv.add_child(c); c.look_at_from_position(j[3], j[4]); c.current = true
		for q in 8: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := sv.get_texture().get_image(); im.save_png("%s/%s.png" % [out, j[0]]); print("PIC ", j[0]); sv.queue_free()
	if only in ["", "home"]: await _home(conf, A)
	if only in ["", "map"]: await _map(); for red in [false, true]: for keep in [false, true]: await _city(red, keep)
	get_tree().quit()
## The first thing a player sees: the commander before the gate at sunset, his men drawn up on either side.
const HOME_SIZE := Vector2i(1640, 2360)
func _home(conf: Dictionary, A: Variant) -> void:
	var sv := _stage(HOME_SIZE, false); var K := Sim.Kind; var T := Sim.St; var we: Environment = null
	for n in sv.get_children():
		if n is WorldEnvironment: we = n.environment
		elif n is DirectionalLight3D: n.rotation_degrees = Vector3(-20, 62, 0); n.light_color = Color(1.0, 0.72, 0.44); n.light_energy = 3.0; n.directional_shadow_max_distance = 30.0; n.shadow_blur = 1.8
	var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.10, 0.13, 0.24); sm.sky_horizon_color = Color(0.95, 0.46, 0.20); sm.ground_horizon_color = Color(0.5, 0.26, 0.14); sm.ground_bottom_color = Color(0.08, 0.06, 0.05); sm.sky_curve = 0.22; var cl := FastNoiseLite.new(); cl.seed = 5; cl.frequency = 0.006; cl.fractal_octaves = 5; var im := Image.create(1024, 512, false, Image.FORMAT_RGBA8)
	for y in 512: for x in 1024: var v := smoothstep(0.02, 0.45, cl.get_noise_2d(x * 0.7, y * 2.6)) * smoothstep(0.0, 0.2, 1.0 - y / 512.0) * 0.55; im.set_pixel(x, y, Color(1.0, 0.56, 0.32, 1.0) * v)
	sm.sky_cover = ImageTexture.create_from_image(im); var sky := Sky.new(); sky.sky_material = sm; we.sky = sky; we.background_mode = Environment.BG_SKY; we.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; we.ambient_light_color = Color(0.52, 0.58, 0.80); we.ambient_light_energy = 1.0; we.tonemap_exposure = 1.25; we.fog_enabled = true; we.fog_mode = Environment.FOG_MODE_DEPTH; we.fog_depth_begin = 7.0; we.fog_depth_end = 26.0; we.fog_light_color = Color(0.80, 0.42, 0.24); we.fog_density = 0.55; we.fog_sky_affect = 0.0; we.adjustment_enabled = true; we.adjustment_contrast = 1.12; we.adjustment_saturation = 0.92
	var env := BattleEnv.new("fort"); (env.house.roof as ShaderMaterial).set_shader_parameter("size", 3.4); var ms := env.meshes("fort"); var g := MeshInstance3D.new(); g.mesh = env.ground_plane.mesh; g.material_override = env.ground_plane.material_override; g.position = Vector3(0, 0, 4); sv.add_child(g)
	for sx in [-1.0, 0.0, 1.0]: for c in env.castle_parts: var i := MeshInstance3D.new(); i.mesh = c.mesh; i.material_override = c.material_override; i.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 1.5), Vector3(sx * 13.0, 0, 7.2)); sv.add_child(i)
	for h: Array in [[-6.2, 24.0, 1.5], [-2.6, 27.0, 1.8], [2.4, 25.0, 1.5], [6.4, 27.5, 1.8], [-10.5, 27.0, 1.8], [10.5, 26.0, 1.7]]: for n: String in ms: if n.begins_with("h_"): var i := MeshInstance3D.new(); i.mesh = ms[n]; i.material_override = env.house[n.get_slice("_", 1)]; i.transform = Transform3D(Basis(Vector3.UP, h[0]).scaled(Vector3.ONE * h[2]), Vector3(h[0], 1.2, h[1])); sv.add_child(i)
	for l: Array in [[Vector3(-1.8, 2.2, -3.4), Color(1.0, 0.80, 0.60), 2.6, 5.0], [Vector3(2.6, 1.4, -2.6), Color(0.45, 0.60, 1.0), 1.6, 5.0]]: var o := OmniLight3D.new(); o.position = l[0]; o.light_color = l[1]; o.light_energy = l[2]; o.omni_range = l[3]; sv.add_child(o)
	var s := Sim.new(conf, 3); var U: Array = [[K.GENERAL, 0, 0.0, PI - 0.12, T.IDLE, 0.3]]
	for sx in [-1.0, 1.0]:
		U.append([K.LANCER, sx * 1.95, 2.6, PI + sx * 0.35, T.IDLE, 0.2 + sx * 0.1])
		for r in 4: for c in 5: U.append([K.GUARD if r < 2 else K.ARCHER, sx * (0.62 + c * 0.46), 1.35 + r * 0.66 + 0.10 * c, PI, T.BRACE if r < 2 else T.IDLE, fmod(c * 0.37 + r * 0.6, 1.4)])
	for u: Array in U:
		var i := s.spawn(u[0], u[0] in [K.LIGHT, K.AXE, K.GIANT, K.GENERAL], u[1], -u[2], 0, 0); s.yaw[i] = u[3]; s.pyaw[i] = u[3]; s.st[i] = u[4]; s.st_t[i] = u[5]; s.squads.append({"foe": false, "kind": u[0], "el": -1, "etier": 2, "m": [i]}); s.squad[i] = s.squads.size() - 1
	for blue in [false, true]: # the general wears the player's blue, and so do the men behind him
		var cr := CrowdR3.new(A, 0); sv.add_child(cr); cr.sides(blue); for i in s.n: s.used[i] = int((i == 0) == blue)
		cr.refresh(s, 1.0, 0.0); for i in s.n: cr.an.fade[i] = 0.0
		cr.refresh(s, 1.0, 0.0)
	var cam := Camera3D.new(); cam.fov = 30.0; cam.far = 90.0; sv.add_child(cam); cam.look_at_from_position(Vector3(-0.5, 0.95, -5.6), Vector3(0, 1.42, 0)); cam.current = true
	await _save(sv, "home"); env.free()
func _props(sv: Node, n: String, ma: Machines) -> void: # the drum and the stones have no soldier, so they are built here
	var add := func(m: Mesh, mat: Material, p: Vector3, r := Vector3.ZERO, sc := Vector3.ONE) -> void: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.position = p; i.rotation = r; i.scale = sc; sv.add_child(i)
	if n == "card_rocks":
		for k: Array in [[Vector3(-0.28, 0.0, 0.1), 0.5, 2.6], [Vector3(0.30, 0.02, 0.0), 1.9, 2.3], [Vector3(0.02, 0.34, 0.06), 3.1, 2.7]]: var b := Basis.from_euler(Vector3(k[1], k[1] * 1.7, 0.4)); add.call(ma.parts.arm_stone, ma.mats.stone, k[0] + Vector3(0, 0.18, 0) - b * Machines.CENTRE * k[2], b.get_euler(), Vector3.ONE * k[2])
		return
	var skin := StandardMaterial3D.new(); skin.albedo_color = Color(0.78, 0.66, 0.48); skin.roughness = 0.75; var c := CylinderMesh.new(); c.top_radius = 0.40; c.bottom_radius = 0.34; c.height = 0.50; add.call(c, ma.mats.wood, Vector3(0, 0.30, 0))
	var h := CylinderMesh.new(); h.top_radius = 0.385; h.bottom_radius = 0.40; h.height = 0.04; add.call(h, skin, Vector3(0, 0.565, 0)); var t := TorusMesh.new(); t.inner_radius = 0.375; t.outer_radius = 0.425; add.call(t, ma.mats.iron, Vector3(0, 0.545, 0)); add.call(t, ma.mats.iron, Vector3(0, 0.09, 0), Vector3.ZERO, Vector3(0.88, 1, 0.88))
	var st := CylinderMesh.new(); st.top_radius = 0.018; st.bottom_radius = 0.026; st.height = 0.62; var ball := SphereMesh.new(); ball.radius = 0.055; ball.height = 0.11
	for x in [-1.0, 1.0]: add.call(st, ma.mats.wood, Vector3(x * 0.20, 0.72, -0.12), Vector3(0.5, 0, x * 1.05)); add.call(ball, skin, Vector3(x * -0.06, 0.60, -0.05))

# ---------------------------------------------------------------- the campaign map, built from the same ground, trees, rocks and walls as the battles
const MAP_SIZE := Vector2i(1500, 2185)
static func spot(id: String) -> Vector2: ## where a city lies on the picture, 0-1
	var m: Array = Campaign.MAP[id]; return Vector2(0.5 + (m[0] - 0.5) * 0.62, 0.10 + m[1] * 0.76)
func _stage(sz: Vector2i, clear: bool) -> SubViewport:
	var sv := SubViewport.new(); sv.size = sz; sv.own_world_3d = true; sv.transparent_bg = clear; sv.msaa_3d = Viewport.MSAA_8X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR if clear else Environment.BG_COLOR; e.background_color = Color(0.1, 0.11, 0.1); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.66, 0.74, 0.92); e.ambient_light_energy = 0.42; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25; e.tonemap_white = 6.0; e.adjustment_enabled = true; e.adjustment_contrast = 1.12; we.environment = e; sv.add_child(we)
	var d := DirectionalLight3D.new(); d.rotation_degrees = Vector3(-34, 60, 0); d.light_color = Color(1.0, 0.86, 0.66); d.light_energy = 2.6; d.shadow_enabled = true; d.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; d.directional_shadow_max_distance = 90.0; d.shadow_blur = 1.4; sv.add_child(d)
	if not clear: e.adjustment_saturation = 0.80; e.tonemap_exposure = 0.92
	return sv
func _save(sv: SubViewport, n: String) -> void:
	for q in 8: await get_tree().process_frame
	await RenderingServer.frame_post_draw; sv.get_texture().get_image().save_png("%s/%s.png" % [out, n]); print("PIC ", n); sv.queue_free()
func _city(red: bool, keep: bool) -> void:
	var sv := _stage(Vector2i(360, 320), true); var env := BattleEnv.new("fort"); env.house.roof = env.roof; env.roof.set_shader_parameter("tint", BattleEnv.RED_TILE if red else BattleEnv.BLUE_TILE); var root := Node3D.new(); sv.add_child(root)
	for c in env.castle_parts: var i := MeshInstance3D.new(); i.mesh = c.mesh; i.material_override = c.material_override; i.position = Vector3(0, 0, 1.6); root.add_child(i)
	var ms := env.meshes("fort"); var hs: Array = [[-2.0, -1.0, 0.0, 0.75], [1.9, -1.2, 1.57, 0.8], [0.0, -1.5, 0.0, 0.95]]
	if keep: hs.append_array([[-1.1, -3.4, 1.57, 1.0], [1.3, -3.5, 0.0, 1.05]])
	for h: Array in hs: for n: String in ms: if n.begins_with("h_"): var i := MeshInstance3D.new(); i.mesh = ms[n]; i.material_override = env.house[n.get_slice("_", 1)] if n.get_slice("_", 1) != "roof" else env.roof; i.transform = Transform3D(Basis(Vector3.UP, h[2]).scaled(Vector3.ONE * h[3]), Vector3(h[0], 0, h[1])); root.add_child(i)
	var c := Camera3D.new(); c.fov = 20.0; sv.add_child(c); c.look_at_from_position(Vector3(0, 24, 22), Vector3(0, 0.3, -0.4)); c.current = true
	await _save(sv, "city_%s%s" % ["red" if red else "blue", "_keep" if keep else ""]); env.free()
func _map() -> void:
	var sv := _stage(MAP_SIZE, false); var env := BattleEnv.new("forest"); var rng := RandomNumberGenerator.new(); rng.seed = 11
	var c := Camera3D.new(); c.fov = 24.0; c.far = 200.0; sv.add_child(c); c.look_at_from_position(Vector3(0, 62, 44), Vector3(0, 0, 0)); c.current = true
	await get_tree().process_frame
	var g := func(uv: Vector2) -> Vector2: var p := uv * Vector2(MAP_SIZE); var o := c.project_ray_origin(p); var r := c.project_ray_normal(p); var q := o - r * (o.y / r.y); return Vector2(q.x, q.z)
	var side := 60.0; var px := 1024; var im := Image.create(px, px, false, Image.FORMAT_L8); var ways: Array = []; var towns: Array = []
	for id: String in Campaign.MAP:
		var b: Vector2 = g.call(spot(id)); towns.append(b)
		for f: String in Campaign.MAP[id][2]:
			var a: Vector2 = g.call(spot(f)); var bend := (b - a).orthogonal() * rng.randf_range(-0.16, 0.16)
			for k in 121: var t := k / 120.0; ways.append(a.lerp(b, t) + bend * sin(t * PI) + (b - a).orthogonal() * 0.025 * sin(t * 13.0))
	for w: Vector2 in ways:
		var o := (w / side + Vector2(0.5, 0.5)) * px
		for y in range(-9, 10): for x in range(-9, 10): var q := Vector2i(o) + Vector2i(x, y); if q.x >= 0 and q.y >= 0 and q.x < px and q.y < px: var v := clampf(1.25 - Vector2(q).distance_to(o) / 7.0, 0.0, 1.0); if v > im.get_pixelv(q).r: im.set_pixelv(q, Color(v, v, v))
	var pl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(side, side); pl.mesh = pm; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/warmap.gdshader"); sm.set_shader_parameter("road", ImageTexture.create_from_image(im)); sm.set_shader_parameter("north", -22.0); sm.set_shader_parameter("south", 20.0)
	for k: Array in [["grass_d", "leafy_grass"], ["dirt_d", "park_dirt"], ["dry_d", "dirt_aerial_03"]]: sm.set_shader_parameter(k[0], env.tx(k[1] + "_diff_1k"))
	var fn := FastNoiseLite.new(); fn.seed = 9; fn.frequency = 0.018; fn.fractal_octaves = 4; sm.set_shader_parameter("noise", ImageTexture.create_from_image(env._seamless(fn))); pl.material_override = sm; sv.add_child(pl)
	var open := func(p: Vector2, town: float, way: float) -> bool: return towns.all(func(t: Vector2) -> bool: return absf(t.x - p.x) > town or p.y - t.y > town * 0.8 or t.y - p.y > town) and ways.all(func(t: Vector2) -> bool: return t.distance_squared_to(p) > way * way)
	var woods := FastNoiseLite.new(); woods.seed = 3; woods.frequency = 0.085; var tr := [[], [], []]; var bu := [[], []]; var hill := []
	for j in 12000:
		var p := Vector2(rng.randf_range(-24, 24), rng.randf_range(-27, 25)); var up := clampf((20.0 - p.y) / 42.0, 0.0, 1.0); var n := woods.get_noise_2dv(p); var edge := clampf((absf(p.x) - 9.0) / 5.0, 0.0, 1.0)
		if n + edge * 0.25 < lerpf(-0.02, 0.30, up) or not open.call(p, 1.7, 0.55): continue
		if rng.randf() < 0.75: tr[rng.randi() % 3].append(env.at(p.x, p.y, rng.randf_range(0.26, 0.42)))
		else: bu[rng.randi() % 2].append(env.at(p.x, p.y, rng.randf_range(0.45, 0.75)))
	for k in 3: env.multi(env.foliage["tree%d_leaf" % k], env.leaf, tr[k]); env.multi(env.foliage["tree%d_bark" % k], env.bark, tr[k])
	for k in 2: env.multi(env.foliage["bush%d" % k], env.leaf_low, bu[k])
	# crags: the battle's boulders at the size of hills, more of them to the north
	var rock := StandardMaterial3D.new(); rock.albedo_texture = env.tx("namaqualand_boulder_02_diff"); rock.normal_enabled = true; rock.normal_texture = env.tx("namaqualand_boulder_02_nor_gl"); rock.roughness = 0.95; rock.albedo_color = Color(0.60, 0.60, 0.62); var ms := env.meshes("namaqualand_boulder_02")
	for j in 420:
		var p := Vector2(rng.randf_range(-24, 24), rng.randf_range(-27, 22)); var up := clampf((16.0 - p.y) / 36.0, 0.0, 1.0); var s := rng.randf_range(1.2, 4.6) * (0.45 + 0.75 * up)
		if rng.randf() < up * 0.75 + 0.03 and open.call(p, 1.7 + s * 0.42, 0.5 + s * 0.42): hill.append(env.at(p.x, p.y, s, -0.10 * s, 0.25))
	for k: String in ms: env.multi(ms[k], rock, hill); break
	for n in env.get_children(): if n is MultiMeshInstance3D and n.get_index() >= env.get_child_count() - 9: n.reparent(sv, false)
	await _save(sv, "war_map"); env.free()
