class_name Bot extends RefCounted
## Scripted players for balance checks and recordings. They only use the commands a person has, at most one every `pace` seconds.
var plan: String; var pace := 0.6; var next := 1.0; var works := false; var far := 1
const PLAN := {
	"idle": {},
	"control": {"keep": ["hero", "ice", "thunder", "tornado"]},   # A: slow and chain
	"burst": {"keep": ["hero", "arcane", "fire", "tornado"]},     # A: pierce and burn
	"line": {"keep": ["archer", "guard", "cavalry"]},             # B: merged archers behind shields
	"siege": {"keep": ["catapult", "guard", "cavalry"]},          # B: stone throwers behind shields
	"careless": {"keep": ["hero", "archer", "guard", "ice", "fire"], "still": true}, # never repositions
	"rush": {}, "plan": {}} # C: everything down the middle at once; save up, then strike where the wall is thin
func _init(p: String, pace_ := 0.6) -> void: plan = p; pace = pace_

func _mine(b: Battle, k: int) -> Array:
	return b.sim.mine.filter(func(q: int) -> bool: var s: Dictionary = b.sim.squads[q]; return not s.dead and s.kind == k)
## Enemy weight per column; near enemies count more.
func _danger(b: Battle) -> Array:
	var w := [0.0, 0.0, 0.0, 0.0, 0.0]; var s := b.sim
	for i in s.n:
		if s.foe[i] and s.alive[i]: w[clampi(int(floor(s.x[i] + 2.5)), 0, 4)] += s.hp[i] / (2.0 + maxf(s.d[i], 0.0))
	return w
func _move(b: Battle, q: int, c: int) -> void:
	if b.lift(q): b.drop(q, b.sim.cell_x(c), b.sim.cell_d(c))

func step(b: Battle) -> void:
	if works and b.ripe() >= 0: b.promote(b.ripe(), plan == "siege")
	if not b.offer.is_empty(): b.pick(0); return # the clock stands still until a choice is made
	if plan == "idle" or b.clock() < next: return
	if b.charge >= 1.0 and b.sim.live_foe > (0 if b is Siege else 8): b.cast()
	if b is Siege: next = b.clock() + pace; _attack(b); return
	if not b.boss.is_empty() and not b.boss.cells.is_empty() and not b.boss.thrown and plan != "careless": # step out from under the stones
		for c: int in b.boss.cells:
			var q := b.sim.squad_at(c); var free := range(10).filter(func(k: int) -> bool: return b.sim.squad_at(k) < 0 and not k in b.boss.cells); free.sort_custom(func(m: int, k: int) -> bool: return absi(m % 5 - c % 5) * 2 + absi(m / 5 - c / 5) < absi(k % 5 - c % 5) * 2 + absi(k / 5 - c / 5))
			if q >= 0 and not free.is_empty(): next = b.clock() + 0.25; _move(b, q, free[0]); return
	if b.builds() and not plan in ["careless"] and works and b.labour >= 1.0 and b.clock() > 4.0: # stakes where the crowd comes, oil behind them if something can light it, a pit for a giant
		var s_ := b.sim; var where := [0.0, 0.0, 0.0, 0.0, 0.0]; var big := -1; var lit := s_.mine.any(func(q: int) -> bool: return not s_.squads[q].dead and (s_.squads[q].kind == Sim.Kind.CATAPULT or s_.squads[q].get("el", -1) == Sim.El.FIRE))
		for i in s_.n:
			if s_.foe[i] and s_.alive[i] and s_.d[i] > 5.5 and s_.d[i] < 11.0:
				where[clampi(int(floor(s_.x[i] + 2.5)), 0, 4)] += s_.hp[i]; if s_.kind[i] == Sim.Kind.GIANT: big = clampi(int(floor(s_.x[i] + 2.5)), 0, 4)
		if where.max() > 90.0:
			var c: int = where.find(where.max()); next = b.clock() + pace * 0.5
			for w: Dictionary in s_.works: # a crowd held up by stakes stands in oil
				if lit and w.kind == Sim.STAKES and w.d < 7.5 and b.build(Sim.OIL, Sim.road_at(w.x, w.d + 1.0)) == "": return
			if big >= 0 and b.build(Sim.PIT, big + 5) == "": return
			if not s_.works.any(func(w: Dictionary) -> bool: return w.kind == Sim.STAKES) and b.build(Sim.STAKES, c + 5 * far) == "": return
	next = b.clock() + pace; var P: Dictionary = PLAN[plan]; var w := _danger(b); var hot := w.find(w.max()); var s := b.sim
	for h: Dictionary in b.hand.duplicate():
		var card: String = h.card
		if not card in P.keep: b.discard(h.uid); return
		if card == "cavalry":
			var near := 0
			for i in s.n: if s.foe[i] and s.alive[i] and s.d[i] < 6.5 and absf(s.x[i] - hot + 2) < 0.7: near += 1 if s.K[s.kind[i]].hp < 100 else 4
			if near >= 4: b.play(h.uid, -1, hot); return
		elif card == "tornado":
			for i in s.n: if s.foe[i] and s.alive[i] and s.d[i] < 2.5: b.play(h.uid, -1, clampi(int(floor(s.x[i] + 2.5)), 0, 4)); return
		elif Battle.UNIT.has(card):
			var base := 0 if card == "guard" else 5; var order := [hot, 2, 1, 3, 0, 4]
			if works: # an eye for the ground: the best free cell for this kind
				var best := -1; var bv := -99.0
				for c in 10:
					var v := _worth(b, Battle.UNIT[card], c, hot, w); if s.squad_at(c) < 0 and v > bv and b.why_not(card, c, -1) == "": bv = v; best = c
				if best >= 0 and b.play(h.uid, best, -1) == "": return
			for c: int in order: if s.squad_at(base + c) < 0 and b.play(h.uid, base + c, -1) == "": return
			if card != "catapult":
				for c: int in order: if s.squad_at(5 - base + c) < 0 and b.play(h.uid, 5 - base + c, -1) == "": return
			for q: int in _mine(b, Battle.UNIT[card]): if s.wounded(q) and b.play(h.uid, s.squads[q].cell, -1) == "": return
		else:
			for same in [true, false]: # finish one archer before starting another
				for q: int in _mine(b, Sim.Kind.HERO):
					if (s.squads[q].el == Battle.EL[card]) == same and b.play(h.uid, s.squads[q].cell, -1) == "": return
	if P.has("still"): return
	for k: int in [Sim.Kind.ARCHER, Sim.Kind.GUARD]: # merge equal small squads; keep two shield squads apart
		var l := _mine(b, k).filter(func(q: int) -> bool: return s.squads[q].tier == 1)
		if l.size() >= (2 if k == Sim.Kind.ARCHER else 3): _move(b, l[1], s.squads[l[0]].cell); return
	for k: int in [Sim.Kind.HERO, Sim.Kind.ARCHER, Sim.Kind.GUARD]:
		var l := _mine(b, k); var reach := 1.3 if k != Sim.Kind.GUARD else 0.6
		if l.is_empty() or w.max() <= 0.0: continue
		var cover := w.duplicate() # send the least useful squad to the least covered column
		for q: int in l:
			for c in 5: if absf(c - s.cell_x(s.squads[q].cell) - 2) <= reach: cover[c] *= 0.35
		var to: int = cover.find(cover.max()); var worst := -1; var wv := 1e9
		if l.any(func(q: int) -> bool: return absf(to - s.cell_x(s.squads[q].cell) - 2) <= reach * 0.6): continue
		for q: int in l: var v: float = w[s.squads[q].cell % 5]; if v < wv: wv = v; worst = q
		var c := (0 if k == Sim.Kind.GUARD else 5) + to
		if worst >= 0 and w[to] > wv * 1.5 + 1.0 and s.squad_at(c) < 0: _move(b, worst, c); return

func _worth(b: Battle, kind: int, c: int, hot: int, w: Array) -> float:
	var s := b.sim; var shield := kind == Sim.Kind.GUARD; var g: int = s.soil[c]; var v: float = -0.6 * [hot, 2, 1, 3, 0, 4].find(c % 5) + (4.0 if (c < 5) == shield else 0.0)
	if g == Sim.Soil.HILL and not shield: v += 1.5
	elif g == Sim.Soil.WELL: v += 0.5 if shield else 0.2
	elif g == Sim.Soil.RUBBLE: v -= 1.2 if not shield else 0.6
	for o in [-1, 1]:
		var q: int = s.squad_at(c + o) if c + o >= 0 and c + o < 10 and (c + o) / 5 == c / 5 else -1
		if q >= 0 and shield and s.squads[q].kind == Sim.Kind.GUARD: v += 0.8
	if c >= 5 and not shield: var q := s.squad_at(c - 5); if q >= 0 and s.squads[q].kind == Sim.Kind.GUARD: v += 0.8
	return v
## Attack mode. A push needs enough orders saved to send two squads together.
var pushing := 0; var lane := 2
func _attack(b: Siege) -> void:
	if plan == "rush":
		for h: Dictionary in b.hand: if b.play(h.uid, 7, 2) == "": return
		return
	var s := b.sim; var guard := [0.0, 0.0, 0.0, 0.0, 0.0]
	for i in s.n:
		if not s.foe[i] and s.alive[i]: for c in 5: guard[c] += (1.0 if s.kind[i] != Sim.Kind.CATAPULT else 3.0) * s.hp[i] / 40.0 * maxf(0.0, 1.6 - absf(s.x[i] - c + 2.0))
	if pushing <= 0:
		if b.power < 8.0: return
		pushing = 3; lane = guard.find(guard.min())
	var worst := -1; var wv := 0.0
	for q: int in s.mine: if not s.squads[q].dead and s.squads[q].cell >= 0: var v: float = s.squads[q].m.size() * (1.0 if s.squads[q].kind == Sim.Kind.ARCHER else 0.7) + (4.0 if s.squads[q].kind in [Sim.Kind.CATAPULT, Sim.Kind.HERO] else 0.0) - absf(s.squads[q].cell % 5 - lane); if v > wv: wv = v; worst = s.squads[q].cell
	var marching := 0
	for i in s.n: if s.foe[i] and s.alive[i] and absf(s.x[i] - lane + 2.0) < 0.75: marching += 1
	for want: Array in [["giant", "general"], ["axe", "light"], ["rocks"], ["drum"]]:
		for h: Dictionary in b.hand.duplicate():
			if not h.card in want or h.card == "drum" and marching < 5 or h.card == "rocks" and worst < 0: continue
			if b.play(h.uid, worst, lane) == "": pushing -= 1; return
	if b.power < 2.0 or b.power >= 9.5: pushing = 0
