extends SceneTree
## The march (PG-REQ-407 to 409): an army that keeps its losses, and three tasks.
var bal: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")); var conf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json"))
func ok(id: String, good: bool, note := "") -> void: print("%s %s %s" % ["PASS" if good else "FAIL", id, note])
func army() -> Array: return [{"u": "o_yun", "n": 7, "xp": 0, "hp": 1.0}, {"u": "spear", "n": 6, "xp": 0}, {"u": "spear", "n": 6, "xp": 0}, {"u": "shield", "n": 5, "xp": 0}, {"u": "bow", "n": 5, "xp": 0}, {"u": "horse", "n": 4, "xp": 0}]
func play(c: March, plan: Callable, most := 600.0) -> void:
	while c.out == Camp.Out.RUN and c.clock() < most:
		if c.tick % 90 == 0: plan.call(c)
		c.step(); c.notes.clear(); c.events.clear()
func goal_of(T: Dictionary) -> Vector2:
	for a: Array in T.beats[0]["do"]: if a[0] == "goal": return {"storm": Vector2(4, 56) if T.has("walls") and not T.walls.is_empty() else Vector2(0, 46), "last": Vector2(-10, 54)}.get(T.task, Vector2(a[2], a[3]))
	return Vector2.INF
func men(c: March, p: int) -> int:
	var k := 0; for q: Dictionary in c.squads: if q.own == p and not q.dead: k += q.m.size()
	return k
func all(c: March, to: Vector2) -> void: for id: int in c.squads_of(0): var q: Dictionary = c.squads[id]; if q.road.is_empty() and q.aim < 0 and c.centre(q).distance_to(to) > 3.0: c.send(id, c.map.near_open(to))
func nearest(c: March, from: Vector2, carts := false) -> Vector2:
	var b := Vector2.INF; var bv := 1e9; for q: Dictionary in c.squads: if q.own == 1 and not q.dead and (not carts or q.u == "cart"): var v := c.centre(q); var l := v.distance_to(from); if v != Vector2.INF and l < bv: bv = l; b = v
	return b
func hold(c: March) -> void: var f := nearest(c, c.map.starts[0]); all(c, f if f.y < 44.0 else Vector2(0, 30))
func loot(c: March) -> void: var f := nearest(c, Vector2(-34, 53) if c.chap == "L1" else Vector2(38, 50), true); all(c, f if f.y < 200.0 else Vector2(-2, 46))
func storm(c: March) -> void:
	for h: Dictionary in c.halls: if h.get("tag", "") == ("zhai_gate" if c.left_of("zhai_gate") > 1 else "hall"): for id: int in c.squads_of(0): if c.squads[id].aim < 0 and not c.squads[id].has("siege"): c.storm(id, h)
func wise(c: March) -> void: ## archers on the hill, the others before its foot, all upon whoever comes
	var f := nearest(c, c.map.starts[0]); var l := f.x < 0.0
	for id: int in c.squads_of(0): var q: Dictionary = c.squads[id]; var to := (Vector2(-7, 35) if l else Vector2(4, 35)) if q.u == "bow" else f if f.distance_to(Vector2(0, 30)) < 17.0 else Vector2(-9, 36) if l else Vector2(8, 36); if q.aim < 0 and c.centre(q).distance_to(to) > 2.0: c.send(id, c.map.near_open(to))
func rescue(c: March) -> void: var f := nearest(c, c.centre(c.squads[c.squads_of(0)[0]]) if not c.squads_of(0).is_empty() else Vector2.ZERO); all(c, c.goal_at if not c.done.has("met") and c.goal_at != Vector2.INF else f if f != Vector2.INF else Vector2(-10, 66))
func flee(c: March) -> void: all(c, Vector2(c.S.chapters[c.chap].exit[0], c.S.chapters[c.chap].exit[1]))
func slay(c: March) -> void: all(c, c.at_of(c.S.chapters[c.chap].foes[0]) if c.here(c.S.chapters[c.chap].foes[0]) else Vector2(4, 50))
func last(c: March) -> void:
	if c.left_of("yuan_gate") > 1: for h: Dictionary in c.halls: if h.get("tag", "") == "yuan_gate": for id: int in c.squads_of(0): if c.squads[id].aim < 0 and not c.squads[id].has("siege"): c.storm(id, h)
	if c.left_of("yuan_gate") <= 1: all(c, c.at_of(c.S.chapters[c.chap].foes[0]) if c.here(c.S.chapters[c.chap].foes[0]) else Vector2(0, 76))
func _init() -> void:
	var M := March.stops(); var plans := {"hold": hold, "loot": loot, "storm": storm, "rescue": rescue, "break": flee, "slay": slay, "last": last}
	var hard := OS.get_cmdline_user_args(); for h: float in ([-0.3] if hard.is_empty() else [-0.3, 0.0]): for id: String in M.stops:
		var c := March.start(bal, conf, id, army(), h); var to := goal_of(M.stops[id]); var w := c.map.path(c.map.starts[0] + Vector2(0, 4), to); ok("REQ-408-%s-way" % id, w[-1].distance_to(to) < 1.5, str(w[-1]))
		ok("REQ-407-%s-army" % id, c.squads_of(0).size() == 6 and men(c, 0) == 33, str(men(c, 0))); play(c, plans[M.stops[id].task]); var l := c.tally()
		ok("REQ-409-%s-losses" % id, c.out != Camp.Out.RUN and l.all(func(a: Dictionary) -> bool: return int(a.n) >= 1 and int(a.n) <= 9) and l.any(func(a: Dictionary) -> bool: return a.u == "o_yun"), "%.1f %s %.0f s, ours %d, theirs %d, carts %d/%d, safe %d, army %s" % [h, ["run", "win", "lose"][c.out], c.clock(), men(c, 0), men(c, 1), c.took, c.lost_carts, c.safe(), str(l.map(func(a: Dictionary) -> String: return "%s%d" % [a.u, a.n]))])
	# an army that rose and that was kept
	var c := March.start(bal, conf, "G1", [{"u": "o_yun", "n": 4, "xp": 0, "hp": 0.5}, {"u": "spear", "n": 3, "xp": 5}], 0.2, 1, {"col": 0, "relics": ["mail", "flint", "drum"]}); var q: Dictionary = c.squads[c.squads_of(0)[1]]
	ok("REQ-407-as-it-came", q.m.size() == 3 and int(q.rank) == 2 and absf(c.part("yun") - 0.5) < 0.01 and c.life(q.m[0]) > float(c.K[q.kind].hp) * 1.4 and c.gift(0, "torch") > 0.0 and absf(float(c.S.officers.yun.feat.cool) - 24 * 0.65) < 0.01)
	for k in 900: c.step()
	var z := Camp.thaw(c.freeze(), bal, conf); ok("REQ-407-kept", z is March and z.squads.size() == c.squads.size() and (z as March).clock_left("hold") > 200.0)
	# the whole road
	var O: Dictionary = Saga.data().officers; var tops := func(u: String) -> int: return Route.full(M, conf, O, u)
	var same := true; var seen := {}; var bad := ""
	for s in 60:
		var st := Route.begin(M, M.lords.keys()[s % 6], 1, 1000 + s * 77); same = same and st.road.size() == 8 and st.road[7].size() == 1 and M.stops[st.road[7][0].id].task == "last"
		for a: Dictionary in st.army: a.n = tops.call(a.u)
		for row in st.road: for o: Dictionary in row: seen[o.id] = true
		for row in 8:
			if st.road[row].size() != (1 if row == 7 else 3 if row in [2, 5] else 2): bad = "row %d" % row
			var l: Array = st.army.duplicate(true); l[-1].n = maxi(1, int(l[-1].n) - 2); if l.size() > 3 and row % 2: l.remove_at(1)
			Route.settle(M, st, l, true, row % st.road[row].size(), tops, 5); if row < 7: if st.phase != "spoils" or st.offers.size() != 3: bad = "offers %s" % str(st.offers)
			Route.take(M, st, row % 3, tops); if st.army.size() > 8 or st.army.any(func(a: Dictionary) -> bool: return int(a.n) > tops.call(a.u)): bad = "army %s" % str(st.army)
			if row == 7 and st.phase != "win": bad = "end"
	ok("REQ-410-the-road", same and seen.size() == M.stops.size() and bad == "", bad + str(seen.keys()))
	var g := Route.begin(M, "yun", 1, 5); var paid := Route.equip(M, g, ["band", "herbs", "old"], 600); ok("REQ-415-only-what-he-can-pay", paid == 550 and g.army.size() == 7 and g.relics == ["herbs"] and int(g.army[1].xp) == 0, str(paid))
	var sv := {"march_best": {"rows": 8, "wins": 1, "by": {"yun": 1}}, "free_won": {"n": 3, "iron_0": 300.0}, "saga": {"S1": {"feats": ["a", "b"]}}}; Merits.field(sv, "march", true, 30); Merits.field(sv, "camp", false, 12)
	ok("REQ-414-merits", Merits.count(sv, "kills") == 42 and Merits.count(sv, "won") == 1 and Merits.count(sv, "march_won") == 1 and Merits.count(sv, "camp_won") == 0 and Merits.count(sv, "frees") == 1 and Merits.count(sv, "sfeats") == 2 and Merits.claim(sv, "mrow8") == 250 and Merits.claim(sv, "mrow8") == 0)
	var zz := Route.begin(M, "chu", 1, 9); zz.relics = ["surgeon", "trophy", "wine", "tally"]; zz.road[0][0].elite = true; zz.road[0][0].pay = "men"; Route.settle(M, zz, [{"u": "o_chu", "n": 3, "xp": 1, "hp": 0.2}, {"u": "spear", "n": 4, "xp": 0}], true, 0, func(_u: String) -> int: return 6)
	ok("REQ-421-relics-of-the-road", zz.army.size() == 3 and zz.army[2].u == "shield" and is_equal_approx(zz.army[0].hp, 1.0) and int(zz.army[1].xp) == 2 and zz.news.saved == "shield" and zz.news.gone.size() == 3, str(zz.army, zz.news))
	zz.offers = [["squad", "bow"]]; Route.take(M, zz, 0, func(_u: String) -> int: return 6); ok("REQ-421-tally", int(zz.army[-1].xp) == 3); var hv := March.start(bal, conf, "G1", [{"u": "o_xun", "n": 7, "xp": 0, "hp": 1.0}, {"u": "spear", "n": 6, "xp": 0}], 0.0, 1, {"col": 0, "relics": ["oath", "plate"]})
	ok("REQ-421-two-edged", is_equal_approx(hv.gift(0, "mail"), 0.18) and hv.gift(0, "haste") < 0.0 and hv.gift(0, "edge") > 0.3 and not hv.officers.xun.is_empty()); ok("REQ-421-lords", M.lords.size() == 8 and M.lords.keys().all(func(w: String) -> bool: return M.route.men.has(w) and M.route.need.has(w)))
	var F: Dictionary = Saga.data().officers; ok("REQ-418-how-tall", F.keys().all(func(w: String) -> bool: return (absf(float(F[w].scale) - 0.68 * (0.5 + float(F[w].get("tall", 8.0)) / 16.0)) < 0.012 or not F[w].has("tall")) and (w == "bu" or float(F[w].scale) < float(F.bu.scale))) and float(F.yu.scale) > float(F.fei.scale) and float(F.fei.scale) > float(F.bei.scale) and float(F.bei.scale) > float(F.cao.scale))
	var short := []; for m: String in ["menu", "field", "war", "battle", "siege", "boss"]: var w: AudioStreamWAV = load("res://assets/audio/music_%s.wav" % m); if w == null or w.get_length() < 60.0 or w.loop_mode == AudioStreamWAV.LOOP_DISABLED: short.append(m)
	ok("REQ-419-music", short.is_empty(), str(short)); var gone := []; for m: String in Sfx.VOL: if not ["", "0", "1"].any(func(k: String) -> bool: return ResourceLoader.exists("res://assets/audio/%s%s.wav" % [m, k])): gone.append(m)
	for m: String in ["tap", "page", "pick", "place", "deny", "card", "coin", "merge", "slam", "thunder"]: var w: AudioStreamWAV = load("res://assets/audio/%s.wav" % m); if w == null or w.get_length() > (7.0 if m in ["thunder"] else 2.8): gone.append("long " + m)
	ok("REQ-420-sounds", gone.is_empty(), str(gone))
	var T: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/text.json")).zh; var miss := []; for id: String in M.stops:
		for k: String in ["ml_" + id, "ml_%s_d" % id, "mt_" + M.stops[id].task, "mt_%s_d" % M.stops[id].task]: if not T.has(k): miss.append(k)
		for b: Dictionary in M.stops[id].beats: for a: Array in b.do: if a[0] == "say" and not T.has(a[2]) or a[0] == "goal" and not T.has(a[1]): miss.append(a)
	for r: String in M.relics: if not T.has("mx_" + r) or not T.has("mx_%s_d" % r): miss.append(r)
	for t_: String in ["march", "camp"]: for m: Array in Merits.LIST[t_]: if not T.has("m_" + m[1]): miss.append(m[1])
	var fw := {"n": 5, "iron_0": 300.0, "iron_2_4": 800.0, "wolf_1": 500.0}; ok("REQ-430-which-foes-a-house-has-beaten", Merits.beaten(fw, "iron") == [true, false, true] and Merits.beaten(fw, "wolf") == [false, true, false] and Merits.beaten({}, "iron") == [false, false, false])
	ok("REQ-430-first-faster-or-nothing", Merits.news(fw, "iron_1", 400.0) == ["first", 0.0] and Merits.news(fw, "iron_0", 200.0) == ["faster", 300.0] and Merits.news(fw, "iron_0", 400.0).is_empty())
	ok("REQ-411-words", miss.is_empty(), str(miss)); quit()
