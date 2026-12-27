class_name BattleEnv extends Node3D
## Forest pass: ground blend, rocks, trees, undergrowth, gate wall, light. Fixed seed so that every run looks the same.
var grid: MeshInstance3D; var grid_mat: ShaderMaterial; var sun: DirectionalLight3D; var rng := RandomNumberGenerator.new(); var wide: Array[Node3D] = []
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
var scene := "forest"; var flames: Array = []
func _init(kind := "forest") -> void:
	scene = kind; var fort := kind == "fort"
	rng.seed = 20261225
	var we := WorldEnvironment.new(); var e := Environment.new(); air = e; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.10, 0.13, 0.09); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.70, 0.76, 0.86); e.ambient_light_energy = 0.30; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.30; e.tonemap_white = 6.0
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.45, 0.58, 0.80); sm.sky_horizon_color = Color(0.92, 0.86, 0.74); sm.ground_bottom_color = Color(0.30, 0.25, 0.18); sm.ground_horizon_color = Color(0.62, 0.54, 0.42); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_64; sky.process_mode = Sky.PROCESS_MODE_QUALITY; e.sky = sky; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_depth_begin = 20.0; e.fog_depth_end = 40.0; e.fog_light_color = Color(0.50, 0.55, 0.52); e.fog_density = 0.35; e.fog_sky_affect = 0.0; e.adjustment_enabled = true; e.adjustment_saturation = 1.0; e.adjustment_contrast = 1.10; we.environment = e; add_child(we)
	# light with a direction: a warm low sun against a dim cool sky, so that bodies have a lit side and a dark side
	# no SSAO and no glow: in the web renderer they switch off edge smoothing, and SSAO draws a dirty black rim round every body
	if fort: e.background_color = Color(0.10, 0.09, 0.11); e.ambient_light_color = Color(0.62, 0.66, 0.88); e.ambient_light_energy = 0.32; e.fog_light_color = Color(0.62, 0.50, 0.46); e.fog_density = 0.55; sm.sky_top_color = Color(0.36, 0.42, 0.66); sm.sky_horizon_color = Color(1.0, 0.72, 0.50)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility": e.fog_density *= 0.5; e.tonemap_exposure *= 0.84 if fort else 0.90 # the web renderer shows the same fog much paler and sunlit stone brighter
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 62, 0); sun.light_color = Color(1.0, 0.92, 0.78); sun.light_energy = 2.5; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 27.0; sun.shadow_bias = 0.03; sun.shadow_normal_bias = 0.8; sun.shadow_blur = 1.8; sun.shadow_opacity = 0.80; add_child(sun)
	if fort: sun.light_color = Color(1.0, 0.80, 0.58); sun.rotation_degrees = Vector3(-42, 58, 0)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(64, 34); g.mesh = pm; g.position = Vector3(0, 0, -11); var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/ground%s.gdshader" % ("_fort" if fort else ""))
	for k: Array in ([["path", "castle_brick_07"], ["soil", "dirt_aerial_03"]] if fort else [["path", "park_dirt"], ["soil", "brown_mud_leaves_01"], ["grass", "leafy_grass"]]): gm.set_shader_parameter(k[0] + "_d", tx(k[1] + "_diff_1k")); gm.set_shader_parameter(k[0] + "_n", tx(k[1] + "_nor_gl_1k"))
	var fn := FastNoiseLite.new(); fn.seed = 4; fn.frequency = 0.018; fn.fractal_octaves = 4; noise = ImageTexture.create_from_image(_seamless(fn)); gm.set_shader_parameter("noise", noise); g.material_override = gm; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
	g.add_to_group("ground"); ground_plane = g; _grid()
	for part: Array in ([["castle", _castle], ["fort", _fort]] if fort else [["castle", _castle], ["rocks", _rocks], ["plants", _plants]]):
		var n0 := get_child_count(); part[1].call()
		for i in range(n0, get_child_count()): get_child(i).add_to_group(part[0])
	var n2 := get_child_count(); _beyond()
	for i in range(n2, get_child_count()): behind.append(get_child(i)); get_child(i).visible = false
	var n1 := get_child_count(); _sides()
	for i in range(n1, get_child_count()): wide.append(get_child(i))
	set_wide(false)
const PHONE_ASPECT := 0.62
const PITCH := 49.0 ## low enough to see faces, shields and stance instead of the tops of hats
const FIELD := 10.2 ## attack mode looks from the army's end of the field, this far from the gate
var attack := false; var flags: Array = []; var ground_plane: MeshInstance3D; var behind: Array[Node3D] = []; var roof: ShaderMaterial
var air: Environment
func sides(on: bool) -> void:
	attack = on; air.ambient_light_energy = (0.32 if scene == "fort" else 0.30) * (1.75 if on else 1.0) # seen from the field the enemy wall stands with its back to the sun: more light comes off the ground
	for m in lit_walls: m.set_shader_parameter("bounce", 0.42 if on else 0.0); m.set_shader_parameter("vcol", 0.10 if on else 1.0) # the model is painted dark on its outer face
	if door: door.vertex_color_use_as_albedo = not on; door.emission_enabled = on; door.emission = Color(0.115, 0.066, 0.036)
	ground_plane.position.z = -11.0 + (9.0 if on else 0.0)
	for n in gatehouse: n.visible = on
	gate_new()
	if pennon: pennon.albedo_color = Color(0.50, 0.085, 0.07) if on else Color(0.10, 0.20, 0.42)
	for m in flags: m.albedo_color = Color(0.16, 0.34, 0.72) if (flags.find(m) == 0) != on else Color(0.62, 0.10, 0.09)
	for n in behind: n.visible = on
	if roof: roof.set_shader_parameter("tint", RED_TILE if on else BLUE_TILE)
static func turned(vs: Vector2) -> bool: return vs.x > vs.y * 1.2 ## a screen on its side: cards stand beside the field, not on it
func place(cam: Camera3D, vs: Vector2) -> void:
	## Pitch 55 deg. The board takes 75 % of the width; its near edge sits above the hand area.
	## Wider screens (unfolded phone, landscape) keep the board size of a phone-shaped view and show more forest at the sides.
	var asp := vs.x / vs.y; cam.fov = 38.0; var hf := 2.0 * atan(tan(deg_to_rad(cam.fov) * 0.5) * minf(asp, PHONE_ASPECT)); var dist := 5.0 / 0.76 * 0.5 / tan(hf * 0.5); var pitch := deg_to_rad(PITCH)
	cam.rotation = Vector3(-pitch, 0, 0); var fwd := Vector3(0, -sin(pitch), -cos(pitch)); var up := Vector3(0, cos(pitch), -sin(pitch)); var board := Vector3(0, 0, -1.0) # board centre is placed at 27 % from the bottom edge
	var y := -(1.0 - 2.0 * 0.27) * tan(deg_to_rad(cam.fov) * 0.5); cam.position = board - (fwd + up * y) * dist
	if turned(vs): # nothing lies over the near end of the field, so come closer while the far end stays where it was
		var ht := tan(deg_to_rad(cam.fov) * 0.5); var ray := fwd + up * ht; var far := cam.position.z - ray.z * cam.position.y / ray.y; y = -(1.0 - 2.0 * 0.19) * ht; var d2 := dist * 0.7
		while d2 < dist:
			var p := board - (fwd + up * y) * d2
			if p.z - ray.z * p.y / ray.y <= far: break
			d2 += dist * 0.01
		cam.position = board - (fwd + up * y) * d2
	if attack: var turn := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -FIELD)); cam.transform = turn * cam.transform
	set_wide(asp > PHONE_ASPECT)
func set_wide(on: bool) -> void:
	for n in wide: n.visible = on
func _beyond() -> void: ## what stands behind the enemy wall in attack mode: a wood, or the keep's own yard
	if scene == "fort":
		var ms := meshes("fort"); var xf := []
		for r in 3: for c in 7: xf.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.15, 0.15) + (PI * 0.5 if (c + r) % 2 else 0.0)).scaled(Vector3.ONE * rng.randf_range(0.8, 1.05)), Vector3((c - 3) * 2.7 + rng.randf_range(-0.3, 0.3), -0.25, 5.4 + r * 3.0)))
		for n: String in ms: if n.begins_with("h_"): multi(ms[n], house[n.get_slice("_", 1)], xf, false)
		return
	for k in 2:
		var xf := []
		for j in 46: xf.append(at(rng.randf_range(-7.5, 7.5), rng.randf_range(4.0, 11.0), rng.randf_range(1.5, 2.8)))
		multi(foliage["bush%d" % k], leaf_low, xf, false)
var house := {}
func _sides() -> void:
	## Only for wide screens: the wall and the forest go on past the phone view. Nothing here touches the battlefield.
	for c in castle_parts.duplicate(): for sx in [-1.0, 1.0]: var i := MeshInstance3D.new(); i.mesh = c.mesh; i.material_override = c.material_override; i.position = c.position + Vector3(sx * 9.0, 0, 0); i.cast_shadow = c.cast_shadow; add_child(i)
	if scene == "fort": return
	_forest(func(side: float, z: float) -> void: for x in [7.6, 9.6, 11.8, 14.2, 16.8]: _tree(side * (x + rng.randf_range(-0.6, 0.6)), z + rng.randf_range(-0.6, 0.6), rng.randf_range(0.95, 1.35)), 2.1, 2.6)
	var xf := []
	for j in 60: var side := -1.0 if j % 2 else 1.0; xf.append(at(side * rng.randf_range(5.2, 15.0), rng.randf_range(-19.0, 0.0), rng.randf_range(0.9, 1.7)))
	multi(foliage["bush0"], leaf_low, xf, false)
func _seamless(fn: FastNoiseLite) -> Image:
	var im := fn.get_seamless_image(256, 256); im.generate_mipmaps(); return im
func _grid() -> void:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(5, 2); grid = m; m.mesh = p; m.position = Vector3(0, 0.012, -1); grid_mat = ShaderMaterial.new(); grid_mat.shader = load("res://shaders/grid.gdshader"); m.material_override = grid_mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
var castle_parts: Array[MeshInstance3D] = []; var foliage: Dictionary; var leaf: ShaderMaterial; var leaf_low: ShaderMaterial; var bark: StandardMaterial3D; var tr: Array = []
func _tree(x: float, z: float, s: float) -> void: tr[rng.randi() % 3].append(at(x, z, s))
func _forest(row: Callable, a: float, b: float) -> void:
	tr = [[], [], []]
	for side in [-1.0, 1.0]:
		var z := -20.0
		while z < 0.4: row.call(side, z); z += rng.randf_range(a, b)
	for k in 3: multi(foliage["tree%d_leaf" % k], leaf, tr[k]); multi(foliage["tree%d_bark" % k], bark, tr[k])
var noise: ImageTexture
func _stone(c: Color, gain: float, size: float, vcol := 0.0, moss := 0.5) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/stone.gdshader"); m.set_shader_parameter("noise", noise); m.set_shader_parameter("tex_d", tx("rock_wall_08_diff_1k")); m.set_shader_parameter("tex_n", tx("rock_wall_08_nor_gl_1k"))
	m.set_shader_parameter("tint", c); m.set_shader_parameter("gain", gain); m.set_shader_parameter("scale", size); m.set_shader_parameter("vcol", vcol); m.set_shader_parameter("moss", moss); return m
const BLUE_TILE := Color(0.22, 0.30, 0.46); const RED_TILE := Color(0.60, 0.27, 0.20)
func _tiles(c: Color) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/roof.gdshader"); m.set_shader_parameter("noise", noise); m.set_shader_parameter("tint", c); return m
var lit_walls: Array[ShaderMaterial] = []; var door: StandardMaterial3D; var gatehouse: Array[Node3D] = []; var pennon: StandardMaterial3D; var leaves: Array[ShaderMaterial] = []
var gate_worn := 0.0; var gate_fall := 0.0; var gate_jolt := 0.0; var gate_was := 1.0
func gate_new() -> void: gate_worn = 0.0; gate_fall = 0.0; gate_jolt = 0.0; gate_was = 1.0; _leaves()
func _leaves() -> void:
	for m in leaves: m.set_shader_parameter("worn", gate_worn); m.set_shader_parameter("fall", 1.0 - (1.0 - gate_fall) * (1.0 + gate_fall) if gate_fall < 1.0 else 1.0); m.set_shader_parameter("jolt", gate_jolt)
## Shows how much of the enemy's gate is left, 1 to 0. True on the frame in which it gives way.
func gate_tick(left: float, dt: float) -> bool:
	if not attack or (left == gate_was and gate_jolt == 0.0 and gate_worn == 1.0 - left and (left > 0.0 or gate_fall >= 1.0)): return false
	var broke := left <= 0.0 and gate_was > 0.0
	if left < gate_was: gate_jolt = 1.0
	gate_was = left; gate_worn = move_toward(gate_worn, 1.0 - left, dt * 1.5); gate_jolt = move_toward(gate_jolt, 0.0, dt * 5.0)
	if left <= 0.0: gate_fall = minf(1.0, gate_fall + dt * 1.7)
	_leaves(); return broke
func _castle() -> void:
	var ms := meshes("castle"); var st := _stone(Color(1.0, 0.95, 0.90), 1.05, 0.55, 1.0)
	var rf := _tiles(BLUE_TILE)
	roof = rf; var wd := StandardMaterial3D.new(); wd.albedo_color = Color(1.0, 0.80, 0.62); wd.albedo_texture = tx("dead_tree_trunk_diff"); wd.uv1_triplanar = true; wd.uv1_scale = Vector3.ONE * 2.2; wd.roughness = 0.85; wd.vertex_color_use_as_albedo = true
	var ir := StandardMaterial3D.new(); ir.albedo_color = Color(0.72, 0.74, 0.78); ir.metallic = 0.8; ir.roughness = 0.38
	var fl := _stone(Color(1.0, 0.94, 0.85), 1.42, 0.9, 1.0); lit_walls = [st]; door = wd
	pennon = StandardMaterial3D.new(); pennon.albedo_color = Color(0.10, 0.20, 0.42); pennon.roughness = 0.9; pennon.cull_mode = BaseMaterial3D.CULL_DISABLED
	# the attacker's goal. It faces away from the sun, so a little of the field's light is given back by hand
	var gw := ShaderMaterial.new(); gw.shader = load("res://shaders/gate.gdshader"); gw.set_shader_parameter("tex", tx("dead_tree_trunk_diff")); gw.set_shader_parameter("tint", Color(0.98, 0.80, 0.64)); gw.set_shader_parameter("own", Color(0.95, 0.82, 0.70))
	var gi: ShaderMaterial = gw.duplicate(); gi.set_shader_parameter("iron", 1.0); gi.set_shader_parameter("tint", Color(0.24, 0.24, 0.27)); gi.set_shader_parameter("own", Color(0.55, 0.55, 0.62)); leaves = [gw, gi]
	var dk := StandardMaterial3D.new(); dk.albedo_color = Color(0.012, 0.010, 0.010); dk.roughness = 1.0; dk.metallic_specular = 0.0 # what a broken plank shows
	for n: String in ms.keys():
		if not n.begins_with("gate"): continue
		var i := MeshInstance3D.new(); i.mesh = ms[n]; i.material_override = {"stone": st, "wood": gw, "iron": gi, "dark": dk}[n.get_slice("_", 1)]; i.position = Vector3(0, -0.22, 0.62); i.visible = false; add_child(i); gatehouse.append(i); if n.ends_with("dark") or n.ends_with("iron"): i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # behind or on the planks, whose shadow covers theirs
		; ms.erase(n)
	for n: String in ms: var i := MeshInstance3D.new(); i.mesh = ms[n]; i.material_override = pennon if n.begins_with("flag") else fl if n.begins_with("floor") else st if n.begins_with("stone") else (rf if n.begins_with("roof") else (ir if n.begins_with("iron") else wd)); i.position = Vector3(0, -0.22, 0.62); add_child(i); castle_parts.append(i); if n.begins_with("floor"): i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # paving inside the walls, whose shadow covers it
func _fort() -> void:
	## Stone lane between two walls. Left walls are the right ones turned round, so both inner faces look at the lane.
	var ms := meshes("fort"); var stone := _stone(Color(1.0, 0.92, 0.85), 1.10, 0.55, 0.0, 0.25); var fl := _stone(Color(1.0, 0.92, 0.82), 1.4, 0.9, 0.0, 0.25)
	var M := {"stone": stone, "floor": fl}
	for k: Array in [["wood", Color(0.50, 0.34, 0.22), 0.0, 0.8, "dead_tree_trunk_diff"], ["iron", Color(0.22, 0.22, 0.25), 0.7, 0.5, ""], ["dark", Color(0.02, 0.02, 0.025), 0.0, 1.0, ""]]:
		var m := StandardMaterial3D.new(); m.albedo_color = k[1]; m.metallic = k[2]; m.roughness = k[3]
		if k[4] != "": m.albedo_texture = tx(k[4]); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 1.4; m.albedo_color = k[1].lightened(0.25)
		M[k[0]] = m
	M.roof = _tiles(Color(0.58, 0.36, 0.27)); house = M; var xf := {"a": [], "b": [], "h": []}; var ban := [[], []]
	for q in 6:
		for side in [-1.0, 1.0]:
			var kind := "b" if (q + int(side > 0.0)) % 3 == 1 else "a"; var z := -1.75 - q * 4.0; var t := Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(side * 3.22, 0, z)); xf[kind].append(t)
			var torch: Vector3 = t * Vector3(-0.36, 0.90, 0.0 if kind == "a" else 1.98); flames.append(torch)
			if kind == "a": ban[0 if q < 2 else 1].append(t * Transform3D(Basis(), Vector3(0, 0, -1.0)))
	for q in 9:
		for side in [-1.0, 1.0]: for r in 3: xf.h.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12) + (PI if side < 0.0 else 0.0) + (PI * 0.5 if (q + r) % 3 == 0 else 0.0)).scaled(Vector3.ONE * rng.randf_range(0.8, 1.1)), Vector3(side * (6.3 + r * 3.4 + rng.randf() * 0.5), -0.25, 0.5 - q * 3.3 - rng.randf() * 0.5)))
	for n: String in ms:
		var k := n.get_slice("_", 0)
		if k == "banner": continue
		multi(ms[n], M[n.get_slice("_", 1)], xf[k], not n.ends_with("dark") and not n.ends_with("floor"))
	for c in 2: var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.16, 0.34, 0.72) if c == 0 else Color(0.62, 0.10, 0.09); flags.append(bm); bm.roughness = 0.9; bm.cull_mode = BaseMaterial3D.CULL_DISABLED; multi(ms["banner"], bm, ban[c])
	var fire := []; var glow := []
	for p: Vector3 in flames: fire.append(Transform3D(Basis().scaled(Vector3(0.30, 0.52, 0.30)), p + Vector3(0, 0.17, 0))); glow.append(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * 2.6), Vector3(p.x - signf(p.x) * 0.35, 0.02, p.z)))
	for v: Array in [[fire, 0], [glow, 1]]: var qm := QuadMesh.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/flame.gdshader"); sm.set_shader_parameter("glow", v[1]); multi(qm, sm, v[0], false)
func _rocks() -> void:
	for n: String in ["namaqualand_boulder_02", "rock_moss_set_01", "dead_tree_trunk"]:
		var ms := meshes(n); var m := ShaderMaterial.new(); m.shader = load("res://shaders/rock.gdshader"); m.set_shader_parameter("tex_d", tx(n + "_diff")); m.set_shader_parameter("tex_n", tx(n + "_nor_gl")); m.set_shader_parameter("noise", noise); m.set_shader_parameter("moss", 0.45 if n.begins_with("dead") else 0.8); m.set_shader_parameter("gain", 0.9 if n.begins_with("dead") else 0.72); var keys := ms.keys(); keys.sort(); var idx := 0
		for k: String in keys:
			var xf := []; var c := 9 if n.begins_with("nama") else (1 if n.begins_with("dead") else 7)
			for j in c:
				var side := -1.0 if (j + idx) % 2 else 1.0; var z := rng.randf_range(-19.0, -1.2); var big := rng.randf_range(0.8, 1.7) if n.begins_with("nama") else rng.randf_range(0.35, 1.0); xf.append(at(side * (3.0 + big * 0.40 + rng.randf() * 0.5), z, big, -0.08 * big, 0.12))
			if n.begins_with("dead"): xf = [Transform3D(Basis(Vector3.UP, 1.15).scaled(Vector3.ONE * 1.25), Vector3(3.55, -0.02, -7.4))]
			idx += 1; multi(ms[k], m, xf)
func _plants() -> void:
	var ms := meshes("foliage"); var at_: Texture2D = load("res://assets/env/leaf_atlas.png"); var lm := ShaderMaterial.new(); lm.shader = load("res://shaders/foliage.gdshader"); lm.set_shader_parameter("atlas", at_); lm.set_shader_parameter("tint", Color(0.80, 0.95, 0.70)); lm.set_shader_parameter("sway", 0.05); var gm: ShaderMaterial = lm.duplicate(); gm.set_shader_parameter("sway", 0.03); gm.set_shader_parameter("tint", Color(0.80, 0.88, 0.60))
	var bm := StandardMaterial3D.new(); bm.albedo_texture = tx("dead_tree_trunk_diff"); bm.albedo_color = Color(0.75, 0.66, 0.56); bm.roughness = 0.95
	foliage = ms; leaf = lm; leaf_low = gm; bark = bm
	_forest(func(side: float, z: float) -> void: tr[rng.randi() % 3].append(at(side * rng.randf_range(4.05, 4.45) - z * 0.012, z, rng.randf_range(0.78, 1.02))); tr[rng.randi() % 3].append(at(side * rng.randf_range(5.2, 6.4), z + 0.6, rng.randf_range(0.95, 1.3))), 1.15, 1.7)
	for b in 2:
		var xf := []
		for j in 42: var side := -1.0 if j % 2 else 1.0; xf.append(at(side * (3.15 + absf(rng.randfn(0.0, 0.45))), rng.randf_range(-20.0, 0.0), rng.randf_range(0.7, 1.5)))
		multi(ms["bush%d" % b], gm, xf)
	var gr := []
	for j in 620: var side := -1.0 if j % 2 else 1.0; gr.append(at(side * (2.75 + absf(rng.randfn(0.0, 0.6))), rng.randf_range(-20.0, 0.1), rng.randf_range(0.5, 1.15)))
	multi(ms["grass"], gm, gr, false)
