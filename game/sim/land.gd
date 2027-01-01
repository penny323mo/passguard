class_name Land extends RefCounted
## The lie of the land in the hero story (PG-REQ-251): how high each place is, where nobody can walk, and the way round. Baked by tools/pipeline/relief.py, the same file the ground was painted from. Holds no nodes.
const NAV := 2 ## a step of the way-finder is this many steps of the height grid
static var book := {}; static var known := {}
static var now: Land ## the land on the screen, or null where the field is flat: everything drawn is set on it
var nx := 0; var nd := 0; var x0 := 0.0; var d0 := 0.0; var inch := 1.0; var h := PackedFloat32Array(); var tall := PackedFloat32Array(); var shut := PackedByteArray(); var raw := PackedByteArray()
var long := 28.0; var half := 6.5; var keeps: Array = []; var camps: Array = []; var bend := 0.0; var river := false; var slope := 0.0; var sites: Array; var bush: Array; var perch: Array = []; var grid := AStarGrid2D.new(); var far_ := {}; var name_ := ""
static func of(kind: String) -> Land:
	if known.has(kind): return known[kind]
	if book.is_empty(): book = JSON.parse_string(FileAccess.get_file_as_string("res://data/relief.json"))
	known[kind] = Land.new(kind, book.lands[kind]) if book.lands.has(kind) else null
	return known[kind]
static func up(x: float, z: float) -> float: return now.at(x, -z) if now else 0.0 ## for the screen: how far to lift what stands at this place of the world
static func on(p: Vector3) -> Vector3: return Vector3(p.x, p.y + now.at(p.x, -p.z), p.z) if now else p
var peak := 1.6 ## nothing here is higher
static func country(m: CampMap, rim: int) -> Land: ## the heights of a great map, in the same shape for the screen
	var l := Land.new("", {}); l.inch = 0.5; l.x0 = -m.half - rim; l.d0 = -rim; l.nx = (m.size + rim * 2) * 2 + 1; l.nd = (m.deep + rim * 2) * 2 + 1; l.h.resize(l.nx * l.nd); l.peak = m.peak + 0.2
	for c in l.h.size(): l.h[c] = m.up(l.x0 + c % l.nx * 0.5, l.d0 + c / l.nx * 0.5)
	return l
func chart() -> Image: ## read by shaders/land.gdshaderinc; half floats, for a hill may be higher than a byte can tell
	var im := Image.create_empty(nx, nd, false, Image.FORMAT_RH); for c in h.size(): im.set_pixel(c % nx, c / nx, Color((h[c] + 1.0) / 2.55, 0, 0))
	return im
func _init(kind: String, o: Dictionary) -> void:
	if o.is_empty(): return
	name_ = kind; nx = int(o.nx); nd = int(o.nd); x0 = o.x0; d0 = o.d0; inch = o.step; long = o.long; half = o.half; bend = o.bend; camps = o.camps; for k: Array in o.keep: keeps.append(Vector2(k[0], k[1]))
	raw = Marshalls.base64_to_raw(o.h); shut = Marshalls.base64_to_raw(o.shut); var t := Marshalls.base64_to_raw(o.tall); h.resize(raw.size()); tall.resize(raw.size())
	for i in raw.size(): h[i] = raw[i] * 0.01 - 1.0; tall[i] = t[i] * 0.01
	river = o.river; slope = o.slope; sites = o.sites; bush = o.bush; perch = o.perch
	grid.region = Rect2i(0, 0, (nx + 1) / NAV, (nd + 1) / NAV); grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; grid.update()
	for j in grid.region.size.y:
		for i in grid.region.size.x:
			var a := i * NAV; var b := j * NAV; var no := absf(x0 + a * inch) > half - 0.1
			for v: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: var p := Vector2i(a, b) + v; if p.x >= 0 and p.y >= 0 and p.x < nx and p.y < nd and shut[p.y * nx + p.x]: no = true
			for k: Vector2 in keeps: if absf(x0 + a * inch - k.x) < 1.35 and absf(d0 + b * inch - k.y) < 0.75: no = true # the keeps themselves
			if no: grid.set_point_solid(Vector2i(i, j))
	_whole()
	perch = perch.map(func(z: Array) -> Array: # a high place that fell on the slope of its hill moves up to the top
		if at(z[0], z[1]) > 0.8: return z
		var best := z; var way := 0.2 if z[1] * 2.0 < long else -0.2 # both halves are searched alike
		for i in range(-8, 9):
			for j in range(-8, 9):
				var p := Vector2(z[0] + i * way, z[1] + j * way); if not closed(p.x, p.y) and at(p.x, p.y) > at(best[0], best[1]) + 0.02: best = [p.x, p.y]
		return best)
func _whole() -> void: ## a scrap of ground the way-finder cannot leave is no place to start from: only the one great open country stays
	var seen := {}; var best := {}; var size := grid.region.size
	for j in size.y:
		for i in size.x:
			var s := Vector2i(i, j); if seen.has(s) or grid.is_point_solid(s): continue
			var part := {s: true}; var line: Array[Vector2i] = [s]; var k := 0; seen[s] = true
			while k < line.size():
				var c := line[k]; k += 1
				for v: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q := c + v; if not grid.is_in_boundsv(q) or seen.has(q) or grid.is_point_solid(q): continue
					seen[q] = true; part[q] = true; line.append(q)
			if part.size() > best.size(): best = part
	for s: Vector2i in seen: if not best.has(s): grid.set_point_solid(s)
func at(x: float, d: float) -> float:
	var u := clampf((x - x0) / inch, 0.0, nx - 1.001); var v := clampf((d - d0) / inch, 0.0, nd - 1.001); var i := int(u); var j := int(v); u -= i; v -= j; var o := j * nx + i
	return lerpf(lerpf(h[o], h[o + 1], u), lerpf(h[o + nx], h[o + nx + 1], u), v)
func closed(x: float, d: float) -> bool: return shut[clampi(roundi((d - d0) / inch), 0, nd - 1) * nx + clampi(roundi((x - x0) / inch), 0, nx - 1)] != 0
func _cell(p: Vector2) -> Vector2i: return Vector2i(clampi(roundi((p.x - x0) / (inch * NAV)), 0, grid.region.size.x - 1), clampi(roundi((p.y - d0) / (inch * NAV)), 0, grid.region.size.y - 1))
func _place(c: Vector2i) -> Vector2: return Vector2(x0 + c.x * inch * NAV, d0 + c.y * inch * NAV)
func _free(c: Vector2i) -> Vector2i: ## the nearest place one can stand on
	if not grid.is_point_solid(c): return c
	for r in range(1, 14):
		var best := Vector2i(-1, -1); var bv := 1e9
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				if maxi(absi(i), absi(j)) != r: continue
				var q := c + Vector2i(i, j); if grid.is_in_boundsv(q) and not grid.is_point_solid(q) and Vector2(i, j).length() < bv: bv = Vector2(i, j).length(); best = q
		if best.x >= 0: return best
	return c
func open(p: Vector2) -> Vector2: return p if not closed(p.x, p.y) else _place(_free(_cell(p)))
func clear(a: Vector2, b: Vector2) -> bool: ## can one walk straight from here to there
	var u := (a.x - x0) / inch + 0.5; var v := (a.y - d0) / inch + 0.5; var du := (b.x - a.x) / inch; var dv := (b.y - a.y) / inch # every square the line touches, so that no corner is missed
	var i := floori(u); var j := floori(v); var n := absi(floori(u + du) - i) + absi(floori(v + dv) - j); var si := 1 if du > 0.0 else -1; var sj := 1 if dv > 0.0 else -1
	var ti := (float(i + int(si > 0)) - u) / du if du != 0.0 else INF; var tj := (float(j + int(sj > 0)) - v) / dv if dv != 0.0 else INF; var ei := absf(1.0 / du) if du != 0.0 else INF; var ej := absf(1.0 / dv) if dv != 0.0 else INF
	for k in n:
		if ti < tj:
			i += si; ti += ei
		else:
			j += sj; tj += ej
		if shut[clampi(j, 0, nd - 1) * nx + clampi(i, 0, nx - 1)]: return false
	return true
func way(a: Vector2, b: Vector2) -> Vector2: ## the next place to walk to on the way from a to b
	if clear(a, b): return b
	var foot := _free(_cell(a)); if not clear(a, _place(foot)): foot = _foot(a) # never one behind a thin wall
	var l := grid.get_id_path(foot, _free(_cell(b)), true); if l.size() < 2: return b
	var last := _place(l[1])
	if not clear(a, last): return _out(a, last) # in a nook of the rock: out of it first
	for i in range(2, l.size()):
		if i % 2 == 1 and i < l.size() - 1: continue
		var q := _place(l[i]); if not clear(a, q): break
		last = q
	return last
func _foot(a: Vector2) -> Vector2i: ## the nearest place of the way-finder that one can really walk to
	var s := Vector2i(clampi(roundi((a.x - x0) / inch), 0, nx - 1), clampi(roundi((a.y - d0) / inch), 0, nd - 1)); var been := {s: true}; var line: Array[Vector2i] = [s]; var k := 0
	while k < line.size() and k < 500:
		var c := line[k]; k += 1
		if c.x % NAV == 0 and c.y % NAV == 0 and grid.is_in_boundsv(c / NAV) and not grid.is_point_solid(c / NAV): return c / NAV
		for v: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := c + v; if q.x < 0 or q.y < 0 or q.x >= nx or q.y >= nd or shut[q.y * nx + q.x] or been.has(q): continue
			been[q] = true; line.append(q)
	return _free(_cell(a))
func _out(a: Vector2, to: Vector2) -> Vector2: ## from a nook, square by square over open ground, to the first place that sees the turning
	var s := Vector2i(clampi(roundi((a.x - x0) / inch), 0, nx - 1), clampi(roundi((a.y - d0) / inch), 0, nd - 1)); var from := {s: s}; var line: Array[Vector2i] = [s]; var k := 0
	while k < line.size() and k < 500:
		var c := line[k]; k += 1; var p := Vector2(x0 + c.x * inch, d0 + c.y * inch)
		if c != s and clear(p, to):
			while from[c] != s and not clear(a, Vector2(x0 + c.x * inch, d0 + c.y * inch)): c = from[c]
			return Vector2(x0 + c.x * inch, d0 + c.y * inch)
		for v: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := c + v; if q.x < 0 or q.y < 0 or q.x >= nx or q.y >= nd or shut[q.y * nx + q.x] or from.has(q): continue
			from[q] = c; line.append(q)
	return to
func apart(a: Vector2, b: Vector2) -> bool: ## a cliff lies between, and the way round is long
	var u := Vector2i((a * 2.0).round()); var v := Vector2i((b * 2.0).round()); var key := Vector4i(u.x, u.y, v.x, v.y)
	if far_.has(key): return far_[key]
	var p := Vector2(u) * 0.5; var q := Vector2(v) * 0.5; var no := false
	if not clear(p, q): no = grid.get_id_path(_free(_cell(p)), _free(_cell(q)), true).size() * inch * NAV > p.distance_to(q) * 1.7 + 1.2
	if far_.size() > 9000: far_.clear()
	far_[key] = no; return no
