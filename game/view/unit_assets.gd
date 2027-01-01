class_name UnitAssets extends RefCounted
## Loads the baked unit files (mesh, bone matrices, clip table) and builds engine resources.
var name: String; var nb: int; var rows: int; var clips: Dictionary; var data: PackedFloat32Array
static var half := true ## half floats: under 1 mm of error on a soldier, half the memory traffic
var lods: Array[ArrayMesh] = []; var tex: ImageTexture; var tris: Array[int] = []; var shade: ArrayMesh ## shade: the light mesh for shadows, joined across texture seams

## One entry per Sim.Kind. The element archer shares the archer files; the catapult is a rigid model drawn by Machines.
static func all(bones := false) -> Array:
	var a := []
	for n in Sim.NAMES: a.append(null if n == "catapult" else (a[0] if n == "hero" else UnitAssets.new(n, bones)))
	a.append(UnitAssets.new("peasant", bones) if FileAccess.file_exists("res://assets/units/peasant_anim.bin") else a[Sim.Kind.LIGHT]); return a

func _init(n: String, bones := false, moves := "") -> void: ## moves: whose way of moving, when he has none of his own
	name = n; var b := "res://assets/units/%s" % n; var mv := "res://assets/units/%s" % (moves if moves != "" else n); var f := FileAccess.open(mv + "_anim.bin", FileAccess.READ); rows = f.get_32(); nb = f.get_32(); data = f.get_buffer(rows * nb * 48).to_float32_array()
	clips = JSON.parse_string(FileAccess.get_file_as_string(mv + "_anim.json"))
	# Blender (x, y, z) -> Godot (x, z, -y): conjugate every matrix
	var o := PackedFloat32Array(); o.resize(data.size()); var m := data
	for i in range(0, m.size(), 12):
		o[i] = m[i]; o[i+1] = m[i+2]; o[i+2] = -m[i+1]; o[i+3] = m[i+3]
		o[i+4] = m[i+8]; o[i+5] = m[i+10]; o[i+6] = -m[i+9]; o[i+7] = m[i+11]
		o[i+8] = -m[i+4]; o[i+9] = -m[i+6]; o[i+10] = m[i+5]; o[i+11] = -m[i+7]
	data = o; var bi := Image.create_from_data(nb * 3, rows, false, Image.FORMAT_RGBAF, o.to_byte_array())
	if half: bi.convert(Image.FORMAT_RGBAH)
	tex = ImageTexture.create_from_image(bi)
	for l in 4: # the finest mesh is only for rendering pictures; web builds leave it out
		var p := "%s_lod%d.mesh.bin" % [b, l]
		if l == 3 and not FileAccess.file_exists(p): lods.append(lods[1]); continue # large or rare units keep the fine mesh
		lods.append(_mesh(p if FileAccess.file_exists(p) else "%s_lod1.mesh.bin" % b, bones) if l != 0 or not Platform.web() else null)

	shade = lods[2] if bones else _joined(_mesh(b + "_shadow.mesh.bin", false))

static func _joined(m: ArrayMesh) -> ArrayMesh: ## a shadow needs positions and bones only, so vertices split for texture or shading become one again
	var a := m.surface_get_arrays(0); var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]; var W: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]; var seen := {}; var to := PackedInt32Array(); to.resize(P.size()); var p := PackedVector3Array(); var bi := PackedFloat32Array(); var bw := PackedFloat32Array()
	for i in P.size():
		var k := [P[i], I.slice(i * 4, i * 4 + 4), W.slice(i * 4, i * 4 + 4)]
		if not seen.has(k): seen[k] = p.size(); p.append(P[i]); bi.append_array(k[1]); bw.append_array(k[2])
		to[i] = seen[k]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in ix.size(): ix[i] = to[ix[i]]
	var o := []; o.resize(Mesh.ARRAY_MAX); o[Mesh.ARRAY_VERTEX] = p; o[Mesh.ARRAY_CUSTOM0] = bi; o[Mesh.ARRAY_CUSTOM1] = bw; o[Mesh.ARRAY_INDEX] = ix
	var r := ArrayMesh.new(); r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)); r.custom_aabb = m.custom_aabb; return r

func _mesh(path: String, bones: bool) -> ArrayMesh:
	var f := FileAccess.open(path, FileAccess.READ); var nv := f.get_32(); var ni := f.get_32(); var r := f.get_buffer(nv * 48).to_float32_array(); var bi := f.get_buffer(nv * 16).to_float32_array(); var bw := f.get_buffer(nv * 16).to_float32_array(); var idx := f.get_buffer(ni * 4).to_int32_array()
	var P := PackedVector3Array(); var N := PackedVector3Array(); var T := PackedFloat32Array(); var U := PackedVector2Array(); P.resize(nv); N.resize(nv); T.resize(nv * 4); U.resize(nv)
	for i in nv:
		var k := i * 12; P[i] = Vector3(r[k], r[k+2], -r[k+1]); N[i] = Vector3(r[k+3], r[k+5], -r[k+4]); T[i*4] = r[k+6]; T[i*4+1] = r[k+8]; T[i*4+2] = -r[k+7]; T[i*4+3] = r[k+9]; U[i] = Vector2(r[k+10], r[k+11])
	for i in range(0, ni, 3): var q := idx[i]; idx[i] = idx[i+2]; idx[i+2] = q                      # Godot uses clockwise front faces
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TANGENT] = T; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = idx; var fl := 0
	# full floats for bones and weights: with half floats the web renderer tears bodies apart (tests/skin_web.gd)
	if bones: a[Mesh.ARRAY_BONES] = PackedInt32Array(Array(bi)); a[Mesh.ARRAY_WEIGHTS] = bw
	else: a[Mesh.ARRAY_CUSTOM0] = bi; a[Mesh.ARRAY_CUSTOM1] = bw; fl = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl); me.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 5, 6)); tris.append(ni / 3); return me

func textures(m: ShaderMaterial) -> void:
	for t in ["albedo", "orm", "normal"]: m.set_shader_parameter("t_" + t, load("res://assets/units/%s_%s.png" % [name, t]))

func xform(row: int, bone: int) -> Transform3D:
	var i := (row * nb + bone) * 12; var m := data
	return Transform3D(Basis(Vector3(m[i], m[i+4], m[i+8]), Vector3(m[i+1], m[i+5], m[i+9]), Vector3(m[i+2], m[i+6], m[i+10])), Vector3(m[i+3], m[i+7], m[i+11]))
