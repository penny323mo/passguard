class_name Camp extends Sim
## The free camp (PG-REQ-356 to 358, docs/specs/FREE-CAMP.md): two to six players on a country made from a seed build where they like, gather, learn what their own people know, and take each other's keeps. Holds no nodes.
enum Out { RUN, WIN, LOSE }
var C: Dictionary; var map: CampMap; var players: Array = []; var halls: Array = []; var own := PackedByteArray(); var out := Out.RUN; var notes: Array = []; var brains: Array = []; var fires := {}; var ash: Array = []; var cells := {}; var high := PackedFloat32Array(); var setup := {}
## setup: {size, seed, players: [{faction, team, level}]}; the first is the one at the screen, level -1 means nobody thinks for him
func _init(balance: Dictionary, conf: Dictionary, how: Dictionary) -> void:
	setup = how; super(balance, int(setup.get("seed", 1))); K.append(balance.kinds.peasant); C = conf; even = true; own.resize(MAXU); high.resize(MAXU); var l: Array = setup.players; map = CampMap.new(C.maps[setup.size], l.size(), int(setup.get("seed", 1)), C.get("plan", {}), setup.get("lie", ""))
	for z: Dictionary in map.nodes: map.block(Vector2(z.x, z.d), 0.9)
	if setup.get("posts", false): for p in l.size(): players.append({"team": int(l[p].team)})
	if setup.get("posts", false): Posts.lay(self); players.clear()
	for p in l.size():
		var P: Dictionary = l[p]; players.append({"faction": P.faction, "team": int(P.team), "stock": (C.start.stock as Array).duplicate(), "age": 1, "up": 0.0, "tech": {}, "gifts": {}, "out": false, "mined": 0.0})
		for g: String in C.factions[P.faction].gift: _gift(p, g, float(C.factions[P.faction].gift[g]))
		raise(p, "keep", map.starts[p], true); var ahead := (map.mid - map.starts[p]).normalized()
		for k in int(C.start.hands): var q := muster(p, "hands", map.starts[p] + ahead.rotated((k - 1) * 0.9) * 2.6); gather(q, near_node(p, [0, 1, 0][k % 3], map.starts[p]))
		for u: String in C.start.men: muster(p, u, map.starts[p] + ahead * 4.0)
		brains.append(CampBrain.new(p, int(P.level)) if int(P.get("level", -1)) >= 0 else null)
		for k in (P.get("add", []) as Array).size(): players[p].stock[k] += float(P.add[k]) # what the other cities send, who is there already, and the towers of a town that was fortified (the grand map)
		for u: String in P.get("men", []): muster(p, u, map.starts[p] + ahead * 5.0)
		for k in int(P.get("towers", 0)): raise(p, "tower", map.near_open(map.starts[p] + ahead.rotated(0.7 - 1.4 * k) * 6.5), true)
func clock() -> float: return tick * DT
var reign_by := -1; var reign_t := 0.0 ## who holds every one of them, and for how long already (PG-REQ-427)
var posts: Array = [] ## places that belong to whoever stands there: sim/posts.gd
var tented := false ## the campaign: people live in tents
func offers(p: int, u: String) -> bool: return u != "cart" and (not C.units[u].has("of") or C.units[u].of == players[p].faction) ## whether these people know this arm at all
func whole(q: Dictionary) -> float: return life(q.m[0]) * int(C.units[q.u].n) ## the strength of this squad when nobody is hurt
func builds() -> Array: return ["house", "store", "barracks", "range", "college", "tower", "wall", "stable", "shop", "castle", "keep"]
func ally(a: int, b: int) -> bool: return players[a].team == players[b].team
func gift(p: int, g: String) -> float: return float(players[p].gifts.get(g, 0.0))
func _gift(p: int, g: String, v: float) -> void: players[p].gifts[g] = gift(p, g) + v
## What things cost, and who may have them.
func price(p: int, cost: Array, what := "") -> Array: var k := (1.0 - gift(p, "cost")) * float(C.factions[players[p].faction].cheap.get(what, 1.0)); return cost.map(func(v: Variant) -> float: return roundf(float(v) * k))
func can_pay(p: int, cost: Array) -> bool: return range(3).all(func(i: int) -> bool: return players[p].stock[i] >= cost[i])
func _pay(p: int, cost: Array, way := -1.0) -> void: for i in 3: players[p].stock[i] += way * float(cost[i])
func cap(p: int) -> int:
	var c := 0; for h: Dictionary in halls: if h.own == p and h.built >= 1.0: c += int(C.pop.get(h.k, 0))
	return mini(c, mini(int(C.pop.most), int(C.pop.all) / players.size()))
func heads(p: int, waiting := true) -> int:
	var c := 0; for q: Dictionary in squads: if q.own == p and not q.dead and q.u != "cart": c += q.m.size()
	if waiting: for h: Dictionary in halls: if h.own == p: for e: Dictionary in h.line: if e.has("u"): c += int(C.units[e.u].n)
	return c
func squads_of(p: int, fighting := true) -> Array: return range(squads.size()).filter(func(id: int) -> bool: return squads[id].own == p and not squads[id].dead and squads[id].u != "cart" and (squads[id].u != "hands") == fighting)
func halls_of(p: int, k := "") -> Array: return halls.filter(func(h: Dictionary) -> bool: return h.own == p and (k == "" or h.k == k))
## Buildings.
const WALLS := ["wall", "gate"]; const LONGEST := 24
func line_of(p: int, a: Vector2, b: Vector2) -> Array: ## a wall from here to there, cell by cell and without a gap: [what, where]. Rock, wood and houses are left to do their part; a long one has its gate in the middle (PG-REQ-366)
	var o := map.cell(a); var e := map.cell(b); var l: Array[Vector2i] = [o]; var dx := absi(e.x - o.x); var dy := absi(e.y - o.y); var ix := 0; var iy := 0
	while (ix < dx or iy < dy) and l.size() < LONGEST:
		if (1 + 2 * ix) * dy < (1 + 2 * iy) * dx: o.x += signi(e.x - o.x); ix += 1
		else: o.y += signi(e.y - o.y); iy += 1
		l.append(o)
	var out_ := []; for w in l: if can_place(p, "wall", map.spot(w)): out_.append(["wall", map.spot(w)])
	var g := -1; var bv := 99.0
	if out_.size() > 4: for k in out_.size() - 1: var v := absf(k + 1 - out_.size() * 0.5) + (4.0 if (absf(out_[k][1].x - out_[k + 1][1].x) > 0.5) != (dx >= dy) else 0.0); if out_[k][1].distance_to(out_[k + 1][1]) < 1.1 and v < bv: bv = v; g = k
	if g >= 0: out_[g][0] = "gate"; out_[g + 1][0] = "gate"
	return out_
func line_price(p: int, l: Array) -> Array:
	var s := [0.0, 0.0, 0.0]; for w: Array in l: var c := price(p, C.buildings[w[0]].cost, w[0]); for i in 3: s[i] += c[i]
	return s
func build_line(p: int, l: Array, who: Array) -> bool:
	var cost := line_price(p, l); if l.is_empty() or who.is_empty() or not can_pay(p, cost): return false
	_pay(p, cost); var first := {}; for w: Array in l: var h: Dictionary = halls[raise(p, w[0], w[1])]; if first.is_empty(): first = h
	for id: int in who: help(id, first)
	return true
func _set_down(h: Dictionary, on := true) -> void: ## a gate lets its own through: for finding a way it is no wall at all
	if h.k == "wall": if on: map.tops[map.cell(Vector2(h.x, h.d))] = true
	if h.k == "wall" and not on: map.tops.erase(map.cell(Vector2(h.x, h.d)))
	if h.k != "gate": map.block(Vector2(h.x, h.d), float(C.buildings[h.k].half), on)
	elif on: map.gates[map.cell(Vector2(h.x, h.d))] = h
	else: map.gates.erase(map.cell(Vector2(h.x, h.d)))
func _barred(p: int, from: Vector2, to: Vector2) -> Dictionary: ## the gate of somebody else that stands in the way of this step
	if map.gates.is_empty(): return {}
	var c := map.cell(to); if not map.gates.has(c) or map.cell(from) == c: return {}
	var h: Dictionary = map.gates[c]; return {} if h.built < 1.0 or ally(h.own, p) else h
func can_place(p: int, k: String, at_: Vector2) -> bool:
	if map.spans.has(map.cell(at_)) or not Posts.clear_of(self, at_, float(C.buildings[k].half)): return false
	if k in WALLS: return int(C.buildings[k].age) <= players[p].age and map.inside(at_, 1.0) and not map.shut(at_) and not map.reedy(at_) and not map.gates.has(map.cell(at_))
	var B: Dictionary = C.buildings[k]; var r := float(B.half) + 0.5; if int(B.age) > players[p].age or not map.inside(at_, r + 0.5): return false
	if halls.any(func(h: Dictionary) -> bool: return maxf(absf(h.x - at_.x), absf(h.d - at_.y)) < r + float(C.buildings[h.k].half) + 0.4): return false
	for j in range(floori(at_.y - r), ceili(at_.y + r)): for i in range(floori(at_.x - r), ceili(at_.x + r)): if map.shut(Vector2(i + 0.5, j + 0.5)) or map.spans.has(map.cell(Vector2(i + 0.5, j + 0.5))) or map.reedy(Vector2(i + 0.5, j + 0.5)): return false
	if not map.rise.is_empty(): # a house wants level ground
		var h0 := map.up(at_.x, at_.y); for q: Vector2 in [Vector2(-r, -r), Vector2(r, -r), Vector2(-r, r), Vector2(r, r)]: if absf(map.up(at_.x + q.x, at_.y + q.y) - h0) > 0.35: return false
	return true
func raise(p: int, k: String, at_: Vector2, done := false) -> int:
	var B: Dictionary = C.buildings[k]; var full := float(B.hp) * (1.0 + gift(p, "stone"))
	halls.append({"k": k, "own": p, "x": at_.x, "d": at_.y, "full": full, "hp": full if done else full * 0.1, "built": 1.0 if done else 0.0, "line": [], "cd": 0.0, "rally": at_ + (map.mid - at_).normalized() * (float(B.half) + 1.6), "id": tick * 1024 + halls.size()}); _set_down(halls[-1]); return halls.size() - 1
func build(p: int, k: String, at_: Vector2, who: Array) -> bool: ## villagers go and put it up
	var cost := price(p, C.buildings[k].cost, k); if not can_place(p, k, at_) or not can_pay(p, cost) or who.is_empty(): return false
	_pay(p, cost); var h := halls[raise(p, k, at_)] as Dictionary; for id: int in who: help(id, h)
	return true
func help(id: int, h: Dictionary) -> void: var q: Dictionary = squads[id]; if q.u == "hands": q.was = q.get("node", -1); q.node = -1; q.hall = h; q.foe = -1; _go(q, Vector2(h.x, h.d))
func _fell(h: Dictionary, by: int) -> void:
	halls.erase(h); _set_down(h, false); notes.append({"type": "fell", "own": h.own, "k": h.k, "x": h.x, "d": h.d, "by": by, "mark": h.get("mark", "")})
	for z: Dictionary in map.nodes: if z.left > 0.0: map.block(Vector2(z.x, z.d), 0.9)
	if h.has("mark"): _boon(h, -1.0); var P: Dictionary = players[h.own]; if not P.has("lost"): P["lost"] = []
	if h.has("mark"): players[h.own].lost.append([h.mark, h.look, h.rank])
	if by >= 0 and gift(by, "loot") > 0.0: for i in 3: players[by].stock[i] += float(C.buildings[h.k].cost[i]) * 0.5 * gift(by, "loot")
	_ruined(h.own)
func _ruined(p: int) -> void: ## a castle on its wagon still counts
	if halls_of(p, "keep").is_empty() and halls_of(p, "castle").is_empty() and not squads.any(func(q: Dictionary) -> bool: return q.own == p and not q.dead and q.has("pack") and q.pack.k == "castle"): _lost(p)
func may_pack(p: int, h: Dictionary) -> bool: return gift(p, "pack") > 0.0 and h.own == p and h.built >= 1.0 and h.k != "keep" and h.k != "pride" and not h.k in WALLS and h.line.is_empty() and halls.has(h)
func pack(p: int, h: Dictionary, to: Vector2) -> bool: ## the people of the steppe strike a building, load it on a wagon and set it up elsewhere (PG-REQ-370)
	if not may_pack(p, h) or not can_place(p, h.k, to): return false
	var at_ := Vector2(h.x, h.d); halls.erase(h); _set_down(h, false); for z: Dictionary in map.nodes: if z.left > 0.0: map.block(Vector2(z.x, z.d), 0.9)
	var id := muster(p, "cart", at_); var q: Dictionary = squads[id]; if q.dead: halls.append(h); _set_down(h); return false
	q["pack"] = {"k": h.k, "part": h.hp / h.full, "x": to.x, "d": to.y, "t": 0.0}; q["load"] = 0.0; q["last"] = at_; _go(q, to); notes.append({"type": "struck", "own": p, "k": h.k, "x": at_.x, "d": at_.y}); return true
func _unpack(q: Dictionary, c: Vector2) -> void:
	var z: Dictionary = q.pack; var to := Vector2(z.x, z.d)
	if c.distance_to(to) > float(C.buildings[z.k].half) + 1.2:
		if q.road.is_empty() and tick % 60 == 0: _go(q, to)
		return
	q.road = []; z.t += DT; if z.t < 4.0: return
	if not can_place(q.own, z.k, to): # somebody has built there meanwhile
		z.t = 3.0; for k in range(1, 60): var v := (to + Vector2.from_angle(k * 2.4) * (k * 0.2 + 1.0)).round(); if can_place(q.own, z.k, v): z.x = v.x; z.d = v.y; break
		return
	var h: Dictionary = halls[raise(q.own, z.k, to, true)]; h.hp = h.full * float(z.part); notes.append({"type": "built", "own": q.own, "k": z.k, "x": to.x, "d": to.y})
	q.erase("pack"); q.dead = true; for i: int in q.m: alive[i] = 0; used[i] = 0; hp[i] = 0.0
func _lost(p: int) -> void:
	if players[p].out: return
	players[p].out = true; notes.append({"type": "out", "own": p})
	for q: Dictionary in squads: if q.own == p and not q.dead: for i: int in q.m: if alive[i]: alive[i] = 0; _state(i, St.DEAD)
	for h: Dictionary in halls.duplicate(): if h.own == p: halls.erase(h); _set_down(h, false)
	var left := {}; for w: Dictionary in players: if not w.out: left[w.team] = true
	if players[0].out: out = Out.LOSE
	elif left.size() == 1: out = Out.WIN
## Training, learning and the ages. A hall has one line in which all of it waits.
func why_not(p: int, h: Dictionary, u: String) -> String:
	var U: Dictionary = C.units[u]
	if U.at != h.k or h.built < 1.0 or not offers(p, u): return "place"
	if int(U.age) > players[p].age: return "age"
	if h.line.size() >= 5: return "line"
	if heads(p) + int(U.n) > cap(p): return "room"
	return "" if can_pay(p, price(p, U.cost, h.k)) else "stock"
func train(p: int, h: Dictionary, u: String) -> bool:
	if why_not(p, h, u) != "": return false
	_pay(p, price(p, C.units[u].cost, h.k)); h.line.append({"u": u, "t": float(C.units[u].secs) / (1.0 + gift(p, "drill"))}); return true
func tech(p: int, line_: String) -> Dictionary: ## the next step of one of the three roads, {} when it is walked to its end
	var l: Array = C.factions[players[p].faction].lines[line_]; for k in l.size(): if not players[p].tech.has(l[k].id): return {"id": l[k].id, "gift": l[k].gift, "step": k, "cost": price(p, C.tech.cost[k]), "secs": float(C.tech.secs[k]), "age": k + 1}
	return {}
func learn(p: int, h: Dictionary, line_: String) -> bool:
	var T := tech(p, line_); if T.is_empty() or h.k != "college" or h.built < 1.0 or T.age > players[p].age or not can_pay(p, T.cost) or halls_of(p).any(func(o: Dictionary) -> bool: return o.line.any(func(e: Dictionary) -> bool: return e.get("tech", "") == T.id)): return false
	_pay(p, T.cost); h.line.append({"tech": T.id, "gift": T.gift, "t": T.secs}); return true
func can_rise(p: int) -> bool: return players[p].age < 4 and players[p].up <= 0.0 and not halls_of(p, "keep").is_empty() and can_pay(p, price(p, C.ages[players[p].age].cost))
func marks(p: int) -> Array: return C.marks[players[p].faction][players[p].age - 1] if players[p].age < 4 else [] ## the two ways into the next age, of which one is taken (PG-REQ-364)
func rise(p: int, which := 0) -> bool:
	if not can_rise(p): return false
	var A: Dictionary = C.ages[players[p].age]; _pay(p, price(p, A.cost)); players[p].up = float(A.secs); players[p]["mark"] = which; return true
func muster(p: int, u: String, at_: Vector2) -> int:
	var U: Dictionary = C.units[u]; var k: int = Kind.PEASANT if U.kind == "peasant" else NAMES.find(U.kind); var id := squads.size(); var q := {"own": p, "u": u, "kind": k, "m": [], "dead": false, "foe": not ally(p, 0), "node": -1, "gx": at_.x, "gd": at_.y, "road": [], "aim": -1}; squads.append(q)
	for j in int(U.n):
		var w := map.near_open(at_ + _place(j, int(U.n), Vector2(0, 1))); var i := spawn(k, q.foe, w.x, w.y, id, j); if i < 0: break
		own[i] = p; veil[i] = 0; high[i] = 0.0; hp[i] = life(i); q.m.append(i)
	if q.m.is_empty(): q.dead = true
	return id
func life(i: int) -> float: var q: Dictionary = squads[squad[i]]; return float(K[kind[i]].hp) * float(C.units[q.u].get("hp", 1.0)) * (1.0 + gift(q.own, "mail"))
func _place(j: int, n_: int, to: Vector2) -> Vector2: ## the place of the j-th man of a squad that faces that way
	var w := 3 if n_ > 2 else n_; var gap := 0.42; var r := Vector2((j % w - (w - 1) * 0.5) * gap, -(j / w) * gap); return to.orthogonal() * r.x + to * r.y
## Orders.
func order(id: int, to: Vector2) -> void: ## what the player says: told to go away from whoever they fight, they break off and go (PG-REQ-429)
	var c := centre(squads[id]); var f := foe_near(squads[id].own, c, 6.0, false, false) if c != Vector2.INF else -1; send(id, to)
	if f >= 0 and c.distance_to(to) > 2.0 and (to - c).normalized().dot((Vector2(x[f], d[f]) - c).normalized()) < 0.3: squads[id]["slip"] = tick + 360
func send(id: int, to: Vector2) -> void:
	var q: Dictionary = squads[id]; q.erase("slip"); q.node = -1; q.erase("hall"); q.aim = -1; q.erase("siege"); q.erase("breach"); q.erase("slots")
	if q.get("on", false): q.road = [q.foot] + map.path(q.foot, to); q.gx = q.road[-1].x; q.gd = q.road[-1].y # down by the way they came
	else: _go(q, to)
	q.erase("on")
func storm(id: int, h: Dictionary) -> void: send(id, Vector2(h.x, h.d)); squads[id].siege = h
func gather(id: int, nd: int) -> void:
	var q: Dictionary = squads[id]; if nd < 0 or q.u != "hands": return
	q.erase("hall"); q.node = nd; _go(q, Vector2(map.nodes[nd].x, map.nodes[nd].d))
func _go(q: Dictionary, to: Vector2) -> void: var c := centre(q); q.road = map.path(c if c != Vector2.INF else to, to); q.gx = q.road[-1].x; q.gd = q.road[-1].y
func centre(q: Dictionary) -> Vector2:
	var c := Vector2.ZERO; var k := 0; for i: int in q.m: if alive[i]: c += Vector2(x[i], d[i]); k += 1
	return c / k if k > 0 else Vector2.INF
func near_node(p: int, what: int, from: Vector2) -> int:
	var best := -1; var bv := 1e9
	for k in map.nodes.size():
		var z: Dictionary = map.nodes[k]; if z.what != what or z.left <= 0.0: continue
		var v := Vector2(z.x, z.d).distance_to(from) + 9.0 * int(hands_at(p, k) >= int(C.gather.crowd)); if v < bv: bv = v; best = k
	return best
func hands_at(p: int, nd: int) -> int:
	var c := 0; for q: Dictionary in squads: if q.own == p and not q.dead and q.node == nd: c += q.m.size()
	return c
func yield_of(p: int, nd: int) -> float: ## what one villager brings in a second: less, the farther he carries it
	var z: Dictionary = map.nodes[nd]; var far_ := 99.0
	for h: Dictionary in halls: if h.own == p and h.built >= 1.0 and C.buildings[h.k].has("drop"): far_ = minf(far_, Vector2(h.x - z.x, h.d - z.d).length() - float(C.buildings[h.k].half))
	return float(C.gather.rate[z.what]) * (1.0 + gift(p, "till")) * maxf(float(C.gather.least), 1.0 - maxf(0.0, far_ - 2.0) * float(C.gather.far))
## One step.
func step() -> void:
	tick += 1; for a in [[px, x], [pd, d], [pyaw, yaw]]: for i in n: a[0][i] = a[1][i]
	if out != Out.RUN: _bury(); return
	if tick % 6 == 1: _sort()
	for b: CampBrain in brains: if b: b.step(self)
	if not posts.is_empty() and tick % 30 == 0: Posts.step(self, 0.5)
	_halls(); _flames(); _men(); _jostle(); _projectiles(); _bury()
func _sort() -> void:
	cells.clear()
	for i in n:
		if not alive[i]: continue
		var c := Vector2i(floori(x[i] * 0.5), floori(d[i] * 0.5))
		if cells.has(c): cells[c].append(i)
		else: cells[c] = [i]
func foe_near(p: int, at_: Vector2, r: float, soldiers := false, reach_up := true) -> int:
	var best := -1; var bv := r * r; var c := Vector2i(floori(at_.x * 0.5), floori(at_.y * 0.5)); var k := ceili(r * 0.5)
	for j in range(-k, k + 1):
		for i in range(-k, k + 1):
			for o: int in cells.get(c + Vector2i(i, j), []):
				if not alive[o] or veil[o] or not reach_up and high[o] > 0.5 or ally(own[o], p) or soldiers and kind[o] == Kind.PEASANT: continue
				var v := (x[o] - at_.x) ** 2 + (d[o] - at_.y) ** 2; if kind[o] == Kind.PEASANT: v *= 1.6
				if v < bv: bv = v; best = o
	return best
func _halls() -> void:
	for p in players.size():
		var P: Dictionary = players[p]; if P.out or P.up <= 0.0: continue
		P.up -= DT; if P.up <= 0.0: P.up = 0.0; _mark(p); P.age += 1; notes.append({"type": "age", "own": p, "age": P.age})
	for h: Dictionary in halls:
		if h.built < 1.0:
			if tick % 300 == 0 and not squads.any(func(q: Dictionary) -> bool: return not q.dead and q.has("hall") and is_same(q.hall, h)): _call(h)
			continue
		if not h.line.is_empty():
			var e: Dictionary = h.line[0]; e.t -= DT
			if e.t <= 0.0:
				h.line.pop_front()
				if e.has("u"):
					var id := muster(h.own, e.u, h.rally); notes.append({"type": "ready", "own": h.own, "u": e.u, "id": id})
				else:
					players[h.own].tech[e.tech] = true; for g: String in e.gift: _gift(h.own, g, float(e.gift[g]))
					notes.append({"type": "learnt", "own": h.own, "k": e.tech})
		var S: Variant = C.buildings[h.k].get("shot"); if S == null: continue
		h.cd -= DT; if h.cd > 0.0: continue
		var t := foe_near(h.own, Vector2(h.x, h.d), float(S[0])); h.cd = float(S[2]) if t >= 0 else 0.25
		if t >= 0: _loose(Vector2(h.x, h.d), t, float(S[1]) * (1.0 + gift(h.own, "watch")), 1)
func _flames() -> void: ## what the people of the kilns have struck burns on for a while; burning men; and the trade of those who live by it
	for h: Dictionary in halls.duplicate():
		if h.get("fire", 0.0) > 0.0: h.fire -= DT; h.hp -= float(h.full) * float(C.torch[1]) * (gift(h.torched, "torch") if h.has("torched") else 1.0) * DT; if h.hp <= 0.0: _fell(h, int(h.get("torched", -1)))
	if tick % 30 == 0: _traffic()
	_blaze()
	for i in n:
		if burn_n[i] > 0 and alive[i]:
			burn_t[i] -= DT; if burn_t[i] <= 0.0: burn_n[i] -= 1; burn_t[i] += 0.5; hurt(i, burn_d[i] * 0.5, x[i], d[i] - 0.1, -2, 0.0, true)
func _traffic() -> void: ## the people of the river live by trade: an ox cart goes between the keep and each of their stores (PG-REQ-369)
	for p in players.size():
		if gift(p, "trade") <= 0.0 or players[p].out or halls_of(p, "keep").is_empty(): continue
		var k := 0
		for h: Dictionary in halls_of(p, "store"):
			if h.built < 1.0 or k >= int(C.trade[1]): continue
			k += 1; h["due"] = maxf(0.0, float(h.get("due", 0.0)) - 0.5)
			if h.due > 0.0 or squads.any(func(q: Dictionary) -> bool: return q.u == "cart" and not q.dead and q.has("hall") and is_same(q.hall, h)): continue
			var id := -1; for o in squads.size(): if squads[o].u == "cart" and squads[o].own == p and not squads[o].dead and not squads[o].has("hall") and not squads[o].has("pack"): id = o; break
			if id < 0: var b: Dictionary = halls_of(p, "keep")[0]; id = muster(p, "cart", map.near_open(Vector2(b.x, b.d) + (Vector2(h.x, h.d) - Vector2(b.x, b.d)).normalized() * 2.2))
			var q2: Dictionary = squads[id]; q2["hall"] = h; q2["load"] = 0.0; if not q2.dead: _go(q2, Vector2(h.x, h.d))
func worth(a: Vector2, b: Vector2) -> float: var l := a.distance_to(b); return l * (float(C.cart.per) + float(C.cart.far) * minf(l, 30.0)) ## the longer the road, the better the trade
func _cart(q: Dictionary, c: Vector2) -> void:
	q["last"] = c; if q.has("pack"): _unpack(q, c)
	if q.dead: return
	var b := halls_of(q.own, "keep"); if q.has("hall") and not halls.has(q.hall): q.erase("hall"); q.load = 0.0; if not b.is_empty(): _go(q, Vector2(b[0].x, b[0].d))
	if q.has("hall") and not b.is_empty():
		var to: Dictionary = b[0] if q.load > 0.0 else q.hall; var w := Vector2(to.x, to.d)
		if c.distance_to(w) < float(C.buildings[to.k].half) + 1.7 and tick >= int(q.get("leg", 0)): # a store at the door of the keep must not pay with every beat
			q["leg"] = tick + int(Vector2(q.hall.x, q.hall.d).distance_to(Vector2(b[0].x, b[0].d)) * 30.0)
			if q.load > 0.0: players[q.own].stock[2] += q.load; notes.append({"type": "trade", "own": q.own, "gold": q.load, "x": c.x, "d": c.y}); q.load = 0.0; _go(q, Vector2(q.hall.x, q.hall.d))
			else: q.load = worth(w, Vector2(b[0].x, b[0].d)) * gift(q.own, "trade"); _go(q, Vector2(b[0].x, b[0].d))
		elif q.road.is_empty() and tick % 60 == 0: _go(q, w)
	for k in q.m.size(): var i: int = q.m[k]; if alive[i]: _tend(i); _march(i, q, k)
func _plunder(q: Dictionary) -> void: ## whoever stops a cart keeps what was on it
	var at_: Vector2 = q.get("last", Vector2.INF); if at_ == Vector2.INF: return
	if q.has("hall"): q.hall["due"] = float(C.cart.again)
	var t := foe_near(q.own, at_, 9.0); var by: int = own[t] if t >= 0 else -1; var g := float(C.cart.spoil) + float(q.get("load", 0.0)); if by >= 0: players[by].stock[2] += g
	notes.append({"type": "robbed", "own": q.own, "by": by, "gold": g, "x": at_.x, "d": at_.y})
	if q.has("pack"): q.erase("pack"); _ruined(q.own)
func tinder(c: Vector2, r_: float) -> Vector2: ## the nearest high grass that fire can reach from here (PG-REQ-368)
	var best := Vector2.INF; var bv := r_; var o := map.cell(c); var k := ceili(r_)
	for j in range(-k, k + 1): for i in range(-k, k + 1): var v := map.spot(o + Vector2i(i, j)); var l := v.distance_to(c); if l < bv and map.reedy(v): bv = l; best = v
	return best
func torch_grass(id: int) -> bool: ## the people of the kilns set the grass alight; it spares nobody, them least of all
	var q: Dictionary = squads[id]; if q.dead or q.u == "hands" or gift(q.own, "torch") <= 0.0: return false
	var c := centre(q); var v := tinder(c, float(C.grass.reach)); if v == Vector2.INF: return false
	_light(map.cell(v)); q.seen_at = tick; notes.append({"type": "kindle", "own": q.own, "x": v.x, "d": v.y}); return true
func _light(c: Vector2i) -> void: var k := c.y * map.size + c.x; if map.reeds[k] == 1: map.reeds[k] = 2; fires[k] = 0.0
func _blaze() -> void: ## it runs from cell to cell, burns whoever stands in it and leaves nothing to hide in
	if fires.is_empty(): return
	for k: int in fires.keys():
		var was: float = fires[k]; fires[k] = was + DT; var spread := 0.5 + float(k * 7 % 11) * 0.09
		if was < spread and fires[k] >= spread:
			var c := Vector2i(k % map.size, k / map.size); for w: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if map.inside(map.spot(c + w)): _light(c + w)
		if fires[k] >= float(C.grass.secs): fires.erase(k); ash.append(k); map.reeds[k] = 0
	if tick % 15 == 0:
		for i in n: if alive[i]: var c2 := map.cell(Vector2(x[i], d[i])); if fires.has(c2.y * map.size + c2.x): _burn(i, float(C.grass.burn))
		for q: Dictionary in squads: if not q.dead and q.road.is_empty() and not q.has("slots"): _flee(q)
func _flee(q: Dictionary) -> void: ## whoever has no orders gets out of the fire unasked
	var c := centre(q); if c == Vector2.INF: return
	var o := map.cell(c); if not map.inside(c) or not fires.has(o.y * map.size + o.x): return
	for l in range(2, 9): for k in 12:
		var v := c + Vector2.from_angle(k * TAU / 12.0) * l; if not map.inside(v) or map.shut(v): continue
		var e := map.cell(v); if map.reeds[e.y * map.size + e.x] == 0: _go(q, v); return
func _mark(p: int) -> void: ## what the way that was chosen brings
	var m: Dictionary = marks(p)[int(players[p].get("mark", 0))]; for g: String in m.gift: _gift(p, g, float(m.gift[g]))
	var v := pride_spot(p); if v != Vector2.INF: var h: Dictionary = halls[raise(p, "pride", v, true)]; h["mark"] = m.id; h["look"] = m.look; h["rank"] = players[p].age; h["lit"] = true; notes.append({"type": "pride", "own": p, "mark": m.id, "x": v.x, "d": v.y})
	if m.has("stock"): for i in 3: players[p].stock[i] += float(m.stock[i])
	if m.has("men"): for h: Dictionary in halls_of(p, "keep").slice(0, 1): for i in int(m.men[1]): muster(p, m.men[0], h.rally)
func mark_of(p: int, id: String) -> Dictionary:
	for l: Array in C.marks[players[p].faction]: for m: Dictionary in l: if m.id == id: return m
	return {}
func _boon(h: Dictionary, s: float) -> void: ## what a landmark gives lasts as long as it stands (PG-REQ-404)
	if (s > 0.0) == (h.get("lit", false) is int or bool(h.get("lit", false))): return
	h["lit"] = s > 0.0; var m := mark_of(h.own, h.mark).get("gift", {}) as Dictionary
	for g: String in m: _gift(h.own, g, s * float(m[g])); if absf(gift(h.own, g)) < 0.0001: players[h.own].gifts[g] = 0.0
func pride_spot(p: int) -> Vector2: ## beside the keep, rather behind it than before it
	if tented or not C.get("plan", {}).is_empty() or halls_of(p, "keep").is_empty(): return Vector2.INF
	var o := Vector2(halls_of(p, "keep")[0].x, halls_of(p, "keep")[0].d); var out_ := (map.mid - o).angle() + PI * 0.5
	for ring in 9: for a in 16: var v := (o + Vector2.from_angle(out_ + (a + 1) / 2 * (1 if a % 2 else -1) * 0.39) * (4.6 + ring * 1.3)).round(); if can_place(p, "pride", v) and not map.nodes.any(func(z: Dictionary) -> bool: return z.left > 0.0 and Vector2(z.x, z.d).distance_to(v) < 2.8): return v
	return Vector2.INF
func lost_marks(p: int) -> Array: return players[p].get("lost", [])
func restore(p: int, who: Array) -> Dictionary: ## a landmark that fell is put up again, the last one first
	var l := lost_marks(p); var v := pride_spot(p) if not l.is_empty() else Vector2.INF; var cost := price(p, C.buildings.pride.cost, "pride"); if v == Vector2.INF or who.is_empty() or not can_pay(p, cost): return {}
	_pay(p, cost); var m: Array = l.pop_back(); var h: Dictionary = halls[raise(p, "pride", v)]; h["mark"] = m[0]; h["look"] = m[1]; h["rank"] = m[2]; h["lit"] = false; for id: int in who: help(id, h)
	return h
func _call(h: Dictionary) -> void: ## a site that nobody works at any more: the nearest hands finish it
	var b := -1; var bv := 1e9; var at_ := Vector2(h.x, h.d)
	for id: int in squads_of(h.own, false): var v := centre(squads[id]).distance_to(at_); if v < bv and not squads[id].has("hall"): bv = v; b = id
	if b >= 0: help(b, h)
func _loose(from: Vector2, t: int, dmg: float, tier: int, el := El.NONE) -> void:
	var l := from.distance_to(Vector2(x[t], d[t])); proj.append({"x0": from.x, "d0": from.y, "x1": x[t], "d1": d[t], "t": 0.0, "dur": clampf(l / 9.0, 0.18, 0.7), "tgt": t, "gen": gen[t], "dmg": dmg, "h0": 0.89 if at_wall(from) else 0.0, "h1": 0.45 + 0.89 * high[t], "el": el, "et": 0}); events.append([Ev.SHOT, from.x, from.y, tier, el])
func _men() -> void:
	for id in squads.size():
		var q: Dictionary = squads[id]; if q.dead: continue
		var c := centre(q); if c == Vector2.INF: q.dead = true; if q.u == "cart": _plunder(q)
		if q.dead: continue
		if not q.road.is_empty():
			var v := _van(q, c); if v.distance_to(q.road[0]) < (1.1 if q.road.size() > 1 and map.free_line(v, q.road[1]) else 0.5): q.road.pop_front()
		if q.has("siege") and not halls.has(q.siege): q.erase("siege"); q.gx = c.x; q.gd = c.y; q.road = []
		if q.has("breach") and not halls.has(q.breach): q.erase("breach"); q.road = map.path(c, Vector2(q.siege.x, q.siege.d) if q.has("siege") else Vector2(q.gx, q.gd))
		if (tick + id) % 60 == 0 and not q.u in ["hands", "cart"] and not q.has("breach") and (q.has("siege") or not q.road.is_empty()) and c.distance_to(q.get("seen", Vector2.INF)) < 0.25: _pierce(q, c)
		if (tick + id) % 60 == 0 and q.get("aim", -1) < 0: # a squad that has stopped on its way: whoever is caught behind a corner leads it round
			if not q.road.is_empty() and c.distance_to(q.get("seen", Vector2.INF)) < 0.25: _round(q)
			q.seen = c
		if q.u == "hands": _hands(q, c); continue
		if q.u == "cart": _cart(q, c); continue
		if q.has("slots") and _posted(id, q, c): continue
		if (tick + id) % 6 == 0: _lurk(id, q, c)
		if q.has("slip") and (tick > int(q.slip) or q.road.is_empty()): q.erase("slip")
		if q.has("slip"): q.aim = -1
		elif (tick + id) % 12 == 0: q.aim = _eye(q, c)
		if (tick + id) % 90 == 0 and not q.has("siege") and q.aim < 0 and q.road.is_empty(): # idle men beside an enemy wall do not look on
			for h: Dictionary in halls: if not ally(h.own, q.own) and Vector2(h.x, h.d).distance_to(c) < 5.0: q.siege = h; break
		for k in q.m.size(): var i: int = q.m[k]; if alive[i]: high[i] = maxf(0.0, high[i] - DT * 3.0); _soldier(i, q, k)
func _eye(q: Dictionary, c: Vector2) -> int: return foe_near(q.own, c, 6.0 if q.road.is_empty() else 4.2, false, q.kind in FAR) ## whom this squad turns upon unasked
const FAR := [Kind.ARCHER, Kind.CATAPULT]
func man(id: int, h: Dictionary) -> bool: ## archers go up on a wall of their own: two to a cell, on the nearest cells nobody holds (PG-REQ-367)
	var q: Dictionary = squads[id]; if q.kind != Kind.ARCHER or h.k != "wall" or not ally(h.own, q.own) or h.built < 1.0: return false
	var at_ := {}; for o: Dictionary in halls: if o.k == "wall" and o.built >= 1.0 and ally(o.own, q.own): at_[map.cell(Vector2(o.x, o.d))] = true
	for o: Dictionary in squads: if not o.dead and not is_same(o, q): for v: Vector2 in o.get("slots", []): at_[map.cell(v)] = false
	var line: Array[Vector2i] = [map.cell(Vector2(h.x, h.d))]; var seen_ := {line[0]: true}; var l: Array = []; var k := 0
	while k < line.size() and l.size() < q.m.size():
		var c := line[k]; k += 1
		if at_[c]: var run: Vector2 = Vector2(0.24, 0) if at_.has(c + Vector2i(1, 0)) or at_.has(c + Vector2i(-1, 0)) else Vector2(0, 0.24); l.append(map.spot(c) - run); l.append(map.spot(c) + run)
		for w: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if at_.has(c + w) and not seen_.has(c + w): seen_[c + w] = true; line.append(c + w)
	if l.size() < q.m.size(): return false
	var home: Vector2 = map.starts[q.own]; var foot := Vector2.INF # they climb it from the side of home
	for w: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: var p := map.spot(line[0] + w); if not map.shut(p) and not map.gates.has(line[0] + w) and (foot == Vector2.INF or p.distance_to(home) < foot.distance_to(home)): foot = p
	if foot == Vector2.INF: return false
	send(id, foot); q["foot"] = foot; q["slots"] = l.slice(0, q.m.size()); q["on"] = false; return true
func _posted(_id: int, q: Dictionary, c: Vector2) -> bool: ## up there they see farther, no blade reaches them, and the stone goes with them when it falls
	if not q.on: q.on = c.distance_to(q.foot) < 1.5; return false
	for v: Vector2 in q.slots:
		if map.shut(v) and at_wall(v): continue
		for i: int in q.m: if alive[i]: high[i] = 0.0; hurt(i, float(C.wall.fall), x[i], d[i], -2, 0.3)
		q.erase("slots"); q.erase("on"); q.road = []; q.gx = q.foot.x; q.gd = q.foot.y; return true
	for k in q.m.size():
		var i: int = q.m[k]; if not alive[i]: continue
		var v: Vector2 = q.slots[k % q.slots.size()]; high[i] = clampf(high[i] + DT * (3.0 if at_wall(Vector2(x[i], d[i])) else -3.0), 0.0, 1.0)
		if Vector2(x[i], d[i]).distance_to(v) > 0.12 and st[i] != St.ATTACK:
			_tend(i); var w := v - Vector2(x[i], d[i]); var s := minf(_pace(i, q) * DT, w.length()); x[i] += w.normalized().x * s; d[i] += w.normalized().y * s; _turn(i, atan2(w.x, -w.y)); if st[i] == St.IDLE: _state(i, St.MOVE)
			continue
		if st[i] != St.ATTACK and ((tick + i) % 20 == 0 or tgt[i] < 0 or not alive[tgt[i]]): tgt[i] = foe_near(q.own, v, float(K[kind[i]].range) + float(C.wall.sight))
		if st[i] == St.ATTACK or tgt[i] >= 0 and alive[tgt[i]] and Vector2(x[tgt[i]], d[tgt[i]]).distance_to(v) < float(K[kind[i]].range) + float(C.wall.sight): _shoot(i, q)
		else: _tend(i); if st[i] == St.MOVE: _state(i, St.IDLE)
	return true
func _shoot(i: int, q: Dictionary) -> void:
	_tend(i); var t := tgt[i]
	if st[i] != St.ATTACK:
		_swing(i)
		if t >= 0: _face(i, t, 10.0)
	elif not fired[i] and st_t[i] >= 0.45:
		fired[i] = 1; if t >= 0 and alive[t]: _loose(Vector2(x[i], d[i]), t, might(i, q, t) * shelter(t), 1, El.FIRE if C.units[q.u].has("fire") else El.NONE)
	elif st_t[i] >= float(K[kind[i]].get("total", 1.0)): _state(i, St.IDLE)
func at_wall(p: Vector2) -> bool: return map.tops.has(map.cell(p))
func _hides(q: Dictionary) -> bool: return not q.kind in [Kind.LANCER, Kind.CATAPULT]
func _fixed() -> void: pass ## what else stands on the land and is walked round
func _lurk(id: int, q: Dictionary, c: Vector2) -> void: ## a squad that stands wholly in the high grass is not seen until it strikes or somebody walks upon it; and it strikes the harder for it
	var was: bool = q.get("hid", false); var hid := _hides(q); var fought := false; var o := -1
	for i: int in q.m:
		if not alive[i]: continue
		if st[i] == St.ATTACK or st[i] == St.HIT: fought = true; if tgt[i] >= 0: o = tgt[i]
		if hid and not map.reedy(Vector2(x[i], d[i])): hid = false
	if fought: q.seen_at = tick
	if fought or tick - int(q.get("seen_at", -999)) < int(C.lurk.wait) or hid and foe_near(q.own, c, float(C.lurk.eye)) >= 0: hid = false
	if was and not hid and (fought or foe_near(q.own, c, 6.0) >= 0): q.amb = tick + int(C.lurk.secs); notes.append({"type": "ambush", "own": q.own, "on": own[o] if o >= 0 else own[maxi(0, foe_near(q.own, c, 6.0))], "x": c.x, "d": c.y})
	if hid and not was: notes.append({"type": "lurk", "own": q.own, "id": id})
	q.hid = hid; for i: int in q.m: veil[i] = int(hid)
func _pierce(q: Dictionary, c: Vector2) -> void: ## stopped short of what they were sent against: the wall before them has to go
	if q.has("siege") and (q.siege.k in WALLS or Vector2(q.siege.x, q.siege.d).distance_to(c) < float(C.buildings[q.siege.k].half) + 3.0): return
	var bv := 3.2; for h: Dictionary in halls: if h.k in WALLS and not ally(h.own, q.own): var v := Vector2(h.x, h.d).distance_to(c); if v < bv: bv = v; q["breach"] = h
func _round(q: Dictionary) -> void:
	var caught: Array = q.m.filter(func(i: int) -> bool: return alive[i] and not map.free_line(Vector2(x[i], d[i]), q.road[0])) # one or two find their own way: see _march
	if caught.size() * 2 > q.m.filter(func(i: int) -> bool: return alive[i]).size(): q.road = map.path(Vector2(x[caught[0]], d[caught[0]]), Vector2(q.gx, q.gd)); q.erase("lone")
func _van(q: Dictionary, c: Vector2) -> Vector2: ## the middle of those who keep together: nobody waits at a turning for a man behind a corner
	if not q.has("lone") or q.lone.is_empty(): return c
	var v := Vector2.ZERO; var k := 0; for i: int in q.m: if alive[i] and not q.lone.has(i): v += Vector2(x[i], d[i]); k += 1
	return v / k if k > 0 else c
func _alone(i: int, q: Dictionary, goal: Vector2) -> Vector2: ## a man who cannot see where his squad is going walks round by himself (PG-REQ-428); INF when he can
	var at_ := Vector2(x[i], d[i])
	if (tick + i) % 15 == 0:
		if map.free_line(at_, goal):
			if q.has("lone"): q.lone.erase(i)
		elif not q.has("lone") or not q.lone.has(i) or q.lone[i][1] != goal:
			if not q.has("lone"): q["lone"] = {}
			q.lone[i] = [map.path(at_, goal), goal]
	if not q.has("lone") or not q.lone.has(i): return Vector2.INF
	var l: Array = q.lone[i][0]; if l.size() > 1 and at_.distance_to(l[0]) < 0.35: l.pop_front()
	return l[0]
func _hands(q: Dictionary, c: Vector2) -> void:
	if q.has("hall"):
		var h: Dictionary = q.hall
		if not halls.has(h) or h.built >= 1.0 and h.hp >= h.full:
			q.erase("hall"); var w: int = q.get("was", -1); var nd := w if w >= 0 and map.nodes[w].left > 0.0 else near_node(q.own, 1, c)
			var open := halls.filter(func(o: Dictionary) -> bool: return o.own == q.own and o.built < 1.0); 
			if open.is_empty(): gather(squads.find(q), nd)
			else: q.hall = open[0]; _go(q, Vector2(open[0].x, open[0].d))
			return
		if c.distance_to(Vector2(h.x, h.d)) < float(C.buildings[h.k].half) + 1.7:
			q.road = []; var part: float = DT * q.m.size() / 3.0 * (1.0 + gift(q.own, "build")) / float(C.buildings[h.k].secs)
			if h.built < 1.0:
				h.built = minf(1.0, h.built + part); h.hp = minf(h.full, h.hp + h.full * 0.9 * part)
				if h.built >= 1.0 and h.has("mark"): _boon(h, 1.0)
				if h.built >= 1.0: notes.append({"type": "built", "own": h.own, "k": h.k, "x": h.x, "d": h.d, "mark": h.get("mark", "")})
			else: h.hp = minf(h.full, h.hp + h.full * part * 0.6)
			_toil(q, Vector2(h.x, h.d)); return
	elif q.node >= 0:
		var z: Dictionary = map.nodes[q.node]
		if z.left <= 0.0:
			map.block(Vector2(z.x, z.d), 0.9, false); gather(squads.find(q), near_node(q.own, z.what, c))
			if map.nodes[q.node].left <= 0.0: q.node = -1
		elif c.distance_to(Vector2(z.x, z.d)) < 2.3:
			q.road = []
			if tick % 15 == 0: # a field is sown again: it gives less in the end, but never nothing
				var got: float = yield_of(q.own, q.node) * q.m.size() * 0.25; if z.what == 0 and z.left <= 1.0: got *= 0.6
				if z.what != 0: got = minf(z.left, got)
				z.left = maxf(1.0 if z.what == 0 else 0.0, z.left - got); players[q.own].stock[z.what] += got; players[q.own].mined += got
			_toil(q, Vector2(z.x, z.d)); return
	for k in q.m.size(): var i: int = q.m[k]; if alive[i]: _tend(i); _march(i, q, k)
func _tend(i: int) -> void: st_t[i] += DT; cd[i] -= DT; if st[i] == St.HIT and st_t[i] > 0.3 or st[i] == St.BLOCK and st_t[i] > 0.34: _state(i, St.IDLE)
func _toil(q: Dictionary, at_: Vector2) -> void: ## about their work in a ring
	for k in q.m.size():
		var i: int = q.m[k]; if not alive[i]: continue
		_tend(i)
		if st[i] == St.ATTACK:
			if st_t[i] >= float(K[Kind.PEASANT].total): _state(i, St.IDLE)
		elif cd[i] <= 0.0: _state(i, St.ATTACK); cd[i] = float(K[Kind.PEASANT].period)
		_turn(i, atan2(at_.x - x[i], d[i] - at_.y))
func _slope(i: int) -> float: ## uphill is slow, downhill a little quicker
	return 1.0 if map.rise.is_empty() else clampf(1.0 - (map.up(x[i] + sin(yaw[i]) * 0.6, d[i] - cos(yaw[i]) * 0.6) - map.up(x[i], d[i])) * 1.3, 0.55, 1.2)
func above(i: int, t: int) -> float: ## whoever stands higher strikes harder, and is struck less
	return 1.0 if map.rise.is_empty() or t < 0 else clampf(1.0 + (map.up(x[i], d[i]) - map.up(x[t], d[t])) * 0.12, 0.75, 1.4)
func _pace(i: int, q: Dictionary) -> float: return _slope(i) * float(K[kind[i]].speed) * float(C.units[q.u].get("speed", 1.0)) * (1.0 + gift(q.own, "haste")) * 1.35
func _step_to(i: int, q: Dictionary, to: Vector2, near_: float) -> bool:
	var v := to - Vector2(x[i], d[i]); var l := v.length(); if l <= near_: if st[i] == St.MOVE: _state(i, St.IDLE)
	if l <= near_: return true
	var s := minf(_pace(i, q) * DT, l); v = v / l * s; var a := Vector2(x[i], d[i])
	var bar := _barred(q.own, a, a + v); if not bar.is_empty():
		if not q.u in ["hands", "cart"]: q["breach"] = bar
		if st[i] == St.MOVE: _state(i, St.IDLE)
		return false
	if map.shut(a) or not map.shut(a + v): x[i] += v.x; d[i] += v.y
	elif not map.shut(a + Vector2(signf(v.x) * s, 0)): x[i] += signf(v.x) * s
	elif not map.shut(a + Vector2(0, signf(v.y) * s)): d[i] += signf(v.y) * s
	_turn(i, atan2(v.x, -v.y)); if st[i] == St.IDLE or st[i] == St.BRACE: _state(i, St.MOVE)
	return false
func _march(i: int, q: Dictionary, k: int) -> void:
	var goal: Vector2 = q.road[0] if not q.road.is_empty() else Vector2(q.gx, q.gd); var look := goal - Vector2(x[i], d[i]); q["face"] = look.normalized() if not q.road.is_empty() and look.length() > 0.5 else q.get("face", Vector2(0, 1))
	var own_ := _alone(i, q, goal); if own_ != Vector2.INF: _step_to(i, q, own_, 0.12); return
	var to := goal + _place(k, q.m.size(), q.face); if map.shut(to) or not q.road.is_empty() and not map.free_line(Vector2(x[i], d[i]), to): to = goal
	_step_to(i, q, to, 0.12 if q.road.is_empty() else 0.3)
func might(i: int, q: Dictionary, t := -1) -> float: return above(i, t) * (Posts.bold(self, q.own) if not posts.is_empty() else 1.0) * float(K[kind[i]].dmg) * float(C.units[q.u].get("dmg", 1.0)) * (float(C.lurk.edge) if int(q.get("amb", 0)) > tick else 1.0) * (1.0 + gift(q.own, "edge") + (gift(q.own, "horse") if kind[i] == Kind.LANCER else gift(q.own, "blast") if kind[i] == Kind.CATAPULT or q.u == "oiler" else gift(q.own, "bow") if kind[i] == Kind.ARCHER else 0.0)) * (float(C.beats.get(C.units[q.u].kind, {}).get("peasant" if kind[t] == Kind.PEASANT else NAMES[kind[t]], 1.0)) if t >= 0 else 1.0)
func _soldier(i: int, q: Dictionary, k: int) -> void:
	_tend(i); if st[i] == St.HIT: return
	var P: Dictionary = K[kind[i]]; var reach := float(P.range); var t := tgt[i]
	if st[i] == St.ATTACK:
		var hit_at := 0.45 if kind[i] == Kind.ARCHER else float(P.get("contact", 0.5)); var h_: Variant = q.get("breach", q.get("siege"))
		if t >= 0 and alive[t]: _face(i, t, 10.0)
		if not fired[i] and st_t[i] >= hit_at:
			fired[i] = 1
			if t >= 0 and alive[t]:
				if kind[i] == Kind.ARCHER: _loose(Vector2(x[i], d[i]), t, might(i, q, t) * shelter(t), 1, El.FIRE if C.units[q.u].has("fire") else El.NONE)
				elif kind[i] == Kind.CATAPULT:
					for o in n: if alive[o] and not ally(own[o], q.own) and Vector2(x[o] - x[t], d[o] - d[t]).length() < float(P.splash): hurt(o, might(i, q, o) * shelter(o), x[i], d[i], Kind.CATAPULT, 0.3)
				elif Vector2(x[t] - x[i], d[t] - d[i]).length() < reach + float(K[kind[t]].radius) + 0.35: hurt(t, might(i, q, t) * shelter(t), x[i], d[i], kind[i], 0.14)
			elif h_ != null: strike_hall(h_, might(i, q) * float(C.units[q.u].get("raze", C.raze[C.units[q.u].kind])), q.own, i)
		if st_t[i] >= float(P.get("total", 1.0)): _state(i, St.IDLE)
		return
	if t < 0 or not alive[t] or ally(own[t], q.own) or (tick + i) % 20 == 0: t = foe_near(q.own, Vector2(x[i], d[i]), maxf(3.4, reach + 0.3), false, q.kind in FAR) if q.aim >= 0 else -1; if t < 0 and q.aim >= 0 and alive[q.aim]: t = q.aim
	tgt[i] = t
	if t >= 0:
		var l := Vector2(x[t] - x[i], d[t] - d[i]).length() - float(K[kind[t]].radius)
		if l < reach: _swing(i); _face(i, t, 10.0); return
		if q.has("breach"): tgt[i] = -1
		elif map.free_line(Vector2(x[i], d[i]), Vector2(x[t], d[t])): _step_to(i, q, Vector2(x[t], d[t]), reach * 0.9)
		else: _march(i, q, k)
		if not q.has("breach"): return
	var s: Variant = q.get("breach", q.get("siege"))
	if s != null:
		var at_ := Vector2(s.x, s.d); var r := float(C.buildings[s.k].half); var gap := maxf(absf(x[i] - at_.x), absf(d[i] - at_.y)) - r
		if gap < maxf(reach, 0.9): _swing(i); _turn(i, atan2(at_.x - x[i], d[i] - at_.y)); return
		if gap < 3.0: var side_ := Vector2.from_angle(k * 0.35 + (Vector2(x[i], d[i]) - at_).angle() - 0.7) * (r + 0.7); _step_to(i, q, map.near_open(at_ + side_), 0.1); return
	_march(i, q, k)
func _swing(i: int) -> void:
	if cd[i] <= 0.0: _state(i, St.ATTACK); cd[i] = float(K[kind[i]].period) * float(C.units[squads[squad[i]].u].get("rate", 1.0))
	elif st[i] == St.MOVE: _state(i, St.IDLE)
func shelter(t: int) -> float: return _lee(t) * (float(C.wall.cover) if high[t] > 0.5 else 1.0)
func _lee(t: int) -> float: ## those who know how stand firmer under their own walls
	var g := gift(own[t], "lee"); if g <= 0.0: return 1.0
	for h: Dictionary in halls: if h.own == own[t] and h.built >= 1.0 and C.buildings[h.k].has("shot") and Vector2(h.x - x[t], h.d - d[t]).length() < float(C.lee): return 1.0 - g
	return 1.0
func strike_hall(h: Dictionary, dmg: float, by: int, i := -1) -> void:
	if not halls.has(h): return
	h.hp -= dmg * (1.0 if h.built >= 1.0 else 1.6); h.hit = tick; if gift(by, "torch") > 0.0: h["fire"] = float(C.torch[0]); h["torched"] = by
	if i >= 0: events.append([Ev.HIT, x[i] + sin(yaw[i]) * 0.5, d[i] - cos(yaw[i]) * 0.5, kind[i], 0.0, 1.0, -1])
	if h.hp <= 0.0: _fell(h, by)
func _jostle() -> void: ## nobody stands in another
	if tick % 2 == 1: return
	var wide := PackedFloat32Array(); for o: Dictionary in K: wide.append(float(o.radius))
	var off := PackedByteArray(); for q: Dictionary in squads: off.append(int(not q.dead and not q.road.is_empty())) # who is on his way: comrades who stand about make room for him, he is not held up (PG-REQ-437)
	for l: Array in cells.values():
		var many := l.size(); if many < 2: continue
		for a in many - 1:
			var i: int = l[a]; if not alive[i] or high[i] > 0.0: continue
			var ri := wide[kind[i]]; var xi := x[i]; var di := d[i]
			for b in range(a + 1, many):
				var j: int = l[b]; var vx := x[j] - xi; var vd := d[j] - di; var r := ri + wide[kind[j]]; var ss := vx * vx + vd * vd
				if ss >= r * r or ss < 0.00000001 or not alive[j] or high[j] > 0.0: continue
				var gap := sqrt(ss); var w := Vector2(vx, vd) / gap * (r - gap) * 0.35; var pi_ := Vector2(xi, di); var pj := Vector2(x[j], d[j])
				var gi := 0; var gj := 0
				if squad[i] >= 0 and squad[j] >= 0 and own[i] == own[j]: gi = off[squad[i]]; gj = off[squad[j]]
				if (gi == 0 or gj == 1) and not map.shut(pi_ - w) and _barred(own[i], pi_, pi_ - w).is_empty(): x[i] -= w.x; d[i] -= w.y; xi = x[i]; di = d[i]
				if (gj == 0 or gi == 1) and not map.shut(pj + w) and _barred(own[j], pj, pj + w).is_empty(): x[j] += w.x; d[j] += w.y
func _bury() -> void:
	live_foe = 0; live_friend = 0
	for i in n:
		if not used[i]: continue
		flash[i] = maxf(0.0, flash[i] - DT * 5.0); x[i] += kx[i] * DT * 6.0; d[i] += kd[i] * DT * 6.0; kx[i] *= 0.82; kd[i] *= 0.82
		if alive[i]:
			if foe[i]: live_foe += 1
			else: live_friend += 1
		else:
			st_t[i] += DT; if squad[i] >= 0: squads[squad[i]].m.erase(i)
			if st_t[i] > CORPSE: used[i] = 0; free.append(i)
# ---------------------------------------------------------------- kept between visits
const SKIP := ["cfg", "K", "C", "events", "notes", "map", "brains", "cells", "squads", "S"]
func freeze() -> String: ## a hall that a squad works at or storms is written down by its number
	var l := squads.map(_plain)
	return Marshalls.raw_to_base64(var_to_bytes({"v": 1, "sim": Battle._vars(self, SKIP), "squads": l, "left": map.nodes.map(func(z: Dictionary) -> float: return z.left), "brains": brains.map(func(b: CampBrain) -> Variant: return Battle._vars(b, []) if b else null)}).compress(FileAccess.COMPRESSION_DEFLATE))
func _plain(q: Dictionary) -> Dictionary:
	var o := q.duplicate(); for w: String in ["hall", "siege", "breach"]: if o.has(w): o[w] = o[w].id
	return o
static func thaw(text: String, balance: Dictionary, conf: Dictionary) -> Camp:
	var raw := Marshalls.base64_to_raw(text).decompress_dynamic(8 << 20, FileAccess.COMPRESSION_DEFLATE); if raw.is_empty(): return null
	var o: Variant = bytes_to_var(raw); if not o is Dictionary or o.get("v") != 1 or not o.get("sim") is Dictionary or not o.sim.get("setup") is Dictionary: return null
	var c: Camp = March.new(balance, conf, o.sim.setup) if o.sim.setup.has("army") else Saga.new(balance, conf, o.sim.setup) if o.sim.setup.has("saga") else Camp.new(balance, conf, o.sim.setup)
	if o.left.size() != c.map.nodes.size(): return null
	Battle._put(c, o.sim); c.squads = o.squads; var by := {}; for h: Dictionary in c.halls: by[h.id] = h
	for q: Dictionary in c.squads:
		for w: String in ["hall", "siege", "breach"]:
			if not q.has(w): continue
			if by.has(q[w]): q[w] = by[q[w]]
			else: q.erase(w)
	c.map.clear(); for k in o.left.size(): c.map.nodes[k].left = o.left[k]; if o.left[k] > 0.0: c.map.block(Vector2(c.map.nodes[k].x, c.map.nodes[k].d), 0.9)
	Posts.block(c)
	for k: int in c.ash: c.map.reeds[k] = 0
	for k: int in c.fires: c.map.reeds[k] = 2
	c._fixed(); c.map.gates.clear(); c.map.tops.clear(); for h: Dictionary in c.halls: c._set_down(h)
	for k in c.brains.size(): if c.brains[k] and o.brains[k] is Dictionary: Battle._put(c.brains[k], o.brains[k])
	return c
