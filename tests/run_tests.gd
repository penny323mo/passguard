extends SceneTree
## Headless rule tests. Run: godot --headless --path game --script ../tests/run_tests.gd  (copied path, see tools/test.sh)
var conf: Dictionary; var fails := 0; var total := 0
func ok(id: String, c: bool, note := "") -> void:
	total += 1
	if not c: fails += 1
	print(("PASS " if c else "FAIL ") + id + ("  " + note if note != "" else ""))
func mk(seed_ := 1) -> Sim: return Sim.new(conf, seed_)
func run(s: Sim, n: int) -> void: for i in n: s.step(); s.events.clear()
func alive_of(s: Sim, id: int) -> Array: return s.squads[id].m.filter(func(i: int) -> bool: return s.alive[i] == 1)
func _init() -> void:
	conf = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var s := mk(); var a := s.add_friend(0, 5); var b := s.add_friend(0, 6) # v0.9 p.13 worked example
	s.alive[s.squads[a].m[0]] = 0; s.st[s.squads[a].m[0]] = Sim.St.DEAD; var left := alive_of(s, a) + alive_of(s, b); var hps := [36, 36, 36, 18, 18]
	for i in 5: s.hp[left[i]] = hps[i]
	s.cmd_lift(a); var r := s.cmd_drop(a, s.cell_x(6), s.cell_d(6)); var m := alive_of(s, b); var sum := 0.0; for i: int in m: sum += s.hp[i]
	ok("T04-merge-example", r == 2 and m.size() == 8 and is_equal_approx(sum, 216.0), "units %d hp %.0f" % [m.size(), sum])
	var slots := {}; for i: int in m: slots[s.slot[i]] = 1
	ok("T04-unique-slots", slots.size() == 8); ok("T04-source-cell-free", s.squad_at(5) < 0 and s.squad_at(6) == b); ok("T04-command-twice", s.cmd_drop(a, 0, 0) == 0 and alive_of(s, b).size() == 8)
	run(s, 30); var far := 0.0; for i: int in m: var o := s.slot_off(2, s.slot[i]); far = maxf(far, Vector2(s.x[i] - s.cell_x(6) - o.x, s.d[i] - s.cell_d(6) - o.y).length())
	ok("T04-formed-in-0.5s", far < 0.23, "max offset %.3f cell" % far)
	s = mk(); a = s.add_friend(1, 2); s.add_foes(3, 0.0, 2.6, 3, 1); run(s, 150); var eng := 0; for i in s.n: if s.foe[i] and s.alive[i] and s.tgt[i] >= 0: eng += 1
	var hp0 := 0.0; for i: int in alive_of(s, a): hp0 += s.hp[i]
	s.cmd_lift(a); var rel := true; for i in s.n: if s.foe[i] and s.tgt[i] >= 0: rel = false
	ok("T12-lift-in-melee", eng > 0 and rel, "engaged before lift %d" % eng); var d0 := 0.0; var c := 0
	for i in s.n: if s.foe[i] and s.alive[i]: d0 += s.d[i]; c += 1
	run(s, 60); var d1 := 0.0; for i in s.n: if s.foe[i] and s.alive[i]: d1 += s.d[i]
	ok("T12-line-opens", c > 0 and d1 < d0 - 0.2 * c, "mean advance %.2f" % ((d0 - d1) / maxi(c, 1))); var hp1 := 0.0; for i: int in alive_of(s, a): hp1 += s.hp[i]
	ok("T12-trial-no-damage-while-held", is_equal_approx(hp0, hp1)); s.cmd_drop(a, 2.0, 1.5); ok("T12-lands-at-once", s.squads[a].cell == 4 and s.st[alive_of(s, a)[0]] == Sim.St.IDLE)
	s = mk(); a = s.add_friend(0, 7); s.add_foes(3, 0.0, 6.0, 3, 1); var shots := 0; var first := -1
	for i in 200:
		s.step()
		for e: Array in s.events:
			if e[0] == Sim.Ev.SHOT: shots += 1; first = i if first < 0 else first
		s.events.clear()
	ok("T-archers-release-after-draw", shots >= 3 and first >= 45, "first arrow tick %d, shots %d" % [first, shots])
	s = mk(); s.add_foes(4, 0.0, 3.4, 3, 3); s.cmd_cavalry(2, 3); var hits := {}; var order := []
	for i in 200:
		s.step()
		for e: Array in s.events: if e[0] == Sim.Ev.HIT: order.append(i)
		s.events.clear()
	ok("T06-cavalry-hits-in-sequence", order.size() <= 9 and order.size() >= 6 and order[-1] > order[0], "hits %d over %d ticks" % [order.size(), order[-1] - order[0]]); ok("T06-cavalry-leaves", s.squads[-1].dead or s.squads[-1].m.is_empty())
	var least := 9.0; var pair := 9.0
	for col in 5:
		s = mk(col + 3); s.add_foes(5, 0.0, 5.0, 2, 1); s.add_foes(5, 0.8, 7.0, 2, 1); s.cmd_cavalry(col, 3)
		for i in 160:
			s.step(); s.events.clear()
			for p in s.n:
				if not s.alive[p] or s.st[p] != Sim.St.CHARGE: continue
				for q in s.n:
					if q != p and s.alive[q] and s.st[q] == Sim.St.CHARGE: pair = minf(pair, Vector2(s.x[p] - s.x[q], s.d[p] - s.d[q]).length())
					if s.alive[q] and s.kind[q] == 5: least = minf(least, Vector2(s.x[p] - s.x[q], s.d[p] - s.d[q]).length())
	ok("ANM-riders-apart", pair > 0.36, "closest riders %.2f cell" % pair); ok("ANM-cavalry-clears-giants", least > 0.45, "closest centres %.2f cell" % least)
	s = mk(); s.add_foes(3, 0.0, 0.4, 1, 1); s.add_foes(5, 1.5, 0.3, 1, 1); run(s, 120); ok("T07-gate", s.gate_hp == 1 and s.gate_leaks == 2, "gate %d" % s.gate_hp)
	var cf2: Dictionary = conf.duplicate(true); cf2.gate_hp = 9; ok("REQ-021-gate-configurable", Sim.new(cf2, 1).gate_hp == 9)
	var H := []
	for k in 2:
		s = mk(77); s.add_friend(0, 5); s.add_friend(1, 2); s.add_friend(0, 6); for j in 5: s.add_foes(3 + j % 3, -1.6 + j * 0.8, 4.0 + j, 3, 2 if j % 3 != 2 else 1)
		var h := []
		for t in 1800:
			if t == 200: s.cmd_lift(0); s.cmd_drop(0, s.cell_x(6), s.cell_d(6))
			if t == 400: s.cmd_cavalry(3)
			s.step(); s.events.clear(); if t % 60 == 0: h.append(s.state_hash())
		H.append(h)
	ok("T08-determinism", H[0] == H[1], "%d hashes equal" % H[0].size())
	s = mk(5); s.gate_infinite = true; for j in 14: s.add_foes(3 + j % 2, [-2.0, -0.7, 0.7, 2.0][j % 4], 3.0 + (j / 4) * 1.5, 3, 3)
	s.add_friend(1, 1, 2); s.add_friend(1, 3, 2); var worst := 0; var samples := 0; var sumo := 0
	for t in 900:
		s.step(); s.events.clear()
		if t % 30 == 0 and t > 60:
			var o := 0
			for i in s.n:
				if s.alive[i]:
					for j in range(i + 1, s.n): if s.alive[j] and Vector2(s.x[i] - s.x[j], s.d[i] - s.d[j]).length() < 0.6 * (float(s.K[s.kind[i]].radius) + float(s.K[s.kind[j]].radius)): o += 1
			worst = maxi(worst, o); sumo += o; samples += 1
	ok("ANM-interpenetration", worst <= 4, "worst %d pairs, mean %.2f" % [worst, sumo / float(samples)]); _save_tests(); print("TOTAL %d FAILED %d" % [total, fails]); quit(1 if fails else 0)

func _save_tests() -> void:
	var a := SaveData.load_from(""); a.set_best_kills("normal", 40); a.body.progress.unlocked = ["A01"]; a.body.settings = {"sound": false}; var t := a.pack(); var b := SaveData.load_from(t)
	ok("W07-round-trip", b.status == "ok" and b.best_kills("normal") == 40 and int(b.body.rev) == 1 and b.body.settings.sound == false)
	ok("W07-damaged-detected", SaveData.load_from(t.replace("40", "99")).status == "damaged" and SaveData.load_from(t.left(50)).status == "damaged" and SaveData.load_from("[]").status == "damaged")
	var n := JSON.stringify({"schema": 99, "sum": "x", "body": "{}"}); var f := SaveData.load_from(n); f.set_best_kills("normal", 5); ok("W07-newer-save-untouched", f.status == "newer" and f.pack() == n)
	b.set_best_kills("normal", 30); b.set_best_kills("dense", 70); b.body.progress.unlocked = ["B01"]; b.body.settings = {"sound": true}; b.body.updated_at = int(a.body.updated_at) + 10
	var m := SaveData.merge(a, b); var w := SaveData.merge(b, a); ok("W09-merge-keeps-progress", m.best_kills("normal") == 40 and m.best_kills("dense") == 70 and m.body.progress.unlocked == ["A01", "B01"] and m.body.settings.sound == true and m.envelope() == w.envelope())
