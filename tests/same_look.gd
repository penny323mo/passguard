extends SceneTree
## Same picture, less work: draws both fields with the shaders in the project and with older copies, and compares.  -- <dir with old .gdshader files> <out dir>
func _init() -> void: _run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var bad := 0
	for kind: String in ["forest", "fort"]:
		var sv := SubViewport.new(); sv.size = Vector2i(804, 1748); sv.own_world_3d = true; sv.msaa_3d = Viewport.MSAA_2X; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(sv); var env := BattleEnv.new(kind); sv.add_child(env); var cam := Camera3D.new(); cam.near = 1.0; cam.far = 60.0; sv.add_child(cam); cam.current = true; env.place(cam, sv.size)
		for n in get_nodes_in_group("plants"): n.visible = false # leaves sway with the clock
		for n in env.find_children("*", "GeometryInstance3D", true, false): var fm := (n as GeometryInstance3D).material_override as ShaderMaterial; if fm and fm.shader.resource_path.ends_with("flame.gdshader"): n.visible = false
		var pics: Array[Image] = []
		for old in 2:
			if old: # swap in the older code
				for n in env.find_children("*", "GeometryInstance3D", true, false):
					var m := (n as GeometryInstance3D).material_override as ShaderMaterial
					if m and m.shader and FileAccess.file_exists(a[0] + "/" + m.shader.resource_path.get_file()): var s := Shader.new(); s.code = FileAccess.get_file_as_string(a[0] + "/" + m.shader.resource_path.get_file()); m.shader = s
			for i in 12: await process_frame
			await RenderingServer.frame_post_draw; pics.append(sv.get_texture().get_image()); pics[-1].save_png("%s/%s_%s.png" % [a[1], kind, ["new", "old"][old]])
		var worst := 0.0; var sum := 0.0; var n := 0; var over := 0
		for y in range(0, 1748, 2): for x in range(0, 804, 2): var p := pics[0].get_pixel(x, y); var q := pics[1].get_pixel(x, y); var d := maxf(absf(p.r - q.r), maxf(absf(p.g - q.g), absf(p.b - q.b))) * 255.0; worst = maxf(worst, d); sum += d; n += 1; over += int(d > 6.0)
		var ok := sum / n < 0.5 and float(over) / n < 0.002; bad += int(not ok); print("%s LOOK-%s  mean %.3f of 255, worst %.0f, points over 6: %.3f %%" % ["PASS" if ok else "FAIL", kind, sum / n, worst, 100.0 * over / n]); sv.queue_free()
	print("LOOK FAILED ", bad); quit(bad)
