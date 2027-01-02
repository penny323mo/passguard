class_name Saga extends Camp
## The campaign after the Romance of the Three Kingdoms (PG-REQ-371 to 375, DEC-033, docs/specs/THREE-KINGDOMS.md): a chapter with a land of its own on the rules of the free camp. Captains lead squads, two of them may fight it out before the ranks, and the story goes on by beats: when this has come to pass, do that. Holds no nodes.
var S: Dictionary; var chap := ""; var officers := {} ## who -> {id: his squad, i: his body or -1, own, state: in | hurt | gone | dead, back: the tick at which he returns, cool: the tick from which his feat of arms may be done again}
var chase := 0.0 ## the goal is whoever of theirs is nearest to our tents, this side of that line
var base := Vector2.INF ## where our tents are, once they are no longer where we began
var fleet: Array = [] ## boats on the water, see sim/fleet.gd
var done := {} ## beat -> the tick it came to pass
var clocks := {}; var feats := {}; var goal := ""; var goal_at := Vector2.INF; var duel := {}; var daze := {}; var quiet := 0; var cries := {}; var _wide := false; var _inside := false
static func data() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://data/saga.json"))
func _book() -> Dictionary: return data()
static func begin(balance: Dictionary, conf: Dictionary, id: String, seed_ := 1) -> Saga: return Saga.new(balance, conf, {"saga": id, "size": "saga", "seed": seed_, "players": [{"faction": data().chapters[id].sides[0], "team": 0, "level": -1}, {"faction": data().chapters[id].sides[1], "team": 1, "level": -1}]})
func _init(balance: Dictionary, conf: Dictionary, how: Dictionary) -> void:
	S = _book(); chap = how.saga
	if chap == FREE: _levy(conf); super(balance, conf, how); return
	tented = true; var T: Dictionary = S.chapters[chap]; for w: String in T.get("officers", {}): (S.officers[w] as Dictionary).merge(T.officers[w], true)
	conf = conf.duplicate(true); conf.maps["saga"] = T.land.shape; conf["plan"] = T.land; conf.start = {"stock": T.stock, "hands": 0, "men": []}; conf.pop.merge(S.pop, true)
	for f: String in S.look: conf.factions[f] = {"gift": {}, "cheap": {}, "look": S.look[f], "lines": {"war": [], "folk": [], "own": []}}
	for w: String in S.officers: var o: Dictionary = S.officers[w]; conf.units["o_" + w] = {"kind": o.band, "n": int(o.n) + 1, "cost": [0, 0, 0], "secs": 1, "at": "none", "age": 1, "speed": float(o.get("pace", 1.0)), "hp": float(o.get("band_hp", 1.0)), "dmg": float(o.get("band_dmg", 1.0)), "rate": float(o.get("rate", 1.0)), "hero": w}
	super(balance, conf, how); _fixed(); players[0].age = 2; players[1].age = 3
	for o: Array in T.camp: _stand(0, o)
	for o: Array in T.pass: _stand(1, o)
	for o: Array in T.walls: _wall(o)
	for o: Array in T.get("posts", []): posts.append({"k": o[0], "x": float(o[1]), "d": float(o[2]), "own": -1, "by": -1, "t": 0.0, "held": false}) # places worth a squad or two (PG-REQ-436)
	Posts.block(self)
	for k in int(T.hands): var q := muster(0, "hands", map.starts[0] + Vector2(k * 1.6 - 1.6, 2.6)); gather(q, near_node(0, k % 3, map.starts[0]))
	for o: Array in T.men: _men_at(o)
const FREE := "free"
func _levy(conf: Dictionary) -> void: ## the free camp with captains (PG-REQ-397): a chapter without a story, one captain of three to each side
	S.chapters[FREE] = {"cast": [], "on_field": [], "watch": [], "beats": [], "feats": [], "land": {}}
	for f: String in S.free.lords:
		for w: String in S.free.lords[f]:
			var o: Dictionary = S.officers[w]; for k: String in ["flee", "proud", "home", "pace", "band_pace", "rate"]: o.erase(k)
			o.merge(S.free.all, true); if o.band == "lancer": o.merge(S.free.riders, true)
			o.merge(S.free.own.get(w, {}), true); o.feat = (o.feat as Dictionary).duplicate(); o.feat.cool = S.free.cool; if o.feat.kind == "sweep": o.feat.dmg = S.free.sweep
			conf.units["o_" + w] = {"kind": o.band, "n": int(o.n) + 1, "cost": S.free.cost, "secs": S.free.secs, "at": "keep", "age": S.free.age, "of": f, "speed": float(o.get("pace", 1.0)), "hp": float(o.band_hp), "dmg": float(o.band_dmg), "hero": w}
func chief(p: int) -> String: ## the captain of this player, in the field or on his way
	for w: String in officers: if officers[w].own == p: return w
	for h: Dictionary in halls_of(p, "keep"): for e: Dictionary in h.line: if String(e.get("u", "")).begins_with("o_"): return String(e.u).substr(2)
	return ""
func _taken(w: String) -> bool: return officers.has(w) or halls.any(func(h: Dictionary) -> bool: return h.line.any(func(e: Dictionary) -> bool: return e.get("u", "") == "o_" + w))
func muster(p: int, u: String, at_: Vector2) -> int:
	var id := super(p, u, at_); var w := String(C.units[u].get("hero", "")); if chap != FREE or w == "" or squads[id].m.is_empty(): return id
	if not officers.has(w): notes.append({"type": "came", "own": p, "who": w})
	officers[w] = {"id": id, "i": -1, "own": p, "state": "in", "back": 0, "cool": 0}; _seat(w, squads[id].m[0]); return id
func _fixed() -> void:
	if base != Vector2.INF: map.starts[0] = base
	for o: Array in S.chapters[chap].land.get("props", []): if float(o[4]) > 0.0: map.block(Vector2(o[1], o[2]), float(o[4]))
func _stand(p: int, o: Array) -> void:
	var h: Dictionary = halls_of(p, "keep")[0] if o[0] == "keep" else halls[raise(p, o[0], Vector2(o[1], o[2]), true)]; if o.size() > 3: h["tag"] = o[3]
	if o.size() > 4: h.full = float(o[4]); h.hp = h.full
func _wall(o: Array) -> void: ## [what it is called, the middle of the gap, half of its breadth, how deep in the land, how strong the gate]: two rows of stone with a walk between them, a gate of two leaves
	for row in 2:
		for a in range(-int(o[2]), int(o[2]) + 1):
			var p := Vector2(float(o[1]) + a + 0.5, float(o[3]) + row + 0.5); var leaf := a == 0 or a == -1; if map.shut(p) or leaf and row == 1: continue
			var h: Dictionary = halls[raise(int(o[5]) if o.size() > 5 else 1, "gate" if leaf else "wall", p, true)]; h["tag"] = o[0] + ("_gate" if leaf else "_wall"); if leaf: h.full = float(o[4]); h.hp = h.full
func _men_at(o: Array) -> void: ## [whose, what, x, d, "wall" or "hunt" or nothing]
	var id := enlist(o[1], int(o[0]), Vector2(o[2], o[3])) if S.officers.has(o[1]) else muster(int(o[0]), o[1], map.near_open(Vector2(o[2], o[3]))); var how: String = o[4] if o.size() > 4 else ""
	if how == "wall":
		var best := {}; var bv := 1e9
		for h: Dictionary in halls: if h.k == "wall" and h.own == int(o[0]): var v := Vector2(h.x, h.d).distance_to(Vector2(o[2], o[3])); if v < bv: bv = v; best = h
		if not best.is_empty(): man(id, best)
	if how == "hunt": squads[id]["hunt"] = true
	if how == "seize": squads[id]["seize"] = true
	if how == "round": squads[id]["round"] = [Vector2(o[5], o[6]), Vector2(o[2], o[3])]
	if how == "stay": squads[id]["stay"] = true
	if how == "held": squads[id]["held"] = true; for i: int in squads[id].m: veil[i] = 1
	if o.size() > 6: send(id, map.near_open(Vector2(o[5], o[6])))
# ---------------------------------------------------------------- captains
func enlist(w: String, p: int, at_: Vector2) -> int:
	var id := muster(p, "o_" + w, map.near_open(at_)); officers[w] = {"id": id, "i": -1, "own": p, "state": "in", "back": 0, "cool": 0}; _seat(w, squads[id].m[0]); return id
func _seat(w: String, i: int) -> void: kind[i] = Kind.GENERAL; officers[w].i = i; officers[w].state = "in"; hp[i] = float(S.officers[w].hp); cd[i] = 0.5; _state(i, St.IDLE)
func who(i: int) -> String:
	for w: String in officers: if officers[w].i == i: return w
	return ""
func led(id: int) -> String: return String(C.units[squads[id].u].get("hero", "")) ## the captain of this squad
func here(w: String) -> bool: return officers.has(w) and officers[w].i >= 0 and alive[officers[w].i] == 1
func at_of(w: String) -> Vector2: return Vector2(x[officers[w].i], d[officers[w].i]) if here(w) else Vector2.INF
func rested() -> void: ## taken up again at a scene already reached: our captains have got their breath back
	for w: String in officers: if officers[w].own == 0 and here(w): hp[officers[w].i] = maxf(hp[officers[w].i], float(S.officers[w].hp) * 0.75)
func part(w: String) -> float: return clampf(hp[officers[w].i] / float(S.officers[w].hp), 0.0, 1.0) if here(w) else 0.0
func calm(w: String) -> bool: return S.officers[w].get("calm", false) ## no fighter: follows, and is kept from harm by others
func squads_of(p: int, fighting := true) -> Array: return super(p, fighting).filter(func(id: int) -> bool: return not apart_(id)) if p == 0 and fighting else super(p, fighting)
func apart_(id: int) -> bool: return squads[id].get("stay", false) or squads[id].has("ward") or led(id) != "" and calm(led(id)) ## ours, but not ours to order about
func _pace(i: int, q: Dictionary) -> float:
	var w := String(C.units[q.u].get("hero", "")); var v := super(i, q) * (0.6 if int(q.get("tired", 0)) > tick else 1.0); return v if w == "" or kind[i] == Kind.GENERAL else v * float(S.officers[w].get("band_pace", 1.0))
func _hides(q: Dictionary) -> bool: return super(q) or q.own == 0 and S.chapters[chap].get("bare", false)
func life(i: int) -> float: var w := who(i) if kind[i] == Kind.GENERAL else ""; return float(S.officers[w].hp) if w != "" else super(i)
func might(i: int, q: Dictionary, t := -1) -> float:
	if q.get("away", false): return 0.0 # running, not fighting
	var v := super(i, q, t) if kind[i] != Kind.GENERAL else above(i, t) * (Posts.bold(self, q.own) if not posts.is_empty() else 1.0) * float(S.officers[who(i)].dmg) if who(i) != "" else 20.0
	return v * (1.25 if int(q.get("zeal", 0)) > tick else 1.0) * (0.5 if int(q.get("tired", 0)) > tick else 1.0) * (1.5 if t >= 0 and squad[t] >= 0 and int(squads[squad[t]].get("tired", 0)) > tick else 1.0) * (1.3 if feats.has("sword") and kind[i] == Kind.GENERAL and q.own == 0 and led(squad[i]) == "yun" else 1.0)
func whole(q: Dictionary) -> float: var w := String(C.units[q.u].get("hero", "")); return super(q) if w == "" else float(S.officers[w].hp) + float(S.officers[w].n) * float(K[q.kind].hp) * float(C.units[q.u].hp)
func offers(p: int, u: String) -> bool:
	if chap != FREE: return u in S.arms
	return super(p, u) and (not u.begins_with("o_") or not setup.players[p].get("bare", false) and chief(p) == "" and not _taken(u.substr(2)))
func why_not(p: int, h: Dictionary, u: String) -> String: ## there is always room for a captain: full barracks must not shut him out
	var no := super(p, h, u); return no if no != "room" or not u.begins_with("o_") or n + 40 > MAXU and free.size() < 40 else "" if can_pay(p, price(p, C.units[u].cost, h.k)) else "stock"
func builds() -> Array: return S.builds if chap != FREE else super()
func hurt(i: int, dmg: float, fx: float, fd: float, by: int, push := 0.0, elemental := false) -> void:
	if not alive[i] or not duel.is_empty() and not _inside and apart(i): return
	if squads[squad[i]].get("held", false): return
	if kind[i] == Kind.GENERAL and own[i] != 0: # whoever is to get away in the story is never cut down by the blow that should have put him to flight
		var w_ := who(i); if w_ != "" and float(S.officers[w_].get("flee", 0.0)) > 0.0 and not feats.has("_mortal"): dmg = minf(dmg, hp[i] - 1.0)
		if dmg <= 0.0: return
	if by == Kind.ARCHER and feats.has("_alive") and own[i] == 0: return # he is to be taken alive: no arrows
	super(i, dmg * (0.5 if kind[i] == Kind.GENERAL and not _inside and own[i] == 0 and (feats.has("_alive") and who(i) == "yun" or who(i) != "" and calm(who(i))) else 1.0), fx, fd, by, push, elemental)
	if by == Kind.GENERAL and not _wide and not _inside: # a captain's blow goes through more than one man
		_wide = true; var c := Vector2(x[i], d[i])
		for o in n: if o != i and alive[o] and own[o] == own[i] and Vector2(x[o], d[o]).distance_to(c) < 0.8: super.hurt(o, dmg * 0.55, fx, fd, by, push, elemental)
		_wide = false
func apart(i: int) -> bool: return squad[i] >= 0 and squad[i] in duel.get("ids", []) ## those who fight it out, and their men who look on, are left alone
func _sort() -> void:
	super(); if duel.is_empty(): return
	for c: Vector2i in cells: cells[c] = (cells[c] as Array).filter(func(i: int) -> bool: return not apart(i))
func _captains() -> void:
	for w: String in officers:
		var o: Dictionary = officers[w]; var D: Dictionary = S.officers[w]
		if o.state == "in" and not here(w):
			o.i = -1; var foe_: bool = o.own != 0; o.state = "dead" if foe_ and chap != FREE else "hurt"; o.back = tick + int(float(S.rest if chap != FREE else S.free.rest) * 60.0); notes.append({"type": "slain" if foe_ and chap != FREE else "beaten" if foe_ else "wounded", "own": o.own, "who": w}); if not duel.is_empty() and squads[o.id].own >= 0 and w in [duel.m, duel.h]: _part_ways()
		elif o.state == "hurt" and tick >= o.back:
			if chap == FREE and (players[o.own].out or halls_of(o.own, "keep").is_empty()): continue
			var at_ := map.near_open(map.starts[o.own] + Vector2(0, 3.0)); if squads[o.id].dead: var was: Dictionary = o; enlist(w, was.own, at_)
			else: var i := spawn(Kind.GENERAL, false, at_.x, at_.y, o.id, 0); if i >= 0: own[i] = o.own; veil[i] = 0; high[i] = 0.0; squads[o.id].m.push_front(i); _seat(w, i); send(o.id, at_)
			if here(w): hp[officers[w].i] *= 0.6; notes.append({"type": "risen", "own": o.own, "who": w})
		elif o.state == "in" and (o.own == 0 or chap == FREE) and tick % 60 == 0: # wounds close at the tents, and the ranks fill again
			var home_ := at_of(w).distance_to(map.starts[o.own]) < (18.0 if S.chapters[chap].get("bare", false) else 9.0); hp[o.i] = minf(float(D.hp), hp[o.i] + float(D.hp) * (0.03 if home_ else 0.0 if S.chapters[chap].get("bare", false) else 0.003)); var q: Dictionary = squads[o.id]
			if home_ and not setup.has("army") and tick % 240 == 0 and q.m.size() < int(D.n) + 1 and not D.get("calm", false): var p := map.near_open(map.starts[o.own] + Vector2(0, 2.4)); var k := spawn(q.kind, false, p.x, p.y, o.id, q.m.size()); if k >= 0: own[k] = o.own; veil[k] = 0; high[k] = 0.0; hp[k] = life(k); q.m.append(k)
			if o.own != 0 and tick % 720 == 0 and duel.is_empty() and foes_by(w, 1.9 if D.feat.kind != "shot" else 8.0).size() > 3: feat(w)
		elif o.state == "in" and o.own != 0:
			if D.has("flee") and not feats.has("_mortal") and part(w) < float(D.flee): _flees(w)
			elif tick % 720 == 0 and duel.is_empty() and foes_by(w, 1.9).size() > 3: feat(w)
		elif o.state == "gone" and not squads[o.id].dead and (tick > int(o.get("ran", tick)) + 1500 or centre(squads[o.id]).distance_to(Vector2(squads[o.id].gx, squads[o.id].gd)) < 2.0): _vanish(o.id); o.i = -1
func _flees(w: String) -> void:
	var o: Dictionary = officers[w]; o.state = "gone"; o["ran"] = tick; if not duel.is_empty(): _part_ways()
	var D: Dictionary = S.officers[w]; var q: Dictionary = squads[o.id]; q.erase("hunt"); send(o.id, map.near_open(Vector2(D.home[0], D.home[1]))); q["away"] = true; notes.append({"type": "fled", "own": o.own, "who": w})
func _vanish(id: int) -> void: squads[id].dead = true; for i: int in squads[id].m: if alive[i]: alive[i] = 0; used[i] = 0; free.append(i)
func foes_by(w: String, rad: float) -> Array: var c := at_of(w); return range(n).filter(func(i: int) -> bool: return alive[i] and not ally(own[i], officers[w].own) and not apart(i) and Vector2(x[i], d[i]).distance_to(c) < rad)
func may_feat(w: String) -> bool: return here(w) and duel.is_empty() and tick >= officers[w].cool and S.officers[w].has("feat")
func feat(w: String) -> bool: ## what this captain alone can do
	if not may_feat(w): return false
	var F: Dictionary = S.officers[w].feat; var c := at_of(w); var i: int = officers[w].i; officers[w].cool = tick + int(float(F.cool) * 60.0); cries[w] = int(cries.get(w, 0)) + 1; notes.append({"type": "feat", "own": officers[w].own, "who": w, "x": c.x, "d": c.y, "kind": F.kind})
	match String(F.kind):
		"sweep":
			_state(i, St.ATTACK); fired[i] = 1; _wide = true; for o: int in foes_by(w, float(F.r)): hurt(o, float(F.dmg), c.x, c.y, Kind.GENERAL, 0.9)
			_wide = false
		"shot": # one arrow, and it finds the captain if there is one in reach
			var t := -1; var bv := 1e9
			for o: int in foes_by(w, float(F.r)): var v := Vector2(x[o], d[o]).distance_to(c) - (100.0 if kind[o] == Kind.GENERAL else 0.0); if v < bv: bv = v; t = o
			if t >= 0: _loose(c, t, float(F.dmg), 2); _face(i, t, 60.0)
			else: officers[w].cool = tick + 60; return false
		"roar": for o: int in foes_by(w, float(F.r)): if kind[o] != Kind.GENERAL: daze[o] = [tick + int(float(F.secs) * 60.0), gen[o]]
		"rally":
			for o in n: if alive[o] and ally(own[o], officers[w].own) and Vector2(x[o], d[o]).distance_to(c) < float(F.r): hp[o] = minf(life(o), hp[o] + life(o) * float(F.heal))
			for q: Dictionary in squads: if not q.dead and ally(q.own, officers[w].own) and centre(q).distance_to(c) < float(F.r): q["zeal"] = tick + int(float(F.secs) * 60.0)
	return true
func _soldier(i: int, q: Dictionary, k: int) -> void:
	if not duel.is_empty() and q.has("ring"): _look_on(i, q, k); return
	if not duel.is_empty() and kind[i] != Kind.GENERAL and _give_room(i): return
	if daze.has(i):
		if daze[i][0] > tick and daze[i][1] == gen[i]: _tend(i); if st[i] == St.MOVE or st[i] == St.ATTACK: _state(i, St.IDLE)
		if daze[i][0] > tick and daze[i][1] == gen[i]: return
		daze.erase(i)
	super(i, q, k)
# ---------------------------------------------------------------- man against man (PG-REQ-373)
const MEET := 1.15; const RUN_UP := 3.6; const LANE := 0.46; const CHOOSE := 108; const LAND := 54; const BOUT := 204 ## how far apart they stand; ticks to choose in, until the blow lands, and from one bout to the next
func rival_of(w: String) -> String: ## whom this captain could call out now
	if not here(w) or not duel.is_empty(): return ""
	var best := ""; var bv := float(S.duel.call)
	if calm(w): return ""
	for v: String in officers: if here(v) and not calm(v) and officers[v].state == "in" and not ally(officers[v].own, officers[w].own) and not squads[officers[v].id].get("on", false): var l := at_of(v).distance_to(at_of(w)); if l < bv: bv = l; best = v
	return best
func call_out(w: String, v := "") -> bool:
	if v == "": v = rival_of(w)
	if v == "" or not duel.is_empty(): return false
	var c := map.near_open((at_of(w) + at_of(v)) * 0.5); duel = {"m": w, "h": v, "help": [], "ids": [], "x": c.x, "d": c.y, "n": 0, "t": -1, "meet": 0, "pick": -1, "his": 0, "tell": 0, "last": -1, "u": (at_of(v) - at_of(w)).normalized()}
	_into(w); _into(v); notes.append({"type": "duel", "own": 0, "m": w, "h": v, "x": c.x, "d": c.y}); return true
func _into(w: String) -> void: var id: int = officers[w].id; var q: Dictionary = squads[id]; duel.ids.append(id); q["ring"] = true; q.road = []; q.aim = -1; for e: String in ["siege", "breach", "slots", "on"]: q.erase(e)
func may_join(w: String) -> bool: return not duel.is_empty() and here(w) and officers[w].own == 0 and w != duel.m and not w in duel.help and at_of(w).distance_to(Vector2(duel.x, duel.d)) < float(S.duel.join)
func join(w: String) -> bool:
	if not may_join(w): return false
	duel.help.append(w); _into(w); notes.append({"type": "joined", "own": 0, "who": w}); if duel.help.size() > 1: feats["_three_" + duel.h] = true
	return true
func choose(k: int) -> void: if not duel.is_empty() and duel.t >= 0 and duel.t < CHOOSE: duel.pick = k ## 0 strike, 1 guard, 2 feint
func leave() -> void: ## he breaks off and takes one blow for it
	if duel.is_empty(): return
	var w: String = duel.m; var v: String = duel.h; _blow(w, float(S.duel.base) * float(S.officers[v].force), v); if not duel.is_empty(): _part_ways()
	if here(w): send(officers[w].id, map.near_open(at_of(w) + (map.starts[0] - at_of(w)).normalized() * 7.0))
func _part_ways() -> void:
	for id: int in duel.ids: squads[id].erase("ring"); var c := centre(squads[id]); if c != Vector2.INF: squads[id].gx = c.x; squads[id].gd = c.y
	duel = {}; quiet = tick + int(float(S.duel.quiet) * 60.0); notes.append({"type": "parted", "own": 0})
func _blow(w: String, v: float, by: String) -> void: _inside = true; hurt(officers[w].i, v / 0.65, x[officers[by].i], d[officers[by].i], Kind.GENERAL, 0.0); _inside = false # the rules give his mail a third of it back
func _spot(w: String) -> Vector2:
	var c := Vector2(duel.x, duel.d); var u: Vector2 = duel.u; var gap := MEET
	if _tilt(): # both in the saddle: they ride at each other, each with the other on his right hand, and turn about for the next
		u *= float(duel.get("way", 1.0)); var far := RUN_UP * 0.5 * (1.0 if int(duel.t) >= CHOOSE else -1.0); if w == duel.m: return c + u * far - u.orthogonal() * LANE
		if w == duel.h: return c - u * far + u.orthogonal() * LANE
		return c + (duel.u as Vector2).orthogonal() * (2.3 if duel.help.find(w) == 0 else -2.3)
	if _rides(duel.m) or _rides(duel.h): gap = 1.9
	if w == duel.m: return c - u * gap * 0.5
	if w == duel.h: return c + u * gap * 0.5
	return c + u * gap * 0.5 + u.rotated(1.15 if duel.help.find(w) == 0 else -1.15) * gap
func _rides(w: String) -> bool: return S.officers[w].get("ride", false)
func _tilt() -> bool: return _rides(duel.m) and _rides(duel.h)
func passing() -> bool: return not duel.is_empty() and _tilt() and int(duel.t) >= CHOOSE ## they are riding at each other at this moment
func _duel() -> void:
	var w: String = duel.m; var v: String = duel.h; if not here(w) or not here(v): _part_ways(); return
	var all_: Array = [w, v] + duel.help; var there := true
	for o: String in all_:
		if not here(o): duel.help.erase(o); continue
		var i: int = officers[o].i; var to := _spot(o); _tend(i); var l := to - Vector2(x[i], d[i])
		if passing() and (o == w or o == v):
			if st[i] == St.ATTACK and st_t[i] >= float(K[Kind.GENERAL].total): _state(i, St.IDLE)
			if l.length() > 0.1: var s := minf(DT * RUN_UP / 1.75, l.length()); x[i] += l.normalized().x * s; d[i] += l.normalized().y * s; _turn(i, atan2(l.x, -l.y))
			if st[i] == St.IDLE and l.length() > 0.1: _state(i, St.MOVE)
		elif l.length() > 0.14 and st[i] != St.ATTACK:
			there = there and (o in duel.help or l.length() < 0.5); var s := minf(DT * 3.0, l.length()); x[i] += l.normalized().x * s; d[i] += l.normalized().y * s; _turn(i, atan2(l.x, -l.y)); if st[i] == St.IDLE: _state(i, St.MOVE)
		else:
			if st[i] == St.MOVE: _state(i, St.IDLE)
			_face(i, officers[v if o != v else w].i, 9.0)
			if st[i] == St.ATTACK and st_t[i] >= float(K[Kind.GENERAL].total): _state(i, St.IDLE)
	duel.meet += 1; if duel.t < 0 and not there and duel.meet < 300: return
	duel.t += 1; var t: int = duel.t
	if t == 0: duel.his = int(rnd() * 2.999); duel.tell = duel.his if rnd() < float(S.officers[v].open) else (int(duel.his) + 1 + int(rnd() * 1.999)) % 3; duel.pick = -1
	elif t == CHOOSE:
		if duel.pick < 0: duel.pick = int(rnd() * 2.999); duel["slow"] = true
		else: duel["slow"] = false
		for o: String in all_: if here(o): var i: int = officers[o].i; _state(i, St.ATTACK); fired[i] = 1
	elif t == CHOOSE + LAND: _meet(w, v)
	if not duel.is_empty() and t >= BOUT: duel.t = -1; duel["way"] = -float(duel.get("way", 1.0))
func _meet(w: String, v: String) -> void: ## a strike goes through a feint, a feint round a guard, a guard throws back a strike
	var a: int = duel.pick; var b: int = duel.his; var k := 0 if a == b else 1 if (a + 2) % 3 == b else 2; var base := float(S.duel.base) * (0.92 + 0.16 * rnd()); duel.n += 1; duel.last = k; var F: Array = S.duel.give
	var give: float = base * float(S.officers[w].force) * float(F[k]); var take: float = base * float(S.officers[v].force) * float(F[[0, 2, 1][k]]) / (1.0 + 0.55 * duel.help.size())
	for o: String in duel.help: if here(o): give += base * float(S.officers[o].force) * (0.55 if k != 2 else 0.25)
	notes.append({"type": "bout", "own": 0, "k": k, "x": duel.x, "d": duel.d, "a": a, "b": b}); _blow(w, take, v); if here(w): _blow(v, give, w)
const ROOM := 4.3 ## the ground that is left to those who fight it out
func _give_room(i: int) -> bool: ## whoever else has strayed into the ring goes out of it before he does anything more
	var l := Vector2(x[i], d[i]) - Vector2(duel.x, duel.d); var far := l.length()
	if far >= ROOM: return false
	var to := Vector2(duel.x, duel.d) + (l / far if far > 0.05 else Vector2(0, -1).rotated(i)) * (ROOM + 0.4)
	if map.shut(to): return false
	_tend(i); if st[i] in [St.ATTACK, St.HIT, St.BLOCK]: _state(i, St.IDLE)
	_step_to(i, squads[squad[i]], to, 0.1); return true
func _look_on(i: int, q: Dictionary, k: int) -> void: ## the men of both make a ring and shout
	if kind[i] == Kind.GENERAL: return
	_tend(i); if st[i] in [St.ATTACK, St.HIT, St.BLOCK]: _state(i, St.IDLE)
	var side: float = -1.0 if q.own == 0 else 1.0; var u: Vector2 = duel.u * side; var to := Vector2(duel.x, duel.d) + u.rotated((k - q.m.size() * 0.5) * 0.26 + 0.55 * (duel.ids.find(squad[i]) - 1) * float(duel.ids.find(squad[i]) > 1)) * (ROOM + 0.5 * (k % 2)); if map.shut(to): to = Vector2(x[i], d[i])
	if _step_to(i, q, to, 0.25): _turn(i, atan2(duel.x - x[i], d[i] - duel.d))
# ---------------------------------------------------------------- the story
## Stratagems (PG-REQ-376). Under his own colours nobody is stopped: until they strike or the time is out, they pass for the other side's men.
var plans := {} ## what has been thought of -> the tick from which it may be used again
func ready(k: String) -> bool: return plans.has(k) and tick >= int(plans[k])
func guise(ids: Array) -> bool:
	if not ready("guise"): return false
	var any := false; for id: int in ids: var q: Dictionary = squads[id]; if not q.dead and q.own == 0 and not q.u in ["hands", "cart"] and not q.kind in [Kind.CATAPULT] and foe_near(0, centre(q), 5.0) < 0: q["guise"] = tick + int(float(S.guise.secs) * 60.0); q.aim = -1; any = true
	if any: plans.guise = tick + int((float(S.guise.secs) + float(S.guise.again)) * 60.0); notes.append({"type": "guise", "own": 0})
	return any
func masked(q: Dictionary) -> bool: return int(q.get("guise", 0)) > tick
func _eye(q: Dictionary, c: Vector2) -> int: return -1 if masked(q) or String(C.units[q.u].get("hero", "")) != "" and calm(C.units[q.u].hero) else super(q, c)
func _lurk(id: int, q: Dictionary, c: Vector2) -> void:
	if q.get("held", false): return
	if not masked(q): super(id, q, c); return
	var o := -1; var fought := false; for i: int in q.m: if alive[i] and (st[i] == St.ATTACK or st[i] == St.HIT): fought = true; o = tgt[i] if tgt[i] >= 0 else o
	if fought or foe_near(0, c, float(S.guise.eye)) >= 0 and q.road.is_empty(): q.erase("guise"); q.seen_at = tick; q.hid = false; q.amb = tick + int(C.lurk.secs); notes.append({"type": "bared", "own": 0, "x": c.x, "d": c.y})
	else: q.hid = true
	for i: int in q.m: veil[i] = int(q.hid)
func step() -> void:
	super(); if out == Out.WIN: _beats() # the last blow ends the time: what it earned is counted in the same step
	if out != Out.RUN: return
	if setup.has("hold") and tick >= int(setup.hold) * 60: out = Out.WIN; return # the city was to be held so long
	if not fleet.is_empty(): Fleet.step(self)
	_captains(); if not duel.is_empty(): _duel()
	elif tick > quiet and tick % 30 == 0: # a proud man calls out whoever comes near
		for w: String in officers: if officers[w].own != 0 and officers[w].state == "in" and S.officers[w].get("proud", false) and duel.is_empty(): var v := rival_of(w); if v != "" and part(v) >= 0.35 and at_of(v).distance_to(at_of(w)) < float(S.duel.proud): call_out(v, w)
	if tick % 90 == 0: _seize(); _hunt(); _rounds()
	if tick % 20 == 0: _wards()
	if tick % 15 == 0: _scorch(); _astray()
	if chase > 0.0 and tick % 30 == 0: _chase()
	if tick % 12 == 0: _beats()
func _seize() -> void: ## those who were sent for the places: one after another, and when all are theirs they hunt like the rest
	for id in squads.size():
		var q: Dictionary = squads[id]; if q.dead or not q.get("seize", false) or q.has("ring") or q.aim >= 0 or not q.road.is_empty(): continue
		var c := centre(q); if c == Vector2.INF: continue
		var o := Posts.wanted(self, q.own, c)
		if o.is_empty(): q.erase("seize"); q["hunt"] = true; continue
		var to := Vector2(o.x, o.d); if c.distance_to(to) > 2.2: send(id, map.near_open(to + (c - to).normalized() * 1.4))
func _hunt() -> void: ## those who were sent out look for the next to fall upon
	for id in squads.size():
		var q: Dictionary = squads[id]; if q.dead or not q.get("hunt", false) or q.has("ring") or q.aim >= 0 or q.has("siege") or not q.road.is_empty(): continue
		var c := centre(q); if c == Vector2.INF: continue
		var best := Vector2.INF; var bv := 1e9; for o: Dictionary in squads: if o.own == 0 and not o.dead: var p := centre(o); var l := p.distance_to(c); if p != Vector2.INF and l < bv: bv = l; best = p
		var near_ := {}; if S.chapters[chap].get("bait", true): for h: Dictionary in halls: if h.own == 0 and h.k != "wall": var l := Vector2(h.x, h.d).distance_to(c) + 4.0; if l < bv: bv = l; near_ = h
		if not near_.is_empty(): storm(id, near_)
		elif best != Vector2.INF: send(id, map.near_open(best))
func _scorch() -> void: ## a tent in burning grass burns with it (PG-REQ-394)
	if fires.is_empty(): return
	for h: Dictionary in halls.duplicate():
		if h.k == "keep" or h.own == 0: continue
		var r_ := float(C.buildings[h.k].half) + 1.3; var o := map.cell(Vector2(h.x, h.d)); var k := ceili(r_); var lit := false
		for j in range(-k, k + 1): for i in range(-k, k + 1): lit = lit or fires.has((o.y + j) * map.size + o.x + i)
		if lit: h["alight"] = tick + 480
		if int(h.get("alight", 0)) > tick: strike_hall(h, h.full * 0.045, 0)
var guide := "" ## who knows the way out
func _astray() -> void: ## among the stones of the eight gates whoever loses his guide is cut by flying sand and rock (PG-REQ-395)
	if guide == "" or not here(guide): return
	for w: String in S.chapters[chap].watch.slice(0, 1): if here(w) and at_of(w).distance_to(at_of(guide)) > 7.0: _inside = true; hurt(officers[w].i, float(S.officers[w].hp) * 0.02, x[officers[w].i], d[officers[w].i], -2, 0.0, true); _inside = false; feats["_cut"] = true
func _rounds() -> void: ## those who go to and fro
	for id in squads.size():
		var q: Dictionary = squads[id]; if q.dead or not q.has("round") or q.has("ring") or q.aim >= 0 or not q.road.is_empty(): continue
		var c := centre(q); if c == Vector2.INF: continue
		send(id, map.near_open(q.round[0])); q.round = [q.round[1], q.round[0]]
func _chase() -> void:
	goal_at = Vector2.INF; for q: Dictionary in squads:
		if q.dead or q.own == 0: continue
		var c := centre(q); if c != Vector2.INF and c.y < chase and (goal_at == Vector2.INF or c.distance_to(map.starts[0]) < goal_at.distance_to(map.starts[0])): goal_at = c
func _wards() -> void: ## whoever is led to safety keeps close behind him who leads
	for id in squads.size():
		var q: Dictionary = squads[id]; if q.dead or not q.has("ward") or not here(q.ward) or q.has("ring"): continue
		var c := centre(q); var to := at_of(q.ward); var l := c.distance_to(to); if c != Vector2.INF and l > 2.2 and duel.is_empty(): send(id, map.near_open(to + (c - to) / l * 1.3))
func left_of(tag: String) -> int: return halls.filter(func(h: Dictionary) -> bool: return h.get("tag", "") == tag).size()
func clock_left(k: String) -> float: return maxf(0.0, (int(clocks[k]) - tick) * DT) if clocks.has(k) else 0.0
func _came(w: Dictionary) -> bool:
	for k: String in w:
		var v: Variant = w[k]
		match k:
			"on": if not done.has(v) or (tick - int(done[v])) * DT < float(w.get("after", 0.0)): return false
			"after": if not w.has("on") and clock() < float(v): return false
			"hurt": if not officers.has(v) or not officers[v].state in ["hurt", "dead"]: return false
			"arrows": if Fleet.arrows(self) < int(v): return false
			"not": if done.has(v): return false
			"places": if posts.is_empty(): return false # a battle written down before there were any
			"post": if not posts.any(func(o: Dictionary) -> bool: return o.k == v and o.own >= 0 and ally(o.own, 0)): return false
			"home": if Fleet.afloat(self, v[0]).is_empty() or Fleet.afloat(self, v[0]).any(func(b: Dictionary) -> bool: return b.d > float(v[1])): return false
			"count": if Fleet.afloat(self, v[0]).size() < int(v[1]): return false
			"clear": if squads.any(func(q: Dictionary) -> bool: return not q.dead and q.own == 1 and centre(q).y < float(v)): return false
			"whole": if part(v) < 0.999: return false
			"fewer": if Fleet.afloat(self, v[0]).size() >= int(v[1]): return false
			"burning": if Fleet.afloat(self, "war").any(func(b: Dictionary) -> bool: return b.lit < 0.0): return false
			"cold": if Fleet.afloat(self, "war").any(func(b: Dictionary) -> bool: return b.lit >= 0.0) != (not v): return false
			"ran_out": if not clocks.has(v) or clock_left(v) > 0.0: return false
			"cried": if int(cries.get(v[0], 0)) < int(v[1]): return false
			"slain": if not officers.has(v) or officers[v].state != "dead": return false
			"fled": if not officers.has(v) or officers[v].state != "gone": return false
			"fell": if left_of(v) > 0: return false
			"broken": if left_of(v[0]) > int(v[1]): return false
			"clock": if clock_left(v) <= 0.0: return false
			"guised": if not squads.any(func(q: Dictionary) -> bool: return not q.dead and q.own == 0 and masked(q) and centre(q).distance_to(Vector2(v[0], v[1])) < float(v[2])): return false
			"flag": if not feats.has(v): return false
			"before": if clock() > float(v): return false
			"held_by": if squads.any(func(q: Dictionary) -> bool: return not q.dead and q.own == 1 and centre(q).distance_to(Vector2(v[0], v[1])) < float(v[2])) or not squads.any(func(q: Dictionary) -> bool: return not q.dead and q.own == 0 and centre(q).distance_to(Vector2(v[0], v[1])) < float(v[2])): return false
			"strayed": if not squads_of(0).any(func(id: int) -> bool: return centre(squads[id]).distance_to(Vector2(v[0], v[1])) > float(v[2])): return false
			"near": if not here(v[0]) or at_of(v[0]).distance_to(Vector2(v[1], v[2])) > float(v[3]): return false
	return true
func _beats() -> void:
	for b: Dictionary in S.chapters[chap].beats:
		if done.has(b.id) or not _came(b.when): continue
		done[b.id] = tick; for a: Array in b.do: _do(a)
func _do(a: Array) -> void:
	match String(a[0]):
		"say": notes.append({"type": "say", "own": 0, "who": a[1], "t": a[2]})
		"chase": chase = float(a[1])
		"goal": chase = 0.0; goal = a[1]; goal_at = Vector2(a[2], a[3]) if a.size() > 3 else Vector2.INF; notes.append({"type": "goal", "own": 0})
		"men": _men_at(a.slice(1))
		"clock": clocks[a[1]] = tick + int(float(a[2]) * 60.0)
		"stop": clocks.erase(a[1])
		"plan": plans[a[1]] = tick; notes.append({"type": "plan", "own": 0, "k": a[1]})
		"gift": _gift(0, a[1], float(a[2]))
		"weaken": for h: Dictionary in halls: if h.get("tag", "") == a[1]: h.hp = minf(h.hp, h.full * float(a[2]))
		"feat": feats[a[1]] = true; notes.append({"type": "earned", "own": 0, "id": a[1]})
		"give": for i in 3: players[0].stock[i] += float(a[1][i])
		"go": if here(a[1]): send(officers[a[1]].id, map.near_open(Vector2(a[2], a[3])))
		"hunt": if here(a[1]): squads[officers[a[1]].id]["hunt"] = true
		"open": for h: Dictionary in halls.duplicate(): if h.get("tag", "") == a[1]: _fell(h, -1)
		"boat": Fleet.launch(self, int(a[1]), a[2], float(a[3]), float(a[4]), float(a[5]) if a.size() > 5 else INF, float(a[6]) if a.size() > 6 else INF)
		"unflag": feats.erase(a[1])
		"ferry": _ferry(Vector2(a[1], a[2]))
		"ashore": for b: Dictionary in fleet: if b.k == a[1]: b.gone = true
		"weary": for q: Dictionary in squads: if not q.dead and q.own == 1 and not q.has("fresh"): q["tired"] = tick + int(float(a[1]) * 60.0)
		"loose": for q: Dictionary in squads: if not q.dead and q.own == 1: q.erase("stay")
		"sweep": for id in squads.size(): if squads[id].own == 1 and not squads[id].dead and not squads.any(func(q: Dictionary) -> bool: return not q.dead and q.own == 0 and centre(q).distance_to(centre(squads[id])) < 15.0): _vanish(id)
		"win": out = Out.WIN
		"lose": out = Out.LOSE
		"follow": if here(a[1]): var q: Dictionary = squads[officers[a[1]].id]; q["ward"] = a[2]; q.erase("held"); veil[officers[a[1]].i] = 0
		"stay": if here(a[1]): send(officers[a[1]].id, map.near_open(Vector2(a[2], a[3]))); squads[officers[a[1]].id].erase("ward"); squads[officers[a[1]].id]["stay"] = true
		"free": if here(a[1]): squads[officers[a[1]].id].erase("stay")
		"heal": if here(a[1]): var i: int = officers[a[1]].i; hp[i] = minf(float(S.officers[a[1]].hp), hp[i] + float(S.officers[a[1]].hp) * float(a[2]))
		"hall": _stand(1, a.slice(1))
		"part": if here(a[1]): _vanish(officers[a[1]].id); officers[a[1]].state = "gone"; officers[a[1]].i = -1
		"flag": feats[a[1]] = true
		"guide": guide = a[1]
		"look": notes.append({"type": "look", "own": 0, "x": float(a[1]), "d": float(a[2])})
		"scatter": for id in squads.size(): if squads[id].own == 1 and not squads[id].dead and led(id) == "" and centre(squads[id]).distance_to(at_of(a[1])) < float(a[2]): squads[id].erase("hunt"); squads[id].erase("on"); send(id, map.near_open(at_of(a[1]) + (centre(squads[id]) - at_of(a[1])).normalized() * (float(a[2]) + 10.0)))
		"retire": for id in squads.size(): if squads[id].own == 1 and not squads[id].dead and (squads[id].get("hunt", false) or squads[id].get("seize", false)): squads[id].erase("hunt"); squads[id].erase("seize"); squads[id].erase("siege"); send(id, map.near_open(Vector2(a[1], a[2])))
## What is worn on the breast at the end: one for each thing done well.
func _ferry(to: Vector2) -> void: ## ours are set down on the other shore, and have their tents there from now on
	base = to; map.starts[0] = to; var k := 0
	for id: int in squads_of(0):
		var p := map.near_open(to + Vector2((k % 4) * 3.0 - 4.5, 2.4 * (k / 4))); k += 1; var q: Dictionary = squads[id]; q.road = []; q.aim = -1; q.gx = p.x; q.gd = p.y; for e: String in ["siege", "breach", "slots", "on"]: q.erase(e)
		for j in q.m.size(): var i: int = q.m[j]; var s := map.near_open(p + Vector2((j % 4) * 0.6 - 0.9, -0.6 * (j / 4))); x[i] = s.x; d[i] = s.y; px[i] = s.x; pd[i] = s.y; tgt[i] = -1; if alive[i]: _state(i, St.IDLE)
func medals() -> int: return (S.chapters[chap].feats as Array).filter(func(f: String) -> bool: return feats.has(f)).size()
