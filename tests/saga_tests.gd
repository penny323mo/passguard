extends SceneTree
## The campaign of the Three Kingdoms (PG-REQ-371 to 375).
var bal: Dictionary; var conf: Dictionary; var bad := 0
func ok(id: String, v: bool, note := "") -> void: print(("PASS " if v else "FAIL ") + id + ("  " + note if note != "" else "")); bad += int(not v)
func mk() -> Saga: return Saga.begin(bal, conf, "S1")
func run(c: Camp, secs: float) -> void: for k in int(secs * 60): c.step()
func _ride(c: Saga, goal: String, to: Vector2, secs: float) -> void: ## as a player would: ride there, fight the duels that come, strike with the lance when many are near
	var k := 0; while k < secs * 60 and c.out == Camp.Out.RUN and c.goal == goal:
		c.step(); k += 1; if not c.here("yun"): continue
		if not c.duel.is_empty():
			if c.duel.t == 5: c.choose((int(c.duel.his) + 1) % 3)
			continue
		var q: Dictionary = c.squads[c.officers.yun.id]; if k % 60 == 1 and q.road.is_empty() and q.aim < 0 and c.at_of("yun").distance_to(to) > 2.0: c.send(c.officers.yun.id, to)
		if k % 30 == 0 and c.foes_by("yun", 2.3).size() > 2: c.feat("yun")
func _init() -> void:
	bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")); conf = JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json")); var T: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/text.json")).zh
	var c := mk(); ok("REQ-371-the-land", c.map.starts.size() == 2 and c.left_of("hulao_gate") == 2 and c.left_of("sishui_gate") == 2 and c.left_of("hulao_wall") > 12, str([c.left_of("hulao_wall"), c.left_of("sishui_wall")]))
	var shut := true; for h: Dictionary in c.halls: if h.get("tag", "").ends_with("_gate"): c.map.way.set_point_solid(c.map.cell(Vector2(h.x, h.d)), true)
	shut = c.map.path(Vector2(-11, 46), Vector2(-11, 64))[-1].distance_to(Vector2(-11, 64)) > 3.0; for h: Dictionary in c.halls: if h.get("tag", "").ends_with("_gate"): c.map.way.set_point_solid(c.map.cell(Vector2(h.x, h.d)), false)
	ok("REQ-371-only-through-the-gates", shut); for to: Vector2 in [Vector2(-11, 48), Vector2(16, 45), Vector2(-6, 72), Vector2(17, 62)]: var p := c.map.path(c.map.starts[0] + Vector2(0, 4), to); ok("REQ-371-open %s" % to, p[-1].distance_to(to) < 1.5, str(p[-1]))
	for h_0: String in c.S.chapters: for b: Dictionary in c.S.chapters[h_0].beats: for a: Array in b.do: if a[0] in ["say", "goal"]: if not T.has(a[2] if a[0] == "say" else a[1]) or a[0] == "say" and not T.has("who_" + a[1]): ok("REQ-374-words " + str(a), false)
	ok("REQ-372-manned", c.squads_of(1).filter(func(i: int) -> bool: return c.squads[i].has("slots")).size() == 3); run(c, 3.0); ok("REQ-374-begins", c.goal == "s1_g1" and c.clock_left("wine") > 100.0 and c.here("yu") and not c.officers.has("fei"))
	ok("REQ-372-a-captain", absf(c.life(c.officers.yu.i) - 620.0) < 1.0 and c.kind[c.officers.yu.i] == Sim.Kind.GENERAL and not c.offers(0, "ironwall") and c.squads[c.officers.yu.id].m.size() == 8)
	# the duel: read him well and he falls while the wine is warm
	c.send(c.officers.yu.id, Vector2(15, 42)); var k := 0
	while k < 60 * 140 and c.officers.xiong.state == "in":
		c.step(); k += 1; if not c.duel.is_empty() and c.duel.t == 5: c.choose((int(c.duel.his) + 1) % 3)
	ok("REQ-373-he-is-slain", c.officers.xiong.state == "dead" and c.here("yu"), "%.0f s, %d%% left" % [c.clock(), roundi(c.part("yu") * 100)]); run(c, 1.0); ok("REQ-375-while-the-wine-is-warm", c.feats.has("wine") and c.here("fei") and c.here("bei"))
	var z := Saga.thaw(c.freeze(), bal, conf); ok("REQ-374-kept", z is Saga and (z as Saga).goal == c.goal and (z as Saga).here("yu") and (z as Saga).done.size() == c.done.size()); run(z, 5.0)
	for w: String in ["yu", "fei", "bei"]: c.send(c.officers[w].id, Vector2({"yu": -2, "fei": 0, "bei": 2}[w], 28))
	run(c, 60.0); ok("REQ-374-he-comes", c.officers.has("bu")); k = 0
	while k < 60 * 200 and c.officers.bu.state == "in" and c.out == Camp.Out.RUN:
		c.step(); k += 1; if not c.duel.is_empty():
			if c.duel.t == 5: c.choose((int(c.duel.his) + 1) % 3)
			for w: String in ["yu", "fei", "bei"]: c.join(w)
		elif k % 120 == 0: for w: String in ["fei", "yu", "bei"]: if c.here(w): c.send(c.officers[w].id, c.at_of("bu"))
	ok("REQ-373-three-against-one", c.officers.bu.state == "gone" and c.feats.has("_three_bu"), "%s %.0f s bu %d%%" % [c.officers.bu.state, c.clock(), roundi(c.part("bu") * 100)]); run(c, 20.0)
	ok("REQ-374-engines", c.goal == "s1_g4" and c.squads_of(0).any(func(i: int) -> bool: return c.squads[i].u == "engine"))
	for h: Dictionary in c.halls.duplicate(): if h.get("tag", "") == "hulao_gate": c.strike_hall(h, 1e6, 0)
	run(c, 1.0); ok("REQ-374-the-other-gate-opens", c.goal == "s1_g5" and c.left_of("sishui_gate") == 0); for h: Dictionary in c.halls.duplicate(): if h.get("tag", "") == "hall": c.strike_hall(h, 1e6, 0)
	run(c, 0.1); ok("REQ-374-won", c.out == Camp.Out.WIN and c.medals() == 3, str([c.out, c.medals(), c.halls_of(1, "keep").size(), c.players[1].out]))
	# read him wrongly and it hurts; wounded, he comes back
	var e := mk(); run(e, 2.0); e.send(e.officers.yu.id, Vector2(15, 42)); k = 0
	while k < 60 * 200 and e.officers.yu.state == "in": e.step(); k += 1; if not e.duel.is_empty() and e.duel.t == 5: e.choose((int(e.duel.his) + 2) % 3)
	ok("REQ-373-read-wrongly", e.officers.yu.state == "hurt", str(e.part("xiong"))); run(e, 43.0); ok("REQ-372-comes-back", e.here("yu") and e.at_of("yu").distance_to(e.map.starts[0]) < 8.0)
	var f := mk(); run(f, 2.0); f._do(["men", 0, "fei", 0, 30]); var foe := f.muster(1, "spear", Vector2(1, 32)); run(f, 0.3); ok("REQ-372-feat", f.feat("fei") and f.daze.size() > 0 and not f.feat("fei")); ok("REQ-372-feat-sweeps", f.feat("yu")); run(f, 8.0); ok("REQ-372-they-fight", f.squads[foe].dead or f.squads[foe].m.size() < 6)
	var h_ := mk(); h_._do(["men", 0, "fei", 0, 30]); h_._do(["men", 0, "bei", 2, 30]); run(h_, 2.0); var v_: Dictionary = h_.officers.xiong; h_.send(h_.officers.yu.id, h_.at_of("xiong")); k = 0
	while k < 60 * 120 and h_.duel.is_empty():
		h_.step(); k += 1; if k % 60 == 0 and h_.rival_of("yu") != "": h_.call_out("yu")
	var id_ := h_.muster(0, "spear", Vector2(h_.duel.get("x", 0.0), h_.duel.get("d", 0.0))); run(h_, 2.2)
	ok("REQ-378-room-to-fight", not h_.duel.is_empty() and h_.squads[id_].m.all(func(i: int) -> bool: return Vector2(h_.x[i], h_.d[i]).distance_to(Vector2(h_.duel.x, h_.duel.d)) > 2.8), str(h_.duel.get("ids", [])))
	# the second chapter: Guandu
	var g := Saga.begin(bal, conf, "S2"); ok("REQ-376-the-land", g.left_of("mound") == 3 and g.left_of("wuchao") == 4 and not g.map.path(g.map.starts[0], Vector2(24, 74)).is_empty(), str([g.left_of("mound"), g.left_of("wuchao")]))
	k = 0; while k < 60 * 240 and g.here("he"):
		g.step(); k += 1
		if not g.duel.is_empty() and g.duel.t == 5: g.choose((int(g.duel.his) + 1) % 3)
		elif g.duel.is_empty() and k % 120 == 0 and g.here("liao"): g.send(g.officers.liao.id, g.at_of("he"))
	run(g, 2.0); ok("REQ-376-he-yields-the-field", g.officers.he.state == "gone" and g.goal == "s2_g2", "%.0f s" % g.clock()); ok("REQ-376-not-yet", not g.guise([g.officers.chu.id]))
	for h: Dictionary in g.halls.duplicate(): if h.get("tag", "") == "mound": g.strike_hall(h, 1e6, 0)
	run(g, 33.0); ok("REQ-376-the-plan", g.goal == "s2_g4" and g.ready("guise") and g.clock_left("grain") > 290.0, g.goal)
	var raid: int = g.officers.chu.id; var horse: Array = g.squads_of(0).filter(func(i: int) -> bool: return g.squads[i].u == "horse"); var who_: Array = [raid, g.officers.liao.id] + horse
	ok("REQ-376-other-colours", g.guise(who_) and not g.guise(who_)); for i: int in who_: g.send(i, Vector2(24, 74)); var hp0: float = g.whole(g.squads[raid]); k = 0
	while k < 60 * 60 and not g.feats.has("sly"): g.step(); k += 1
	ok("REQ-376-past-the-posts", g.feats.has("sly"), "%.0f s, %s" % [k / 60.0, g.centre(g.squads[raid])]); var s2: Saga = Camp.thaw(g.freeze(), bal, conf) as Saga; ok("REQ-376-kept", s2 != null and s2.plans == g.plans and s2.masked(s2.squads[raid]) == g.masked(g.squads[raid]))
	for h: Dictionary in g.halls: if h.get("tag", "") == "wuchao": for i: int in who_: g.storm(i, h)
	k = 0; while k < 60 * 240 and g.left_of("wuchao") == 4:
		g.step(); k += 1; if not g.duel.is_empty() and g.duel.t == 5: g.choose((int(g.duel.his) + 1) % 3)
	ok("REQ-376-the-stores-burn", g.left_of("wuchao") < 4 and not g.masked(g.squads[raid]), "%.0f s" % (k / 60.0)); for h: Dictionary in g.halls.duplicate(): if h.get("tag", "") == "wuchao": g.strike_hall(h, 1e6, 0)
	run(g, 17.0); ok("REQ-376-he-comes-over", g.feats.has("grain") and g.here("he") and g.officers.he.own == 0 and g.goal == "s2_g5", g.goal)
	for h: Dictionary in g.halls.duplicate(): if h.get("tag", "") == "hall": g.strike_hall(h, 1e6, 0)
	run(g, 0.1); ok("REQ-376-won", g.out == Camp.Out.WIN and g.medals() == 3, str([g.out, g.medals()]))
	var w_ := CampMap.new([20, 20], 2, 1, {"starts": [[0, 2], [0, 18]], "nodes": []}); w_.way.fill_solid_region(Rect2i(0, 0, 20, 20), false); w_.way.set_point_solid(Vector2i(10, 10), true); ok("REQ-381-no-corner-is-cut", not w_.free_line(Vector2(-0.05, 10.1), Vector2(0.9, 11.2)) and w_.free_line(Vector2(-0.5, 9.5), Vector2(3, 9.5)) and w_.free_line(Vector2(2, 3), Vector2(2, 3)))
	# the third chapter: one rider among a hundred thousand
	var y := Saga.begin(bal, conf, "S3"); ok("REQ-380-the-land", y.map.spans.size() > 15 and y.map.at(Vector2(10, 22)) == CampMap.G.WATER and y.map.path(Vector2(-6, 46), Vector2(-6, 12))[-1].distance_to(Vector2(-6, 12)) < 1.0, str(y.map.spans.size()))
	for to: Vector2 in [Vector2(9, 50), Vector2(-20, 55), Vector2(22, 70), Vector2(-4, 70), Vector2(12, 57), Vector2(14, 78)]: var p := y.map.path(Vector2(-6, 46), to); ok("REQ-380-open %s" % to, p[-1].distance_to(to) < 1.5, str(p[-1]))
	run(y, 2.0); var yn: int = y.officers.yun.id; ok("REQ-380-no-camp", y.goal == "s3_g1" and y.S.chapters.S3.bare and y.squads_of(0).size() == 1)
	var t_ := y.map.thicket(y.at_of("yun")); var hid := Saga.begin(bal, conf, "S3"); for q_: Dictionary in hid.squads: if q_.own == 1: hid._vanish(hid.squads.find(q_))
	hid.send(hid.officers.yun.id, t_); run(hid, 14.0); ok("REQ-380-horsemen-hide", hid.squads[hid.officers.yun.id].get("hid", false), str([t_, hid.at_of("yun")]))
	var pr: int = y.squads_of(1).filter(func(i: int) -> bool: return y.squads[i].has("round"))[0]; var at_ := y.centre(y.squads[pr]); run(y, 4.0); ok("REQ-380-patrols", y.centre(y.squads[pr]).distance_to(at_) > 2.0)
	_ride(y, "s3_g1", Vector2(9, 50), 60); ok("REQ-380-the-wounded-man", y.goal == "s3_g2" and y.here("gan"), "%s %.0f s %d%%" % [y.goal, y.clock(), roundi(y.part("yun") * 100)])
	_ride(y, "s3_g2", Vector2(-20, 55), 200); ok("REQ-380-freed", y.goal == "s3_g3" and y.officers.dao.state == "dead" and y.squads[y.officers.gan.id].has("ward"), "%s %.0f s %d%%" % [y.goal, y.clock(), roundi(y.part("yun") * 100)])
	var l_ := Camp.thaw(y.freeze(), bal, conf) as Saga; ok("REQ-380-kept", l_ != null and l_.goal == y.goal and l_.squads[l_.officers.gan.id].get("ward", "") == "yun" and l_.map.spans.size() == y.map.spans.size())
	_ride(y, "s3_g3", Vector2(-6, 24), 120); var held_ := Camp.thaw(y.freeze(), bal, conf) as Saga; held_.hp[held_.officers.yun.i] = 1.0; held_.rested(); var hp_ := held_.part("yun"); for z_ in 300: held_.step()
	ok("REQ-382-from-this-scene", hp_ > 0.7 and held_.goal == y.goal and held_.out == Camp.Out.RUN and held_.clock() > y.clock(), "%s %.0f%%" % [held_.goal, hp_ * 100])
	ok("REQ-380-over-the-bridge", y.goal == "s3_g8" and y.here("fei") and not y.squads_of(0).has(y.officers.gan.id), "%s %.0f s yun %d%% gan %d%%" % [y.goal, y.clock(), roundi(y.part("yun") * 100), roundi(y.part("gan") * 100)])
	if y.here("yun"): y.send(yn, Vector2(-6, 11)); run(y, 25.0)
	_ride(y, "s3_g8", Vector2(-26, 53), 90); ok("REQ-380-the-people", y.goal == "s3_g4", "%s %.0f s yun %d%%" % [y.goal, y.clock(), roundi(y.part("yun") * 100)]); _ride(y, "s3_g4", Vector2(12, 58), 40); if y.part("yun") < 0.8: _ride(y, "s3_g4", Vector2(-6, 12), 75)
	_ride(y, "s3_g4", Vector2(22, 71), 200); _ride(y, "s3_g5", Vector2(22, 71), 40); ok("REQ-380-the-child", y.goal == "s3_g6" and y.feats.has("_dou"), "%s %.0f s yun %d%% sword %s" % [y.goal, y.clock(), roundi(y.part("yun") * 100), y.feats.has("sword")])
	var near_ := func() -> int: return range(y.squads.size()).filter(func(id: int) -> bool: return y.squads[id].own == 1 and not y.squads[id].dead and y.led(id) == "" and y.centre(y.squads[id]).distance_to(y.at_of("yun")) < 11.0).size()
	y.muster(1, "spear", y.at_of("yun") + Vector2(0, -5)); var n0: int = near_.call(); y._do(["scatter", "yun", 11]); run(y, 5.0); ok("REQ-380-they-fall-back", n0 > 0 and near_.call() < n0, "%d to %d" % [n0, near_.call()])
	y.hp[y.officers.yun.i] = 1150.0; _ride(y, "s3_g6", Vector2(-6, 24), 200); ok("REQ-380-home", y.goal == "s3_g7" and y.squads_of(0) == [y.officers.fei.id], "%s %.0f s yun %d%%" % [y.goal, y.clock(), roundi(y.part("yun") * 100)])
	k = 0; while k < 60 * 120 and y.out == Camp.Out.RUN:
		y.step(); k += 1; if k % 60 == 0 and y.may_feat("fei"): y.feat("fei")
		if not y.duel.is_empty() and y.duel.t == 5: y.choose((int(y.duel.his) + 1) % 3)
	ok("REQ-380-three-cries", y.out == Camp.Out.WIN, "%.0f s fei %d%% feats %s" % [y.clock(), roundi(y.part("fei") * 100), y.feats.keys()])
	var x_ := Saga.begin(bal, conf, "S3"); run(x_, 2.0); x_.hurt(x_.officers.yun.i, 1e6, 0, 0, Sim.Kind.LIGHT); run(x_, 1.0); ok("REQ-380-if-he-falls", x_.out == Camp.Out.LOSE)
	# the fourth chapter: arrows out of the mist, a wind from the east, and fire
	var vi := Saga.begin(bal, conf, "S4"); run(vi, 2.0); var mine := func(k_: String) -> Array: return Fleet.afloat(vi, k_).map(func(b: Dictionary) -> int: return b.id)
	ok("REQ-386-the-river", vi.goal == "s4_g1" and mine.call("straw").size() == 6 and mine.call("war").size() == 15 and vi.map.at(Vector2(0, 45)) == CampMap.G.WATER and vi.map.at(Vector2(0, 17)) == CampMap.G.GRASS, str([vi.goal, vi.fleet.size()]))
	ok("REQ-387-keeps-to-the-water", Fleet.row(vi, mine.call("straw"), Vector2(0, 5)) and vi.fleet.all(func(b: Dictionary) -> bool: return vi.map.at(Vector2(b.tx, b.td)) == CampMap.G.WATER or b.own == 1))
	Fleet.row(vi, mine.call("straw"), Vector2(0, 53)); k = 0; var turned_ := 0
	while k < 60 * 115 and vi.goal == "s4_g1" and vi.out == Camp.Out.RUN:
		vi.step(); k += 1; var b0: Dictionary = Fleet.afloat(vi, "straw")[0]; if k % 30 == 0 and (b0.s0 if b0.face > 0 else b0.s1) >= minf(Fleet.FULL, (b0.s1 if b0.face > 0 else b0.s0) + 62.0): Fleet.turn(vi); turned_ += 1
	ok("REQ-387-a-hundred-thousand", vi.goal == "s4_g2" and turned_ >= 2 and Fleet.arrows(vi) >= 100000, "%d arrows, %.0f s, turned %d, left %.0f s, %d boats" % [Fleet.arrows(vi), vi.clock(), turned_, vi.clock_left("mist"), mine.call("straw").size()])
	var vi2 := Camp.thaw(vi.freeze(), bal, conf) as Saga; ok("REQ-387-kept", vi2 != null and Fleet.arrows(vi2) == Fleet.arrows(vi) and vi2.fleet.size() == vi.fleet.size())
	Fleet.row(vi, mine.call("straw"), Vector2(0, 27)); run(vi, 20.0); ok("REQ-386-home", vi.feats.has("straw") and vi.goal == "s4_g3" and vi.here("liang") and mine.call("straw").is_empty(), str([vi.goal, vi.feats.keys()]))
	var heavy_ := Saga.begin(bal, conf, "S4"); run(heavy_, 2.0); Fleet.row(heavy_, range(heavy_.fleet.size()), Vector2(0, 53)); run(heavy_, 75.0); ok("REQ-387-a-boat-that-never-turns-sinks", heavy_.out == Camp.Out.LOSE, "%.0f s" % heavy_.clock())
	k = 0; while k < 60 * 260 and vi.goal in ["s4_g3", "s4_g4"] and vi.out == Camp.Out.RUN:
		vi.step(); k += 1; if k % 60 != 0: continue
		for w: String in ["zhou", "ning"]: if vi.here(w) and vi.foes_by(w, 2.3).size() > 2: vi.feat(w)
		if not vi.duel.is_empty() and vi.duel.t >= 0 and vi.duel.t < 60: vi.choose((int(vi.duel.his) + 1) % 3)
		for id: int in vi.squads_of(0):
			var c_ := vi.centre(vi.squads[id]); var far_ := 1e9; var to_ := Vector2.INF; for e_: int in vi.squads_of(1): var p_ := vi.centre(vi.squads[e_]); if p_.y < 36.0 and p_.distance_to(c_) < far_: far_ = p_.distance_to(c_); to_ = p_
			if to_ != Vector2.INF and far_ > 3.0 and vi.squads[id].road.is_empty() and not vi.squads[id].has("ring"): vi.send(id, to_)
	ok("REQ-386-the-wind", vi.goal == "s4_g5" and vi.feats.has("_wind"), "%s %.0f s zhou %d%% liang %d%% %s" % [vi.goal, vi.clock(), roundi(vi.part("zhou") * 100), roundi(vi.part("liang") * 100), vi.feats.keys()])
	run(vi, 1.5); Fleet.row(vi, mine.call("fire"), Vector2(0, 55)); k = 0; while k < 60 * 120 and vi.goal == "s4_g5" and vi.out == Camp.Out.RUN:
		vi.step(); k += 1; for b: Dictionary in Fleet.afloat(vi, "fire"): if b.d > 48.5: Fleet.kindle(vi, [b.id])
	ok("REQ-387-the-chained-ships-burn", vi.goal == "s4_g6", "%s %.0f s blaze %s" % [vi.goal, k / 60.0, vi.feats.has("blaze")])
	ok("REQ-386-over-the-river", vi.at_of("zhou").y > 66.0 and not vi.map.shut(vi.at_of("zhou")) and vi.map.path(vi.at_of("zhou"), Vector2(0, 84))[-1].distance_to(Vector2(0, 84)) < 2.5, str(vi.at_of("zhou")))
	var vi3 := Camp.thaw(vi.freeze(), bal, conf) as Saga; ok("REQ-386-tents-kept", vi3.map.starts[0].y > 66.0)
	vi.hurt(vi.officers.cao.i, 1e6, 0, 0, Sim.Kind.LIGHT); run(vi, 0.1); ok("REQ-389-he-who-must-flee-is-not-cut-down", vi.officers.cao.state == "gone", vi.officers.cao.state); run(vi, 26.0); ok("REQ-386-won", vi.out == Camp.Out.WIN, str([vi.goal, vi.medals()]))
	var hh := Saga.begin(bal, conf, "S5"); var hm := hh.map; ok("REQ-390-hills-stand", hm.up(-17, 50) > 3.2 and hm.up(13, 80) > 4.2 and hm.up(-4, 18) < 0.01, str([hm.up(-17, 50), hm.up(13, 80), hm.up(-4, 18)]))
	for to: Vector2 in [Vector2(-17, 50), Vector2(13, 78)]: var pt: Array = hm.path(hm.starts[0] + Vector2(0, 4), to); ok("REQ-390-a-way-up %s" % to, pt[-1].distance_to(to) < 1.5)
	run(hh, 2.0); var lo_: int = hh.squads[hh.squads_of(0)[0]].m[0]; var hi_: int = hh.squads[hh.officers.shang.id].m[0]; hh.x[hi_] = -17.0; hh.d[hi_] = 50.0; ok("REQ-390-the-higher-strikes-harder", hh.above(hi_, lo_) > 1.2 and hh.above(lo_, hi_) < 0.85, str([hh.above(hi_, lo_), hh.above(lo_, hi_)]))
	var hc := Saga.begin(bal, conf, "S5"); var ht := 0
	while hc.out == Camp.Out.RUN and ht < 60 * 900:
		hc.step(); ht += 1
		if not hc.duel.is_empty():
			if hc.duel.t == 5: hc.choose((int(hc.duel.his) + 1) % 3)
			continue
		if ht % 60 == 0 and hc.goal_at != Vector2.INF:
			for id: int in hc.squads_of(0): var q: Dictionary = hc.squads[id]; if hc.centre(q).distance_to(hc.goal_at) > 4.0 and q.road.is_empty() and q.aim < 0: hc.send(id, hm.near_open(hc.goal_at))
			if hc.may_feat("zhong"): hc.feat("zhong")
	ok("REQ-391-dingjun-from-end-to-end", hc.out == Camp.Out.WIN and ["night", "top", "siege", "red", "slain", "yun", "won"].all(func(b: String) -> bool: return hc.done.has(b)), "%d s %s" % [ht / 60, hc.feats.keys()])
	var yc := Saga.begin(bal, conf, "S6"); var ym := yc.map; var yt := 0 # fire to the camps, and out of the stones behind the old man (PG-REQ-394 to 396)
	while yc.out == Camp.Out.RUN and yt < 60 * 900:
		yc.step(); yt += 1
		if not yc.duel.is_empty():
			if yc.duel.t == 5: yc.choose((int(yc.duel.his) + 1) % 3)
			continue
		if yt % 60 != 0 or yc.goal in ["s6_g1", "s6_g2", "s6_g9"]: continue
		var yto := yc.goal_at
		if yc.goal == "s6_g3": for h: Dictionary in yc.halls: if h.get("tag", "") == "tun" and int(h.get("alight", 0)) < yc.tick: yto = Vector2(h.x, h.d); break
		if yto == Vector2.INF: continue
		for id: int in yc.squads_of(0):
			if yc.goal in ["s6_g6", "s6_g7", "s6_g8"] and yc.led(id) != "xun": continue
			if yc.led(id) == "xun" and yc.goal == "s6_g4": # as a player would: the commander goes behind his men, and back when he is hurt
				var me_ := yc.at_of("xun"); var hurt_: bool = yc.hp[yc.officers.xun.i] < 400.0; var van_ := Vector2.INF
				for o_: int in yc.squads_of(0): if o_ != id and not yc.squads[o_].u in ["hands", "cart"]: var mate_ := yc.centre(yc.squads[o_]); if van_ == Vector2.INF or mate_.distance_to(yto) < van_.distance_to(yto): van_ = mate_
				if van_ != Vector2.INF and (hurt_ or me_.distance_to(yto) < van_.distance_to(yto) + 5.0): yc.order(id, ym.near_open(me_ + (me_ - yto).normalized() * (8.0 if hurt_ else 2.0))); continue
			var q: Dictionary = yc.squads[id]; if yc.centre(q).distance_to(yto) > (4.0 if yc.goal < "s6_g6" else 0.8) and (q.road.is_empty() or yc.goal == "s6_g5" and not q.has("slip")) and (q.aim < 0 or yc.goal == "s6_g5"): yc.order(id, ym.near_open(yto))
			if yc.goal == "s6_g3" and yc.centre(q).distance_to(yto) < 7.0: yc.torch_grass(id)
		for w: String in ["xun", "tai"]: if yc.may_feat(w) and not yc.foes_by(w, 3.0).is_empty(): yc.feat(w)
	ok("REQ-394-the-camps-burn", yc.left_of("tun") == 0 and yc.feats.has("blaze6")); ok("REQ-396-yiling-from-end-to-end", yc.out == Camp.Out.WIN and ["night", "driven", "zilong", "old", "out6"].all(func(b: String) -> bool: return yc.done.has(b)), "%d s %s" % [yt / 60, yc.feats.keys()])
	var yg := Saga.begin(bal, conf, "S6"); yg.guide = "tai"; yg.enlist("tai", 0, Vector2(18, 60)); var yh := yg.part("xun"); for yz in 120: yg.step()
	ok("REQ-395-lost-without-a-guide", yg.part("xun") < yh and yg.feats.has("_cut"), str(yg.part("xun")))
	for pn: String in ["S1", "S2"]: # places in the story (PG-REQ-436)
		var pc := Saga.begin(bal, conf, pn); var good: bool = pc.posts.size() == 2
		for o: Dictionary in pc.posts: var v := Vector2(o.x, o.d); good = good and pc.halls.all(func(h: Dictionary) -> bool: return Vector2(h.x, h.d).distance_to(v) > 5.0) and pc.map.path(pc.map.starts[0] + Vector2(0, 5), v)[-1].distance_to(v) < 2.2
		ok("REQ-436-in-reach-" + pn, good, str(pc.posts.size()))
		var st0: float = pc.players[0].stock[2]; var sq := pc.muster(0, "spear", Vector2(pc.posts[0].x, pc.posts[0].d - 1.5)); for z5 in 60 * 14: pc.step()
		ok("REQ-436-ours-who-stand-there-" + pn, pc.posts[0].own == 0 and pc._came({"post": "store"}) and not pc._came({"post": "fire"}), str([pc.posts[0].own, st0]))
		for q5: Dictionary in pc.squads: if q5.own == 1: q5["stay"] = true
		pc._vanish(sq); pc._men_at([1, "spear", pc.posts[0].x + 5.0, pc.posts[0].d + 8.0, "seize"]); var sz: int = pc.squads.size() - 1
		for z5 in 60 * 40: pc.step()
		ok("REQ-436-they-take-it-back-" + pn, pc.posts[0].own == 1 or pc.squads[sz].dead, str([pc.posts[0].own, pc.squads[sz].dead])); var pb := Camp.thaw(pc.freeze(), bal, conf) as Saga; ok("REQ-436-kept-" + pn, pb != null and pb.posts.size() == 2 and pb.posts[0].own == pc.posts[0].own)
		pc.posts.clear(); ok("REQ-436-old-saves-" + pn, not pc._came({"places": true}) and not pc._came({"post": "store"}))
	var kept_up := 0 # a captain is never held up by his own men who stand about (PG-REQ-437): the way on which a squad of bows used to stop him for good
	for off_ in 3:
		var ph := mk(); ph._do(["men", 0, "fei", 0, 30]); ph._do(["men", 0, "bei", 2, 30]); run(ph, 2.0 + off_ * 0.5); ph.send(ph.officers.yu.id, ph.at_of("xiong")); run(ph, 12.0); kept_up += int(ph.at_of("yu").y < 28.0)
	ok("REQ-437-not-held-by-his-own", kept_up == 0, str(kept_up))
	print("SAGA failed ", bad); quit(mini(bad, 1))
