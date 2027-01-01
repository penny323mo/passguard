extends SceneTree
## Leaner soldier meshes from the finished ones, with the engine's simplifier: it guards normals and texture seams, so helmets and shields stay whole.
## lod3: ordinary soldiers near the wall, from lod1.  shadow: outline only, from lod2 with split vertices joined.   godot --headless --path game --script ../tools/pipeline/lean.gd
func _initialize() -> void:
	for n: String in Sim.NAMES + ["peasant", "off_yu", "off_fei", "off_bei", "off_bu", "off_xiong", "off_cao", "off_liao", "off_chu", "off_he", "off_qiong", "off_yun", "off_dao", "off_en", "off_dame", "off_zhou", "off_ning", "off_liang", "off_zhong", "off_zheng", "off_miao", "off_xun", "off_tai", "off_cheng"]:
		if not OS.get_cmdline_user_args().is_empty() and not n in OS.get_cmdline_user_args(): continue
		var b := "res://assets/units/" + n
		if n in ["light", "axe", "guard", "archer", "peasant"]: _make(b + "_lod1.mesh.bin", b + "_lod3.mesh.bin", false, 1900)
		if FileAccess.file_exists(b + "_lod2.mesh.bin"): _make(b + "_lod2.mesh.bin", b + "_shadow.mesh.bin", true, 1000 if n == "lancer" else 480)
	quit()
func _make(from: String, to: String, outline: bool, least: int) -> void:
	var f := FileAccess.open(from, FileAccess.READ); var nv := f.get_32(); var ni := f.get_32(); var r := f.get_buffer(nv * 48).to_float32_array(); var bi := f.get_buffer(nv * 16).to_float32_array(); var bw := f.get_buffer(nv * 16).to_float32_array(); var ix := f.get_buffer(ni * 4).to_int32_array()
	if outline:
		var seen := {}
		for q in ni: var i := ix[q]; var k := [r[i*12], r[i*12+1], r[i*12+2], bi.slice(i*4, i*4+4), bw.slice(i*4, i*4+4)]; if not seen.has(k): seen[k] = i
		for q in ni: var i := ix[q]; ix[q] = seen[[r[i*12], r[i*12+1], r[i*12+2], bi.slice(i*4, i*4+4), bw.slice(i*4, i*4+4)]]
	var P := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); P.resize(nv); N.resize(nv); U.resize(nv)
	for i in nv: P[i] = Vector3(r[i*12], r[i*12+1], r[i*12+2]); N[i] = Vector3.UP if outline else Vector3(r[i*12+3], r[i*12+4], r[i*12+5]); U[i] = Vector2.ZERO if outline else Vector2(r[i*12+10], r[i*12+11])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = ix
	var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(60.0, 25.0, []); var best := ix; var err := 0.0
	for k in im.get_surface_lod_count(0):
		var l := im.get_surface_lod_indices(0, k)
		if l.size() / 3 >= least and l.size() < best.size(): best = l; err = im.get_surface_lod_size(0, k)
	var map := {}; var keep := PackedInt32Array(); var out := PackedInt32Array()
	for i in best:
		if not map.has(i): map[i] = keep.size(); keep.append(i)
		out.append(map[i])
	var w := FileAccess.open(to, FileAccess.WRITE); w.store_32(keep.size()); w.store_32(out.size())
	for v: Array in [[r, 12], [bi, 4], [bw, 4]]:
		var o := PackedFloat32Array()
		for i in keep: o.append_array(v[0].slice(i * v[1], i * v[1] + v[1]))
		w.store_buffer(o.to_byte_array())
	w.store_buffer(out.to_byte_array()); print(to.get_file(), " ", nv, " vertices ", ni / 3, " -> ", keep.size(), " vertices ", out.size() / 3, "  error %.3f" % err)
