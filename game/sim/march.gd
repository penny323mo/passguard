class_name March extends Saga
## One stop of the march (PG-REQ-407 to 409, DEC-034, docs/specs/MARCH.md): an army that was brought along fights on an authored land on the rules of a chapter. Nothing is gathered or built. Who falls stays behind; who lives grows better.
## how.army: [{u: kind of squad or "o_" and the captain, n: men left, xp, hp: how whole the captain is}]; how.hard: how much stronger they are, 0 at the first stop.
var took := 0; var lost_carts := 0 ## carts that were stopped, and those that got through
static func stops() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://data/march.json"))
static func start(balance: Dictionary, conf: Dictionary, id: String, army: Array, hard := 0.0, seed_ := 1, more := {}) -> March:
	return March.new(balance, conf, {"saga": id, "size": "saga", "seed": seed_, "army": army, "hard": hard, "players": [{"faction": "han", "team": 0, "level": -1}, {"faction": "wei", "team": 1, "level": -1}]}.merged(more))
func _book() -> Dictionary:
	var B := data(); var M := stops(); B.chapters = M.stops; B["march"] = M; B.rest = 90000; B.arms = []; B.builds = []
	for w: String in M.lords: B.officers[w].merge(M.lords[w], true)
	for id: String in B.chapters: var T: Dictionary = B.chapters[id]; T.merge({"cast": [], "foes": [], "on_field": [], "watch": [], "feats": [], "walls": [], "stock": [0, 0, 0], "hands": 0, "bare": true, "sides": ["han", "wei"]})
	return B
func _init(balance: Dictionary, conf: Dictionary, how: Dictionary) -> void:
	super(balance, conf, how); var T: Dictionary = S.chapters[chap]; var l: Array = how.army; var w_ := ""; for a: Dictionary in l: if String(a.u).begins_with("o_"): w_ = String(a.u).substr(2)
	T.watch = [w_]; T.on_field = [w_] + T.foes; for r: String in how.get("relics", []):
		var R: Dictionary = S.march.relics[r]; for g: String in R.get("gift", {}): _gift(0, g, float(R.gift[g]))
		if R.has("cool") and w_ != "": S.officers[w_].feat.cool = float(S.officers[w_].feat.cool) * float(R.cool)
		if R.has("lurk"): C.lurk = (C.lurk as Dictionary).duplicate(); C.lurk.edge = float(R.lurk)
	var ahead: Vector2 = Vector2(T.face[0], T.face[1]).normalized()
	for k in l.size():
		var a: Dictionary = l[k]; var hero := String(a.u).begins_with("o_"); var at_ := map.starts[0] + ahead * (5.5 if not hero else 3.0) + (ahead.orthogonal() * ((k - (l.size() - 1) * 0.5) * 2.6) if not hero else Vector2.ZERO)
		var id := enlist(String(a.u).substr(2), 0, at_) if hero else muster(0, a.u, map.near_open(at_)); var q: Dictionary = squads[id]; q["card"] = k; q["rank"] = rank_of(S.march, int(a.xp)); q["fought"] = 0
		while q.m.size() > maxi(1, int(a.n)): var i: int = q.m.pop_back(); alive[i] = 0; used[i] = 0; free.append(i)
		for i: int in q.m: hp[i] = life(i)
		if hero: hp[officers[String(a.u).substr(2)].i] *= float(a.get("hp", 1.0))
static func rank_of(M: Dictionary, xp: int) -> int: return (M.rank.at as Array).filter(func(v: float) -> bool: return xp >= int(v)).size()
func _better(q: Dictionary) -> float: return 1.0 + float(S.march.rank.gain) * int(q.get("rank", 0)) if q.own == 0 else 1.0 + float(setup.hard)
func life(i: int) -> float: return super(i) * (_better(squads[squad[i]]) if kind[i] != Kind.GENERAL else 1.0)
func might(i: int, q: Dictionary, t := -1) -> float: return super(i, q, t) * _better(q)
func _pace(i: int, q: Dictionary) -> float: return super(i, q) * (float(S.march.cart_pace) if q.has("route") else 1.0)
func step() -> void:
	super(); if out != Out.RUN: return
	if tick % 30 == 0:
		for q: Dictionary in squads: if q.has("card") and not q.dead and q.m.any(func(i: int) -> bool: return alive[i] and (st[i] == St.ATTACK or st[i] == St.HIT)): q.fought += 1
		if S.chapters[chap].has("exit"): _leave()
		if squads_of(0).is_empty(): out = Out.WIN if squads.any(func(q: Dictionary) -> bool: return q.has("safe")) else Out.LOSE; return # nobody is left to go on
	if tick % 60 == 0: _escort()
func _leave() -> void: ## whoever gets to the way out is out of it
	var e: Array = S.chapters[chap].exit
	for id: int in squads_of(0):
		var q: Dictionary = squads[id]; var c := centre(q); if c == Vector2.INF or c.distance_to(Vector2(e[0], e[1])) > float(e[2]): continue
		var w := led(id); q["safe"] = q.m.filter(func(i: int) -> bool: return alive[i] == 1).size(); q["whole"] = part(w) if w != "" else 1.0; _vanish(id); if w != "": officers[w].state = "gone"; officers[w].i = -1
		notes.append({"type": "safe", "own": 0, "x": c.x, "d": c.y})
func safe() -> int: return squads.filter(func(q: Dictionary) -> bool: return q.has("safe")).size()
func pins() -> Array: return range(squads.size()).filter(func(id: int) -> bool: return squads[id].has("pin") and not squads[id].dead)
# ---------------------------------------------------------------- the supply train
func _do(a: Array) -> void:
	match String(a[0]):
		"cart": var W: Array = a[1]; var id := muster(1, "cart", map.near_open(Vector2(W[0][0], W[0][1]))); var q: Dictionary = squads[id]; q["route"] = W.slice(1).map(func(v: Array) -> Vector2: return map.near_open(Vector2(v[0], v[1]))); for i: int in q.m: hp[i] = life(i) * float(S.march.cart_life)
		"escort": # [what, how many carts there were before the one they keep with, to its left or right]
			var l := _train(); if int(a[2]) < l.size(): var c: Dictionary = squads[l[int(a[2])]]; var id := muster(1, a[1], map.near_open(centre(c) + Vector2(0, float(a[3])))); squads[id]["with"] = [l[int(a[2])], float(a[3])]
		"ours": _men_at([0] + a.slice(1)); squads[-1]["joins"] = true # whoever joins here is ours for good
		"pin": # [what, x, d, how much they can bear]: friends in need, who cannot be ordered about until somebody gets through to them
			_men_at([0, a[1], a[2], a[3], "stay"]); squads[-1]["pin"] = true; if a.size() < 6: squads[-1]["joins"] = true # who goes his own way afterwards fights with us here and no longer
			for i: int in squads[-1].m: hp[i] = life(i) * float(a[4])
		"rouse": for q: Dictionary in squads: if q.own == 1 and not q.dead: q["hunt"] = true; q.erase("round") # nobody of theirs stands about any longer
		"unpin": for id: int in pins(): squads[id].erase("stay"); squads[id].erase("pin"); for i: int in squads[id].m: hp[i] = life(i)
		_: super(a)
func _train() -> Array: return range(squads.size()).filter(func(id: int) -> bool: return squads[id].has("route"))
func rolling() -> Array: return _train().filter(func(id: int) -> bool: return not squads[id].dead)
func _cart(q: Dictionary, c: Vector2) -> void:
	if not q.has("route"): super(q, c); return
	q["last"] = c; var l: Array = q.route; if not l.is_empty() and c.distance_to(l[0]) < 1.6: l.pop_front(); q.road = []
	if l.is_empty(): lost_carts += 1; notes.append({"type": "through", "own": 1, "x": c.x, "d": c.y}); _vanish(squads.find(q)); return
	if q.road.is_empty(): _go(q, l[0])
	for k in q.m.size(): var i: int = q.m[k]; if alive[i]: _tend(i); _march(i, q, k)
func _plunder(q: Dictionary) -> void:
	if not q.has("route"): super(q); return
	took += 1; var at_: Vector2 = q.get("last", Vector2.INF); if at_ != Vector2.INF: notes.append({"type": "stopped", "own": 1, "x": at_.x, "d": at_.y})
func _escort() -> void: ## they keep with their cart; when it is lost they turn upon whoever took it
	for id in squads.size():
		var q: Dictionary = squads[id]; if q.dead or not q.has("with"): continue
		var w: Dictionary = squads[q.with[0]]; if w.dead: q.erase("with"); q["hunt"] = true; continue
		var c := centre(w); var me := centre(q); if c == Vector2.INF or me == Vector2.INF or q.aim >= 0 and me.distance_to(c) < 9.0: continue
		if me.distance_to(c + Vector2(0, q.with[1])) > 1.5: send(id, map.near_open(c + Vector2(0, q.with[1])))
func _came(w: Dictionary) -> bool:
	if w.has("took") and took < int(w.took) or w.has("through") and lost_carts < int(w.through): return false
	if w.has("gone") and not rolling().is_empty(): return false
	if w.has("rid") and squads.any(func(q: Dictionary) -> bool: return not q.dead and q.own == 1 and q.u != "cart"): return false
	if w.has("met") and not pins().any(func(p: int) -> bool: return squads.any(func(q: Dictionary) -> bool: return q.has("card") and not q.dead and centre(q).distance_to(centre(squads[p])) < float(w.met))): return false
	if w.has("pins_lost") and not pins().is_empty(): return false
	return super(w)
# ---------------------------------------------------------------- what is left of the army
func tally() -> Array: ## the army as it goes on: [{u, n, xp, hp, up: it has risen, lost: how many stayed behind}]; squads without a man are gone for good
	var l := []; var old: Array = setup.army
	for q: Dictionary in squads:
		if q.own != 0 or not q.has("card"): continue
		var a: Dictionary = old[q.card]; var hero := led(squads.find(q)); var left: int = q.m.filter(func(i: int) -> bool: return alive[i] == 1).size(); var b := a.duplicate(); if q.has("safe"): left = q.safe
		b["lost"] = int(a.n) - left
		if hero != "": left = maxi(1, left); b["hp"] = maxf(0.5, float(q.whole) if q.has("safe") else part(hero)); b.lost = int(a.n) - left # a captain is carried off the field and rides again, hurt
		b.n = left; if left == 0: continue
		b.xp = int(a.xp) + (1 if out == Out.WIN else 0) + (1 if out == Out.WIN and q.fought >= int(S.march.rank.fought) else 0); b["up"] = rank_of(S.march, b.xp) > rank_of(S.march, int(a.xp)); l.append(b)
	for q: Dictionary in squads: if q.has("joins") and not q.dead and out == Out.WIN: l.append({"u": q.u, "n": q.m.size(), "xp": 1, "lost": 0, "new": true})
	return l
