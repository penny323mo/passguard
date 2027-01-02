class_name Posts extends RefCounted
## Places on the land of a free camp that belong to whoever stands there (PG-REQ-424, docs/specs/FREE-CAMP.md): a store between every two neighbours that feeds its holder, and a beacon in the middle that makes all his men bolder. Works on the plain dictionaries of camp.posts, so that they are kept with the rest. Holds no nodes.
## {k: "store" | "fire", x, d, own: -1 for nobody, by: who is raising his flag, t: how far up it is, 0 to 1, held: whether both sides stand there}
static func places(m: CampMap, n: int) -> Array: ## [what, where], the same for every player
	var o := []; var w := minf(m.half, m.deep * 0.5); var out_ := (m.starts[0] - m.mid).rotated(PI / n).normalized(); var turns := n if n > 2 else 2
	var b := _find(m, m.mid, 1, 7.0); if b != Vector2.INF: o.append(["fire", b])
	var s := _find(m, m.mid + out_ * w * 0.74, turns, 9.0, b); if s != Vector2.INF: for k in turns: o.append(["store", _turned(m, s, k, turns)])
	return o
static func _turned(m: CampMap, v: Vector2, k: int, turns: int) -> Vector2: return m.mid + (v - m.mid).rotated(TAU * k / turns)
static func _find(m: CampMap, base: Vector2, turns: int, far_: float, off := Vector2.INF) -> Vector2: ## the nearest open spot to this one that is open for all the others too
	for broad in [2, 1]: for l in int(far_ * (2.0 if broad == 2 else 3.4)): for a in (1 if l == 0 else 12 + l / 2):
		var v := base + Vector2.from_angle(a * TAU / (12 + l / 2)) * l * 0.5
		if (off == Vector2.INF or v.distance_to(off) > 7.0) and range(turns).all(func(k: int) -> bool: return _fits(m, _turned(m, v, k, turns), broad)): return v
	return Vector2.INF
static func _fits(m: CampMap, v: Vector2, broad: int) -> bool:
	if not m.inside(v, 2.5) or m.starts.any(func(s: Vector2) -> bool: return s.distance_to(v) < 11.0) or m.nodes.any(func(z: Dictionary) -> bool: return Vector2(z.x, z.d).distance_to(v) < 2.0 + broad * 0.5): return false
	for j in range(-broad, broad + 1): for i in range(-broad, broad + 1): var p := v + Vector2(i, j); if m.shut(p) or m.reedy(p) or m.spans.has(m.cell(p)) or absf(m.up(p.x, p.y) - m.up(v.x, v.y)) > 0.3 * broad: return false
	return m.path(m.starts[0] + (m.mid - m.starts[0]).normalized() * 3.0, v)[-1].distance_to(v) < 1.5
static func lay(c: Camp) -> void:
	for o: Array in places(c.map, c.players.size()): c.posts.append({"k": o[0], "x": o[1].x, "d": o[1].y, "own": -1, "by": -1, "t": 0.0, "held": false})
	var lit := int(c.setup.get("lit", -1)); if lit >= 0: for o: Dictionary in c.posts: if o.k == "fire": o.own = lit; o.by = lit; o.t = 1.0 # the defenders of a city have it from the first day
	block(c)
static func block(c: Camp) -> void: for o: Dictionary in c.posts: c.map.block(Vector2(o.x, o.d), 0.7)
static func clear_of(c: Camp, v: Vector2, r: float) -> bool: return c.posts.all(func(o: Dictionary) -> bool: return Vector2(o.x, o.d).distance_to(v) > r + 1.9) ## nobody builds on them
static func step(c: Camp, dt: float) -> void: ## twice a second
	var P: Dictionary = c.C.posts; var r2 := float(P.r) * float(P.r)
	var give: Array = c.setup.get("give", P.give) ## a city of the grand map sends what it grows
	for o: Dictionary in c.posts:
		if o.own >= 0 and c.players[o.own].out: o.own = -1; o.by = -1; o.t = 0.0
		var men := {}; var at_ := Vector2(o.x, o.d)
		for i in c.n: if c.alive[i] and c.squad[i] >= 0 and c.kind[i] != Sim.Kind.PEASANT and c.squads[c.squad[i]].u != "cart" and (c.x[i] - at_.x) ** 2 + (c.d[i] - at_.y) ** 2 < r2: men[c.own[i]] = int(men.get(c.own[i], 0)) + 1
		var who := -1; for p: int in men: if who < 0 or men[p] > men[who]: who = p
		o.held = who >= 0 and men.keys().any(func(p: int) -> bool: return not c.ally(p, who))
		if not o.held: _flag(c, o, who, int(men.get(who, 0)), dt / float(P.secs))
		if o.own >= 0 and o.k == "store": for k in 3: c.players[o.own].stock[k] += float(give[k]) * dt
	if c.setup.get("reign", false) and not c.posts.is_empty(): _reign(c, dt)
static func _reign(c: Camp, dt: float) -> void: ## whoever holds them all, and keeps them all, has won without storming a single wall
	var lord: int = c.posts[0].own; if c.posts.size() < 3 or not c.posts.all(func(o: Dictionary) -> bool: return lord >= 0 and o.own >= 0 and c.ally(o.own, lord)): lord = -1
	if c.reign_by >= 0 and (lord < 0 or not c.ally(lord, c.reign_by)): c.notes.append({"type": "reign_off", "own": c.reign_by}); c.reign_by = -1; c.reign_t = 0.0
	if lord < 0: return
	if c.reign_by < 0: c.reign_by = lord; c.reign_t = 0.0; c.notes.append({"type": "reign", "own": lord})
	if not c.posts.any(func(o: Dictionary) -> bool: return o.held): c.reign_t += dt # fought over, it stands still
	if c.reign_t >= float(c.C.posts.reign): c.out = Camp.Out.WIN if c.ally(lord, 0) else Camp.Out.LOSE
static func _flag(c: Camp, o: Dictionary, who: int, men: int, v: float) -> void:
	if who < 0: o.t = minf(1.0, o.t + v * 0.5) if o.own >= 0 else maxf(0.0, o.t - v * 0.5); return
	v *= 0.6 + 0.4 * minf(men, 12) / 6.0
	if o.own >= 0 and c.ally(o.own, who): o.t = minf(1.0, o.t + v); return
	if o.own < 0 and (o.by == who or o.by >= 0 and c.ally(o.by, who)): o.t += v
	else: o.t -= v
	if o.t >= 1.0 and o.own < 0: o.t = 1.0; o.own = who; o.by = who; c.notes.append({"type": "post", "own": who, "k": o.k, "x": o.x, "d": o.d})
	elif o.t <= 0.0:
		if o.own >= 0: c.notes.append({"type": "post_lost", "own": o.own, "by": who, "k": o.k, "x": o.x, "d": o.d})
		o.t = 0.0; o.own = -1; o.by = who
static func bold(c: Camp, p: int) -> float: ## how much harder they strike who hold the beacon
	for o: Dictionary in c.posts: if o.k == "fire" and o.own >= 0 and c.ally(o.own, p): return 1.0 + float(c.C.posts.might)
	return 1.0
static func wanted(c: Camp, p: int, from: Vector2) -> Dictionary: ## the nearest that is not ours
	var b := {}; var bv := 1e9
	for o: Dictionary in c.posts: if o.own < 0 or not c.ally(o.own, p): var v := Vector2(o.x, o.d).distance_to(from); if v < bv: bv = v; b = o
	return b
