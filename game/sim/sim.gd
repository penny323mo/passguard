class_name Sim extends RefCounted
## Fixed 60 Hz battle simulation. Holds no nodes. Depth d is the distance from the gate line; world z = -d.

enum Kind { ARCHER, GUARD, LANCER, LIGHT, AXE, GIANT }
enum St { IDLE, MOVE, ATTACK, HIT, LIFT, BRACE, BLOCK, DEAD, CHARGE }
enum Ev { SHOT, HIT, DEATH, GATE, STEEL, SLAM, MERGE, DROP, LIFT, CHARGE, REFUSE }
const NAMES: Array[String] = ["archer", "guard", "lancer", "light", "axe", "giant"]
const MAXU := 420
const DT := 1.0 / 60.0
const GX := 14          # spatial grid, 0.6 cell
const GD := 34
const GS := 0.6
const CORPSE := 2.0

var tick := 0
var n := 0                                   # high-water mark of unit slots
var alive := PackedByteArray(); var used := PackedByteArray()
var kind := PackedInt32Array(); var foe := PackedByteArray(); var squad := PackedInt32Array(); var slot := PackedInt32Array()
var x := PackedFloat32Array(); var d := PackedFloat32Array(); var px := PackedFloat32Array(); var pd := PackedFloat32Array()
var yaw := PackedFloat32Array(); var pyaw := PackedFloat32Array(); var hp := PackedFloat32Array()
var st := PackedInt32Array(); var st_t := PackedFloat32Array(); var cd := PackedFloat32Array(); var tgt := PackedInt32Array()
var fired := PackedByteArray(); var home := PackedFloat32Array(); var spd := PackedFloat32Array(); var gen := PackedInt32Array()
var flash := PackedFloat32Array(); var kx := PackedFloat32Array(); var kd := PackedFloat32Array(); var delay := PackedFloat32Array()
var var_a := PackedInt32Array()              # death variant
var engaged := PackedInt32Array()            # attackers on each friendly
var squads: Array = []                       # Dictionary per squad
var proj: Array = []                         # {x0,d0,x1,d1,t,dur,tgt,gen,dmg}
var events: Array = []                       # [type, x, d, extra]; drained by the view
var gate_hp := 5
var gate_leaks := 0
var kills := 0
var live_foe := 0
var live_friend := 0
var gate_infinite := false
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
	for a in [alive, used, foe, fired]: a.resize(MAXU)
	for a in [kind, squad, slot, st, tgt, gen, var_a, engaged, nxt]: a.resize(MAXU)
	for a in [x, d, px, pd, yaw, pyaw, hp, st_t, cd, home, spd, flash, kx, kd, delay]: a.resize(MAXU)
	head.resize(GX * GD)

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
	if tier == 1: return [Vector2(0, 0.10), Vector2(-0.30, -0.08), Vector2(0.30, -0.08)][s]
	return Vector2((s % 3 - 1) * sp, (1 - s / 3) * sp)

func spawn(k: int, is_foe: bool, ux: float, ud: float, sq: int, sl: int) -> int:
	var i: int = free.pop_back() if not free.is_empty() else n
	if i == n:
		if n >= MAXU: return -1
		n += 1
	used[i] = 1; alive[i] = 1; kind[i] = k; foe[i] = 1 if is_foe else 0; squad[i] = sq; slot[i] = sl
	x[i] = ux; d[i] = ud; px[i] = ux; pd[i] = ud; yaw[i] = 0.0 if is_foe else PI; pyaw[i] = yaw[i]; hp[i] = K[k].hp
	st[i] = St.IDLE; st_t[i] = rnd() * 2.0; cd[i] = rnd() * 0.3; tgt[i] = -1; fired[i] = 0; home[i] = ux; gen[i] += 1
	spd[i] = float(K[k].speed) * (0.96 + 0.08 * rnd()); flash[i] = 0; kx[i] = 0; kd[i] = 0; delay[i] = 0.1 * rnd(); var_a[i] = int(rnd() * 3.0); engaged[i] = 0
	return i

func add_friend(k: int, c: int, tier := 1) -> int:
	if squad_at(c) >= 0: return -1
	var id := squads.size(); var m: Array[int] = []
	for s in (3 if tier == 1 else 9):
		var o := slot_off(tier, s); m.append(spawn(k, false, cell_x(c) + o.x, cell_d(c) + o.y, id, s))
	squads.append({"foe": false, "kind": k, "tier": tier, "cell": c, "m": m, "lift": false, "lift_t": 0.0, "lx": 0.0, "ld": 0.0, "cd": 0.3, "form": 0.0, "vol": 0.0, "dead": false})
	mine.append(id); return id

func add_foes(k: int, cx: float, dep: float, cols: int, rows: int) -> int:
	var id := -1; var m: Array[int] = []; var sp := 0.34 if k != Kind.GIANT else 0.78
	for r in rows:
		for c in cols:
			var i := spawn(k, true, cx + (c - (cols - 1) * 0.5) * sp + (rnd() - 0.5) * 0.05, dep + r * sp * 1.05 + (rnd() - 0.5) * 0.06, id, r * cols + c)
			if i >= 0: m.append(i)
	return m.size()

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
	if s.foe or s.dead or s.lift: return false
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
	if c < 0: c = s.origin; res = 0; events.append([Ev.REFUSE, wx, wd, 0])
	elif o >= 0:
		var t: Dictionary = squads[o]
		if t.kind == s.kind and t.tier == 1 and s.tier == 1 and s.kind != Kind.LANCER: _merge(id, o); return 2
		t.cell = s.origin; t.form = 0.5; res = 3
	s.cell = c; s.form = 0.0
	for i: int in s.m:
		if alive[i]: _state(i, St.IDLE); var q := slot_off(s.tier, slot[i]); s.lx = cell_x(c); s.ld = cell_d(c); x[i] = s.lx + q.x; d[i] = s.ld + q.y; px[i] = x[i]; pd[i] = d[i]
	events.append([Ev.DROP, cell_x(c), cell_d(c), id]); return res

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

# ---------------------------------------------------------------- step
func _state(i: int, s: int) -> void: st[i] = s; st_t[i] = 0.0; fired[i] = 0

func hurt(i: int, dmg: float, fx: float, fd: float, by: int, push := 0.0) -> void:
	if not alive[i] or st[i] == St.LIFT and cfg.trial.lift_immune: return
	var k := kind[i]; var front := false
	if k == Kind.GUARD:                          # 120 degree frontal shield
		var a := absf(angle_difference(yaw[i], atan2(fx - x[i], -(fd - d[i]))))
		if a < deg_to_rad(60): dmg *= 0.6; front = true
	hp[i] -= maxf(1.0, roundf(dmg)); flash[i] = 1.0
	var dx := x[i] - fx; var dd := d[i] - fd; var l := maxf(sqrt(dx * dx + dd * dd), 0.01); push *= 0.25 if k == Kind.GIANT else 1.0
	kx[i] += dx / l * push; kd[i] += dd / l * push
	events.append([Ev.STEEL if front else Ev.HIT, x[i], d[i], by, dx / l, dd / l, k])
	if hp[i] <= 0.0:
		alive[i] = 0; _state(i, St.DEAD); events.append([Ev.DEATH, x[i], d[i], k])
		if foe[i]: kills += 1
	elif k == Kind.GUARD and st[i] in [St.IDLE, St.BRACE, St.BLOCK]: _state(i, St.BLOCK)
	elif k != Kind.GIANT and st[i] in [St.IDLE, St.MOVE] and not (k == Kind.ARCHER): _state(i, St.HIT)

func _grid() -> void:
	head.fill(-1)
	for i in n:
		if alive[i] and st[i] != St.LIFT:
			var g := clampi(int((x[i] + 4.2) / GS), 0, GX - 1) + clampi(int((d[i] + 1.8) / GS), 0, GD - 1) * GX
			nxt[i] = head[g]; head[g] = i

func _nearest(i: int, r: float, want_foe: int, half_w: float) -> int:
	var b := -1; var bv := r * r; var ux := x[i]; var ud := d[i]
	var gx0 := clampi(int((ux - r + 4.2) / GS), 0, GX - 1); var gx1 := clampi(int((ux + r + 4.2) / GS), 0, GX - 1)
	var gd0 := clampi(int((ud - r + 1.8) / GS), 0, GD - 1); var gd1 := clampi(int((ud + r + 1.8) / GS), 0, GD - 1)
	for gd in range(gd0, gd1 + 1):
		for gx in range(gx0, gx1 + 1):
			var j := head[gd * GX + gx]
			while j >= 0:
				if foe[j] == want_foe and st[j] != St.CHARGE:
					var dx := x[j] - ux; var dd := d[j] - ud; var v := dx * dx + dd * dd
					if want_foe == 0: v += 0.12 * maxi(0, engaged[j] - 1)     # spread attackers over the line
					if v < bv and absf(dx) < half_w: bv = v; b = j
				j = nxt[j]
	return b

func step() -> void:
	var t0 := Time.get_ticks_usec(); tick += 1
	for i in n: px[i] = x[i]; pd[i] = d[i]; pyaw[i] = yaw[i]
	_grid(); _friends(); _foes(); _charge(); _separate(); _projectiles(); _finish()
	us_last = Time.get_ticks_usec() - t0

func _turn(i: int, a: float, rate := 9.0) -> void: yaw[i] = lerp_angle(yaw[i], a, minf(1.0, rate * DT))
func _face(i: int, j: int, rate := 9.0) -> void: _turn(i, atan2(x[j] - x[i], d[i] - d[j]), rate)

func _friends() -> void:
	for id in mine:
		var s: Dictionary = squads[id]
		if s.dead or s.kind == Kind.LANCER: continue
		var any := false; var cx := cell_x(s.cell); var cdp := cell_d(s.cell)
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
		if s.kind == Kind.ARCHER and s.cd <= 0.0 and s.form <= 0.0:
			for i: int in s.m:
				if alive[i] and st[i] == St.IDLE:
					var t := _aim(i, s, volley)
					if t < 0: break
					tgt[i] = t; volley = true
			if volley:
				s.cd = K[0].period
				for i: int in s.m:
					if alive[i] and tgt[i] >= 0: delay[i] = (slot[i] / 3) * 0.05 * (1 if s.tier == 2 else 0) + rnd() * 0.03; _state(i, St.ATTACK); st_t[i] = -delay[i]
			else: s.cd = 0.1
		for i: int in s.m:
			if not alive[i]: continue
			any = true; st_t[i] += DT; cd[i] -= DT; var o := slot_off(s.tier, slot[i]); var hx := cx + o.x; var hd := cdp + o.y; var dx := hx - x[i]; var dd := hd - d[i]; var l := sqrt(dx * dx + dd * dd)
			if s.kind == Kind.ARCHER: _archer(i, s, l, dx, dd)
			else: _guard(i, s, l, dx, dd)
		if not any: s.dead = true

func _walk_to(i: int, l: float, dx: float, dd: float, form: float) -> bool:
	if l < 0.05: return false
	var v := maxf(1.1, l / maxf(form, 0.12)) if form > 0.0 else 1.1        # finish forming within merge_time
	var m := minf(v * DT, l); x[i] += dx / l * m; d[i] += dd / l * m
	if st[i] != St.MOVE: _state(i, St.MOVE)
	spd[i] = v; _turn(i, atan2(dx, -dd), 14.0); return true

func _archer(i: int, s: Dictionary, l: float, dx: float, dd: float) -> void:
	if st[i] == St.ATTACK:
		if tgt[i] >= 0 and st_t[i] < 0.45: _face(i, tgt[i], 12.0)
		if not fired[i] and st_t[i] >= 0.45:
			fired[i] = 1; var t := tgt[i]
			if t >= 0:
				var dist := Vector2(x[t] - x[i], d[t] - d[i]).length(); var dur := clampf(dist / 13.0, 0.18, 0.55)
				proj.append({"x0": x[i] + sin(yaw[i]) * 0.25, "d0": d[i] - cos(yaw[i]) * 0.25, "x1": x[t], "d1": d[t], "t": 0.0, "dur": dur, "tgt": t, "gen": gen[t], "dmg": float(K[0].dmg if s.tier == 1 else K[0].dmg9), "h1": 0.45 if kind[t] != Kind.GIANT else 0.9})
				events.append([Ev.SHOT, x[i], d[i], s.tier])
		if st_t[i] >= 1.0: _state(i, St.IDLE); tgt[i] = -1
		return
	if _walk_to(i, l, dx, dd, s.form): return
	if st[i] == St.MOVE or st[i] == St.LIFT or st[i] == St.HIT and st_t[i] > 0.36: _state(i, St.IDLE)
	_turn(i, PI, 6.0)

func _aim(i: int, s: Dictionary, _v: bool) -> int:
	## nearest to the gate inside range and 1.25 columns; members spread over the leading targets
	var best := -1; var bv := 1e9; var cx := cell_x(s.cell); var r2: float = K[0].range * K[0].range; var lat: float = K[0].lateral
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
			if t >= 0 and alive[t] and Vector2(x[t] - x[i], d[t] - d[i]).length() < 0.95 + float(K[kind[t]].radius): hurt(t, K[1].dmg, x[i], d[i], Kind.GUARD, 0.35)
		if st_t[i] >= 0.8: _state(i, St.BRACE)
		return
	if s.form > 0.0 or l > 0.22:
		if _walk_to(i, l, dx, dd, s.form): return
	if l > 0.01 and l < 0.22: x[i] += dx * 0.08; d[i] += dd * 0.08          # settle without a step
	if st[i] == St.BLOCK and st_t[i] < 0.34: return
	if tick % 5 == i % 5 or tgt[i] >= 0 and not alive[tgt[i]]: tgt[i] = _nearest(i, 1.1, 1, 9.0)
	var t := tgt[i]
	if t >= 0:
		_face(i, t, 7.0)
		if st[i] != St.BRACE: _state(i, St.BRACE)
		var reach := 0.62 + float(K[kind[t]].radius)
		if cd[i] <= 0.0 and Vector2(x[t] - x[i], d[t] - d[i]).length() < reach: _state(i, St.ATTACK); cd[i] = K[1].period
	else:
		if st[i] != St.IDLE: _state(i, St.IDLE)
		_turn(i, PI, 5.0)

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
	engaged.fill(0)
	for i in n:
		if foe[i] and alive[i] and tgt[i] >= 0: engaged[tgt[i]] += 1
	for i in n:
		if not foe[i] or not alive[i]: continue
		var k := kind[i]; var P: Dictionary = K[k]; st_t[i] += DT; cd[i] -= DT; var t := tgt[i]
		if t >= 0 and (not alive[t] or st[t] == St.LIFT or st[t] == St.CHARGE): t = -1; tgt[i] = -1
		var contact: float = P.contact; var tot: float = [0, 0, 0, 0.95, 1.1, 1.8][k]; var reach: float = float(P.range) + (0.26 if k != Kind.GIANT else 0.15)
		if st[i] == St.ATTACK:
			if t >= 0 and st_t[i] < contact * 0.8: _face(i, t, 8.0)
			if not fired[i] and st_t[i] >= contact:
				fired[i] = 1
				if k == Kind.GIANT:
					var sx := x[i] + sin(yaw[i]) * 0.7; var sd := d[i] - cos(yaw[i]) * 0.7; events.append([Ev.SLAM, sx, sd, 0])
					for j in n:
						if alive[j] and not foe[j] and (x[j] - sx) ** 2 + (d[j] - sd) ** 2 < 0.64: hurt(j, P.dmg, x[i], d[i], k, 0.5)
				elif t >= 0 and Vector2(x[t] - x[i], d[t] - d[i]).length() < reach + 0.15: hurt(t, P.dmg, x[i], d[i], k, 0.12)
			if st_t[i] >= tot: _state(i, St.IDLE)
			continue
		if st[i] == St.HIT:
			if st_t[i] < 0.36: continue
			_state(i, St.IDLE)
		if t < 0 and (tick + i) % 9 == 0 and d[i] < 4.0: t = _nearest(i, 1.5 if d[i] < 2.8 else 1.25, 0, 0.75 if d[i] > 2.2 else 0.95); tgt[i] = t
		var vx := 0.0; var vd := -1.0; var sp := spd[i]
		if t >= 0:
			var dx := x[t] - x[i]; var dd := d[t] - d[i]; var l := sqrt(dx * dx + dd * dd)
			if l < reach:
				_face(i, t, 8.0)
				if cd[i] <= 0.0: _state(i, St.ATTACK); cd[i] = float(P.period) * (0.95 + 0.1 * rnd())
				elif st[i] == St.MOVE: _state(i, St.IDLE)
				continue
			vx = dx / l; vd = dd / l
			if l > 1.7: tgt[i] = -1
		else:
			vx = clampf((home[i] - x[i]) * 0.8, -0.4, 0.4)
		# queue behind a comrade who stands still, or slip around him
		var ax := x[i] + vx * 0.36; var ad := d[i] + vd * (0.36 if k != Kind.GIANT else 0.62); var block := -1; var g := clampi(int((ax + 4.2) / GS), 0, GX - 1) + clampi(int((ad + 1.8) / GS), 0, GD - 1) * GX; var j := head[g]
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
			if t < 0: continue
			var v := float(P.distance) / float(P.time) * 1.08 * clampf(t / 0.30, 0.15, 1.0); d[i] += v * DT; spd[i] = v
			if t > float(P.time) + 0.15: # leaves at a gallop up the road edge; removed when out of the fight
				_release(i); continue
			for j in n: # riders swerve round giants, who stagger aside: neither side passes through the other
				if foe[j] and alive[j] and kind[j] == Kind.GIANT:
					var gx := x[i] - x[j]; var gd := d[j] - d[i]
					if gd > -0.75 and gd < 2.4 and absf(gx) < 0.74:
						var side := signf(gx) if absf(gx) > 0.03 else 1.0; var need := 0.74 - absf(gx); var near := clampf(2.2 - gd, 0.2, 1.0)
						x[i] = clampf(x[i] + side * minf(need, 3.0 * near * DT), -3.2, 3.2); x[j] = clampf(x[j] - side * minf(need, 3.0 * near * DT), -2.9, 2.9)
			for j: int in s.m:
				if j != i and alive[j] and absf(d[j] - d[i]) < 1.1 and absf(x[i] - x[j]) < 0.5: x[i] = clampf(x[i] + (1.0 if x[i] > x[j] or x[i] == x[j] and i > j else -1.0) * minf(0.25, 0.5 - absf(x[i] - x[j])) * 0.5, -3.2, 3.2)
			for j in n:
				if foe[j] and alive[j] and not s.hit.has(j * 1000 + gen[j]):
					var dx := x[j] - x[i]; var dd := d[j] - d[i]
					if absf(dx) < 0.36 + float(K[kind[j]].radius) * 0.5 and dd > -0.2 and dd < minf(0.95, 0.25 + t * 1.6): # the lance comes down during the first strides
						s.hit[j * 1000 + gen[j]] = true; hurt(j, P.dmg, x[i] + dx * 0.4, d[i], Kind.LANCER, 0.0); var sd := signf(dx) if absf(dx) > 0.02 else (1.0 if j % 2 else -1.0)
						if kind[j] != Kind.GIANT: kx[j] += sd * 3.4; kd[j] += 2.6
		if not any: s.dead = true

func _separate() -> void:
	for i in n:
		if not alive[i] or st[i] == St.LIFT or st[i] == St.CHARGE: continue
		if kx[i] != 0.0 or kd[i] != 0.0:
			x[i] = clampf(x[i] + kx[i] * DT, -3.1, 3.1); d[i] += kd[i] * DT; kx[i] *= 0.88; kd[i] *= 0.88
			if absf(kx[i]) + absf(kd[i]) < 0.02: kx[i] = 0.0; kd[i] = 0.0
		var ri: float = K[kind[i]].radius; var gx := clampi(int((x[i] + 4.2) / GS), 0, GX - 1); var gd := clampi(int((d[i] + 1.8) / GS), 0, GD - 1); var ox := 0.0; var od := 0.0
		for a in range(maxi(0, gd - 1), mini(GD, gd + 2)):
			for b in range(maxi(0, gx - 1), mini(GX, gx + 2)):
				var j := head[a * GX + b]
				while j >= 0:
					if j != i and alive[j] and st[j] != St.CHARGE and st[j] != St.LIFT and (foe[i] or foe[j]):
						var dx := x[i] - x[j]; var dd := d[i] - d[j]; var m: float = ri + float(K[kind[j]].radius); var l2 := dx * dx + dd * dd
						if l2 < m * m and l2 > 1e-7:
							var l := sqrt(l2); var w := 0.5 if foe[i] == foe[j] else (0.9 if foe[i] else 0.06)
							if kind[i] == Kind.GIANT and kind[j] != Kind.GIANT: w *= 0.3
							elif kind[j] == Kind.GIANT and kind[i] != Kind.GIANT: w = minf(1.0, w * 1.7)
							var p := (m - l) / l * w * 0.45; ox += dx * p; od += dd * p
					j = nxt[j]
		x[i] += clampf(ox, -0.03, 0.03); d[i] += clampf(od, -0.03, 0.03)

func _projectiles() -> void:
	var w := 0
	for p: Dictionary in proj:
		p.t += DT; var t: int = p.tgt; var ok: bool = alive[t] == 1 and gen[t] == p.gen
		if ok: p.x1 = x[t]; p.d1 = d[t]
		if p.t >= p.dur:
			if ok: hurt(t, p.dmg, p.x0, p.d0, Kind.ARCHER, 0.25)
			else: events.append([Ev.HIT, p.x1, p.d1, -1, 0.0, 1.0, -1])
			continue
		proj[w] = p; w += 1
	proj.resize(w)

func _finish() -> void:
	live_foe = 0; live_friend = 0
	for i in n:
		if not used[i]: continue
		flash[i] = maxf(0.0, flash[i] - DT * 6.5)
		if not alive[i]:
			st_t[i] += DT; x[i] += kx[i] * DT; d[i] += kd[i] * DT; kx[i] *= 0.9; kd[i] *= 0.9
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
	return hash([tick, n, x, d, hp, st, alive, rng_state, gate_hp, kills])
