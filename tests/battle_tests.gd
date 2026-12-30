extends SceneTree
## Rules of the real game: cards, elements, catapult, general, results, replay, snapshot, balance.
var conf: Dictionary; var stages: Dictionary; var fails := 0; var total := 0
func ok(id: String, c: bool, note := "") -> void:
	total += 1; fails += int(not c); print(("PASS " if c else "FAIL ") + id + ("  " + note if note != "" else ""))
func mk(start: Array, hand: Array, waves: Array, gate := 5) -> Battle: return Battle.new(conf, "A01", {"mode": "A", "gate": gate, "seed": 5, "due": 20, "start": start, "hand": hand, "waves": waves})
func run(b: Battle, secs: float) -> Array:
	var ev := []
	for i in roundi(secs * 60): b.step(); ev.append_array(b.sim.events); b.sim.events.clear()
	return ev
func foe(b: Battle, k: int, x: float, d: float) -> int: var i := b.sim.spawn(k, true, x, d, -1, 0); b.sim._state(i, Sim.St.HIT); return i
func harm(b: Battle, who: Array) -> Array: return who.map(func(i: int) -> float: return 270.0 - b.sim.hp[i])
const FAR := [{"t": 0, "foes": [["light", 5, 1, 1]]}]
func bolt(b: Battle, t: int, el: int, et: int, dmg := 24.0) -> void: b.sim.proj.append({"x0": 0.0, "d0": 0.5, "x1": b.sim.x[t], "d1": b.sim.d[t], "t": 0.0, "dur": 0.02, "tgt": t, "gen": b.sim.gen[t], "dmg": dmg, "h1": 0.45, "el": el, "et": et})
func _init() -> void:
	conf = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")); stages = JSON.parse_string(FileAccess.get_file_as_string("res://data/stages.json")); var K := Sim.Kind
	if OS.get_cmdline_user_args().size() > 0: _stages(); return
	# cards
	var b := mk([], [], [{"t": 0, "foes": [["light", 3, 3, 1]], "card": "ice"}, {"t": 60, "foes": [["light", 3, 1, 1]]}]); run(b, 1.0)
	for i in b.sim.n: if b.sim.foe[i]: b.sim.hurt(i, 999, 0, 0, 0)
	run(b, 0.1); var e: Array = b.events.filter(func(v: Dictionary) -> bool: return v.type == "card"); run(b, 25.0)
	ok("CARD-kill-drop-once", e.size() == 1 and e[0].why == "kill" and e[0].at != Vector2.INF and b.dealt == 1)
	b = mk([], [], [{"t": 0, "foes": [["light", 3, 1, 1]], "card": "ice"}, {"t": 90, "foes": [["light", 3, 1, 1]]}], 99); run(b, 19.5); var n0 := b.dealt; run(b, 1.0); var n1 := b.dealt; run(b, 20.0); ok("CARD-pity-once", n0 == 0 and n1 == 1 and b.dealt == 1)
	b = mk([], ["ice", "fire", "hero", "arcane"], FAR); ok("CARD-hand-max-3", b.hand.size() == 3 and b.queue.size() == 1); b.discard(b.hand[0].uid); ok("CARD-queue-refills", b.hand.size() == 3 and b.queue.is_empty() and b.hand[2].card == "arcane")
	b = mk([["hero", "R1"]], [], FAR); ok("CARD-why", b.why_not("hero", 5, -1) == "full" and b.why_not("archer", 5, -1) == "occupied" and b.why_not("hero", -1, -1) == "bad_place" and b.why_not("catapult", 2, -1) == "rear_only" and b.why_not("ice", 6, -1) == "need_archer" and b.why_not("ice", 5, -1) == "" and b.why_not("tornado", -1, 3) == "")
	b.sim.cmd_enchant(b.sim.squad_at(5), 0); ok("ELEM-locked", b.why_not("fire", 5, -1) == "locked"); b.sim.cmd_enchant(b.sim.squad_at(5), 0); ok("ELEM-max-tier", b.why_not("ice", 5, -1) == "max_tier" and not b.sim.cmd_enchant(b.sim.squad_at(5), 0))
	# elements
	b = mk([], [], FAR); var g := []; for i in 4: g.append(foe(b, K.GIANT, 0.9 * i - 1.4, 9.0))
	var hp := func(i: int) -> float: return 270.0 - b.sim.hp[i]
	bolt(b, g[0], 1, 1); run(b, 0.4); ok("T03-chain", is_equal_approx(hp.call(g[0]), 24) and is_equal_approx(hp.call(g[1]), 16) and is_equal_approx(hp.call(g[2]), 10) and hp.call(g[3]) == 0.0, "%.1f %.1f %.1f %.1f" % [hp.call(g[0]), hp.call(g[1]), hp.call(g[2]), hp.call(g[3])])
	b = mk([], [], FAR); var f := foe(b, K.GIANT, 0, 9.0); bolt(b, f, 2, 1); run(b, 2.6); ok("ELEM-fire-burns-4", is_equal_approx(270.0 - b.sim.hp[f], 44.0), "%.1f" % (270.0 - b.sim.hp[f]))
	b = mk([], [], FAR); f = foe(b, K.LIGHT, 0, 9.0); var f2 := foe(b, K.GIANT, 1.8, 9.0); bolt(b, f, 0, 1, 1.0); bolt(b, f2, 0, 1); run(b, 0.1); ok("ELEM-ice-slow", is_equal_approx(b.sim.slow_k[f], 0.35) and is_equal_approx(b.sim.slow_k[f2], 0.175)); run(b, 1.9); ok("ELEM-ice-ends", b.sim.slow_t[f] <= 0.0)
	b = mk([["hero", "R3"]], [], FAR); var q := b.sim.squad_at(7); b.sim.cmd_enchant(q, 3); var r := []; for i in 3: r.append(foe(b, K.GIANT, 0, 4.0 + i))
	b.sim._arcane(b.sim.squads[q].m[0], r[0], b.sim.squads[q]); b.sim.squads[q].cd = 9.0; run(b, 0.6); ok("ELEM-arcane-pierce-2", absf(270 - b.sim.hp[r[0]] - 24) < 0.1 and is_equal_approx(270 - b.sim.hp[r[1]], 17) and b.sim.hp[r[2]] == 270.0, "%.1f %.1f %.1f" % [270 - b.sim.hp[r[0]], 270 - b.sim.hp[r[1]], 270 - b.sim.hp[r[2]]])
	b = mk([], [], FAR); f = foe(b, K.LIGHT, 0, 5.0); f2 = foe(b, K.GIANT, 0.1, 6.2); var f3 := foe(b, K.GENERAL, -0.1, 7.4); var f4 := foe(b, K.LIGHT, 2.0, 5.0); for i in [f, f2, f3, f4]: b.sim.spd[i] = 0.0
	b.sim.cmd_tornado(2); run(b, 2.4); ok("ELEM-tornado", absf(b.sim.d[f] - 6.2) < 0.3 and absf(b.sim.d[f2] - 6.5) < 0.2 and absf(b.sim.d[f3] - 7.4) < 0.15 and absf(b.sim.d[f4] - 5.0) < 0.15, "%.2f %.2f %.2f %.2f" % [b.sim.d[f] - 5.0, b.sim.d[f2] - 6.2, b.sim.d[f3] - 7.4, b.sim.d[f4] - 5.0])
	# second tier of every element
	b = mk([], [], FAR); g = []; for x: float in [0.0, 0.45, -0.5, 0.62, 1.6]: g.append(foe(b, K.LIGHT, x, 9.0)); b.sim.hp[g[-1]] = 270.0
	bolt(b, g[0], 0, 2, 1.0); run(b, 0.05); var cold: Array = g.map(func(i: int) -> bool: return b.sim.slow_t[i] > 0.0); ok("ELEM2-ice-two-neighbours", cold == [true, true, true, false, false], str(cold))
	b = mk([], [], FAR); g = []; for i in 5: g.append(foe(b, K.GIANT, 0.9 * i - 1.8, 9.0)); b.sim.spd[g[-1]] = 0.0
	bolt(b, g[0], 1, 2); run(b, 0.5); var hit: Array = harm(b, g); ok("ELEM2-thunder-three-jumps", hit == [24.0, 16.0, 10.0, 6.0, 0.0], str(hit))
	b = mk([], [], FAR); g = []; for x: float in [0.0, 0.40, -0.42, 0.60, -0.62, 1.7]: g.append(foe(b, K.LIGHT, x, 9.0)); b.sim.hp[g[-1]] = 270.0
	bolt(b, g[0], 2, 2); run(b, 0.03); var fires: Array = g.map(func(i: int) -> float: return b.sim.burn_d[i] if b.sim.burn_n[i] > 0 else 0.0); ok("ELEM2-fire-three-neighbours-half", fires == [5.0, 2.5, 2.5, 2.5, 0.0, 0.0], str(fires))
	b = mk([["hero", "R3"]], [], FAR); q = b.sim.squad_at(7); b.sim.cmd_enchant(q, 3); b.sim.cmd_enchant(q, 3); r = []; for x: float in [0.0, sin(0.21) * 5.0, -sin(0.21) * 5.0]: r.append(foe(b, K.GIANT, x, 0.5 + (5.0 if x == 0.0 else cos(0.21) * 5.0)))
	r.append(foe(b, K.GIANT, 0.0, 7.0)); b.sim._arcane(b.sim.squads[q].m[0], r[0], b.sim.squads[q]); b.sim.squads[q].cd = 9.0; run(b, 0.65); hit = harm(b, r); ok("ELEM2-arcane-fan", hit == [24.0, 12.0, 12.0, 17.0], str(hit))
	# sideways range 1.25 columns, just inside and just outside
	b = mk([["hero", "R3"]], [], FAR); q = b.sim.squad_at(7); var me: int = b.sim.squads[q].m[0]; f = foe(b, K.LIGHT, 1.24, 4.0); var near := b.sim._aim(me, b.sim.squads[q], false); b.sim.x[f] = 1.26; ok("REQ-023-sideways-range", near == f and b.sim._aim(me, b.sim.squads[q], false) == -1)
	# the last two enemies: one falls and one crosses in the same step
	b = mk([], [], [{"t": 0, "foes": [["light", 2, 1, 1], ["light", 4, 1, 1]]}], 1); run(b, 0.5); var pair := range(b.sim.n).filter(func(i: int) -> bool: return b.sim.alive[i] and b.sim.foe[i]); b.sim.hurt(pair[0], 999, 0, 0, 0); b.sim.d[pair[1]] = -0.01; b.step(); var ends := b.events.filter(func(v: Dictionary) -> bool: return v.type == "end").size(); for i in 60: b.step()
	ok("REQ-021-same-step", pair.size() == 2 and b.out == Battle.Out.LOSE and ends == 1 and b.events.filter(func(v: Dictionary) -> bool: return v.type == "end").size() == 1)
	# general and catapult
	b = mk([], [], FAR); f = foe(b, K.GENERAL, 0, 9.0); b.sim.hurt(f, 100, 0, 0, 0); var phys := 480.0 - b.sim.hp[f]; b.sim.hurt(f, 100, 0, 0, 0, 0.0, true); ok("ARMOUR-general", is_equal_approx(phys, 65.0) and is_equal_approx(480.0 - b.sim.hp[f], 165.0))
	b = mk([["guard", "F3"]], [], FAR); f = b.sim.spawn(K.GENERAL, true, 0.0, 2.9, -1, 0); var ev := run(b, 5.0); var warn := -1; var swing := -1
	for i in ev.size(): if ev[i][0] == Sim.Ev.WARN and warn < 0: warn = i
	for i in ev.size(): if ev[i][0] == Sim.Ev.SWEEP and swing < 0: swing = i
	ok("GENERAL-warns-then-sweeps", warn >= 0 and swing > warn and ev[warn][3] == ev[swing][3])
	b = mk([["catapult", "R3"]], [], FAR); for i in 12: var z := foe(b, K.LIGHT, -0.45 + 0.30 * (i % 4), 5.7 + 0.30 * (i / 4)); b.sim.spd[z] = 0.0; b.sim.hp[z] = 270.0
	b.sim.squads[b.sim.squad_at(7)].cd = 0.0; run(b, 2.2); var hurt := 0; for i in b.sim.n: if b.sim.foe[i] and b.sim.hp[i] < 270.0 and b.sim.hp[i] > 200.0: hurt += 1
	ok("CATAPULT-max-8", hurt == 8, "hit %d" % hurt); var cq := b.sim.squad_at(7); b.lift(cq); b.drop(cq, 0.0, 1.5); ok("CATAPULT-rear-only", b.sim.squads[cq].cell == 7)
	# flight of the stone: one gravity for every range, level speed constant, starts at the bowl, ends on the mark
	var worst := 0.0; var start := 0.0; var land := 0.0; var angle := []
	for dist: float in [2.4, 4.0, 6.0, 8.0]:
		b = mk([["catapult", "R3"]], [], FAR); f = foe(b, K.GIANT, 0.6, 0.5 + dist * 0.95); b.sim.spd[f] = 0.0; b.sim.squads[b.sim.squad_at(7)].cd = 0.0
		while b.sim.stones.is_empty() and b.clock() < 3.0: b.step()
		if b.sim.stones.is_empty(): worst = 99.0; continue
		var p: Dictionary = b.sim.stones[0]; var ci: int = b.sim.squads[b.sim.squad_at(7)].m[0]; var w := 0.02
		var bowl := Vector3(b.sim.x[ci], 0, -b.sim.d[ci]) + Basis(Vector3.UP, b.sim.yaw[ci]) * (Machines.PIVOT + Basis(Vector3.RIGHT, Machines.RELEASE) * Machines.CENTRE); start = maxf(start, bowl.distance_to(Machines.path(p, 0.0))); land = maxf(land, Vector3(p.x1, 0.09, -p.d1).distance_to(Machines.path(p, p.dur)))
		for t: float in [0.1, 0.25, 0.4]: var a := (Machines.path(p, t + w) - 2.0 * Machines.path(p, t) + Machines.path(p, t - w)) / (w * w); worst = maxf(worst, a.distance_to(Vector3(0, -Machines.GRAVITY, 0)))
		var v := (Machines.path(p, 0.01) - Machines.path(p, 0.0)) / 0.01; angle.append(roundi(rad_to_deg(atan2(v.y, Vector2(v.x, v.z).length()))))
	ok("CATAPULT-one-gravity", worst < 0.1, "error %.3f" % worst); ok("CATAPULT-leaves-the-bowl", start < 0.12, "%.3f cell" % start); ok("CATAPULT-lands-on-mark", land < 0.01); ok("CATAPULT-forward-arc", angle.all(func(v: int) -> bool: return v > 15 and v < 65), str(angle))
	# outcome
	b = mk([], [], [{"t": 0, "foes": [["general", 3, 1, 1, -14.5]]}]); run(b, 6.0); ok("END-general-breaks-gate", b.out == Battle.Out.LOSE and b.leaks[2] == 5)
	b = mk([], [], [{"t": 0, "foes": [["light", 3, 1, 1]]}]); run(b, 0.5); ok("END-not-early", b.out == Battle.Out.RUN); for i in b.sim.n: if b.sim.foe[i]: b.sim.hurt(i, 999, 0, 0, 0)
	run(b, 0.1); ok("END-win", b.out == Battle.Out.WIN and b.stars() == 3)
	# troop cards on squads that already stand (REQ-101)
	b = mk([["archer", "R2"], ["guard", "F2"]], ["archer", "guard", "archer"], [{"t": 60, "foes": [["light", 3, 1, 1]]}]); var q2 := b.sim.squad_at(6); b.play(b.hand[0].uid, 6, -1); run(b, 1.5)
	ok("REQ-101-three-become-nine", b.sim.squads[q2].tier == 2 and b.sim.squads[q2].m.size() == 9 and b.why_not("archer", 6, -1) == "full" and b.why_not("guard", 6, -1) == "occupied")
	for j in 4: b.sim.hurt(b.sim.squads[q2].m[j], 999, 0, 5, 0)
	run(b, 4.0); var down := 0; for i: int in b.sim.squads[q2].m: down += b.sim.alive[i]
	b.play(b.hand[1].uid, 6, -1); run(b, 1.5); var up := 0; for i: int in b.sim.squads[q2].m: up += b.sim.alive[i]
	ok("REQ-101-losses-made-good", down == 5 and up == 9 and b.why_not("archer", 6, -1) == "full", "%d then %d" % [down, up])
	# attack mode (REQ-100)
	_ranks(conf, stages); _remains(conf, stages); _hours()
	var w := Siege.make(conf, "C03", stages.C03) as Siege; ok("REQ-100-opening", w.hand.size() == 3 and w.power == 4.0 and w.sim.live_foe == 0)
	w.power = 1.0; ok("REQ-100-orders-needed", w.play(w.hand[0].uid, -1, 2) == "power" and w.hand.size() == 3); w.power = 10.0
	var before := w.power; w.hand[0].card = "light"; ok("REQ-100-march", w.play(w.hand[0].uid, -1, 1) == "" and is_equal_approx(w.power, before - 2.0) and w.hand.size() == 3); run(w, 0.1); ok("REQ-100-six-men", w.sim.live_foe == 6)
	w.hand[0].card = "drum"; w.play(w.hand[0].uid, -1, 1); var d0 := 0.0; for i in w.sim.n: if w.sim.foe[i]: d0 += w.sim.d[i] / 6.0
	run(w, 2.0); var d1 := 0.0; for i in w.sim.n: if w.sim.foe[i]: d1 += w.sim.d[i] / 6.0
	ok("REQ-100-drum", d0 - d1 > 1.7, "%.2f cells in 2 s" % (d0 - d1)); w.hand[0].card = "rocks"; w.power = 10.0; var full := 0.0; var cut := 0.0
	for i: int in w.sim.squads[w.sim.squad_at(2)].m: full += w.sim.hp[i]
	var gq := w.sim.squad_at(2); w.play(w.hand[0].uid, 2, -1); run(w, 2.0); for i: int in w.sim.squads[gq].m: cut += maxf(0.0, w.sim.hp[i])
	ok("REQ-100-rocks", cut < full * 0.75, "%.0f to %.0f" % [full, cut]); ok("REQ-100-enemy-squads-stay", not w.lift(gq) and not w.discard(w.hand[0].uid))
	w.sim.gate_hp = 0; run(w, 0.05); ok("REQ-100-win-and-stars", w.out == Battle.Out.WIN and w.stars() == 3 and w.score() == 3 and Battle.stars_for(stages.C03, 2) == 2)
	# campaign (REQ-110 to 112)
	var cp := Campaign.new({}); ok("REQ-110-first-city-only", Campaign.MAP.keys().filter(cp.open) == ["A01"]); var reached := {}; var guard_ := 0
	while cp.s.held.size() < 18 and guard_ < 60: guard_ += 1; var nx: Array = Campaign.MAP.keys().filter(func(k: String) -> bool: return cp.open(k) and not cp.held(k)); reached[nx[0]] = true; cp.settle(nx[0], true, 2)
	ok("REQ-110-every-city-reachable", cp.s.held.size() == 18 and stages.order.A.size() + stages.order.B.size() + stages.order.C.size() == 18)
	var c3 := Campaign.new({}); var raids := 0; for id: String in ["A01", "B01", "C01"]: raids += int(c3.settle(id, true, 3).raid != "")
	var struck: String = c3.s.raid; var fall := c3.settle(struck, false, 0); ok("REQ-110-counter-attack", raids == 1 and fall.lost and not c3.held(struck) and c3.open("C02"), struck); ok("REQ-111-second-commander-joins", Campaign.new({}).choose("su") == false and cp.choose("yue"))
	c3.s.gold = 100; ok("REQ-112-training", c3.train("guard") and c3.level("guard") == 2 and int(c3.s.gold) == 10 and not c3.train("guard"))
	var l5 := {"lead": "huo", "lv": {"archer": 3}, "raid": true}; var big := Siege.make(conf, "B01", stages.B01, l5); ok("REQ-112-training-counts", is_equal_approx(big.sim.K[0].hp, roundf(36 * 1.24 * 1.10)) and big.sim.K[3].hp == 30.0 and conf.kinds.archer.hp == 36)
	var lv2 := {"lead": "yue", "lv": {"archer": 5, "light": 5}, "raid": false, "foe": 120}; var de := Siege.make(conf, "B02", stages.B02, lv2).sim.K; var on := Siege.make(conf, "C03", stages.C03, lv2).sim.K
	ok("REQ-112-training-never-helps-the-enemy", de[3].hp == roundf(24 * 1.2) and on[3].hp == roundf(24 * 1.48) and on[0].hp == roundf(36 * 1.2) and de[0].hp == roundf(36 * 1.48))
	var pick3 := Campaign.new({}); var kinds := {}; for x: String in stages.C06.deck: kinds[x] = true
	var gone_ := 0; for x: String in kinds: gone_ += int(pick3.leave(x, stages.C06.deck))
	pick3.s.bring["B"] = "guard"; var sk := Siege.make(conf, "C06", stages.C06, pick3.loadout("C06")); var br := Siege.make(conf, "B02", stages.B02, pick3.loadout("B02")); var br0 := Battle.new(conf, "B02", stages.B02)
	ok("REQ-112-own-choice-of-cards", gone_ == kinds.size() - 3 and not sk.stage.deck.any(func(x: String) -> bool: return x in pick3.s.skip) and br.hand.size() + br.queue.size() == br0.hand.size() + 1 and Battle.thaw(sk.freeze(), conf, stages) != null and Battle.thaw(br.freeze(), conf, stages) != null, "%d kinds of card" % kinds.size())
	var late := Campaign.new({}); for x: String in ["A01", "B01", "C01"]: late.settle(x, true, 3)
	var weak: String = late.s.raid; var fell := ""; for x in 3: fell += late.settle("C01", true, 1).fell
	ok("REQ-110-ignored-city-falls", fell == weak and not late.held(weak) and late.s.raid == "")
	var hurt_ := Siege.make(conf, "B01", stages.B01, l5); hurt_.charge = 1.0; for i in hurt_.sim.n: hurt_.sim.hp[i] = 10.0
	hurt_.cast(); ok("REQ-111-mend", hurt_.sim.hp[0] > 20.0 and hurt_.charge == 0.0 and not hurt_.cast())
	for lead in ["su", "yue"]:
		var v := Siege.make(conf, "B02", stages.B02, {"lead": lead, "lv": {}, "raid": false}); run(v, 9.0); var was := {}
		for i in v.sim.n: if v.sim.foe[i] and v.sim.alive[i]: was[i] = [v.sim.hp[i], v.sim.d[i]]
		v.charge = 1.0; for sq_: Dictionary in v.sim.squads: sq_.cd = 9.0
		v.cast(); run(v, 1.9); var lost := 0.0; var far := 0.0
		for i: int in was: lost += was[i][0] - (maxf(0.0, v.sim.hp[i]) if v.sim.alive[i] else 0.0); if v.sim.alive[i]: far = maxf(far, was[i][1] - v.sim.d[i])
		ok("REQ-111-" + lead, was.size() > 3 and (lost > 30.0 if lead == "su" else far < 0.1), "%d enemies, strength lost %.0f, furthest advance %.2f" % [was.size(), lost, far])
	for id: String in ["B03", "C04"]:
		var arm := {"lead": "su", "lv": {"archer": 2, "axe": 3}, "raid": false}; var bb := Siege.make(conf, id, stages[id], arm); var bt := Bot.new("siege" if id[0] == "B" else "plan"); bt.works = true; var cc: Battle = null; var hh := 0
		var turns := 0
		while bb.out == Battle.Out.RUN and turns < 15000: turns += 1; bt.step(bb); bb.step(); bb.sim.events.clear(); if bb.sim.tick == 3900 and cc == null: cc = Battle.thaw(bb.freeze(), conf, stages); hh = bb.state_hash()
		var rp := Siege.make(conf, id, stages[id], arm); var ri := 0; var spin := 0
		while rp.out == Battle.Out.RUN and spin < 20000:
			spin += 1; while ri < bb.log.size() and int(bb.log[ri][0]) <= rp.sim.tick: rp.apply(bb.log[ri]); ri += 1
			rp.step(); rp.sim.events.clear()
		var rj := 0; for v: Array in bb.log: rj += int(int(v[0]) < 3900)
		while cc != null and cc.out == Battle.Out.RUN and spin < 40000:
			spin += 1; while rj < bb.log.size() and int(bb.log[rj][0]) <= cc.sim.tick: cc.apply(bb.log[rj]); rj += 1
			cc.step(); cc.sim.events.clear()
		ok("REQ-102-choices-replay-" + id, bb.boons.size() == 2 and rp.state_hash() == bb.state_hash() and rp.boons == bb.boons, "%s, %d s" % [bb.boons, bb.clock()]); ok("REQ-102-snapshot-" + id, cc != null and cc.state_hash() == bb.state_hash())
	# the warlords (REQ-113)
	var wl := Siege.make(conf, "B06", stages.B06); wl.sim.tick = int(94.0 * 60); wl.next_wave = stages.B06.waves.size(); run(wl, 0.1); var bi: int = wl.boss.i
	ok("REQ-113-comes-last", wl.out == Battle.Out.RUN and wl.sim.kind[bi] == Sim.Kind.GENERAL and wl.sim.hp[bi] == 1440.0)
	while wl.boss.cells.is_empty() and wl.clock() < 120.0: wl.step()
	var aim: int = wl.boss.cells[0]; var vq := wl.sim.squad_at(aim); var strong := 0.0; for i: int in wl.sim.squads[vq].m: strong += maxf(0.0, wl.sim.hp[i])
	var twin := Battle.thaw(wl.freeze(), conf, stages); run(wl, 2.9); var stood := 0.0; for i: int in wl.sim.squads[vq].m: stood += maxf(0.0, wl.sim.hp[i])
	var spare := range(10).filter(func(k: int) -> bool: return twin.sim.squad_at(k) < 0 and absi(k % 5 - aim % 5) > 1); twin.lift(vq); twin.drop(vq, twin.sim.cell_x(spare[0]), twin.sim.cell_d(spare[0])); run(twin, 2.9); var moved := 0.0; for i: int in twin.sim.squads[vq].m: moved += maxf(0.0, twin.sim.hp[i])
	ok("REQ-113-blow-can-be-dodged", stood < strong * 0.6 and moved == strong, "%.0f men-strength, stayed %.0f, moved %.0f" % [strong, stood, moved])
	wl.sim.hp[bi] = 900.0; var there := wl.sim.live_foe; run(wl, 0.1); ok("REQ-113-second-phase-calls-guards", wl.boss.phase == 1 and wl.sim.live_foe == there + 12)
	for i in wl.sim.n: if wl.sim.foe[i] and wl.sim.alive[i]: wl.sim.hurt(i, 99999, 0, 0, 0)
	run(wl, 0.2); ok("REQ-113-win-when-he-falls", wl.out == Battle.Out.WIN and wl.boss.dead)
	var cl := Siege.make(conf, "C06", stages.C06) as Siege; cl.power = 10.0; cl.sim.tick = 16 * 60; for k in 3: cl.sim.add_wave(Sim.Kind.LIGHT, 1.0, 9.0, 3, 2)
	for q_: int in cl.sim.mine: for i: int in cl.sim.squads[q_].m: cl.sim.hurt(i, 99999, 0, 0, 0) # an empty wall, so that only the storm can hurt
	var had := {}; for i in cl.sim.n: if cl.sim.foe[i] and cl.sim.alive[i]: had[i] = cl.sim.hp[i]
	run(cl, 0.1); var told: Array = cl.boss.cells.duplicate(); run(cl, 2.0); var early := 0; for i: int in had: early += int(cl.sim.hp[i] < had[i])
	run(cl, 2.2); var h9 := 0.0; var h8 := 0.0; for i: int in had: h9 += had[i]; h8 += maxf(0.0, cl.sim.hp[i]) if cl.sim.alive[i] else 0.0
	ok("REQ-113-arrow-storm-on-crowded-lane", told == [3] and early == 0 and h8 < h9 * 0.7 and h8 > 0.0, "%.0f to %.0f" % [h9, h8])
	# the last stand (REQ-103)
	var held_: Array = []; var top := 0
	for lv: int in [1, 5]:
		var es := Siege.make(conf, "E01", stages.E01, {"lead": "huo", "lv": {"archer": lv, "guard": lv, "catapult": lv, "lancer": lv}, "raid": false, "foe": 100}); var eb := Bot.new("siege"); var turns_ := 0
		while es.out == Battle.Out.RUN and turns_ < 45000: turns_ += 1; eb.step(es); es.step(); es.sim.events.clear(); es.events.clear()
		held_.append(es.held_waves()); top = maxi(top, es.peak); ok("REQ-103-ends-%d" % lv, es.out == Battle.Out.LOSE and es.boons.size() >= 2 and es.score() == es.held_waves(), "%d waves, %d s, %d choices" % [es.held_waves(), es.clock(), es.boons.size()])
	ok("REQ-103-training-holds-longer", held_[1] > held_[0] + 4 and top <= 170, "%s waves, most on the field %d" % [held_, top])
	# the expedition (REQ-116)
	var same := true; var differ := {}; var reach := true; var known := true
	for sd in 40:
		for sc: String in Expedition.SCHOOLS:
			var x := Expedition.start(sd * 977 + 3, sc, 1 + sd % 10, "su", {}); differ[JSON.stringify(x.s.map)] = true; var gd := 0; var rg := RandomNumberGenerator.new(); rg.seed = sd
			while x.s.end == "" and gd < 60:
				gd += 1; var y := Expedition.new(JSON.parse_string(JSON.stringify(x.s))) # what the save gives back
				if x.s.fight: same = same and JSON.stringify(x.stage()) == JSON.stringify(y.stage()) and x.stage().waves.all(func(w: Dictionary) -> bool: return not w.has("foes") or not w.foes.is_empty()); y.settle(true, int(y.s.hp) if sc != "C" else 0, 5); y.s.fight = y.s.fight and y.s.end == ""
				elif not x.s.choice.is_empty(): known = known and x.s.choice.all(func(k: String) -> bool: return Expedition.RELICS.has(k) and not k in x.s.relics and sc in Expedition.RELICS[k][0]); y.take(rg.randi() % y.s.choice.size())
				elif x.s.event != "": var o: Array = y.options().filter(y.can); y.answer(o[rg.randi() % o.size()])
				else: var o := y.open(); reach = reach and not o.is_empty(); y.enter(int(o[rg.randi() % o.size()]))
				x = y
			reach = reach and x.s.end != "" and (x.s.end == "won" and x.s.path.size() == Expedition.ROWS or int(x.s.hp) <= 0)
	ok("REQ-116-same-after-save", same); ok("REQ-116-every-road-ends", reach); ok("REQ-116-relics-fit-the-school", known); ok("REQ-116-maps-differ", differ.size() == 40, "%d of 40" % differ.size())
	var rx := func(sc: String, l: Array) -> Battle: var x := Expedition.start(11, sc, 1, "huo", {}); x.enter(1); x.s.relics = l; return Siege.make(conf, Expedition.ID, x.stage(), x.loadout())
	var rb: Battle = rx.call("B", ["powder"]); rb.sim.add_wave(Sim.Kind.LIGHT, 0.0, 9.0, 3, 1); var lit: Array = range(rb.sim.n).filter(func(i: int) -> bool: return rb.sim.foe[i] == 1); for i: int in lit: rb.sim.hp[i] = 5.0
	rb.sim.hurt(lit[0], 99.0, 0, 0, 0); rb._relics(); ok("REQ-116-powder-chains", lit.all(func(i: int) -> bool: return not rb.sim.alive[i]))
	ok("REQ-116-relics-in-battle", rx.call("E", ["third"]).sim.mine.size() == 3 and rx.call("B", ["reserve"]).sim.mine.size() == 5 and rx.call("E", ["shatter"]).sim.frail > 1.0 and rx.call("C", ["bargain"]).cost("giant") == 3 and rx.call("B", ["counsel"]).most() == 3)
	var wr := Expedition.start(5, "C", 1, "huo", {}); wr.enter(0); var g0: int = wr.stage().gate; wr.settle(false, 4, 0); var wj := Expedition.new(JSON.parse_string(JSON.stringify(wr.s))); ok("REQ-116-breach-stays", g0 > 4 and wj.s.fight and wj.stage().gate == 4 and int(wj.s.hp) == Expedition.HP - 5); wj.settle(true, 0, 0); ok("REQ-116-breach-forgotten-after", int(wj.s.worn) == 0)
	var pay := Expedition.start(5, "B", 1, "huo", {}); pay.enter(0); pay.settle(true, 7, 10); ok("REQ-116-gate-damage-stays", int(pay.s.hp) == 7 and pay.s.choice.size() == 3)
	# replay and snapshot
	for id in ["A01", "B01", "C05", "B06"]:
		var plan: String = {"A01": "burst", "B01": "siege", "C05": "plan", "B06": "siege"}[id]; b = Siege.make(conf, id, stages[id]); var bot := Bot.new(plan); bot.works = true; var copy: Battle = null; var h1 := 0
		while b.out == Battle.Out.RUN: bot.step(b); b.step(); b.sim.events.clear(); if b.sim.tick == 2400: copy = Battle.thaw(b.freeze(), conf, stages); h1 = b.state_hash()
		var c := Siege.make(conf, id, stages[id]); var i := 0
		while c.out == Battle.Out.RUN:
			while i < b.log.size() and int(b.log[i][0]) <= c.sim.tick: c.apply(b.log[i]); i += 1
			c.step(); c.sim.events.clear()
		ok("T14-replay-" + id, c.state_hash() == b.state_hash() and c.sim.tick == b.sim.tick); ok("SAVE-snapshot-" + id, copy != null and copy.state_hash() == h1, "%d KB" % (b.freeze().length() / 1024))
		var j := 0; for v: Array in b.log: if int(v[0]) < 2400: j += 1
		while copy != null and copy.out == Battle.Out.RUN:
			while j < b.log.size() and int(b.log[j][0]) <= copy.sim.tick: copy.apply(b.log[j]); j += 1
			copy.step(); copy.sim.events.clear()
		ok("SAVE-snapshot-same-ending-" + id, copy != null and copy.state_hash() == b.state_hash())
	var old: Dictionary = stages.duplicate(true); old.A01.waves[0].t = 1.0; ok("SAVE-snapshot-of-changed-stage", Battle.thaw(Battle.new(conf, "A01", stages.A01).freeze(), conf, old) == null and Battle.thaw(Battle.new(conf, "A01", stages.A01).freeze(), conf, stages) != null)
	ok("SAVE-snapshot-damaged", Battle.thaw("AAAA", conf, stages) == null and Battle.thaw("", conf, stages) == null)
	_road(); _hard(); _works(); _ground(); _sally(); _supplies(); _raiders(); _rally_(); print("TOTAL %d FAILED %d" % [total, fails]); quit(mini(fails, 100))
## The last cities are met with the army a player has by then: every kind at level 3 of 5, against the enemy of that depth. All others must be winnable with no training at all.
func _works() -> void: # PG-REQ-141: what is built on the road
	var K := Sim.Kind; var gone := [{"t": 170, "foes": [["light", 5, 1, 1]]}]
	var b := mk([], [], gone); var a := b.build(0, 7); var again := b.build(0, 7); var none := b.build(1, 8); ok("REQ-141-one-to-begin-then-wait", a == "" and again == "no_labour" and none == "no_labour" and b.sim.works.size() == 1); run(b, 17.2); ok("REQ-141-supply-grows", b.build(1, 7) == "built" and b.build(1, 8) == "" and b.why_not_build(-1) == "road_only"); run(b, 60.0); ok("REQ-141-at-most-two-saved", is_equal_approx(b.labour, 2.0))
	ok("REQ-141-places-on-the-road", Sim.road_at(0.0, 1.5) == -1 and Sim.road_at(0.0, 3.5) == 2 and Sim.road_at(-2.0, 7.6) == 20 and Sim.road_at(0.0, 8.2) == -1 and Sim.road_at(3.0, 5.0) == -1)
	b = mk([], [], gone); b.build(0, 7); var f := foe(b, K.AXE, 0.0, 5.6); var g := foe(b, K.AXE, 1.0, 5.6); run(b, 5.0); var held := b.sim.d[f] > 4.5; var past := b.sim.d[g] < 4.0; run(b, 12.0); ok("REQ-141-stakes-hold-one-lane-until-broken", held and past and b.sim.works.is_empty() and b.sim.d[f] < 4.5, "%.2f %.2f" % [b.sim.d[f], b.sim.d[g]])
	b = mk([], [], gone); b.build(1, 7); f = foe(b, K.LIGHT, 0.0, 4.9); g = foe(b, K.LIGHT, 2.0, 4.9); run(b, 1.2); var slow := b.sim.d[f] > b.sim.d[g] + 0.15; var whole := b.sim.hp[f] == 24.0; b.sim.kindle(0.2, 4.4); run(b, 1.6); ok("REQ-141-oil-slows-then-burns", slow and whole and b.sim.hp[f] < 24.0 and b.sim.hp[g] == 24.0, "%.1f" % b.sim.hp[f]); run(b, 5.0); ok("REQ-141-oil-burns-out", b.sim.works.is_empty())
	b = mk([], [], gone); b.build(1, 7); b.sim.stones.append({"x0": 0.0, "d0": 0.5, "x1": 0.0, "d1": 4.5, "t": 0.0, "dur": 0.1}); run(b, 0.3); ok("REQ-141-a-stone-lights-oil", b.sim.works[0].lit >= 0.0)
	b = mk([], [], gone); b.build(2, 7); var l := []; for i in 6: l.append(foe(b, K.AXE, 0.0, 4.9 + 0.5 * i))
	run(b, 9.0); ok("REQ-141-pit-takes-four", l.filter(func(i: int) -> bool: return not b.sim.alive[i]).size() == 4 and b.sim.works.is_empty())
	b = mk([], [], gone); b.build(2, 7); f = foe(b, K.GIANT, 0.0, 4.7); run(b, 2.6); ok("REQ-141-pit-traps-a-giant", b.sim.alive[f] and is_equal_approx(b.sim.hp[f], 160.0) and b.sim.d[f] > 4.2 and b.sim.works.is_empty(), "%.1f %.2f" % [b.sim.hp[f], b.sim.d[f]])
	b = Battle.new(conf, "B01", stages.B01.duplicate(true)); b.build(0, 7); run(b, 10.0); b.build(1, 6); run(b, 9.0); b.build(1, 6); run(b, 4.0); var c: Battle = Battle.thaw(b.freeze(), conf, stages); var same := c != null and c.state_hash() == b.state_hash(); run(b, 20.0); run(c, 20.0); var again_b := Battle.new(conf, "B01", stages.B01.duplicate(true)); var at := 0
	while again_b.sim.tick < b.sim.tick:
		while at < b.log.size() and b.log[at][0] <= again_b.sim.tick: again_b.apply(b.log[at]); at += 1
		again_b.step(); again_b.sim.events.clear()
	ok("REQ-141-save-and-replay-agree", same and c.state_hash() == b.state_hash() and again_b.state_hash() == b.state_hash() and b.log.size() == 2)
	ok("REQ-141-attackers-do-not-build", Siege.make(conf, "C01", stages.C01.duplicate(true)).build(0, 7) == "gone")
func on(ground: Dictionary, start: Array, mode := "B") -> Battle: return Battle.new(conf, "A01", {"mode": mode, "gate": 5, "seed": 5, "due": 20, "start": start, "hand": [], "waves": [{"t": 170, "foes": [["light", 5, 1, 1]]}], "ground": ground})
func _ground() -> void: # PG-REQ-142, 143: where a squad stands, and beside whom
	var K := Sim.Kind; var hit := [0.0, 0.0]; var far := [0.0, 0.0]; var shots := [0, 0]
	for q in 2:
		var b := on({"R3": "hill"} if q else {}, [["hero", "R3"]]); var f := foe(b, K.GIANT, 0.0, 8.6); b.sim.spd[f] = 0.0; run(b, 2.0); far[q] = 270.0 - b.sim.hp[f]; b.sim.d[f] = 5.0; b.sim.hp[f] = 270.0; run(b, 2.3); hit[q] = 270.0 - b.sim.hp[f]
	ok("REQ-142-hill-reaches-further-and-hits-harder", far[0] == 0.0 and far[1] > 0.0 and is_equal_approx(hit[1] / hit[0], 1.25), "%s %s" % [far, hit])
	var b := on({"F3": "hill"}, [["guard", "F3"]]); run(b, 0.2); ok("REQ-142-a-hill-is-for-those-who-shoot", b.sim.squads[b.sim.squad_at(2)].force == 1.0)
	b = on({"R3": "well"}, [["archer", "R3"], ["archer", "R1"]]); for i in b.sim.n: b.sim.hp[i] = 10.0
	run(b, 5.1); var s: Dictionary = b.sim.squads[b.sim.squad_at(7)]; var t: Dictionary = b.sim.squads[b.sim.squad_at(5)]; ok("REQ-142-well-heals", b.sim.hp[s.m[0]] > 14.0 and b.sim.hp[t.m[0]] == 10.0, "%.1f" % b.sim.hp[s.m[0]]); run(b, 60.0); ok("REQ-142-well-never-overfills", b.sim.hp[s.m[0]] == 36.0)
	for q in 2:
		b = on({"R3": "rubble"} if q else {}, [["archer", "R3"]]); var f := foe(b, K.GIANT, 0.0, 5.0); b.sim.spd[f] = 0.0; shots[q] = run(b, 12.0).filter(func(e: Array) -> bool: return e[0] == Sim.Ev.SHOT).size()
	ok("REQ-142-rubble-is-slow", shots[1] < shots[0], str(shots))
	b = on({}, [["guard", "F2"], ["guard", "F3"], ["guard", "F5"], ["archer", "R2"], ["archer", "R4"]]); var ev := run(b, 0.2); var at := func(c: int) -> Dictionary: return b.sim.squads[b.sim.squad_at(c)]
	ok("REQ-143-shields-side-by-side", at.call(1).ward == 0.75 and at.call(2).ward == 0.75 and at.call(4).ward == 1.0 and ev.filter(func(e: Array) -> bool: return e[0] == Sim.Ev.BOND).size() == 3); ok("REQ-143-archers-behind-shields", at.call(6).haste == 0.85 and at.call(8).haste == 1.0)
	var i: int = at.call(1).m[0]; var h0: float = b.sim.hp[i]; b.sim.hurt(i, 20.0, b.sim.x[i], b.sim.d[i] - 1.0, 0); ok("REQ-143-the-wall-takes-less", is_equal_approx(h0 - b.sim.hp[i], 15.0), "%.1f" % (h0 - b.sim.hp[i]))
	b.sim.cmd_lift(b.sim.squad_at(2)); run(b, 0.1); ok("REQ-143-broken-when-one-leaves", at.call(1).ward == 1.0)
	b = on({}, [["hero", "R2"], ["hero", "R3"], ["hero", "R4"]], "A"); b.sim.cmd_enchant(b.sim.squad_at(6), 0); b.sim.cmd_enchant(b.sim.squad_at(7), 0); b.sim.cmd_enchant(b.sim.squad_at(8), 2); run(b, 1.2); at = func(c: int) -> Dictionary: return b.sim.squads[b.sim.squad_at(c)]; ok("REQ-143-two-elements-ring", at.call(6).force == 1.0 and at.call(7).force == 1.25 and at.call(8).force == 1.25)
	b = on({}, [["archer", "R3"]]); var q := b.sim.squad_at(7); ok("REQ-144-three-men-cannot", not b.promote(q, false) and b.ripe() == -1); b.sim.squads[q].tier = 2; b.sim.cmd_reinforce(q); ok("REQ-144-nine-may-choose", b.ripe() == q and b.promote(q, false) and not b.promote(q, true) and b.ripe() == -1)
	b.sim.cmd_build(Sim.OIL, 12); var g := foe(b, K.GIANT, 0.0, 5.5); b.sim.spd[g] = 0.0; ev = run(b, 4.0); ok("REQ-144-fire-arrows-burn-and-light-oil", b.sim.burn_n[g] > 0 and ev.any(func(e: Array) -> bool: return e[0] == Sim.Ev.KINDLE))
	for z in 2:
		b = on({}, [["archer", "R3"]]); q = b.sim.squad_at(7); b.sim.squads[q].tier = 2; b.sim.cmd_reinforce(q); if z == 1: b.promote(q, true)
		g = foe(b, K.GIANT, 0.0, 5.0); b.sim.spd[g] = 0.0; b.sim.hp[g] = 9999.0; run(b, 8.0); hit[z] = 9999.0 - b.sim.hp[g]
	ok("REQ-144-swift-shoots-more", hit[1] > hit[0] * 1.3, str(hit))
	b = on({}, [["guard", "F1"], ["guard", "F5"]]); for c: int in [0, 4]: q = b.sim.squad_at(c); b.sim.squads[q].tier = 2; b.sim.cmd_reinforce(q); b.promote(q, c == 4)
	run(b, 1.5); ok("REQ-144-guards-strike-or-hold", b.sim.squads[b.sim.squad_at(0)].force == 2.0 and is_equal_approx(b.sim.squads[b.sim.squad_at(4)].ward, 0.6))
	var o := Battle.thaw(b.freeze(), conf, {"A01": b.stage}); ok("REQ-144-kept-in-the-save", o != null and o.sim.state_hash() == b.sim.state_hash() and int(o.sim.squads[o.sim.squad_at(4)].way) == Sim.Way.WALL)
	ok("REQ-142-attackers-face-none", not Siege.make(conf, "C01", stages.C01.duplicate(true)).sim.bonded)
func late(id: String) -> Dictionary: return {} if id[2] != "6" else {"lead": "su", "lv": {"archer": 3, "guard": 3, "lancer": 3, "hero": 3, "catapult": 3, "light": 3, "axe": 3, "giant": 3, "general": 3}, "raid": false, "foe": 140}
func _stages() -> void: # every stage: doing nothing loses, two different plans win
	var b: Battle
	for id: String in stages.order.A + stages.order.B + stages.order.C:
		if OS.get_cmdline_user_args().size() > 0 and not id in OS.get_cmdline_user_args(): continue
		for p: String in (["idle", "rush", "plan"] if stages[id].mode == "C" else ["idle", "control", "burst"] if stages[id].mode == "A" else ["idle", "line", "siege"]):
			b = Siege.make(conf, id, stages[id], late(id)); var bot := Bot.new(p); bot.works = true
			while b.out == Battle.Out.RUN and b.clock() < 200.0: bot.step(b); b.step(); b.sim.events.clear(); b.events.clear()
			if "ten" in OS.get_cmdline_user_args() and p != "idle": # the same plan again and again must end in exactly the same way
				var same := 0; var h := b.state_hash()
				for k in 9:
					var c := Siege.make(conf, id, stages[id], late(id)); var again := Bot.new(p); again.works = true
					while c.out == Battle.Out.RUN and c.clock() < 200.0: again.step(c); c.step(); c.sim.events.clear(); c.events.clear()
					same += int(c.state_hash() == h and c.out == b.out)
				ok("REQ-053-ten-%s-%s" % [id, p], same == 9, "%d of 9 repeats identical" % same)
			ok("T14-%s-%s" % [id, p], (b.out == Battle.Out.LOSE) if p == "idle" or p == "rush" and id != "C01" else (b.out == Battle.Out.WIN), "gate %d at %d s, peak %d" % [b.sim.gate_hp, b.clock(), b.peak])
	print("TOTAL %d FAILED %d" % [total, fails]); quit(mini(fails, 100))
func _ranks(conf: Dictionary, stages: Dictionary) -> void: # REQ-155: squads sent down one road at once stand behind each other
	var w := Siege.make(conf, "C03", stages.C03) as Siege; var low := []; var high := []
	for k: String in ["giant", "light", "axe"]:
		var had := w.sim.n; w.power = 10.0; w.hand[0].card = k; w.play(w.hand[0].uid, -1, 2); var a := 99.0; var b := -99.0
		for i in range(had, w.sim.n): a = minf(a, w.sim.d[i]); b = maxf(b, w.sim.d[i])
		low.append(a); high.append(b)
	ok("REQ-155-ranks", low[1] > high[0] and low[2] > high[1], "%s %s" % [low, high]); w.power = 10.0; w.hand[0].card = "light"; var n0 := w.sim.n; w.play(w.hand[0].uid, -1, 4); ok("REQ-155-free-road", absf(w.sim.d[n0] - Siege.START) < 0.1)

func _remains(conf: Dictionary, stages: Dictionary) -> void: # REQ-158: the ground keeps marks, within bounds, and the rules never notice
	var w := Battle.new(conf, "A02", stages.A02); var h := w.sim.state_hash(); var L := Litter.new(BoxMesh.new())
	for i in 300: L.stain(Vector3(0, 0, -6), 1.0, Litter.BURNT, 1.0); L.arms(Sim.Kind.LIGHT, Vector3(0, 0, -6), true)
	ok("REQ-158-bounded", L.pools[Litter.STAIN].visible_instance_count == Litter.ROOM[Litter.STAIN] and L.pools[Litter.SWORD].visible_instance_count == Litter.ROOM[Litter.SWORD])
	L.clear(); L.shaft(Vector3(0, 0, -1.0), 1.0); ok("REQ-158-squares-clear", L.pools[Litter.ARROW].visible_instance_count == 0)
	L.refresh(w.sim, 0.1); ok("REQ-158-rules-untouched", w.sim.state_hash() == h); L.free()
	var x := Sfx.new(); ok("REQ-159-far-is-faint", x.far([Sim.Ev.HIT, 0.0, 12.0]) < -5.0 and x.far([Sim.Ev.HIT, 0.0, 1.0]) == 0.0 and x.far([Sim.Ev.GATE, 0.0, 12.0]) == 0.0 and Sfx.step_of(1.0) > Sfx.step_of(12.0)); x.free()
func _hours() -> void: # REQ-160: every stage has an hour that exists, and neighbouring stages of one road differ
	var good := true; var differ := true; var road := ["A01", "A02", "A03", "A04", "A05", "A06"]
	for r: String in ["A", "B", "C"]: for i in road.size(): var id: String = r + road[i].substr(1); good = good and BattleEnv.MOODS.has(BattleEnv.hour(id)); differ = differ and (i == 0 or BattleEnv.hour(id) != BattleEnv.hour(r + road[i - 1].substr(1)))
	for q in range(-7, 7): good = good and BattleEnv.MOODS.has(BattleEnv.hour(Expedition.ID, q))
	ok("REQ-160-hours", good and differ)

const QUIET := [{"t": 0, "foes": [["light", 5, 1, 1]]}, {"t": 300, "foes": [["light", 5, 1, 1]], "card": "archer"}]
func out(b: Battle, c: int, x: float, d: float) -> int: var q := b.sim.squad_at(c); return b.drop(q, x, d) if b.lift(q) else -1
func mid(b: Battle, q: int) -> float: var l: Array = b.sim.squads[q].m.filter(func(i: int) -> bool: return b.sim.alive[i]); return l.reduce(func(a: float, i: int) -> float: return a + b.sim.d[i], 0.0) / maxi(1, l.size())
func _sally() -> void: # PG-REQ-166: a squad leaves the gate to fight on the road
	var K := Sim.Kind; var b := mk([["guard", "F3"], ["archer", "F1"], ["catapult", "R5"]], [], QUIET); var g := b.sim.squad_at(2)
	var no := b.drop(b.sim.squad_at(9), 0.0, 5.0) if b.lift(b.sim.squad_at(9)) else -1; var r := out(b, 2, 0.0, 5.0); var second := out(b, 0, -2.0, 5.0)
	ok("REQ-166-one-squad-goes-and-stones-stay", no == 0 and r == 4 and second == 0 and b.sim.sallied() == g, "%d %d %d" % [no, r, second])
	run(b, 1.0); var way := mid(b, g); run(b, 1.5); ok("REQ-166-they-run-there", way > 2.0 and way < 4.9 and absf(mid(b, g) - 5.0) < 0.35, "%.2f %.2f" % [way, mid(b, g)])
	ok("REQ-166-their-cell-is-kept", b.sim.squad_at(2) == g and not b.lift(g)); run(b, 9.0); ok("REQ-166-home-by-themselves", b.sim.sallied() < 0); run(b, 3.0); ok("REQ-166-back-in-the-cell", absf(mid(b, g) - 1.5) < 0.35, str(mid(b, g)))
	ok("REQ-166-then-they-rest", out(b, 2, 0.0, 5.0) == 0 and b.sim.squads[g].rest > 0.0); run(b, 12.0); ok("REQ-166-and-go-again", out(b, 2, 0.0, 5.0) == 4); run(b, 1.0); ok("REQ-166-recalled", b.recall(g) and b.sim.sallied() < 0 and not b.recall(g))
	b = mk([["guard", "F3"]], [], QUIET); var f := foe(b, K.LIGHT, 0.0, 6.4); out(b, 2, 0.0, 5.4); run(b, 9.0); ok("REQ-166-they-fight-out-there", not b.sim.alive[f] and b.sim.kills == 1)
	b = mk([["guard", "F3"]], [], QUIET); f = foe(b, K.GIANT, 0.0, 6.4); out(b, 2, 0.0, 5.4); run(b, 6.0); var hurt_ := 0; for i in b.sim.n: hurt_ += int(not b.sim.foe[i] and b.sim.hp[i] < 95.0)
	ok("REQ-166-and-are-fought", hurt_ > 0)
	b = mk([["guard", "F3"], ["archer", "F2"]], [], QUIET); out(b, 2, 0.0, 5.0); run(b, 2.0); var c := Battle.thaw(b.freeze(), conf, {"A01": b.stage}); run(b, 8.0); var same := c != null; if same: run(c, 8.0); same = c.state_hash() == b.state_hash()
	var again := mk([["guard", "F3"], ["archer", "F2"]], [], QUIET); var at := 0
	while again.sim.tick < b.sim.tick:
		while at < b.log.size() and int(b.log[at][0]) <= again.sim.tick: again.apply(b.log[at]); at += 1
		again.step(); again.sim.events.clear()
	ok("REQ-166-save-and-replay-agree", same and again.state_hash() == b.state_hash())
func _raiders() -> void: # PG-REQ-170: relics that live by sallies and supplies
	var none := {"lead": "huo", "lv": {}, "relics": []}; var all := {"lead": "huo", "lv": {}, "relics": ["raiders", "caravan", "plunder"]}; var a := Campaign.trained(conf, none, false); var z := Campaign.trained(conf, all, false)
	ok("REQ-170-longer-sallies-more-supplies", z.sally.time > a.sally.time * 1.5 and z.sally.rest < a.sally.rest and z.spoil.every < a.spoil.every and conf.sally.time == a.sally.time)
	var b: Battle = Siege.make(conf, "B01", stages.B01.duplicate(true), all); for i in b.sim.n: b.sim.hp[i] = 10.0
	b.charge = 0.0; b.spoil = {"kind": "grain", "x": 0.0, "d": 5.0}; b._take("grain"); ok("REQ-170-plunder-heals", b.sim.hp[0] > 10.0 and b.charge >= 0.25)
func _rally_() -> void: # PG-REQ-171: an army that gathers before it goes in
	var s: Siege = Siege.make(conf, "C01", stages.C01.duplicate(true)); var K := Sim.Kind; for q: int in s.sim.mine: for i: int in s.sim.squads[q].m.duplicate(): s.sim._release(i)
	var early := foe(s, K.LIGHT, 1.0, 6.0); s.rally(true); var a := foe(s, K.LIGHT, 0.0, 9.3); var z := foe(s, K.AXE, -1.0, 9.6); run(s, 5.0)
	ok("REQ-171-they-gather-at-the-line", absf(s.sim.d[a] - 8.7) < 0.1 and absf(s.sim.d[z] - 8.7) < 0.1 and s.sim.d[early] < 5.0 and s.waiting() == 2, "%.2f %.2f %.2f" % [s.sim.d[a], s.sim.d[z], s.sim.d[early]])
	var walk: float = s.sim.spd[a] * 2.0; var from: float = s.sim.d[a]; var went := s.rally(false); run(s, 2.2); ok("REQ-171-and-go-in-faster-together", went and from - s.sim.d[a] > walk * 1.15 and not s.rally(false), "%.2f / %.2f" % [from - s.sim.d[a], walk])
	var r: Siege = Siege.make(conf, "C01", stages.C01.duplicate(true)); r.rally(true); run(r, 6.0); r.play(r.hand[0].uid, -1, 2); run(r, 4.0); r.rally(false); run(r, 4.0); var g: Siege = Siege.make(conf, "C01", stages.C01.duplicate(true)); var at := 0
	while g.sim.tick < r.sim.tick:
		while at < r.log.size() and int(r.log[at][0]) <= g.sim.tick: g.apply(r.log[at]); at += 1
		g.step(); g.sim.events.clear()
	ok("REQ-171-replay-agrees", r.log.size() == 3 and g.state_hash() == r.state_hash()); ok("REQ-171-defenders-have-no-such-order", not mk([], [], QUIET).rally(true))
func _supplies() -> void: # PG-REQ-167: something on the road worth going out for
	var K := Sim.Kind; var b := mk([["guard", "F3"]], [], QUIET); run(b, 12.0); var none: bool = b.spoil.is_empty(); run(b, 2.0); ok("REQ-167-supplies-appear", none and not b.spoil.is_empty() and b.spoil.kind == "chest" and b.spoil.d >= 4.0 and b.spoil.d <= 6.0, str(b.spoil))
	var had := b.dealt; var x: float = b.spoil.x; var d: float = b.spoil.d; out(b, 2, x, d); run(b, 0.6); var early := b.taken; run(b, 5.0); ok("REQ-167-stand-there-and-have-a-card", early == 0 and b.taken == 1 and b.dealt == had + 1 and b.spoil.is_empty())
	b = mk([["guard", "F3"]], [], QUIET); run(b, 14.0); x = b.spoil.x; d = b.spoil.d; b.sim.gate_infinite = true; out(b, 2, x, d); foe(b, K.GIANT, x, d + 0.5); foe(b, K.GIANT, x + 0.2, d + 0.6); run(b, 4.0); ok("REQ-167-not-while-an-enemy-is-there", b.taken == 0 and (b.spoil.is_empty() or b.spoil.held < 1.6))
	b = mk([], [], QUIET); run(b, 33.0); ok("REQ-167-left-alone-it-is-lost", b.taken == 0 and b.dealt == 0)
	b = mk([], [], QUIET); run(b, 14.0); foe(b, K.LIGHT, b.spoil.x, b.spoil.d + 0.6); run(b, 1.2); var there: bool = not b.spoil.is_empty() and b.spoil.lost > 0.3; run(b, 3.0); ok("REQ-169-the-enemy-carries-it-off", there and b.spoil.is_empty() and b.taken == 0 and b.events.any(func(e: Dictionary) -> bool: return e.type == "seized"))
	b = mk([], [], QUIET); b.sim.gate_hp = 3; b.spoil = {"kind": "grain", "x": 0.0, "d": 5.0}; b._take("grain"); var up := b.sim.gate_hp; b.sim.gate_hp = 5; b._take("grain"); ok("REQ-167-grain-mends-the-gate-no-further", up == 4 and b.sim.gate_hp == 5)
	var s: Siege = Siege.make(conf, "C01", stages.C01.duplicate(true)); run(s, 13.5); var seen: bool = not s.spoil.is_empty() and s.spoil.kind == "grain"; s.power = 1.0; foe(s, K.AXE, s.spoil.x, s.spoil.d); run(s, 0.7); ok("REQ-167-attackers-win-orders", seen and s.taken == 1 and s.power > 5.0, "%.1f" % s.power)
func _hard() -> void: # REQ-273: the harder battle of a held city
	var st := stages.duplicate(true); HardStage.add(st); ok("REQ-273-one-to-each-city", HardStage.RULES.size() == Campaign.MAP.size() and Campaign.MAP.keys().all(func(k: String) -> bool: return st.has(k + "x") and Tx.t("hard_" + HardStage.RULES[k]) != "hard_" + HardStage.RULES[k]) and JSON.stringify(st.A01) == JSON.stringify(stages.A01))
	ok("REQ-273-rules", int(st.A01x.gate) == 2 and st.A02x.waves[3].t < st.A02.waves[3].t and st.A03x.start.size() == 1 and st.A03x.hand.is_empty() and st.A04x.waves[2].foes[-1][0] == "giant" and st.A05x.grit > st.A05.grit and int(st.C01x.gate) > int(st.C01.gate) and int(st.C02x.time) < int(st.C02.time) and int(st.C03x.think) == 3 and int(st.C06x.start[1][2]) == 2)
	var w := Campaign.new({}); w.s.held = {"A01": 2}; var l := HardStage.loadout(w, "A01x"); ok("REQ-273-stronger", l.foe == 115 and w.loadout("A01").foe == 100)
	var body := {}; var g := HardStage.settle(w, body, "A01x", true, 3); ok("REQ-273-pays", g.hard and g.gold > HardStage.settle(w, body, "A01x", true, 1).gold and int(body.hard.A01) == 3 and w.s.held == {"A01": 2} and HardStage.settle(w, body, "A01x", false, 0).gold == 20)
	var b := Siege.make(conf, "B01x", st.B01x, HardStage.loadout(w, "B01x")); for i in 600: b.step()
	var t := Battle.thaw(b.freeze(), conf, st); ok("REQ-273-kept-in-the-save", t != null and t.state_hash() == b.state_hash())
func _road() -> void: # REQ-275, 276: what is met on the road, and the three warlords
	var at := func(ev: String) -> Expedition: var e := Expedition.start(11, "B", 1, "huo", {}); e.enter(1); e.s.fight = false; e.s.event = ev; return e
	var e: Expedition = at.call("smith"); ok("REQ-275-nothing-to-forge", not e.can("reforge") and not e.can("melt") and e.can("leave")); e._own("grain"); var top := int(e.s.top); e.answer("melt"); ok("REQ-275-melted", e.s.relics.size() == 1 and int(e.s.drill) == 2 and int(e.s.top) == top - 4 and int(e.s.hp) <= int(e.s.top))
	e = at.call("smith"); e._own("plate"); e.answer("reforge"); ok("REQ-275-reforged", e.s.relics.size() == 1 and e.s.choice.size() == 3)
	e = at.call("ambush"); e.answer("break_out"); var x := Expedition.new(JSON.parse_string(JSON.stringify(e.s))); ok("REQ-275-ambush-is-a-fight", x.s.fight and x.here().t == "elite" and x.here()["trait"] in Expedition.TRAITS and not x.stage().waves.is_empty()); x.settle(true, 9, 1); ok("REQ-275-ambush-pays", x.s.choice.size() == 3)
	e = at.call("convoy"); e.answer("escort"); ok("REQ-275-convoy", int(e.s.hp) == Expedition.HP - 3 and int(e.s.top) == Expedition.HP + 5)
	e = at.call("beacon"); var foe := int(e.loadout().foe); e.answer("light_up"); ok("REQ-275-beacon", int(e.loadout().foe) == foe - Expedition.SPIED); e.s.fight = true; e.settle(true, 9, 1); ok("REQ-275-beacon-once", int(e.loadout().foe) == foe)
	ok("REQ-275-words", Expedition.EVENTS.keys().all(func(k: String) -> bool: return Tx.t("event_%s_d" % k) != "event_%s_d" % k and Expedition.EVENTS[k].all(func(o: String) -> bool: return Tx.t("do_" + o) != "do_" + o)))
	var seen := {}; for q in 24: seen[Expedition.start(q, "B", 1, "huo", {}).lord()] = true
	ok("REQ-276-three-warlords", seen.size() == 3 and Expedition.start(3, "C", 1, "huo", {}).lord() == "" and Expedition.LORDS.all(func(k: String) -> bool: return Tx.t("node_boss_d_" + k) != "node_boss_d_" + k))
	for k: String in ["horn", "iron"]:
		e = Expedition.start(11, "B", 1, "huo", {}); e.s.row = 9; e.s.col = 1; var st := e.stage(); st.boss.style = k; st.boss.t = 0.5; var b := Siege.make(conf, Expedition.ID, st, e.loadout()); var got := 0; var axes := 0
		for i in 1300:
			b.step(); b.sim.events.clear(); for v: Dictionary in b.events: got += int(v.type == ("danger" if k == "horn" else "mend"))
			b.events.clear()
		ok("REQ-276-" + k, b.lord_key() == "R01_" + k and Tx.t("boss_name_R01_" + k) != "boss_name_R01_" + k and got > 0 and b.sim.stones.is_empty(), "%d" % got)
