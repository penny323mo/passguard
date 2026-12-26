extends SceneTree
## Every unit mesh the game draws, posed by the crowd shader in the web renderer, against the same mesh posed on the CPU. Catches bodies torn by a renderer difference.
## godot --path game --rendering-method gl_compatibility --script ../tests/skin_web.gd [-- <picture folder>]
const PX := 256; const FLOATS := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
func _initialize() -> void: run.call_deferred()
func view(mesh: Mesh, mat: Material, row: int, hi: float) -> SubViewport:
	var sv := SubViewport.new(); sv.size = Vector2i(PX, PX); sv.own_world_3d = true; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(sv)
	var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; we.environment.background_color = Color(0, 1, 0); we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; we.environment.ambient_light_color = Color.WHITE; sv.add_child(we)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = hi * 2.2; c.near = 0.1; c.far = 50.0; c.rotation_degrees = Vector3(-50, 25, 0); c.position = Vector3(0, hi * 0.4, 0) + c.basis.z * 20.0; sv.add_child(c); c.current = true
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = mesh; m.instance_count = 1; m.set_instance_transform(0, Transform3D()); m.set_instance_color(0, Color(1, 1, 1, 0)); m.set_instance_custom_data(0, Color(row, 0, 0, 0)); m.custom_aabb = AABB(Vector3.ONE * -20, Vector3.ONE * 40)
	var n := MultiMeshInstance3D.new(); n.multimesh = m; n.material_override = mat; sv.add_child(n); return sv
func posed(U: UnitAssets, src: ArrayMesh, row: int) -> ArrayMesh:
	var a := src.surface_get_arrays(0); var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: Variant = a[Mesh.ARRAY_NORMAL]; var T: Variant = a[Mesh.ARRAY_TANGENT]; var I: PackedFloat32Array = PackedFloat32Array(); var W := I.duplicate(); var x := []
	var ci: Variant = a[Mesh.ARRAY_CUSTOM0]; var cw: Variant = a[Mesh.ARRAY_CUSTOM1]
	if ci is PackedByteArray: for i in P.size() * 4: I.append(ci.decode_half(i * 2)); W.append(cw.decode_half(i * 2))
	else: I = ci; W = cw
	for b in U.nb: x.append(U.xform(row, b))
	for i in P.size():
		var p := Vector3.ZERO; var q := Vector3.ZERO; var t := Vector3.ZERO
		for k in 4:
			var w := W[i * 4 + k]
			if w == 0.0: continue # unused places may name any bone
			var X: Transform3D = x[int(I[i * 4 + k] + 0.5)]; p += X * P[i] * w
			if N != null: q += X.basis * N[i] * w
			if T != null: t += X.basis * Vector3(T[i * 4], T[i * 4 + 1], T[i * 4 + 2]) * w
		P[i] = p
		if N != null: N[i] = q.normalized()
		if T != null: t = t.normalized(); T[i * 4] = t.x; T[i * 4 + 1] = t.y; T[i * 4 + 2] = t.z
	var zero := PackedFloat32Array(); var one := PackedFloat32Array(); zero.resize(P.size() * 4); one.resize(P.size() * 4)
	for i in P.size(): one[i * 4] = 1.0
	a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TANGENT] = T; a[Mesh.ARRAY_CUSTOM0] = zero; a[Mesh.ARRAY_CUSTOM1] = one
	var r := ArrayMesh.new(); r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, FLOATS); return r
func run() -> void:
	var out := "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]; var fails := 0; var total := 0
	if RenderingServer.get_current_rendering_method() != "gl_compatibility": print("FAIL not the web renderer"); quit(1); return
	var id := Image.create(6, 1, false, Image.FORMAT_RGBAF); for b in 2: for r in 3: var c := [0.0, 0.0, 0.0, 0.0]; c[r] = 1.0; id.set_pixel(b * 3 + r, 0, Color(c[0], c[1], c[2], c[3]))
	var still := ImageTexture.create_from_image(id)
	for n: String in ["archer", "guard", "light", "axe", "giant", "general", "lancer"]:
		var U := UnitAssets.new(n); var hi := 0.0
		for p: Vector3 in U.lods[2].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: hi = maxf(hi, p.length())
		var ma := ShaderMaterial.new(); ma.shader = load("res://shaders/crowd.gdshader"); U.textures(ma); ma.set_shader_parameter("bones", U.tex); var mb: ShaderMaterial = ma.duplicate(); mb.set_shader_parameter("bones", still)
		for m: Array in [["near", U.lods[3]], ["fine", U.lods[1]], ["far", U.lods[2]], ["shadow", U.shade]]:
			var worst := 0.0
			for row: int in [0, U.rows / 3, U.rows - 1]:
				var va := view(m[1], ma, row, hi); var vb := view(posed(U, m[1], row), mb, 0, hi); for f in 4: await RenderingServer.frame_post_draw
				var A := va.get_texture().get_image(); var B := vb.get_texture().get_image(); var bad := 0; var body := 0
				for y in PX: for x in PX:
					var p := A.get_pixel(x, y); var q := B.get_pixel(x, y); var on := q.g < 0.98 or q.r > 0.05
					body += int(on); bad += int((p.g < 0.98 or p.r > 0.05) != on) if m[0] == "shadow" else int(absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > 0.25) # a shadow mesh has no normals and only its outline is ever seen
				worst = maxf(worst, bad / maxf(body, 1.0)); if body < 500: worst = 1.0
				if out != "": A.save_png("%s/%s_%s_%d_shader.png" % [out, n, m[0], row]); B.save_png("%s/%s_%s_%d_cpu.png" % [out, n, m[0], row])
				va.queue_free(); vb.queue_free()
			var good := worst < 0.03; # edge pixels alone reach 2 % on the small lancer; torn bodies in 1.0.1 began at 3.6 %
			total += 1; fails += int(not good); print("%s ART-skin-%s-%s  worst picture %.2f %% different" % ["PASS" if good else "FAIL", n, m[0], worst * 100.0])
	print("SKIN %d passed, %d failed" % [total - fails, fails]); quit(mini(fails, 100))
