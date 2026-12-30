class_name Sim extends RefCounted
## Fixed 60 Hz battle simulation. Holds no nodes. Depth d is the distance from the gate line; world z = -d.

enum Kind { ARCHER, GUARD, LANCER, LIGHT, AXE, GIANT, GENERAL, HERO, CATAPULT, PEASANT } ## the last one only in Realm
enum St { IDLE, MOVE, ATTACK, HIT, LIFT, BRACE, BLOCK, DEAD, CHARGE }
enum Ev { SHOT, HIT, DEATH, GATE, STEEL, SLAM, MERGE, DROP, LIFT, CHARGE, REFUSE, ICE, ZAP, FIRE, BURN, ARCANE, VORTEX, BOOM, WARN, SWEEP, ENCHANT, THROW, DRUM, MEND, RAIN, DREAD, BUILD, BREAK, KINDLE, FALLIN, BOND, PROMOTE, SALLY, RECALL, SPOIL, ART, PLUNGE }
enum El { NONE = -1, ICE, THUNDER, FIRE, ARCANE }
const NAMES: Array[String] = ["archer", "guard", "lancer", "light", "axe", "giant", "general", "hero", "catapult"]
const MAXU := 420; var veil := PackedByteArray() ## 1: the other side cannot see this man (only the strategy mode uses it)
const DT := 1.0 / 60.0
var GX := 24          # spatial grid, 0.6 cell; the open country of the hero story is wider
var GD := 52
var GO := 7.2         # how far it reaches to each side
const GS := 0.6
const CORPSE := 2.0
## On the bridge (PG-REQ-210) a man who is struck sideways at its edge goes over the wall into the river. Giants and commanders stand firm.
const SPLASH := 0.8; const SPAN_FROM := 5.2
var brink := false; var sunk := PackedByteArray() ## sunk: 1 falls to the left, 2 to the right
func _over(i: int, edge: float, way: float) -> bool:
	if not brink or not alive[i] or d[i] < SPAN_FROM or absf(x[i]) < edge or signf(x[i]) != way or kind[i] in [Kind.GIANT, Kind.GENERAL, Kind.CATAPULT]: return false
	sunk[i] = 2 if way > 0.0 else 1; alive[i] = 0; _state(i, St.DEAD); kx[i] = 0.0; kd[i] = 0.0; events.append([Ev.DEATH, x[i], d[i], kind[i], int(foe[i])])
	if foe[i]: kills += 1; last_dead = Vector2(x[i], d[i])
	return true

var tick := 0
var n := 0                                   # high-water mark of unit slots
var alive := PackedByteArray(); var used := PackedByteArray()
var kind := PackedInt32Array(); var foe := PackedByteArray(); var squad := PackedInt32Array(); var slot := PackedInt32Array()
var x := PackedFloat32Array(); var d := PackedFloat32Array(); var px := PackedFloat32Array(); var pd := PackedFloat32Array()
var yaw := PackedFloat32Array(); var pyaw := PackedFloat32Array(); var hp := PackedFloat32Array()
var st := PackedInt32Array(); var st_t := PackedFloat32Array(); var cd := PackedFloat32Array(); var tgt := PackedInt32Array()
var fired := PackedByteArray(); var home := PackedFloat32Array(); var spd := PackedFloat32Array(); var gen := PackedInt32Array()
var flash := PackedFloat32Array(); var kx := PackedFloat32Array(); var kd := PackedFloat32Array(); var delay := PackedFloat32Array()
var var_a := PackedInt32Array()              # way of falling: % 3 = motion, / 3 = how much later it starts (looks only)
var engaged := PackedInt32Array()            # attackers on each friendly
var squads: Array = []                       # Dictionary per squad
var proj: Array = []                         # {x0,d0,x1,d1,t,dur,tgt,gen,dmg}
var events: Array = []                       # [type, x, d, extra]; drained by the view
var slow_t := PackedFloat32Array(); var slow_k := PackedFloat32Array()      # ice
var burn_n := PackedInt32Array(); var burn_t := PackedFloat32Array(); var burn_d := PackedFloat32Array() # fire
var bolts: Array = []                        # arcane arrows: {x,d,vx,vd,t,left,mult,vol}
var zaps: Array = []                         # pending lightning jumps: {t,x,d,dmg,mults,hit}
var stones: Array = []                       # catapult shots: {x0,d0,x1,d1,t,dur}
var frail := 1.0; var blaze := 1.0           # expedition relics: blows on chilled enemies, heat of fire
var lord := -1                               # the warlord: drawn larger
var rain: Array = []                         # arrow storm: {col,t,n,foe}
var vortex: Array = []                       # tornado: {col,t,hit}
var last_dead := Vector2.ZERO
var works: Array = []                        # what the player built on the road: {kind,x,d,hp,t,lit,left}
var gate_hp := 5
var gate_leaks := 0
var kills := 0
var live_foe := 0
var live_friend := 0
var gate_infinite := false
var even := false ## both sides jostle and choose their man by the same rule; in the other modes the defenders stand firmer and closer
var rim := 3.1                               # half the width a blow may throw a man
var us_last := 0.0
var rng_state := 12345
var K: Array = []                            # kind parameters
var cfg: Dictionary
var head := PackedInt32Array(); var nxt := PackedInt32Array()
var free: Array[int] = []
var mine: Array[int] = []                    # ids of living friendly squads

func _init(conf: Dictionary, seed_ := 12345) -> void:
	cfg = conf; rng_state = seed_; gate_hp = int(conf.gate_hp)
	for k in NAMES: K.append(conf.kinds[k])
	for a in [alive, used, foe, fired, sunk, veil]: a.resize(MAXU)
	for a in [kind, squad, slot, st, tgt, gen, var_a, engaged, nxt]: a.resize(MAXU)
	for a in [x, d, px, pd, yaw, pyaw, hp, st_t, cd, home, spd, flash, kx, kd, delay, slow_t, slow_k, burn_t, burn_d]: a.resize(MAXU)
	burn_n.resize(MAXU); head.resize(GX * GD)

func rnd() -> float:
	rng_state = (rng_state * 1103515245 + 12345) & 0x7fffffff
	return float((rng_state >> 8) & 0xffff) / 65536.0

func cell_x(c: int) -> float: return float(c % 5) - 2.0
func cell_d(c: int) -> float: return 1.5 if c < 5 else 0.5
func cell_at(wx: float, wd: float) -> int:
	if wd < -0.25 or wd > 2.25 or absf(wx) > 2.75: return -1
	return clampi(int(floor(wx + 2.5)), 0, 4) + (0 if wd > 1.0 else 5)

func slot_off(tier: int, s: int) -> Vector2:
	var sp: float = cfg.trial.spacing_view
	if tier == 0: return Vector2.ZERO        # one archer or one machine
	if tier == 1: return [Vector2(0, 0.10), Vector2(-0.30, -0.08), Vector2(0.30, -0.08)][s]
	return Vector2((s % 3 - 1) * sp, (1 - s / 3) * sp)

func spawn(k: int, is_foe: bool, ux: float, ud: float, sq: int, sl: int) -> int:
	var i: int = free.pop_back() if not free.is_empty() else n
	if i == n:
		if n >= MAXU: return -1
		n += 1
	sunk[i] = 0; used[i] = 1; alive[i] = 1; kind[i] = k; foe[i] = 1 if is_foe else 0; squad[i] = sq; slot[i] = sl
	x[i] = ux; d[i] = ud; px[i] = ux; pd[i] = ud; yaw[i] = 0.0 if is_foe else PI; pyaw[i] = yaw[i]; hp[i] = K[k].hp
	st[i] = St.IDLE; st_t[i] = rnd() * 2.0; cd[i] = rnd() * 0.3; tgt[i] = -1; fired[i] = 0; home[i] = ux; gen[i] += 1
	spd[i] = float(K[k].speed) * (0.96 + 0.08 * rnd()); flash[i] = 0; kx[i] = 0; kd[i] = 0; delay[i] = 0.1 * rnd(); var_a[i] = int(rnd() * 3.0); engaged[i] = 0; slow_t[i] = 0; burn_n[i] = 0
	return i

func add_friend(k: int, c: int, tier := 1) -> int:
	if squad_at(c) >= 0: return -1
	if k == Kind.HERO or k == Kind.CATAPULT: tier = 0
	var id := squads.size(); var m: Array[int] = []
	for s in [1, 3, 9][tier]:
		var o := slot_off(tier, s); m.append(spawn(k, false, cell_x(c) + o.x, cell_d(c) + o.y, id, s))
	squads.append({"foe": false, "kind": k, "tier": tier, "cell": c, "m": m, "lift": false, "lift_t": 0.0, "lx": 0.0, "ld": 0.0, "cd": 0.3, "form": 0.0, "vol": 0.0, "dead": false, "el": El.NONE, "etier": 0, "origin": c})
	mine.append(id); return id

func add_foes(k: int, cx: float, dep: float, cols: int, rows: int) -> int:
	return add_wave(k, cx, dep, cols, rows).size()
func add_wave(k: int, cx: float, dep: float, cols: int, rows: int) -> Array[int]:
	var id := -1; var m: Array[int] = []; var sp := 0.44 if k < Kind.GIANT else 0.92
	for r in rows:
		for c in cols:
			var i := spawn(k, true, cx + (c - (cols - 1) * 0.5) * sp + (rnd() - 0.5) * 0.05, dep + r * sp * 1.05 + (rnd() - 0.5) * 0.06, id, r * cols + c)
			if i >= 0: m.append(i)
	return m

func squad_at(c: int, except := -1) -> int:
	for i in mine:
		var s: Dictionary = squads[i]
		if not s.dead and i != except and s.cell == c and not s.lift: return i
	return -1

func friend_squad_near(wx: float, wd: float) -> int:
	return squad_at(cell_at(wx, wd))

# ---------------------------------------------------------------- commands
func cmd_lift(id: int) -> bool:
	var s: Dictionary = squads[id]
	if s.foe or s.dead or s.lift or out_now(s): return false
	s.lift = true; s.lift_t = 0.0; s.lx = cell_x(s.cell); s.ld = cell_d(s.cell); s.origin = s.cell
	for i: int in s.m:
		if alive[i]: _state(i, St.LIFT); tgt[i] = -1; engaged[i] = 0
	for j in n:                                  # attackers lose the squad at once
		if foe[j] and alive[j] and tgt[j] >= 0 and squad[tgt[j]] == id: tgt[j] = -1
	events.append([Ev.LIFT, s.lx, s.ld, id]); return true

func cmd_drag(id: int, wx: float, wd: float) -> void:
	var s: Dictionary = squads[id]
	if s.lift: s.lx = clampf(wx, -2.9, 2.9); s.ld = clampf(wd, -0.3, 6.0)

## Returns: 0 returned to origin, 1 moved, 2 merged, 3 swapped
func cmd_drop(id: int, wx: float, wd: float) -> int:
	var s: Dictionary = squads[id]
	if not s.lift: return 0
	s.lift = false; var c := cell_at(wx, wd); var o := squad_at(c, id) if c >= 0 else -1; var res := 1
	if s.dead: return 0
	if c < 0 and why_not_sally(id, wx, wd) == "": c = s.origin; res = 4
	elif c < 0: c = s.origin; res = 0; events.append([Ev.REFUSE, wx, wd, 0])
	elif s.kind == Kind.CATAPULT and c < 5: c = s.origin; res = 0; events.append([Ev.REFUSE, wx, wd, 0])
	elif o >= 0 and squads[o].kind == Kind.CATAPULT and s.origin < 5: c = s.origin; res = 0; events.append([Ev.REFUSE, wx, wd, 0])
	elif o >= 0:
		var t: Dictionary = squads[o]
		if t.kind == s.kind and t.tier == 1 and s.tier == 1 and s.kind in [Kind.ARCHER, Kind.GUARD]: _merge(id, o); return 2
		t.cell = s.origin; t.form = 0.5; res = 3
	s.cell = c; s.form = 0.0
	for i: int in s.m:
		if alive[i]: _state(i, St.IDLE); var q := slot_off(s.tier, slot[i]); s.lx = cell_x(c); s.ld = cell_d(c); x[i] = s.lx + q.x; d[i] = s.ld + q.y; px[i] = x[i]; pd[i] = d[i]
	if res == 4: s.ox = clampf(wx, -2.0, 2.0); s.od = clampf(wd, float(cfg.sally.near), float(cfg.sally.far)); s.out_t = float(cfg.sally.time); events.append([Ev.SALLY, s.ox, s.od, id]); return res
	events.append([Ev.DROP, cell_x(c), cell_d(c), id]); return res

# ---------------------------------------------------------------- a sally: one squad at a time runs out to fight on the road, and comes home by itself (PG-REQ-166)
static func out_now(s: Dictionary) -> bool: return float(s.get("out_t", 0.0)) > 0.0
func sallied() -> int: # the squad that is out
	for id in mine: if not squads[id].dead and out_now(squads[id]): return id
	return -1
func why_not_sally(id: int, wx: float, wd: float) -> String:
	var s: Dictionary = squads[id]
	if not bonded or absf(wx) > 2.6 or wd < float(cfg.sally.near) - 0.4 or wd > float(cfg.sally.far) + 0.6: return "move"
	if s.kind == Kind.CATAPULT: return "sally_kind"
	if sallied() >= 0: return "sally_one"
	return "sally_rest" if float(s.get("rest", 0.0)) > 0.0 else ""
func cmd_recall(id: int) -> void: squads[id].out_t = 0.0; squads[id].rest = float(cfg.sally.rest); events.append([Ev.RECALL, squads[id].ox, squads[id].od, id])
func post(s: Dictionary) -> Vector2: return Vector2(s.ox, s.od) if out_now(s) else Vector2(cell_x(s.cell), cell_d(s.cell)) ## where the squad is to stand

func _merge(a: int, b: int) -> void:
	var s: Dictionary = squads[a]; var t: Dictionary = squads[b]; var mx: float = K[t.kind].hp; var tot := 0.0; var m: Array[int] = []
	for i: int in t.m + s.m:
		if alive[i]: tot += hp[i]; m.append(i)
	var each := maxf(1.0, floorf(mx * tot / (6.0 * mx)))
	for j in 3: # reinforcements walk in from behind
		var i := spawn(t.kind, false, cell_x(t.cell) + (j - 1) * 0.3, cell_d(t.cell) - 0.75, b, 0)
		if i >= 0: hp[i] = each; m.append(i)
	t.tier = 2; t.cd = maxf(t.cd, s.cd); t.form = float(cfg.merge_time); s.dead = true; s.m = [] as Array[int]
	var left: Array[int] = []; left.assign(m); var out: Array[int] = []
	for sl in 9:                                 # nearest unit to each place, front rank first
		if left.is_empty(): break
		var o := slot_off(2, sl); var bx: float = cell_x(t.cell) + o.x; var bd: float = cell_d(t.cell) + o.y; var bi := -1; var bv := 1e9
		for i in left:
			var v := (x[i] - bx) ** 2 + (d[i] - bd) ** 2
			if v < bv: bv = v; bi = i
		left.erase(bi); slot[bi] = sl; squad[bi] = b; out.append(bi)
		if st[bi] == St.LIFT: _state(bi, St.MOVE)
	t.m = out; events.append([Ev.MERGE, cell_x(t.cell), cell_d(t.cell), b])

func cmd_cavalry(col: int, count := 3) -> void:
	var id := squads.size(); var m: Array[int] = []
	for j in count:
		var i := spawn(Kind.LANCER, false, float(col) - 2.0 + (j - (count - 1) * 0.5) * 0.52, 3.0 - (0.45 if j != count / 2 else 0.0), id, j)
		_state(i, St.CHARGE); m.append(i)
	squads.append({"foe": false, "kind": Kind.LANCER, "tier": 1, "cell": -9, "m": m, "lift": false, "dead": false, "hit": {}, "cd": 0.0, "form": 0.0, "origin": -9, "lift_t": 0.0}); mine.append(id)
	events.append([Ev.CHARGE, float(col) - 2.0, 2.9, id])

func cmd_enchant(id: int, el: int) -> bool:
	var s: Dictionary = squads[id]
	if s.dead or s.kind != Kind.HERO or s.etier >= 2 or s.el != El.NONE and s.el != el: return false
	s.el = el; s.etier += 1
	for i: int in s.m: events.append([Ev.ENCHANT, x[i], d[i], el, s.etier, i])
	return true

## Fills every empty place of a squad with a fresh man from behind and heals the rest.
func cmd_reinforce(id: int) -> void:
	var s: Dictionary = squads[id]; var want: int = [1, 3, 9][s.tier]; var have := {}
	for i: int in s.m:
		if alive[i]: hp[i] = K[s.kind].hp; have[slot[i]] = true
	for sl in want:
		if not have.has(sl): var o := slot_off(s.tier, sl); var i := spawn(s.kind, false, cell_x(s.cell) + o.x, cell_d(s.cell) - 0.6, id, sl); if i >= 0: s.m.append(i)
	s.form = float(cfg.merge_time); events.append([Ev.MERGE, cell_x(s.cell), cell_d(s.cell), id])
func wounded(id: int) -> bool:
	var s: Dictionary = squads[id]; var up := 0
	for i: int in s.m: if alive[i]: up += int(hp[i] >= K[s.kind].hp)
	return up < [1, 3, 9][s.tier]
## The squad walks to another cell instead of being carried.
func cmd_shift(id: int, c: int) -> void: squads[id].cell = c; squads[id].form = 0.0
## War drum: everyone marching in the column goes faster. Ice cancels it, because both use the same place.
func cmd_drum(col: int) -> void:
	for i in n:
		if foe[i] and alive[i] and absf(x[i] - float(col) + 2.0) < 0.75: slow_t[i] = 5.0; slow_k[i] = -0.7
	events.append([Ev.DRUM, float(col) - 2.0, 5.0, 0])
## Three stones from the attackers' engines on one cell.
## The marching army gathers at a line out of bowshot, and goes in together (PG-REQ-171). Those already past the line fight on.
var line := 0.0
func _waits(i: int) -> bool: return line > 0.0 and d[i] <= line and d[i] > line - 0.5
func cmd_rally(on: bool) -> void:
	if not on and line > 0.0:
		for i in n: if alive[i] and foe[i] and d[i] > line - 0.5: slow_t[i] = float(cfg.rally.time); slow_k[i] = -float(cfg.rally.haste); events.append([Ev.DROP, x[i], d[i], i])
	line = float(cfg.rally.line) if on else 0.0
func cmd_rocks(c: int) -> void:
	for j in 3: var o: Vector2 = [Vector2.ZERO, Vector2(-0.34, 0.16), Vector2(0.34, -0.12)][j]; stones.append({"x0": cell_x(c) * 0.6, "d0": 11.0, "x1": cell_x(c) + o.x, "d1": cell_d(c) + o.y, "t": -0.12 * j, "dur": 1.25, "own": true})
	events.append([Ev.THROW, cell_x(c) * 0.6, 11.0, 0])

## The commanders' skills. side: true = the marching army, false = those who hold the cells.
func _heart(side: bool) -> Vector2: ## where the men of one side stand on the whole
	var c := Vector2.ZERO; var m := 0; for i in n: if alive[i] and bool(foe[i]) == side: c += Vector2(x[i], d[i]); m += 1
	return c / m if m > 0 else Vector2(0, 2)
func cmd_mend(side: bool, part: float) -> void:
	var h := _heart(side); events.append([Ev.ART, h.x, h.y, "huo", 0])
	for i in n:
		if alive[i] and bool(foe[i]) == side: hp[i] = minf(maxf(hp[i], K[kind[i]].hp), hp[i] + K[kind[i]].hp * part); events.append([Ev.MEND, x[i], d[i], i])
func cmd_rain(col: int, side: bool, dmg := 8.0) -> void: events.append([Ev.ART, float(col) - 2.0, 6.0, "su", 0]); rain.append({"col": col, "t": 0.0, "n": 0, "foe": side, "dmg": dmg})
func cmd_dread(side: bool, secs: float) -> void:
	var h := _heart(side); events.append([Ev.ART, h.x, h.y, "yue", 0])
	for i in n:
		if alive[i] and bool(foe[i]) == side: cd[i] = secs; events.append([Ev.DREAD, x[i], d[i], i]); if side: slow_t[i] = secs; slow_k[i] = 1.0; tgt[i] = -1; _state(i, St.HIT)
	if not side: for id in mine: squads[id].cd = maxf(squads[id].cd, secs)
func _rain() -> void:
	for r: Dictionary in rain:
		r.t += DT
		while r.n < 8 and r.t > 0.35 + r.n * 0.16:
			r.n += 1; events.append([Ev.RAIN, float(r.col) - 2.0, 0.0, int(r.foe)])
			for i in n: if alive[i] and bool(foe[i]) == r.foe and absf(x[i] - float(r.col) + 2.0) < 0.62: hurt(i, r.dmg, x[i], d[i] - (0.1 if r.foe else -0.1), Kind.ARCHER, 0.0, true)
	rain = rain.filter(func(r: Dictionary) -> bool: return r.n < 8)

func cmd_tornado(col: int) -> void: vortex.append({"col": col, "t": 0.0, "hit": {}}); events.append([Ev.VORTEX, float(col) - 2.0, 0.0, 0])

# ---------------------------------------------------------------- the ground of each cell, and squads that stand well together (PG-REQ-142, 143)
enum Soil { PLAIN, HILL, WELL, RUBBLE }
enum Bond { NONE = 0, WALL = 1, COVER = 2, CHORD = 4 }
enum Way { NONE, FIRE, SWIFT, BLADE, WALL } ## what a squad of nine became (PG-REQ-144)
func can_promote(id: int) -> bool: var s: Dictionary = squads[id]; return bonded and not s.dead and not s.foe and s.cell >= 0 and s.tier == 2 and int(s.get("way", 0)) == 0 and s.kind in [Kind.ARCHER, Kind.GUARD]
func cmd_promote(id: int, second: bool) -> void:
	var s: Dictionary = squads[id]; s.way = (Way.FIRE if s.kind == Kind.ARCHER else Way.BLADE) + int(second); events.append([Ev.PROMOTE, cell_x(s.cell), cell_d(s.cell), s.way])
var soil := PackedInt32Array(); var bonded := false ## the defender's cells only
func _bonds() -> void:
	var G: Dictionary = cfg.ground; var at := PackedInt32Array(); at.resize(10); at.fill(-1)
	for id in mine: var s: Dictionary = squads[id]; if not s.dead and not s.lift and s.cell >= 0 and s.form <= 0.0 and not out_now(s): at[s.cell] = id
	for id in mine: if out_now(squads[id]): var s: Dictionary = squads[id]; s.bond = 0; s.far = 0.0; s.force = float(cfg.sally.force); s.haste = 1.0; s.ward = 1.0; _trade(s) # away from his ground and his neighbours
	for c in 10:
		if at[c] < 0: continue
		var s: Dictionary = squads[at[c]]; var g := soil[c] if soil.size() == 10 else 0; var shoots: bool = s.kind != Kind.GUARD; var b := 0
		for o: int in [-1, 1, 5, -5]:
			var q := c + o; if q < 0 or q > 9 or absi(o) == 1 and q / 5 != c / 5 or at[q] < 0: continue
			var z: Dictionary = squads[at[q]]
			if s.kind == Kind.GUARD and z.kind == Kind.GUARD and absi(o) == 1: b |= Bond.WALL
			elif s.kind in [Kind.ARCHER, Kind.CATAPULT] and z.kind == Kind.GUARD and o == -5: b |= Bond.COVER
			elif s.kind == Kind.HERO and z.kind == Kind.HERO and s.el >= 0 and z.el >= 0 and s.el != z.el: b |= Bond.CHORD
		if b & ~int(s.get("bond", 0)): events.append([Ev.BOND, cell_x(c), cell_d(c), b & ~int(s.get("bond", 0))])
		s.bond = b; s.far = float(G.hill_far) if g == Soil.HILL and shoots else 0.0
		s.force = (float(G.hill_force) if g == Soil.HILL and shoots else 1.0) * (float(G.chord) if b & Bond.CHORD else 1.0)
		s.haste = (float(G.rubble) if g == Soil.RUBBLE else 1.0) * (float(G.cover) if b & Bond.COVER else 1.0); s.ward = float(G.wall) if b & Bond.WALL else 1.0
		_trade(s)
		if g == Soil.WELL and tick % 60 == 0:
			for i: int in s.m: if alive[i]: hp[i] = maxf(hp[i], minf(hp[i] + K[s.kind].hp * float(G.well), K[s.kind].hp))

func _trade(s: Dictionary) -> void:
	var G: Dictionary = cfg.ground
	match int(s.get("way", 0)):
		Way.FIRE: s.force *= float(G.fire_force)
		Way.SWIFT: s.force *= float(G.swift) # each man looses two arrows at a time
		Way.BLADE: s.force *= float(G.blade); s.haste *= float(G.blade_time)
		Way.WALL: s.ward *= float(G.bulwark)

# ---------------------------------------------------------------- works on the road (PG-REQ-141)
const STAKES := 0; const OIL := 1; const PIT := 2
const ROAD := 3.5                            ## depth of the nearest place to build; five rows, one cell apart
## Places 0..24: column + 5 * row.
static func road_x(p: int) -> float: return float(p % 5) - 2.0
static func road_d(p: int) -> float: return ROAD + float(p / 5)
static func road_at(wx: float, wd: float) -> int:
	if absf(wx) > 2.6 or wd < ROAD - 0.5 or wd >= ROAD + 4.5: return -1
	return clampi(int(floor(wx + 2.5)), 0, 4) + 5 * int(floor(wd - ROAD + 0.5))
func work_at(p: int) -> int:
	for i in works.size(): if works[i].x == road_x(p) and works[i].d == road_d(p): return i
	return -1
func cmd_build(k: int, p: int) -> void:
	var P: Dictionary = cfg.works; works.append({"kind": k, "x": road_x(p), "d": road_d(p), "hp": float(P.stakes_hp), "t": 0.0, "lit": -1.0, "left": int(P.pit_men)}); events.append([Ev.BUILD, road_x(p), road_d(p), k])
## Fire touches the ground here: oil within reach burns.
func kindle(wx: float, wd: float) -> void:
	for w: Dictionary in works:
		if w.kind == OIL and w.lit < 0.0 and (w.x - wx) ** 2 + (w.d - wd) ** 2 < float(cfg.works.oil_r) ** 2: w.lit = 0.0; events.append([Ev.KINDLE, w.x, w.d, 0])
func _stakes(i: int) -> int: # the stakes that bar this man's way
	for q in works.size(): var w: Dictionary = works[q]; if w.kind == STAKES and absf(x[i] - w.x) < 0.56 and d[i] > w.d and d[i] < w.d + 0.34 + float(K[kind[i]].radius): return q
	return -1
func _batter(i: int) -> void:
	var q := _stakes(i); if q < 0: return
	works[q].hp -= float(K[kind[i]].dmg); events.append([Ev.BREAK, works[q].x, works[q].d, int(works[q].hp <= 0.0)])
	if works[q].hp <= 0.0: works.remove_at(q)
func _works() -> void:
	var P: Dictionary = cfg.works; var keep := []
	for w: Dictionary in works:
		w.t += DT; var gone: bool = w.t > float(P.life)
		if w.kind == OIL:
			var r2 := float(P.oil_r) ** 2; if w.lit >= 0.0: w.lit += DT
			for i in n:
				if not foe[i] or not alive[i] or (x[i] - w.x) ** 2 + (d[i] - w.d) ** 2 > r2: continue
				if w.lit < 0.0:
					if burn_n[i] > 0: w.lit = 0.0; events.append([Ev.KINDLE, w.x, w.d, 0])
				elif burn_n[i] <= 1: burn_n[i] = 2; burn_t[i] = minf(burn_t[i], 0.5) if burn_t[i] > 0.0 else 0.5; burn_d[i] = maxf(burn_d[i], float(P.oil_dmg) * blaze)
			gone = gone or w.lit > float(P.oil_time)
		elif w.kind == PIT:
			for i in n:
				if w.left <= 0: break
				if not foe[i] or not alive[i] or (x[i] - w.x) ** 2 + (d[i] - w.d) ** 2 > 0.17: continue
				var big := kind[i] == Kind.GIANT or kind[i] == Kind.GENERAL; w.left = 0 if big else w.left - 1; events.append([Ev.FALLIN, w.x, w.d, int(big)])
				if big: slow_t[i] = maxf(slow_t[i], float(P.pit_hold)); slow_k[i] = 1.0
				hurt(i, float(P.pit_big if big else P.pit_dmg), w.x, w.d - 0.1, -1, 0.0, true)
			gone = gone or w.left <= 0
		if not gone: keep.append(w)
	works.assign(keep)

# ---------------------------------------------------------------- step
func _state(i: int, s: int) -> void: st[i] = s; st_t[i] = 0.0; fired[i] = 0

func hurt(i: int, dmg: float, fx: float, fd: float, by: int, push := 0.0, elemental := false) -> void:
	if not alive[i] or st[i] == St.LIFT and cfg.trial.lift_immune: return
	var k := kind[i]; var front := false
	if k == Kind.GENERAL and not elemental: dmg *= 0.65            # heavy armour
	if k == Kind.GUARD:                          # 120 degree frontal shield
		var a := absf(angle_difference(yaw[i], atan2(fx - x[i], -(fd - d[i]))))
		if a < deg_to_rad(60): dmg *= 0.6; front = true
	if bonded and not foe[i] and squad[i] >= 0: dmg *= float(squads[squad[i]].get("ward", 1.0))
	if frail > 1.0 and foe[i] and slow_t[i] > 0.0: dmg *= frail
	hp[i] -= maxf(1.0, roundf(dmg)); flash[i] = 1.0
	var dx := x[i] - fx; var dd := d[i] - fd; var l := maxf(sqrt(dx * dx + dd * dd), 0.01); push *= 0.25 if k == Kind.GIANT or k == Kind.GENERAL else 1.0
	kx[i] += dx / l * push; kd[i] += dd / l * push
	if by == -2: events.append([Ev.BURN, x[i], d[i], i])
	else: events.append([Ev.STEEL if front else Ev.HIT, x[i], d[i], by, dx / l, dd / l, k])
	if hp[i] <= 0.0:
		alive[i] = 0; _state(i, St.DEAD); _fall(i); events.append([Ev.DEATH, x[i], d[i], k, int(foe[i])])
		if foe[i]: kills += 1; last_dead = Vector2(x[i], d[i])
	elif k == Kind.GUARD and st[i] in [St.IDLE, St.BRACE, St.BLOCK]: _state(i, St.BLOCK)
	elif by != -2 and k in [Kind.LIGHT, Kind.AXE, Kind.LANCER] and st[i] in [St.IDLE, St.MOVE]: _state(i, St.HIT)

func _fall(i: int) -> void: # neighbours who go down together never do it in the same way
	var taken := 0
	for j in n:
		if j != i and used[j] and st[j] == St.DEAD and st_t[j] < 0.1 and absf(x[j] - x[i]) < 0.8 and absf(d[j] - d[i]) < 0.8: taken |= 1 << var_a[j]
	for k in 9:
		var v := (var_a[i] + k) % 9
		if not taken & (1 << v): var_a[i] = v; return
func _grid() -> void:
	head.fill(-1)
	for i in n:
		if alive[i] and st[i] != St.LIFT:
			var g := clampi(int((x[i] + GO) / GS), 0, GX - 1) + clampi(int((d[i] + 1.8) / GS), 0, GD - 1) * GX
			nxt[i] = head[g]; head[g] = i

func _nearest(i: int, r: float, want_foe: int, half_w: float) -> int:
	var b := -1; var bv := r * r; var ux := x[i]; var ud := d[i]
	var gx0 := clampi(int((ux - r + GO) / GS), 0, GX - 1); var gx1 := clampi(int((ux + r + GO) / GS), 0, GX - 1)
	var gd0 := clampi(int((ud - r + 1.8) / GS), 0, GD - 1); var gd1 := clampi(int((ud + r + 1.8) / GS), 0, GD - 1)
	for gd in range(gd0, gd1 + 1):
		for gx in range(gx0, gx1 + 1):
			var j := head[gd * GX + gx]
			while j >= 0:
				if foe[j] == want_foe and st[j] != St.CHARGE and not veil[j]:
					var dx := x[j] - ux; var dd := d[j] - ud; var v := dx * dx + dd * dd
					if want_foe == 0 and not even: v += 0.12 * maxi(0, engaged[j] - 1)     # spread attackers over the line
					if v < bv and absf(dx) < half_w: bv = v; b = j
				j = nxt[j]
	return b

func step() -> void:
	var t0 := Time.get_ticks_usec(); tick += 1
	for i in n: px[i] = x[i]; pd[i] = d[i]; pyaw[i] = yaw[i]
	_grid(); if bonded: _bonds()
	_friends(); _foes(); _charge(); _separate(); _projectiles(); _magic(); _rain(); _works(); _finish()
	us_last = Time.get_ticks_usec() - t0

func _turn(i: int, a: float, rate := 9.0) -> void: yaw[i] = lerp_angle(yaw[i], a, minf(1.0, rate * DT))
func _face(i: int, j: int, rate := 9.0) -> void: _turn(i, atan2(x[j] - x[i], d[i] - d[j]), rate)

func _friends() -> void:
	for id in mine:
		var s: Dictionary = squads[id]
		if s.dead or s.kind == Kind.LANCER: continue
		if s.get("rest", 0.0) > 0.0: s.rest = float(s.rest) - DT
		if out_now(s): s.out_t = float(s.out_t) - DT; if s.out_t <= 0.0: cmd_recall(id)
		var any := false; var at := post(s); var cx := at.x; var cdp := at.y
		if s.lift:
			s.lift_t += DT
			if s.lift_t > float(cfg.trial.lift_max): cmd_drop(id, 99, 99); continue
			for i: int in s.m:
				if not alive[i]: continue
				any = true; var o := slot_off(s.tier, slot[i]); var k := 1.0 - exp(-22.0 * DT)
				x[i] = lerpf(x[i], s.lx + o.x, k); d[i] = lerpf(d[i], s.ld + o.y, k); st_t[i] += DT; _turn(i, PI)
			if not any: s.dead = true
			continue
		s.cd -= DT; s.form = maxf(0.0, s.form - DT)
		if tick % 9 == id % 9: _refill(s)
		var volley := false
		if s.kind == Kind.CATAPULT: _catapult(id, s); continue
		if (s.kind == Kind.ARCHER or s.kind == Kind.HERO) and s.cd <= 0.0 and s.form <= 0.0:
			for i: int in s.m:
				if alive[i] and st[i] == St.IDLE:
					var t := _aim(i, s, volley)
					if t < 0: break
					tgt[i] = t; volley = true
			if volley:
				s.cd = K[s.kind].period * float(s.get("haste", 1.0))
				for i: int in s.m:
					if alive[i] and tgt[i] >= 0: delay[i] = (slot[i] / 3) * 0.05 * (1 if s.tier == 2 else 0) + rnd() * 0.03; _state(i, St.ATTACK); st_t[i] = -delay[i]
			else: s.cd = 0.1
		for i: int in s.m:
			if not alive[i]: continue
			any = true; st_t[i] += DT; cd[i] -= DT; var o := slot_off(s.tier, slot[i]); var hx := cx + o.x; var hd := cdp + o.y; var dx := hx - x[i]; var dd := hd - d[i]; var l := sqrt(dx * dx + dd * dd)
			if s.kind != Kind.GUARD: _archer(i, s, l, dx, dd)
			else: _guard(i, s, l, dx, dd)
		if not any: s.dead = true

func _walk_to(i: int, l: float, dx: float, dd: float, form: float) -> bool:
	if l < 0.05: return false
	var v := maxf(1.1, l / maxf(form, 0.12)) if form > 0.0 else (1.1 if l < 0.6 or not bonded else float(cfg.sally.run))        # finish forming within merge_time
	var m := minf(v * DT, l); x[i] += dx / l * m; d[i] += dd / l * m
	if st[i] != St.MOVE: _state(i, St.MOVE)
	spd[i] = v; _turn(i, atan2(dx, -dd), 14.0); return true

func _archer(i: int, s: Dictionary, l: float, dx: float, dd: float) -> void:
	if st[i] == St.ATTACK:
		if tgt[i] >= 0 and st_t[i] < 0.45: _face(i, tgt[i], 12.0)
		if not fired[i] and st_t[i] >= 0.45 or fired[i] == 1 and st_t[i] >= 0.68 and int(s.get("way", 0)) == Way.SWIFT:
			fired[i] += 1; var t := tgt[i]
			if t >= 0:
				var dist := Vector2(x[t] - x[i], d[t] - d[i]).length(); var dur := clampf(dist / 13.0, 0.18, 0.55); var P: Dictionary = K[s.kind]
				if s.el == El.ARCANE: _arcane(i, t, s)
				else: proj.append({"x0": x[i] + sin(yaw[i]) * 0.25, "d0": d[i] - cos(yaw[i]) * 0.25, "x1": x[t], "d1": d[t], "t": 0.0, "dur": dur, "tgt": t, "gen": gen[t], "dmg": float(P.dmg if s.tier < 2 else P.dmg9) * float(s.get("force", 1.0)), "h1": 0.45 if kind[t] != Kind.GIANT and kind[t] != Kind.GENERAL else 0.9, "el": s.el if int(s.get("way", 0)) != Way.FIRE else El.FIRE, "et": s.etier})
				events.append([Ev.SHOT, x[i], d[i], s.tier, s.el if int(s.get("way", 0)) != Way.FIRE else El.FIRE])
		if st_t[i] >= 1.0: _state(i, St.IDLE); tgt[i] = -1
		return
	if _walk_to(i, l, dx, dd, s.form): return
	if st[i] == St.MOVE or st[i] == St.LIFT or st[i] == St.HIT and st_t[i] > 0.36: _state(i, St.IDLE)
	_turn(i, PI, 6.0)

func _aim(i: int, s: Dictionary, _v: bool) -> int:
	## nearest to the gate inside range and 1.25 columns; members spread over the leading targets
	var best := -1; var bv := 1e9; var cx := post(s).x; var r2: float = (K[s.kind].range + float(s.get("far", 0.0))) ** 2; var lat: float = K[s.kind].lateral
	for j in n:
		if not foe[j] or not alive[j]: continue
		var dx := x[j] - cx
		if absf(dx) > lat: continue
		var dd := d[j] - d[i]
		if dd < -0.6 or dx * dx + dd * dd > r2: continue
		var v := d[j] + absf(x[j] - x[i]) * 0.35 + 0.004 * hp[j] / 24.0 + 0.0001 * j
		if v < bv: bv = v; best = j
	return best

func _guard(i: int, s: Dictionary, l: float, dx: float, dd: float) -> void:
	if st[i] == St.ATTACK:
		if tgt[i] >= 0: _face(i, tgt[i])
		if not fired[i] and st_t[i] >= 0.30:
			fired[i] = 1; var t := tgt[i]
			if t >= 0 and alive[t] and Vector2(x[t] - x[i], d[t] - d[i]).length() < 0.95 + float(K[kind[t]].radius): hurt(t, K[1].dmg * float(s.get("force", 1.0)), x[i], d[i], Kind.GUARD, 0.35)
		if st_t[i] >= 0.8: _state(i, St.BRACE)
		return
	if s.form > 0.0 or l > 0.22 and not (out_now(s) and _met(i)):
		if _walk_to(i, l, dx, dd, s.form): return
	if l > 0.01 and l < 0.22: x[i] += dx * 0.08; d[i] += dd * 0.08          # settle without a step
	if st[i] == St.BLOCK and st_t[i] < 0.34: return
	if tick % 5 == i % 5 or tgt[i] >= 0 and not alive[tgt[i]]: tgt[i] = _nearest(i, 1.1, 1, 9.0)
	var t := tgt[i]
	if t >= 0:
		_face(i, t, 7.0)
		if st[i] != St.BRACE: _state(i, St.BRACE)
		var reach := 0.62 + float(K[kind[t]].radius)
		if cd[i] <= 0.0 and Vector2(x[t] - x[i], d[t] - d[i]).length() < reach: _state(i, St.ATTACK); cd[i] = K[1].period * float(s.get("haste", 1.0))
	else:
		if st[i] != St.IDLE: _state(i, St.IDLE)
		_turn(i, PI, 5.0)

func _met(i: int) -> bool: # on the way out he fights whoever he runs into
	if tgt[i] < 0 or not alive[tgt[i]]: tgt[i] = _nearest(i, 0.8, 1, 9.0)
	return tgt[i] >= 0 and Vector2(x[tgt[i]] - x[i], d[tgt[i]] - d[i]).length() < 0.62 + float(K[kind[tgt[i]]].radius)
func _refill(s: Dictionary) -> void:
	## an empty front place is taken by the man behind it, then by a neighbour
	if s.tier == 1: return
	var at := PackedInt32Array(); at.resize(9); at.fill(-1)
	for i: int in s.m:
		if alive[i]: at[slot[i]] = i
	for sl in 6:
		if at[sl] >= 0: continue
		var from := -1
		for c: int in [sl + 3, sl + 6, (sl / 3 + 1) * 3 + (sl + 1) % 3, (sl / 3 + 1) * 3 + (sl + 2) % 3]:
			if c < 9 and at[c] >= 0 and st[at[c]] != St.ATTACK: from = c; break
		if from >= 0: slot[at[from]] = sl; return

func _foes() -> void:
	engaged.fill(0); var away := bonded and sallied() >= 0
	for i in n:
		if foe[i] and alive[i] and tgt[i] >= 0: engaged[tgt[i]] += 1
	for i in n:
		if not foe[i] or not alive[i]: continue
		var k := kind[i]; var P: Dictionary = K[k]; st_t[i] += DT; cd[i] -= DT; var t := tgt[i]
		if t >= 0 and (not alive[t] or st[t] == St.LIFT or st[t] == St.CHARGE): t = -1; tgt[i] = -1
		var contact: float = P.contact; var tot: float = P.total; var big := k == Kind.GIANT or k == Kind.GENERAL; var reach: float = float(P.range) + (0.15 if big else 0.26)
		if st[i] == St.ATTACK:
			if t >= 0 and st_t[i] < contact * 0.8 and k != Kind.GENERAL: _face(i, t, 8.0)
			if not fired[i] and st_t[i] >= contact:
				fired[i] = 1; if not works.is_empty(): _batter(i)
				if k == Kind.GIANT:
					var sx := x[i] + sin(yaw[i]) * 0.7; var sd := d[i] - cos(yaw[i]) * 0.7; events.append([Ev.SLAM, sx, sd, 0])
					for j in n:
						if alive[j] and not foe[j] and (x[j] - sx) ** 2 + (d[j] - sd) ** 2 < 0.64: hurt(j, P.dmg, x[i], d[i], k, 0.5)
				elif k == Kind.GENERAL:                  # the arc was fixed when the warning appeared
					events.append([Ev.SWEEP, x[i], d[i], yaw[i]])
					for j in n:
						if alive[j] and not foe[j]:
							var qx := x[j] - x[i]; var qd := d[j] - d[i]
							if qx * qx + qd * qd < float(P.arc_r) ** 2 and absf(angle_difference(yaw[i], atan2(qx, -qd))) < deg_to_rad(float(P.arc) * 0.5): hurt(j, P.dmg, x[i], d[i], k, 0.6)
				elif t >= 0 and Vector2(x[t] - x[i], d[t] - d[i]).length() < reach + 0.15: hurt(t, P.dmg, x[i], d[i], k, 0.12)
			if st_t[i] >= tot: _state(i, St.IDLE)
			continue
		if st[i] == St.HIT:
			if st_t[i] < 0.36: continue
			_state(i, St.IDLE)
		if t < 0 and (tick + i) % 9 == 0 and (d[i] < 4.0 or away): t = _nearest(i, 1.5 if d[i] < 2.8 else 1.25, 0, 0.75 if d[i] > 2.2 else 0.95); tgt[i] = t
		if t < 0 and line > 0.0 and _waits(i):
			if st[i] == St.MOVE: _state(i, St.IDLE)
			_turn(i, 0.0, 3.0); continue
		var vx := 0.0; var vd := -1.0; var sp := spd[i] * (1.0 - slow_k[i] if slow_t[i] > 0.0 else 1.0)
		if not works.is_empty():
			for w: Dictionary in works: if w.kind == OIL and (x[i] - w.x) ** 2 + (d[i] - w.d) ** 2 < float(cfg.works.oil_r) ** 2: sp *= float(cfg.works.oil_slow); break
			if _stakes(i) >= 0: # he hacks his way through
				tgt[i] = -1; _turn(i, 0.0, 8.0)
				if cd[i] <= 0.0: _state(i, St.ATTACK); cd[i] = float(P.period) * (0.95 + 0.1 * rnd())
				elif st[i] == St.MOVE: _state(i, St.IDLE)
				continue
		if t >= 0:
			var dx := x[t] - x[i]; var dd := d[t] - d[i]; var l := sqrt(dx * dx + dd * dd)
			if l < reach:
				_face(i, t, 8.0)
				if cd[i] <= 0.0:
					_state(i, St.ATTACK); cd[i] = float(P.period) * (0.95 + 0.1 * rnd())
					if k == Kind.GENERAL: yaw[i] = atan2(dx, -dd); pyaw[i] = yaw[i]; events.append([Ev.WARN, x[i], d[i], yaw[i], P.arc_r, P.arc, contact])
				elif st[i] == St.MOVE: _state(i, St.IDLE)
				continue
			vx = dx / l; vd = dd / l
			if l > 1.7: tgt[i] = -1
		else:
			vx = clampf((home[i] - x[i]) * 0.8, -0.4, 0.4)
		# queue behind a comrade who stands still, or slip around him
		var ax := x[i] + vx * 0.36; var ad := d[i] + vd * (0.62 if big else 0.36); var block := -1; var g := clampi(int((ax + GO) / GS), 0, GX - 1) + clampi(int((ad + 1.8) / GS), 0, GD - 1) * GX; var j := head[g]
		var rr := (float(P.radius) + 0.13) ** 2
		while j >= 0:
			if j != i and foe[j] and (x[j] - ax) ** 2 + (d[j] - ad) ** 2 < rr and (st[j] != St.MOVE or spd[j] < sp * 0.6 and k != kind[j]): block = j; break
			j = nxt[j]
		if block >= 0:
			var side := 1.0 if x[i] > x[block] else -1.0
			if d[i] < 3.4: vx = side * 0.75; vd *= 0.25; sp *= 0.8
			else: sp = 0.0
		if sp < 0.05:
			if st[i] == St.MOVE and st_t[i] > 0.25: _state(i, St.IDLE)
			_turn(i, 0.0, 3.0); continue
		if st[i] != St.MOVE:
			if st_t[i] < 0.12 + delay[i]: continue
			_state(i, St.MOVE)
		x[i] = clampf(x[i] + vx * sp * DT, -3.0, 3.0); d[i] += vd * sp * DT; _turn(i, atan2(vx, -vd), 5.0)

func _charge() -> void:
	var P: Dictionary = K[2]
	for id in mine:
		var s: Dictionary = squads[id]
		if s.dead or s.kind != Kind.LANCER: continue
		var any := false
		for i: int in s.m.duplicate():
			if not alive[i]: continue
			any = true; st_t[i] += DT; var t := st_t[i] - float(P.warn)
			if t < 0:
				for j in n: # whoever is at the wall is shouldered aside while the riders form up
					var big := kind[j] == Kind.GIANT or kind[j] == Kind.GENERAL; var room := 0.74 if big else 0.42; if foe[j] and alive[j] and absf(d[j] - d[i]) < room and absf(x[j] - x[i]) < room: d[j] += 4.0 * DT
				continue
			var v := float(P.distance) / float(P.time) * 1.08 * clampf(t / 0.30, 0.15, 1.0); d[i] += v * DT; spd[i] = v
			if t > float(P.time) + 0.15: # leaves at a gallop up the road edge; removed when out of the fight
				_release(i); continue
			for j in n: # riders swerve round giants, who stagger aside: neither side passes through the other
				if foe[j] and alive[j] and (kind[j] == Kind.GIANT or kind[j] == Kind.GENERAL):
					var gx := x[i] - x[j]; var gd := d[j] - d[i]
					if gd > -0.75 and gd < 2.4 and absf(gx) < 0.74:
						var side := signf(gx) if absf(gx) > 0.03 else 1.0; var need := 0.74 - absf(gx); var near := clampf(2.2 - gd, 0.2, 1.0)
						x[i] = clampf(x[i] + side * minf(need, 5.0 * near * DT), -3.2, 3.2); x[j] = clampf(x[j] - side * minf(need, 5.0 * near * DT), -2.9, 2.9)
			for j: int in s.m:
				if j != i and alive[j] and absf(d[j] - d[i]) < 1.1 and absf(x[i] - x[j]) < 0.5: x[i] = clampf(x[i] + (1.0 if x[i] > x[j] or x[i] == x[j] and i > j else -1.0) * minf(0.25, 0.5 - absf(x[i] - x[j])) * 0.5, -3.2, 3.2)
			for j in n:
				if foe[j] and alive[j] and not s.hit.has(j * 1000 + gen[j]):
					var dx := x[j] - x[i]; var dd := d[j] - d[i]
					if absf(dx) < 0.36 + float(K[kind[j]].radius) * 0.5 and dd > -0.2 and dd < minf(0.95, 0.25 + t * 1.6): # the lance comes down during the first strides
						s.hit[j * 1000 + gen[j]] = true; hurt(j, P.dmg, x[i] + dx * 0.4, d[i], Kind.LANCER, 0.0); var sd := signf(dx) if absf(dx) > 0.02 else (1.0 if j % 2 else -1.0)
						if kind[j] != Kind.GIANT and kind[j] != Kind.GENERAL: kx[j] += sd * 3.4; kd[j] += 2.6; _over(j, 1.35, sd)
		if not any: s.dead = true

## The inner loop runs for every pair of neighbours on every step, so nothing in it is looked up twice and a man too far off is dismissed first.
func _separate() -> void:
	var rad := PackedFloat64Array(); var top_ := 0.0
	for k: Dictionary in K: rad.append(float(k.radius)); top_ = maxf(top_, float(k.radius))
	for i in n:
		var si := st[i]
		if not alive[i] or si == St.LIFT or si == St.CHARGE: continue
		if kx[i] != 0.0 or kd[i] != 0.0:
			x[i] = clampf(x[i] + kx[i] * DT, -rim, rim); d[i] += kd[i] * DT; kx[i] *= 0.88; kd[i] *= 0.88
			if absf(kx[i]) + absf(kd[i]) < 0.02: kx[i] = 0.0; kd[i] = 0.0
		var ux := x[i]; var ud := d[i]; var ki := kind[i]; var fi := foe[i]; var ri: float = rad[ki]; var far_ := (ri + top_) * (ri + top_)
		var gx := clampi(int((ux + GO) / GS), 0, GX - 1); var gd := clampi(int((ud + 1.8) / GS), 0, GD - 1); var ox := 0.0; var od := 0.0
		for a in range(maxi(0, gd - 1), mini(GD, gd + 2)):
			for b in range(maxi(0, gx - 1), mini(GX, gx + 2)):
				var j := head[a * GX + b]
				while j >= 0:
					var dx := ux - x[j]; var dd := ud - d[j]; var l2 := dx * dx + dd * dd
					if l2 < far_ and j != i and alive[j] and st[j] != St.CHARGE and st[j] != St.LIFT:
						var kj := kind[j]; var fj := foe[j]; var m: float = ri + rad[kj]
						if not fi and not fj and not even: # comrades close up, but never into one another
							if l2 < m * m * 0.36: var o := m * 0.6 - sqrt(l2); ox += (1.0 if dx > 0.0 or dx == 0.0 and i > j else -1.0) * o * 0.4; od += signf(dd) * o * 0.2
						elif l2 < m * m and l2 > 1e-7:
							var l := sqrt(l2); var w := 0.5 if fi == fj or even else (0.9 if fi else 0.06)
							if ki == Kind.GIANT and kj != Kind.GIANT: w *= 0.3
							elif kj == Kind.GIANT and ki != Kind.GIANT: w = minf(1.0, w * 1.7)
							var p := (m - l) / l * w * 0.45; ox += dx * p; od += dd * p
					j = nxt[j]
		x[i] += clampf(ox, -0.03, 0.03); d[i] += clampf(od, -0.03, 0.03)

func _projectiles() -> void:
	var w := 0
	for p: Dictionary in proj:
		p.t += DT; var t: int = p.tgt; var ok: bool = alive[t] == 1 and gen[t] == p.gen
		if ok: p.x1 = x[t]; p.d1 = d[t]
		if p.t >= p.dur:
			if ok:
				var el: int = p.get("el", El.NONE); hurt(t, p.dmg, p.x0, p.d0, Kind.ARCHER, 0.25, el != El.NONE)
				match el:
					El.ICE:
						_slow(t)
						if p.et == 2: for j in _around(x[t], d[t], 0.7, 2, {t: 1}): _slow(j)
					El.THUNDER: events.append([Ev.ZAP, x[t], d[t], x[t], d[t], 1]); zaps.append({"t": 0.06, "x": x[t], "d": d[t], "dmg": p.dmg, "mults": [0.65, 0.40] if p.et == 1 else [0.65, 0.40, 0.25], "hit": {t: 1}})
					El.FIRE:
						_burn(t, 5.0); events.append([Ev.FIRE, x[t], d[t], p.et]); if not works.is_empty(): kindle(x[t], d[t])
						if p.et == 2: for j in _around(x[t], d[t], 0.75, 3, {t: 1}): _burn(j, 2.5)
			else: events.append([Ev.HIT, p.x1, p.d1, -1, 0.0, 1.0, -1])
			continue
		proj[w] = p; w += 1
	proj.resize(w)

func _heavy(i: int) -> bool: return kind[i] == Kind.GIANT or kind[i] == Kind.GENERAL
func _slow(i: int) -> void:
	if alive[i]: slow_t[i] = 1.8; slow_k[i] = 0.175 if _heavy(i) else 0.35; events.append([Ev.ICE, x[i], d[i], i])
func _burn(i: int, dmg: float) -> void:
	dmg *= blaze
	if not alive[i]: return
	if burn_n[i] <= 0: burn_t[i] = 0.5; burn_d[i] = dmg
	burn_n[i] = 4; burn_d[i] = maxf(burn_d[i], dmg)
## The nearest living enemies round a point, nearest first.
func _around(px_: float, pd_: float, r: float, most: int, skip: Dictionary) -> Array:
	var c := []
	for j in n:
		if foe[j] and alive[j] and not skip.has(j):
			var v := (x[j] - px_) ** 2 + (d[j] - pd_) ** 2
			if v <= r * r: c.append([v, j])
	c.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
	return c.slice(0, most).map(func(a: Array) -> int: return a[1])

func _arcane(i: int, t: int, s: Dictionary) -> void:
	## Straight arrows. One volley hurts an enemy once, with the highest value that reaches him.
	var a := atan2(x[t] - x[i], d[t] - d[i]); var vol := {}; var fan := [[0.0, [1.0, 0.7]]]
	if s.etier == 2: fan += [[0.21, [0.5]], [-0.21, [0.5]]]
	for f: Array in fan: bolts.append({"x": x[i], "d": d[i], "vx": sin(a + f[0]) * 13.0, "vd": cos(a + f[0]) * 13.0, "t": 0.0, "mult": f[1].duplicate(), "vol": vol, "own": {}, "dmg": float(K[s.kind].dmg) * float(s.get("force", 1.0))})

func _magic() -> void:
	var w := 0
	for b: Dictionary in bolts:
		b.t += DT; var ox: float = b.x; var od: float = b.d; b.x += b.vx * DT; b.d += b.vd * DT; var c := []
		for j in n:
			if foe[j] and alive[j] and not b.own.has(j):
				var u := clampf(((x[j] - ox) * b.vx + (d[j] - od) * b.vd) * DT / ((b.vx ** 2 + b.vd ** 2) * DT * DT), 0.0, 1.0); var r: float = float(K[kind[j]].radius) + 0.10
				if (x[j] - ox - b.vx * DT * u) ** 2 + (d[j] - od - b.vd * DT * u) ** 2 < r * r: c.append([u, j])
		c.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0] or p[0] == q[0] and p[1] < q[1])
		for h: Array in c:
			if b.mult.is_empty(): break
			var j: int = h[1]; b.own[j] = 1; var dmg: float = b.dmg * float(b.mult.pop_front()); var had: float = b.vol.get(j, 0.0)
			if dmg > had: b.vol[j] = dmg; hurt(j, dmg - had, ox, od, Kind.HERO, 0.2, true); events.append([Ev.ARCANE, x[j], d[j], 0])
		if not b.mult.is_empty() and b.t < 7.0 / 13.0 + 0.05: bolts[w] = b; w += 1
	bolts.resize(w); w = 0
	for z: Dictionary in zaps:
		z.t -= DT
		if z.t <= 0.0:
			var c := _around(z.x, z.d, 1.2, 1, z.hit)
			if c.is_empty(): continue
			var j: int = c[0]; z.hit[j] = 1; events.append([Ev.ZAP, z.x, z.d, x[j], d[j], 0]); hurt(j, z.dmg * float(z.mults.pop_front()), z.x, z.d, Kind.HERO, 0.0, true); z.x = x[j]; z.d = d[j]; z.t = 0.06
			if z.mults.is_empty(): continue
		zaps[w] = z; w += 1
	zaps.resize(w); w = 0
	for p: Dictionary in stones:
		p.t += DT
		if p.t >= p.dur:
			events.append([Ev.BOOM, p.x1, p.d1, 0]); if not works.is_empty() and not p.has("own"): kindle(p.x1, p.d1)
			if p.has("own"): # the player's stones fall on the garrison
				for j in n: if not foe[j] and alive[j] and (x[j] - p.x1) ** 2 + (d[j] - p.d1) ** 2 < 0.42: hurt(j, 34.0, p.x1, p.d1 + 0.05, Kind.CATAPULT, 0.8)
				continue
			for j: int in _around(p.x1, p.d1, K[Kind.CATAPULT].splash, 8, {}): hurt(j, K[Kind.CATAPULT].dmg * float(p.get("force", 1.0)), p.x1, p.d1 - 0.3, Kind.CATAPULT, 1.6)
			continue
		stones[w] = p; w += 1
	stones.resize(w); w = 0
	for v: Dictionary in vortex:
		v.t += DT; var reach: float = (v.t - 0.4) / 1.1 * 10.0
		if reach > 0.0:
			for j in n:
				if foe[j] and alive[j] and not v.hit.has(j) and absf(x[j] - (float(v.col) - 2.0)) < 0.55 and d[j] < reach and d[j] > reach - 1.2:
					v.hit[j] = 1
					if kind[j] == Kind.GENERAL or _over(j, 1.3, signf(x[j])): continue
					kd[j] += 2.2 if kind[j] == Kind.GIANT else 8.8; tgt[j] = -1 # 0.3 and 1.2 cells after damping
					if kind[j] != Kind.GIANT: _state(j, St.HIT)
		if v.t < 1.6: vortex[w] = v; w += 1
	vortex.resize(w)
	for i in n:
		if slow_t[i] > 0.0: slow_t[i] -= DT
		if burn_n[i] > 0 and alive[i]:
			burn_t[i] -= DT
			if burn_t[i] <= 0.0: burn_n[i] -= 1; burn_t[i] += 0.5; hurt(i, burn_d[i], x[i], d[i] - 0.1, -2, 0.0, true)

func _catapult(_id: int, s: Dictionary) -> void:
	var i: int = s.m[0] if not s.m.is_empty() else -1; var P: Dictionary = K[Kind.CATAPULT]
	if i < 0 or not alive[i]: s.dead = true; return
	st_t[i] += DT; x[i] = cell_x(s.cell); d[i] = cell_d(s.cell)
	if st[i] == St.ATTACK:
		if not fired[i] and st_t[i] >= 0.65:
			fired[i] = 1; var o: Vector2 = s.aim; stones.append({"x0": x[i] - sin(yaw[i]) * 0.53, "d0": d[i] + cos(yaw[i]) * 0.53, "x1": o.x, "d1": o.y, "t": 0.0, "dur": clampf(o.distance_to(Vector2(x[i], d[i])) / 8.0, 0.55, 0.95), "force": float(s.get("force", 1.0))}); events.append([Ev.THROW, x[i], d[i], 0])
		if st_t[i] >= 1.3: _state(i, St.IDLE)
		_turn(i, atan2(s.aim.x - x[i], d[i] - s.aim.y), 6.0); return
	if st[i] != St.IDLE and st_t[i] > 0.2: _state(i, St.IDLE)
	if s.cd > 0.0: return
	var best := Vector2.ZERO; var bv := 0.0 # densest patch of the grid inside 2 to 8 cells; it aims where they will be
	for gd in range(5, GD - 1):
		for gx in range(1, GX - 1):
			if head[gd * GX + gx] < 0: continue
			var c := 0; var sx := 0.0; var sd := 0.0
			for a in 9:
				var j := head[(gd + a / 3 - 1) * GX + gx + a % 3 - 1]
				while j >= 0:
					if foe[j]: c += 1; sx += x[j]; sd += d[j] - (0.45 if st[j] == St.MOVE else 0.0)
					j = nxt[j]
			if c == 0: continue
			var q := Vector2(sx / c, sd / c); var l := q.distance_to(Vector2(x[i], d[i])); var v := c - q.y * 0.05
			if l >= float(P.min) and l <= float(P.range) + float(s.get("far", 0.0)) and v > bv: bv = v; best = q
	if bv > 0.0: s.aim = best; s.cd = P.period * float(s.get("haste", 1.0)); _state(i, St.ATTACK)
	else: s.cd = 0.15

func _finish() -> void:
	live_foe = 0; live_friend = 0
	for i in n:
		if not used[i]: continue
		flash[i] = maxf(0.0, flash[i] - DT * 6.5)
		if not alive[i]:
			st_t[i] += DT; x[i] += kx[i] * DT; d[i] += kd[i] * DT; kx[i] *= 0.9; kd[i] *= 0.9
			if sunk[i] and st_t[i] >= SPLASH and st_t[i] - DT < SPLASH: events.append([Ev.PLUNGE, 3.75 if sunk[i] == 2 else -3.75, d[i], i])
			if st_t[i] > CORPSE + 0.6: _release(i)
			continue
		if foe[i]:
			if d[i] < 0.0: # crossed the gate line: counted once and removed
				_release(i); gate_leaks += 1; events.append([Ev.GATE, x[i], 0.0, K[kind[i]].gate])
				if not gate_infinite: gate_hp = maxi(0, gate_hp - int(K[kind[i]].gate))
			else: live_foe += 1
		else: live_friend += 1
	if tick % 120 == 0: mine = mine.filter(func(id: int) -> bool: return not squads[id].dead)

func _release(i: int) -> void:
	alive[i] = 0; used[i] = 0; free.append(i)
	if not foe[i]: squads[squad[i]].m.erase(i)

func state_hash() -> int:
	return hash([tick, n, x, d, hp, st, alive, rng_state, gate_hp, kills] + ([] if works.is_empty() else [works]))
