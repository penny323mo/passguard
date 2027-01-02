class_name CampMap extends RefCounted
## The country of a free camp (PG-REQ-356): made from a seed, the same for every player when it is turned about its middle. Holds no nodes.
enum G { GRASS, WATER, CLIFF, WOOD }
var size := 64; var deep := 40; var half := 32.0; ## across, from near to far, and half of what it is across
var mid := Vector2(0, 24); var ground := PackedByteArray(); var starts: Array[Vector2] = []; var nodes: Array = [] ## {what, x, d, left}: 0 food, 1 wood, 2 gold
var way := AStarGrid2D.new(); var gates := {}; var tops := {}; var spans := {}; var reeds := PackedByteArray() ## where the grass stands high enough to hide men (PG-REQ-365)
var rise := PackedFloat32Array(); var peak := 0.0 ## how high the ground lies, every half step; empty where the land is flat (PG-REQ-390)
func up(x: float, d: float) -> float:
	if rise.is_empty(): return 0.0
	var k := size * 2 + 1; var u := clampf((x + half) * 2.0, 0.0, k - 1.001); var v := clampf(d * 2.0, 0.0, deep * 2 - 0.001); var i := int(u); var j := int(v); var o := j * k + i; return lerpf(lerpf(rise[o], rise[o + 1], u - i), lerpf(rise[o + k], rise[o + k + 1], u - i), v - j)
var ramps := [] ## the ways up, each from its head to its foot
func _heave(l: Array, f: FastNoiseLite) -> void: ## [x, d, how broad the top, how broad the foot, how high, [[which way, half its breadth in degrees], ...] the ways up; all else of the flank is rock]
	var k := size * 2 + 1; rise.resize(k * (deep * 2 + 1))
	for o: Array in l:
		peak = maxf(peak, float(o[4])); for w: Array in o[5]: var u := Vector2.from_angle(deg_to_rad(float(w[0]))); ramps.append([Vector2(o[0], o[1]) + u * float(o[2]) * 0.8, Vector2(o[0], o[1]) + u * (float(o[3]) + 1.5)])
		for c in rise.size():
			var p := Vector2(c % k * 0.5 - half, c / k * 0.5); var t := _flank(p, o, f); if t < 1.0: rise[c] = maxf(rise[c], float(o[4]) * (1.0 - smoothstep(0.0, 1.0, t)))
		for c in size * deep:
			var p := spot(Vector2i(c % size, c / size)); var t := _flank(p, o, f); if t <= -0.15 or t >= 1.0: continue
			var open := (o[5] as Array).any(func(w: Array) -> bool: return absf(angle_difference(deg_to_rad(float(w[0])), (p - Vector2(o[0], o[1])).angle())) < deg_to_rad(float(w[1]) + (f.get_noise_2d(p.x * 2.0, p.y * 2.0) * 8.0 if o.size() < 7 else 0.0)))
			if open or t < 0.22: ground[c] = G.GRASS
			elif t < 0.80: ground[c] = G.CLIFF
var bridges := [] ## [where, which way the road over it runs]
func _stream(players: int, seed_: int) -> void: ## a river between all neighbours, the same for every player: a bridge over each arm, a ford where the arms meet (PG-REQ-405)
	var f := FastNoiseLite.new(); f.seed = seed_ + 71; f.frequency = 0.09; var w := minf(half, deep * 0.5); var far_ := w * 0.60
	var off := func(l: float) -> float: return f.get_noise_1d(l) * 5.0 * smoothstep(3.0, 9.0, l)
	for p in players:
		var out := (starts[p] - mid).rotated(PI / players).normalized(); var n := out.orthogonal(); var b: Vector2 = mid + out * far_ + n * float(off.call(far_)); bridges.append([b, n])
		for i in 5: _clear(b + n * 2.2 * (i - 2), 3.6)
		for c in size * deep:
			var v := spot(Vector2i(c % size, c / size)) - mid; var l := v.dot(out); if l < 0.0 or v.length() > 9.0 and absf(v.angle_to(out)) > PI / players: continue
			var a := v.dot(n) - float(off.call(l)); if absf(a) > 2.1 + f.get_noise_1d(l * 2.0 + 500.0) * 0.8: continue
			ground[c] = G.WATER; if absf(l - far_) < 1.9: ground[c] = G.GRASS; spans[Vector2i(c % size, c / size)] = true
func _mounds(players: int, turn: float) -> Array: ## the same for every player when the land is turned: one in the middle with a way up for each, and on wide land one behind what two neighbours quarrel about
	var w := minf(half, deep * 0.5); var foot := minf(14.0, w * 0.42 - 1.0); var l := []; var ways := []
	for p in players: ways.append([rad_to_deg(-(turn + TAU * p / players)), 26.0 if players == 2 else 20.0 if players < 5 else 13.0])
	l.append([mid.x, mid.y, foot * 0.52, foot, 1.3 + foot * 0.15, ways, -turn, players * ceili(4.0 / players)])
	if w > 34.0: for p in players:
		var a := -(turn + TAU * p / players) + PI / players; var c := mid + Vector2.from_angle(a) * w * 0.78; var r := 6.5 if w < 40.0 else 8.0; l.append([c.x, c.y, r * 0.5, r, 2.3, [[rad_to_deg(a) + 180.0, 34.0]], a, 4])
	return l
func _flank(p: Vector2, o: Array, f: FastNoiseLite) -> float:
	if o.size() > 6: var v := p - Vector2(o[0], o[1]); return (v.length() * (1.0 + 0.05 * cos((v.angle() - float(o[6])) * int(o[7]))) - float(o[2])) / (float(o[3]) - float(o[2]))
	return (p.distance_to(Vector2(o[0], o[1])) * (1.0 + f.get_noise_2d(p.x * 0.5 + 70.0, p.y * 0.5) * 0.35) - float(o[2])) / (float(o[3]) - float(o[2])) ## below 0 on the top, 1 at the foot
func _init(shape: Array, players: int, seed_: int, plan := {}, lie := "") -> void:
	size = int(shape[0]); deep = int(shape[1]); half = size * 0.5; mid = Vector2(0, deep * 0.5); ground.resize(size * deep)
	way.region = Rect2i(0, 0, size, deep); way.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; way.update()
	if not plan.is_empty(): _drawn(plan, seed_); return
	var turn: float = [PI, PI - 0.5, PI + 0.5, 0.0, 0.5, -0.5][absi(seed_ * 7 + seed_ / 6) % 6] if players == 2 else PI * 0.5 # two players: on any side of the land, never both near the same rim
	for p in players: var a: float = turn + TAU * p / players; starts.append(mid + Vector2(cos(a), -sin(a)) * half * (0.60 if players == 2 else 0.66 if players < 5 else 0.74))
	_paint(players, seed_); if lie == "hills": _heave(_mounds(players, turn), null)
	if lie == "river": _stream(players, seed_)
	_sow(players, lie == "river"); _open()
	clear(); _reed(players, seed_)
	for o: Array in bridges: for c in reeds.size(): if reeds[c] == 1: var v: Vector2 = spot(Vector2i(c % size, c / size)) - o[0]; if absf(v.dot(o[1])) < 6.0 and absf(v.dot(o[1].orthogonal())) < 3.0: reeds[c] = 0 # the road over a bridge is trodden
	for c in reeds.size(): if reeds[c] == 1 and ramps.any(func(w: Array) -> bool: return Geometry2D.get_closest_point_to_segment(spot(Vector2i(c % size, c / size)), w[0], w[1]).distance_to(spot(Vector2i(c % size, c / size))) < 2.2): reeds[c] = 0 # the way up is seen from afar
func _drawn(P: Dictionary, seed_: int) -> void: ## a land that was thought out and not grown (PG-REQ-371): ranges with gaps in them, woods, water and high grass where the story wants them
	var f := FastNoiseLite.new(); f.seed = seed_; f.frequency = 0.13; f.fractal_octaves = 3; for o: Array in P.starts: starts.append(Vector2(o[0], o[1]))
	for c in size * deep:
		var p := spot(Vector2i(c % size, c / size)); var v := f.get_noise_2d(p.x, p.y); var k: int = G.GRASS; if half - absf(p.x) < 3.2 + v * 5.0 or p.y < 1.6 + v * 3.0 or deep - p.y < 2.2 + v * 3.0: k = G.WOOD
		for o: Array in P.get("woods", []): if p.distance_to(Vector2(o[0], o[1])) < float(o[2]) * (1.0 + v * 0.9): k = G.WOOD
		for o: Array in P.get("water", []): if p.distance_to(Vector2(o[0], o[1])) < float(o[2]) * (1.0 + v * 0.9): k = G.WATER
		for o: Array in P.get("crags", []): if p.distance_to(Vector2(o[0], o[1])) < float(o[2]) * (1.0 + v * 0.9): k = G.CLIFF
		for o: Dictionary in P.get("ranges", []): if absf(p.y - float(o.d) - f.get_noise_2d(p.x * 0.6, 90.0) * float(o.get("bend", 3.0))) < float(o.thick) * (0.5 + v * 0.35) and not o.gaps.any(func(g: Array) -> bool: return absf(p.x - float(g[0])) < float(g[1]) + v * 0.6): k = G.CLIFF
		for o: Dictionary in P.get("rivers", []):
			if absf(p.y - float(o.d) - f.get_noise_2d(p.x * 0.6, 40.0) * float(o.get("bend", 2.0))) >= float(o.thick) * (0.5 + v * 0.2): continue
			k = G.WATER; if absf(p.x - float(o.bridge)) < 2.0: k = G.GRASS; spans[Vector2i(c % size, c / size)] = true
		ground[c] = k
	if P.has("hills"): _heave(P.hills, f)
	for o: Array in P.get("clear", []): _clear(Vector2(o[0], o[1]), float(o[2]))
	for s in starts: _clear(s, 7.0)
	for o: Array in P.nodes: _clear(Vector2(o[1], o[2]), 2.6); _put(int(o[0]), Vector2(o[1], o[2]), int(o[3]))
	clear(); reeds.resize(size * deep); for o: Array in P.get("reeds", []): _tuft(Vector2(o[0], o[1]), f)
func cell(p: Vector2) -> Vector2i: return Vector2i(clampi(floori(p.x + half), 0, size - 1), clampi(floori(p.y), 0, deep - 1))
func spot(c: Vector2i) -> Vector2: return Vector2(c.x + 0.5 - half, c.y + 0.5)
func at(p: Vector2) -> int: return ground[cell(p).y * size + cell(p).x] if inside(p) else G.CLIFF
func inside(p: Vector2, rim := 0.0) -> bool: return absf(p.x) < half - rim and p.y > rim and p.y < deep - rim
func shut(p: Vector2) -> bool: return not inside(p, 0.3) or way.is_point_solid(cell(p))
func _layer(players: int, seed_: int, freq: float) -> PackedFloat32Array: ## noise averaged over the turns of the map, so that every player has the same
	var f := FastNoiseLite.new(); f.seed = seed_; f.frequency = freq; f.fractal_octaves = 3; var o := PackedFloat32Array(); o.resize(size * deep)
	for c in size * deep:
		var v := spot(Vector2i(c % size, c / size)) - mid; var t := 0.0
		for p in players: var w := v.rotated(TAU * p / players); t += f.get_noise_2d(w.x + 300.0, w.y + 300.0)
		o[c] = t
	return o
func _paint(players: int, seed_: int) -> void:
	for l: Array in [[G.WOOD, 11, 0.085, 0.12], [G.CLIFF, 23, 0.07, 0.06], [G.WATER, 37, 0.055, 0.07]]: # kind, seed, how fine, what part of the whole
		var v := _layer(players, seed_ * 7 + int(l[1]), l[2]); var s := v.duplicate(); s.sort(); var edge := s[int(s.size() * (1.0 - float(l[3])))]
		for c in v.size(): if v[c] >= edge: ground[c] = l[0]
func _reed(players: int, seed_: int) -> void: ## beside the way out of every home and about what lies between neighbours: the same for all
	reeds.resize(size * deep); var f := FastNoiseLite.new(); f.seed = seed_ + 53; f.frequency = 0.28
	for p in players:
		var s := starts[p]; var u := (mid - s).normalized(); var out := (s - mid).rotated(PI / players).normalized(); var far_ := minf(half, deep * 0.5) * 0.42; var l := [[s, u, 12.5, 0.5], [s, u, 12.5, -0.7], [mid + out * (far_ + 2.0), out, 6.5, 1.5]]
		if size > 70: l.append_array([[s, u, 19.0, 0.15], [mid + out * (far_ + 2.0), out, 7.0, -1.6]])
		for o: Array in l:
			for t in 9: # turned a little until it lies in the open
				var c: Vector2 = o[0] + (o[1] as Vector2).rotated(float(o[3]) + (t + 1) / 2 * (1 if t % 2 else -1) * 0.28) * float(o[2])
				if range(-2, 3).all(func(a: int) -> bool: return range(-2, 3).all(func(b: int) -> bool: return absi(a) + absi(b) > 3 or _free(c + Vector2(a, b)))): _tuft(c, f); break
func _free(p: Vector2) -> bool: return inside(p, 1.0) and at(p) == G.GRASS and starts.all(func(o: Vector2) -> bool: return o.distance_to(p) > 9.0) and nodes.all(func(z: Dictionary) -> bool: return Vector2(z.x, z.d).distance_to(p) > 2.0)
func _tuft(c: Vector2, f: FastNoiseLite) -> void:
	for j in range(-4, 5): for i in range(-4, 5): var p := c + Vector2(i, j); if _free(p) and p.distance_to(c) < 2.9 + f.get_noise_2d(p.x, p.y) * 2.2: reeds[cell(p).y * size + cell(p).x] = 1
func thicket(from: Vector2) -> Vector2: ## the nearest place in high grass wide enough for a squad, as far from its edge as may be
	var b := Vector2.INF; var bv := 1e9
	for c in reeds.size():
		if reeds[c] == 0: continue
		var p := spot(Vector2i(c % size, c / size)); var k := 0; var near_ := 0
		for a in range(-2, 3): for e in range(-2, 3): if reedy(p + Vector2(a, e)): k += 1; near_ += int(absi(a) < 2 and absi(e) < 2)
		var v := p.distance_to(from) - k * 0.5; if near_ == 9 and v < bv: bv = v; b = p
	return b
func reedy(p: Vector2) -> bool: return inside(p) and reeds[cell(p).y * size + cell(p).x] == 1
func _clear(p: Vector2, r: float) -> void:
	for j in range(floori(p.y - r), ceili(p.y + r) + 1):
		for i in range(floori(p.x - r), ceili(p.x + r) + 1): var q := Vector2(i, j) + Vector2(0.5, 0.5); if inside(q) and q.distance_to(p) < r: ground[cell(q).y * size + cell(q).x] = G.GRASS
func _sow(players: int, wet := false) -> void:
	for p in players:
		var s := starts[p]; var u := (mid - s).normalized(); var v := u.orthogonal(); _clear(s, 9.0)
		for l: Array in [[0, 0.5, 5.4, 3200], [0, 0.5, -5.4, 3200], [1, -4.6, 2.8, 2400], [1, -4.6, -2.8, 2400], [2, 6.0, 3.2, 2200]]: _put(l[0], s + u * l[1] + v * l[2], l[3])
		var far_ := minf(half, deep * 0.5) * 0.42; var out := (s - mid).rotated(PI / players).normalized() # between two neighbours lies what they will quarrel about
		for l: Array in [[2, far_, 0.0, 3600], [0, far_ + 4.0, 2.4, 4200], [1, far_ + 4.0, -2.4, 3000]]:
			var q: Vector2 = mid + out * l[1] + out.orthogonal() * l[2]
			if wet: q += out.orthogonal() * signf((s - mid).dot(out.orthogonal())) * 7.5 # not in the river but on a bank
			_clear(q, 3.0); _put(l[0], q, l[3])
func _put(what: int, p: Vector2, left: int) -> void: var c := cell(p); nodes.append({"what": what, "x": spot(c).x, "d": spot(c).y, "left": float(left)})
func _open() -> void: ## nobody is walled in: where a start cannot be reached a pass is cut to the middle, or to the bridges where two have a river between them
	var two := starts.size() == 2 and not bridges.is_empty(); var hub: Vector2 = bridges[0][0] if two else mid; if not two: _clear(mid, 4.0)
	var seen := {}; var line: Array[Vector2i] = [cell(hub)]; seen[cell(hub)] = true; var k := 0
	while k < line.size():
		var c := line[k]; k += 1
		for w: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: var e := c + w; if e.x >= 0 and e.y >= 0 and e.x < size and e.y < deep and not seen.has(e) and ground[e.y * size + e.x] == G.GRASS: seen[e] = true; line.append(e)
	if starts.all(func(s: Vector2) -> bool: return seen.has(cell(s))) and (not two or seen.has(cell(bridges[1][0]))): return
	if two:
		for s in starts: for o: Array in bridges: var h: Vector2 = o[0] + o[1] * 4.4 * signf((s - o[0]).dot(o[1])); for i in int(s.distance_to(h)) + 1: _clear(s.move_toward(h, i), 2.2)
		return
	for s in starts: for i in int(s.distance_to(mid)): _clear(s.move_toward(mid, i), 2.2)
func clear() -> void: for c in size * deep: way.set_point_solid(Vector2i(c % size, c / size), ground[c] != G.GRASS)
func block(p: Vector2, r: float, on := true) -> void: ## what stands on the ground is walked round
	for j in range(floori(p.y - r), ceili(p.y + r)):
		for i in range(floori(p.x - r), ceili(p.x + r)): var q := Vector2(i, j) + Vector2(0.5, 0.5); if inside(q) and absf(q.x - p.x) < r and absf(q.y - p.y) < r: way.set_point_solid(cell(q), on or at(q) != G.GRASS)
func near_open(p: Vector2) -> Vector2:
	if not shut(p): return p
	var c := cell(p)
	for r in range(1, 9):
		var best := Vector2.INF; var bv := 1e9
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				if maxi(absi(i), absi(j)) != r: continue
				var e := c + Vector2i(i, j); if e.x < 1 or e.y < 1 or e.x >= size - 1 or e.y >= deep - 1 or way.is_point_solid(e): continue
				var v := spot(e).distance_to(p); if v < bv: bv = v; best = spot(e)
		if best != Vector2.INF: return best
	return p
func free_line(a: Vector2, b: Vector2) -> bool:
	var c := cell(a); var e := cell(b); var u := b - a; var p := a + Vector2(half, 0); var sx := 1 if u.x > 0.0 else -1; var sy := 1 if u.y > 0.0 else -1 # every cell the line goes through, for one corner that is cut is enough to hold a squad up
	var dx := 1.0 / maxf(absf(u.x), 1e-6); var dy := 1.0 / maxf(absf(u.y), 1e-6); var tx := (c.x + int(sx > 0) - p.x) * sx * dx; var ty := (c.y + int(sy > 0) - p.y) * sy * dy
	for k in absi(e.x - c.x) + absi(e.y - c.y) + 1:
		if way.is_point_solid(c): return false
		if c == e: return true
		if tx < ty: tx += dx; c.x += sx
		else: ty += dy; c.y += sy
		if c.x < 0 or c.y < 0 or c.x >= size or c.y >= deep: return false
	return true
func path(a: Vector2, b: Vector2) -> Array: ## the turnings on the way, the goal last
	var to := near_open(b); var from := near_open(a); if free_line(from, to): return [to]
	var l := way.get_id_path(cell(from), cell(to), true); if l.size() < 2: return [to]
	var o := []; var last := from; var i := 1
	while i < l.size():
		var k := i; while k + 1 < l.size() and k - i < 24 and free_line(last, spot(l[k + 1])): k += 1
		last = spot(l[k]); o.append(last); i = k + 1
	if l[-1] == cell(to): o[-1] = to
	return o
