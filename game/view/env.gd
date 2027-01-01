class_name BattleEnv extends Node3D
## The battlefield. Its picture is drawn beforehand by tools/pipeline/field.py from this very camera; here it is thrown back on the ground and the walls, and only soldiers, their shade, torches and the enemy gate are live.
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
var scene := "forest"; var flames: Array = []; var pools: ShaderMaterial ## pools: torchlight on the ground
func _init(kind := "forest") -> void:
	scene = kind; var fort := kind in ["fort", "ruin"]
	rng.seed = 20261225
	var we := WorldEnvironment.new(); var e := Environment.new(); air = e; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.10, 0.13, 0.09); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.70, 0.76, 0.86); e.ambient_light_energy = 0.41; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.30; e.tonemap_white = 6.0
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.45, 0.58, 0.80); sm.sky_horizon_color = Color(0.92, 0.86, 0.74); sm.ground_bottom_color = Color(0.30, 0.25, 0.18); sm.ground_horizon_color = Color(0.62, 0.54, 0.42); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_64; sky.process_mode = Sky.PROCESS_MODE_QUALITY; e.sky = sky; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.fog_enabled = false; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_depth_begin = 20.0; e.fog_depth_end = 40.0; e.fog_light_color = Color(0.50, 0.55, 0.52); e.fog_density = 0.35; e.fog_sky_affect = 0.0; e.adjustment_enabled = true; e.adjustment_saturation = 1.0; e.adjustment_contrast = 1.10; we.environment = e; add_child(we)
	# light with a direction: a warm low sun against a dim cool sky, so that bodies have a lit side and a dark side
	# no SSAO and no glow: in the web renderer they switch off edge smoothing, and SSAO draws a dirty black rim round every body
	if fort: e.background_color = Color(0.10, 0.09, 0.11); e.ambient_light_color = Color(0.62, 0.66, 0.88); e.ambient_light_energy = 0.43; e.fog_light_color = Color(0.62, 0.50, 0.46); e.fog_density = 0.55; sm.sky_top_color = Color(0.36, 0.42, 0.66); sm.sky_horizon_color = Color(1.0, 0.72, 0.50)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility": e.fog_density *= 0.5; e.tonemap_exposure *= 0.84 if fort else 0.90 # the web renderer shows the same fog much paler and sunlit stone brighter
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 58, 0); sun.light_color = Color(1.0, 0.92, 0.78); sun.light_energy = 2.5; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.shadow_bias = 0.03; sun.shadow_normal_bias = 0.8; sun.shadow_blur = 1.8; sun.shadow_opacity = 0.80; add_child(sun)
	if fort: sun.light_color = Color(1.0, 0.80, 0.58)
	var fn := FastNoiseLite.new(); fn.seed = 4; fn.frequency = 0.018; fn.fractal_octaves = 4; noise = ImageTexture.create_from_image(_seamless(fn))
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(130, 120) if kind in WILDS else Vector2(90, 80) if kind in REALMS else Vector2(70, 60); g.mesh = pm; g.position = Vector3(0, 0, -10 if kind in REALMS else -5); field = ShaderMaterial.new(); field.shader = load("res://shaders/field.gdshader"); masonry = field.duplicate(); masonry.set_shader_parameter("live", 0.0); masonry.set_shader_parameter("aged", 1.0); masonry.set_shader_parameter("noise", noise); field.set_shader_parameter("noise", noise); field.set_shader_parameter("paved", (0.35 if kind == "fort" else 1.0) if fort else 0.0); field.set_shader_parameter("earth", 0.0 if fort or kind in REALMS or kind in WINTERS or kind == "bridge" else 0.3); field.set_shader_parameter("stream", 1.0 if kind in ["ford", "rift"] else 2.0 if kind == "bridge" else 0.0); field.set_shader_parameter("winter", 1.0 if kind in WINTERS else 0.0); field.set_shader_parameter("soothe", 0.62 if kind in REALMS else 0.0); g.material_override = field; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
	if kind in WILDS: field.set_shader_parameter("hold", Vector4(Land.of(kind).keeps[0].x, -Land.of(kind).keeps[0].y, 2.2, 2.0))
	g.add_to_group("ground"); ground_plane = g; _grid()
	for part: Array in ([] if kind in REALMS else [["castle", _castle], ["fort", _fort]] if fort else [["castle", _castle]]):
		var n0 := get_child_count(); part[1].call()
		for i in range(n0, get_child_count()): get_child(i).add_to_group(part[0])
	if kind == "ruin": for a: String in ["def", "att"]: _blaze(a)
	var n1 := get_child_count(); _sides()
	for i in range(n1, get_child_count()): wide.append(get_child(i))
	set_wide(false)
const VIEWS := preload("res://assets/field/views.json")
const PHONE_ASPECT := 0.62
const PITCH := 49.0 ## low enough to see faces, shields and stance instead of the tops of hats
const FIELD := 10.2 ## attack mode looks from the army's end of the field, this far from the gate
var attack := false; var ground_plane: MeshInstance3D; var masonry: ShaderMaterial
var air: Environment
func sides(on: bool) -> void:
	attack = on; sun.rotation_degrees.y = 238.0 if on else 58.0 # it always stands behind the viewer's right shoulder
	for n in gatehouse: n.visible = on
	gate_new()
static func turned(vs: Vector2) -> bool: return vs.x > vs.y * 1.2 ## a screen on its side: cards stand beside the field, not on it
const WINTERS: Array[String] = ["snow", "pine", "crag", "gate"] ## where snow lies and falls, whatever the hour
static func fit(where: String, n: String) -> String: return "blaze" if where == "ruin" else "eve" if where == "fort" and n == "dusk" else "day" if n == "rain" and where in WINTERS else n # it does not rain on snow
const REALMS: Array[String] = ["vale", "ford", "snow", "rift", "mesa", "crag", "marsh", "steppe", "glen", "bank", "gate"] ## the fields of the strategy mode, and the three of the hero story
const VALE := {false: Vector3(0, 34.3, 15.2), true: Vector3(0, 29.75, 11.35)} ## the strategy mode sees the whole valley: upright screens, screens on their side
const WILDS: Array[String] = ["rift", "mesa", "crag", "marsh", "steppe", "glen", "bank", "gate"] ## open country, painted once for every screen through a long lens
var span := Vector2.ONE ## half the painted picture, across and up, at one step from the eye
func _place_wild(cam: Camera3D) -> void:
	var c: Dictionary = VIEWS.data[scene + "_def_tall"]; cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.frustum_offset = Vector2.ZERO; cam.near = 62.0; cam.far = 135.0; cam.fov = c.fov; cam.position = Vector3(c.pos[0], c.pos[1], c.pos[2]); cam.rotation = Vector3(deg_to_rad(-float(c.pitch)), 0, 0); span.y = tan(deg_to_rad(float(c.fov)) * 0.5); span.x = span.y * float(c.asp); span *= 0.995
	sun.directional_shadow_max_distance = 118.0; sun.directional_shadow_fade_start = 0.97; air.fog_depth_begin = 88.0; air.fog_depth_end = 150.0; spread = false; _show()
func _place_vale(cam: Camera3D, vs: Vector2) -> void:
	var on := turned(vs); cam.fov = 38.0; cam.position = VALE[on]; cam.rotation = Vector3(deg_to_rad(-52.0), 0, 0); cam.near = 8.0; sun.directional_shadow_max_distance = 62.0; sun.directional_shadow_fade_start = 0.97
	air.fog_depth_begin = 38.0; air.fog_depth_end = 69.0; spread = on; _show()
func place(cam: Camera3D, vs: Vector2) -> void:
	if scene in WILDS: _place_wild(cam); return
	cam.far = 60.0
	if scene in REALMS: _place_vale(cam, vs); return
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
	# shade has to reach the far end of the field on every screen: seen from high up, a tall phone is twice as far away as a wide one
	var last := (Vector3(0, 0, -19.0) - cam.position).dot(fwd); cam.near = cam.position.y * 0.5; sun.directional_shadow_max_distance = last + 1.0; sun.directional_shadow_fade_start = 0.97; air.fog_depth_begin = (Vector3(0, 0, -3.0) - cam.position).length(); air.fog_depth_end = (Vector3(0, 0, -20.0) - cam.position).length()
	if attack: var turn := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -FIELD)); cam.transform = turn * cam.transform
	set_wide(asp > PHONE_ASPECT); _show()
## A field with heights: the painted picture is thrown on a ground that really rises and falls, so that men climb, and stand hidden behind a height or a tree. Seen from where it was painted it looks the same.
var hills: MeshInstance3D
static var chart: ImageTexture
func lie_down(l: Land) -> void:
	RenderingServer.global_shader_parameter_set("land_on", 1.0 if l else 0.0)
	if hills: hills.visible = l != null
	ground_plane.position.y = -0.62 if l else 0.0
	if not l: return
	chart = ImageTexture.create_from_image(Image.create_from_data(l.nx, l.nd, false, Image.FORMAT_R8, l.raw)); RenderingServer.global_shader_parameter_set("land_map", chart); RenderingServer.global_shader_parameter_set("land_box", Vector4(l.x0, l.d0, l.inch, 0.0)); field.set_shader_parameter("bed", Vector4(l.long * 0.5, l.slope, l.bend, 1.5)); field.set_shader_parameter("broad", 5.0)
	if hills: return
	var v := PackedVector3Array(); var up := PackedVector3Array(); var ix := PackedInt32Array(); v.resize(l.nx * l.nd); up.resize(v.size()); up.fill(Vector3.UP)
	for j in l.nd:
		for i in l.nx:
			var o := j * l.nx + i; v[o] = Vector3(l.x0 + i * l.inch, l.h[o] + l.tall[o], -(l.d0 + j * l.inch))
			if i < l.nx - 1 and j < l.nd - 1: ix.append_array([o, o + l.nx, o + 1, o + 1, o + l.nx, o + l.nx + 1])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = up; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	hills = MeshInstance3D.new(); hills.mesh = m; hills.material_override = field; hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(hills)
var field: ShaderMaterial; var shown := ""; var lit := {} ## lit: the picture of the field and the lens it was drawn through, for the soldiers standing on it
## The picture of the field that belongs to this side and this shape of screen.
func _show() -> void:
	var n := "%s_%s_%s" % [scene, "att" if attack else "def", "wide" if spread else "tall"]
	if n == shown: return
	shown = n; var c: Dictionary = VIEWS.data[n]; for a: String in blazes: for q: Node3D in blazes[a]: q.visible = (a == "att") == attack
	heaps = heap_at.get("att" if attack else "def", [])
	var at_ := Transform3D(Basis(Vector3.UP, PI if attack else 0.0) * Basis(Vector3.RIGHT, -deg_to_rad(float(c.get("pitch", PITCH)))), Vector3(c.pos[0], c.pos[1], c.pos[2]))
	var lens := Projection.create_perspective(c.fov, c.asp, 1.0, 140.0) * Projection(at_.affine_inverse()); var pic := _pic(n); var dusk := _pic(n + "_s")
	lit = {"lens": lens, "plate": pic, "dusk": dusk, "in_field": 1.0}
	if pools: pools.set_shader_parameter("lens", lens); pools.set_shader_parameter("plate", pic)
	for m in [field, masonry]: m.set_shader_parameter("lens", lens); m.set_shader_parameter("plate", pic); m.set_shader_parameter("dusk", dusk)
static var pics := {} ## pictures still in use somewhere are not unpacked twice
static func _pic(n: String) -> Texture2D: # kept as drawn: the engine's own packing makes these four times as big to download
	var had: Texture2D = pics[n].get_ref() if pics.has(n) else null
	if had: return had
	var im := Image.new(); im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/field/%s.webp" % n)); im.generate_mipmaps(); var t := ImageTexture.create_from_image(im); pics[n] = weakref(t); return t
var spread := false
func set_wide(on: bool) -> void:
	spread = on
	for n in wide: n.visible = on
func _sides() -> void:
	## Only for wide screens: the wall and the forest go on past the phone view. Nothing here touches the battlefield.
	for c in castle_parts.duplicate(): for sx in [-1.0, 1.0]: var i := MeshInstance3D.new(); i.mesh = c.mesh; i.material_override = c.material_override; i.position = c.position + Vector3(sx * 9.0, 0, 0); i.cast_shadow = c.cast_shadow; add_child(i)
func _seamless(fn: FastNoiseLite) -> Image:
	var im := fn.get_seamless_image(256, 256); im.generate_mipmaps(); return im
func _grid() -> void:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(5, 2); grid = m; m.mesh = p; m.position = Vector3(0, 0.012, -1); grid_mat = ShaderMaterial.new(); grid_mat.shader = load("res://shaders/grid.gdshader"); m.material_override = grid_mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
var castle_parts: Array[MeshInstance3D] = [];
var noise: ImageTexture
func _stone(c: Color, gain: float, size: float, vcol := 0.0, moss := 0.5) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/stone.gdshader"); m.set_shader_parameter("noise", noise); m.set_shader_parameter("tex_d", tx("rock_wall_08_diff_1k")); m.set_shader_parameter("tex_n", tx("rock_wall_08_nor_gl_1k"))
	m.set_shader_parameter("tint", c); m.set_shader_parameter("gain", gain); m.set_shader_parameter("scale", size); m.set_shader_parameter("vcol", vcol); m.set_shader_parameter("moss", moss); return m
var gatehouse: Array[Node3D] = []; var leaves: Array[ShaderMaterial] = []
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
	var ms := meshes("castle"); var st := _stone(Color(0.90, 0.87, 0.90), 0.86, 0.55, 0.45, 0.35); st.set_shader_parameter("bounce", 0.13)
	# the attacker's goal. It faces away from the sun, so a little of the field's light is given back by hand
	var gw := ShaderMaterial.new(); gw.shader = load("res://shaders/gate.gdshader"); gw.set_shader_parameter("tex", tx("dead_tree_trunk_diff")); gw.set_shader_parameter("tint", Color(0.98, 0.80, 0.64)); gw.set_shader_parameter("own", Color(0.95, 0.82, 0.70))
	var gi: ShaderMaterial = gw.duplicate(); gi.set_shader_parameter("iron", 1.0); gi.set_shader_parameter("tint", Color(0.24, 0.24, 0.27)); gi.set_shader_parameter("own", Color(0.55, 0.55, 0.62)); leaves = [gw, gi]
	var dk := StandardMaterial3D.new(); dk.albedo_color = Color(0.012, 0.010, 0.010); dk.roughness = 1.0; dk.metallic_specular = 0.0 # what a broken plank shows
	for n: String in ms.keys():
		if not n.begins_with("gate"): continue
		var i := MeshInstance3D.new(); i.mesh = ms[n]; i.material_override = {"stone": st, "wood": gw, "iron": gi, "dark": dk}[n.get_slice("_", 1)]; i.position = Vector3(0, -0.22, 0.62); i.visible = false; add_child(i); gatehouse.append(i); if n.ends_with("dark") or n.ends_with("iron"): i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # behind or on the planks, whose shadow covers theirs
		ms.erase(n)
	for n: String in ms: var i := MeshInstance3D.new(); i.mesh = ms[n]; i.material_override = masonry; i.position = Vector3(0, -0.22, 0.62); add_child(i); castle_parts.append(i); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # its shade is in the picture already
## The last cities burn (PG-REQ-211): real flames over the heaps that were painted alight. heaps: where they are, for smoke and sparks.
var blazes := {}; var heap_at := {}; var heaps: Array = []
func _blaze(a: String) -> void:
	var fire := []; var glow := []; heap_at[a] = []; var n0 := get_child_count()
	for f: Array in VIEWS.data.get("ruin_%s_tall" % a, {}).get("fires", []):
		var p := Vector3(f[0] - signf(f[0]) * 0.12, f[1], f[2]); var s := float(f[3]); heap_at[a].append(p)
		for k in 6: var t: float = s * [0.92, 0.66, 0.58, 0.46, 0.40, 0.34][k]; fire.append(Transform3D(Basis().scaled(Vector3(t * 0.9, t * 1.1, t)), p + Vector3([0.0, 0.16, -0.15, 0.05, -0.08, 0.20][k], t * 0.42 - 0.05, [0.0, 0.34, -0.36, 0.66, -0.68, -0.10][k])))
		glow.append(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * 4.6 * s), Vector3(p.x - signf(p.x) * 0.55, 0.025, p.z)))
	var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/flame.gdshader"); fm.set_shader_parameter("sheet", load("res://assets/fx_sheet.png")); fm.set_shader_parameter("power", 0.62); multi(QuadMesh.new(), fm, fire, false); multi(QuadMesh.new(), pools, glow, false)
	blazes[a] = range(n0, get_child_count()).map(func(i: int) -> Node: return get_child(i))
func _fort() -> void: ## the walls are in the picture; only their torches burn
	for q in 6:
		for side in [-1.0, 1.0]: var kind := "b" if (q + int(side > 0.0)) % 3 == 1 else "a"; flames.append(Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(side * 3.22, 0, -1.75 - q * 4.0)) * Vector3(-0.36, 0.90, 0.0 if kind == "a" else 1.98))
	var fire := []; var glow := []
	for p: Vector3 in flames: fire.append(Transform3D(Basis().scaled(Vector3(0.62, 0.62, 0.62)), p + Vector3(0, 0.24, 0))); glow.append(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * 3.2), Vector3(p.x - signf(p.x) * 0.35, 0.02, p.z)))
	for v: Array in [[fire, 0], [glow, 1]]: var qm := QuadMesh.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/%s.gdshader" % ("flame" if v[1] else "torch")); sm.set_shader_parameter("glow", 1) if v[1] else sm.set_shader_parameter("sheet", load("res://assets/fx_sheet.png")); multi(qm, sm, v[0], false); pools = sm if v[1] else pools
# ------------------------------------------------------------ the hour and the weather. Looks only: the rules are the same in rain and at night
## sun and sky: colours that multiply those of a clear day; veil: how far clouds soften the shade; wet: rain; haze: mist, a = how thick at the far end
const MOODS := {
	"day": {}, "mist": {"sun": Color(0.70, 0.68, 0.64), "sky": Color(0.98, 1.04, 1.10), "veil": 0.45, "haze": Color(0.40, 0.43, 0.44, 0.78)},
	"dusk": {"sun": Color(1.10, 0.74, 0.48), "sky": Color(0.74, 0.70, 0.90), "haze": Color(0.42, 0.24, 0.16, 0.30)},
	"fog": {"sun": Color(0.52, 0.53, 0.54), "sky": Color(1.10, 1.14, 1.18), "veil": 0.80, "men": 1.25, "haze": Color(0.50, 0.53, 0.55, 1.0)}, # these two only come over a field and pass (PG-REQ-311)
	"gale": {"sun": Color(0.90, 0.82, 0.68), "sky": Color(0.96, 0.94, 0.92), "veil": 0.30, "haze": Color(0.50, 0.40, 0.26, 0.66)},
	"rain": {"sun": Color(0.33, 0.38, 0.43), "sky": Color(1.45, 1.58, 1.72), "veil": 0.75, "wet": 1.0, "men": 1.45, "haze": Color(0.20, 0.23, 0.26, 0.45)},
	"night": {"sun": Color(0.48, 0.62, 0.92), "sky": Color(0.88, 1.04, 1.45), "veil": 0.2, "men": 1.35, "haze": Color(0.05, 0.07, 0.13, 0.42)},
	"eve": {"sun": Color(1.04, 0.90, 0.74), "sky": Color(0.88, 0.98, 1.20), "haze": Color(0.26, 0.20, 0.22, 0.30)}, # evening between warm walls: the shade is blue, or red coats would be lost on red stone
	"blaze": {"sun": Color(1.02, 0.86, 0.74), "sky": Color(1.10, 1.16, 1.30), "veil": 0.30, "men": 1.55, "haze": Color(0.15, 0.095, 0.07, 0.40)}} # night over a burning city: smoke lit from below
const CLOUDS := {"day": 0.52, "dusk": 0.46, "eve": 0.46, "gale": 0.55, "night": 0.34} ## how dark the shade of single clouds is over open country; under a closed sky there is none
const MUTE := {"dusk": 0.34, "night": 0.50, "mist": 0.15, "rain": 0.18, "fog": 0.25} ## how much colour open country loses
const OPEN := {"dusk": {"sun": Color(1.14, 0.86, 0.62), "sky": Color(0.70, 0.74, 0.92), "haze": Color(0.36, 0.27, 0.22, 0.22)}, "night": {"sun": Color(0.36, 0.49, 0.76), "sky": Color(0.60, 0.77, 1.16), "veil": 0.2, "men": 1.75, "haze": Color(0.04, 0.06, 0.12, 0.42)}} ## the same hours over open country, where nothing else breaks up the colour
const SNOW_NIGHT := {"sun": Color(0.21, 0.26, 0.36), "sky": Color(0.44, 0.52, 0.68), "veil": 0.2, "men": 2.0, "haze": Color(0.04, 0.06, 0.10, 0.30)} ## snow gives back so much light that the common night would glow on it
const LIFT := {"fog": 0.44, "gale": 0.44, "day": 0.46, "mist": 0.40, "dusk": 0.40, "eve": 0.42, "rain": 0.38, "night": 0.24, "blaze": 0.46} ## how much the men are brightened to stand out from the ground
const HOURS := {"A02": "mist", "A03": "dusk", "A05": "rain", "A06": "night", "B02": "rain", "B04": "mist", "B05": "dusk", "B06": "night", "C01": "mist", "C02": "dusk", "C03": "mist", "C05": "rain", "C06": "night", "E01": "dusk"}
## The strategy mode: each foe comes in weather of his own, the same every time, so that a field is known by its look.
const SKIES := {"rush": "dusk", "boom": "day", "wall": "rain", "ford:rush": "mist", "ford:boom": "dusk", "ford:wall": "night", "snow:rush": "dusk", "snow:boom": "day", "snow:wall": "mist"}
var mood := "day"; var clear := {}; var rain: MultiMeshInstance3D
static func hour(id: String, seed_ := 0) -> String: return "night" if HardStage.is_hard(id) else HOURS.get(id, "day") if id != Expedition.ID else ["day", "dusk", "rain", "night"][absi(seed_) % 4] # mist is kept for the trait that shortens every bow
## to, k: another sky that is coming over this one, and how far it has come. A dark hour stays dark under it.
static func between(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var m := {}; var u := Color(0, 0, 0, 0)
	for c: String in ["sun", "sky"]: m[c] = (a.get(c, Color.WHITE) as Color).lerp(b.get(c, Color.WHITE), k)
	var h: Color = a.get("haze", u); var g: Color = b.get("haze", u); if h.a <= 0.0: h = Color(g, 0.0)
	if g.a <= 0.0: g = Color(h, 0.0)
	m.haze = h.lerp(g, k); m.veil = lerpf(a.get("veil", 0.0), b.get("veil", 0.0), k); m.men = lerpf(a.get("men", 1.0), b.get("men", 1.0), k); return m
static func share(n: String, k: float) -> float: return k * (0.55 if n in ["night", "blaze"] else 1.0)
func _light(n: String) -> Dictionary: return SNOW_NIGHT if n == "night" and scene in WILDS and scene in WINTERS else OPEN[n] if scene in WILDS and OPEN.has(n) else MOODS[n]
func _by_night(to: String) -> Dictionary: ## weather that comes after dark leaves it dark (PG-REQ-354)
	var m: Dictionary = _light("night").duplicate(); var w: Dictionary = MOODS[to]; var h: Color = w.get("haze", Color(0, 0, 0, 0)); m.veil = maxf(float(m.get("veil", 0.0)), float(w.get("veil", 0.0)))
	if h.a > 0.0: m.haze = Color(h.r * 0.26, h.g * 0.30, h.b * 0.40, h.a * 0.85)
	return m
func weather(n: String, to := "", part := 0.0) -> void:
	n = fit(scene, n); var from := n
	if clear.is_empty(): clear = {"sun": sun.light_color, "power": sun.light_energy, "dark": sun.shadow_opacity, "blur": sun.shadow_blur, "sky": air.ambient_light_color, "sky_power": air.ambient_light_energy, "fog": air.fog_light_color}
	var m: Dictionary = _light(n)
	if to != "":
		var full := float(m.get("wet", 0.0)); m = between(m, _light(to) if to == "night" else _by_night(to) if n == "night" and scene in WILDS else MOODS[to], share(n, part)); var fall := lerpf(full, float(MOODS[to].get("wet", 0.0)), part); if fall > 0.02: m.wet = fall
		if part >= 0.5: n = to
	mood = n; var s: Color = m.get("sun", Color.WHITE); var k: Color = m.get("sky", Color.WHITE); var veil := float(m.get("veil", 0.0)); var h: Color = m.get("haze", Color(0, 0, 0, 0))
	# soldiers keep half their daylight colours, or red and blue could not be told apart at dusk and in the dark
	var paint := [field, masonry]; var on_field := s; var over_field := k; var fair := float(m.get("men", 1.0)); s = s.lerp(Color.WHITE * maxf(s.get_luminance(), 0.45), 0.6 if n != "day" else 0.0) * fair; k = k.lerp(Color.WHITE * k.get_luminance(), 0.4) * fair
	var top := maxf(s.r, maxf(s.g, s.b)); sun.light_color = clear.sun * (s / top); sun.light_energy = float(clear.power) * top; sun.shadow_opacity = float(clear.dark) * (1.0 - 0.35 * veil); sun.shadow_blur = float(clear.blur) * (1.0 + 2.0 * veil)
	var hi := maxf(k.r, maxf(k.g, k.b)); air.ambient_light_color = clear.sky * (k / hi); air.ambient_light_energy = float(clear.sky_power) * hi * (1.0 + 0.5 * veil)
	air.fog_enabled = h.a > 0.0; air.fog_light_color = Color(h, 1.0) if h.a > 0.0 else clear.fog; air.fog_density = h.a * 0.55; air.fog_depth_curve = 1.4; s = on_field; k = over_field
	for q: ShaderMaterial in paint:
		q.set_shader_parameter("sunny", Vector3(s.r, s.g, s.b)); q.set_shader_parameter("heaven", Vector3(k.r, k.g, k.b)); q.set_shader_parameter("veil", veil); q.set_shader_parameter("mute", lerpf(float(MUTE.get(from, 0.0)), float(MUTE.get(to if to != "" else from, 0.0)), part) if scene in WILDS else 0.0); q.set_shader_parameter("clouded", lerpf(float(CLOUDS.get(from, 0.0)), float(CLOUDS.get(to if to != "" else from, 0.0)), part) if scene in WILDS else 0.0); q.set_shader_parameter("soak", float(m.get("wet", 0.0))); q.set_shader_parameter("haze", Vector4(h.r, h.g, h.b, h.a)); q.set_shader_parameter("into", 1.0 if attack else -1.0)
	if pools: pools.set_shader_parameter("power", {"night": 1.75, "dusk": 1.25, "eve": 1.3, "rain": 1.35}.get(n, 1.0))
	if (m.has("wet") or scene in WINTERS) and rain == null:
		rain = MultiMeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE; var drops := MultiMesh.new(); drops.transform_format = MultiMesh.TRANSFORM_3D; drops.mesh = q; drops.instance_count = 340; drops.custom_aabb = AABB(Vector3(-20, -5, -30), Vector3(40, 20, 45)); rain.multimesh = drops; var rm := ShaderMaterial.new(); rm.shader = load("res://shaders/rain.gdshader"); rm.render_priority = 100; rain.material_override = rm; rain.extra_cull_margin = 16000.0; rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(rain)
	if rain: rain.visible = float(m.get("wet", 0.0)) > 0.3 or scene in WINTERS; rain.material_override.set_shader_parameter("flake", 1.0 if scene in WINTERS else 0.0)
	storm = 5.0; sky_now = k; bolt = 0.0
## Far lightning in the rain: the whole sky brightens for a moment, twice, and the thunder comes later. True when it is due to be heard. calm: no flash at all.
var storm := 5.0; var bolt := 0.0; var roll := 0.0; var sky_now := Color.WHITE; var ambient := 0.0
func sky_tick(dt: float, calm: bool) -> bool:
	if mood != "rain" or dt <= 0.0: return false
	storm -= dt
	if storm <= 0.0: storm = rng.randf_range(11.0, 21.0); bolt = 0.0 if calm else 0.55; roll = rng.randf_range(0.9, 1.9); ambient = air.ambient_light_energy
	if bolt > 0.0:
		bolt = maxf(0.0, bolt - dt); var f := 1.0 + 0.85 * (bolt / 0.55) * (1.0 if bolt > 0.42 or bolt < 0.30 else 0.15) if bolt > 0.0 else 1.0; air.ambient_light_energy = ambient * f
		for q: ShaderMaterial in [field, masonry]: q.set_shader_parameter("heaven", Vector3(sky_now.r, sky_now.g, sky_now.b) * f)
	if roll > 0.0: roll -= dt; return roll <= 0.0
	return false
