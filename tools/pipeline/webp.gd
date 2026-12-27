extends SceneTree
## webp.gd -- <out dir> <pictures...> : the drawn fields, small enough to keep in Git and to download. n.webp holds the colour; n_s.webp, half the size, how much light is left in shade.
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var q := float(OS.get_environment("Q")) if OS.get_environment("Q") != "" else 0.85
	for p in a.slice(1):
		var im := Image.load_from_file(p); var n := a[0].path_join(p.get_file().get_basename()); var by := im.get_data(); var w := im.get_width(); var h := im.get_height(); var g := PackedByteArray(); g.resize(w * h)
		for i in w * h: g[i] = by[i * 4 + 3]
		var s := Image.create_from_data(w, h, false, Image.FORMAT_L8, g); s.resize(w / 2, h / 2, Image.INTERPOLATE_LANCZOS); im.convert(Image.FORMAT_RGB8); s.convert(Image.FORMAT_RGB8); im.save_webp(n + ".webp", true, q); s.save_webp(n + "_s.webp", true, 0.6)
		print(p.get_file(), " ", FileAccess.get_file_as_bytes(n + ".webp").size() / 1024, " + ", FileAccess.get_file_as_bytes(n + "_s.webp").size() / 1024, " KB")
	quit()
