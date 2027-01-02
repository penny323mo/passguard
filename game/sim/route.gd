class_name Route extends RefCounted
## The whole march (PG-REQ-410 to 412, DEC-034, docs/specs/MARCH.md): which stops lie ahead, what the army is, what it carries. Plain data that can be written down; every stop is a battle of sim/march.gd.
static func _roll(st: Dictionary) -> float: st.rng = (int(st.rng) * 48271) % 0x7fffffff; return float(st.rng) / 0x7fffffff
static func _pick(st: Dictionary, from: Array, n: int) -> Array: ## n of them, each once
	var l := from.duplicate(); var o := []; while o.size() < n and not l.is_empty(): o.append(l.pop_at(int(_roll(st) * l.size()) % l.size()))
	return o
static func begin(D: Dictionary, lord: String, tier: int, seed_: int) -> Dictionary:
	var R: Dictionary = D.route; var st := {"lord": lord, "tier": tier, "rng": seed_ % 0x7ffffffe + 1, "row": 0, "phase": "road", "relics": [], "offers": [], "road": [], "way": [], "news": {}, "kills": 0}
	st["army"] = [{"u": "o_" + lord, "n": 99, "xp": 0, "hp": 1.0}] + (R.men[lord] as Array).map(func(u: String) -> Dictionary: return {"u": u, "n": 99, "xp": 0})
	var all_: Array = D.stops.keys().filter(func(k: String) -> bool: return D.stops[k].task != "last"); var old := []; var ends: Array = D.stops.keys().filter(func(k: String) -> bool: return D.stops[k].task == "last")
	for row in int(R.rows):
		if row == int(R.rows) - 1: st.road.append([{"id": _pick(st, ends, 1)[0], "pay": "glory", "elite": false}]); break
		var n := 3 if row in [2, 5] else 2; var fresh := all_.filter(func(k: String) -> bool: return not D.stops[k].task in old); var l := []; var tasks := []
		for k: String in _pick(st, fresh, fresh.size()): if l.size() < n and not D.stops[k].task in tasks: l.append(k); tasks.append(D.stops[k].task)
		var pay := _pick(st, ["men", "squad", "relic"], n); st.road.append(range(l.size()).map(func(i: int) -> Dictionary: return {"id": l[i], "pay": pay[i], "elite": false})); old = tasks
		if row >= 2 and _roll(st) < 0.6: st.road[-1][int(_roll(st) * l.size()) % l.size()].elite = true
	return st
static func equip(D: Dictionary, st: Dictionary, gear: Array, purse: int) -> int: ## what is bought before they set out (PG-REQ-415); gives back what it cost
	var paid := 0
	for k: String in gear:
		var G: Dictionary = D.route.gear[k]; if paid + int(G.cost) > purse: continue
		paid += int(G.cost); if G.has("squad"): st.army.append({"u": G.squad, "n": 99, "xp": 0})
		if G.has("relic") and not G.relic in st.relics: st.relics.append(G.relic)
		if G.has("xp"): for a: Dictionary in st.army: a.xp += int(G.xp)
	return paid
static func full(D: Dictionary, conf: Dictionary, officers: Dictionary, u: String) -> int: ## how many a squad has when nobody is missing
	if not u.begins_with("o_"): return int(conf.units[u].n)
	var w := u.substr(2); return int(D.lords[w].get("n", officers[w].n)) + 1
static func hard(D: Dictionary, st: Dictionary, node: Dictionary) -> float: var h: Array = D.route.hard; return float(h[0]) + float(h[1]) * int(st.row) + float(h[2]) * (int(st.tier) - 1) + (float(D.route.elite) if node.elite else 0.0) + (float(D.route.last) if D.stops[node.id].task == "last" else 0.0) # the last host is large already
static func _fill(a: Dictionary, by: int, tops: Callable) -> void: a.n = mini(int(tops.call(a.u)), int(a.n) + by)
static func settle(D: Dictionary, st: Dictionary, army: Array, won: bool, col: int, tops: Callable, kills := 0) -> void: ## a battle is over; written down at once
	var node: Dictionary = st.road[int(st.row)][col]; st.kills += kills; st.news = {"lost": 0, "gone": [], "up": [], "new": []}
	for a: Dictionary in st.army: st.news.lost += int(a.n)
	for a: Dictionary in army:
		if not a.get("new", false): st.news.lost -= int(a.n)
		for k: String in ["up", "new"]: if a.get(k, false): st.news[k].append(a.u)
	if not won: st.phase = "lose"; return
	var had: Array = st.army.map(func(a: Dictionary) -> String: return a.u); for a: Dictionary in army: if a.u in had: had.erase(a.u)
	var saved := ""; var keep := 0; for r: String in st.relics: keep = maxi(keep, int(D.relics[r].get("save", 0)))
	var fell := had.filter(func(u: String) -> bool: return not u.begins_with("o_")); if keep > 0 and not fell.is_empty(): saved = fell[0]; had.erase(saved); st.news["saved"] = saved
	st.news.gone = had; st.army = []
	for a: Dictionary in army:
		var b := {"u": a.u, "n": int(a.n), "xp": int(a.xp)}; st.army.append(b); if a.has("hp"): b["hp"] = float(a.hp)
	if saved != "": st.army.append({"u": saved, "n": keep, "xp": 0}); st.news.lost -= keep
	while st.army.size() > int(D.route.most): st.army.pop_back()
	st.way.append(col); st.row += 1; if node.pay == "glory": st.phase = "win"; return
	var back := int(D.route.back) + (1 if node.elite else 0); for r: String in st.relics: back += int(D.relics[r].get("back", 0))
	for a: Dictionary in st.army:
		_fill(a, back, tops); if a.has("hp"): a.hp = minf(1.0, float(a.hp) + 0.25)
		for r: String in st.relics:
			a.xp += int(D.relics[r].get("xp", 0)) + (int(D.relics[r].get("elite", 0)) if node.elite else 0)
			if a.has("hp"): a.hp = minf(1.0, float(a.hp) + float(D.relics[r].get("heal", 0.0)))
	st.phase = "spoils"; st.offers = offers(D, st, node)
static func offers(D: Dictionary, st: Dictionary, node: Dictionary) -> Array:
	var R: Dictionary = D.route; var pay: String = node.pay; if pay == "squad" and st.army.size() >= int(R.most): pay = "men"
	if pay == "relic":
		var l := _pick(st, D.relics.keys().filter(func(k: String) -> bool: return not k in st.relics), 3).map(func(k: String) -> Array: return ["relic", k]); if l.size() == 3: return l
	if pay == "squad":
		var best: Array = _pick(st, R.best, 1) if int(st.row) >= int(R.best_from) or node.elite else []; return (best + _pick(st, R.arms, 3 - best.size())).map(func(u: String) -> Array: return ["squad", u])
	return [["men", "all"], ["men", "fill"], ["men", "drill"]]
static func take(D: Dictionary, st: Dictionary, k: int, tops: Callable) -> void:
	if st.phase != "spoils" or k < 0 or k >= st.offers.size(): return
	var o: Array = st.offers[k]
	match String(o[0]):
		"relic": st.relics.append(o[1])
		"squad": st.army.append({"u": o[1], "n": tops.call(o[1]), "xp": st.relics.reduce(func(a: int, r: String) -> int: return a + int(D.relics[r].get("join", 0)), 0)})
		"men":
			if o[1] == "all": for a: Dictionary in st.army: _fill(a, 2, tops)
			if o[1] == "drill": for a: Dictionary in st.army: a.xp += 1
			if o[1] == "fill":
				var l: Array = st.army.duplicate(); l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.n) / tops.call(a.u) < float(b.n) / tops.call(b.u)); for a: Dictionary in l.slice(0, 2): a.n = tops.call(a.u)
	st.offers = []; st.phase = "road"
static func open(D: Dictionary, lord: String, best: Dictionary) -> bool: return int(best.get("rows", 0)) >= int(D.route.need[lord]) ## how far one must have come before this captain follows
