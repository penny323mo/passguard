class_name Fleet extends RefCounted
## Boats on the great river (PG-REQ-387): straw boats that gather the enemy's arrows, fire boats, the boats that guard, and war ships chained to one another. Works on the plain dictionaries of saga.fleet, so that they are kept with the rest. Holds no nodes.
const SPEED := {"straw": 2.3, "fire": 1.9, "guard": 1.55, "raft": 2.6, "war": 0.0}
const HULL := {"straw": 100.0, "fire": 60.0, "guard": 80.0, "raft": 50.0, "war": 100.0}
const FULL := 100.0; const LEAN := 70.0; const BURN := 9.0; const SPREAD := 4.5; const SINK := 17.0; const FILL := 4.6; const DT := 1.0 / 60.0
static func launch(c: Saga, own: int, k: String, x: float, d: float, tx := INF, td := INF) -> void:
	c.fleet.append({"id": c.fleet.size(), "own": own, "k": k, "x": x, "d": d, "tx": x if tx == INF else tx, "td": d if td == INF else td, "hx": x, "hd": d, "f": 0.0 if k == "straw" else PI * 0.5 if own == 0 else -PI * 0.5, "hp": float(HULL[k]), "s0": 0.0, "s1": 0.0, "face": 1, "lit": -1.0, "gone": false})
static func afloat(c: Saga, k: String) -> Array: return c.fleet.filter(func(b: Dictionary) -> bool: return b.k == k and not b.gone)
static func bank(c: Saga) -> float: return float(c.S.chapters[c.chap].get("bank", 66.0)) ## where the enemy's shore begins
static func arrows(c: Saga) -> int: ## twelve sides of straw, ten thousand to each
	var v := 0.0; for b: Dictionary in afloat(c, "straw"): v += b.s0 + b.s1
	return int(v * 100.0)
static func row(c: Saga, ids: Array, to: Vector2) -> bool: ## they keep their places beside one another
	var l := c.fleet.filter(func(b: Dictionary) -> bool: return b.id in ids and not b.gone and b.own == 0); if l.is_empty(): return false
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.x < b.x)
	for i in l.size():
		var p := to + Vector2((i - (l.size() - 1) * 0.5) * (3.7 if l[i].k == "straw" else 2.8), 0.0); p.x = clampf(p.x, -c.map.half + 4.0, c.map.half - 4.0)
		l[i].tx = p.x; l[i].td = _wet(c, p)
	return true
static func _wet(c: Saga, p: Vector2) -> float: ## the nearest depth at which there is water under the keel
	for k in 90:
		for s: float in [k * 0.5, -k * 0.5]: if range(-1, 2).all(func(o: int) -> bool: return c.map.at(p + Vector2(0, s + o * 1.1)) == CampMap.G.WATER): return p.y + s
	return p.y
static func turn(c: Saga) -> void: for b: Dictionary in afloat(c, "straw"): b.face = -int(b.face) ## the other side to the enemy
static func kindle(c: Saga, ids: Array) -> bool:
	var any := false
	for b: Dictionary in c.fleet: if b.id in ids and b.k == "fire" and not b.gone and b.lit < 0.0: b.lit = 0.0; any = true; c.notes.append({"type": "lit", "own": 0, "x": b.x, "d": b.d})
	return any
static func _lost(c: Saga, b: Dictionary) -> void: b.gone = true; c.notes.append({"type": "sunk", "own": b.own, "k": b.k, "x": b.x, "d": b.d})
static func step(c: Saga) -> void:
	for b: Dictionary in c.fleet: if not b.gone: _one(c, b)
static func _one(c: Saga, b: Dictionary) -> void:
	var at_ := Vector2(b.x, b.d); var to := Vector2(b.tx, b.td); var wind: bool = c.feats.has("_wind")
	match String(b.k):
		"straw":
			var near_: float = bank(c) - b.d; var s := "s0" if b.face > 0 else "s1"
			b[s] = minf(FULL, b[s] + FILL * clampf((21.0 - near_) / 9.0, 0.0, 1.0) * DT)
			if absf(b.s0 - b.s1) > LEAN: b.hp -= 11.0 * DT # heavy on one side, she ships water
			if near_ < 8.5: b.hp -= 10.0 * DT # so close in they use more than arrows
		"guard":
			var prey := {}; var bv := 15.0
			for o: Dictionary in c.fleet: if o.k == "fire" and not o.gone and o.lit < 0.0: var l := at_.distance_to(Vector2(o.x, o.d)); if l < bv: bv = l; prey = o
			if b.lit >= 0.0: b.lit += DT
			if b.lit > 4.0: _lost(c, b); return
			to = Vector2(b.hx, b.hd) if prey.is_empty() else Vector2(prey.x, prey.d)
			if not prey.is_empty() and bv < 1.9:
				to = at_; prey.hp -= 26.0 * DT; if prey.hp <= 0.0: _lost(c, prey)
		"fire":
			if b.lit >= 0.0:
				b.lit += DT; for o: Dictionary in c.fleet:
					if o.gone or o.own == b.own or o.lit >= 0.0 or at_.distance_to(Vector2(o.x, o.d)) > (2.6 if o.k == "war" else 1.9): continue
					o.lit = 0.0; c.notes.append({"type": "ablaze", "own": 1, "k": o.k, "x": o.x, "d": o.d}); if o.k == "war": _lost(c, b); return
				if b.lit > BURN: _lost(c, b); return
		"war":
			if b.lit < 0.0: return
			b.lit += DT
			if wind and b.lit > SPREAD: for o: Dictionary in c.fleet: if o.k == "war" and not o.gone and o.lit < 0.0 and absf(o.x - b.x) < 7.0: o.lit = 0.0; c.notes.append({"type": "ablaze", "own": 1, "k": "war", "x": o.x, "d": o.d})
			if b.lit > SINK: _lost(c, b)
			return
	if b.hp <= 0.0: _lost(c, b); return
	var v := to - at_; var far := v.length(); var push := Vector2.ZERO
	for o: Dictionary in c.fleet: if o.id != b.id and not o.gone and o.own == b.own and o.k == b.k: var l := at_ - Vector2(o.x, o.d); var room := 3.5 if b.k == "straw" else 1.9; if l.length() < room and l.length() > 0.01: push += l.normalized() * (room - l.length())
	if far > 0.15: at_ += v / far * minf(far, float(SPEED[b.k]) * (1.65 if b.lit >= 0.0 else 1.0) * (1.15 if wind and b.own == 0 else 1.0) * DT)
	at_ += push * 0.02; if c.map.at(at_) == CampMap.G.WATER: b.x = at_.x; b.d = at_.y
	else: b.tx = b.x; b.td = b.d
	var want: float = (0.0 if b.face > 0 else PI) if b.k == "straw" else atan2(v.y, v.x) if far > 0.3 else b.f # the straw boats lie broadside on
	b.f = rotate_toward(b.f, want, 1.5 * DT)
