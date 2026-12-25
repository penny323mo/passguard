class_name Bot extends RefCounted
## Scripted players for balance checks and recordings. They only use the commands a person has, at most one every `pace` seconds.
var plan: String; var pace := 0.6; var next := 1.0
const PLAN := {
	"idle": {},
	"control": {"keep": ["hero", "ice", "thunder", "tornado"]},   # A: slow and chain
	"burst": {"keep": ["hero", "arcane", "fire", "tornado"]},     # A: pierce and burn
	"line": {"keep": ["archer", "guard", "cavalry"]},             # B: merged archers behind shields
	"siege": {"keep": ["catapult", "guard", "cavalry"]},          # B: stone throwers behind shields
	"careless": {"keep": ["hero", "archer", "guard", "ice", "fire"], "still": true}} # never repositions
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
	if plan == "idle" or b.clock() < next: return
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
			for c: int in order: if b.play(h.uid, base + c, -1) == "": return
			if card != "catapult":
				for c: int in order: if b.play(h.uid, 5 - base + c, -1) == "": return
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
