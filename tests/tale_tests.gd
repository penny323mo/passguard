extends SceneTree
## The hero story (docs/specs/HERO-STORY.md): its rules, its way through the chapters, its save, and its screen under a finger.
var fails := 0; var total := 0
func ok(id: String, c: bool, note := "") -> void: total += 1; fails += int(not c); print("PASS " if c else "FAIL ", id, "  " + note if note else "")
func _initialize() -> void: run.call_deferred()
func touch(a: Arena, p: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = 0; e.position = p; e.pressed = down; a._unhandled_input(e)
func move(a: Arena, p: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = 0; e.position = p; a._unhandled_input(e)
func tap(a: Arena, p: Vector2) -> void: touch(a, p, true); touch(a, p, false)
func steps(r: Tale, secs: float) -> void: for q in int(secs * 60): if r.out == Realm.Out.RUN: r.step(); r.events.clear(); r.notes.clear()
func foe_at(r: Tale, k: int, p: Vector2) -> int: ## one squad of theirs set down at a place
	var id := r.muster(1, k); var q: Dictionary = r.squads[id]; q.gx = p.x; q.gd = p.y
	for i: int in q.m: var o := r.off(q, r.slot[i]); r.x[i] = p.x + o.x; r.d[i] = p.y + o.y; r.px[i] = r.x[i]; r.pd[i] = r.d[i]
	return id
func run() -> void:
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/realm.json")); var T := Tale.conf(); var tx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/text.json")).zh
	ok("REQ-320-twenty-eight-chapters", T.wars.size() == 28 and (T.heroes.keys() + ["all", "road", "flag"]).all(func(h: String) -> bool: return T.wars.filter(func(w: Dictionary) -> bool: return w.hero == h).size() == 4))
	var lost := []
	for w: Dictionary in T.wars: for k: String in ["w_" + w.id, "w_%s_d" % w.id]: if not tx.has(k): lost.append(k)
	for w: Dictionary in T.wars: if (w["in"] as Array).is_empty() or w.out.size() != 2: lost.append(w.id)
	for h: String in T.heroes: for S: Dictionary in T.heroes[h].skills: for k: String in ["t_" + S.id, "t_%s_d" % S.id]: if not tx.has(k) or Ui.art(TaleHud.SKILL_PICS[S.id]) == null: lost.append(k)
	for k: String in T.perks: if not tx.has("t_p_" + k) or not tx.has("t_p_%s_d" % k) or Ui.art(TaleHud.PERK_PICS[k]) == null: lost.append(k)
	ok("REQ-244-all-words-and-pictures", lost.is_empty(), str(lost))
	var r := Tale.new(c, T, "H1", 3); var at0 := r.at_me(); r.go(r.keep_at(0) + Vector2(2.5, 1.5)); steps(r, 5.0); ok("REQ-245-walks-where-told", r.at_me().distance_to(r.keep_at(0) + Vector2(2.5, 1.5)) < 0.6, "%s to %s" % [at0, r.at_me()])
	for k: String in ["rift", "mesa", "crag", "glen", "bank", "gate", "marsh"]: # REQ-251: every place can be reached, and from both keeps alike
		var l := Land.of(k); var bad := []
		for z: Array in l.sites.map(func(o: Dictionary) -> Array: return [o.x, o.d]) + l.perch + l.camps:
			var a := l.grid.get_id_path(l._cell(l.keeps[0] + Vector2(0, 2)), l._free(l._cell(Vector2(z[0], z[1])))).size(); var b := l.grid.get_id_path(l._cell(l.keeps[1] - Vector2(0, 2)), l._free(l._cell(Vector2(-z[0], l.long - z[1])))).size()
			if a < 5 or absi(a - b) > maxi(3, a / 12): bad.append([z, a, b])
		ok("REQ-251-%s-fair" % k, bad.is_empty() and l.perch.size() >= 4 and l.camps.size() == 4 and l.half * 2.0 * l.long > 13.0 * 28.0 * 3.0 and l.keeps[0].distance_to(l.keeps[1]) > 26.0, str(bad)); ok("REQ-251-%s-heights" % k, l.perch.all(func(z: Array) -> bool: return l.at(z[0], z[1]) > 0.8))
	var vg := Tale.new(c, T, "H1", 4); var words := TaleHud.GEAR.all(func(g: String) -> bool: return T.gear.items.has(g) and tx.has("t_g_" + g) and tx.has("t_g_%s_1" % g) and tx.has("t_g_%s_2" % g) and Ui.art("g_" + g) != null); ok("REQ-257-six-things", words and T.gear.items.size() == 6)
	var b0 := vg.blow(); var s0 := vg.silver; ok("REQ-257-buys-at-home", vg.buy("blade") == "" and vg.blow() > b0 * 1.1 and is_equal_approx(vg.silver, s0 - 120.0)); ok("REQ-257-no-credit", vg.buy("mail") == "poor" and not vg.gear.has("mail"))
	vg.silver = 5000.0; vg.x[vg.me] = 0.0; vg.d[vg.me] = 19.0; ok("REQ-257-only-at-home", vg.buy("mail") == "far"); vg.x[vg.me] = vg.keep_at(0).x; vg.d[vg.me] = vg.keep_at(0).y + 2.0
	vg.buy("blade"); vg.buy("mail"); vg.buy("mail"); ok("REQ-257-three-at-most", vg.buy("blade") == "top" and vg.buy("flag") == "" and vg.buy("cup") == "full" and vg.gear.size() == 3)
	vg._grid(); vg.hp[vg.me] *= 0.3; vg.hurt(vg.me, 5.0, 0.0, 0.0, Sim.Kind.LIGHT); ok("REQ-258-armour-guards", vg.aegis > 0.0, "%.1f" % vg.aegis)
	var sum_ := func(g: int) -> float: return vg.squads[g].m.reduce(func(q: float, i: int) -> float: return q + maxf(0.0, vg.hp[i]), 0.0)
	var gang := foe_at(vg, Sim.Kind.LIGHT, vg.at_me() + Vector2(0, 1.0)); vg._grid(); vg.blows = 2; var h0: float = sum_.call(gang); vg._cleave(vg.at_me() + Vector2(0, 1.0)); ok("REQ-258-third-blow", sum_.call(gang) < h0)
	var s1 := vg.silver; for i: int in vg.squads[gang].m.duplicate(): if vg.alive[i]: vg.hurt(i, 9999.0, 0.0, 0.0, Sim.Kind.GENERAL)
	ok("REQ-257-kills-pay", vg.silver > s1); var kept := Tale.wake(vg.freeze(), c, T); ok("REQ-257-kept-in-the-save", kept != null and kept.gear == vg.gear and is_equal_approx(kept.silver, vg.silver))
	var vc := Tale.new(c, T, "H1", 6); vc.chief_t = 0.1; steps(vc, 0.5); ok("REQ-260-chief-comes", vc.chief_at >= 0 and vc.alive[vc.chief_id] == 1 and vc.kind[vc.chief_id] == Sim.Kind.GIANT)
	var sv := vc.silver; var men := vc.count(0); vc.hurt(vc.chief_id, 99999.0, 0.0, 0.0, Sim.Kind.GENERAL); steps(vc, 0.1); ok("REQ-260-chief-pays", vc.chief_at < 0 and vc.fury > 50.0 and vc.silver >= sv + 120.0 and vc.count(0) >= men + 2 and vc.chief_t > 100.0)
	var tough_ := foe_at(vc, Sim.Kind.GUARD, Vector2(0, 19)); vc._grid(); var im: int = vc.squads[tough_].m[0]; var hh := vc.hp[im]; vc.hurt(im, 5.0, 0.0, 0.0, Sim.Kind.LIGHT); var a1 := hh - vc.hp[im]; vc.fury = 0.0; hh = vc.hp[im]; vc.hurt(im, 5.0, 0.0, 0.0, Sim.Kind.LIGHT); ok("REQ-260-army-burns", a1 > (hh - vc.hp[im]) * 1.2, "%.2f" % a1)
	var tr := Tale.new(c, T, "Z1", 7); ok("REQ-261-three-take-the-field", tr.team.size() == 3 and range(3).all(func(j: int) -> bool: return tr.body(j) >= 0) and tr.his(1, "who") == "su" and tr.full_of(tr.body(2)) == 570.0 and tr.full_of(tr.body(1)) == 300.0)
	tr.gain(70.0); tr.take(0); ok("REQ-261-each-his-own", tr.level == 2 and int(tr.his(1, "level")) == 1); var su := tr.body(1); ok("REQ-261-the-finger-passes", tr.switch(1) and tr.me == su and tr.who == "su" and tr.level == 1 and int(tr.his(0, "level")) == 2)
	tr.go(tr.at_me() + Vector2(0, 0.5)); for q in 60 * 14: tr.step(); tr.events.clear(); tr.notes.clear(); if not tr.offer.is_empty(): tr.take(0)
	ok("REQ-262-others-go-forward", Vector2(tr.x[tr.body(0)], tr.d[tr.body(0)]).distance_to(tr.keep_at(0)) > 6.0); tr.close = true; steps(tr, 16.0); ok("REQ-262-called-to-his-side", tr.body(0) < 0 or Vector2(tr.x[tr.body(0)], tr.d[tr.body(0)]).distance_to(tr.at_me()) < 6.5)
	var kt := Tale.wake(tr.freeze(), c, T); ok("REQ-261-three-in-the-save", kt != null and kt.state_hash() == tr.state_hash() and kt.who == "su" and kt.H == T.heroes.su); tr.hurt(tr.me, 99999.0, 0, 0, Sim.Kind.LIGHT); tr.step(); ok("REQ-262-another-takes-over", tr.alive_me() and tr.who != "su" and tr.fallen == 1)
	ok("REQ-251-no-flat-chapter", T.wars.all(func(w: Dictionary) -> bool: return Land.of(w.land) != null))
	var u := Tale.new(c, T, "H1", 3, false, "", "rift"); u.wave_t = 1e9; u.dens.clear(); u.x[u.me] = -14.6; u.d[u.me] = 17.0; u.go(Vector2(-10.0, 17.4)); var through := false
	for q in 60 * 14: u.step(); through = through or u.lie.closed(u.x[u.me], u.d[u.me])
	ok("REQ-252-walks-round-the-cliff", u.at_me().distance_to(Vector2(-10.0, 17.4)) < 0.7 and not through, str(u.at_me()))
	var low := foe_at(u, Sim.Kind.GUARD, Vector2(-14.6, 16.0)); var v0: int = u.squads[low].m[0]; var hits := []
	for from: Vector2 in [Vector2(-10.0, 17.4), Vector2(-14.6, 14.5)]: u.hp[v0] = 500.0; u.hurt(v0, 10.0, from.x, from.y, Sim.Kind.LIGHT); hits.append(500.0 - u.hp[v0])
	ok("REQ-253-high-ground-hits-harder", hits[0] > hits[1] and u.above(-10.0, 17.4, -14.6, 16.0) == 1 and u.above(-14.6, 16.0, -10.0, 17.4) == -1 and u.above(-14.6, 16.0, -14.6, 14.5) == 0, str(hits))
	var v := Tale.new(c, T, "H1", 3); v.wave_t = 1e9; v.step(); var C0: Dictionary = v.dens[1]; var ours := v.count(0); ok("REQ-255-camps-stand", v.dens.size() == 4 and v.dens.all(func(o: Dictionary) -> bool: return o.ids.size() == 2) and v.count(1) == 0)
	v.x[v.me] = C0.x; v.d[v.me] = C0.d; v.hp[v.me] = 40.0; var xp0 := v.xp; for id: int in C0.ids.duplicate(): for i: int in v.squads[id].m.duplicate(): v.hurt(i, 9999.0, C0.x, C0.d, Sim.Kind.LIGHT)
	for q in 90: v.step(); if not v.offer.is_empty(): v.take(0)
	ok("REQ-255-camp-pays", C0.ids.is_empty() and v.count(0) == ours + 1 and (v.level > 1 or v.xp > xp0) and v.hp[v.me] > 60.0 and v.notes.any(func(o: Dictionary) -> bool: return o.type == "camp"), "%d %.0f" % [v.count(0) - ours, v.hp[v.me]])
	ok("REQ-246-locked-until-level", r.why_not(1) == "level" and r.why_not(0) == ""); r.gain(60.0); ok("REQ-246-level-unlocks", r.level == 2 and r.why_not(1) == "")
	ok("REQ-246-talent-stops-the-war", r.offer.size() == 3); var tk := r.tick; r.step(); ok("REQ-246-waits", r.tick == tk); var had := r.offer[0] as String; r.take(0); r.step(); ok("REQ-246-goes-on", r.tick == tk + 1 and had in r.perks)
	for h: String in T.heroes: # every skill of every commander does what it says
		var id: String = T.wars.filter(func(w: Dictionary) -> bool: return w.hero == h)[0].id
		for i in 4:
			r = Tale.new(c, T, id, 9); r.level = 5; r.wave_t = 1e9; r.dens.clear(); var B0 := r.keep_at(0) + Vector2(0, 2.0); r.x[r.me] = B0.x; r.d[r.me] = B0.y; r.go(B0); r.lord_cool = 1e9
			var S: Dictionary = T.heroes[h].skills[i]; var near := foe_at(r, Sim.Kind.GUARD, B0 + Vector2(0, 1.0)); r._grid(); var men0 := r.count(0); r.hp[r.me] = 50.0; var hp0 := 0.0; for j: int in r.squads[near].m: hp0 += r.hp[j]
			var from := r.at_me(); var no := r.use(i, r.aim_for(i)); var did := false; var hurt_me := 0.0
			if S.type == "ward": var b4: float = r.hp[r.me]; r.hurt(r.me, 20.0, B0.x, B0.y + 1.0, Sim.Kind.GUARD); hurt_me = b4 - r.hp[r.me]
			steps(r, 1.6 if S.type == "zone" else 0.6); var hp1 := 0.0; for j: int in r.squads[near].m: if r.alive[j]: hp1 += r.hp[j]
			match String(S.type):
				"heal": did = r.hp[r.me] > 90.0
				"ward": did = r.ward > 0.0 and hurt_me < 10.0
				"call": did = r.count(0) == men0 + 2
				"leap": did = hp1 < hp0 and r.at_me().y < from.y - 1.5
				_: did = hp1 < hp0
			ok("REQ-245-skill-%s" % S.id, no == "" and did and r.why_not(i) in ["cool"], "%s hp %.0f to %.0f" % [no, hp0, hp1])
	r = Tale.new(c, T, "H2", 4); r.goal.n = 1; ok("REQ-247-foe-commander-stands", r.rival >= 0 and r.kind[r.rival] == Sim.Kind.GENERAL); r.hurt(r.me, 9999.0, 0.0, 9.0, 0); ok("REQ-247-falls", not r.alive_me() and r.back > 0.0 and r.fallen == 1); steps(r, r.back + 0.2); ok("REQ-247-comes-back", r.alive_me() and r.hp[r.me] > 0.0)
	r.x[r.me] = 0.0; r.d[r.me] = 10.0; r.x[r.rival] = 0.0; r.d[r.rival] = 12.0; r.lord_cool = 0.0; r.spells.clear(); r._lead_lord(); ok("REQ-247-warns-before-it-falls", r.spells.size() == 1 and r.spells[0].t >= 1.0)
	var many := {}
	for w: String in ["H4", "X4", "Y4"]: # each commander has a second art of his own
		var g := Tale.new(c, T, w, 8); g.wave_t = 1e9; g.x[g.me] = 0.0; g.d[g.me] = 10.0; g.x[g.rival] = 0.0; g.d[g.rival] = 13.0; g.turn = 1; g.lord_cool = 0.0; g._lead_lord(); var seen := g.spells.size()
		for q in 100: g._lead_lord()
		many[w] = maxi(seen, g.spells.size())
	ok("REQ-250-second-arts", many.H4 == 4 and many.X4 == 4 and many.Y4 == 3, str(many)); var m := Tale.new(c, T, "Y4", 8); m.hp[m.rival] *= 0.45; m._lead_lord(); ok("REQ-250-rage", m.raged and m.lord_cool <= 1.5)
	r.oath = 3; r.hurt(r.rival, 99999.0, 0.0, 9.0, 0); ok("REQ-244-duel-won", r.out == Realm.Out.WIN and r.why == "duel" and r.shields() == 7, "%s %d" % [r.why, r.shields()])
	var B := {}; var w1 := Tale.settle(B, r); var w2 := Tale.settle(B, r); ok("REQ-248-first-pays-more", w1.fresh and not w2.fresh and w1.gold == int(r.tale.pay) + 120 and w2.gold < w1.gold)
	ok("REQ-248-in-order", Tale.open(T, {}, "H1") and not Tale.open(T, {}, "H2") and Tale.open(T, {"tales": {"H4": 1}}, "X1") and Tale.next(T, "H4") == "X1" and Tale.front(T, {"tales": {"H1": 1}}) == "H2" and Tale.next(T, "Y4") == "Z1" and Tale.next(T, "Z4") == "P1" and Tale.next(T, "P4") == "C1")
	ok("REQ-292-a-side-road", Tale.open(T, {"tales": {"H4": 1}}, "C1") and not Tale.open(T, {"tales": {"H3": 1}}, "C1") and not Tale.open(T, {"tales": {"H4": 1}}, "C2"))
	_riverman(c, T)
	var p := Tale.new(c, T, "X2", 6); p.go(Vector2(-1.0, 9.0)); steps(p, 20.0); if not p.offer.is_empty(): p.take(0)
	var z := Tale.wake(p.freeze(), c, T); ok("REQ-248-taken-up-again", z != null and z.state_hash() == p.state_hash()); steps(p, 15.0); steps(z, 15.0); ok("REQ-248-same-afterwards", z.state_hash() == p.state_hash())
	var one := SaveData.new(); var two := SaveData.new(); one.body.tales = {"H1": 1}; two.body.tales = {"H1": 4, "H2": 1}; var both := SaveData.merge(one, two); ok("REQ-248-merge", int(both.body.tales.H1) == 5 and both.body.tales.has("H2"))
	# the screen
	var app: Node = load("res://main.tscn").instantiate(); root.add_child(app); await process_frame; app.set_process(false); app.save = SaveData.new(); app.open_war()
	app.go_tales(); await process_frame; app.go_tale_page("H1"); await process_frame; app.go_tale("H2"); ok("REQ-248-shut-stays-shut", app.arena == null)
	# REQ-271: a won war fought again under a rule of its own
	var bad_ := []
	for w: Dictionary in T.wars: if not tx.has("t_rule_" + w.rule) or w.rule == "wrath" and w.lord == "": bad_.append(w.id)
	ok("REQ-271-every-war-has-its-rule", bad_.is_empty(), str(bad_)); var q1 := Tale.new(c, T, "H3", 3, true); q1.silver = 999.0; ok("REQ-271-bare", q1.buy("blade") == "bare" and q1.gear.is_empty() and Tale.new(c, T, "H3", 3).rule == "")
	var q2 := Tale.new(c, T, "H4", 3, true); q2.hurt(q2.me, 99999.0, 0.0, 0.0, Sim.Kind.LIGHT); ok("REQ-271-once", q2.out == Realm.Out.LOSE and q2.why == "once")
	var q3 := Tale.new(c, T, "H2", 3, true); ok("REQ-271-wrath", q3.raged and float(q3.tale.might) > 0.85); var q4 := Tale.new(c, T, "X1", 3, true); ok("REQ-271-nest", q4.dens[0].ids.size() == 2 * Tale.new(c, T, "X1", 3).dens[0].ids.size())
	var q5 := Tale.new(c, T, "X2", 3, true); ok("REQ-271-slow", q5.wait_of(q5.H.skills[0]) > float(q5.H.skills[0].cd) * 1.5)
	var q6 := Tale.new(c, T, "H1", 3, true); var q7 := Tale.new(c, T, "H1", 3); steps(q6, 12.0); steps(q7, 12.0); ok("REQ-271-tide", q6.count(1, Sim.Kind.LANCER) > q7.count(1, Sim.Kind.LANCER))
	var q8 := Tale.wake(q6.freeze(), c, T); ok("REQ-271-kept-in-the-save", q8 != null and q8.rule == "tide" and q8.state_hash() == q6.state_hash() and is_equal_approx(q8.tale.might, q6.tale.might))
	var bk := {"tales": {"H1": 1}}; q6._end(0, "keep"); var g6 := Tale.settle(bk, q6); ok("REQ-271-kept-apart", bk.tales.H1 == 1 and Tale.tried(bk, "H1") and g6.fresh and g6.gold == 72 and Tale.settle(bk, q6).gold == 18)
	# REQ-272: the story counts for merits and orders
	var mb := {"tales": {"H1": 7, "H2": 1, "H3": 3, "H4": 7}, "trials": {"H1": 1}}; Merits.tale(mb, true, 12); ok("REQ-272-counted", Merits.count(mb, "won") == 1 and Merits.count(mb, "tale_won") == 1 and Merits.count(mb, "kills") == 12 and Merits.count(mb, "tales") == 4 and Merits.count(mb, "tstars") == 9 and Merits.count(mb, "trials") == 1)
	Merits.tale(mb, false, 5); ok("REQ-272-lost-counts-kills", Merits.count(mb, "won") == 1 and Merits.count(mb, "kills") == 17 and Merits.claim(mb, "tale4") == 150 and Merits.claim(mb, "tale4") == 0 and Merits.claim(mb, "trial5") == 0)
	# REQ-284: the road of beacons
	var S284 := Trek.begin(T, 7); ok("REQ-284-opens-after-the-third-chapter", not Trek.can({"tales": {"Y3": 1}}) and Trek.can({"tales": {"Y4": 1}}) and Trek.war(T, S284).id == "T1")
	ok("REQ-284-a-defeat-costs-a-flag", Trek.over(T, S284, "T1", false, 50.0) == 0 and S284.flags == 2 and S284.step == 0); ok("REQ-284-another-war-counts-for-nothing", Trek.over(T, S284, "H1", true, 9.0) == 0 and S284.step == 0)
	for j in 6:
		var t284 := Trek.raise(c, T, S284, 5); var id_: String = t284.war; ok("REQ-284-battle-%d" % (j + 1), id_ == "T%d" % (j + 1) and t284.boons.size() == j and tx.has("w_" + id_) and is_equal_approx(t284.hp[t284.me], t284.max_hp(0, t284.hero_kind()))); steps(t284, 2.0)
		if j == 3: var w284 := Tale.wake(t284.freeze(), c, T); ok("REQ-284-kept-in-the-save", w284 != null and w284.boons == t284.boons and w284.state_hash() == t284.state_hash())
		var paid := Trek.over(T, S284, id_, true, 60.0); ok("REQ-284-pays-%d" % (j + 1), paid == int(T.trek.pay[j]) + (int(T.trek.crown) if j == 5 else 0) and S284.offer.size() == (3 if j < 5 else 0)); Trek.take(S284, 0)
	var td := Tale.new(c, T, "T1", 3); td.tick = int(float(td.tale.dawn) * 60.0) - 5; steps(td, 0.3); ok("REQ-284-day-breaks", td.out == Realm.Out.LOSE and td.why == "dawn" and td.advice() == "dawn")
	ok("REQ-284-won", S284.end == "won" and S284.gifts.size() == 5); var b284 := Tale.new(c, T, "T1", 3); var h284 := b284.max_hp(0, b284.hero_kind()); b284.bless(["hp", "purse"]); ok("REQ-284-boons-work", b284.max_hp(0, b284.hero_kind()) > h284 * 1.2 and b284.silver == float(T.gear.start) + 110.0)
	# REQ-266 to 269: the road home
	var e1 := Tale.new(c, T, "P1", 3); steps(e1, 6.0); var c0 := Vector2(e1.cart.x, e1.cart.d); ok("REQ-266-nobody-near-it-waits", e1.at_me().distance_to(c0) > 3.0 or not e1.cart.halt)
	e1.x[e1.me] = c0.x; e1.d[e1.me] = c0.y + 0.6; e1.go(e1.at_me()); steps(e1, 3.0); ok("REQ-266-walks-beside-him", Vector2(e1.cart.x, e1.cart.d).distance_to(c0) > 0.8)
	for i in e1.n: if e1.alive[i] and not e1.foe[i] and i != e1.me: e1.hurt(i, 99999.0, 0.0, 0.0, Sim.Kind.GENERAL)
	var g1 := foe_at(e1, Sim.Kind.LIGHT, Vector2(e1.cart.x, e1.cart.d) + Vector2(0, 0.9)); e1.squads[g1].hunt = true; e1.x[e1.me] = e1.keep_at(0).x; e1.d[e1.me] = e1.keep_at(0).y; var hp0: float = e1.cart.hp; steps(e1, 0.3); ok("REQ-266-stops-for-an-enemy", e1.cart.halt); steps(e1, 6.0); ok("REQ-266-can-be-hurt", e1.cart.is_empty() or e1.cart.hp < hp0)
	var e2 := Tale.wake(e1.freeze(), c, T); ok("REQ-266-kept-in-the-save", e2 != null and e2.state_hash() == e1.state_hash())
	var e3 := Tale.new(c, T, "P1", 4); steps(e3, 5.0); e3.brought = 2; e3.cart.x = e3.goal.to[0]; e3.cart.d = e3.goal.to[1]; e3.x[e3.me] = e3.cart.x; e3.d[e3.me] = e3.cart.d; steps(e3, 0.2); ok("REQ-266-last-one-in-wins", e3.out == Realm.Out.WIN and e3.why == "escort")
	var b1 := Tale.new(c, T, "P2", 3); steps(b1, 1.0); var den: Dictionary = b1.dens[0]; b1.x[b1.me] = den.x; b1.d[b1.me] = den.d - 1.5
	for id: int in den.ids.duplicate(): for i: int in b1.squads[id].m.duplicate(): b1.hurt(i, 99999.0, 0.0, 0.0, Sim.Kind.GENERAL)
	if not b1.offer.is_empty(): b1.take(0)
	steps(b1, 0.5); ok("REQ-267-a-camp-frees-three", b1.walkers().size() == 3); for i: int in b1.walkers(): b1.x[i] = b1.keep_at(0).x; b1.d[i] = b1.keep_at(0).y + 2.0
	steps(b1, 0.5); ok("REQ-267-home-is-safe", b1.brought == 3 and b1.walkers().is_empty())
	var f1 := Tale.new(c, T, "P3", 3); steps(f1, 1.0); den = f1.dens[0]
	for id: int in den.ids.duplicate(): for i: int in f1.squads[id].m.duplicate(): f1.hurt(i, 99999.0, 0.0, 0.0, Sim.Kind.GENERAL)
	f1.x[f1.me] = den.x; f1.d[f1.me] = den.d; var stay := func(q: float) -> void: for k in int(q * 60.0): f1.x[f1.me] = den.x; f1.d[f1.me] = den.d; f1.step()
	stay.call(3.0); ok("REQ-268-takes-time", f1.burnt == 0 and float(den.get("fire", 0.0)) > 0.2); stay.call(5.0); ok("REQ-268-burns-for-good", f1.burnt == 1 and den.has("ash"))
	var f2 := Tale.new(c, T, "P3", 3); f2.tick = int(float(f2.goal.secs) * 60.0) + 1; steps(f2, 0.1); ok("REQ-268-dawn-ends-it", f2.out == Realm.Out.LOSE and f2.why == "late")
	var fd := Tale.new(c, T, "H1", 5); fd.hush = false; fd.use(0, fd.at_me() + Vector2(0.3, 0.6)); ok("REQ-286-shown-where-it-ends", fd.notes[-1].type == "skill" and Vector2(fd.notes[-1].tx, fd.notes[-1].td).distance_to(Vector2(fd.fly.x, fd.fly.d)) < 0.01)
	# REQ-287: masteries
	ok("REQ-287-words", T.mastery.keys().all(func(k_: String) -> bool: return tx.has("t_p_x_" + k_) and tx.has("t_p_x_%s_d" % k_)) and T.mastery.size() == 12)
	var ms := Tale.new(c, T, "H1", 5); ms.hush = false; ms.level = 3; ms.xp = 0.0; ms.gain(ms.need()); ok("REQ-287-offered-at-four", ms.level == 4 and ms.offer == ["x_lunge", "x_rally", "x_bulwark"], str(ms.offer))
	ms.take(0); ok("REQ-287-only-his", ms.H.skills[0].has("twice") and not T.heroes.huo.skills[0].has("twice")); var m1 := ms.use(0, ms.at_me() + Vector2(0, 3)); for q in 40: ms.step()
	var m2 := ms.use(0, ms.at_me() + Vector2(0, 3)); ok("REQ-287-lunge-twice", m1 == "" and m2 == "" and ms.cool[0] > 4.0, "%s %s %.1f" % [m1, m2, ms.cool[0]])
	var mo := Tale.new(c, T, "H1", 5); mo.hush = false; mo.perks = ["x_lunge"]; mo._learnt(); mo.use(0, mo.at_me() + Vector2(0, 3)); steps(mo, 3.3); ok("REQ-287-unused-second-waits", mo.cool[0] > 3.0 and not mo.combo.has(0), "%.1f" % mo.cool[0])
	var mw := Tale.new(c, T, "H1", 5); mw.hush = false; mw.level = 5; mw.perks = ["x_bulwark"]; mw._learnt(); mw.use(2, mw.at_me()); steps(mw, 4.3); var fb := foe_at(mw, Sim.Kind.GUARD, mw.at_me() + Vector2(0, 1.0)); var hb: float = mw.hp[mw.squads[fb].m[0]]; steps(mw, 0.4); ok("REQ-287-ward-bursts", mw.ward == 0.0 and mw.hp[mw.squads[fb].m[0]] < hb - 30.0, "%.0f %.0f" % [hb, mw.hp[mw.squads[fb].m[0]]])
	var my := Tale.new(c, T, "Y1", 5); my.hush = false; my.perks = ["x_quake", "x_awe"]; my._learnt(); my.use(0, my.at_me()); var ow := my.owed.size(); var wk := Tale.wake(my.freeze(), c, T); steps(my, 1.0); ok("REQ-287-second-shock", ow == 1 and my.owed.is_empty() and float(my.H.skills[1].r) > 3.0); ok("REQ-287-saved", wk != null and wk.H.skills[0].has("echo") and wk.owed.size() == 1)
	var mx := Tale.new(c, T, "X1", 5); mx.hush = false; mx.level = 5; mx.perks = ["x_spring"]; mx._learnt(); mx.use(2, mx.at_me() + Vector2(0, 2)); ok("REQ-287-leaves-frost", mx.spells.size() == 1 and mx.spells[0].what == "tower")
	var looks := []
	for f: String in ["dash", "leap", "heal", "call", "volley"]: app.fx.P.clear(); app.fx.segs.clear(); app.fx.feat(f, Vector3.ZERO, Vector3(0, 0, -3)); looks.append([app.fx.P.size(), app.fx.segs.size()]); app.fx.feat(f, Vector3.ZERO, Vector3.ZERO)
	ok("REQ-286-feats-are-seen", looks.all(func(z: Array) -> bool: return z[0] + z[1] >= 40 and z[0] < 200) and range(5).all(func(i: int) -> bool: return looks.count(looks[i]) == 1), str(looks)); app.fx.P.clear(); app.fx.segs.clear()
	app.go_tale("H1"); await process_frame; var a: TaleField = app.arena; a.set_process(false); var h: TaleHud = a.hud; var t := a.t; var lines := a.talk.size(); a._step(); ok("REQ-249-talk-holds-the-war", lines == 4 and t.tick == 0)
	for q in lines: tap(a, Vector2(300, 900))
	a._step(); ok("REQ-249-talk-ends", a.talk.is_empty() and t.tick == 1)
	h.say("one", 3.0, true, true); h.say("two", 3.0); var firm1 := h.line.text == "one"; h.say("three", 3.0, false, true); var firm2 := h.line.text == "three"; h.line_t = 0.0; h.say("four", 1.0); ok("REQ-337-not-talked-over", firm1 and firm2 and h.line.text == "four"); h.line_t = 0.0
	var aim337 := h._aim_line(); t.oath = 2; ok("REQ-337-aim-says-so", h._aim_line() != aim337 and h._aim_line() != ""); t.oath = 0
	for q in 3: a._look(1.0)
	var to: Vector2 = h.spot(-11.0, 6.6); ok("REQ-256-finger-meets-the-ground", app.ground(to).distance_to(Vector2(-11.0, 6.6)) < 0.25, str(app.ground(to))); touch(a, to, true); for q in 240: a._step()
	touch(a, to, false); ok("REQ-245-finger-leads", t.at_me().distance_to(Vector2(-11.0, 6.6)) < 0.8, str(t.at_me()))
	foe_at(t, Sim.Kind.LIGHT, t.at_me() + Vector2(0, 1.6)); t._grid(); tap(a, h.disc(0)); ok("REQ-245-tap-casts", t.cool[0] > 0.0); a._step(); tap(a, h.disc(3)); ok("REQ-245-locked-says-so", t.cool[3] == 0.0 and h.line.text.contains("5"))
	t.silver = 300.0; t.x[t.me] = t.keep_at(0).x; t.d[t.me] = t.keep_at(0).y + 2.0; var tick0 := t.tick; tap(a, h.purse().get_center()); a._step(); ok("REQ-259-page-halts-the-war", h.shop and t.tick == tick0); tap(a, h.ware(2).get_center()); ok("REQ-259-bought-by-touch", t.rank("boots") == 1); tap(a, h.shut_at().get_center()); a._step(); ok("REQ-259-back-to-the-war", not h.shop and t.tick > tick0)
	t.gain(70.0); h._process(0.1); tap(a, h.perk(1).get_center()); ok("REQ-274-not-under-a-busy-finger", h.choosing and t.perks.is_empty()); h._process(0.7); tap(a, h.perk(1).get_center())
	h._process(0.1); ok("REQ-246-talent-by-touch", t.perks.size() == 1 and not h.choosing)
	t.cool[0] = 0.0; var b4 := t.at_me(); touch(a, h.disc(0), true); move(a, h.spot(b4.x + 2.0, b4.y)); touch(a, h.spot(b4.x + 2.0, b4.y), false); for q in 20: a._step()
	ok("REQ-245-drag-aims", t.at_me().x > b4.x + 1.0, "%s to %s" % [b4, t.at_me()]); a.pause(); ok("REQ-248-pause-keeps", String(app.save.body.get("tale_war", "")) != ""); var sum := t.state_hash(); app.wake_tale(); a = app.arena; a.set_process(false); ok("REQ-248-screen-resumes", a.t.state_hash() == sum and a.talk.is_empty())
	a.t.side[1].hp = 0.0; a.t._end(0, "keep"); a._end(true); a._result(); ok("REQ-248-page-and-record", Tale.won(app.save.body, "H1") and not app.save.body.has("tale_war") and a.prize > 0)
	var clash := [] # nothing under the finger lies on anything else, in any shape of screen
	for s: Vector2i in [Vector2i(1206, 2622), Vector2i(2622, 1206), Vector2i(1700, 2400), Vector2i(2400, 1700)]:
		root.size = s; await process_frame; app.go_tale("H2"); await process_frame; var y: TaleHud = app.arena.hud; app.arena.set_process(false); var vs := y.size
		for i in 4: var d := y.disc(i); if not Rect2(Vector2.ZERO, vs).encloses(Rect2(d - Vector2.ONE * y.rad(), Vector2.ONE * 2.0 * y.rad())) or d.distance_to(y.face()) < y.rad() + 112.0 * y.k: clash.append([s, i])
		for i in 4: for j in i: if y.disc(i).distance_to(y.disc(j)) < y.rad() * 2.0: clash.append([s, i, j])
		if not Rect2(Vector2.ZERO, vs).encloses(y._book()) or not Rect2(Vector2.ZERO, vs).encloses(y.perk(0)) or not Rect2(Vector2.ZERO, vs).encloses(y.perk(2)): clash.append([s, "page"])
		for word: String in ["t_chief_in", "t_chief_out", "t_camp", "t_rich", "t_high", "t_learn_0", "t_learn_1", "t_learn_2", "t_learn_3", "t_site_us", "t_site_foe", "t_great_fire", "t_great_frost", "t_great_thunder", "t_dodge"]:
			y.say(Tx.t(word), 1.0); y._process(0.01); if y.line.position.x < y.map_().end.x + 10.0 and not y.turned or y.line.position.x + y.line.get_minimum_size().x > y.quick.position.x + 10.0 and not y.turned: clash.append([s, word, y.line.position.x, y.line.get_minimum_size().x])
		if not Rect2(Vector2.ZERO, vs).encloses(Rect2(y.mate(2) - Vector2(80, 80) * y.k, Vector2(160, 190) * y.k)) or y.mate(2).distance_to(y.disc(0)) < y.rad() + 80.0 * y.k or y.mate(0).distance_to(y.face()) < 190.0 * y.k or y.purse().grow(90.0 * y.k).has_point(y.mate(2)): clash.append([s, "mates"])
		var all := Rect2(Vector2.ZERO, vs); for i in 6: if not all.encloses(y.ware(i)) or y.ware(i).intersects(y.shut_at()): clash.append([s, "ware", i])
		if not all.encloses(y.purse()) or not all.encloses(y.shut_at()) or y.purse().intersects(y.map_()): clash.append([s, "purse", y.purse(), y.shut_at()])
	ok("REQ-249-fits-every-screen", clash.is_empty(), str(clash)); print("TALE %d passed, %d failed" % [total - fails, fails]); quit(int(fails > 0))
func _springs(c: Dictionary, T: Dictionary) -> void: ## PG-REQ-310
	for l: String in ["H1", "H2", "X3"]:
		var m: Tale = Tale.new(c, T, l, 5); var a := m.fount_at(0); var b := m.fount_at(1); var gap := func(p: Vector2) -> float: return absf(p.distance_to(m.keep_at(0)) - p.distance_to(m.keep_at(1)))
		ok("REQ-310-near-the-middle-" + l, a.distance_to(b) > 5.0 and gap.call(a) < 6.0 and gap.call(b) < 6.0 and absf(gap.call(a) - gap.call(b)) < 1.0, "%s %s" % [a, b])
	var t: Tale = Tale.new(c, T, "H1", 5); t.wave_t = 1e9; t.fount_t = 0.05; steps(t, 0.2); ok("REQ-310-rises", not t.fount.is_empty() and t.founts == 1 and t.fount.k == "swift")
	var at := Vector2(t.fount.x, t.fount.d); t.x[t.me] = at.x; t.d[t.me] = at.y; t.want = at; steps(t, 0.1); ok("REQ-310-is-won", t.fount.is_empty() and t.gift_k[0] == "swift"); steps(t, 0.1); ok("REQ-310-swift", t.haste_[0] > 1.2 and t.haste_[1] == 1.0)
	var o := Tale.wake(t.freeze(), c, T); ok("REQ-310-is-kept", o != null and o.gift_k[0] == "swift" and o.state_hash() == t.state_hash()); steps(t, 21.0); ok("REQ-310-passes", t.gift_k[0] == "" and t.haste_[0] == 1.0)
	var v: Tale = Tale.new(c, T, "H1", 5); v.wave_t = 1e9; var id := foe_at(v, Sim.Kind.GIANT, Vector2(2, 12)); var g: int = v.squads[id].m[0]; var h: float = v.hp[g]; v.hurt(g, 10.0, 0, 0, Sim.Kind.LIGHT); var one: float = h - v.hp[g]; v.gift_k[0] = "might"; v.gift_t[0] = 9.0; h = v.hp[g]; v.hurt(g, 10.0, 0, 0, Sim.Kind.LIGHT); ok("REQ-310-might", absf((h - v.hp[g]) / one - 1.25) < 0.1, "%.2f %.2f" % [one, h - v.hp[g]])
	if v.rival < 0: v._lord_rise()
	v.fount = {"x": 3.0, "d": 17.0, "k": "mend", "t": 30.0}; v.x[v.rival] = 3.0; v.d[v.rival] = 17.0; v.hp[v.rival] *= 0.5; var hb: float = v.hp[v.rival]; steps(v, 0.05); ok("REQ-310-theirs-too", v.fount.is_empty() and v.hp[v.rival] > hb * 1.5)
func _suited(c: Dictionary, T: Dictionary) -> void: ## PG-REQ-314
	var t: Tale = Tale.new(c, T, "H2", 5); var S: Dictionary = t.H.skills[0]; var base := t.wait_of(S); t.air = "rain"; ok("REQ-314-his-own-sky", t.suits("huo") and is_equal_approx(t.wait_of(S), base * 0.7)); t.air = "fog"; ok("REQ-314-not-another", is_equal_approx(t.wait_of(S), base))
	var cool := func(sky: String) -> float:
		var v: Tale = Tale.new(c, T, "H2", 5); v.wave_t = 1e9; if v.rival < 0: v._lord_rise()
		v.lord_cool = 9.0; v.air = sky; v.air_n = 1; v.air_t = 50.0; steps(v, 1.0); return v.lord_cool
	ok("REQ-314-theirs-too", cool.call("gale") < cool.call("fog") - 0.2, "%.2f %.2f" % [cool.call("gale"), cool.call("fog")])
	for l: String in ["huo", "su", "yue", "cang", "fire", "frost", "thunder"]: ok("REQ-314-has-a-sky-" + l, T.suits[l] in ["rain", "fog", "gale"])
	var w: Tale = Tale.new(c, T, "Z4", 5); ok("REQ-314-rain-from-the-start", w.felt() == "rain"); w.air = "calm"; ok("REQ-314-till-it-stops", w.felt() == "")
func _deeds(c: Dictionary, T: Dictionary) -> void: ## PG-REQ-319
	var g := Tale.new(c, T, "C3", 9); g.wave_t = 1e9; g.lord_cool = 1e9; g.tale.lord = "frost"; var w := g.who; g.level = 6; g.use(1, g.at_me()); ok("REQ-319-counts-arts", g.deeds()[g.cur].casts == 1 and g.deeds()[g.cur].falls == 0)
	g.hurt(g.me, 99999.0, g.x[g.rival], g.d[g.rival], Sim.Kind.GENERAL); var e: Dictionary = g.deeds()[g.cur]; ok("REQ-319-knows-the-hand", e.who == w and e.falls == 1 and e.worst == "frost", str(e))
	var k := Tale.wake(g.freeze(), c, T); ok("REQ-319-is-kept", k != null and k.ends == g.ends and k.casts == g.casts)
	ok("REQ-319-the-worst", Tale.worst([["a", "bow"], ["a", "wall"], ["a", "bow"]]) == "bow" and Tale.worst([]) == "")
	for q: String in ["lord_fire", "fire", "frost", "thunder", "chief", "wall", "bow", "art", "horse", "stone", "blade"]: ok("REQ-319-words-" + q, Tx.t("t_by_" + q) != "t_by_" + q and Tx.t("r_tip_by_" + q) != "r_tip_by_" + q)
func _answered(c: Dictionary, T: Dictionary) -> void: ## PG-REQ-335: held rings are fought for
	var r := Tale.new(c, T, "X1", 5); steps(r, 1.0); ok("REQ-335-waits-for-the-count", r.squads.all(func(q: Dictionary) -> bool: return not q.has("back")))
	for i in 3: r.sites[i].own = 0; r.sites[i].take = 1.0
	r.back_t = 0.01; r.hold[0] = 1.0; var far_ := -1; var v := -1.0
	for i in r.sites.size():
		var l := r.at_me().distance_to(Vector2(r.sites[i].x, r.sites[i].d))
		if r.sites[i].own == 0 and l > v: v = l; far_ = i
	r._retake(); var sent_ := r.squads.filter(func(q: Dictionary) -> bool: return q.has("back"))
	ok("REQ-335-goes-for-the-farthest", sent_.size() == 1 and sent_[0].back == far_ and sent_[0].side == 1 and r.notes.any(func(e: Dictionary) -> bool: return e.type == "retake"), str(sent_.size()))
	r._retake(); ok("REQ-335-not-at-once-again", r.squads.filter(func(q: Dictionary) -> bool: return q.has("back")).size() == 1)
	r.sites[far_].own = 1; r.tick = 7; r.wave_t = 9.0; r._send_waves(); ok("REQ-335-then-goes-on", sent_.size() == 1 and not sent_[0].has("back"))
	r.back_n = int(r.goal.back.n); r.back_t = 0.0; var had := r.squads.size(); r._retake(); ok("REQ-335-comes-to-an-end", r.squads.size() == had); ok("REQ-335-kept", Tale.wake(r.freeze(), c, T).back_n == r.back_n)
	var h := Tale.new(c, T, "H1", 5); h.hold[0] = 5.0; h.back_t = 0.0; h._retake(); ok("REQ-335-only-there", h.squads.all(func(q: Dictionary) -> bool: return not q.has("back")))
func _sworn_to(c: Dictionary, T: Dictionary) -> void: ## PG-REQ-336: the last duel
	var r := Tale.new(c, T, "Y1", 5)
	for i in 60: if r.rival < 0 or not r.alive[r.rival]: steps(r, 1.0)
	var full := r.max_hp(1, Sim.Kind.GENERAL); r.hurt(r.rival, 99999.0, 0.0, 0.0, -2); ok("REQ-336-no-single-blow", r.alive[r.rival] == 1 and r.oath == 1, "%.0f of %.0f" % [r.hp[r.rival], full])
	r._oath(); var men := r.squads.filter(func(q: Dictionary) -> bool: return q.has("oath")); ok("REQ-336-two-companies", men.size() == 2 and r.oath == 2)
	r.hp[r.rival] = full * 0.5; var h0: float = r.hp[r.rival]; r.hurt(r.rival, 100.0, 0.0, 0.0, -2); var lost: float = h0 - r.hp[r.rival]; ok("REQ-336-hardly-touched", lost > 0.0 and lost <= 15.1, str(lost))
	ok("REQ-336-kept", Tale.wake(r.freeze(), c, T).oath == 2)
	for q: Dictionary in men: for i: int in (q.m as Array).duplicate(): r.hurt(i, 99999.0, 0.0, 0.0, -2)
	r.step(); ok("REQ-336-gone-with-them", r.oath == 3); r.hurt(r.rival, 99999.0, 0.0, 0.0, -2); ok("REQ-336-then-he-falls", r.rival < 0 or not r.alive[r.rival])
	var x2 := Tale.new(c, T, "X2", 5)
	for i in 60: if x2.rival < 0 or not x2.alive[x2.rival]: steps(x2, 1.0)
	x2.hurt(x2.rival, 99999.0, 0.0, 0.0, -2); ok("REQ-336-only-the-last", x2.oath == 0 and x2.felled == 1)
func _flagged(c: Dictionary, T: Dictionary) -> void: ## PG-REQ-320
	for id: String in ["N1", "N2", "N3", "N4"]: # both banners stand where men can walk
		var w := Tale.new(c, T, id, 5); var way := w.road(w.keep_at(0) + Vector2(0, 2), w.at_stave(1)); ok("REQ-320-%s-can-be-reached" % id, way[-1].distance_to(w.at_stave(1)) < 0.6 and w.at_stave(0).distance_to(w.keep_at(0)) < 6.0 and w.at_stave(1).distance_to(w.keep_at(1)) < 9.0, str(w.at_stave(1)))
	var calm := func() -> Tale:
		var r := Tale.new(c, T, "N1", 5); r.wave_t = 1e9; r.thief_t = 1e9; r.dens.clear()
		for q: Dictionary in r.squads: if q.side == 1: for i: int in (q.m as Array).duplicate(): r._release(i)
		return r
	var put := func(r: Tale, i: int, p: Vector2) -> void: r.x[i] = p.x; r.d[i] = p.y; r.px[i] = p.x; r.pd[i] = p.y
	var g: Tale = calm.call(); put.call(g, g.me, g.at_stave(1)); g.go(g.at_me()); steps(g, 0.6); ok("REQ-320-takes-time", g.bearer(1) < 0 and g.staves[1].t > 0.2); steps(g, 1.3); ok("REQ-320-taken-up", g.bearer(1) == g.me and g.bears(g.me))
	var a := g.at_me(); g.go(g.keep_at(0) + Vector2(0, 2)); steps(g, 2.0); var slow: float = g.spd[g.me]; ok("REQ-320-goes-with-him", g.at_stave(1).distance_to(g.at_me()) < 0.1 and g.at_me().distance_to(a) > 1.0)
	var f: Tale = calm.call(); put.call(f, f.me, a); f.go(f.keep_at(0) + Vector2(0, 2)); steps(f, 2.0); ok("REQ-320-is-heavy", slow < f.spd[f.me] * 0.8, "%.2f %.2f" % [slow, f.spd[f.me]])
	var k := Tale.wake(g.freeze(), c, T); ok("REQ-320-is-kept", k != null and k.bearer(1) == k.me and k.state_hash() == g.state_hash())
	put.call(g, g.me, g.keep_at(0) + Vector2(0, 2.5)); steps(g, 0.1); ok("REQ-320-brought-home", g.brought == 1 and g.stave_home(1) and g.out == Realm.Out.RUN); ok("REQ-320-guarded-better", g.squads.filter(func(q: Dictionary) -> bool: return q.has("watch") and not q.dead).size() == 2)
	g.brought = 2; g.staves[1].by = g.me; g.staves[1].gen = g.gen[g.me]; steps(g, 0.1); ok("REQ-320-wins", g.out == Realm.Out.WIN and g.why == "flags")
	k.hurt(k.me, 99999.0, 0.0, 0.0, Sim.Kind.LIGHT); steps(k, 0.1); ok("REQ-320-falls-with-him", k.bearer(1) < 0 and not k.stave_home(1)); var e := foe_at(k, Sim.Kind.GUARD, k.at_stave(1)); k.squads[e].lane = 1; steps(k, 4.0); ok("REQ-320-set-up-again", k.stave_home(1), str(e))
	var h: Tale = calm.call(); put.call(h, h.me, Vector2(h.at_stave(1).x, h.at_stave(1).y - 4.0)); h.go(h.at_me()); var t := foe_at(h, Sim.Kind.LANCER, h.at_stave(0)); h.squads[t].thief = true; steps(h, 2.0); ok("REQ-320-they-steal-too", h.bearer(0) >= 0)
	var b := h.bearer(0); put.call(h, b, h.keep_at(1) - Vector2(0, 2.4)); steps(h, 0.1); ok("REQ-320-one-lost", h.stolen == 1 and h.stave_home(0)); h.stolen = 1; h.staves[0].by = b; h.staves[0].gen = h.gen[b]; steps(h, 0.1); ok("REQ-320-loses", h.out == Realm.Out.LOSE and h.why == "flags" and h.advice() == "flags")
	var o: Tale = calm.call(); o.staves[0].x += 3.0; put.call(o, o.me, o.at_stave(0)); o.go(o.at_me()); steps(o, 0.2); ok("REQ-320-ours-goes-home-at-a-touch", o.stave_home(0))
	for q: String in ["w_goal_flags", "t_now_flags", "r_why_flags_win", "r_why_flags_lose", "t_lose_flags", "r_tip_flags", "w_N1", "w_N4_d", "t_ch_flag_d"]: ok("REQ-320-words-" + q, Tx.t(q) != q)
func _assault(c: Dictionary, T: Dictionary) -> void: ## PG-REQ-315
	var t: Tale = Tale.new(c, T, "Z4", 5); t.wave_t = 1e9; steps(t, 0.1); ok("REQ-315-it-is-timed", t.pushes() and t.push_t > 100.0); t.push_t = float(T.push.warn) + 0.05; steps(t, 0.2); ok("REQ-315-is-told", t.push_told and t.push_n == 0)
	var was := t.count(1); t.push_t = 0.02; steps(t, 0.1); var men: Array = t.squads.filter(func(q: Dictionary) -> bool: return q.has("push")); ok("REQ-315-they-come", t.push_n == 1 and men.size() == 8 and t.count(1) == was + 8 and men.all(func(q: Dictionary) -> bool: return q.lane == men[0].lane), "%d %d" % [men.size(), t.count(1) - was])
	var o := Tale.wake(t.freeze(), c, T); ok("REQ-315-is-kept", o != null and o.push_n == 1 and o.state_hash() == t.state_hash())
	ok("REQ-315-not-in-the-first-battles", not Tale.new(c, T, "H1", 5).pushes() and not Tale.new(c, T, "H4", 5).pushes() and not Tale.new(c, T, "P4", 5).pushes() and Tale.new(c, T, "X3", 5).pushes())
func _riverman(c: Dictionary, T: Dictionary) -> void: ## REQ-292: what only the fourth commander can do
	var fresh := func() -> Tale: var r := Tale.new(c, T, "C1", 9); r.level = 6; r.wave_t = 1e9; r.dens.clear(); var b := r.keep_at(0) + Vector2(0, 3.0); r.x[r.me] = b.x; r.d[r.me] = b.y; r.go(b); return r
	var h: Tale = fresh.call(); var at := h.at_me(); var id := foe_at(h, Sim.Kind.GUARD, at + Vector2(0, 3.4)); var men: Array = h.squads[id].m.duplicate(); var first: int = men.reduce(func(a: int, b: int) -> int: return a if h.d[a] < h.d[b] or h.d[a] == h.d[b] and a < b else b)
	h.use(0, at + Vector2(h.x[first] - at.x, 4.0)); steps(h, 0.6); var near := men.filter(func(i: int) -> bool: return h.alive[i] and Vector2(h.x[i], h.d[i]).distance_to(h.at_me()) < 1.7); ok("REQ-292-hook-brings-one", near.size() == 1 and h.tugs.is_empty(), str(near.size()))
	h = fresh.call(); h.perks = ["x_hook"]; h._learnt(); id = foe_at(h, Sim.Kind.GUARD, at + Vector2(0, 3.4)); h.use(0, at + Vector2(0, 4.0)); ok("REQ-292-mastered-brings-three", h.tugs.size() == 3, str(h.tugs.size()))
	h = fresh.call(); id = foe_at(h, Sim.Kind.GIANT, at + Vector2(0, 4.0)); var gi: int = h.squads[id].m[0]; h.use(0, at + Vector2(h.x[gi] - at.x, 4.0)); steps(h, 0.4); ok("REQ-292-the-heavy-draw-him", h.at_me().distance_to(at) > 1.5, "%.1f" % h.at_me().distance_to(at))
	h = fresh.call(); ok("REQ-292-nobody-in-hand", h.use(2, at + Vector2(0, 4)) == "none" and h.cool[2] == 0.0); id = foe_at(h, Sim.Kind.LIGHT, at + Vector2(0, 0.9)); var far_ := foe_at(h, Sim.Kind.GUARD, at + Vector2(0, 4.4)); var was := 0.0; for i: int in h.squads[far_].m: was += h.hp[i]
	var no := h.use(2, at + Vector2(0, 4.4)); steps(h, 0.8); var now := 0.0; for i: int in h.squads[far_].m: if h.alive[i]: now += h.hp[i]
	ok("REQ-292-thrown-on-the-others", no == "" and now < was - 60.0, "%s %.0f to %.0f" % [no, was, now])
	h = fresh.call(); id = foe_at(h, Sim.Kind.GIANT, at + Vector2(0, 2.4)); gi = h.squads[id].m[0]; h.x[gi] = at.x; var g0: float = h.hp[gi]; h.use(1, at + Vector2(0, 4.4)); steps(h, 0.45); var g1: float = h.hp[gi]; steps(h, 0.9); ok("REQ-292-axe-cuts-twice", g1 < g0 and h.hp[gi] < g1 and h.axes.is_empty(), "%.0f %.0f %.0f" % [g0, g1, h.hp[gi]])
	h = fresh.call(); h.use(3, at); h.go(at + Vector2(0, 5)); steps(h, 1.5); ok("REQ-292-walks-while-he-whirls", h.at_me().y > at.y + 1.5 and h.spins.has(0)); var k := Tale.wake(h.freeze(), c, T); ok("REQ-292-is-kept", k != null and k.spins.has(0) and k.state_hash() == h.state_hash()); steps(h, 4.0); ok("REQ-292-comes-to-an-end", h.spins.is_empty())
	h = Tale.new(c, T, "C2", 9); h.wave_t = 1e9; steps(h, 41.0); ok("REQ-292-boats-in-the-story", h.boats.size() == 1); var b: Dictionary = h.boats[0]; h.x[h.me] = float(b.x) + 3.0; h.d[h.me] = h.stream(float(b.x) + 3.0) - 1.0; h.go(h.at_me()); var hp0: float = b.hp; h.use(0, Vector2(b.x, b.d)); var bx: float = b.x; steps(h, 1.0)
	ok("REQ-292-hook-stops-a-boat", absf(float(b.x) - bx) < 0.05 and float(b.hp) < hp0, "%.2f %.0f" % [float(b.x) - bx, hp0 - float(b.hp)]); var had := h.silver; b.hp = 0.1; b.snag = 9.0; h.x[h.me] = float(b.x) + 0.5; h.d[h.me] = b.d; h.go(h.at_me()); for q in 30: h.step()
	ok("REQ-292-a-boat-pays", h.hauled[0] == 1 and h.silver > had + 85.0, "%s %.0f" % [h.hauled, h.silver - had])
	for w in ["yue", "cang"]: ok("REQ-293-own-body-" + w, Sim.NAMES.find(T.heroes[w].skin.kind) >= 0)
	var J := Trek.begin(T, 7); var met := {"tales": {"Y4": 1, "C1": 1}}; ok("REQ-294-must-be-met-first", not Trek.may_call(T, J, {"tales": {"Y4": 1}}) and Trek.may_call(T, J, met))
	Trek.call_(T, J, met); var j1 := Trek.raise(c, T, J, 5); ok("REQ-294-stands-in", j1.who == "cang" and j1.H.skills[0].id == "hook" and j1.tale["in"][-1][0] == "cang" and Trek.raise(c, T, Trek.begin(T, 7), 5).who == "huo")
	steps(j1, 3.0); var j2 := Tale.wake(j1.freeze(), c, T); ok("REQ-294-is-kept", j2 != null and j2.who == "cang" and j2.state_hash() == j1.state_hash()); Trek.over(T, J, "T1", false, 9.0); ok("REQ-294-may-stay-after-a-defeat", Trek.called(J) and Trek.may_call(T, J, met))
	Trek.over(T, J, "T1", true, 9.0); Trek.take(J, 0); ok("REQ-294-once-only", not Trek.called(J) and not Trek.may_call(T, J, met)); var J2 := Trek.begin(T, 7); J2.step = 5; Trek.call_(T, J2, met); var j3 := Trek.raise(c, T, J2, 5); ok("REQ-294-four-together", Trek.called(J2) and j3.team.size() == 4 and j3.his(3, "who") == "cang" and j3.body(3) >= 0)
	steps(j3, 20.0); var j4 := Tale.wake(j3.freeze(), c, T); ok("REQ-294-four-are-kept", j4 != null and j4.team.size() == 4 and j4.state_hash() == j3.state_hash()); ok("REQ-294-any-may-lead", j3.switch(3) and j3.who == "cang" and j3.H.skills[0].id == "hook"); ok("REQ-294-else-three", Trek.raise(c, T, {"seed": 7, "step": 5, "flags": 3, "gifts": [], "offer": [], "end": "", "time": 0.0}, 5).team.size() == 3)
	for l: String in ["fire", "frost", "thunder"]: # REQ-296: what each enemy commander's own blade does
		var g: Tale = Tale.new(c, T, "C3", 9); g.wave_t = 1e9; g.tale.lord = l; g.lord_cool = 1e9; var rv := g.rival; var mine := g.muster(0, Sim.Kind.LIGHT); var man: int = g.squads[mine].m[0]; var full := g.max_hp(1, Sim.Kind.GENERAL); g.hp[rv] = full * 0.6
		if l == "fire": g.hurt(man, 9999.0, g.x[rv], g.d[rv], Sim.Kind.GENERAL); ok("REQ-296-the-butcher-feeds", g.hp[rv] > full * 0.64); var h1 := g.hp[rv]; g.hurt(g.squads[mine].m[1], 9999.0, 0.0, 3.0, Sim.Kind.LIGHT); ok("REQ-296-only-by-his-own-hand", g.hp[rv] == h1)
		if l == "frost": g.hurt(man, 1.0, g.x[rv], g.d[rv], Sim.Kind.GENERAL); ok("REQ-296-his-cut-slows", g.slow_t[man] > 1.0)
		if l == "thunder":
			for q in 3: g.hurt(man, 0.1, g.x[rv], g.d[rv], Sim.Kind.GENERAL); g.hurt(g.squads[mine].m[1], 0.1, g.x[rv], g.d[rv], Sim.Kind.GENERAL); ok("REQ-296-third-blow-%d" % q, g.spells.size() == int(q == 2)); g.tick += 1
	var G: Tale = Tale.new(c, T, "Z1", 9, false, "", "rift") # REQ-297: striking together
	G.wave_t = 1e9; G.dens.clear(); var at7 := Vector2(-4.0, 9.0); for j in 3: var b7 := G.body(j); G.x[b7] = at7.x + j * 0.5; G.d[b7] = at7.y; G.px[b7] = G.x[b7]; G.pd[b7] = G.d[b7]
	for j in 3: G._load(j); G.level = 6; G.want = Vector2(G.x[G.me], G.d[G.me]); G.walking = false
	G._load(0); var id7 := foe_at(G, Sim.Kind.GIANT, at7 + Vector2(0.5, 1.4)); var g7: int = G.squads[id7].m[0]; G.hp[g7] = 5000.0; G.use(0, at7 + Vector2(0.5, 1.4)); ok("REQ-297-the-place-stays-open", G.links.size() == 1 and G.links[0].by == [0]); var h7: float = G.hp[g7]
	var L7: Dictionary = G.links[0]; G._load(0); G._join(Vector2(L7.x, L7.d)); ok("REQ-297-not-with-himself", L7.by == [0]); G._load(1); G._join(Vector2(L7.x, L7.d)); var h8: float = G.hp[g7]; G._load(2); G._join(Vector2(L7.x, L7.d)); ok("REQ-297-the-more-the-harder", L7.by.size() == 3 and h7 - h8 > 20.0 and h8 - G.hp[g7] > h7 - h8, "%.0f %.0f" % [h7 - h8, h8 - G.hp[g7]])
	G._load(0); G.links.clear(); G.close = true; G._load(1); G._join(at7 + Vector2(0.5, 1.4)); G._load(2); ok("REQ-297-who-follows-answers", G._answer() and G.links[0].by.size() == 2); G._load(0); G.close = false; G._load(1); ok("REQ-297-apart-he-does-not", not G._answer()); G._load(0); var g8 := Tale.wake(G.freeze(), c, T); ok("REQ-297-is-kept", g8 != null and g8.state_hash() == G.state_hash()); G.links[0].t = 0.01; G._links(); ok("REQ-297-it-closes", G.links.is_empty())
	var solo := Tale.new(c, T, "H1", 9); foe_at(solo, Sim.Kind.GUARD, solo.at_me() + Vector2(0, 1.0)); solo.use(0, solo.at_me() + Vector2(0, 1.0)); ok("REQ-297-not-alone", solo.links.is_empty())
	for v: String in ["v1.30.0", "v1.33.0"]: # REQ-298: battles really begun under released versions go on under this one
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../tests/saves/%s.json" % v))
		for id9: String in ["H2", "Z1", "C2", "T3"]:
			var a := Tale.wake(old[id9].save, c, T); var good: bool = a != null and absf(a.clock() - float(old[id9].clock)) < 0.01 and a.level == int(old[id9].level) and a.kills == int(old[id9].kills) and absf(a.silver - float(old[id9].silver)) < 0.01 and a.perks == old[id9].perks and a.gear.size() == (old[id9].gear as Dictionary).size()
			if good: steps(a, 20.0); if not a.offer.is_empty(): a.take(0); steps(a, 5.0)
			ok("REQ-298-%s-%s-goes-on" % [v, id9], good and a.clock() > float(old[id9].clock) + 5.0 and Tale.wake(a.freeze(), c, T).state_hash() == a.state_hash())
		var rr := Realm.thaw(old.realm.save, c); var gr: bool = rr != null and rr.kills == int(old.realm.kills) and rr.count(0) == int(old.realm.men); if gr: for q in 1200: rr.step(); rr.events.clear()
		ok("REQ-298-%s-strategy-goes-on" % v, gr and rr.clock() > float(old.realm.clock) + 15.0)
	var moved: Dictionary = T.duplicate(true); for w: Dictionary in moved.wars: if w.id == "H2": w.land = "crag"
	var stays := Tale.new(c, T, "H2", 5); steps(stays, 5.0); var again_ := Tale.wake(stays.freeze(), c, moved); ok("REQ-329-finished-where-begun", again_ != null and again_.land == stays.land and again_.state_hash() == stays.state_hash() and Tale.new(c, moved, "H2", 5).land == "crag" and Tale.wake("AAAA", c, T) == null)
	var aim_: Dictionary = T.duplicate(true); for w: Dictionary in aim_.wars: if w.id == "H2": w.goal = {"type": "keep"}
	ok("REQ-298-another-aim-is-void", Tale.wake(stays.freeze(), c, aim_) == null)
	_springs(c, T); _suited(c, T); _assault(c, T); _deeds(c, T); _answered(c, T); _sworn_to(c, T); _flagged(c, T)
	var mb := {}; Merits.tale(mb, true, 5, 60); ok("REQ-299-joint-merit", Merits.count(mb, "joints") == 60 and Merits.claim(mb, "joint50") == 500 and Tx.t("m_joints", 50) != "m_joints")
