class_name RealmBrain extends RefCounted
## The computer's side of Realm. It gives the same orders at the same prices as a person and sees only what stands on the field.
var s := 1; var who := "boom"; var next := 1.0; var attack := false; var seen := 0.0; var broken := 0.0 ## how long there has been no hope left
const PLAN := {"rush": ["tower", "drill"], "boom": ["market", "foundry"], "wall": ["tower", "foundry"]} ## the landmarks it goes for
const CRAFT := {"rush": [0, 0, 0], "boom": [0, 1, 0], "wall": [1, 1, 1]} ## and which of two betterments at the forge
## 0: a first war. It thinks slowly, gathers less (LAZY), rises and attacks late and hardly looks at what it faces. 1: an equal, with nothing given to it that the player has not.
var level := 1; var again := 0.0 ## when the army may next be sent
const LAZY := 0.65; const PACE := [2.6, 1.0]; const LATE := [80.0, 0.0]; const RISE := [70.0, 0.0]; const EYE := [0.12, 0.45]
func _init(side_ := 1, who_ := "boom", level_ := 1) -> void: s = side_; who = who_; level = level_
func _open(P: Dictionary) -> float: return float(P.open) + LATE[level]
func step(r: Realm) -> void:
	if r.clock() < next: return
	next = r.clock() + PACE[level]; var P: Dictionary = r.R.foes[who]; var S: Dictionary = r.side[s]
	broken = broken + PACE[level] if r.side[s].shut and might(r, s) < might(r, 1 - s) * 0.15 else 0.0
	if broken >= 20.0: r._end(1 - s, "yield"); return # shut in with next to nothing left: the gates are opened (PG-REQ-202)
	_hands(r); _news(r); var saving := false
	if S.stock[2] > 320.0: var low := 0 if S.stock[0] <= S.stock[1] + 40.0 else 1; if S.stock[low] < 200.0: r.trade(s, low)
	if S.age < 3 and S.rise.is_empty() and r.clock() > float(P.age[S.age - 1]) + RISE[level]:
		saving = r.rise(s, PLAN[who][S.age - 1]) != "" and not _pressed(r)
	elif S.age == 3 and level > 0 and S.rise.is_empty() and not _pressed(r) and not r.ladder(s).is_empty() and r.clock() > float(r.R.forge.his[0]) + float(r.R.forge.his[1]) * r.crafts(s).size(): # late, and only with what is left over
		var due := r.toll(s); if range(3).all(func(i: int) -> bool: return S.stock[i] >= float(due[i]) + 90.0): r.rise(s, r.ladder(s).marks[CRAFT[who][r.crafts(s).size()]])
	var men := r.count(s, Sim.Kind.PEASANT) + r.waiting(s, "peasant")
	if men < int(P.peasant[S.age - 1]) and r.waiting(s, "peasant") == 0 and (men < 2 or not _pressed(r)): r.train(s, "peasant")
	if S.line.army.size() < 1 + level and r.count(s) + r.waiting(s) - men < few: _buy(r, P, saving)
	if S.age > 1 and S.stock[1] >= float(r.R.site.fort.wood) + (20.0 if who == "wall" else 110.0): for i in r.sites.size(): if r.why_not_fort(s, i) == "": r.fort(s, i); break
	_flank(r); _hire(r); _spare(r); _foil(r); _ward(r); _reive(r); _ride(r); _stake(r); _cast(r); _march(r, P); if level > 0 and s == 1 and not r.boats.is_empty(): _convoy(r)
## A clever commander does not throw away men who have learned their trade: one hurt squad of veterans at a time walks home to be made whole (PG-REQ-333).
var nursed := -1
## He hears of our orders too: from the second on, one squad of his is sent to stand on the ring we are told to take (PG-REQ-339). It pays more to take it from him.
## His stores are being carried off (PG-REQ-343): the nearest squad, two if there are many thieves, turns back from wherever it is. A raid in his rear draws men from the front.
var wards := []; var ward_at := -1; var ward_t := 0.0
func _ward(r: Realm) -> void:
	if level < 1 or not r.proven() or String(r.war).left(1) in (r.R.loot.lax as Array): return # not in the first two chapters
	if ward_at >= 0:
		var z: Dictionary = r.nodes[ward_at]; var p := Vector2(z.x, z.d); wards = wards.filter(func(id: int) -> bool: return not r.squads[id].dead)
		if wards.is_empty() or _near(r, p, 4.0, 1 - s) == 0 or r.clock() - ward_t > 45.0:
			for id: int in wards: r.squads[id].erase("sent")
			wards = []; ward_at = -1; ward_t = r.clock() + 45.0
		return
	if r.clock() < ward_t: return
	for i in r.nodes.size():
		var z: Dictionary = r.nodes[i]; if z.side != s or z.get("rob", -1) != 1 - s: continue
		var p := Vector2(z.x, z.d); var l := []
		for id in r.squads.size():
			var q: Dictionary = r.squads[id]; if q.dead or q.side != s or q.has("sent") or q.has("stay") or q.kind in [Sim.Kind.PEASANT, Sim.Kind.CATAPULT, Sim.Kind.GENERAL]: continue
			l.append(id)
		if l.is_empty(): return
		l.sort_custom(func(a: int, b: int) -> bool: return r.centre(a).distance_to(p) < r.centre(b).distance_to(p)); wards = l.slice(0, 2 if _near(r, p, 4.0, 1 - s) > 4 else 1); ward_at = i; ward_t = r.clock()
		for id: int in wards: r.squads[id]["sent"] = true; r.send(id, p + (p - r.keep_at(s)).normalized() * 0.6)
		r.notes.append({"type": "ward", "side": s, "x": z.x, "d": z.d, "what": Realm.kind_name(r.squads[wards[0]].kind)}); return
## Where the war is won by plunder (PG-REQ-344) one squad, horsemen for choice, is always out among the other side's fields, at the one least guarded.
var reiver := -1; var reive_t := 75.0
func _reive(r: Realm) -> void:
	if r.goal.type != "plunder": return
	if reiver >= 0:
		if r.squads[reiver].dead or _pressed(r): r.squads[reiver].erase("sent"); reiver = -1; reive_t = r.clock() + (26.0 if level > 0 else 45.0)
		return
	if r.clock() < reive_t or _pressed(r): return
	var to := Vector2.INF; var bv := 1e9
	for z: Dictionary in r.nodes:
		if z.side == s or z.left <= 0.0: continue
		var p := Vector2(z.x, z.d); var v := _near(r, p, 5.0, 1 - s) * 3.0 - p.distance_to(r.keep_at(1 - s)); if v < bv: bv = v; to = p
	var best := -1
	for id in r.squads.size():
		var q: Dictionary = r.squads[id]; if q.dead or q.side != s or q.has("sent") or q.has("stay") or not q.kind in [Sim.Kind.LANCER, Sim.Kind.LIGHT, Sim.Kind.GUARD]: continue
		if best < 0 or q.kind == Sim.Kind.LANCER and r.squads[best].kind != Sim.Kind.LANCER: best = id
	if best < 0 or to == Vector2.INF: return
	reiver = best; r.squads[best]["sent"] = true; r.send(best, to)
## Some lords will not sit before the gate (PG-REQ-345): every so often he rides out to a ring with a few squads, stays a while and goes home, sooner if he is hurt. That is the hour to catch him.
var hunt_t := -1.0; var hunt_n := 0; var hunt_out := false; var hunt_with := []
func _ride(r: Realm) -> void:
	if r.goal.type != "lord" or not r.goal.has("ride") or s != 1: return
	var H: Dictionary = r.goal.ride
	if hunt_t < 0.0: hunt_t = float(H.first)
	var me := -1
	for id in r.squads.size(): if r.squads[id].side == s and not r.squads[id].dead and r.squads[id].kind == Sim.Kind.GENERAL: me = id
	if me < 0: return
	var i: int = r.chiefs[s]
	if hunt_out:
		var hurt := i >= 0 and r.hp[i] < r.max_hp(s, Sim.Kind.GENERAL) * float(H.flee)
		if r.clock() < hunt_t and not hurt: return
		hunt_out = false; hunt_t = r.clock() + float(H.gap); r.send(me, r.keep_at(s) + Vector2(0, -2.85)); r.notes.append({"type": "ride_home", "side": s, "hurt": hurt})
		for id: int in hunt_with: r.squads[id].erase("sent")
		hunt_with = []; return
	if r.clock() < hunt_t or _pressed(r): return
	var l := r.sites.duplicate(); l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(a.x, a.d).distance_to(r.keep_at(s)) < Vector2(b.x, b.d).distance_to(r.keep_at(s)))
	var z: Dictionary = l[mini(1 + hunt_n % 2, l.size() - 1)]; var to := Vector2(z.x, z.d); hunt_n += 1; hunt_out = true; hunt_t = r.clock() + float(H.stay); r.send(me, to)
	for id in r.squads.size():
		var q: Dictionary = r.squads[id]; if q.dead or q.side != s or q.has("sent") or q.has("stay") or not q.kind in [Sim.Kind.LANCER, Sim.Kind.LIGHT, Sim.Kind.GUARD]: continue
		hunt_with.append(id); q["sent"] = true; r.send(id, to)
		if hunt_with.size() >= int(H.men): break
	r.notes.append({"type": "ride", "side": s, "x": z.x, "d": z.d})
## A ring of his that lies towards us he has staked off when there is wood to spare (PG-REQ-340).
var stake_t := 110.0
var stung := Vector2.INF; var lit_at := Vector2.INF
func _stake(r: Realm) -> void:
	if level < 1 or not r.R.has("fence"): return
	var sting := r.raided if s == 1 else Vector2.INF ## stakes with torches go up where he was fallen upon in the dark, if that is on his own side (PG-REQ-352)
	if sting != Vector2.INF and sting != stung: stung = sting; stake_t = minf(stake_t, r.clock() + 6.0)
	if r.clock() < stake_t: return
	stake_t = r.clock() + 8.0; if _pressed(r) or r.side[s].stock[1] < 90.0 or r.count(s, Sim.Kind.PEASANT) < 3 or r.pales.filter(func(f: Dictionary) -> bool: return f.s == s).size() >= 2: return
	var at_ := Vector2.INF; var bv := 1e9
	for z: Dictionary in r.sites: var v := Vector2(z.x, z.d).distance_to(r.keep_at(1 - s)); if z.own == s and not z.has("ash") and v < bv: bv = v; at_ = Vector2(z.x, z.d)
	var lit_ := stung != Vector2.INF and stung != lit_at and stung.distance_to(r.keep_at(s)) < 16.0 and r.lie != null
	if lit_: at_ = stung
	if at_ == Vector2.INF or _near(r, at_, 5.0, 1 - s) > 0: return
	if lit_: lit_at = stung
	at_ = r.lie.open(at_ if lit_ else at_ + (r.keep_at(1 - s) - at_).normalized() * 1.7) if r.lie else at_; if not r.can_fence(s, at_): return
	for id in r.squads.size():
		var q: Dictionary = r.squads[id]; if not q.dead and q.side == s and q.kind == Sim.Kind.PEASANT and q.node >= 0: r.send(id, at_); stake_t = r.clock() + 100.0; return
var foiler := -1; var foiled := 0
func _foil(r: Realm) -> void:
	if level < 1 or not r.proven(): return
	if foiler >= 0:
		var q: Dictionary = r.squads[foiler]
		if q.dead or not r.duty.has("foe") or _pressed(r): q.erase("sent"); foiler = -1
		return
	if r.duty.get("k", "") != "take" or r.duty.has("foe") or r.duty_n < 2 or foiled == r.duty_n or _pressed(r): return
	var p := r.duty_at(); var best := -1; var bv := 1e9
	for id in r.squads.size():
		var q: Dictionary = r.squads[id]; if q.dead or q.side != s or q.has("sent") or q.has("stay") or q.kind in [Sim.Kind.PEASANT, Sim.Kind.CATAPULT, Sim.Kind.GENERAL] or r.worn_out(q): continue
		var v := r.centre(id).distance_to(p); if v < bv: bv = v; best = id
	if best < 0: return
	foiled = r.duty_n; foiler = best; r.squads[best]["sent"] = true; r.duty["foe"] = best; r.send(best, p); r.notes.append({"type": "foil", "side": s, "what": Realm.kind_name(r.squads[best].kind)})
func _spare(r: Realm) -> void:
	if level < 1 or not r.proven(): return
	if nursed >= 0:
		var q: Dictionary = r.squads[nursed]
		if q.dead or not r.worn_out(q) or _pressed(r): q.erase("sent"); nursed = -1
		return
	if _pressed(r): return
	for id in r.squads.size():
		var q: Dictionary = r.squads[id]; if q.dead or q.side != s or q.has("sent") or q.has("stay") or r.grade(q) < 1: continue
		var left := 0.0; for i: int in q.m: if r.alive[i]: left += r.hp[i]
		if left > r.max_hp(s, q.kind) * float(q.size) * float(r.R.vets.spare) or r.centre(id).distance_to(r.keep_at(1 - s)) < 6.0: continue
		nursed = id; q["sent"] = true; r.send(id, r.keep_at(s)); r.notes.append({"type": "spared", "side": s, "what": Realm.kind_name(q.kind)}); return
var guard_t := 0.0 ## when a squad was last told off to walk beside a boat
func _convoy(r: Realm) -> void:
	if r.clock() < guard_t: return
	var b: Dictionary = r.boats[-1]; var ahead := minf(float(b.x) + 6.0, r.HALF - 1.5); var to := Vector2(ahead, r.stream(ahead)); var best := -1; var bv := 1e9
	for id in r.squads.size(): var q: Dictionary = r.squads[id]; if not q.dead and q.side == s and q.kind != Sim.Kind.PEASANT and q.kind != Sim.Kind.CATAPULT and not q.has("stay"): var v := r.centre(id).distance_to(to); if v < bv: bv = v; best = id
	if best >= 0: guard_t = r.clock() + 14.0; r.send(best, to)
func _cast(r: Realm) -> void: ## an art of war goes where most of those it is meant for stand together, if his own men are near enough to use it
	for m: String in r.side[s].arts:
		if r.why_not_cast(s, m) != "": continue
		var own := m == "market"; var A: Dictionary = r.R.arts[m]; var at := Vector2.INF; var most := 6 if own else 8 - 2 * level
		if m == "foundry" and level > 0 and r.air_next == "rain": most -= 2 # it will soon be put out: now or not at all (PG-REQ-312)
		for i in r.n:
			if not r.alive[i] or (int(r.foe[i]) == s) != own or r.kind[i] == Sim.Kind.PEASANT or not own and r.veil[i]: continue
			var c := 0; var p := Vector2(r.x[i], r.d[i])
			for j in r.n: if r.alive[j] and r.foe[j] == r.foe[i] and Vector2(r.x[j], r.d[j]).distance_to(p) < float(A.r) * 0.9 and (not own or r.hp[j] < r.max_hp(s, r.kind[j]) * 0.65): c += 1
			if c > most and (own or _near(r, p, 4.5, s) > 2 or p.distance_to(r.keep_at(s)) < 5.0): most = c; at = p
		if at == Vector2.INF and m == "foundry" and level > 0 and not r.wet and r.lairs.has(s): # nobody to aim at: burn the grass he was ambushed from, unless his own men are in it (PG-REQ-302)
			var t: Array = r.lairs[s]; var b: Array = r.bush[t[0]]; var p := Vector2(b[0], b[1])
			if not r.ash.has(t[0]) and r.clock() - float(t[1]) > 6.0 and _near(r, p, float(b[2]) + float(A.r), s) == 0: at = p; r.lairs.erase(s)
		if at == Vector2.INF and m == "foundry" and level > 0 and r.air == "gale": at = _upwind(r)
		if at != Vector2.INF: r.cast(s, m, at); return # one at a time
func _upwind(r: Realm) -> Vector2: ## in a gale fire runs from grass to grass: he lights a patch by our men with none of his own about (PG-REQ-312)
	var best := Vector2.INF; var most := 3
	for i in r.bush.size():
		var p := Vector2(r.bush[i][0], r.bush[i][1]); var c := _near(r, p, float(r.bush[i][2]) + 0.9, 1 - s)
		if not r.ash.has(i) and c > most and _near(r, p, 5.0, s) == 0: most = c; best = p
	return best
func _news(r: Realm) -> void: ## he answers a messenger as a person would: after a moment, men when he is pressed, walls when they are broken, otherwise what he can pay for. A slow one lets every other go by (PG-REQ-321).
	if r.news == "" or r.news_took[s] >= 0 or r.news_t > float(r.R.news.stay) - 4.0 or level == 0 and r.news_n % 2 == 0: return
	var best := -1; var bv := 0.0; var S: Dictionary = r.side[s]
	for i in 2:
		if r.why_not_news(s, i) != "": continue
		var o: Dictionary = r.R.news.kinds[r.news][i]; var v := 0.0; var due: Array = o.get("pay", [0, 0, 0]); var got: Array = o.get("get", [0, 0, 0])
		for j in 3: v += float(got[j]) * (1.4 if S.stock[j] < 80.0 else 0.7) - float(due[j]) * (1.4 if S.stock[j] < float(due[j]) + 60.0 else 0.7)
		for w: String in o.get("men", []): v += 130.0 if w != "peasant" else 110.0 if S.age < 3 else 50.0
		if o.has("wall"): var gone: float = 1.0 - S.hp / S.full; v += 500.0 * minf(gone, float(o.wall)) if o.wall > 0.0 else -500.0 * float(-o.wall) * (1.0 + 2.0 * gone)
		if o.has("heal"): for j in r.n: if r.alive[j] and int(r.foe[j]) == s and r.kind[j] != Sim.Kind.PEASANT: v += 12.0 * (1.0 - r.hp[j] / r.max_hp(s, r.kind[j]))
		if v > bv: bv = v; best = i
	if best >= 0: r.take_news(s, best)
func _pressed(r: Realm) -> bool: return _near(r, r.keep_at(s), 5.0, 1 - s) > 3
func _near(r: Realm, p: Vector2, d: float, who_: int) -> int:
	var c := 0; for i in r.n: if r.alive[i] and int(r.foe[i]) == who_ and r.kind[i] != Sim.Kind.PEASANT and not (who_ != s and r.veil[i]) and Vector2(r.x[i], r.d[i]).distance_to(p) < d: c += 1 # it does not see men in the high grass either
	return c
func _hands(r: Realm) -> void: ## one squad of peasants a second is moved to where the store runs low
	var S: Dictionary = r.side[s]; var want := [0.42, 0.33, 0.25] if S.age == 1 else [0.42, 0.18, 0.40]; if S.stock[2] > 260.0: want = [0.64, 0.36, 0.0] # the rings pay enough gold
	var have := [0, 0, 0]; var all := 0; var idle := -1
	for id in r.squads.size():
		var q: Dictionary = r.squads[id]; if q.dead or q.side != s or q.kind != Sim.Kind.PEASANT: continue
		all += 1
		if q.has("mend") or q.has("pale"): continue
		if q.node < 0: idle = id
		else: have[r.nodes[q.node].what] += 1
	if all == 0: return
	if level > 0 and all > 2 and S.hp < S.full * 0.7 and S.stock[1] > 140.0 and r.menders(s) == 0 and r.clock() - float(S.struck) > 8.0 and not _pressed(r): # his walls are low and nobody is at them
		for id in r.squads.size(): var q: Dictionary = r.squads[id]; if not q.dead and q.side == s and q.kind == Sim.Kind.PEASANT and not q.has("mend"): r.send(id, r.keep_at(s)); return
	var short := 0; var over := 0; var sv := -99.0; var ov := -99.0
	for w in 3:
		var g: float = want[w] * all - have[w] + clampf((200.0 - S.stock[w]) / 250.0, -1.5, 0.8); if g > sv: sv = g; short = w
		if have[w] > 0 and -g > ov: ov = -g; over = w
	if idle < 0 and sv + ov < (1.6 if S.stock[2] <= 260.0 else 1.0): return
	if idle < 0: for id in r.squads.size(): var q: Dictionary = r.squads[id]; if not q.dead and q.side == s and q.kind == Sim.Kind.PEASANT and q.node >= 0 and r.nodes[q.node].what == over: idle = id; break
	for i in r.nodes.size(): if r.nodes[i].side == s and r.nodes[i].what == short and r.nodes[i].left > 0.0: r.send(idle, Vector2(r.nodes[i].x, r.nodes[i].d)); return
func _buy(r: Realm, P: Dictionary, saving: bool) -> void:
	var foes := {}; for q: Dictionary in r.squads: if not q.dead and q.side != s and q.kind != Sim.Kind.PEASANT: foes[q.kind] = foes.get(q.kind, 0) + 1
	var best := ""; var bv := -1.0
	for w: String in r.R.train:
		if w == "peasant" or r.side[s].age < r.age_of(s, w): continue
		var v: float = 1.0 * float(P.love.get(w, 1.0)) * float(r.creed_of(s, "love").get(w, 1.0)); for f: int in foes: v += (r.beats[Sim.NAMES.find(w)][f] - r.beats[f][Sim.NAMES.find(w)]) * float(foes[f]) * EYE[level]
		v -= r.count(s, Sim.NAMES.find(w)) * 0.35; if w == "catapult": v += 0.9 if r.count(s, Sim.Kind.CATAPULT) < 1 + int(attack) else -2.0
		if w == "general": # one is enough, and he needs men to lead
			if r.why_not_train(s, w) == "one" or r.count(s) - r.count(s, Sim.Kind.PEASANT) < 3: continue
			v += 0.9 + 0.5 * level
		if w == "giant": v += 1.6 if r.count(s, Sim.Kind.GIANT) == 0 else -1.0 # the great ones are worth waiting for
		if r.lacks(s, r.price(s, w)) != "": v -= 0.8 if not w in ["giant", "catapult"] else 0.2
		if v > bv or best == "": bv = v; best = w
	if saving and r.count(s) - r.count(s, Sim.Kind.PEASANT) >= 3: return
	r.train(s, best)
static func might(r: Realm, who_: int, seen_ := false) -> float: ## seen_: only what the other side can see
	var m := 0.0; for i in r.n: if r.alive[i] and int(r.foe[i]) == who_ and r.kind[i] != Sim.Kind.PEASANT and not (seen_ and r.veil[i]): m += {Sim.Kind.LANCER: 1.7, Sim.Kind.GUARD: 1.6, Sim.Kind.GIANT: 5.0, Sim.Kind.CATAPULT: 5.0, Sim.Kind.GENERAL: 6.0}.get(r.kind[i], 1.0) * (0.4 + 0.6 * r.hp[i] / r.max_hp(who_, r.kind[i]))
	return m
func _weakest(r: Realm) -> Vector2: ## the ring with the fewest of the other side's men about it, the nearer one if equal
	var to := Vector2.INF; var bv := 1e9
	for z: Dictionary in r.sites.filter(func(q: Dictionary) -> bool: return not q.has("ash")): var p := Vector2(z.x, z.d); var v := _near(r, p, 2.2, 1 - s) + p.distance_to(r.keep_at(s)) * 0.2; if v < bv: bv = v; to = p
	return to
var few := 99 ## the most fighting squads he keeps at once
var meek := 0.0 ## until then he fights for the rings only and leaves our keep alone: a first war is there to be learned in (PG-REQ-334)
func _march(r: Realm, P: Dictionary) -> void:
	if r.clock() < again: return # a new general order every few seconds
	again = r.clock() + 2.9
	var army := r.count(s) - r.count(s, Sim.Kind.PEASANT); if army == 0: return
	var mine := might(r, s); var his := might(r, 1 - s, true); var home := r.keep_at(s); var alarm := Vector2.INF; var bv := 7.5
	for i in r.n: if r.alive[i] and int(r.foe[i]) != s and r.kind[i] != Sim.Kind.PEASANT and not r.veil[i]: var p := Vector2(r.x[i], r.d[i]); if p.distance_to(home) < bv: bv = p.distance_to(home); alarm = p
	if attack and (mine < his * 0.55 or army < 2): attack = false
	elif not attack and level > 0 and r.air == "fog" and r.air_t > 20.0 and r.clock() > _open(P) and army >= maxi(3, int(P.army) - 1) and mine > his * 0.97: attack = true; r.notes.append({"type": "in_fog", "side": s}) # bows see little: he comes under cover of it (PG-REQ-312)
	elif not attack and r.clock() > _open(P) and army >= (4 if r.side[1 - s].shut else int(P.army)) and mine > his * (1.05 - minf(0.35, (r.worn() - 1.0) * 0.35)): attack = true # a keep under siege is struck at with less
	if r.hold[1 - s] > (12.0 - 6.0 * level if r.goal.type == "hold" else [45.0, 20.0][level]) or r.goal.type == "race" and r.tally[1 - s] > r.tally[s] + 40.0 or r.side[s].shut and mine > his * 0.6: r.send_all(s, _weakest(r)); return # the war is being lost by the clock: better to go out and fight for a ring than to wait for the end
	if alarm != Vector2.INF and not attack: r.send_all(s, alarm); return
	if r.goal.type == "crown" and army >= (3 if s == 0 else 4) and r.clock() > (20.0 if s == 0 else _open(P) * 0.5) and (mine > his * 0.6 or r.tally[1 - s] > float(r.goal.n) * 0.6): r.send_all(s, r.crown_at()); return # everything turns on the one height
	if s == 0 and r.goal.type == "guard": # the camps must stand: to the one with most of his men about it
		var worst := -1; var wv := -1.0
		for z: Dictionary in r.posts(): var v := float(_near(r, Vector2(z.x, z.d), 7.0, 1 - s)) + (2.0 if z.own != s else 0.0) - Vector2(z.x, z.d).distance_to(home) * 0.02; if v > wv: wv = v; worst = r.sites.find(z)
		if worst >= 0: r.send_all(s, Vector2(r.sites[worst].x, r.sites[worst].d)); return
	if s == 0 and r.goal.type == "raze" and army >= 7 and mine > his * 0.85: # his camps must burn: with all he has to the nearest that still stands
		var left := r.posts().filter(func(z: Dictionary) -> bool: return not z.has("ash")); left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(a.x, a.d).distance_to(r.keep_at(0)) < Vector2(b.x, b.d).distance_to(r.keep_at(0)))
		if not left.is_empty(): r.send_all(0, Vector2(left[0].x, left[0].d)); return
	if s == 0 and r.goal.type == "plunder" and army >= 4 and mine > his * 0.9: # with all he has among his fields
		var f := r.nodes.filter(func(z: Dictionary) -> bool: return z.side == 1 and z.left > 0.0); f.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(a.x, a.d).distance_to(r.keep_at(1)) > Vector2(b.x, b.d).distance_to(r.keep_at(1)))
		if not f.is_empty(): r.send_all(0, Vector2(f[0].x, f[0].d)); return
	if s == 0 and r.goal.type == "boats" and not r.boats.is_empty(): # his boats must not get through: down to the bank, ahead of the foremost
		var b: Dictionary = r.boats[0]; var ax := minf(float(b.x) + 3.0, r.HALF - 1.5); r.send_all(s, Vector2(ax, r.stream(ax) - 1.0)); return
	if not attack and not r.cart.is_empty() and r.cart.own != s and army >= 2: # a merchant is worth the walk, a stolen one even more, if there are men enough to take him
		var c := Vector2(r.cart.x, r.cart.d); var guard := _near(r, c, 2.4, 1 - s); var late: bool = level > 0 or r.cart.own >= 0 or r.cart.x * r.cart.from < 0.0
		if late and absf(c.x) < r.HALF and guard * 1.15 < mine: r.send_all(s, c); return
	var to := Vector2.INF; var near := 99.0
	for z: Dictionary in r.sites:
		if z.own == s or z.has("ash"): continue
		if r.clock() < _open(P) and Vector2(z.x, z.d).distance_to(home) > r.LONG * 0.5: continue # the ring at the other side's door is left alone until the war has begun in earnest
		var p := Vector2(z.x, z.d); var v := p.distance_to(home) - (3.0 if z.own == 1 - s else 0.0) # what the other side holds must not stay his
		if v < near and (attack or _near(r, p, 1.8, 1 - s) * 1.1 < mine): near = v; to = p
	if attack and r.clock() >= meek and (to == Vector2.INF or r.worn() > 1.0 or r.side[s].age == 3 and mine > his * 1.5 or r.side[1 - s].shut and mine > his * 1.2): to = r.keep_at(1 - s) + Vector2(0, 1.9 if s == 1 else -1.9)
	if not attack and army < 3 and r.clock() > 60.0 and _near(r, Vector2(0, r.LONG * 0.5), 4.5, 1 - s) > 0: to = home + Vector2(0, -3.0 if s == 1 else 3.0) # beaten: gather under the walls before going out again
	if to == Vector2.INF and level > 0 and not attack and _hide(r): return
	if to == Vector2.INF: to = Vector2(r.sites[r.sites.size() / 2].x, r.sites[r.sites.size() / 2].d) if r.sites[r.sites.size() / 2].own == s and mine > his * 0.8 else home + Vector2(0, -3.4 if s == 1 else 3.4)
	r.send_all(s, to); if level > 0: _raid(r)
## One squad is sent for the hired men on its own half (PG-REQ-328).
var errand := {}
func _hire(r: Realm) -> void:
	if not errand.is_empty():
		var q: Dictionary = r.squads[errand.id]; var z: Dictionary = r.tents[errand.tent]
		if q.dead or not r.hiring(z) or r.clock() - float(errand.t) > 40.0: q.erase("sent"); errand = {}
		return
	if attack or _pressed(r) or r.clock() < (75.0 if level > 0 else 180.0) or r.count(s) + r.waiting(s) >= int(r.R.most): return
	var best := -1; var bt := -1; var bv := r.LONG * 0.62
	for i in r.tents.size():
		var z: Dictionary = r.tents[i]; var p := Vector2(z.x, z.d); if not r.hiring(z) or p.distance_to(r.keep_at(s)) > r.LONG * 0.5 or _near(r, p, 4.0, 1 - s) > 2: continue
		for id in r.squads.size():
			var q: Dictionary = r.squads[id]; if q.dead or q.side != s or q.kind in [Sim.Kind.PEASANT, Sim.Kind.CATAPULT, Sim.Kind.GENERAL] or q.has("stay") or q.has("sent"): continue
			var v := r.centre(id).distance_to(p); if v < bv: bv = v; best = id; bt = i
	if best >= 0: errand = {"id": best, "tent": bt, "t": r.clock()}; r.squads[best]["sent"] = true; r.send(best, Vector2(r.tents[bt].x, r.tents[bt].d))
## While his army marches on the keep, one quick squad goes round by the edge of the field and falls on the hands at work (PG-REQ-307). {id, node, leg (0: round, 1: at it), t}
var party := {}; var party_t := 0.0
func _flank(r: Realm) -> void:
	if level < 1: return
	if party.is_empty():
		if not attack or r.clock() < party_t or r.count(s) - r.count(s, Sim.Kind.PEASANT) < 5 or _pressed(r): return
		var best := -1
		for id in r.squads.size(): var q: Dictionary = r.squads[id]; if not q.dead and q.side == s and q.kind in [Sim.Kind.LANCER, Sim.Kind.LIGHT] and not q.has("stay") and (best < 0 or q.kind == Sim.Kind.LANCER and r.squads[best].kind != Sim.Kind.LANCER): best = id
		var nd := _prey(r); if best < 0 or nd < 0: return
		party = {"id": best, "node": nd, "leg": 0, "t": r.clock()}; r.squads[best]["sent"] = true
		r.send(best, Vector2(signf(r.nodes[nd].x) * (r.HALF - 1.0), r.LONG * 0.5)); return
	var q: Dictionary = r.squads[party.id]; var past: float = r.clock() - float(party.t)
	if q.dead or past > 32.0: q.erase("sent"); party = {}; party_t = r.clock() + 50.0; return
	var at := r.centre(party.id); var to := Vector2(r.nodes[party.node].x, r.nodes[party.node].d)
	if party.leg == 0:
		if absf(at.y - r.LONG * 0.5) < 1.5 or (at.y < r.LONG * 0.5) == (s == 1) or past > 14.0: party.leg = 1; party.t = r.clock(); r.send(party.id, to)
	elif at.distance_to(to) < 5.0 and not party.has("cried"): party.cried = true; r.notes.append({"type": "flank", "side": s, "x": to.x, "d": to.y, "what": r.nodes[party.node].what})
	elif r.crew(party.node) == 0: var nd := _prey(r); if nd >= 0: party.node = nd; r.send(party.id, Vector2(r.nodes[nd].x, r.nodes[nd].d))
func _prey(r: Realm) -> int: ## the place of work with hands at it and the fewest soldiers by; gold before the rest
	var best := -1; var bv := 1e9
	for i in r.nodes.size():
		if r.nodes[i].side == s or r.crew(i) == 0: continue
		var v := _near(r, Vector2(r.nodes[i].x, r.nodes[i].d), 3.0, 1 - s) - (3.0 if r.nodes[i].what == Realm.Res.GOLD else 0.0); if v < bv: bv = v; best = i
	return best if bv < 5.0 else -1
func _raid(r: Realm) -> void: ## its horsemen look for bowmen and engines it can see that no spears stand by, and ride at them
	for id in r.squads.size():
		var q: Dictionary = r.squads[id]; if q.dead or q.side != s or q.kind != Sim.Kind.LANCER or q.has("sent"): continue
		var from := r.centre(id); var best := Vector2.INF; var bv := 9.0
		for o in r.squads.size():
			var e: Dictionary = r.squads[o]; if e.dead or e.side == s or not e.kind in [Sim.Kind.ARCHER, Sim.Kind.CATAPULT] or e.get("hid", false): continue
			var p := r.centre(o); var l := from.distance_to(p); if l >= bv or p.distance_to(r.keep_at(1 - s)) < 4.0: continue # not under the walls
			var spears := false; for i in r.n: if r.alive[i] and int(r.foe[i]) != s and r.kind[i] == Sim.Kind.LIGHT and not r.veil[i] and Vector2(r.x[i], r.d[i]).distance_to(p) < 1.8: spears = true; break
			if not spears: bv = l; best = p
		if best != Vector2.INF: r.send(id, best)
func _hide(r: Realm) -> bool: ## with nothing better to do, two squads of foot lie in the high grass on its own half and the rest stand behind them
	var home := r.keep_at(s); var spots: Array = r.bush.filter(func(b: Array) -> bool: return absf(b[1] - home.y) < r.LONG * 0.5 + 0.1 and not r.ash.has(r.bush.find(b))); spots.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[1] - home.y) > absf(b[1] - home.y))
	var foot: Array = range(r.squads.size()).filter(func(id: int) -> bool: return not r.squads[id].dead and r.squads[id].side == s and r.squads[id].kind in Realm.LOW and not r.squads[id].has("stay") and not r.squads[id].has("sent"))
	if spots.is_empty() or foot.size() < 2: return false
	var dir := -1.0 if s == 1 else 1.0; var rest := 0
	for k in mini(2, mini(foot.size(), spots.size())): r.send(foot[k], Vector2(spots[k][0], spots[k][1] + 0.2 * dir))
	for id in r.squads.size(): if not r.squads[id].dead and r.squads[id].side == s and r.squads[id].kind != Sim.Kind.PEASANT and not r.squads[id].has("stay") and not r.squads[id].has("sent") and not id in foot.slice(0, 2): r.send(id, home + Vector2((rest % 3 - 1) * 1.45, dir * (4.4 - (rest / 3) * 1.0))); rest += 1
	return true
