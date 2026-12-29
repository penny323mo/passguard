extends SceneTree
## ANM-02, 03, 04, 05, 07 and 08 measured in whole battles, with the same animation state the picture uses.
const DT := 1.0 / 60.0
var conf: Dictionary; var stages: Dictionary; var fails := 0; var total := 0; var assets: Array
func ok(id: String, c: bool, note := "") -> void: total += 1; fails += int(not c); print(("PASS " if c else "FAIL ") + id + "  " + note)
func _init() -> void:
	conf = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")); stages = JSON.parse_string(FileAccess.get_file_as_string("res://data/stages.json")); assets = UnitAssets.all()
	# ANM-02: the frame that strikes in the clip and the moment the rules strike
	var worst := 0.0; var who := ""
	for k in assets.size():
		if assets[k] == null or k >= Sim.NAMES.size(): continue # the villager lives in the other mode, with its own numbers
		var P: Dictionary = conf.kinds[Sim.NAMES[k]]; var e: Dictionary = assets[k].clips.attack.events
		for w: String in ["release", "contact"]:
			if P.has(w) and e.has(w): var gap := absf(float(P[w]) - float(e[w])); if gap >= worst: worst = gap; who = Sim.NAMES[k]
	ok("ANM-02-clip-and-rule", worst <= DT, "largest gap %.1f ms (%s)" % [worst * 1000.0, who])
	# ANM-05: a front place falls empty while nobody is near
	var b := Battle.new(conf, "A01", {"mode": "A", "gate": 5, "seed": 5, "due": 20, "start": [["guard", "F3"]], "hand": [], "waves": [{"t": 60, "foes": [["light", 5, 1, 1]]}]}); var s := b.sim
	for c in [1]: var q := s.add_friend(Sim.Kind.GUARD, c); s.cmd_lift(q); s.cmd_drop(q, s.cell_x(2), s.cell_d(2))
	for i in 180: b.step()
	var slow := 0.0; var tried := 0
	for sl in 3:
		var id := s.squad_at(2); var dead := -1
		for i: int in s.squads[id].m: if s.alive[i] and s.slot[i] == sl: dead = i
		if dead < 0: continue
		tried += 1; var men: Array = s.squads[id].m.filter(func(i: int) -> bool: return s.alive[i] and i != dead); s.hurt(dead, 999, 0, 0, 0); var took := 9.0
		for t in 60:
			b.step()
			if men.any(func(i: int) -> bool: return s.st[i] == Sim.St.MOVE): took = (t + 1) * DT; break
		slow = maxf(slow, took)
		for i in 120: b.step()
	ok("ANM-05-gap-refilled", tried == 3 and slow <= 0.6, "%d gaps, slowest start %.2f s" % [tried, slow])
	for job: Array in [["A06", "control"], ["B04", "siege"], ["B06", "line"]]: battle(job[0], job[1])
	print("LIVE %d FAILED %d" % [total, fails]); quit(mini(fails, 100))
func battle(id: String, plan: String) -> void:
	var b := Battle.new(conf, id, stages[id]); var s := b.sim; var bot := Bot.new(plan); var an := AnimState.new(assets)
	var crowded := 0; var looks := 0; var most := 0; var where := ""; var over := {}; var long := 0; var pair := ""; var deaths := []; var twins := 0; var close_deaths := 0; var late := 0; var hits := 0; var hp := PackedFloat32Array(); hp.resize(Sim.MAXU); var gens := PackedInt32Array(); gens.resize(Sim.MAXU)
	while b.out == Battle.Out.RUN and b.clock() < 240.0:
		bot.step(b)
		for i in s.n: hp[i] = s.hp[i]; gens[i] = s.gen[i] if s.alive[i] else -1
		b.step(); s.events.clear(); b.events.clear()
		for i in s.n: if s.used[i]: an.update(s, i, DT)
		for i in s.n: # ANM-07: whoever loses health lights up in the same step, so in the next picture
			if gens[i] == s.gen[i] and s.used[i] and s.hp[i] < hp[i] - 0.01: hits += 1; late += int(s.flash[i] < 0.8)
		for i in s.n: # ANM-08: two who fall together and side by side
			if s.used[i] and s.st[i] == Sim.St.DEAD and gens[i] == s.gen[i]: # died in this step
				for o: Array in deaths:
					if s.tick - o[0] <= 2 and Vector2(s.x[i] - o[1], s.d[i] - o[2]).length() < 0.75: close_deaths += 1; twins += int(o[3] == s.var_a[i])
				deaths.append([s.tick, s.x[i], s.d[i], s.var_a[i], s.kind[i]])
		while deaths.size() > 60: deaths.pop_front()
		# ANM-04: centres of two living soldiers on top of each other (closer than a quarter of their shoulder room)
		var now := {}
		for i in s.n:
			if not s.alive[i] or s.st[i] == Sim.St.LIFT: continue
			for j in range(i + 1, s.n):
				if s.alive[j] and s.st[j] != Sim.St.LIFT and absf(s.x[i] - s.x[j]) < 0.2 and absf(s.d[i] - s.d[j]) < 0.2:
					var m: float = (s.K[s.kind[i]].radius + s.K[s.kind[j]].radius) * 0.5
					if Vector2(s.x[i] - s.x[j], s.d[i] - s.d[j]).length() < m: var key := i * 1000 + j; now[key] = int(over.get(key, 0)) + 1; if now[key] > long: long = now[key]; pair = "%s %d and %s %d at %.1f s, states %d %d" % [Sim.NAMES[s.kind[i]], i, Sim.NAMES[s.kind[j]], j, b.clock(), s.st[i], s.st[j]]
		over = now
		# ANM-03: nine men, one clip, how many within one 30 Hz sample of each other
		if s.tick % 6: continue
		for q: int in s.mine:
			var Q: Dictionary = s.squads[q]
			if Q.dead or Q.tier != 2: continue
			var by := {}
			for i: int in Q.m:
				if s.alive[i] and an.clip[i] in ["walk", "idle", "brace"]: by.get_or_add(an.clip[i], []).append(an.row[i])
			for c: String in by:
				var L: float = assets[s.kind[Q.m[0]]].clips[c].frames - 1; var r: Array = by[c]; if r.size() < 4: continue
				var top := 0
				for a: float in r: var n := 0; for z: float in r: n += int(fposmod(z - a, L) <= 1.0); top = maxi(top, n)
				looks += 1; crowded += int(top > 3); if top > most: most = top; where = "%s %s at %.1f s" % [Sim.NAMES[s.kind[Q.m[0]]], c, b.clock()]
	if looks > 0: ok("ANM-03-%s" % id, crowded == 0, "%d of %d looks have more than three in step, most %d (%s)" % [crowded, looks, most, where])
	ok("ANM-04-%s" % id, long * DT <= 0.2, "longest overlap %.2f s (%s)" % [long * DT, pair])
	ok("ANM-07-%s" % id, hits > 50 and late == 0, "%d hits, %d without a reaction in the next picture" % [hits, late])
	ok("ANM-08-%s" % id, twins == 0, "%d neighbours fell together, %d in the same way" % [close_deaths, twins])
