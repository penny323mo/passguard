class_name Grand extends RefCounted
## The grand map (PG-REQ-399 to 401, docs/specs/GRAND-MAP.md): sixteen cities, four lords, one march a season. What stands here is plain data that can be written down; each battle is a free camp on that city's own ground.
static func data() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://data/grand.json"))
static func begin(D: Dictionary, me: String, seed_: int) -> Dictionary:
	var own := {}; for c: String in D.cities: own[c] = D.cities[c].of
	var seat := {}; for p: String in D.powers: seat[p] = D.powers[p].seat
	return {"me": me, "season": 1, "own": own, "seat": seat, "threat": {}, "last": 0, "rng": seed_ % 0x7fffffff + 1, "news": [], "wins": 0}
static func beside(D: Dictionary, c: String) -> Array: return D.roads.filter(func(r: Array) -> bool: return c in r).map(func(r: Array) -> String: return r[1] if r[0] == c else r[0])
static func held(st: Dictionary, p: String) -> Array: return st.own.keys().filter(func(c: String) -> bool: return st.own[c] == p)
static func may_march(D: Dictionary, st: Dictionary, c: String) -> bool: return st.threat.is_empty() and st.own[c] != st.me and beside(D, c).any(func(o: String) -> bool: return st.own[o] == st.me)
static func end(st: Dictionary) -> String: return "lose" if held(st, st.me).is_empty() else "win" if st.seat.size() == 1 else ""
static func _roll(st: Dictionary) -> float: st.rng = (int(st.rng) * 48271) % 0x7fffffff; return float(st.rng) / 0x7fffffff
## How strong those are who hold this city: 0 gentle, 1 even, 2 hard. It grows with what we hold ourselves.
static func level(D: Dictionary, st: Dictionary, c: String) -> int:
	var n := held(st, st.me).size(); var v := (0 if n < 8 else 1) if st.own[c] == "" else maxi(1 if n >= 5 else 0, (2 if n >= 8 else 1) if st.seat.get(st.own[c], "") == c else 0)
	return maxi(0, v - worn(st, c))
static func worn(st: Dictionary, c: String) -> int: return int(st.get("worn", {}).get(c, 0)) ## how often we have bled them there in vain
static func people(D: Dictionary, st: Dictionary, c: String) -> String: return st.own[c] if st.own[c] != "" else ["iron", "wolf", "jiang", "ember"][int(D.cities[c].seed) % 4] ## a city without a lord lives in the way of its neighbours
static func levy(st: Dictionary) -> Array: return range(clampi((held(st, st.me).size() - 3) / 2, 0, 4)).map(func(k: int) -> String: return ["spear", "bow"][k % 2]) ## two more cities, one more squad that marches with us from the first day
static func last(st: Dictionary, c: String) -> bool: return st.threat.is_empty() and st.seat.size() == 2 and st.own[c] != st.me and st.seat.get(st.own[c], "") == c ## the seat of the last rival: everybody comes to it
static func battle(D: Dictionary, st: Dictionary, c: String) -> Dictionary: ## the free camp that decides this city
	var G: Dictionary = D.cities[c]; var add := [0, 0, 0]; for o: String in held(st, st.me): for k in 3: add[k] += int(D.rules.goods[D.cities[o].goods][k])
	var us := {"faction": st.me, "team": 0, "level": -1, "add": add}; var guard: bool = st.threat.get("city", "") == c; var foe := {"team": 1, "faction": st.threat.by if guard else people(D, st, c), "level": mini(2, 1 + int(held(st, st.me).size() >= 7)) if guard else level(D, st, c)}
	us["men"] = levy(st); for n in stored(st, "draft"): us["men"] += D.rules.plans.draft
	for n in stored(st, "farm"): for k in 3: add[k] += int(D.rules.plans.farm[k])
	if guard: us["men"] += D.rules.men; us["towers"] = 2 + (int(D.rules.plans.towers) if walled(st, c) else 0); foe["men"] = D.rules.men + ["spear"]; foe["add"] = [200, 100, 60]
	elif st.own[c] == "": foe["bare"] = true
	elif st.seat[st.own[c]] == c: foe["men"] = D.rules.men; foe["towers"] = 2; foe["add"] = [200, 150, 80]
	if not guard and dug(st, c): foe["towers"] = int(foe.get("towers", 0)) + 2; foe["men"] = foe.get("men", []) + ["shield"]; foe["extra"] = 1
	var s := {"saga": Saga.FREE, "size": G.size, "seed": int(G.seed), "lie": G.lie, "players": [us, {"faction": st.me, "team": 0, "level": 2, "men": D.rules.men}, foe, {"faction": foe.faction, "team": 1, "level": 0}] if last(st, c) else [us, foe], "grand": c, "posts": true, "give": D.rules.give[G.goods], "lit": 0 if guard else -1 if st.own[c] == "" else 2 if last(st, c) else 1}; if guard: s["hold"] = int(D.rules.hold)
	return s
static func _take(D: Dictionary, st: Dictionary, c: String, p: String) -> void:
	var old: String = st.own[c]; st.own[c] = p; if st.has("worn"): st.worn.erase(c)
	if st.has("forts"): st.forts.erase(c)
	if st.has("dug"): st.dug.erase(c)
	st.news = st.news.filter(func(e: Array) -> bool: return e[0] != "took" or e[2] != c); st.news.append(["took", p, c]); if st.seat.get(old, "") != c: return
	var left := held(st, old); if old == st.me and not left.is_empty(): st.seat[old] = left[0]; return
	st.seat.erase(old); st.news.append(["fell", old, c])
	for o: String in left:
		st.own[o] = ""
		if st.has("dug"): st.dug.erase(o) # nobody is left to man it
static func settle(D: Dictionary, st: Dictionary, c: String, won: bool) -> void: ## a battle of ours is over
	var guard: bool = st.threat.get("city", "") == c; st.news = []; st.wins += int(won); st.erase("ready")
	if not guard and st.has("truce"): st.truce.erase(st.own[c]) # whoever strikes first has broken it
	if guard:
		var by: String = st.threat.by; st.threat = {}
		if won: st.news.append(["kept", st.me, c])
		else: _take(D, st, c, by)
	else:
		if won: _take(D, st, c, st.me)
		else:
			st.news.append(["back", st.me, c]); if not st.has("worn"): st["worn"] = {}
			st.worn[c] = worn(st, c) + 1
		season(D, st)
## What a season can be spent on instead of a war (PG-REQ-434). farm and draft are for the next battle, whoever begins it; the others are for one city or one lord.
static func stored(st: Dictionary, what: String) -> int: return int(st.get("ready", {}).get(what, 0))
static func truce(st: Dictionary, p: String) -> int: return maxi(0, int(st.get("truce", {}).get(p, 0)) - int(st.season)) ## how many seasons he still keeps the peace
static func walled(st: Dictionary, c: String) -> bool: return c in st.get("forts", [])
static func may_plan(D: Dictionary, st: Dictionary, what: String, c := "") -> bool:
	if not st.threat.is_empty() or end(st) != "": return false
	match what:
		"farm", "draft": return stored(st, what) < int(D.rules.plans.most)
		"wall": return st.own.get(c, "") == st.me and not walled(st, c)
		"sow": return may_march(D, st, c) and st.own[c] != "" and (level(D, st, c) > 0 or dug(st, c))
		"peace": return st.seat.has(st.own.get(c, "")) and st.own[c] != st.me and truce(st, st.own[c]) == 0 and st.seat.size() > 2 and st.seat.keys().all(func(p: String) -> bool: return truce(st, p) == 0)
	return false
static func plan(D: Dictionary, st: Dictionary, what: String, c := "") -> bool:
	if not may_plan(D, st, what, c): return false
	match what:
		"farm", "draft":
			if not st.has("ready"): st["ready"] = {}
			st.ready[what] = stored(st, what) + 1
		"wall":
			if not st.has("forts"): st["forts"] = []
			st.forts.append(c)
		"sow":
			if not st.has("worn"): st["worn"] = {}
			st.worn[c] = worn(st, c) + 1; if st.has("dug"): st.dug.erase(c)
		"peace":
			if not st.has("truce"): st["truce"] = {}
			st.truce[st.own[c]] = int(st.season) + 1 + int(D.rules.plans.truce)
	st.news = [["did_" + what, st.own.get(c, ""), c]]; season(D, st); return true
static func rest(D: Dictionary, st: Dictionary) -> void: if st.threat.is_empty(): st.news = []; season(D, st)
static func dug(st: Dictionary, c: String) -> bool: return c in st.get("dug", [])
static func _dig(D: Dictionary, st: Dictionary, p: String) -> void: ## a lord who keeps quiet strengthens one city on our border, one at a time (PG-REQ-435)
	if int(st.season) < int(D.rules.threat_from) or truce(st, p) > 0 or held(st, p).any(func(c: String) -> bool: return dug(st, c)): return
	var l := held(st, p).filter(func(c: String) -> bool: return beside(D, c).any(func(o: String) -> bool: return st.own[o] == st.me)); if l.is_empty(): return
	var c: String = l[int(_roll(st) * l.size()) % l.size()]; if not st.has("dug"): st["dug"] = []
	st.dug.append(c); st.news.append(["dug", p, c])
static func season(D: Dictionary, st: Dictionary) -> void: ## the others move: each may fall upon one city beside its own
	st.season += 1
	for p: String in st.seat.keys():
		if p == st.me or not st.seat.has(p): continue
		if _roll(st) > float(D.rules.bold): _dig(D, st, p); continue
		var l := []; for c: String in held(st, p): for o: String in beside(D, c): if st.own[o] != p and not o in l: l.append(o)
		if l.is_empty(): continue
		var t: String = l[int(_roll(st) * l.size()) % l.size()]; var his: String = st.own[t]
		if his == st.me:
			if truce(st, p) == 0 and st.threat.is_empty() and int(st.season) >= int(D.rules.threat_from) and int(st.season) - int(st.last) >= int(D.rules.threat_gap): st.threat = {"city": t, "by": p}; st.last = st.season
			continue
		var odds := 0.55 if his == "" else 0.34 + 0.05 * (held(st, p).size() - held(st, his).size()) - (0.16 if st.seat[his] == t else 0.0)
		if _roll(st) < odds: _take(D, st, t, p)
