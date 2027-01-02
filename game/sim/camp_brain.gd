class_name CampBrain extends RefCounted
## Another player of the free camp: it keeps its people at work, builds, learns and goes out to war by the rules everybody has (PG-REQ-357). Level 0 is slow, 1 plays evenly, 2 is quick.
const PLAN := {"iron": {"men": ["spear", "shield", "bow"], "halls": ["barracks", "range"], "own": "ironwall", "road": ["folk", "own", "war"], "army": 9}, "wolf": {"men": ["horse", "spear", "bow"], "halls": ["barracks", "stable"], "own": "wolfrider", "road": ["war", "folk", "own"], "army": 7}, "jiang": {"men": ["bow", "spear", "shield"], "halls": ["barracks", "range"], "own": "repeater", "road": ["own", "folk", "war"], "army": 9}, "ember": {"men": ["spear", "shield", "bow"], "halls": ["barracks", "shop"], "own": "oiler", "road": ["own", "war", "folk"], "army": 8}}
var p := 0; var level := 1; var wait := 0.0; var bold := false; var turn := 0; var target := -1; var told := 0.0; var walled := false; var gone := false; var den := Vector2.ZERO ## the high grass before its own door, where two squads lie in wait
func _init(p_: int, l: int) -> void: p = p_; level = l; wait = 0.5 + p_ * 0.13
func step(c: Camp) -> void:
	if c.players[p].out or c.clock() < wait: return
	wait = c.clock() + [1.6, 0.9, 0.5][level]; turn += 1; _work(c); _build(c); _spend(c); _war(c)
func _work(c: Camp) -> void: ## hands go where the store is short of what is needed next
	var S: Array = c.players[p].stock; var per := [0, 0, 0]; var at_: Vector2 = c.map.starts[p]; var l: Array = c.squads_of(p, false)
	for id: int in l: var q: Dictionary = c.squads[id]; if q.node >= 0: per[c.map.nodes[q.node].what] += 1
	var want: Array = [0.5, 0.36, 0.14] if c.players[p].age == 1 else [0.44, 0.24, 0.32]
	for id: int in l:
		var q: Dictionary = c.squads[id]; if q.node >= 0 or q.has("hall"): continue
		var w := 0; var bv := -99.0; for k in 3: var v: float = float(want[k]) * (l.size() + 1) - per[k] - float(S[k]) * 0.0012; if v > bv: bv = v; w = k
		per[w] += 1; c.gather(id, c.near_node(p, w, at_))
	if turn % 9 == 0 and l.size() > 4: # one squad moves from the fullest store to the emptiest
		var a := 0; var b := 0; for k in 3: if S[k] > S[a]: a = k
		for k in 3: if S[k] < S[b]: b = k
		if S[a] > S[b] + 300.0: for id: int in l: if c.squads[id].node >= 0 and c.map.nodes[c.squads[id].node].what == a: c.gather(id, c.near_node(p, b, at_)); return
func _place(c: Camp, k: String, near_: Vector2, from := 4.0) -> Vector2:
	var out_: float = (c.map.mid - near_).angle()
	for r in range(0, 9): for a in 14: var w: Vector2 = near_ + Vector2.from_angle(out_ + (a + 1) / 2 * (1 if a % 2 else -1) * 0.42) * (from + r * 1.5); if c.can_place(p, k, w.round()): return w.round()
	return Vector2.INF
func _builders(c: Camp, at_: Vector2, n: int) -> Array:
	var l: Array = c.squads_of(p, false).filter(func(id: int) -> bool: return not c.squads[id].has("hall")); l.sort_custom(func(a: int, b: int) -> bool: return c.centre(c.squads[a]).distance_to(at_) < c.centre(c.squads[b]).distance_to(at_)); return l.slice(0, n)
func _build(c: Camp) -> void:
	if c.halls_of(p).any(func(h: Dictionary) -> bool: return h.built < 1.0): return
	var P: Dictionary = c.players[p]; var F: Dictionary = PLAN[P.faction]; var home: Vector2 = c.map.starts[p]; var k := ""; var near_ := home; var from := 4.5
	var has := func(b: String) -> int: return c.halls_of(p, b).size()
	if c.heads(p) + 8 > c.cap(p) and c.cap(p) < mini(int(c.C.pop.most), int(c.C.pop.all) / c.players.size()): k = "house"; from = 6.0
	elif has.call("barracks") < 1: k = "barracks"
	elif has.call("store") < 1:
		k = "store"; var nd := c.near_node(p, 1, home); if nd >= 0: near_ = Vector2(c.map.nodes[nd].x, c.map.nodes[nd].d); from = 1.9
	elif has.call("college") < 1 and c.clock() > 90.0: k = "college"
	elif P.age >= int(c.C.buildings[F.halls[1]].age) and has.call(F.halls[1]) < 1: k = F.halls[1]
	elif P.age >= 2 and has.call("range") < 1: k = "range"
	elif P.age >= 2 and has.call("tower") < (1 if level == 0 else 3 if P.faction == "iron" else 1): k = "tower"; from = 6.5
	elif P.faction == "jiang" and has.call("store") < P.age + 1: k = "store"; from = 4.0
	elif P.age >= 3 and has.call("castle") < 1: k = "castle"; from = 6.0
	elif P.age >= 3 and has.call("shop") < 1: k = "shop"
	elif P.age >= 2 and has.call("barracks") < 2 and P.stock[1] > 350.0: k = "barracks"
	if k == "" and not c.lost_marks(p).is_empty() and P.stock[1] > 320.0 and P.stock[2] > 260.0: c.restore(p, _builders(c, home, 2)); return
	if k == "" and P.faction == "iron" and level > 0 and P.age >= 2 and not walled and P.stock[1] > 260.0:
		var u := (c.map.mid - home).normalized(); var at2 := home + u * 8.0; var v := (Vector2(1, 0) if absf(u.y) > absf(u.x) else Vector2(0, 1)) * 7.0; var l := c.line_of(p, at2 - v, at2 + v)
		if l.any(func(w: Array) -> bool: return w[0] == "gate") and c.build_line(p, l, _builders(c, at2, 2)): walled = true
		return
	if k == "" or not c.can_pay(p, c.price(p, c.C.buildings[k].cost, k)): return
	var at_ := _place(c, k, near_, from); if at_ != Vector2.INF: c.build(p, k, at_, _builders(c, at_, 1 if k in ["house", "store"] else 2))
func _spend(c: Camp) -> void:
	var P: Dictionary = c.players[p]; var F: Dictionary = PLAN[P.faction]; var hands: int = c.squads_of(p, false).size(); var army: int = c.squads_of(p).size(); var most: int = [8, 13, 15][level] - c.players.size() / 2
	var free_: Array = c.C.units.keys().filter(func(u: String) -> bool: return u.begins_with("o_") and c.offers(p, u))
	for h: Dictionary in c.halls_of(p, "keep"): if hands < most and h.line.size() < 2: c.train(p, h, "hands")
	if hands >= [7, 8, 8][level] + P.age * 2 - 2 and army >= P.age * 2 - 1 and (level > 0 or c.clock() > 420.0 * P.age) and c.rise(p, (turn + p) % 2): return
	var saving: bool = P.age < 3 and P.up <= 0.0 and hands >= 8 + P.age * 2 and army >= 4 + P.age and not c.can_rise(p)
	if saving and P.stock[0] < 1200.0: return
	if P.age >= 2 and army >= 3: # a captain to lead them, whoever of the three is still free; the others wait until he is paid for
		if not free_.is_empty():
			var u2: String = free_[(p * 5 + int(c.map.starts[p].length()) + int(c.clock() / 30.0)) % free_.size()]; for h: Dictionary in c.halls_of(p, "keep"): if c.train(p, h, u2): return
			if army >= 5 and turn % 5 != 0: return
	for h: Dictionary in c.halls_of(p, "college"): if h.line.is_empty(): for l: String in F.road: if c.learn(p, h, l): break
	var who: Array = c.setup.get("players", []); var extra := int(who[p].get("extra", 0)) if p < who.size() else 0 # squads given on top of what it may keep (PG-REQ-435)
	for h: Dictionary in c.halls_of(p):
		var due := 0; if level == 0: for o: Dictionary in c.halls_of(p): due += o.line.filter(func(e: Dictionary) -> bool: return e.get("u", "hands") != "hands").size()
		if h.line.size() > 1 or h.k == "keep" or army + due >= [4 + int(c.clock() / 420.0) + extra, 99, 99][level]: continue # a gentle neighbour keeps a small army
		if h.k == "castle": c.train(p, h, F.own)
		elif h.k == "shop" and c.squads_of(p).filter(func(id: int) -> bool: return c.squads[id].u == "engine").size() < 3: c.train(p, h, "engine")
		else: var l: Array = F.men.filter(func(u: String) -> bool: return c.C.units[u].at == h.k and int(c.C.units[u].age) <= P.age); if not l.is_empty(): c.train(p, h, l[turn % l.size()])
func _war(c: Camp) -> void:
	var l: Array = c.squads_of(p); if l.is_empty(): bold = false; return
	var home: Vector2 = c.map.starts[p]; var thief := -1
	for h: Dictionary in c.halls_of(p): thief = c.foe_near(p, Vector2(h.x, h.d), 7.0); if thief >= 0: break
	if thief >= 0 and not (bold and l.size() > 4 and home.distance_to(c.centre(c.squads[l[0]])) > 20.0):
		if c.clock() > told: told = c.clock() + 3.0; for id: int in l: c.send(id, Vector2(c.x[thief], c.d[thief]))
		return
	if c.reign_by >= 0 and not c.ally(c.reign_by, p): # everything else can wait: one of their places has to fall
		if c.clock() > told:
			told = c.clock() + 4.0; var o := Posts.wanted(c, p, c.centre(c.squads[l[0]])); var k0 := 0
			if not o.is_empty(): for id: int in l: if c.squads[id].u != "engine": c.send(id, c.map.near_open(Vector2(o.x, o.d) + Vector2.from_angle(k0 * 1.1) * 1.6)); k0 += 1
		return
	var need: int = 4 if level == 0 else int(PLAN[c.players[p].faction].army) + [0, 0, -1][level] + c.players[p].age - 1; if bold and l.size() < 3: bold = false; for id: int in l: c.send(id, home + (c.map.mid - home).normalized() * 5.0)
	if not bold:
		if den == Vector2.ZERO: den = c.map.thicket(home)
		if turn % 6 == 0 and not c.posts.is_empty() and (level > 0 or c.posts.filter(func(o: Dictionary) -> bool: return o.own < 0 or not c.ally(o.own, p)).size() > 1) and l.size() >= [4, 3, 2][level] and c.clock() > [300.0, 75.0, 40.0][level]: # somebody goes for the places that feed an army
			var o := Posts.wanted(c, p, home); var k2 := 0
			if not o.is_empty(): for id: int in l:
				var to := Vector2(o.x, o.d); if k2 >= 1 + level or c.squads[id].has("slots") or not c.squads[id].road.is_empty() or c.squads[id].u == "engine": continue
				k2 += 1; if c.centre(c.squads[id]).distance_to(to) > 2.0: c.send(id, c.map.near_open(to + (home - to).normalized() * 1.4 + Vector2(k2 - 1, 0) * 0.8))
		if level > 0 and turn % 8 == 0 and den.distance_to(home) < 16.0:
			var k := 0
			for id: int in l:
				if k > 1 or not c.squads[id].u in ["bow", "spear", "repeater"] or c.squads[id].has("slots"): continue
				if walled and c.squads[id].kind == Sim.Kind.ARCHER:
					var tops := c.halls_of(p, "wall").filter(func(h: Dictionary) -> bool: return h.built >= 1.0); if tops.size() > 2 and c.man(id, tops[(id * 3) % tops.size()]): continue
				k += 1; if c.squads[id].road.is_empty() and c.centre(c.squads[id]).distance_to(den) > 2.0: c.send(id, den + Vector2(0, k * 1.0 - 1.5))
	if c.clock() < [480.0, 270.0, 120.0][level] + 50.0 * (c.players.size() - 2): return # the first march of a gentle neighbour comes late
	if not bold and (l.size() >= need or c.heads(p) + 6 > c.cap(p) and l.size() > 5 and c.clock() > 240.0): bold = true; target = -1
	if not bold: return
	if target < 0 or c.players[target].out: target = _prey(c, c.centre(c.squads[l[0]]))
	if target < 0 or c.clock() < told: return
	if level > 0 and not gone and c.gift(p, "pack") > 0.0 and not c.halls_of(p, "castle").is_empty() and c.may_pack(p, c.halls_of(p, "castle")[0]) and not c.halls_of(target, "keep").is_empty(): # the royal tent goes to war with them
		var e: Dictionary = c.halls_of(target, "keep")[0]; var way := home.lerp(Vector2(e.x, e.d), 0.45)
		for k in range(1, 40): var v := (way + Vector2.from_angle(k * 2.4) * (k * 0.25)).round(); if c.pack(p, c.halls_of(p, "castle")[0], v): gone = true; break
	if level > 0 and c.gift(p, "torch") > 0.0: # nothing is left standing beside the road that could hide anybody
		for id: int in l: var g := c.centre(c.squads[id]); var v := c.tinder(g, 6.0); if v != Vector2.INF and v.distance_to(g) > 2.5 and v.distance_to(home) > 16.0: c.torch_grass(id); break
	told = c.clock() + 4.0; var from: Vector2 = c.centre(c.squads[l[0]]); var best := {}; var bv := 1e9
	for h: Dictionary in c.halls_of(target): var v := Vector2(h.x, h.d).distance_to(from) - (6.0 if h.k == "keep" else 0.0); if v < bv: bv = v; best = h
	if not best.is_empty(): for id: int in l: if c.squads[id].get("siege") != best: c.storm(id, best)
func _prey(c: Camp, from: Vector2) -> int:
	var b := -1; var bv := 1e9
	for o in c.players.size(): if not c.players[o].out and not c.ally(o, p): var v: float = c.map.starts[o].distance_to(from) + c.squads_of(o).size() * 1.5; if v < bv: bv = v; b = o
	return b
