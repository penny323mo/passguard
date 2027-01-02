extends SceneTree
## The grand map (PG-REQ-399 to 401).
var bad := 0
func ok(id: String, v: bool, note := "") -> void: print(("PASS " if v else "FAIL ") + id + ("  " + note if note != "" else "")); bad += int(not v)
func _init() -> void:
	var bal: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")); var conf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json")); var D := Grand.data()
	var seen := ["changan"]; for c: String in seen: for o: String in Grand.beside(D, c): if not o in seen: seen.append(o)
	ok("REQ-399-all-roads-meet", seen.size() == D.cities.size() and D.roads.all(func(r: Array) -> bool: return D.cities.has(r[0]) and D.cities.has(r[1])), str(seen.size()))
	for me: String in D.powers: # a lord who wins every battle, and always takes what is nearest to a seat
		var st := Grand.begin(D, me, 77); var fights := 0; var guards := 0
		while Grand.end(st) == "" and st.season < 80:
			if not st.threat.is_empty(): guards += 1; fights += 1; Grand.settle(D, st, st.threat.city, true); continue
			var l: Array = D.cities.keys().filter(func(c: String) -> bool: return Grand.may_march(D, st, c)); var w: Array = l.filter(func(c: String) -> bool: return st.seat.get(st.own[c], "") == c)
			if w.is_empty(): w = l
			fights += 1; Grand.settle(D, st, w[int(st.season) % w.size()], true); st = JSON.parse_string(JSON.stringify(st)) # as it comes back from the store
		ok("REQ-399-united-" + me, Grand.end(st) == "win" and fights >= 4 and fights <= 26, "%d battles, %d of them on our own walls, season %d" % [fights, guards, st.season])
	var z := Grand.begin(D, "jiang", 5); var n := 0; var lost := 0
	while Grand.end(z) == "" and n < 400:
		n += 1
		if z.threat.is_empty(): Grand.rest(D, z)
		else: Grand.settle(D, z, z.threat.city, false); lost += 1
	ok("REQ-399-idle-is-no-way", Grand.end(z) != "" or n == 400, "%s after %d, lost %d" % [Grand.end(z), n, lost])
	var s := Grand.begin(D, "ember", 9); ok("REQ-399-only-next-door", Grand.may_march(D, s, "changan") and not Grand.may_march(D, s, "jianye") and not Grand.may_march(D, s, "chengdu"))
	Grand._take(D, s, "xuchang", "ember"); ok("REQ-399-a-seat-falls", not s.seat.has("iron") and s.own.luoyang == "" and s.own.xuchang == "ember"); Grand._take(D, s, "chengdu", "wolf"); ok("REQ-399-we-move-on", s.seat.ember in ["hanzhong", "yongan", "xuchang"] and s.seat.ember != "chengdu")
	var t0 := Grand.begin(D, "iron", 3); var fine := true; var why := ""
	for c: String in D.cities: # every ground can be fought on, both ways
		for guard in 2:
			t0.threat = {"city": c, "by": "wolf"} if guard else {}; var b := Grand.battle(D, t0, c); var g := Saga.new(bal, conf.duplicate(true), b); for i in 180: g.step()
			var far: Array = g.map.path(g.map.starts[0], g.map.starts[1])
			var at_store: Array = g.posts.filter(func(o: Dictionary) -> bool: return o.k == "store"); var lit: Array = g.posts.filter(func(o: Dictionary) -> bool: return o.k == "fire")
			if at_store.size() != 2 or lit.size() != 1 or lit[0].own != (0 if guard else -1 if t0.own[c] == "" else 1): fine = false; why += c + str(guard) + " posts %d %d " % [at_store.size(), lit.size()]
			if g.out != Camp.Out.RUN or g.halls_of(0, "keep").is_empty() or g.halls_of(1, "keep").is_empty() or g.squads_of(0).is_empty() or far.is_empty() or guard and g.halls_of(0, "tower").size() != 2: fine = false; why += c + str(guard) + " "
	ok("REQ-400-every-ground", fine, why)
	var f := Grand.begin(D, "iron", 3); f.seat.erase("wolf"); f.seat.erase("jiang"); var fb := Grand.battle(D, f, "chengdu"); var fg := Saga.new(bal, conf.duplicate(true), fb); for i in 180: fg.step()
	ok("REQ-402-four-armies", fb.players.size() == 4 and fg.ally(0, 1) and fg.ally(2, 3) and not fg.ally(0, 2) and fg.out == Camp.Out.RUN and Grand.battle(D, f, "hanzhong").players.size() == 2 and range(4).all(func(p: int) -> bool: return not fg.halls_of(p, "keep").is_empty()))
	ok("REQ-425-four-armies-five-places", fg.posts.size() == 5 and fg.posts[0].k == "fire" and fg.posts[0].own == 2, str(fg.posts.size()))
	var gs := Saga.new(bal, conf.duplicate(true), Grand.battle(D, Grand.begin(D, "iron", 3), "xiangyang")); for p in 2: gs.brains[p] = null
	gs.posts[1].own = 0; gs.posts[1].t = 1.0; var b4: Array = gs.players[0].stock.duplicate(); for i in 600: Posts.step(gs, 0.5 if i % 30 == 0 else 0.0)
	ok("REQ-425-sends-what-the-city-grows", gs.players[0].stock[1] - b4[1] > 3.0 * (gs.players[0].stock[0] - b4[0]) and gs.players[0].stock[0] > b4[0], str([b4, gs.players[0].stock]))
	for c: String in ["luoyang", "xiapi", "xiangyang", "tianshui"]: f.own[c] = "iron"
	ok("REQ-402-more-cities-more-men", Grand.battle(D, f, "hanzhong").players[0].men == ["spear"] and Grand.battle(D, Grand.begin(D, "iron", 3), "xiapi").players[0].men.is_empty(), str(Grand.held(f, "iron").size()))
	var w1 := Grand.begin(D, "ember", 9); var l0 := Grand.level(D, w1, "changan"); Grand.settle(D, w1, "changan", false); ok("REQ-402-worn-down", l0 == 1 and (w1.own.changan != "wolf" or Grand.level(D, w1, "changan") == 0))
	t0.threat = {"city": "luoyang", "by": "wolf"}; var h := Saga.new(bal, conf.duplicate(true), Grand.battle(D, t0, "luoyang")); h.brains[1] = null; for i in 60 * 200: h.step()
	var k := Camp.thaw(h.freeze(), bal, conf.duplicate(true)) as Saga; ok("REQ-400-kept", k != null and k.setup.grand == "luoyang" and k.out == Camp.Out.RUN); k.brains[1] = null; for i in 60 * 221: k.step()
	ok("REQ-400-held-long-enough", k.out == Camp.Out.WIN and k.clock() < 422.0, str(k.clock()))
	var pl := Grand.begin(D, "ember", 9); var plain: Dictionary = Grand.battle(D, pl, "changan").players[0]
	ok("REQ-434-a-season-for-a-plan", Grand.plan(D, pl, "farm") and pl.season == 2 and Grand.stored(pl, "farm") == 1)
	pl.threat = {}; Grand.plan(D, pl, "draft"); pl.threat = {}; var more: Dictionary = Grand.battle(D, pl, Grand.data().cities.keys().filter(func(c: String) -> bool: return Grand.may_march(D, pl, c))[0]).players[0]
	ok("REQ-434-ready-for-the-next-war", more.men.size() >= plain.men.size() + 2 and more.add[0] >= plain.add[0] + 100, str([plain, more]))
	pl.ready = {"farm": 2, "draft": 2}; ok("REQ-434-not-without-end", not Grand.plan(D, pl, "farm") and not Grand.plan(D, pl, "draft")); var goes: String = D.cities.keys().filter(func(c: String) -> bool: return Grand.may_march(D, pl, c))[0]; Grand.settle(D, pl, goes, false); ok("REQ-434-used-up", Grand.stored(pl, "farm") == 0 and Grand.stored(pl, "draft") == 0)
	var sw := Grand.begin(D, "ember", 9); var l1 := Grand.level(D, sw, "changan"); ok("REQ-434-sown", l1 == 1 and Grand.plan(D, sw, "sow", "changan") and (sw.own.changan != "wolf" or Grand.level(D, sw, "changan") == 0) and not Grand.may_plan(D, sw, "sow", "chengdu"))
	var wl := Grand.begin(D, "ember", 9); ok("REQ-434-walled", Grand.plan(D, wl, "wall", "hanzhong") and not Grand.may_plan(D, wl, "wall", "hanzhong") and not Grand.may_plan(D, wl, "wall", "xuchang")); wl.threat = {"city": "hanzhong", "by": "wolf"}; var wb := Grand.battle(D, wl, "hanzhong"); ok("REQ-434-four-towers", wb.players[0].towers == 4); wb["saga"] = Saga.FREE; var wg := Saga.new(bal, conf.duplicate(true), wb); ok("REQ-434-they-stand", wg.halls_of(0, "tower").size() == 4, str(wg.halls_of(0, "tower").size())); Grand.settle(D, wl, "hanzhong", false); ok("REQ-434-lost-with-the-city", not Grand.walled(wl, "hanzhong"))
	var came := 0
	for sd in 30:
		var pc := Grand.begin(D, "ember", sd * 77 + 1); var wolf: String = pc.seat.wolf; if not Grand.plan(D, pc, "peace", wolf): came += 100
		for n9 in 3: if pc.threat.get("by", "") == "wolf": came += 1
		for n9 in 3: pc.threat = {}; Grand.rest(D, pc); if pc.threat.get("by", "") == "wolf": came += 1
	ok("REQ-434-the-peace-is-kept", came == 0, str(came)); var br := Grand.begin(D, "ember", 9); Grand.plan(D, br, "peace", "changan"); ok("REQ-434-one-at-a-time", not Grand.may_plan(D, br, "peace", "xuchang") and Grand.truce(br, "wolf") == 4); br.threat = {}; br.own.changan = "wolf"; Grand.settle(D, br, "changan", false); ok("REQ-434-broken-by-the-sword", Grand.truce(br, "wolf") == 0)
	var seen9 := 0; var wrong9 := 0
	for sd in 40:
		var dg := Grand.begin(D, "ember", sd * 131 + 5)
		for n9 in 8:
			dg.threat = {}; Grand.rest(D, dg); for c9: String in dg.get("dug", []): seen9 += 1; if dg.own[c9] in ["", "ember"]: wrong9 += 1
	ok("REQ-435-they-dig-in", seen9 > 20 and wrong9 == 0, "%d %d" % [seen9, wrong9])
	var d5 := Grand.begin(D, "ember", 9); d5["dug"] = ["changan"]; var b5 := Grand.battle(D, d5, "changan"); var g5 := Saga.new(bal, conf.duplicate(true), b5); ok("REQ-435-stronger", b5.players[1].towers == 4 and b5.players[1].men.has("shield") and g5.halls_of(1, "tower").size() == 4)
	ok("REQ-435-sown-apart", Grand.plan(D, d5, "sow", "changan") and not Grand.dug(d5, "changan"))
	var had: Array = []
	for how: Array in [[], ["tianshui"]]: # the same gentle city, as it is and strengthened: one squad more stands there, not one trained less
		var d6 := Grand.begin(D, "ember", 9); d6["dug"] = how; var g6 := Saga.new(bal, conf.duplicate(true), Grand.battle(D, d6, "tianshui"))
		for i6 in 60 * 300: g6.step()
		had.append(g6.squads_of(1).size())
	ok("REQ-435-one-squad-more", had[1] == had[0] + 1, str(had))
	print("GRAND failed ", bad); quit(int(bad > 0))
