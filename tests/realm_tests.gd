extends SceneTree
## Rules of the strategy mode (PG-REQ-172 to 177).
var conf: Dictionary; var bad := 0
func ok(id: String, v: bool, note := "") -> void: print(("PASS " if v else "FAIL ") + id + ("  " + note if note != "" else "")); bad += int(not v)
func mk(quiet := true, foe := "boom") -> Realm:
	var r := Realm.new(conf, 5, foe)
	if quiet: r.brain.next = 1e9
	return r
func run(r: Realm, t: float) -> void: for i in int(t * 60): r.step(); r.events.clear()
func clear(r: Realm) -> void: for q: Dictionary in r.squads: for i: int in q.m.duplicate(): r._release(i)
func duel(a: int, b: int) -> int: ## what is left when two squads meet: above zero the first has won
	var r := mk(); clear(r); r.step(); for s in 2: r.side[s].cd = 1e9
	var p := r.muster(0, a); var q := r.muster(1, b); for i: int in r.squads[p].m: r.d[i] = 6.0
	for i: int in r.squads[q].m: r.d[i] = 12.0
	r.send(p, Vector2(0, 7.0)); r.send(q, Vector2(0, 7.0)); run(r, 45.0); return r.live_friend - r.live_foe
func _init() -> void:
	conf = JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")); _economy(); _war(); _ground(); _lord(); _caravan(); _grass(); _fire(); _skies(); _tidings_(); _weatherwise(); _sundown(); _written(); _reeds_(); _smithy(); _pincer(); _bell(); _steely(); _gallop(); _storm(); _match()
	print("REALM %d failed" % bad); quit(int(bad > 0))
func _economy() -> void:
	var r := mk(); var f: float = r.side[0].stock[0]; run(r, 20.0); ok("REQ-172-peasants-fill-the-store", r.side[0].stock[0] > f + 15.0 and r.side[0].stock[1] > 140 and absf(r.side[0].mined - r.side[1].mined) < 3.0, "%.0f %.0f" % [r.side[0].mined, r.side[1].mined])
	var had: Array = r.side[0].stock.duplicate(); var a := r.train(0, "light"); var paid: bool = had[0] - r.side[0].stock[0] == 60.0; var n0 := r.count(0); run(r, 9.2); ok("REQ-173-a-squad-is-paid-for-and-comes", a == "" and paid and r.count(0) == n0 + 1)
	ok("REQ-173-no-age-no-guards", r.train(0, "guard") == "age"); r.side[0].stock = [0.0, 0.0, 0.0]; ok("REQ-173-no-food-no-men", r.train(0, "peasant") == "food")
	r.side[0].stock = [900.0, 900.0, 900.0]; r.train(0, "light"); r.train(0, "light"); var m: float = r.side[0].stock[0]; ok("REQ-173-called-off-and-paid-back", r.cancel(0, "light") and r.side[0].stock[0] == m + 60.0)
	ok("REQ-174-one-landmark-of-two", r.rise(0, "foundry") == "age" and r.rise(0, "market") == "" and r.rise(0, "tower") == "age"); run(r, 18.5); ok("REQ-174-a-new-age", r.side[0].age == 2 and r.has(0, "market") and r.why_not_train(0, "guard") == "")
	var p: int = r.squads.find_custom(func(q: Dictionary) -> bool: return q.side == 0 and q.kind == Sim.Kind.PEASANT and q.node == 0); r.send(p, Vector2(r.nodes[2].x, r.nodes[2].d)); ok("REQ-172-peasants-change-work", r.squads[p].node == 2); r.send(p, Vector2(0, 4)); ok("REQ-172-and-can-be-called-away", r.squads[p].node == -1)
	r = mk(); r.side[0].stock = [9000.0, 9000.0, 9000.0]; for i in 60: r.train(0, "peasant"); r.train(0, "light"); run(r, 9.0)
	ok("REQ-173-no-more-than-the-most", r.count(0) + r.waiting(0) == int(conf.most) and r.crew(0) <= 9 and r.crew(1) <= 9)
func _war() -> void:
	var K := Sim.Kind; var l := {"spears-stop-horse": duel(K.LIGHT, K.LANCER), "horse-rides-down-archers": duel(K.LANCER, K.ARCHER), "archers-thin-spears": duel(K.ARCHER, K.LIGHT), "shields-walk-through-arrows": duel(K.GUARD, K.ARCHER)}
	for k: String in l: ok("REQ-175-" + k, l[k] > 0, str(l[k]))
	var r := mk(); clear(r); var q := r.muster(0, K.LIGHT); r.send(q, Vector2(2.0, 8.0)); run(r, 14.0); ok("REQ-176-a-squad-goes-where-it-is-sent", r.centre(q).distance_to(Vector2(2.0, 7.8)) < 0.5, str(r.centre(q)))
	var e := r.muster(1, K.LANCER); for i: int in r.squads[e].m: r.x[i] = 2.0; r.d[i] = 9.0
	r.send(e, Vector2(2, 8)); run(r, 1.0); r.send(q, Vector2(-3, 3)); run(r, 1.2); ok("REQ-176-it-can-break-off", r.centre(q).y < 7.5 or r.squads[q].dead, str(r.centre(q)))
	r = mk(); clear(r); r.send(r.muster(0, K.CATAPULT), Vector2(0, 23.4)); for gq in 3: r.send(r.muster(0, K.GUARD), Vector2(gq - 1, 23.9))
	var h: float = r.side[1].hp; run(r, 60.0); ok("REQ-177-walls-fall-to-engines", r.side[1].hp < h - 700.0, "%.0f" % r.side[1].hp)
	r.side[1].hp = 20.0; run(r, 8.0); ok("REQ-177-a-fallen-keep-ends-it", r.out == Realm.Out.WIN and r.why == "keep")
func _ground() -> void:
	var r := mk(); clear(r); for z: Dictionary in r.sites: r.send(r.muster(0, Sim.Kind.LIGHT), Vector2(z.x, z.d + 0.2)); 
	run(r, 24.0); var held: bool = r.sites.all(func(z: Dictionary) -> bool: return z.own == 0); var g: float = r.side[0].stock[2]; run(r, 5.0); ok("REQ-177-ground-is-taken-and-pays", held and r.side[0].stock[2] > g + 12.0); run(r, 102.0); ok("REQ-177-early-on-ground-does-not-win", r.out == Realm.Out.RUN and r.hold[0] == 0.0); r.tick = int(float(conf.site.from) * 60); run(r, 101.0); ok("REQ-177-all-three-held-late-wins", r.out == Realm.Out.WIN and r.why == "sites")
	var v := Realm.new(conf, 5, "boom", "ford"); v.brain.next = 1e9; var men := v.muster(0, Sim.Kind.LIGHT); v.send(men, Vector2(0, 17.2)); for i in v.n: if v.foe[i] == 1: v.alive[i] = 0
	var wet := 0; var crossed := false
	for t in 60 * 30:
		v.step(); v.events.clear(); v.notes.clear()
		for i in v.n: if v.alive[i] and absf(v.d[i] - 14.0) < 0.6 and v._shallow(v.x[i]) == INF: wet += 1
	crossed = v.centre(men).distance_to(Vector2(0, 17.2)) < 1.0; ok("REQ-186-round-by-the-ford", crossed and wet == 0, "%s wet %d" % [v.centre(men), wet])
	v = Realm.new(conf, 5, "boom", "ford"); v.brain.next = 1e9; var bow := v.muster(0, Sim.Kind.ARCHER); var pike := v.muster(1, Sim.Kind.LIGHT); v.send(bow, Vector2(2, 12.9)); v.send(pike, Vector2(2, 15.4)); for t in 60 * 22: v.step()
	ok("REQ-186-bows-reach-over-the-water", v.side[1].lost > 0 and v.side[0].lost == 0, "lost %d / %d" % [v.side[0].lost, v.side[1].lost])
	v = Realm.new(conf, 5, "boom", "ford"); var line2 := Realm.thaw(v.freeze(), conf); ok("REQ-186-kept-with-its-land", line2 != null and line2.land == "ford" and line2.sites.size() == 2 and not line2.river.is_empty())
	v = Realm.new(conf, 9, "wall", "ford"); var me := RealmBrain.new(0, "boom")
	while v.out == Realm.Out.RUN: me.step(v); v.step(); v.events.clear(); v.notes.clear()
	ok("REQ-186-a-whole-war-by-the-river", v.out != Realm.Out.RUN and v.side[0].made > 8 and v.side[1].made > 8, "%s by %s at %d s, made %d %d" % [Realm.Out.keys()[v.out], v.why, v.clock(), v.side[0].made, v.side[1].made])
	var w := Realm.new(conf, 7, "boom"); w.brain.next = 1e9; var z1 := w.muster(0, Sim.Kind.LIGHT); w.send(z1, Vector2(0, 8.0)); for t in 60 * 3: w.step()
	w.send(z1, Vector2(0.3, 8.0)); ok("REQ-187-the-same-order-again-costs-nothing", w.squads[z1].rush <= 0.0); w.send(z1, Vector2(0, 4.0)); ok("REQ-187-a-new-order-is-obeyed-at-once", w.squads[z1].rush > 0.0)
	var ez := Realm.new(conf, 7, "boom", "vale", 0); var eq := Realm.new(conf, 7, "boom"); ez.brain.next = 1e9; eq.brain.next = 1e9
	for t in 60 * 40: ez.step(); eq.step()
	ok("REQ-188-easy-foe-gathers-less", absf(ez.side[1].mined / eq.side[1].mined - 0.65) < 0.03 and absf(ez.side[0].mined - eq.side[0].mined) < 1.0, "%.2f" % (ez.side[1].mined / eq.side[1].mined)); ok("REQ-188-level-is-kept", Realm.thaw(ez.freeze(), conf).brain.level == 0)
	var po := Realm.new(conf, 7, "boom"); po.brain.next = 1e9
	for q: Dictionary in po.squads: if q.side == 0 and q.kind == Sim.Kind.PEASANT: for i: int in q.m: po.hurt(i, 9e9, po.x[i], po.d[i] + 1.0, -1)
	po.side[0].stock = [5.0, 5.0, 5.0]; for t in 60 * 11: po.step()
	ok("REQ-189-a-ruined-side-gets-peasants", po.count(0, Sim.Kind.PEASANT) == 1, "%d" % po.count(0, Sim.Kind.PEASANT)); for t in 60 * 12: po.step()
	ok("REQ-189-only-one-and-it-earns", po.count(0, Sim.Kind.PEASANT) == 1 and po.side[0].mined > 0.0 and po.side[0].stock[0] < 60.0)
	var sg := Realm.new(conf, 7, "boom"); sg.brain.next = 1e9; sg.tick = 60 * int(sg.R.site.siege) - 60; for z: Dictionary in sg.sites: z.own = 0; z.take = 1.0
	sg.step(); sg.batter(1, 100.0, Sim.Kind.LIGHT, 0, 15); var h1: float = sg.R.keep.hp - sg.side[1].hp; for t in 70: sg.step()
	var h2: float = sg.side[1].hp; sg.batter(1, 100.0, Sim.Kind.LIGHT, 0, 15); ok("REQ-190-a-keep-with-no-ring-is-under-siege", sg.side[1].shut and not sg.side[0].shut and absf(h2 - sg.side[1].hp - 2.0 * h1) < 0.01)
	sg.sites[0].own = -1; for t in 8: sg.step()
	ok("REQ-190-one-ring-back-lifts-it", not sg.side[1].shut)
	var gu := mk(false); clear(gu); gu.tick = 60 * 250; for z: Dictionary in gu.sites: z.own = 0; z.take = 1.0
	gu.side[1].stock = [0.0, 0.0, 0.0]; for q in 5: gu.muster(0, Sim.Kind.GUARD)
	run(gu, 12.0); ok("REQ-202-not-at-once", gu.out == Realm.Out.RUN); run(gu, 25.0); ok("REQ-202-a-broken-foe-gives-up", gu.out == Realm.Out.WIN and gu.why == "yield", gu.why)
	for m: String in ["tower", "foundry", "drill", "market"]: # the four arts of war
		var ar := mk(); clear(ar); ok("REQ-203-none-without-its-landmark-" + m, ar.cast(0, m, Vector2(0, 14)) == "age"); ar.side[0].arts[m] = 0.0; var own := m == "market"; var e := ar.muster(0 if own else 1, Sim.Kind.GUARD); var full := 0.0
		for i: int in ar.squads[e].m: ar.x[i] = 0.2 * (i % 3); ar.d[i] = 14.0; ar.squads[e].gx = 0.0; ar.squads[e].gd = 14.0; if own: ar.hp[i] = 40.0
		for i: int in ar.squads[e].m: full += ar.hp[i]
		ok("REQ-203-is-cast-" + m, ar.cast(0, m, Vector2(0.2, 14)) == "" and ar.cast(0, m, Vector2(0, 14)) == "cool"); run(ar, 0.9); var was := 0.0; for i: int in ar.squads[e].m: was += ar.hp[i]
		run(ar, 3.5); var now := 0.0; for i: int in ar.squads[e].m: now += ar.hp[i]
		ok("REQ-203-warns-then-works-" + m, was == full and (now > full * 1.3 if own else now < full * 0.85), "%.0f %.0f %.0f" % [full, was, now])
	var sn := Realm.new(conf, 5, "wall", "snow"); var mate := RealmBrain.new(0, "boom"); var fair_ := true
	for z: Dictionary in sn.sites: fair_ = fair_ and sn.sites.any(func(o: Dictionary) -> bool: return is_equal_approx(o.x, -float(z.x)) and is_equal_approx(o.d, sn.LONG - float(z.d)))
	ok("REQ-204-four-rings-alike-for-both", sn.sites.size() == 4 and fair_); while sn.out == Realm.Out.RUN and sn.clock() < 725.0: mate.step(sn); sn.step(); sn.events.clear()
	ok("REQ-204-a-whole-war-in-the-snow", sn.out != Realm.Out.RUN, "%s by %s at %.0f s" % [Realm.Out.keys()[sn.out], sn.why, sn.clock()])
	var bw := mk(); clear(bw); for q in 4: bw.muster(1, Sim.Kind.GUARD)
	bw.muster(0, Sim.Kind.LIGHT); bw.tick = 60 * 70; run(bw, 1.5); ok("REQ-205-the-weaker-side-is-braced", bw.side[0].brace and not bw.side[1].brace and bw.price(0, "light")[0] == 45.0 and bw.price(1, "light")[0] == 60.0)
	for q in 5: bw.muster(0, Sim.Kind.GUARD)
	run(bw, 1.5); ok("REQ-205-until-it-stands-again", not bw.side[0].brace)
	var al := mk(); clear(al); al.step(); al.muster(0, Sim.Kind.LIGHT); al.send_all(0, Vector2(4.3, 12.6)); ok("REQ-206-the-horn-reaches-the-side-rings", absf(al.squads[-1].gx - 4.3) < 0.11, "%.2f" % al.squads[-1].gx)
	var gone := []; var left := []
	for tall in [false, true]: # one ring, with and without a watchtower, against the same squad
		var fo := mk(); clear(fo); fo.side[0].stock = [0.0, 500.0, 0.0]; var z: Dictionary = fo.sites[1]; ok("REQ-201-only-on-ground-that-is-held", fo.fort(0, 1) == "own"); z.own = 0; z.take = 1.0
		if tall: ok("REQ-201-is-paid-for", fo.fort(0, 1) == "" and fo.side[0].stock[1] == 410.0 and fo.fort(0, 1) == "own"); run(fo, 8.0); ok("REQ-201-is-finished", z.fort == 1.0)
		var e := fo.muster(1, Sim.Kind.GUARD); for i: int in fo.squads[e].m: fo.x[i] = z.x; fo.d[i] = z.d + 0.3
		fo.send(e, Vector2(z.x, z.d)); var t0 := fo.clock(); while z.own == 0 and fo.clock() < t0 + 60.0: run(fo, 0.1)
		gone.append(fo.clock() - t0); var h := 0.0; for i: int in fo.squads[e].m: h += fo.hp[i]
		left.append(h); fo.step(); ok("REQ-201-falls-with-the-ring", z.own != 0 and z.fort == 0.0)
	ok("REQ-201-holds-longer-and-hurts", gone[1] > gone[0] * 1.6 and left[1] < left[0], "%.1f %.1f s, hp %.0f %.0f" % (gone + left))
	for kn: String in ["light", "guard", "lancer", "archer", "giant", "catapult", "general"]: # every kind of soldier sent at a keep does it harm
		var w2 := Realm.new(conf, 9, "boom"); w2.brain.next = 1e9
		for q: Dictionary in w2.squads: for i: int in q.m: w2.hurt(i, 9e9, w2.x[i], w2.d[i] + 1.0, -1)
		for j in 3: w2.muster(0, Sim.NAMES.find(kn))
		w2.send_all(0, w2.keep_at(1) + Vector2(0, -1.9)); for t in 60 * 40: w2.step()
		ok("REQ-191-%s-harms-the-keep" % kn, w2.side[1].hp < w2.R.keep.hp - 60.0, "%.0f" % w2.side[1].hp)
	var tr := Realm.new(conf, 7, "boom"); tr.brain.next = 1e9; tr.side[0].stock = [10.0, 300.0, 130.0]
	ok("REQ-192-gold-buys-food", tr.trade(0, 0) == "" and tr.side[0].stock == [70.0, 300.0, 30.0]); ok("REQ-192-not-without-gold", tr.trade(0, 0) == "gold" and tr.trade(0, 2) == "gold")
	tr.side[0].stock[2] = 100.0; tr.side[0].marks.append("market"); tr.trade(0, 1); ok("REQ-192-a-market-gives-more", tr.side[0].stock[1] == 380.0)
	tr.side[0].stock = [500.0, 10.0, 500.0]; ok("REQ-192-new-hands-go-where-it-is-short", tr.nodes[tr._want_node(0)].what == 1)
	# creeds: a strength and a price for it
	var cr := Realm.new(conf, 7, "boom"); var plain := Realm.new(conf, 7, "boom"); cr.follow(0, "horse"); cr.follow(1, "shield")
	ok("REQ-241-more-and-cheaper-horsemen", cr.squads[cr.muster(0, Sim.Kind.LANCER)].m.size() == 5 and int(cr.price(0, "lancer")[0]) == 64 and int(cr.price(0, "lancer")[2]) == 40 and int(plain.price(0, "lancer")[0]) == 80, str(cr.price(0, "lancer"))); ok("REQ-241-and-a-weaker-keep", cr.side[0].full < plain.side[0].full and cr.side[1].full == plain.side[1].full)
	cr.side[0].stock = [900.0, 900.0, 900.0]; cr.side[1].stock = [900.0, 900.0, 900.0]; ok("REQ-241-guards-from-the-start", cr.why_not_train(1, "guard") == "" and cr.why_not_train(0, "guard") == "age"); ok("REQ-241-is-kept", Realm.thaw(cr.freeze(), conf).creed == ["horse", "shield"])
	var cs := Realm.new(conf, 7, "boom"); cs.follow(0, "siege"); cs.follow(1, "trade"); ok("REQ-241-trade", cs.fair(1) == plain.fair(1) + 20 and cs.side[1].stock[2] == plain.side[1].stock[2] + 80.0 and cs.gift(1, "road") > 0.5)
	var S_ := Reign.begin(conf, 5, "bow"); var rw := Reign.raise(conf, S_, 3); ok("REQ-241-a-reign-has-one-creed", rw.creed[0] == "bow" and rw.creed[1] in conf.foe_creeds.rush and Reign.raise(conf, Reign.begin(conf, 5), 3).creed == ["", ""])
	# the wars of the three lands
	var wars_ := Wars.all(conf); var body := {}; ok("REQ-243-eight-lands-of-five", wars_.size() == 40 and Wars.LANDS.all(func(l: String) -> bool: return conf.wars.land[l].size() == 5) and wars_.all(func(w: Dictionary) -> bool: return Tx.t("w_" + w.id) != "w_" + w.id and Tx.t("w_%s_d" % w.id) != "w_%s_d" % w.id and Tx.t("w_goal_" + w.goal.type) != "w_goal_" + w.goal.type))
	ok("REQ-243-one-opens-the-next", Wars.open(conf, body, "V1") and not Wars.open(conf, body, "V2") and not Wars.open(conf, body, "F1") and Wars.front(conf, body) == "V1" and Wars.next(conf, "V5") == "F1" and Wars.next(conf, "S5") == "M1" and Wars.next(conf, "M5") == "K1" and Wars.next(conf, "K5") == "R1" and Wars.next(conf, "R5") == "L1" and Wars.next(conf, "L5") == "G1" and Wars.next(conf, "G5") == "" and not Wars.reign_open(body) and Wars.creed_open(conf, body, "farm") and not Wars.creed_open(conf, body, "horse"))
	for wd: Dictionary in wars_:
		var rr := Wars.raise(conf, wd.id, "farm", 3)
		for q in 120: rr.step()
		ok("REQ-243-starts-" + wd.id, rr.out == Realm.Out.RUN and rr.land == Wars.land_of(wd.id) and rr.brain.level == int(wd.level))
	var w1 := Wars.raise(conf, "V1", "", 3); ok("REQ-243-its-own-terms", w1.side[1].full == 1800.0 and w1.brain.who == "boom" and w1.brain.level == 0); w1._end(0, "keep"); var g1_ := Wars.settle(body, w1)
	ok("REQ-243-pays-and-opens", g1_ == {"gold": 240, "fresh": true, "shields": 7} and Wars.open(conf, body, "V2") and Wars.stars(body, "V1") == 3 and Wars.settle(body, w1).gold == 30, str(g1_))
	var w2 := Wars.raise(conf, "V2", "", 3); w2.brain.next = 1e9; w2.goal.n = 1; w2.cart = {"x": w2.keep_at(0).x, "d": 3.0, "own": 0, "take": 1.0, "yaw": 0.0, "from": 1.0, "halt": false, "gone": 0.0}
	for q in 900: if w2.out == Realm.Out.RUN: w2.step()
	ok("REQ-243-wagons-win", w2.out == Realm.Out.WIN and w2.why == "carts", str(w2.hauled))
	var w3 := Wars.raise(conf, "V3", "", 3); w3.brain.next = 1e9; w3.tick = int(299.5 / Sim.DT)
	for q in 60: if w3.out == Realm.Out.RUN: w3.step()
	ok("REQ-243-lasting-wins", w3.out == Realm.Out.WIN and w3.why == "last")
	var wm := Wars.raise(conf, "M2", "", 3); wm.brain.next = 1e9; ok("REQ-278-open-country", wm.lie != null and wm.HALF == 19.0 and wm.sites.size() == 5 and wm.nodes.all(func(z: Dictionary) -> bool: return not wm.lie.closed(z.x, z.d)) and wm.river.is_empty())
	var fed: float = wm.side[0].mined; for q in 60 * 25: wm.step()
	ok("REQ-278-hands-find-their-work", wm.side[0].mined > fed + 15.0 and wm.cart.is_empty(), str(wm.side[0].mined))
	for q in 3: wm.sites[q].own = 0; wm.sites[q].take = 1.0
	var had_: float = wm.tally[0]; for q in 60: wm.step()
	ok("REQ-279-a-point-a-second-for-each", absf(wm.tally[0] - had_ - 3.0) < 0.1 and wm.tally[1] == 0.0, str(wm.tally)); wm.tally[0] = 599.5
	for q in 60: if wm.out == Realm.Out.RUN: wm.step()
	ok("REQ-279-the-race-is-won", wm.out == Realm.Out.WIN and wm.why == "race" and Wars.settle(body, wm).shields == 7)
	var wl := Wars.raise(conf, "M2", "", 3); wl.brain.next = 1e9; wl.tally = [10.0, 20.0]; wl.tick = int(float(conf.limit) / Sim.DT)
	wl.step(); ok("REQ-279-behind-at-sunset-is-lost", wl.out == Realm.Out.LOSE and wl.why == "race")
	var crest5 := Wars.raise(conf, "M4", "", 3); crest5.brain.next = 1e9; for q_: Dictionary in crest5.squads: if q_.side == 1: for i_: int in (q_.m as Array).duplicate(): crest5._release(i_)
	var top_: Dictionary = crest5.sites[int(crest5.goal.at)]; top_.own = 0; top_.take = 1.0; for q in 60: crest5.step()
	ok("REQ-355-the-height-counts", crest5.goal.type == "crown" and crest5.lie.at(top_.x, top_.d) > 1.0 and absf(crest5.tally[0] - 1.0) < 0.1 and crest5.tally[1] == 0.0, str(crest5.tally))
	var in_ := crest5.muster(1, Sim.Kind.GUARD); for i_: int in crest5.squads[in_].m: crest5.x[i_] = top_.x; crest5.d[i_] = top_.d
	var then_: float = crest5.tally[0]; ok("REQ-355-disputed-stops-it", crest5.disputed(0)); for q in 30: crest5.step()
	ok("REQ-355-no-time-while-disputed", crest5.tally[0] - then_ < 0.1, str(crest5.tally)); for i_: int in (crest5.squads[in_].m as Array).duplicate(): crest5._release(i_)
	top_.own = 0; top_.take = 1.0; crest5.tally[0] = float(crest5.goal.n) - 0.1; for q in 30: if crest5.out == Realm.Out.RUN: crest5.step()
	ok("REQ-355-and-wins", crest5.out == Realm.Out.WIN and crest5.why == "crown")
	var wf := Realm.thaw(Wars.raise(conf, "M2", "", 3).freeze(), conf); ok("REQ-278-is-kept", wf != null and wf.lie != null and wf.goal.type == "race" and wf.tally.size() == 2)
	# REQ-289: the grain boats
	var bo := Wars.raise(conf, "R1", "", 3); bo.brain.next = 1e9; ok("REQ-289-the-river-country", bo.lie != null and bo.lie.river and bo.nodes.all(func(z: Dictionary) -> bool: return not bo.lie.closed(z.x, z.d)) and range(-17, 18).all(func(x_: int) -> bool: return bo.lie.at(x_, bo.stream(x_)) < -0.3))
	for q in 60 * 56: bo.step()
	ok("REQ-289-a-boat-comes", bo.boats.size() == 1 and bo.sent == 1); bo.boats[0].x = -1.0; var bg := bo.muster(0, Sim.Kind.GUARD); var by_ := Vector2(-0.5, bo.stream(-0.5)) - bo.centre(bg); bo.squads[bg].gx = -0.5; bo.squads[bg].gd = bo.stream(-0.5)
	for i: int in bo.squads[bg].m: bo.x[i] += by_.x; bo.d[i] += by_.y; bo.px[i] = bo.x[i]; bo.pd[i] = bo.d[i]
	var grain_: float = bo.side[0].stock[0]; for q in 60 * 12: bo.step()
	ok("REQ-289-stripped-by-those-who-wade-to-it", bo.hauled[0] == 1 and bo.side[0].stock[0] >= grain_ + 80.0, "%s %.0f %.0f" % [bo.hauled, grain_, bo.side[0].stock[0]])
	var bk := Realm.thaw(bo.freeze(), conf); ok("REQ-289-is-kept", bk != null and bk.hauled[0] == 1 and bk.sent == bo.sent and absf(bk.boat_t - bo.boat_t) < 0.001)
	var bl := Wars.raise(conf, "R1", "", 3); bl.brain.next = 1e9; for q in 60 * 330: if bl.out == Realm.Out.RUN: bl.step()
	ok("REQ-289-too-many-let-through", bl.out == Realm.Out.LOSE and bl.why == "boats" and bl.advice() == "boats" and Tx.t("r_tip_boats") != "r_tip_boats", "%s %s %.0f" % [bl.out, bl.why, bl.clock()])
	var kr := Wars.raise(conf, "K1", "", 3); kr.brain.next = 1e9; ok("REQ-280-their-camps-stand", kr.posts().size() == 3 and kr.posts().all(func(z: Dictionary) -> bool: return z.own == 1 and z.fort == 1.0) and kr.nodes.all(func(z: Dictionary) -> bool: return not kr.lie.closed(z.x, z.d)))
	for q in 60 * 20: kr.step()
	ok("REQ-280-each-has-its-men", kr.squads.filter(func(g: Dictionary) -> bool: return g.has("stay")).size() == 3 and kr.squads.all(func(g: Dictionary) -> bool: return not g.has("stay") or kr.centre(kr.squads.find(g)).distance_to(Vector2(g.gx, g.gd)) < 1.5))
	kr._raze(kr.sites[0]); kr.side[0].stock[1] = 999.0; for q in 30: kr.step()
	ok("REQ-280-burnt-is-gone", kr.sites[0].own == -1 and kr.why_not_fort(0, 0) == "own" and kr.tally[0] == 1.0 and kr.out == Realm.Out.RUN); kr._raze(kr.sites[2]); kr._raze(kr.sites[3]); ok("REQ-280-all-burnt-wins", kr.out == Realm.Out.WIN and kr.why == "raze")
	var kg := Wars.raise(conf, "K2", "", 3); kg.brain.next = 1e9; for q in 30: kg.step()
	ok("REQ-281-our-camps-stand", kg.out == Realm.Out.RUN and kg.posts().all(func(z: Dictionary) -> bool: return z.own == 0)); var kl := Wars.raise(conf, "K2", "", 3); kl.brain.next = 1e9; for z: Dictionary in kl.sites: z.own = 1; z.take = -1.0
	kl.step(); ok("REQ-281-all-lost-is-lost", kl.out == Realm.Out.LOSE and kl.why == "guard"); kg.tick = int(359.9 / Sim.DT)
	for q in 30: if kg.out == Realm.Out.RUN: kg.step()
	ok("REQ-281-held-to-the-end", kg.out == Realm.Out.WIN and kg.why == "guard")
	var w4 := Wars.raise(conf, "V4", "", 3); w4.brain.next = 1e9
	for z: Dictionary in w4.sites: z.own = 0; z.take = 1.0
	for q in 60 * 46: if w4.out == Realm.Out.RUN: w4.step()
	ok("REQ-243-holding-wins", w4.out == Realm.Out.WIN and w4.why == "sites" and w4.clock() < 50.0, "%.0f %s" % [w4.clock(), w4.why])
	var w5 := Wars.raise(conf, "V5", "", 3); w5.brain.next = 1e9
	for i in w5.n: if w5.alive[i] and w5.kind[i] == Sim.Kind.GENERAL: w5.hurt(i, 9999.0, 0, 0, -1)
	ok("REQ-243-the-commander-falls", w5.out == Realm.Out.WIN and w5.why == "lord"); w5 = Wars.raise(conf, "V5", "", 3); w5.brain.next = 1e9; w5.tick = int(719.9 / Sim.DT)
	for q in 20: if w5.out == Realm.Out.RUN: w5.step()
	ok("REQ-243-too-late", w5.out == Realm.Out.LOSE and w5.why == "late" and Wars.settle(body, w5).shields == 0); var iced := Realm.thaw(w2.freeze(), conf); ok("REQ-243-is-kept", iced.war == "V2" and iced.goal.type == "carts")
	# merits, orders and rank
	var B := {"campaign": {"held": {"A01": 3, "C01": 2}, "lv": {"archer": 2}}, "wars": {"V1": 7}, "realm_won": {"boom": 200.0, "ford:rush@0": 300.0, "ford:boom": 100.0}, "runs": {"tier": 1, "won": 0}}
	ok("REQ-242-counts-what-was-done", Merits.count(B, "cities") == 2 and Merits.count(B, "stars") == 5 and Merits.count(B, "wars") == 1 and Merits.count(B, "realms") == 3 and Merits.count(B, "drill") == 1)
	ok("REQ-242-pays-once", Merits.claim(B, "city1") == 60 and Merits.claim(B, "city1") == 0 and Merits.claim(B, "city6") == 0 and Merits.rank(B) == 0); Merits.claim(B, "realm1"); ok("REQ-242-rank", Merits.rank(B) == 1)
	var o1: Dictionary = Merits.day(B, "2027-01-02").duplicate(true); ok("REQ-242-three-orders", o1.pick.size() == 3 and Merits.day(B, "2027-01-02") == o1 and Merits.day(B, "2027-01-01") == o1); ok("REQ-242-not-before-it-is-done", Merits.obey(B, 0) == 0)
	for q in 3: Merits.battle(B, "A", true, 100, true); Merits.battle(B, "C", true, 100); Merits.realm(B, true, 50, "bow"); Merits.tale(B, true, 0); Merits.field(B, "march", true, 0); Merits.field(B, "camp", true, 0)
	ok("REQ-242-orders-pay-once", Merits.waiting(B) >= 3 and Merits.obey(B, 0) == 60 and Merits.obey(B, 1) == 60 and Merits.obey(B, 0) == 0 and Merits.count(B, "orders") == 2 and Merits.count(B, "creeds") == 1)
	var B2: Dictionary = JSON.parse_string(JSON.stringify(B)); ok("REQ-242-survives-the-save", Merits.obey(B2, 1) == 0 and Merits.obey(B2, 2) == 60 and Merits.claim(B2, "city1") == 0 and Merits.day(B2, "2027-01-03").got.is_empty())
	ok("REQ-242-every-word", Merits.LIST.values().all(func(l: Array) -> bool: return l.all(func(m: Array) -> bool: return Tx.t("m_" + m[1]) != "m_" + m[1])) and Merits.ORDERS.all(func(o: Array) -> bool: return Tx.t("o_" + o[0]) != "o_" + o[0]) and conf.creeds.keys().all(func(c: String) -> bool: return Tx.t("c_%s_d" % c) != "c_%s_d" % c))
	ok("REQ-291-the-greater-road-sees-every-land", Wars.LANDS.all(func(l: String) -> bool: return conf.empire.road.any(func(w: Array) -> bool: return w[1] == l)))
	var E := Reign.begin(conf, 9, "farm", true); ok("REQ-282-the-greater-road", not Reign.can_great({"reigns": 1}) and Reign.can_great({"reigns": 1, "wars": {"M5": 1}}) and Reign.war(conf, E).size() == 5)
	for j in 8:
		var er := Reign.raise(conf, E, 3); er.brain.next = 1e9; for q in 60: er.step()
		ok("REQ-282-war-%d" % j, er.out == Realm.Out.RUN and er.goal.type == Reign.war(conf, E)[3].type and er.land == Reign.war(conf, E)[1] and Wars.aim(er.goal) != "w_goal_" + er.goal.type); Reign.over(conf, E, true, 100.0); Reign.take(E, 0)
	ok("REQ-282-won-after-eight", E.end == "won" and E.gifts.size() == 7)
	# a reign: six wars, gifts and flags
	var S := Reign.begin(conf, 5); ok("REQ-195-begins", Reign.war(conf, S)[0] == "rush" and S.flags == 3 and Reign.theirs(conf, S).is_empty())
	ok("REQ-195-a-lost-war-costs-a-flag", Reign.over(conf, S, false, 100.0) == 0 and S.flags == 2 and S.step == 0 and S.offer.is_empty())
	ok("REQ-195-a-won-war-offers-three", Reign.over(conf, S, true, 200.0) == 60 and S.step == 1 and S.offer.size() == 3); var g1: String = S.offer[1]; Reign.take(S, 1); ok("REQ-195-one-is-taken", S.gifts == [g1] and S.offer.is_empty())
	while S.end == "": Reign.over(conf, S, true, 100.0); Reign.take(S, 0)
	ok("REQ-195-ends-won", S.end == "won" and S.gifts.size() == 5 and Reign.over(conf, S, true, 1.0) == 0); var seen_ := {}; for gn: String in S.gifts: seen_[gn] = 1
	ok("REQ-195-no-gift-twice", seen_.size() == 5); var T := Reign.begin(conf, 5); for j in 3: Reign.over(conf, T, false, 1.0)
	ok("REQ-195-ends-lost", T.end == "lost"); T = Reign.begin(conf, 5); T.step = 5; ok("REQ-195-the-last-foe-has-three", Reign.theirs(conf, T).size() == 3 and Reign.raise(conf, T, 3).gifts[1].size() == 3)
	var all_: Array = conf.reign.gifts.keys(); var p0 := Realm.new(conf, 3, "boom"); var p1 := Realm.new(conf, 3, "boom"); p1.grant(0, all_); p0.brain.next = 1e9; p1.brain.next = 1e9
	ok("REQ-195-gifts-count", p1.side[0].hp == 4680.0 and p1.side[0].stock[0] == p0.side[0].stock[0] + 120.0 and p1.count(0) == p0.count(0) + 2 and p1.toll(0)[0] == 150.0 and p1.toll(1)[0] == 200.0 and absf(p1.max_hp(0, Sim.Kind.GUARD) / p1.max_hp(1, Sim.Kind.GUARD) - 1.15) < 0.001)
	p0.side[0].stock[0] = 500.0; p1.side[0].stock[0] = 500.0; p0.train(0, "light"); p1.train(0, "light"); for t in 60 * 8: p0.step(); p1.step()
	ok("REQ-195-drill", p0.waiting(0) == 1 and p1.waiting(0) == 0)
	var p2 := Realm.new(conf, 3, "boom"); var p3 := Realm.new(conf, 3, "boom"); p3.grant(0, ["till"]); p2.brain.next = 1e9; p3.brain.next = 1e9
	for t in 60 * 8: p2.step(); p3.step()
	ok("REQ-195-till", absf(p3.side[0].mined / p2.side[0].mined - 1.15) < 0.01, "%.3f" % (p3.side[0].mined / p2.side[0].mined))
	var th := Realm.thaw(p1.freeze(), conf); ok("REQ-195-gifts-are-kept", th.gifts[0].size() == 10 and th.side[0].full == 4680.0 and th.reign == -1)
	var said := []
	for f: int in [Sim.Kind.LANCER, Sim.Kind.ARCHER, Sim.Kind.LIGHT]: var u := Realm.new(conf, 3, "boom"); (func() -> void: for q: Dictionary in u.squads: if q.side == 1 and q.kind != Sim.Kind.PEASANT: q.dead = true).call(); u.muster(1, f); said.append(u.answer(0)); u.muster(1, f); said.append(u.answer(0))
	ok("REQ-185-names-the-counter", said == ["", "light", "", "lancer", "", "archer"], str(said))
	for k in [Sim.Kind.LIGHT, Sim.Kind.LANCER, Sim.Kind.ARCHER, Sim.Kind.GUARD]: var gap := duel(k, k); ok("REQ-182-neither-end-is-favoured-%s" % Realm.kind_name(k), absi(gap) <= 3, str(gap))
func _match() -> void: ## a whole war between two computers, then the same again from its picture in the middle
	for foe: String in ["rush", "boom", "wall"]:
		var r := mk(false, foe); var us := RealmBrain.new(0, "boom"); var half := ""; var t0 := Time.get_ticks_msec(); var most := 0
		while r.out == Realm.Out.RUN and r.clock() < 730.0: us.step(r); r.step(); r.events.clear(); r.notes.clear(); most = maxi(most, r.live_foe + r.live_friend); if r.tick == 9000: half = r.freeze()
		ok("REQ-177-a-whole-war-" + foe, r.out != Realm.Out.RUN and most < Sim.MAXU - 40, "%s by %s at %.0f s, ages %d %d, made %d %d, most %d men, %.0f us a step" % [Realm.Out.keys()[r.out], r.why, r.clock(), r.side[0].age, r.side[1].age, r.side[0].made, r.side[1].made, most, (Time.get_ticks_msec() - t0) * 1000.0 / r.tick])
		if foe == "boom":
			if half == "": continue
			var a := Realm.thaw(half, conf); var b := Realm.thaw(half, conf); for i in 1800: a.step(); b.step(); a.events.clear(); b.events.clear()
			ok("REQ-177-kept-and-opened-again", a.tick == 10800 and a.state_hash() == b.state_hash())
func _grass() -> void: ## lying in wait in the high grass (PG-REQ-220)
	var fair := true; for l: Array in [conf.bush, conf.maps.ford.bush, conf.maps.snow.bush]: for b: Array in l: fair = fair and l.any(func(o: Array) -> bool: return is_equal_approx(o[0], -float(b[0])) and is_equal_approx(o[1], 28.0 - float(b[1])))
	ok("REQ-220-the-grass-is-alike-for-both", fair); var set_ := func(r: Realm, s: int, k: int, p: Vector2) -> int:
		var id := r.muster(s, k); r.squads[id].gx = p.x; r.squads[id].gd = p.y
		for i: int in r.squads[id].m: var o := r.off(r.squads[id], r.slot[i]); r.x[i] = p.x + o.x; r.d[i] = p.y + o.y
		return id
	var B: Array = conf.bush[0]; var at := Vector2(B[0], B[1] + 0.2); var r := mk(); clear(r); r.brain.next = 1e9; var q: int = set_.call(r, 0, Sim.Kind.LIGHT, at); run(r, 1.0); var h: bool = r.squads[q].hid
	var horse: int = set_.call(r, 0, Sim.Kind.LANCER, Vector2(conf.bush[4][0], conf.bush[4][1])); run(r, 1.0); ok("REQ-220-foot-hides-and-horse-does-not", h and not r.squads[horse].get("hid", false) and r.veil[r.squads[q].m[0]] == 1)
	var bow: int = set_.call(r, 1, Sim.Kind.ARCHER, at + Vector2(0.3, 3.2)); run(r, 2.0); var whole := 0.0; for i: int in r.squads[q].m: whole += r.hp[i]
	ok("REQ-220-nobody-aims-at-the-unseen", r.squads[q].hid and absf(whole - 6 * r.max_hp(0, Sim.Kind.LIGHT)) < 0.1 and RealmBrain.might(r, 0, true) < RealmBrain.might(r, 0))
	r.notes.clear(); r.send(bow, at + Vector2(0.0, 0.6)); var sprung := false; for t in 60 * 6: r.step(); sprung = sprung or r.notes.any(func(e: Dictionary) -> bool: return e.type == "ambush" and e.side == 0)
	ok("REQ-220-the-ambush-springs", sprung and not r.squads[q].hid); var i0: int = r.squads[q].m[0]; r.squads[q].amb = 1.0; var hard := r._might(i0); r.squads[q].amb = 0.0; ok("REQ-220-its-first-blows-fall-harder", absf(hard / r._might(i0) - 1.8) < 0.01)
func _fire() -> void: ## fire in the grass (PG-REQ-300)
	var r := mk(); var b: Array = conf.bush[0]; var p := Vector2(b[0], b[1]); var set_ := func(s: int, k: int, at: Vector2) -> int:
		var id := r.muster(s, k); r.send(id, at); for i: int in r.squads[id].m: var o := r.off(r.squads[id], r.slot[i]) * 0.5; r.x[i] = at.x + o.x; r.d[i] = at.y + o.y; r.px[i] = r.x[i]; r.pd[i] = r.d[i]
		return id
	var foe_: int = set_.call(1, Sim.Kind.LIGHT, p); run(r, 1.0); ok("REQ-300-they-lie-hidden", r.squads[foe_].hid); var hp0 := 0.0; for i: int in r.squads[foe_].m: hp0 += r.hp[i]
	r.side[0].arts["foundry"] = 0.0; ok("REQ-300-fire-is-called", r.cast(0, "foundry", p) == ""); run(r, 1.6); var hp1 := 0.0; for i: int in r.squads[foe_].m: hp1 += r.hp[i] if r.alive[i] else 0.0
	ok("REQ-300-it-burns-and-hides-nobody", r.ash.has(0) and r.bush_at(p) != 0 and not r.squads[foe_].get("hid", false) and hp1 < hp0, "%.0f %.0f" % [hp0, hp1])
	var twin := Realm.thaw(r.freeze(), conf); ok("REQ-300-is-kept", twin != null and twin.ash.has(0) and twin.state_hash() == r.state_hash())
	clear(r); var mine: int = set_.call(0, Sim.Kind.GUARD, p); var h0: float = r.hp[r.squads[mine].m[0]]; run(r, 1.2); ok("REQ-300-friend-and-foe-alike", r.hp[r.squads[mine].m[0]] < h0); r.ash[0] = float(conf.blaze.secs) + float(conf.blaze.bare) - 0.1; run(r, 0.5); ok("REQ-300-it-grows-again", r.ash.is_empty() and r.bush_at(p) == 0)
	r.set_alight(Vector2(50, 50), 0.0, 0); ok("REQ-300-only-grass", r.ash.is_empty())
	var near_ := -1; for k in range(1, conf.bush.size()): if Vector2(conf.bush[k][0], conf.bush[k][1]).distance_to(p) - float(conf.bush[k][2]) - float(b[2]) < float(conf.blaze.leap): near_ = k
	r.set_alight(p, 0.0, 0); run(r, 2.0); var early := r.ash.size(); run(r, 1.5); ok("REQ-301-fire-leaps-to-near-grass", near_ > 0 and early == 1 and r.ash.has(near_) and r.ash.size() < conf.bush.size(), "%d" % r.ash.size())
	var rain := mk(); rain.rained("rain"); rain.set_alight(p, 0.0, 0); ok("REQ-301-not-in-the-rain", rain.wet and rain.ash.is_empty() and Wars.raise(conf, "F2", "", 3).wet and not Wars.raise(conf, "V1", "", 3).wet)
	var burn := mk(); clear(burn); burn.brain.next = 1e9; var id_: int = burn.muster(1, Sim.Kind.LIGHT); for i: int in burn.squads[id_].m: burn.x[i] = p.x; burn.d[i] = p.y; burn.hp[i] = 1.0
	burn.send(id_, p); burn.set_alight(p, 0.0, 0); run(burn, 1.2); ok("REQ-303-the-burnt-are-counted", burn.scorched == 6, "%d" % burn.scorched); var mb := {}; Merits.add(mb, "burnt", 40); ok("REQ-303-merit", Merits.claim(mb, "burn40") == 400 and Tx.t("m_burnt", 40) != "m_burnt")
	var wise := func(rain_: bool) -> Realm:
		var w := mk(); clear(w); w.brain.next = 1e9; w.brain.level = 1; w._recall(1, p + Vector2(0.5, 0)); w.side[1].arts["foundry"] = 0.0; w.wet = rain_; run(w, 7.0); w.brain._cast(w); return w
	var w1: Realm = wise.call(false); ok("REQ-302-he-burns-the-grass-he-was-ambushed-from", w1.spells.size() == 1 and Vector2(w1.spells[0].x, w1.spells[0].d).distance_to(p) < 0.01 and not w1.lairs.has(1)); ok("REQ-302-not-in-the-rain", (wise.call(true) as Realm).spells.is_empty())
func _tidings_() -> void: ## a messenger and two answers (PG-REQ-321)
	var N: Dictionary = conf.news; var a: Realm = Wars.raise(conf, "V2", "", 3); a.brain.next = 1e9; run(a, 0.1); ok("REQ-321-first-in-time", a.news == "" and a.news_t >= float(N.first[0]) - 1.0 and a.news_t <= float(N.first[1]))
	a.news_t = 0.01; run(a, 0.1); ok("REQ-321-comes", a.news in N.kinds and a.news_took == [-1, -1]); var twin := Realm.thaw(a.freeze(), conf); ok("REQ-321-is-kept", twin != null and twin.news == a.news and is_equal_approx(twin.news_t, a.news_t))
	var had := a.news; a.news_t = 0.01; run(a, 0.1); ok("REQ-321-passes", a.news == "" and a.news_n == 1); run(a, 0.1); a.news_t = 0.01; run(a, 0.1); ok("REQ-321-another", a.news != had and a.news != "")
	for z in 2: a.news_t = 0.01; run(a, 0.1); a.news_t = 0.01; run(a, 0.1)
	a.news_t = 0.01; run(a, 0.2); ok("REQ-321-three-at-most", a.news == "" and a.news_n == int(N.most)); var v: Realm = Wars.raise(conf, "V1", "", 3); run(v, 0.2); ok("REQ-321-not-in-the-first-war", v.news_t < 0.0)
	var come := func(what: String) -> Realm:
		var q: Realm = Wars.raise(conf, "V2", "", 3); q.brain.next = 1e9; q.news = what; q.news_t = 10.0; return q
	for what: String in N.kinds: for i in 2:
		var o: Dictionary = N.kinds[what][i]; var q: Realm = come.call(what); q.side[0].stock = [500, 500, 500]; q.side[0].hp = q.side[0].full * 0.5; var e := 0
		for j in q.n: if q.alive[j] and q.foe[j] == 0 and q.kind[j] != Sim.Kind.PEASANT: q.hp[j] = 1.0; e = j
		var men := q.count(0) + q.count(0, Sim.Kind.PEASANT); var no := q.take_news(0, i); var good := no == "" and q.take_news(0, 1 - i) == "late" and q.news_took == [i, -1]
		for j in 3: good = good and is_equal_approx(float(q.side[0].stock[j]), 500.0 - float(o.get("pay", [0, 0, 0])[j]) + float(o.get("get", [0, 0, 0])[j]))
		good = good and is_equal_approx(q.side[0].hp / q.side[0].full, 0.5 + float(o.get("wall", 0.0))) and (q.hp[e] > 1.0) == o.has("heal") and q.count(0) + q.count(0, Sim.Kind.PEASANT) > men == o.has("men")
		ok("REQ-321-%s-%d" % [what, i], good, "%s %s" % [no, q.side[0].stock])
	var p: Realm = come.call("riders"); p.side[0].stock = [0, 0, 0]; ok("REQ-321-must-be-paid", p.take_news(0, 0) == "gold" and p.news_took[0] == -1)
	var b: Realm = come.call("deserters"); b.brain.level = 1; b.side[1].stock = [300, 300, 300]; b.brain._news(b); ok("REQ-321-he-answers-too", b.news_took[1] >= 0)
	var sl: Realm = come.call("deserters"); sl.brain.level = 0; sl.brain._news(sl); ok("REQ-321-the-slow-one-lets-it-go", sl.news_took[1] < 0)
func _skies() -> void: ## the sky turns (PG-REQ-311)
	var b: Array = conf.bush[0]; var p := Vector2(b[0], b[1]); var S: Dictionary = conf.skies
	var a: Realm = Wars.raise(conf, "V2", "", 3); a.brain.next = 1e9; run(a, 0.1); ok("REQ-311-first-in-time", a.air_t >= float(S.first[0]) - 1.0 and a.air_t <= float(S.first[1]) and a.air == ""); a.air_t = float(S.warn) + 0.05; run(a, 0.2); var what := a.air_next; ok("REQ-311-is-told-before", what in S.dry and a.air == "")
	var twin := Realm.thaw(a.freeze(), conf); ok("REQ-311-is-kept", twin != null and twin.air_next == what and twin.air_seed == a.air_seed); a.air_t = 0.01; run(a, 0.1); ok("REQ-311-it-comes", a.air == what and a.wet == (what == "rain")); a.air_t = 0.01; run(a, 0.1); ok("REQ-311-it-passes", a.air == "" and not a.wet and a.air_t >= float(S.gap[0]) - 1.0)
	var seen := {}; for s in 12: var q: Realm = Wars.raise(conf, "V2", "", s + 1); seen[q.airs()[(absi(hash(q.air_seed)) + q.air_n) % 3]] = true
	ok("REQ-311-another-battle-another-sky", seen.size() == 3, str(seen.keys()))
	var come := func(k: String) -> Realm: var q := mk(); clear(q); q.brain.next = 1e9; q.rained("day"); q.war = "V2"; q.air_n = 1; q.air_next = k; q.air_t = 0.01; return q
	var w: Realm = come.call("rain"); w.set_alight(p, 0.0, 0); run(w, 0.5); ok("REQ-311-rain-puts-fire-out", w.wet and w.ash.has(0) and float(w.ash[0]) >= float(conf.blaze.secs)); w.set_alight(Vector2(conf.bush[1][0], conf.bush[1][1]), 0.0, 0); ok("REQ-311-nothing-burns-in-it", not w.ash.has(1))
	var far := func(k: String) -> int: var q: Realm = come.call(k); run(q, 0.1); q.set_alight(p, 0.0, 0); run(q, 3.3); return q.ash.size()
	ok("REQ-311-a-gale-carries-fire", far.call("gale") > far.call("fog"), "%d %d" % [far.call("gale"), far.call("fog")])
	var shot := func(k: String) -> float: ## how near an archer comes before his first arrow
		var q: Realm = come.call(k); run(q, 0.1); var m: int = q.muster(0, Sim.Kind.ARCHER); var o: int = q.muster(1, Sim.Kind.GIANT); var c: float = 11.0
		for i: int in q.squads[m].m: q.x[i] = 0.0; q.d[i] = c
		for i: int in q.squads[o].m: q.x[i] = 0.0; q.d[i] = c + 9.0; q.hp[i] = 100000.0
		q.send(m, Vector2(0, c + 9.0)); q.send(o, Vector2(0, c + 9.0))
		for z in 600:
			q.step(); for i: int in q.squads[m].m: if q.st[i] == Sim.St.ATTACK: return absf(q.d[i] - q.d[q.squads[o].m[0]])
		return -1.0
	var near_f: float = shot.call("fog"); var near_g: float = shot.call("gale"); ok("REQ-311-fog-shortens-the-bow", near_f > 0.0 and near_f < near_g * 0.85, "%.2f %.2f" % [near_f, near_g])
	ok("REQ-311-some-skies-are-fixed", not Realm.turning(conf, "V1") and not Realm.turning(conf, "L3") and not "rain" in Wars.raise(conf, "L1", "", 3).airs() and not "rain" in Wars.raise(conf, "S1", "", 3).airs() and not "rain" in Wars.raise(conf, "K2", "", 3).airs() and "calm" in Wars.raise(conf, "F2", "", 3).airs())
func _weatherwise() -> void: ## the enemy uses the sky, and fire lost in the rain comes back sooner (PG-REQ-312)
	var b: Array = conf.bush[0]; var p := Vector2(b[0], b[1])
	var burn := func(k: String) -> int:
		var q := mk(); clear(q); q.brain.next = 1e9; q.brain.level = 1; q.air = k; q.air_t = 40.0; var id: int = q.muster(0, Sim.Kind.LIGHT); for i: int in q.squads[id].m: q.x[i] = p.x + float(b[2]) + 0.5; q.d[i] = p.y
		q.side[1].arts["foundry"] = 0.0; q._grid(); q.brain._cast(q); return q.spells.size()
	ok("REQ-312-he-lights-grass-in-a-gale", burn.call("gale") == 1 and burn.call("") == 0, "%d %d" % [burn.call("gale"), burn.call("")])
	var out := func(k: String) -> bool:
		var q := mk(); clear(q); q.brain.next = 1e9; q.brain.level = 1; q.tick = 60 * 450; q.air = k; q.air_t = 40.0
		for z in 6: q.muster(1, Sim.Kind.LIGHT)
		for z in 6: q.muster(0, Sim.Kind.LIGHT)
		q.brain._march(q, conf.foes[q.brain.who]); return q.brain.attack
	ok("REQ-312-he-comes-in-the-fog", out.call("fog") and not out.call(""), "%s %s" % [out.call("fog"), out.call("")])
	var left := func(rain: bool, hit: bool) -> float:
		var q := mk(); clear(q); q.brain.next = 1e9; q.wet = rain; q.side[0].arts["foundry"] = 0.0
		if hit: var id: int = q.muster(1, Sim.Kind.LIGHT); for i: int in q.squads[id].m: q.x[i] = p.x; q.d[i] = p.y
		q.cast(0, "foundry", p); run(q, float(conf.arts.warn) + 0.3); return q.side[0].arts["foundry"]
	ok("REQ-312-lost-fire-comes-back-sooner", left.call(true, false) <= 12.0 and left.call(false, false) > 30.0 and left.call(true, true) > 30.0, "%s %s %s" % [left.call(true, false), left.call(false, false), left.call(true, true)])
func _sundown() -> void: ## PG-REQ-313
	var j := func(rings: Array, a: float, b: float) -> int: var q := mk(); q.side[0].hp = q.side[0].full * a; q.side[1].hp = q.side[1].full * b; return 0 if q.verdict(rings) > 0.0 else 1
	ok("REQ-313-walls-count-too", j.call([1, 2], 1.0, 0.45) == 0 and j.call([2, 1], 0.45, 1.0) == 1); ok("REQ-313-ground-still-counts", j.call([2, 1], 0.9, 1.0) == 0 and j.call([1, 2], 1.0, 0.9) == 1)
func _written() -> void: ## PG-REQ-316
	var q := mk(); run(q, 21.0); ok("REQ-316-is-written", q.chron.size() == 5 and q.chron[0][0] > 0, str(q.chron.size())); var o := Realm.thaw(q.freeze(), conf); ok("REQ-316-is-kept", o != null and o.chron == q.chron)
	q.out = Realm.Out.LOSE; q.chron = [[10, 10], [20, 12], [30, 14], [30, 15], [8, 14], [6, 14], [6, 14], [7, 15], [7, 16], [7, 18], [8, 18], [8, 20]]; var t := q.turning_point(); ok("REQ-316-finds-the-fight", not t.is_empty() and t[0] == 0 and t[1] in [2, 3] and t[2], str(t))
	q.chron = q.chron.map(func(v: Array) -> Array: return [v[0], v[1] + 40]); ok("REQ-316-no-turn-if-always-behind", not q.turning_point()[2])
	q.chron = [[10, 10], [11, 11], [12, 12], [12, 12], [13, 13], [13, 13], [14, 14], [14, 14]]; ok("REQ-316-says-nothing-without-one", q.turning_point().is_empty())
func _reeds_() -> void: ## the seventh chapter: a marsh to burn (PG-REQ-304, 305)
	var m := Wars.raise(conf, "L1", "", 3); m.brain.next = 1e9; ok("REQ-304-the-marsh", m.lie != null and m.sites.size() == 5 and m.bush.size() == 16 and m.nodes.all(func(z: Dictionary) -> bool: return not m.lie.closed(z.x, z.d)) and m.bush.all(func(z: Array) -> bool: return not m.lie.closed(z[0], z[1]) and absf(float(z[1]) - m.stream(z[0])) > 1.5 + float(z[2]) * 0.6))
	var fair_ := m.bush.all(func(z: Array) -> bool: return m.bush.any(func(o: Array) -> bool: return absf(o[0] + z[0]) < 0.01 and absf(o[1] + z[1] - 38.0) < 0.01)); ok("REQ-304-alike-for-both", fair_)
	run(m, 1.0); var hid := m.squads.filter(func(g: Dictionary) -> bool: return g.has("stay")); ok("REQ-305-they-lie-hidden", hid.size() == 4 and hid.all(func(g: Dictionary) -> bool: return g.hid), str(hid.map(func(g: Dictionary) -> bool: return g.get("hid", false))))
	ok("REQ-304-fire-is-at-hand", m.side[0].arts.has("foundry") and m.why_not_cast(0, "foundry") == "cool"); run(m, 15.0); ok("REQ-304-it-is-called", m.cast(0, "foundry", Vector2(m.bush[1][0], m.bush[1][1])) == ""); run(m, 14.0)
	ok("REQ-304-the-fire-takes-two-patches", m.scorched >= 8 and m.out == Realm.Out.RUN, "%d" % m.scorched); var were := m.squads.size(); run(m, 30.0); ok("REQ-305-others-come", m.squads.size() > were and m.squads.filter(func(g: Dictionary) -> bool: return g.has("stay") and not g.dead).size() <= 4)
	var still := Realm.thaw(m.freeze(), conf); ok("REQ-305-is-kept", still != null and still.goal.type == "scorch" and still.scorched == m.scorched and still.state_hash() == m.state_hash())
	m.scorched = 15; run(m, 0.2); ok("REQ-304-enough-of-them-wins", m.out == Realm.Out.WIN and m.why == "scorch" and Wars.shields(m) & 1 == 1); ok("REQ-304-rain-in-the-third", Wars.raise(conf, "L3", "", 3).wet and not Wars.raise(conf, "L4", "", 3).wet)
func _steely() -> void: ## a won war fought again (PG-REQ-309)
	for l: String in Wars.LANDS: ok("REQ-309-rule-" + l, conf.wars.steel.land.has(l) and Tx.t("w_steel_" + l) != "w_steel_" + l)
	var v := Wars.raise(conf, "V1", "", 5, true); ok("REQ-309-veterans", v.steel and v.brain.level == 1 and v.gift(1, "edge") > 0.0 and v.gift(0, "edge") == 0.0)
	ok("REQ-309-lonely-keep", Wars.raise(conf, "K1", "", 5, true).side[0].full < Wars.raise(conf, "K1", "", 5).side[0].full * 0.65); ok("REQ-309-forge", Wars.raise(conf, "M1", "", 5, true).crafts(1) == ["blade"] and Wars.raise(conf, "M1", "", 5).crafts(1).is_empty())
	var a := Wars.raise(conf, "S1", "", 5, true); var c := Wars.raise(conf, "S1", "", 5); a.brain.next = 1e9; c.brain.next = 1e9; run(a, 20.0); run(c, 20.0); ok("REQ-309-lean-year", a.side[0].mined < c.side[0].mined * 0.8 and a.side[0].mined > 0.0, "%.1f %.1f" % [a.side[0].mined, c.side[0].mined])
	var pal := Realm.thaw(a.freeze(), conf); ok("REQ-309-is-kept", pal != null and pal.steel and is_equal_approx(pal.meagre, 0.7))
	var b := {"wars": {"V1": 1}}; v.out = Realm.Out.WIN; var g := Wars.settle(b, v); var g2 := Wars.settle(b, v); ok("REQ-309-kept-apart", b.wars.V1 == 1 and Wars.steeled(b, "V1") > 0 and g.gold > g2.gold and g2.gold > 0 and not g.fresh and Merits.count(b, "steels") == 1)
func _bell() -> void: ## hands called in from danger (PG-REQ-308)
	var f := mk(); var nd := -1; for i in f.nodes.size(): if f.nodes[i].side == 0 and f.crew(i) > 0: nd = i; break
	ok("REQ-308-quiet", nd >= 0 and not f.danger(nd)); var foe_: int = f.muster(1, Sim.Kind.LANCER); var at := Vector2(f.nodes[nd].x, f.nodes[nd].d)
	for i: int in f.squads[foe_].m: f.x[i] = at.x + 1.5; f.d[i] = at.y + 1.5
	var men: int = f.crew(nd); ok("REQ-308-danger", f.danger(nd)); ok("REQ-308-called-in", f.shelter(0, nd) == 1 and f.crew(nd) == 0 and f.shelter(0, 999) == 0)
	run(f, 1.2); ok("REQ-308-stays-in-while-he-is-there", f.crew(nd) == 0)
	for i: int in f.squads[foe_].m: f.alive[i] = 0
	f.squads[foe_].dead = true; run(f, 1.5); ok("REQ-308-back-to-work", f.crew(nd) == men, "%d of %d" % [f.crew(nd), men])
func _pincer() -> void: ## he comes from two sides (PG-REQ-307)
	var f := mk(); var b := f.brain; b.next = 1e9; for k in [1, 1, 1, 2, 3]: f.muster(1, k)
	b.level = 0; b.attack = true; b._flank(f); ok("REQ-307-not-in-a-first-war", b.party.is_empty()); b.level = 1; b.attack = false; b._flank(f); ok("REQ-307-only-with-an-attack", b.party.is_empty())
	b.attack = true; b._flank(f); ok("REQ-307-one-squad-is-sent", b.party.has("id") and f.squads[b.party.id].side == 1 and f.squads[b.party.id].has("sent"))
	if b.party.is_empty(): return
	var id: int = b.party.id; var gx: float = f.squads[id].gx; f.send_all(1, f.keep_at(0) + Vector2(0, 1.9)); ok("REQ-307-goes-its-own-way", is_equal_approx(f.squads[id].gx, gx) and absf(gx) > f.HALF - 1.5)
	var pal := Realm.thaw(f.freeze(), conf); ok("REQ-307-is-kept", pal != null and pal.brain.party.get("id", -1) == id)
	var cried := false; for q in 60 * 34:
		if q % 60 == 0: b._flank(f)
		f.step(); cried = cried or f.notes.any(func(e: Dictionary) -> bool: return e.type == "flank"); f.events.clear(); f.notes.clear()
	ok("REQ-307-is-cried-out", cried); f.squads[id].dead = true; if not b.party.is_empty(): b.party.id = id; b._flank(f)
	ok("REQ-307-ends", b.party.is_empty() and b.party_t > f.clock())
func _smithy() -> void: ## the forge (PG-REQ-306)
	var f := mk(); f.brain.next = 1e9; var S: Dictionary = f.side[0]; ok("REQ-306-not-before-the-last-age", f.why_not_rise(0, "blade") == "age"); S.age = 3; S.stock = [2000.0, 2000.0, 2000.0]; S.marks = ["tower", "drill"]
	var g_: int = f.muster(0, Sim.Kind.LIGHT); var man: int = f.squads[g_].m[0]; f.hp[man] *= 0.5; S.struck = 1e9; var full0 := f.max_hp(0, Sim.Kind.LIGHT) # under attack, so that nobody recovers meanwhile
	ok("REQ-306-one-of-two", f.ladder(0).marks == ["blade", "plate"] and f.why_not_rise(0, "ram") == "age" and f.rise(0, "plate") == "" and f.why_not_rise(0, "blade") == "age"); ok("REQ-306-is-paid", S.stock[0] < 1800.0); run(f, 16.5)
	ok("REQ-306-the-army-is-bettered", f.crafts(0) == ["plate"] and S.age == 3 and f.max_hp(0, Sim.Kind.LIGHT) > full0 * 1.15 and absf(f.hp[man] / f.max_hp(0, Sim.Kind.LIGHT) - 0.5) < 0.02 and f.max_hp(1, Sim.Kind.LIGHT) < full0)
	var pal := Realm.thaw(f.freeze(), conf); ok("REQ-306-is-kept", pal != null and pal.crafts(0) == ["plate"] and pal.state_hash() == f.state_hash())
	f.rise(0, "levy"); run(f, 18.5); ok("REQ-306-one-man-more", f.squads[f.muster(0, Sim.Kind.LIGHT)].m.size() == 7 and f.squads[f.muster(1, Sim.Kind.LIGHT)].m.size() == 6)
	var whole: float = S.full; f.rise(0, "bastion"); run(f, 20.5); ok("REQ-306-the-keep-is-bettered", S.full > whole * 1.2 and f.ladder(0).is_empty() and f.why_not_rise(0, "ram") == "age")
	var old := mk(); old.side[0].erase("forge"); old.step(); ok("REQ-306-older-battles", old.crafts(0).is_empty())
	var fo := mk(); fo.brain.level = 1; fo.brain.next = 0.0; fo.tick = 400 * 60; fo.side[1].age = 3; fo.side[1].marks = ["market", "foundry"]; fo.side[1].stock = [900.0, 900.0, 900.0]; run(fo, 22.0); ok("REQ-306-he-uses-it-too", fo.crafts(1).size() >= 1, str(fo.crafts(1)))
	ok("REQ-306-words", conf.forge.does.keys().all(func(q: String) -> bool: return Tx.t("r_" + q) != "r_" + q and Tx.t("r_%s_d" % q) != "r_%s_d" % q))
func _gallop() -> void: ## a charge needs room, and spears stop it (PG-REQ-226)
	var blow := func(run_: float, k: int) -> Array:
		var r := mk(); clear(r); r.brain.next = 1e9; var h := r.muster(0, Sim.Kind.LANCER); var e := r.muster(1, k); var i: int = r.squads[h].m[0]; var t: int = r.squads[e].m[0]
		for q: int in r.squads[h].m + r.squads[e].m: r.x[q] = -5.0; r.d[q] = 5.0
		for q: int in r.squads[e].m: r.x[q] = 5.0; r.d[q] = 20.0
		r.x[i] = 0.0; r.d[i] = 14.0; r.x[t] = 0.0; r.d[t] = 14.6; r.ran[i] = run_; var a := r.hp[t]; var b := r.hp[i]; r._ride(i, t); return [a - r.hp[t], b - r.hp[i], r.ran[i]]
	var slow: Array = blow.call(0.5, Sim.Kind.GUARD); var fast: Array = blow.call(4.0, Sim.Kind.GUARD); ok("REQ-226-a-gallop-strikes-harder", fast[0] > slow[0] * 1.4 and fast[2] == 0.0, "%s %s" % [slow, fast])
	var s1: Array = blow.call(0.5, Sim.Kind.LIGHT); var s2: Array = blow.call(4.0, Sim.Kind.LIGHT); ok("REQ-226-spears-stop-it", is_equal_approx(s1[0], s2[0]) and s1[1] == 0.0 and s2[1] > 5.0, "%s %s" % [s1, s2])
	for guarded: bool in [false, true]:
		var r := Realm.new(conf, 5, "boom", "vale", 1); clear(r); var h := r.muster(1, Sim.Kind.LANCER); var bow := r.muster(0, Sim.Kind.ARCHER); var by := r.muster(0, Sim.Kind.LIGHT)
		for q: int in r.squads[h].m: r.x[q] = 0.0; r.d[q] = 16.0
		for q: int in r.squads[bow].m: r.x[q] = 3.0; r.d[q] = 11.0
		for q: int in r.squads[by].m: r.x[q] = 3.5 if guarded else -5.0; r.d[q] = 11.0
		r.brain._raid(r); var at := Vector2(r.squads[h].gx, r.squads[h].gd); ok("REQ-226-the-enemy-rides-at-" + ("no-guarded-bows" if guarded else "lone-bows"), (at.distance_to(Vector2(3.0, 11.0)) < 1.0) != guarded, str(at))
func _storm() -> void: ## men sent against the keep strike the keep (PG-REQ-231)
	var missed := []
	for sd in range(1, 9):
		var r := Realm.new(conf, sd, "wall", "vale", 1); r.brain.next = 1e9; r.side[1].hp = 0.5; var id := r.muster(0, Sim.Kind.GIANT)
		for i: int in r.squads[id].m: r.x[i] = 0.0; r.d[i] = r.keep_at(1).y - 1.1
		r.send_all(0, Vector2(0, 25.0))
		for q in 360: if r.out == Realm.Out.RUN: r.step()
		if r.out != Realm.Out.WIN: missed.append(sd)
	ok("REQ-231-the-giant-breaks-the-gate", missed.is_empty(), str(missed))
	var r := mk(); clear(r); r.brain.next = 1e9; var id := r.muster(0, Sim.Kind.GUARD); var v := r.muster(1, Sim.Kind.PEASANT); var at := r.keep_at(1); var was: float = r.side[1].hp
	for i: int in r.squads[id].m: r.x[i] = 0.0; r.d[i] = at.y - float(r.R.keep.deep) - 0.3
	for i: int in r.squads[v].m: r.x[i] = 3.2; r.d[i] = at.y - 2.5
	r.send_all(0, Vector2(0, 25.0)); for q in 480: if r.out == Realm.Out.RUN: r.step()
	ok("REQ-231-the-wall-before-villagers", r.side[1].hp < was, "%s of %s" % [r.side[1].hp, was])
func _caravan() -> void: ## the merchant's wagon (PG-REQ-218)
	for land_: String in ["glen", "bank", "gate", "rift", "mesa", "crag", "marsh", "steppe"]: # every man finds his way over the field, and nothing of worth lies where nobody can stand (PG-REQ-323)
		for k_: int in [Sim.Kind.LANCER, Sim.Kind.LIGHT]:
			var b_ := Realm.new(conf, 5, "boom", land_, 0); clear(b_); b_.brain.next = 1e9; var id_ := b_.muster(0, k_); var to_: Vector2 = b_.lie.open(Vector2(b_.keep_at(1).x, b_.LONG - 11.0)); b_.send(id_, to_); run(b_, 75.0) # as near as the bowmen of the keep do not reach
			var far__ := 0.0; for i: int in b_.squads[id_].m: far__ = maxf(far__, Vector2(b_.x[i], b_.d[i]).distance_to(to_))
			ok("REQ-323-across-%s-%d" % [land_, k_], b_.squads[id_].m.size() == b_.men_of(0, Realm.kind_name(k_)) and far__ < 1.8, "%.2f" % far__)
			if k_ == Sim.Kind.LIGHT: ok("REQ-323-open-ground-" + land_, (b_.nodes + b_.sites).all(func(z: Dictionary) -> bool: return not b_.lie.closed(z.x, z.d)))
		var l_ := Land.of(land_); var held := 0; var tried := 0 # from anywhere on open ground, nooks and all, one gets to the middle
		for q in 160:
			var p_ := Vector2(fmod(q * 7.31, 30.0) - 15.0, 3.0 + fmod(q * 11.17, 32.0)); if l_.closed(p_.x, p_.y): continue
			var goal_ := l_.open(Vector2(0, 19)); tried += 1; var went := false
			for t in 900:
				var v_ := l_.way(p_, goal_); var n_ := p_.move_toward(v_, 0.06); if l_.closed(n_.x, n_.y): n_ = Vector2(n_.x, p_.y) if not l_.closed(n_.x, p_.y) else Vector2(p_.x, n_.y) if not l_.closed(p_.x, n_.y) else p_
				p_ = n_; if p_.distance_to(goal_) < 0.5: went = true; break
			if not went: held += 1
		ok("REQ-323-no-nook-holds-a-man-" + land_, held == 0 and tried > 60, "%d of %d" % [held, tried])
	var w1 := Realm.new(conf, 5, "boom", "glen", 0); clear(w1); w1.brain.next = 1e9; var g1 := w1.muster(0, Sim.Kind.LIGHT); var e1 := w1.muster(1, Sim.Kind.ARCHER); var i1: int = w1.squads[g1].m[0]; var m1 := w1._might(i1) # men who have fought and lived (PG-REQ-331)
	w1._credit(Sim.Kind.LIGHT, 0, w1.centre(g1), 3.0); ok("REQ-331-not-yet", w1.grade(w1.squads[g1]) == 0); w1.hurt(w1.squads[e1].m[0], 9999.0, w1.x[i1], w1.d[i1], Sim.Kind.LIGHT)
	ok("REQ-331-raised", w1.grade(w1.squads[g1]) == 1 and absf(w1._might(i1) / m1 - 1.12) < 0.001 and w1.notes.any(func(o: Dictionary) -> bool: return o.type == "raised" and o.side == 0)); ok("REQ-331-kept", w1.grade(Realm.thaw(w1.freeze(), conf).squads[g1]) == 1)
	ok("REQ-332-bravest", w1.bravest() == w1.squads[g1] and w1.elites == 0); w1._credit(Sim.Kind.LIGHT, 0, w1.centre(g1), 6.0); ok("REQ-332-elite-counted", w1.grade(w1.squads[g1]) == 2 and w1.elites == 1); w1.squads[g1].won = 4.0; var mb1 := {}; Merits.add(mb1, "elites", 10); ok("REQ-332-merit", Merits.claim(mb1, "elite10") == 500)
	for calm: float in [0.0, 480.0]: # a first war leaves our keep alone (PG-REQ-334)
		var w3 := Realm.new(conf, 5, "boom", "glen", 0); clear(w3); w3.brain.next = 1e9; w3.brain.meek = calm; w3.brain.attack = true; for z3: Dictionary in w3.sites: z3.own = 1
		var a3 := w3.muster(1, Sim.Kind.LIGHT); w3.muster(1, Sim.Kind.LIGHT); w3.muster(1, Sim.Kind.LIGHT); w3.brain.again = 0.0; w3.brain._march(w3, conf.foes[w3.brain.who]); var g3 := Vector2(w3.squads[a3].gx, w3.squads[a3].gd); ok("REQ-334-keep-%s" % ("spared" if calm > 0.0 else "stormed"), (g3.distance_to(w3.keep_at(0)) > 8.0) == (calm > 0.0), str(g3))
	var w4 := Wars.raise(conf, "V1", "", 5); var top4 := 0
	while w4.out == Realm.Out.RUN and w4.clock() < 300.0: w4.step(); w4.events.clear(); w4.notes.clear(); top4 = maxi(top4, w4.count(1) - w4.count(1, Sim.Kind.PEASANT))
	ok("REQ-334-few-men", top4 >= 3 and top4 <= 6, str(top4)) # one more may be hired from a tent
	ok("REQ-334-first-war", Wars.raise(conf, "V1", "", 5).brain.meek == 480.0 and Wars.raise(conf, "V2", "", 5).brain.meek == 0.0)
	var w5 := Wars.raise(conf, "V2", "", 5); w5.brain.next = 1e9; w5.duty_t = 0.01; w5.step(); ok("REQ-338-order-comes", not w5.duty.is_empty() and w5.duty_n == 1 and w5.duty_at() != Vector2.INF, str(w5.duty)) # orders from the court (PG-REQ-338)
	w5.duty = {"k": "take", "at": 1, "t": 50.0, "got": 0, "need": 1}; w5.sites[1].own = 0; var s5: Array = w5.side[0].stock.duplicate(); w5._duty(); ok("REQ-338-done-pays", w5.duty.is_empty() and w5.duty_won == 1 and is_equal_approx(w5.side[0].stock[0], s5[0] + 80.0) and is_equal_approx(w5.side[0].stock[1], s5[1] + 80.0))
	w5.duty = {"k": "raid", "at": 0, "t": 0.005, "got": 1, "need": 4}; s5 = w5.side[0].stock.duplicate(); w5._duty(); ok("REQ-338-let-go-costs-nothing", w5.duty.is_empty() and w5.side[0].stock == s5 and w5.duty_won == 1)
	w5.duty = {"k": "raid", "at": 0, "t": 50.0, "got": 0, "need": 4}; var h5 := range(w5.n).filter(func(i: int) -> bool: return w5.alive[i] and w5.foe[i] == 1 and w5.kind[i] == Sim.Kind.PEASANT); w5.hurt(h5[0], 9999.0, 0.0, 0.0, Sim.Kind.LIGHT); ok("REQ-338-counts-the-hands", w5.duty.got == 1); ok("REQ-338-kept", Realm.thaw(w5.freeze(), conf).duty.got == 1)
	var v3 := Wars.raise(conf, "S5", "", 5); v3.brain.next = 1e9; var far3 := v3.muster(1, Sim.Kind.LIGHT); var gen3 := v3.muster(1, Sim.Kind.CATAPULT); v3.step(); v3.brain._ward(v3); ok("REQ-343-quiet-at-peace", v3.brain.wards.is_empty())
	v3.nodes.filter(func(z: Dictionary) -> bool: return z.side == 1)[0]["rob"] = 0; v3.brain._ward(v3); ok("REQ-343-one-turns-back", v3.brain.wards.size() == 1 and v3.squads[v3.brain.wards[0]].has("sent") and not gen3 in v3.brain.wards and far3 >= 0); ok("REQ-343-kept", Realm.thaw(v3.freeze(), conf).brain.wards == v3.brain.wards)
	var w3: int = v3.brain.wards[0]; v3.brain._ward(v3); ok("REQ-343-goes-back-when-they-are-gone", v3.brain.wards.is_empty() and not v3.squads[w3].has("sent"))
	var v4 := Wars.raise(conf, "F4", "", 5); v4.brain.level = 1; v4.muster(1, Sim.Kind.LIGHT); v4.nodes.filter(func(z: Dictionary) -> bool: return z.side == 1)[0]["rob"] = 0; v4.brain._ward(v4); ok("REQ-343-not-in-the-first-chapters", v4.brain.wards.is_empty())
	var old8 := {"wars": {}}; for w8: Dictionary in Wars.all(conf): if w8.id[0] != "G": old8.wars[w8.id] = 7
	ok("REQ-344-opens-for-who-had-won-all", Wars.front(conf, old8) == "G1" and Wars.open(conf, old8, "G1") and not Wars.open(conf, old8, "G2"))
	var hunt5 := Wars.raise(conf, "G5", "", 5); hunt5.brain.hunt_t = 0.0; hunt5.notes.clear(); hunt5.brain._ride(hunt5); var lord5 := -1
	for i5 in hunt5.squads.size(): if hunt5.squads[i5].side == 1 and hunt5.squads[i5].kind == Sim.Kind.GENERAL: lord5 = i5
	ok("REQ-345-he-rides-out", lord5 >= 0 and hunt5.brain.hunt_out and Vector2(hunt5.squads[lord5].gx, hunt5.squads[lord5].gd).distance_to(hunt5.keep_at(1)) > 6.0 and hunt5.notes.any(func(v: Dictionary) -> bool: return v.type == "ride"))
	hunt5.chiefs[1] = hunt5.chief(1); hunt5.hp[hunt5.chiefs[1]] = 1.0; hunt5.brain._ride(hunt5); ok("REQ-345-hurt-he-goes-home", not hunt5.brain.hunt_out and Vector2(hunt5.squads[lord5].gx, hunt5.squads[lord5].gd).distance_to(hunt5.keep_at(1)) < 4.0 and hunt5.notes.back().type == "ride_home" and hunt5.notes.back().hurt)
	var still5 := Wars.raise(conf, "L5", "", 5); still5.brain.hunt_t = 0.0; still5.brain._ride(still5); ok("REQ-345-only-where-told", not still5.brain.hunt_out)
	ok("REQ-349-night-falls-only-on-evenings", Wars.all(conf).filter(func(w9: Dictionary) -> bool: return w9.has("fall")).size() == 7 and Wars.all(conf).all(func(w9: Dictionary) -> bool: return not w9.has("fall") or w9.sky == "dusk" and float(w9.fall) > 60.0))
	var dark8 := Wars.raise(conf, "G4", "", 5); var thief8 := dark8.muster(1, Sim.Kind.LANCER)
	for i8: int in dark8.squads[thief8].m: dark8.x[i8] = -2.0; dark8.d[i8] = 15.0
	var lord8 := dark8.muster(1, Sim.Kind.GENERAL); for i8: int in dark8.squads[lord8].m: dark8.x[i8] = -2.0; dark8.d[i8] = 15.0
	var creep8 := Wars.raise(conf, "G4", "", 5); creep8.brain.next = 1e9; var rider8 := creep8.muster(0, Sim.Kind.LANCER); var spot8 := creep8.lie.open(Vector2(0.0, 19.0))
	var put8 := func(p8: Vector2) -> void:
		for i8: int in creep8.squads[rider8].m: creep8.x[i8] = p8.x; creep8.d[i8] = p8.y
		creep8.squads[rider8].gx = p8.x; creep8.squads[rider8].gd = p8.y
	for q8: Dictionary in creep8.squads: if q8.side == 1: for i8: int in (q8.m as Array).duplicate(): creep8._release(i8)
	creep8.pales.append({"x": spot8.x, "d": spot8.y, "s": 1, "hp": 60.0, "t": 1.0}); put8.call(spot8); for t8 in 12: creep8._lurk(); creep8.tick += 1
	var lit8: bool = creep8.squads[rider8].get("hid", false); creep8.pales.clear(); for t8 in 12: creep8._lurk(); creep8.tick += 1
	ok("REQ-351-the-dark-hides-ours", not lit8 and creep8.squads[rider8].hid and creep8.veil[creep8.squads[rider8].m[0]] == 2, "%s %s" % [lit8, creep8.squads[rider8].get("hid")])
	var prey8 := creep8.muster(1, Sim.Kind.ARCHER); for i8: int in creep8.squads[prey8].m: creep8.x[i8] = spot8.x + 1.6; creep8.d[i8] = spot8.y
	creep8.notes.clear(); for t8 in 12: creep8._lurk(); creep8.tick += 1
	ok("REQ-351-and-falls-on-him", float(creep8.squads[rider8].amb) > 2.0 and creep8.notes.any(func(n8: Dictionary) -> bool: return n8.type == "ambush" and n8.dim))
	ok("REQ-353-raids-are-counted", creep8.raids == 1); var camp8 := Wars.raise(conf, "K4", "", 5); ok("REQ-353-a-war-of-raids", camp8.goal.type == "raid" and camp8.night() and Wars.aim(camp8.goal).contains(str(int(camp8.goal.n))))
	ok("REQ-352-he-knows-where", creep8.raided.distance_to(creep8.centre(rider8)) < 1.0); creep8.brain.level = 1; creep8.side[1].stock[1] = 300.0; creep8.brain.lit_at = Vector2.INF
	var hands8 := [creep8.muster(1, Sim.Kind.PEASANT), creep8.muster(1, Sim.Kind.PEASANT), creep8.muster(1, Sim.Kind.PEASANT)]; for h8: int in hands8: creep8.squads[h8].node = 0
	creep8.raided = creep8.lie.open(creep8.keep_at(1) + Vector2(0, -6.0)); put8.call(spot8 + Vector2(0, -12.0)); creep8.brain._stake(creep8); creep8.brain.stake_t = 0.0; creep8.brain._stake(creep8)
	ok("REQ-352-and-lights-it", creep8.squads.any(func(q8: Dictionary) -> bool: return q8.side == 1 and q8.has("pale") and (q8.pale as Vector2).distance_to(creep8.raided) < 1.0), str(creep8.raided))
	var noon8 := Wars.raise(conf, "G2", "", 5); ok("REQ-351-only-by-night", not noon8.night() and creep8.night() and not Wars.raise(conf, "S3", "", 5).night())
	var shut8 := dark8.unseen().has(lord8); dark8.brain.hunt_out = true; ok("REQ-350-a-riding-lord-is-seen", shut8 and not dark8.unseen().has(lord8)); dark8.brain.hunt_out = false
	ok("REQ-348-the-dark-hides-him", dark8.unseen().has(thief8)); for i8: int in dark8.squads[thief8].m: dark8.x[i8] = dark8.keep_at(0).x; dark8.d[i8] = dark8.keep_at(0).y + 5.0
	for i8: int in dark8.squads[thief8].m: dark8.x[i8] = -2.0; dark8.d[i8] = 15.0
	dark8.pales.append({"x": -2.0, "d": 12.0, "s": 0, "hp": 60.0, "t": 0.5}); var half8 := dark8.unseen().has(thief8); dark8.pales[0].t = 1.0; ok("REQ-350-stakes-carry-fire", half8 and not dark8.unseen().has(thief8)); dark8.pales.clear()
	for i8: int in dark8.squads[thief8].m: dark8.x[i8] = dark8.keep_at(0).x; dark8.d[i8] = dark8.keep_at(0).y + 5.0
	ok("REQ-348-fire-shows-him", not dark8.unseen().has(thief8) and not dark8.unseen().keys().any(func(k8: int) -> bool: return dark8.squads[k8].side == 0))
	var far4 := Wars.raise(conf, "G2", "", 5); ok("REQ-344-far-fields", far4.nodes.size() == 12 and range(6).all(func(i: int) -> bool: return far4.nodes[i].side == 0 and far4.nodes[i + 6].side == 1) and far4.squads.all(func(q: Dictionary) -> bool: return q.kind != Sim.Kind.PEASANT or far4.nodes[q.node].side == q.side) and far4.nodes.filter(func(z: Dictionary) -> bool: return Vector2(z.x, z.d).distance_to(far4.keep_at(z.side)) > 7.5).size() == 4)
	var e4 := Wars.raise(conf, "G2", "", 5); ok("REQ-344-the-steppe", e4.lie != null and e4.sites.size() == 5 and e4.bush.size() == 14 and e4.nodes.all(func(z: Dictionary) -> bool: return not e4.lie.closed(z.x, z.d)) and e4.bush.all(func(z: Array) -> bool: return not e4.lie.closed(z[0], z[1])))
	e4.brain.next = 1e9; for q4: Dictionary in e4.squads: if q4.kind != Sim.Kind.PEASANT: for i4: int in (q4.m as Array).duplicate(): e4._release(i4)
	var u4 := e4.muster(0, Sim.Kind.LANCER); var z4: Dictionary = e4.nodes.filter(func(z: Dictionary) -> bool: return z.side == 1)[0]
	for i4: int in e4.squads[u4].m: e4.x[i4] = z4.x; e4.d[i4] = z4.d
	e4.side[1].stock[z4.what] = 0.0; for k4 in 60: e4._loot()
	ok("REQ-344-an-empty-store-counts-too", is_equal_approx(snappedf(e4.looted[0], 0.01), 3.0), str(e4.looted)); e4.looted[0] = float(e4.goal.n) - 0.01; e4._loot(); ok("REQ-344-won-by-plunder", e4.out == Realm.Out.WIN and e4.why == "plunder" and Wars.shields(e4) & 1 == 1 and Tx.t("r_why_plunder_win") != "r_why_plunder_win")
	var o4 := Wars.raise(conf, "G4", "", 5); o4.looted = [10.0, float(o4.goal.n)]; for q4: Dictionary in o4.squads: if q4.kind != Sim.Kind.PEASANT: q4.dead = true; for i4: int in (q4.m as Array).duplicate(): o4._release(i4)
	var y4 := o4.muster(1, Sim.Kind.LANCER); var h4: Dictionary = o4.nodes.filter(func(z: Dictionary) -> bool: return z.side == 0)[0]; o4.brain.reive_t = 0.0; o4.brain._reive(o4); ok("REQ-344-he-rides-out-too", o4.brain.reiver == y4 and o4.squads[y4].has("sent"))
	for i4: int in o4.squads[y4].m: o4.x[i4] = h4.x; o4.d[i4] = h4.d
	var o5: float = o4.looted[1]; o4.looted[1] = 0.0; o4._loot(); ok("REQ-344-his-count-is-half", is_equal_approx(o4.looted[1], 3.0 * Sim.DT * 0.5), str(o4.looted[1])); o4.looted[1] = o5
	o4._loot(); ok("REQ-344-he-can-win-by-it", o4.out == Realm.Out.LOSE and o4.why == "plunder")
	for wl: String in ["F1", "V1"]:
		var l9 := Wars.raise(conf, wl, "", 5); l9.brain.next = 1e9
		for q9: Dictionary in l9.squads: if q9.kind != Sim.Kind.PEASANT: for i9: int in (q9.m as Array).duplicate(): l9._release(i9)
		var z9: Dictionary = l9.nodes.filter(func(z: Dictionary) -> bool: return z.side == 1 and z.what == 0)[0]; var u9 := l9.muster(0, Sim.Kind.LANCER)
		for i9: int in l9.squads[u9].m: l9.x[i9] = z9.x; l9.d[i9] = z9.d
		l9.side[1].stock[0] = 100.0; var mine9: float = l9.side[0].stock[0]; for k9 in 60: l9._loot()
		var got9: float = l9.side[0].stock[0] - mine9
		if wl == "V1": ok("REQ-342-not-in-the-lesson", got9 == 0.0); continue
		ok("REQ-342-carries-off", is_equal_approx(snappedf(got9, 0.01), 3.0) and is_equal_approx(l9.side[1].stock[0] + got9, 100.0), str(got9)); ok("REQ-342-told-once", l9.notes.filter(func(o: Dictionary) -> bool: return o.type == "loot").size() == 1)
		var g9 := l9.muster(1, Sim.Kind.LIGHT); for i9: int in l9.squads[g9].m: l9.x[i9] = z9.x; l9.d[i9] = z9.d + 1.0
		mine9 = l9.side[0].stock[0]; l9._loot(); ok("REQ-342-not-while-guarded", l9.side[0].stock[0] == mine9 and not z9.has("rob"))
	var p8 := Wars.raise(conf, "F1", "", 5); p8.brain.next = 1e9; p8.brain.stake_t = 1e9; var at8 := Vector2.INF
	for zz in 400: var c8 := Vector2(fmod(zz * 0.77, p8.HALF * 2.0 - 2.0) - p8.HALF + 1.0, 9.0 + fmod(zz * 0.31, 7.0)); if p8.node_near(c8, 0) < 0 and p8.can_fence(0, c8) and p8.lie.open(c8 + Vector2(0, 5.0)).distance_to(c8 + Vector2(0, 5.0)) < 0.05: at8 = c8; break
	ok("REQ-340-open-ground", at8 != Vector2.INF); ok("REQ-340-not-at-the-gate", not p8.can_fence(0, p8.keep_at(0) + Vector2(0, 1.5)))
	var h8 := range(p8.squads.size()).filter(func(id: int) -> bool: return p8.squads[id].side == 0 and p8.squads[id].kind == Sim.Kind.PEASANT and not p8.squads[id].dead); p8.send(h8[0], at8); ok("REQ-340-order-given", p8.squads[h8[0]].has("pale"))
	for zz in 60 * 60: p8.step(); p8.events.clear(); if p8.pales.size() == 1 and p8.pales[0].t >= 1.0: break
	ok("REQ-340-built", p8.pales.size() == 1 and p8.pales[0].t >= 1.0, str(p8.pales)); ok("REQ-340-back-to-work", not p8.squads[h8[0]].has("pale") and p8.squads[h8[0]].node >= 0); ok("REQ-340-kept", Realm.thaw(p8.freeze(), conf).pales.size() == 1)
	if p8.pales.size() == 1:
		for sd8 in [0, 1]:
			var id8 := p8.muster(sd8, Sim.Kind.LANCER); var i8: int = p8.squads[id8].m[0]; p8.x[i8] = at8.x; p8.d[i8] = at8.y; p8.ran[i8] = 9.0; p8.hp[i8] = p8.max_hp(sd8, Sim.Kind.LANCER); var hp8: float = p8.hp[i8]; var st8: float = p8.pales[0].hp; p8._pales()
			ok("REQ-340-stops-only-his-horse-%d" % sd8, (p8.ran[i8] == 0.0 and p8.hp[i8] < hp8 and p8.pales[0].hp < st8) if sd8 == 1 else (p8.ran[i8] == 9.0 and p8.hp[i8] == hp8))
		p8.pales[0].hp = 0.01; p8._pales(); ok("REQ-340-comes-down", p8.pales.is_empty())
	var w7 := Wars.raise(conf, "S5", "", 5); w7.brain.next = 1e9; w7.muster(1, Sim.Kind.LIGHT); w7.step(); w7.duty = {"k": "take", "at": 1, "t": 60.0, "got": 0, "need": 1}; w7.duty_n = 1; w7.brain._foil(w7); ok("REQ-339-not-the-first", w7.brain.foiler < 0)
	w7.duty_n = 2; w7.brain._foil(w7); ok("REQ-339-sends-one", w7.brain.foiler >= 0 and w7.squads[w7.brain.foiler].has("sent") and w7.duty.has("foe")); ok("REQ-339-kept", Realm.thaw(w7.freeze(), conf).brain.foiler == w7.brain.foiler)
	var f7: int = w7.brain.foiler; w7.sites[1].own = 0; var s7: Array = w7.side[0].stock.duplicate(); w7._duty(); w7.brain._foil(w7); ok("REQ-339-pays-more-and-lets-go", is_equal_approx(w7.side[0].stock[0], s7[0] + 120.0) and w7.brain.foiler < 0 and not w7.squads[f7].has("sent"))
	var w6 := Wars.raise(conf, "V1", "", 5); w6.duty_t = 0.01; w6._duty(); ok("REQ-338-not-in-the-first-war", w6.duty.is_empty())
	var w2 := Realm.new(conf, 5, "boom", "glen", 1); clear(w2); w2.brain.next = 1e9; var v2 := w2.muster(1, Sim.Kind.LIGHT); var u2 := w2.muster(1, Sim.Kind.LIGHT); w2.squads[v2]["won"] = 5.0; w2.send(v2, Vector2(0, 19)); run(w2, 12.0); for i2: int in w2.squads[v2].m: w2.hp[i2] *= 0.3 # the colours, and those who are spared (PG-REQ-333)
	w2.brain._spare(w2); ok("REQ-333-veterans-spared", w2.brain.nursed == v2 and w2.squads[v2].has("sent") and not w2.squads[u2].has("sent")); ok("REQ-333-kept", Realm.thaw(w2.freeze(), conf).brain.nursed == v2); run(w2, 90.0); w2.brain._spare(w2); ok("REQ-333-comes-back", w2.brain.nursed == -1 and not w2.squads[v2].has("sent") and not w2.worn_out(w2.squads[v2]))
	w2.squads[u2]["won"] = 11.0; var gold2: float = w2.side[0].stock[2]; for i2: int in w2.squads[u2].m.duplicate(): w2.hurt(i2, 9999.0, 0.0, 0.0, -2)
	run(w2, 0.2); ok("REQ-333-colours-taken-once", is_equal_approx(w2.side[0].stock[2], gold2 + 60.0), "%.0f to %.0f" % [gold2, w2.side[0].stock[2]])
	for j1: int in w1.squads[e1].m.duplicate(): w1.hurt(j1, 9999.0, 0.0, 0.0, -2)
	w1.send(g1, w1.keep_at(0)); run(w1, 3.0); var size1 := int(w1.squads[g1].size); w1.hurt(w1.squads[g1].m[-1], 9999.0, 0.0, 0.0, -2); w1.hp[i1] *= 0.5; w1.side[0].stock = [500.0, 500.0, 500.0]; var hp1 := w1.hp[i1]; run(w1, 14.0)
	var alive1: Array = w1.squads[g1].m.filter(func(q: int) -> bool: return w1.alive[q] == 1); ok("REQ-331-mended-and-filled", w1.hp[i1] > hp1 * 1.4 and alive1.size() == size1 and w1.side[0].stock[0] < 500.0 and w1.grade(w1.squads[g1]) == 1, "%d of %d, %.0f to %.0f" % [alive1.size(), size1, hp1, w1.hp[i1]])
	for land_: String in ["glen", "bank", "gate", "rift", "mesa", "crag", "marsh", "steppe"]: # hired men in the tents (PG-REQ-328)
		var t_ := Realm.new(conf, 5, "boom", land_, 0); clear(t_); t_.brain.next = 1e9; var g_ := t_.muster(0, Sim.Kind.LIGHT); var good_ := t_.tents.size() == 4
		for z: Dictionary in t_.tents: good_ = good_ and not t_.lie.closed(z.x, z.d)
		var z_: Dictionary = t_.tents[0]; t_.send(g_, Vector2(z_.x, z_.d)); run(t_, 60.0); var before_ := t_.count(0); run(t_, 25.0)
		ok("REQ-328-joins-" + land_, good_ and before_ == 1 and t_.count(0) == 2 and not t_.hiring(z_), "%d -> %d" % [before_, t_.count(0)])
		if land_ != "bank": continue
		var y_: Dictionary = t_.tents[1]; ok("REQ-328-mirrored", t_.hireling(t_.tents[1]) == t_.hireling(t_.tents[3])); t_.war = "V1"; ok("REQ-328-not-in-the-first", not t_.hiring(y_)); t_.war = ""
		var back_ := Realm.thaw(t_.freeze(), conf); ok("REQ-328-kept", back_.tents == t_.tents)
	for land_: String in ["vale", "glen", "bank", "gate", "rift", "mesa", "crag", "marsh", "steppe"]: # hands on the keep mend it with wood (PG-REQ-327)
		var m_ := Realm.new(conf, 5, "boom", land_, 0); clear(m_); m_.brain.next = 1e9; var h_ := m_.muster(0, Sim.Kind.PEASANT); m_.side[0].hp = 2000.0; m_.side[0].stock = [0.0, 300.0, 0.0]; var ok_ := m_.send(h_, m_.keep_at(0)); run(m_, 30.0)
		ok("REQ-327-mends-" + land_, ok_ == "" and m_.side[0].hp > 2300.0 and absf((300.0 - m_.side[0].stock[1]) - (m_.side[0].hp - 2000.0) * 0.1) < 1.0, "%.0f wood %.0f" % [m_.side[0].hp, m_.side[0].stock[1]])
		if land_ != "bank": continue
		m_.side[0].struck = m_.clock() + 1.0; var h0: float = m_.side[0].hp; run(m_, 3.0); ok("REQ-327-rests-under-attack", m_.side[0].hp == h0)
		m_.side[0].hp = m_.side[0].full - 20.0; run(m_, 6.0); ok("REQ-327-back-to-work", m_.squads[h_].node >= 0 and m_.side[0].hp <= m_.side[0].full and m_.side[0].hp > m_.side[0].full - 1.0)
		m_.side[0].hp = 2000.0; m_.send(h_, m_.keep_at(0)); m_.send(h_, m_.keep_at(0) + Vector2(4, 3)); ok("REQ-327-called-away", m_.menders(0) == 0)
		m_.send(h_, m_.keep_at(0)); m_.side[0].stock[1] = 5.0; run(m_, 20.0); ok("REQ-327-no-wood-no-work", m_.menders(0) == 0 and m_.side[0].stock[1] >= 0.0)
	var w_ := Realm.new(conf, 5, "boom", "bank", 0); clear(w_); w_.brain.next = 1e9; var full_: float = w_.side[1].hp; w_.batter(1, 10.0, Sim.Kind.CATAPULT, 0.0, 0.0); var early: float = full_ - float(w_.side[1].hp) # a long war wears the walls (PG-REQ-326)
	w_.tick = int(479.5 / Realm.DT); run(w_, 1.0); ok("REQ-326-told-once", w_.worn() > 1.0); w_.tick = int(600.0 / Realm.DT); var was__: float = w_.side[1].hp; w_.batter(1, 10.0, Sim.Kind.CATAPULT, 0.0, 0.0)
	ok("REQ-326-walls-wear", absf((was__ - float(w_.side[1].hp)) / early - 4.0) < 0.05, "%.2f" % ((was__ - float(w_.side[1].hp)) / early))
	var o_: Realm = Wars.raise(conf, "V2", "", 3); clear(o_); o_.brain.next = 1e9; o_.news_n = 9; o_.cart_t = 0.01; run(o_, 1.0); ok("REQ-322-open-valley-has-a-wagon", o_.lie != null and o_.land == "glen" and not o_.cart.is_empty())
	var clear_ := true; var came := Vector2(o_.cart.x, o_.cart.d)
	var walk := func(q: Realm, secs: float) -> bool:
		for i in int(secs * 60):
			if q.cart.is_empty(): return true
			q.step(); q.events.clear(); q.notes.clear()
			if not q.cart.is_empty() and absf(q.cart.x) < 16.0 and q.lie.closed(q.cart.x, q.cart.d): return false
		return true
	clear_ = walk.call(o_, 30.0); ok("REQ-322-it-keeps-to-the-road", clear_ and Vector2(o_.cart.x, o_.cart.d).distance_to(came) > 8.0, str(o_.cart))
	for s in 2:
		var g_: Realm = Realm.thaw(o_.freeze(), conf); g_.brain.next = 1e9; var id := g_.muster(s, Sim.Kind.LIGHT); var stock: float = g_.side[s].stock[1]
		for i: int in g_.squads[id].m: g_.x[i] = g_.cart.x; g_.d[i] = g_.cart.d
		g_.squads[id].gx = g_.cart.x; g_.squads[id].gd = g_.cart.d; run(g_, 5.0); ok("REQ-322-taken-%d" % s, g_.cart.get("own", -1) == s); var free_: bool = walk.call(g_, 90.0)
		ok("REQ-322-home-by-the-road-%d" % s, free_ and g_.cart.is_empty() and g_.hauled[s] == 1 and g_.side[s].stock[1] >= stock + 80.0, str(g_.cart))
	var C: Dictionary = conf.caravan; var r := mk(); clear(r); r.brain.next = 1e9; run(r, float(C.first) + 5.0); ok("REQ-218-a-wagon-comes", not r.cart.is_empty() and r.cart.own == -1 and absf(r.cart.d - r.LONG * 0.5) < 0.01)
	run(r, 60.0); ok("REQ-218-it-leaves-if-nobody-cares", r.cart.is_empty() and r.cart_t > 0.0)
	r.cart_t = 0.01; run(r, 12.0); var q := r.muster(0, Sim.Kind.LIGHT); var put := func(id: int, x_: float, d_: float) -> void: for i: int in r.squads[id].m: r.x[i] = x_ + 0.1 * (i % 3); r.d[i] = d_; r.squads[id].gx = x_; r.squads[id].gd = d_
	put.call(q, r.cart.x, r.cart.d); var was: float = r.cart.x; run(r, 1.0); ok("REQ-218-it-stops-for-soldiers", absf(r.cart.x - was) < 0.02 and r.cart.take > 0.2)
	run(r, 2.6); ok("REQ-218-three-seconds-and-it-is-ours", r.cart.own == 0)
	put.call(q, 4.5, 4.0); run(r, 3.0); var e := r.muster(1, Sim.Kind.LIGHT); put.call(e, r.cart.x, r.cart.d); run(r, 6.5); ok("REQ-218-it-can-be-taken-back", not r.cart.is_empty() and r.cart.own == 1, str(r.cart))
	put.call(e, 4.5, 18.0); var had: Array = r.side[1].stock.duplicate(); run(r, 40.0); ok("REQ-218-it-pays-at-the-keep", r.cart.is_empty() and r.side[1].stock[0] >= had[0] + 90.0 and r.side[1].stock[2] >= had[2] + 90.0, "%s %s" % [had, r.side[1].stock])
	r = Realm.new(conf, 1, "boom", "ford"); r.brain.next = 1e9; run(r, 140.0); ok("REQ-218-no-wagon-through-the-river", r.cart.is_empty())
	r = mk(); r.cart_t = 0.01; run(r, 5.0); var c := Realm.thaw(r.freeze(), conf); run(r, 8.0); run(c, 8.0); ok("REQ-218-a-saved-war-keeps-its-wagon", c.state_hash() == r.state_hash() and not c.cart.is_empty())
func _lord() -> void: ## the commander (PG-REQ-213)
	var r := mk(); clear(r); r.step(); r.side[0].stock = [900.0, 900.0, 900.0]; ok("REQ-213-only-from-the-second-age", r.train(0, "general") == "age"); r.side[0].age = 2
	ok("REQ-213-only-one", r.train(0, "general") == "" and r.train(0, "general") == "one"); run(r, 19.0); var l := r.chief(0); ok("REQ-213-he-comes", l >= 0 and r.chief(1) < 0 and r.train(0, "general") == "one")
	var hit := func(near: bool) -> Array: # what a guard deals and bears beside his commander, and without him
		var a := r.spawn(Sim.Kind.LIGHT, false, r.x[l] + (0.8 if near else 4.5), r.d[l], 0, 0); var b := r.spawn(Sim.Kind.GIANT, true, r.x[a], r.d[a] + 0.5, 0, 0); r.hp[a] = 1000.0; r.hp[b] = 1000.0
		r.hurt(b, 100.0, r.x[a], r.d[a], Sim.Kind.LIGHT); r.hurt(a, 100.0, r.x[b], r.d[b], Sim.Kind.GIANT); var o := [1000.0 - r.hp[b], 1000.0 - r.hp[a]]; for i: int in [a, b]: r.alive[i] = 0; r.used[i] = 0; r.free.append(i)
		return o
	var w: Array = hit.call(true); var o: Array = hit.call(false); ok("REQ-213-men-near-him-strike-harder-and-bear-more", absf(w[0] / o[0] - 1.2) < 0.02 and absf(w[1] / o[1] - 0.85) < 0.02, "%s %s" % [w, o])
	var g: float = r.side[1].stock[2]; r.hurt(l, 9999.0, r.x[l], r.d[l] + 1.0, Sim.Kind.GUARD); ok("REQ-213-his-fall-is-paid-for", r.chief(0) < 0 and r.side[1].stock[2] == g + 100.0 and r.why_not_train(0, "general") == "")
