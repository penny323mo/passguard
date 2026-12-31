class_name Tale extends Realm
## The hero story mode (docs/specs/HERO-STORY.md, PG-REQ-244): one commander led by hand, four skills, squads that march by themselves, and an enemy commander who fights back.
## Built on the strategy mode's field: its soldiers, keeps, rings and watchtowers. Nobody gathers and nothing is bought. Holds no nodes.
var T: Dictionary; var tale := {}; var H: Dictionary; var who := "huo"
var me := -1; var band := -1 ## the hero's body and his squad; -1 while he is down
var want := Vector2.ZERO; var walking := false; var lock := -1 ## where he was sent, whom he was told to strike
var level := 1; var xp := 0.0; var cool := [0.0, 0.0, 0.0, 0.0]; var perks: Array = []; var offer: Array = []; var back := 0.0; var fallen := 0
var ward := 0.0; var fly := {} ## a dash: {x, d (to), t}
var rival := -1; var lord_back := 0.0; var lord_level := 1; var lord_cool := 9.0; var felled := 0; var lord_runs := false; var turn := 0; var chase := [] ## which of his two arts comes next; bolts still to be sent after the hero
var lord_blows := 0; var lord_at := -1 ## how often he has struck, and when last
var raged := false ## below half his strength he strikes sooner, once a life
var dens: Array = [] ## the outlaw camps off the roads: {x, d, ids, t (seconds until others move in)}
var silver := 0.0; var gear := {}; var blows := 0; var aegis := 0.0; var aegis_t := 0.0; var calm := 0.0 ## what he carries: {name: rank}; the clocks of its second-rank powers
var chief_t := 0.0; var chief_at := -1; var chief_id := -1; var chiefs_down := 0; var fury := 0.0 ## the outlaw chief: when he comes, which camp he holds, his body; how long the army still burns after his fall
var wave_t := 0.0; var waves := 0; var hush := false ## held still while they talk

## The road home (fifth chapter, PG-REQ-266 to 269) asks for other things than ground and walls:
## escort: a wagon goes from our keep to a far place while someone of ours walks with it, stops for every enemy beside it, and can be broken up; men lie in the grass along its road.
## bring: whoever clears a camp frees villagers, who make for our keep on their own feet; so many must arrive.
## burn: every camp is a store that burns for good once it is cleared, before the time is out; after each one riders come for the commander.
var brought := 0; var burnt := 0; var traps: Array = [] ## wagons or people brought to safety; stores burnt; the squads lying in wait: {id, x, d}
func road(a: Vector2, b: Vector2) -> Array: ## the turnings of the way from one place to another
	var l := [a]; var p := a
	for i in 60:
		if p.distance_to(b) < 0.2: break
		p = lie.way(p, b); l.append(p)
	return l
func _roll_out() -> void: ## a wagon leaves the gate, and those who know its road lie down beside it
	var at := keep_at(0) + Vector2(0, 2.0); var to := Vector2(goal.to[0], goal.to[1]); var full := float(goal.hp)
	cart = {"x": at.x, "d": at.y, "own": 0, "take": 1.0, "yaw": 0.0, "from": 1.0, "halt": true, "gone": 0.0, "hp": full, "full": full, "vx": at.x, "vd": at.y}; carts += 1
	notes.append({"type": "convoy", "side": 0, "x": at.x, "d": at.y}); var way := road(at, to); var l := []
	for g: Array in bush:
		var o := Vector2(g[0], g[1]); var near := 1e9; if o.distance_to(at) < 6.0: continue
		for i in range(1, way.size()): near = minf(near, o.distance_to(Geometry2D.get_closest_point_to_segment(o, way[i - 1], way[i])))
		if near < 3.4: l.append([near, o])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if absf(a[0] - b[0]) > 0.001 else a[1].x < b[1].x)
	for i in mini(int(goal.traps), l.size()): var id := muster(1, Kind.ARCHER if i % 2 else Kind.LIGHT); squads[id].den = true; _put(id, l[i][1]); traps.append({"id": id, "x": l[i][1].x, "d": l[i][1].y})
func _convoy() -> void:
	if goal.type != "escort": return
	if cart.is_empty():
		cart_t -= DT; if cart_t <= 0.0: _roll_out()
		return
	var p := Vector2(cart.x, cart.d); var ours := false; var theirs := false; var led_ := alive_me() and at_me().distance_to(p) < 3.4
	for i in n:
		if not alive[i] or veil[i] or kind[i] == Kind.PEASANT: continue
		var l := Vector2(x[i], d[i]).distance_to(p)
		if foe[i]: theirs = theirs or l < 1.9
		else: ours = ours or l < 2.8
	for t: Dictionary in traps.duplicate(): if Vector2(t.x, t.d).distance_to(p) < 3.6 or squads[t.id].dead or not squads[t.id].get("hid", true) and clock() > 3.0 and tick % 30 == 0 and Vector2(t.x, t.d).distance_to(at_me()) < 3.0: squads[t.id].erase("den"); squads[t.id].hunt = true; traps.erase(t)
	cart.take = cart.hp / cart.full; cart.halt = theirs or not ours; if not theirs: cart.hp = minf(cart.full, cart.hp + cart.full * 0.004 * DT)
	if cart.halt: return
	var to := Vector2(goal.to[0], goal.to[1])
	if p.distance_to(to) < 0.5:
		brought += 1; notes.append({"type": "convoy_in", "side": 0, "x": p.x, "d": p.y}); silver += 60.0
		for t: Dictionary in traps: squads[t.id].erase("den")
		traps = []; cart = {}; cart_t = 9.0; if brought >= int(goal.n): _end(0, "escort")
		return
	if tick % 24 == 0 or p.distance_to(Vector2(cart.vx, cart.vd)) < 0.25: var w := lie.way(p, to); cart.vx = w.x; cart.vd = w.y
	var v := Vector2(cart.vx, cart.vd) - p; var turn := atan2(v.x, v.y); cart.yaw = lerp_angle(cart.yaw, turn, minf(1.0, DT * 2.4))
	v = v.limit_length(float(goal.pace) * (1.0 if led_ else 0.62) * DT * clampf(cos(angle_difference(cart.yaw, turn)), 0.2, 1.0)); cart.x += v.x; cart.d += v.y; cart.gone += v.length()
var raid_t := 10.0 ## when the next raiders ride out
func _raid(at: Vector2, k: int, far_ := 5.0) -> bool: ## raiders ride from the nearest camp that still stands; with every camp cleared nobody comes
	var best := 1e9; var from := {}
	for c: Dictionary in dens:
		var l := Vector2(c.x, c.d).distance_to(at); if not c.ids.is_empty() and l > far_ and l < best: best = l; from = c
	if from.is_empty(): return false
	var id := muster(1, k); squads[id].hunt = true; _put(id, Vector2(from.x, from.d) + Vector2(0.4, 0.9)); notes.append({"type": "raid", "side": 1, "x": from.x, "d": from.d}); return true
func _raiders() -> void:
	if goal.type != "escort" or cart.is_empty(): return
	raid_t -= DT; if raid_t <= 0.0: raid_t = float(goal.raid); _raid(Vector2(cart.x, cart.d), [Kind.LANCER, Kind.LIGHT, Kind.GUARD][(tick / 60) % 3], 3.0)
## Rings are not given up: once enough of them are held for the count to run, companies march from his keep for the held ring that lies farthest from our commander (PG-REQ-335).
var back_t := 0.0; var back_n := 0 ## how many times they have come; there is an end to it
func _retake() -> void:
	if goal.type != "hold" or not goal.has("back") or back_n >= int(goal.back.n): return
	if hold[0] <= 0.0: back_t = float(goal.back.first); return
	back_t -= DT; if back_t > 0.0: return
	back_t = float(goal.back.every); var at_ := -1; var far_ := -1.0
	for i in sites.size(): var v := at_me().distance_to(Vector2(sites[i].x, sites[i].d)); if sites[i].own == 0 and v > far_: far_ = v; at_ = i
	if at_ < 0: return
	back_n += 1
	for k: String in goal.back.men:
		if count(1) >= int(T.wave.most) + int(goal.back.over): break
		squads[muster(1, kind_id(k))]["back"] = at_
	notes.append({"type": "retake", "side": 1, "nth": back_n, "x": sites[at_].x, "d": sites[at_].d})
func _at_cart(i: int) -> bool: return goal.type == "escort" and foe[i] == 1 and not cart.is_empty() and kind[i] != Kind.CATAPULT and Vector2(x[i], d[i]).distance_to(Vector2(cart.x, cart.d)) < (3.2 if kind[i] == Kind.ARCHER else 1.15)
func _hack(i: int) -> void: ## one who has reached the wagon and has nobody to fight strikes at it
	var P: Dictionary = K[kind[i]]; var to := atan2(cart.x - x[i], d[i] - cart.d); var by := 0.45 if kind[i] == Kind.ARCHER else float(P.contact)
	_turn(i, to, 9.0)
	if st[i] != St.ATTACK:
		if cd[i] <= 0.0: _state(i, St.ATTACK); cd[i] = float(P.period)
		elif st[i] == St.MOVE: _state(i, St.IDLE)
		return
	if not fired[i] and st_t[i] >= by:
		fired[i] = 1; cart.hp -= float(P.dmg); notes.append({"type": "cart_hit", "side": 1, "x": cart.x, "d": cart.d, "fx": x[i], "fd": d[i], "shot": kind[i] == Kind.ARCHER})
		if cart.hp <= 0.0: notes.append({"type": "convoy_lost", "side": 1, "x": cart.x, "d": cart.d}); cart = {}; _end(1, "escort"); return
	if st_t[i] >= (1.0 if kind[i] == Kind.ARCHER else float(P.total)): _state(i, St.IDLE)
func _homeward() -> void: ## villagers who have reached the keep are safe
	if goal.type != "bring" or tick % 12 != 5: return
	for id in squads.size():
		var q: Dictionary = squads[id]; if q.dead or not q.has("home"): continue
		for i: int in (q.m as Array).duplicate(): if alive[i] and Vector2(x[i], d[i]).distance_to(keep_at(0)) < 3.0: _release(i); brought += 1; notes.append({"type": "saved", "side": 0, "x": x[i], "d": d[i]})
	if brought >= int(goal.n): _end(0, "bring")
func _torch() -> void: ## a cleared store is set alight by the commander who stands in it for a while; it burns for good
	if goal.type != "burn": return
	for c: Dictionary in dens:
		if c.has("ash") or not c.ids.is_empty(): continue
		var here := false; var p := Vector2(c.x, c.d); if alive_me() and at_me().distance_to(p) < 2.0: here = not _them().any(func(j: int) -> bool: return Vector2(x[j], d[j]).distance_to(p) < 2.6)
		c.fire = clampf(float(c.get("fire", 0.0)) + (DT / float(goal.torch) if here else -DT * 0.1), 0.0, 1.0); if here: c.t = maxf(c.t, 1.0)
		if c.fire < 1.0: continue
		c.ash = true; c.t = INF; burnt += 1; notes.append({"type": "burnt", "side": 0, "x": c.x, "d": c.d}); if burnt >= int(goal.n): _end(0, "burn"); return
		_raid(at_me(), Kind.LANCER); _raid(at_me(), Kind.LIGHT)
## Banners (PG-REQ-320): each side has one standing before its keep. A commander who stands at theirs takes it up, walks slower with it and must bring it to our keep; if he falls it lies there until he or another picks it up,
## their men set it up again, or it has lain too long. Their riders come for ours in the same way; whoever of ours touches ours sends it home. So many of theirs win, so many of ours lost lose.
var staves: Array = [] ## [ours, theirs]: {x, d, hx, hd (where it belongs), by (who bears it, -1), gen, t (how far it is taken up), b (how far it is set up again), idle}
var stolen := 0; var thief_t := 0.0; var thieves := 0
func _plant() -> void:
	for s in 2:
		var p := keep_at(s) + Vector2(0, 1.9 if s == 0 else -1.9); var left := float(goal.off[s]); var way := road(p, keep_at(1 - s) + Vector2(0, -1.9 if s == 0 else 1.9))
		for i in range(1, way.size()): var l: float = way[i].distance_to(way[i - 1]); p = way[i - 1].move_toward(way[i], minf(l, left)); left -= l; if left <= 0.0: break
		staves.append({"x": p.x, "d": p.y, "hx": p.x, "hd": p.y, "by": -1, "gen": 0, "t": 0.0, "b": 0.0, "idle": 0.0})
	thief_t = float(goal.first); _watch()
func _watch() -> void: ## who stands guard over their banner: more of them for every one they have lost
	var l: Array = (goal.watch as Array).duplicate(); for i in brought: l.append(["guard", "archer", "giant"][i % 3])
	for i in l.size(): var id := muster(1, kind_id(l[i])); squads[id].den = true; squads[id].watch = true; _put(id, at_stave(1) + Vector2(1.5 * (i - (l.size() - 1) * 0.5), -1.0 if i % 2 == 0 else 0.7))
func _ride_out() -> void: ## riders for our banner; in the harder battles two troops from the third time on
	thieves += 1; _stave_note("thieves", 0)
	for v in 2 if int(tale.hard) >= 3 and thieves >= 3 else 1: var id := muster(1, Kind.LANCER); squads[id].thief = true; squads[id].lane = (thieves + v) % 2
func bearer(s: int) -> int: return int(staves[s].by) if not staves.is_empty() and staves[s].by >= 0 and alive[staves[s].by] and gen[staves[s].by] == staves[s].gen else -1 ## who carries the banner of side s
func bears(i: int) -> bool: return not staves.is_empty() and i >= 0 and (bearer(0) == i or bearer(1) == i)
func at_stave(s: int) -> Vector2: return Vector2(staves[s].x, staves[s].d)
func stave_home(s: int) -> bool: return staves[s].by < 0 and at_stave(s).distance_to(Vector2(staves[s].hx, staves[s].hd)) < 0.1
func _set_up(s: int) -> void: staves[s].merge({"x": staves[s].hx, "d": staves[s].hd, "by": -1, "t": 0.0, "b": 0.0, "idle": 0.0}, true)
func _stave_note(what: String, s: int) -> void: notes.append({"type": what, "side": s, "x": staves[s].x, "d": staves[s].d})
func _banners() -> void:
	if goal.type != "flags" or out != Out.RUN: return
	thief_t -= DT
	if thief_t <= 0.0:
		thief_t = float(goal.gap)
		if not squads.any(func(q: Dictionary) -> bool: return not q.dead and q.has("thief")): _ride_out()
	for s in 2:
		var z: Dictionary = staves[s]; var i := bearer(s)
		if i >= 0:
			z.x = x[i]; z.d = d[i]
			if at_stave(s).distance_to(keep_at(1 - s)) < 3.0:
				_stave_note("flag_in", s); _set_up(s)
				if s == 1: brought += 1; silver += 80.0; if brought >= int(goal.n): _end(0, "flags"); return
				if s == 1: _watch()
				if s == 0: stolen += 1; if stolen >= int(goal.let): _end(1, "flags"); return
			continue
		if z.by >= 0: z.by = -1; z.t = 0.0; z.b = 0.0; z.idle = 0.0; _stave_note("flag_down", s)
		var home_ := stave_home(s); var p := at_stave(s); var taker := -1; var keeper := false
		for j in n:
			if not alive[j] or veil[j] or Vector2(x[j], d[j]).distance_to(p) > 1.05: continue
			if int(foe[j]) == s: keeper = keeper or kind[j] != Kind.PEASANT
			elif taker < 0 and (s == 1 and owner_of(j) >= 0 and not _flies(j) or s == 0 and squads[squad[j]].has("thief")): taker = j
		if not home_:
			z.idle += DT; z.b = clampf(float(z.b) + (DT / (0.05 if s == 0 else 2.6) if keeper and taker < 0 else -DT), 0.0, 1.0)
			if z.b >= 1.0 or z.idle > 25.0: _set_up(s); _stave_note("flag_home", s); continue
		z.t = clampf(float(z.t) + (DT / (float(goal.take) if home_ else 0.5) if taker >= 0 else -DT), 0.0, 1.0)
		if z.t < 1.0: continue
		z.by = taker; z.gen = gen[taker]; z.t = 0.0; _stave_note("flag_up", s)
		if s != 1 or not home_: continue
		for q: Dictionary in squads: if q.has("watch") and not q.dead: q.erase("den"); q.erase("watch"); q.hunt = true # the guard runs after him
		_raid(p, Kind.LIGHT, 0.0); for v in brought + 1: _raid(p, Kind.LANCER, 0.0)
func _go(i: int, to: Vector2, k: float) -> bool: return super(i, to, k * (float(T.burden) if bears(i) else 1.0)) # a banner is heavy
func _steals(i: int) -> bool: ## one who came for the banner fights only whoever stands in his way
	if staves.is_empty() or squad[i] < 0 or not squads[squad[i]].has("thief"): return false
	if bearer(0) == i: _go(i, keep_at(1) - Vector2(0, 1.6), 1.0); return true
	if bearer(0) >= 0 or _nearest(i, 1.3, 0, 9.0) >= 0: return false
	if at_stave(0).distance_to(Vector2(x[i], d[i])) > 0.4: _go(i, at_stave(0), 1.0)
	elif st[i] == St.MOVE: _state(i, St.IDLE)
	return true
func walkers() -> Array: return range(n).filter(func(i: int) -> bool: return alive[i] == 1 and not foe[i] and kind[i] == Kind.PEASANT) ## the villagers on their way

## The fourth and the last war of the fifth chapter: three commanders in one war. The finger leads one of them; the others think for themselves. Everything that is a commander's own is kept in his place in `team`
## and taken out when it is his turn, so that every rule of the mode is written for one commander only.
var team: Array = []; var cur := 0; var lead := 0 ## whose things are out just now; whom the finger leads
var close := false ## the others keep to his side instead of going their own ways
func _load(j: int) -> void:
	if j == cur or team.is_empty(): return
	team[cur] = {"me": me, "band": band, "want": want, "walking": walking, "lock": lock, "level": level, "xp": xp, "cool": cool, "perks": perks, "offer": offer, "back": back, "ward": ward, "fly": fly, "gear": gear, "blows": blows, "aegis": aegis, "aegis_t": aegis_t, "calm": calm, "who": who}
	cur = j; var o: Dictionary = team[j]; me = o.me; band = o.band; want = o.want; walking = o.walking; lock = o.lock; level = o.level; xp = o.xp; cool = o.cool; perks = o.perks; offer = o.offer; back = o.back; ward = o.ward; fly = o.fly; gear = o.gear; blows = o.blows; aegis = o.aegis; aegis_t = o.aegis_t; calm = o.calm; who = o.who
	_learnt()
## Masteries (PG-REQ-287): at two levels a commander does not get stronger but different: one of his first three skills turns into something new. Taken ones stand among his talents as x_<skill>.
var made := {} ## his skills with what he has mastered laid over them
var combo := {} ## which commander may charge a second time, and for how long
var owed: Array = [] ## shocks that still have to come out of the ground
func _learnt() -> void:
	var l: Array = perks.filter(func(k: String) -> bool: return k.begins_with("x_")); if l.is_empty(): H = T.heroes[who]; return
	var key := who + "".join(l)
	if not made.has(key):
		var h: Dictionary = (T.heroes[who] as Dictionary).duplicate(true); made[key] = h
		for S: Dictionary in h.skills: if "x_" + S.id in l: S.merge(T.mastery[S.id], true)
	H = made[key]
func _shocks() -> void:
	for z: Dictionary in owed.duplicate():
		z.t -= DT; if z.t > 0.0: continue
		owed.erase(z); _shock(z, Vector2(z.x, z.d), float(z.g))
func _shock(P: Dictionary, at: Vector2, g: float) -> void: _round(at, float(P.r), float(P.dmg) * g, float(P.push), float(P.stun)); notes.append({"type": "shock", "side": 0, "x": at.x, "d": at.y, "r": float(P.r)}); events.append([Ev.SLAM, at.x, at.y, 0])
## The fourth commander (PG-REQ-292) moves other people about. A tug takes a man through the air or along the ground: {i, gen, x0, d0, x, d, t, dur, wait, up, end}; `end` is the shock where he lands.
var tugs: Array = []
var axes: Array = [] ## axes on their way out and back: {o (whose), x, d, tx, td, t, out, dmg, wide, stay, hit}
var spins := {} ## commander -> how long he still whirls
func _pull(i: int) -> int: return 4 if owner_of(i) >= 0 else 1 ## a commander is worth four at the side of a boat
func _tug(j: int, to: Vector2, dur: float, up: float, end := {}, wait := 0.0) -> void:
	to = dry(Vector2(clampf(to.x, 0.3 - HALF, HALF - 0.3), clampf(to.y, 1.9, LONG - 2.2)), 1); tugs = tugs.filter(func(z: Dictionary) -> bool: return z.i != j)
	tugs.append({"i": j, "gen": gen[j], "x0": x[j], "d0": d[j], "x": to.x, "d": to.y, "t": -wait, "dur": dur, "up": up, "end": end}); _stun(j, (dur + wait + 0.35) * 2.0)
func _tugs() -> void:
	for z: Dictionary in tugs.duplicate():
		var j: int = z.i
		if not alive[j] or gen[j] != z.gen: tugs.erase(z); continue
		z.t += DT; if z.t < 0.0: continue
		var u := minf(1.0, float(z.t) / float(z.dur)); x[j] = lerpf(z.x0, z.x, u); d[j] = lerpf(z.d0, z.d, u); if u < 1.0: continue
		tugs.erase(z); if (z.end as Dictionary).is_empty(): continue
		var P: Dictionary = z.end; hurt(j, float(P.dmg) * float(P.g), z.x, z.d - 0.1, Kind.GENERAL, 0.0); _shock(P, Vector2(z.x, z.d), float(P.g))
func _axes() -> void:
	for z: Dictionary in axes.duplicate():
		z.t += DT; var b := body(z.o); var from := Vector2(z.x, z.d); var far_ := Vector2(z.tx, z.td); var home_ := Vector2(x[b], d[b]) if b >= 0 else from; var p := far_; var leg := 0; var out: float = z.out; var stay: float = z.stay
		if z.t < out: p = from.lerp(far_, sin(z.t / out * PI * 0.5))
		elif z.t < out + stay: leg = 1 + int((z.t - out) / 0.3)
		else: leg = 99; var u := minf(1.0, (z.t - out - stay) / out); p = far_.lerp(home_, u * u); if u >= 1.0: axes.erase(z)
		z.at = [p.x, p.y]
		for j: int in _them(): var key := j * 100 + leg; if not z.hit.has(key) and Vector2(x[j], d[j]).distance_to(p) < float(z.wide): z.hit[key] = 1; hurt(j, float(z.dmg), p.x, p.y, Kind.GENERAL, 0.15)
func _whirl() -> void: ## his own clock, once for every commander
	if not spins.has(cur): return
	var S: Dictionary = H.skills[3]; var was: float = spins[cur]; spins[cur] = was - DT
	if not alive_me() or spins[cur] <= 0.0: spins.erase(cur); return
	if int(was / float(S.gap)) != int(float(spins[cur]) / float(S.gap)): _round(at_me(), float(S.r), float(S.dmg) * art_k(), 0.22, 0.12); events.append([Ev.SWEEP, x[me], d[me], yaw[me]])
func _each(f: Callable) -> void: ## the same for every commander
	if team.is_empty(): f.call(); return
	var was := cur; for j in team.size(): _load(j); f.call()
	_load(was)
func body(j: int) -> int: return me if j == cur or team.is_empty() else int(team[j].me)
func his(j: int, k: String) -> Variant: return get(k) if j == cur or team.is_empty() else team[j][k]
func owner_of(i: int) -> int: ## which commander a man is; -1 for a common soldier
	if i == me: return cur
	if foe[i] or kind[i] != Kind.GENERAL and kind[i] != Kind.HERO: return -1
	for j in team.size(): if j != cur and int(team[j].me) == i: return j
	return -1
func full_of(i: int) -> float: ## the whole strength of any man
	var o := owner_of(i); if o < 0 or o == cur: return max_hp(int(foe[i]), kind[i])
	var was := cur; _load(o); var v := max_hp(0, kind[i]); _load(was); return v
func _nearest_of(p: Vector2) -> int: ## the living commander nearest to a place
	var best := 1e9; var o := cur
	for j in team.size(): var b := body(j); if b >= 0 and alive[b]: var l := Vector2(x[b], d[b]).distance_to(p); if l < best: best = l; o = j
	return o
func switch(j: int) -> bool: ## the finger passes to another commander
	if team.is_empty() or j == lead or body(j) < 0: return false
	_load(j); lead = j; lock = -1; want = at_me(); walking = false; _write(0, ["lead", j]); notes.append({"type": "lead", "side": 0, "who": who}); return true
func _pass_on() -> void: ## when he falls, whoever is nearest takes over
	if team.is_empty() or alive_me(): return
	for j in team.size(): if body(j) >= 0 and alive[body(j)]: switch(_nearest_of(keep_at(1)) if body(_nearest_of(keep_at(1))) >= 0 else j); return
func _spoils() -> void: ## a boat taken pays in silver here
	for e: Dictionary in notes: if e.type == "boat_us" and not e.has("paid"): e.paid = true; silver += 90.0; _each(func() -> void: gain(40.0))
func _own_step() -> void: _tend(); _whirl(); _think()
func _think() -> void: ## one whom nobody leads: he goes with a company, fights what is near, uses his skills, and turns back when badly hurt
	if cur == lead or not alive_me() or not fly.is_empty() or (tick + cur * 7) % 20 != 0: return
	var here := at_me(); var part := hp[me] / max_hp(0, kind[me]); var home_ := keep_at(0)
	if bears(me): go(home_ + Vector2(0.0, 1.8)); return # whoever has it brings it home
	if goal.type == "flags" and part > 0.28 and bearer(1) < 0 and not stave_home(1) and at_stave(1).distance_to(here) < 6.0: go(at_stave(1)); return
	if part > 0.28 and _answer(): return
	if part < 0.28 or part < 0.85 and here.distance_to(home_) < float(T.rest.reach): go(home_ + Vector2(1.2 * (cur - 1), 1.8)); return
	var near := 0; var t := -1; var best := 6.0
	for i in n:
		if not alive[i] or not foe[i] or veil[i]: continue
		var l := Vector2(x[i], d[i]).distance_to(here); if l < 2.6: near += 3 if kind[i] == Kind.GENERAL else 1
		if l < best: best = l; t = i
	var reach := float(H.reach)
	if t >= 0:
		for i in 4:
			var S: Dictionary = H.skills[i]; if why_not(i) != "": continue
			match String(S.type):
				"heal": if part > 0.7: continue
				"ward": if part > 0.6 or near < 3: continue
				"leap": if part > 0.6 or best > 1.6: continue
				"call": pass
				"hook": if best < 1.5 or best > float(S.range): continue
				"toss": if best > 1.6: continue
				"whirl": if near < 4: continue
				_: if near < 3 and (reach < 2.5 or best > float(S.range)): continue
			use(i, aim_for(i)); return
	var leash := home_ # where he would be if there were nothing to fight
	if close: var b := int(team[lead].me); leash = (Vector2(x[b], d[b]) if b >= 0 else home_ + Vector2(0, 2)) + Vector2(1.3 * (1 if cur > lead else -1) * [0, 1, 2, -1][absi(cur - lead)], -0.5)
	else:
		var far_ := 1e9
		for id in squads.size():
			var q: Dictionary = squads[id]; if q.dead or q.side != 0 or q.kind in [Kind.GENERAL, Kind.HERO] or q.m.is_empty(): continue
			var c := Vector2(x[q.m[0]], d[q.m[0]]); var l := c.distance_to(keep_at(1)) + (0.0 if int(q.get("lane", 0)) == cur % 2 else 30.0); if l < far_: far_ = l; leash = c + (home_ - c).normalized() * (0.4 if reach < 2.5 else 1.8)
	if t >= 0 and best < (3.6 if close else 5.0) and Vector2(x[t], d[t]).distance_to(leash) < 7.0: strike(t)
	elif leash.distance_to(here) > 1.0: go(leash)
static func conf() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://data/tale.json"))
static func war_of(t: Dictionary, id: String) -> Dictionary:
	for w: Dictionary in t.wars: if w.id == id: return w
	for w: Dictionary in t.trek.road: if w.id == id: return w
	return {}
static func _prep(c: Dictionary, t: Dictionary) -> Dictionary: ## the strategy mode's rules without its economy
	var o := c.duplicate(true); o.start = {"stock": [0, 0, 0], "peasant": 0, "light": 0}; o.limit = 900.0; o.caravan.first = 1e9; o.site.siege = 1e9; o.site.from = 1e9; o.brace.from = 1e9
	for k: String in t.wave.men: o.train[k].men = t.wave.men[k]
	o.train.hero = {"men": 1, "age": 1}; return o
## A war that has been won can be fought again as a trial (PG-REQ-271): stronger enemy commanders and one rule of its own, set by the war and never chosen.
var guest := "" ## who stands in, or goes along
var rule := "" ## bare: no armoury. wrath: their commander is enraged from the start and soon back. tide: horsemen in every wave. once: whoever falls loses the war. slow: skills take longer. nest: twice the men in every camp, and the chief comes early.
func _init(c: Dictionary, t: Dictionary, id: String, seed_ := 1, again := false, by_ := "", land_ := "") -> void: ## by_: a commander who stands in on the road of beacons
	var w := war_of(t, id); if land_ != "" and land_ != w.land: w = w.duplicate(); w.land = land_ # begun before the war was moved to another land
	super(_prep(c, t), seed_, "boom", w.land, 1); T = t; silver = float(t.gear.start); chief_t = float(t.chief.first); tale = w.duplicate(); rained(w.sky); if again: rule = String(w.rule); tale.might = float(w.might) * float(t.trial.might); if rule == "nest": chief_t = float(t.trial.chief)
	if by_ != "" and w.has("team"): w = w.duplicate(); w.team = (w.team as Array) + [by_]; tale.team = w.team; tale["in"] = (w["in"] as Array) + [[by_, t.trek.guest.with]] ## kept to the end, he goes with the three
	guest = by_; war = id; goal = (w.goal as Dictionary).duplicate(); who = w.get("team", [w.get("by", w.hero)])[0]
	if by_ != "" and not w.has("team"): who = by_; tale["in"] = (w["in"] as Array) + [[by_, t.trek.guest["in"]]]; tale.out = [by_, t.trek.guest.out]
	H = t.heroes[who]
	side[1].full = roundf(side[1].full * float(w.get("keep", 1.0))); side[1].hp = side[1].full; wave_t = float(t.wave.first)
	if w.has("rings"): sites = (w.rings as Array).map(func(k: float) -> Dictionary: return sites[int(k)])
	for z: Dictionary in sites:
		var o := Vector2(z.x, z.d); var gap_ := o.distance_to(keep_at(0)) - o.distance_to(keep_at(1)); var s := -1 if absf(gap_) < 1.5 else (0 if gap_ < 0.0 else 1)
		if s >= 0: z.own = s; z.take = 1.0 if s == 0 else -1.0; z.fort = 1.0
	if lie: for p: Array in lie.camps: dens.append({"x": p[0], "d": p[1], "ids": [], "t": 0.0})
	for k: String in w.get("team", []): team.append({"me": -1, "band": -1, "want": Vector2.ZERO, "walking": false, "lock": -1, "level": 1, "xp": 0.0, "cool": [0.0, 0.0, 0.0, 0.0], "perks": [], "offer": [], "back": 0.0, "ward": 0.0, "fly": {}, "gear": {}, "blows": 0, "aegis": 0.0, "aegis_t": 0.0, "calm": 0.0, "who": k})
	if goal.type == "escort": cart_t = 4.0
	if goal.type == "flags": _plant()
	_dens(); _each(_rise); if w.lord != "": _lord_rise()
	events.clear(); notes.clear()

# ---------------------------------------------------------------- strengths
var boons: Array = [] ## what the road of beacons gave (sim/trek.gd): it holds for every commander on the field
func bless(l: Array) -> void:
	boons = l.duplicate(); if "purse" in boons: silver += float(T.trek.purse)
	for i in n: if alive[i] and owner_of(i) >= 0: hp[i] = full_of(i)
func perk(k: String) -> float: ## what talents and gear give together
	var v := float(T.perks[k]) * (perks.count(k) + boons.count(k))
	for g: String in gear: v += float(T.gear.items[g].gives.get(k, 0.0)) * int(gear[g])
	return v
func rank(g: String) -> int: return int(gear.get(g, 0))
func cost_of(g: String) -> int: return int(T.gear.items[g].price[rank(g)]) if rank(g) < 2 else 0
func near_shop() -> bool: return not alive_me() or at_me().distance_to(keep_at(0)) < float(T.rest.reach)
func why_not_buy(g: String) -> String:
	if rule == "bare": return "bare"
	if rank(g) >= 2: return "top"
	if rank(g) == 0 and gear.size() >= int(T.gear.slots): return "full"
	if silver < cost_of(g): return "poor"
	return "" if near_shop() else "far"
func buy(g: String) -> String:
	var no := why_not_buy(g); if no != "": return no
	var was := max_hp(0, hero_kind()); silver -= cost_of(g); gear[g] = rank(g) + 1; _write(0, ["buy", g])
	if alive_me(): hp[me] += max_hp(0, hero_kind()) - was
	return ""
func hero_kind() -> int: return kind_id(H.kind)
func max_hp(s: int, k: int) -> float:
	if T.is_empty(): return super(s, k)
	if s == 0 and k == hero_kind(): return roundf(float(H.hp) * (1.0 + float(T.grow.hp) * (level - 1)) * (1.0 + perk("hp")))
	if s == 1 and k == Kind.GENERAL: return roundf(float(K[k].hp) * float(tale.might) * (1.0 + 0.12 * (lord_level - 1)))
	return super(s, k)
## The great assault (PG-REQ-315): in the later battles his horn calls a whole column down one road at once. It is told beforehand which road; while it is out, few are left at his own door.
var push_t := -1.0; var push_n := 0; var push_told := false
func pushes() -> bool: return int(tale.hard) >= int(T.push.from) and goal.type in T.push.aims
func push_lane() -> int: return (push_n + (air_seed & 1)) % 2
func pushing() -> int: return squads.reduce(func(a: int, q: Dictionary) -> int: return a + int(q.has("push") and not q.dead), 0) ## how many squads of it still stand
func _pushing() -> void:
	if not pushes(): return
	var P: Dictionary = T.push
	if push_t < 0.0: push_t = float(P.first)
	push_t -= DT
	if push_t <= float(P.warn) and not push_told: push_told = true; notes.append({"type": "push_soon", "side": 1})
	if push_t > 0.0: return
	push_t = float(P.every); push_told = false; var l: Array = P.men[mini(int(tale.hard) - int(P.from), (P.men as Array).size() - 1)]; var lane_ := push_lane(); push_n += 1
	for k: String in l: var id := muster(1, kind_id(k)); squads[id].lane = lane_; squads[id].push = true
	notes.append({"type": "push", "side": 1, "n": l.size()})
## Every commander has a sky of his own, and so has every enemy commander (PG-REQ-314): under it his skills are ready sooner.
func felt() -> String: return air if air in ["rain", "fog", "gale"] else "rain" if wet and air == "" else ""
func suits(name_: String) -> bool: return name_ != "" and felt() != "" and T.suits.get(name_, "") == felt()
func wait_of(S: Dictionary) -> float: return float(S.cd) * (1.0 - float(T.suits.k) if suits(who) else 1.0) * (1.0 - minf(0.5, perk("cool"))) * (float(T.trial.slow) if rule == "slow" else 1.0)
func blow() -> float: return float(H.dmg) * (1.0 + float(T.grow.dmg) * (level - 1)) * (1.0 + perk("dmg"))
func art_k() -> float: return (1.0 + float(T.grow.art) * (level - 1)) * (1.0 + perk("art"))
func need() -> float: return float(T.xp.need[level - 1]) if level <= T.xp.need.size() else INF
func alive_me() -> bool: return me >= 0 and alive[me] == 1
func at_me() -> Vector2: return Vector2(x[me], d[me]) if me >= 0 else keep_at(0)

# ---------------------------------------------------------------- coming and going
func _rise() -> void:
	band = muster(0, hero_kind()); var q: Dictionary = squads[band]; me = q.m[0] if not q.m.is_empty() else -1; q.size = 1
	if me < 0: return
	var door := keep_at(0) + Vector2(1.3 * (cur - (1.0 if team.size() < 4 else 1.5)) if not team.is_empty() else 0.0, 1.95); x[me] = door.x; d[me] = door.y; px[me] = x[me]; pd[me] = d[me]; hp[me] = max_hp(0, kind[me]); want = door + Vector2(0, 0.9); walking = true; lock = -1; ward = 0.0; fly = {}
func _lord_rise() -> void:
	if tale.has("lords"): tale.lord = tale.lords[felled % (tale.lords as Array).size()]
	lord_level = clampi(1 + int(clock() / 50.0), 1, 10); var id := muster(1, Kind.GENERAL); rival = squads[id].m[0] if not squads[id].m.is_empty() else -1; lord_runs = false; raged = rule == "wrath"; chase = []
## Outlaws hold camps off the roads. Whoever clears one learns much, is mended, and the men they held go with him; after a while others move in.
func _dens() -> void:
	var C: Dictionary = T.camp
	for c: Dictionary in dens:
		if not c.ids.is_empty():
			if c.ids.any(func(id: int) -> bool: return not squads[id].dead): continue
			c.ids = []; c.t = float(C.back)
			var was_ := cur; _load(_nearest_of(Vector2(c.x, c.d)))
			if goal.type == "burn" and not c.has("ash"): c.t = 9.0 # it fills again soon unless it is set alight
			if alive_me() and at_me().distance_to(Vector2(c.x, c.d)) < float(C.near):
				if goal.type == "bring": var v := muster(0, Kind.PEASANT); squads[v].home = true; _put(v, Vector2(c.x, c.d)); _march_to(squads[v], keep_at(0) + Vector2(0, 1.9)); notes.append({"type": "freed", "side": 0, "x": c.x, "d": c.d}); _raid(Vector2(c.x, c.d), Kind.LANCER if brought % 2 else Kind.LIGHT)
				gain(float(C.xp)); silver += float(T.gear.camp); hp[me] = minf(max_hp(0, kind[me]), hp[me] + max_hp(0, kind[me]) * float(C.heal)); var id := muster(0, kind_id(C.freed)); _put(id, Vector2(c.x, c.d)); notes.append({"type": "camp", "side": 0, "x": c.x, "d": c.d})
			_load(was_)
		elif c.t > 0.0: c.t -= DT
		else:
			var men: Array = goal.get("men", C.men); if rule == "nest": men = men + men
			for j in men.size(): var id := muster(1, kind_id(men[j])); squads[id].den = true; _put(id, Vector2(c.x + (j % 2 - 0.5) * 1.1, c.d + 0.9 * (j / 2))); c.ids.append(id)
## Now and then a chief takes one of the camps nearest the middle. His fall sets the whole army on fire for a while and brings engines to the siege.
## A spring rises near the middle of the field now and then (PG-REQ-310), on one side and the other in turn. The first commander to reach it, theirs too, wins its gift for his whole army for a while.
var fount := {}; var fount_t := -1.0; var founts := 0; var gift_t := [0.0, 0.0]; var gift_k := ["", ""]
func fount_at(k: int) -> Vector2: var p := Vector2(0, LONG * 0.5) + (keep_at(1) - keep_at(0)).orthogonal().normalized() * float(T.fount.off) * (1.0 if k % 2 == 0 else -1.0); return lie.open(p) if lie else p
func _fount() -> void:
	var F: Dictionary = T.fount; if fount_t < 0.0: fount_t = float(F.first)
	for s in 2:
		gift_t[s] = maxf(0.0, gift_t[s] - DT); if gift_t[s] <= 0.0: gift_k[s] = ""
		haste_[s] = 1.0 + (float(F.swift) if gift_k[s] == "swift" else 0.0)
	if fount.is_empty():
		fount_t -= DT; if fount_t > 0.0: return
		var p := fount_at(founts); fount = {"x": p.x, "d": p.y, "k": F.kinds[founts % (F.kinds as Array).size()], "t": float(F.stay)}; founts += 1; fount_t = float(F.every); notes.append({"type": "fount", "side": -1, "x": p.x, "d": p.y, "k": fount.k}); return
	fount.t -= DT; if fount.t <= 0.0: fount = {}; return
	var at := Vector2(fount.x, fount.d); var best := -1; var bv := float(F.reach)
	for j in maxi(1, team.size()): var b := body(j); if b >= 0 and alive[b] and Vector2(x[b], d[b]).distance_to(at) < bv: best = 0; bv = Vector2(x[b], d[b]).distance_to(at)
	if rival >= 0 and alive[rival] and Vector2(x[rival], d[rival]).distance_to(at) < bv: best = 1
	if best < 0: return
	if fount.k == "mend":
		for i in n: if alive[i] and int(foe[i]) == best: hp[i] = minf(full_of(i), hp[i] + full_of(i) * float(F.mend))
	else: gift_k[best] = fount.k; gift_t[best] = float(F.secs)
	notes.append({"type": "fount_won", "side": best, "x": at.x, "d": at.y, "k": fount.k}); fount = {}
func _chief() -> void:
	var C: Dictionary = T.chief; fury = maxf(0.0, fury - DT)
	if chief_at >= 0:
		if chief_id >= 0 and alive[chief_id]: return
		var c: Dictionary = dens[chief_at]; chief_at = -1; chief_id = -1; chief_t = float(C.back); chiefs_down += 1; fury = float(C.secs); silver += float(C.silver); gain(float(C.xp))
		for k: String in C.gift: muster(0, kind_id(k))
		notes.append({"type": "chief_fell", "side": 0, "x": c.x, "d": c.d}); return
	chief_t -= DT
	if chief_t > 0.0 or dens.is_empty(): return
	var l := range(dens.size()).filter(func(i: int) -> bool: return not dens[i].has("ash")); if l.is_empty(): return
	var mid_ := Vector2(0, LONG * 0.5); l.sort_custom(func(a: int, b: int) -> bool: var u := Vector2(dens[a].x, dens[a].d).distance_to(mid_); var v := Vector2(dens[b].x, dens[b].d).distance_to(mid_); return u < v if absf(u - v) > 0.01 else a < b)
	chief_at = l[chiefs_down % mini(2, l.size())]; var c: Dictionary = dens[chief_at]; c.t = 0.0
	for j in (C.men as Array).size():
		var id := muster(1, kind_id(C.men[j])); squads[id].den = true; _put(id, Vector2(c.x + (j - 0.5) * 1.2, c.d + 0.5)); c.ids.append(id)
		if j == 0 and not squads[id].m.is_empty(): chief_id = squads[id].m[0]; hp[chief_id] = chief_full()
	notes.append({"type": "chief", "side": 1, "x": c.x, "d": c.d})
func chief_full() -> float: return max_hp(1, kind_id(T.chief.men[0])) * float(T.chief.hp)
func _put(id: int, p: Vector2) -> void: ## a squad that did not come out of the keep
	var q: Dictionary = squads[id]; q.gx = p.x; q.gd = p.y
	for i: int in q.m: var o := off(q, slot[i]); x[i] = p.x + o.x; d[i] = p.y + o.y; px[i] = x[i]; pd[i] = d[i]
func count(s: int, k := -1) -> int: return squads.reduce(func(c: int, q: Dictionary) -> int: return c + int(not q.dead and q.side == s and (k < 0 or q.kind == k) and not q.has("den") and not q.has("home")), 0)
func gain(v: float) -> void:
	xp += v
	while xp >= need():
		xp -= need(); var was := max_hp(0, hero_kind()); level += 1
		if alive_me(): hp[me] += max_hp(0, hero_kind()) - was
		if cur == lead: notes.append({"type": "level", "side": 0, "level": level})
		if (level as int) in (T.talents as Array).map(func(v_: Variant) -> int: return int(v_)): _offer()
		elif (level as int) in (T.masters as Array).map(func(v_: Variant) -> int: return int(v_)): _teach()
func _offer() -> void:
	var l: Array = T.perks.keys().filter(func(k: String) -> bool: return perks.count(k) < 2 and not (k == "men" and "men" in perks)); offer = []
	while offer.size() < 3 and not l.is_empty(): offer.append(l.pop_at(int(rnd() * l.size()) % l.size()))
	if cur != lead: take(0) # the others choose for themselves
func _teach() -> void: ## one of his own skills to master
	offer = range(3).map(func(i: int) -> String: return "x_" + String(H.skills[i].id)).filter(func(k: String) -> bool: return not k in perks)
	if cur != lead: take(int(rnd() * offer.size()) % offer.size())
func take(i: int) -> void:
	if i < 0 or i >= offer.size(): return
	var was := max_hp(0, hero_kind()); perks.append(offer[i]); offer = []; _learnt()
	if alive_me(): hp[me] += max_hp(0, hero_kind()) - was

# ---------------------------------------------------------------- orders
func go(to: Vector2) -> void:
	want = dry(Vector2(clampf(to.x, 0.3 - HALF, HALF - 0.3), clampf(to.y, 1.5, LONG - 1.5)), 0); lock = -1; walking = true
	if alive_me() and st[me] == St.ATTACK and (fired[me] or st_t[me] < float(H.contact) * 0.5): _state(me, St.IDLE)
func strike(j: int) -> void: if j >= 0 and alive[j] and foe[j]: lock = j; walking = false
func why_not(i: int) -> String:
	if not alive_me(): return "down"
	if level < int(H.skills[i].at): return "level"
	if cool[i] > 0.0: return "cool"
	return "none" if H.skills[i].type == "toss" and _in_hand() < 0 else ""
func _in_hand() -> int: ## whom he could pick up: the nearest within his arms, their commander too
	var best := 1.75; var o := -1
	for j: int in _them(): var l := Vector2(x[j], d[j]).distance_to(at_me()); if l < best and kind[j] != Kind.CATAPULT and not veil[j]: best = l; o = j
	return o
func aim_for(i: int) -> Vector2: ## where a skill goes when it is only tapped: at the thickest of them within its range
	var S: Dictionary = H.skills[i]; var at := at_me(); var best := Vector2.INF; var bv := 0.0; var far_ := float(S.range)
	if S.type == "leap": return at + Vector2(0, -far_)
	for j in n:
		if not alive[j] or not foe[j] or veil[j]: continue
		var p := Vector2(x[j], d[j]); if p.distance_to(at) > far_ + 0.3: continue
		var c := 3.0 if kind[j] == Kind.GENERAL else 1.0; for e in n: if alive[e] and foe[e] and absf(x[e] - p.x) < 1.1 and absf(d[e] - p.y) < 1.1: c += 1.0
		if c > bv: bv = c; best = p
	return best if best != Vector2.INF else at + Vector2(sin(yaw[me]), -cos(yaw[me])) * far_
func use(i: int, to: Vector2) -> String:
	var no := why_not(i); if no != "": return no
	var S: Dictionary = H.skills[i]; var at := at_me(); var v := (to - at).limit_length(float(S.range)); var end := at + v; var dir := v.normalized() if v.length() > 0.05 else Vector2(0, 1); var g := art_k()
	cool[i] = wait_of(S); casts[who] = int(casts.get(who, 0)) + 1
	if S.has("twice"):
		if combo.has(cur): combo.erase(cur)
		else: combo[cur] = float(S.twice); cool[i] = 0.35
	_write(0, ["use", i, to.x, to.y]); notes.append({"type": "skill", "side": 0, "i": i, "id": S.id, "who": who, "x": at.x, "d": at.y, "tx": end.x, "td": end.y})
	if v.length() > 0.05: yaw[me] = atan2(dir.x, -dir.y)
	match String(S.type):
		"dash":
			end = dry(Vector2(clampf(at.x + dir.x * float(S.range), 0.3 - HALF, HALF - 0.3), clampf(at.y + dir.y * float(S.range), 1.9, LONG - 2.2)), 0)
			for j in _them(): var p := Vector2(x[j], d[j]); var u := Geometry2D.get_closest_point_to_segment(p, at, end); if p.distance_to(u) < float(S.wide): _stun(j, float(S.stun)); hurt(j, float(S.dmg) * g, u.x - dir.x * 0.3, u.y - dir.y * 0.3, Kind.GENERAL, float(S.push)); if S.has("hunt") and not alive[j]: cool[i] = minf(cool[i], wait_of(S) * float(S.hunt))
			notes[-1].tx = end.x; notes[-1].td = end.y; fly = {"x": end.x, "d": end.y, "t": 0.2}; want = end; walking = false; lock = -1
		"leap":
			end = dry(Vector2(clampf(end.x, 0.3 - HALF, HALF - 0.3), clampf(end.y, 1.9, LONG - 2.2)), 0); _round(at, float(S.r), float(S.dmg) * g, 1.1, 0.4); if S.has("leave"): var L: Dictionary = (S.leave as Dictionary).duplicate(); L.dmg = float(L.dmg) * g; _zone(0, L, at)
			notes[-1].tx = end.x; notes[-1].td = end.y; fly = {"x": end.x, "d": end.y, "t": 0.24}; want = end; walking = false; lock = -1
		"slam":
			if S.has("echo"): var z: Dictionary = (S.echo as Dictionary).duplicate(); z.merge({"t": float(z.wait), "x": at.x, "d": at.y, "g": g}); owed.append(z)
			_round(at, float(S.r), float(S.dmg) * g, float(S.push), 0.5); events.append([Ev.BOOM, at.x, at.y, 0]); events.append([Ev.SLAM, at.x, at.y, 0])
		"heal":
			if S.has("fury"): fury = maxf(fury, float(S.fury))
			for j in n: if alive[j] and not foe[j] and Vector2(x[j], d[j]).distance_to(at) < float(S.r): hp[j] = minf(full_of(j), hp[j] + full_of(j) * float(S.heal) * (1.0 + perk("art"))); events.append([Ev.MEND, x[j], d[j], j])
		"ward": ward = float(S.secs) * (1.0 + perk("art")); events.append([Ev.ENCHANT, at.x, at.y, 2, me])
		"call":
			for k: String in S.men: var id := muster(0, kind_id(k)); _place(id, at)
		"volley":
			var l := _them().filter(func(j: int) -> bool: var p := Vector2(x[j], d[j]) - at; return p.length() < float(S.range) + 0.3 and absf(dir.angle_to(p)) < 0.65)
			l.sort_custom(func(a: int, b: int) -> bool: return Vector2(x[a], d[a]).distance_squared_to(at) < Vector2(x[b], d[b]).distance_squared_to(at))
			for q in int(S.arrows): if not l.is_empty(): _shoot(at.x + dir.x * 0.2, at.y + dir.y * 0.2, 0.6, l[q % l.size()], float(S.dmg) * g, 1)
		"hook": # the first in line come to him; who is too heavy to be moved draws him over instead
			end = at + dir * float(S.range); var l := []
			for j in _them(): var p := Vector2(x[j], d[j]) - at; var u := p.dot(dir); if u > 0.3 and u < float(S.range) + 0.3 and absf(p.cross(dir)) < float(S.wide) and not veil[j]: l.append([u, j])
			l.sort(); l = l.slice(0, int(S.many)); notes[-1].tx = end.x; notes[-1].td = end.y; notes[-1].got = l.map(func(q: Array) -> int: return q[1])
			for q in l.size():
				var j: int = l[q][1]; hurt(j, float(S.dmg) * g, at.x, at.y, Kind.GENERAL, 0.0); if not alive[j]: continue
				if kind[j] in [Kind.GIANT, Kind.GENERAL, Kind.CATAPULT]:
					_stun(j, 1.2)
					if q == 0: var to_ := dry(at + dir * (float(l[q][0]) - 1.0), 0); fly = {"x": to_.x, "d": to_.y, "t": 0.26}; want = to_; walking = false; lock = j
				else: _tug(j, at + dir * 0.85 + dir.orthogonal() * (q - (l.size() - 1) * 0.5) * 0.5, 0.26, 0.0, {}, 0.10); if q == 0: lock = j; walking = false
			for b: Dictionary in boats: if Geometry2D.get_closest_point_to_segment(Vector2(b.x, b.d), at, end).distance_to(Vector2(b.x, b.d)) < 1.1: b.snag = float(S.snag); b.hp -= float(S.boat); notes.append({"type": "snag", "side": 0, "x": b.x, "d": b.d, "id": b.id})
		"axe": end = at + dir * float(S.range); notes[-1].tx = end.x; notes[-1].td = end.y; axes.append({"o": cur, "x": at.x, "d": at.y, "tx": end.x, "td": end.y, "t": 0.0, "out": float(S.out), "dmg": float(S.dmg) * g, "wide": float(S.wide), "stay": float(S.stay), "hit": {}, "at": [at.x, at.y]})
		"toss":
			var j := _in_hand(); var P := {"r": S.r, "dmg": S.dmg, "push": S.push, "stun": S.stun, "g": g}; if kind[j] == Kind.GENERAL: end = at + v * 0.45
			notes[-1].tx = end.x; notes[-1].td = end.y; notes[-1].got = [j]; x[j] = at.x + dir.x * 0.4; d[j] = at.y + dir.y * 0.4; _tug(j, end, 0.55, 1.7, P); if lock == j: lock = -1; want = at
		"whirl": spins[cur] = float(S.secs); walking = false; want = at
		"zone":
			var P := S.duplicate(); P.dmg = float(S.dmg) * g; _zone(0, P, end)
			if S.has("pull"): for j: int in _them(): var p := Vector2(x[j], d[j]); if p.distance_to(at) < float(S.r) and not kind[j] in [Kind.GENERAL, Kind.CATAPULT]: p = dry(p.lerp(at, float(S.pull)), 1); x[j] = p.x; d[j] = p.y
	if not team.is_empty() and S.type in STRIKES: _join(at if S.type in ["leap", "slam", "whirl"] else at + dir * 1.2 if S.type == "hook" else end)
	return ""
## Striking together (PG-REQ-297): where one commander's skill falls among the enemy the place stays open for a moment, and another commander's skill on the same place breaks over all who stand there; the more join, the harder. With "follow" the others answer by themselves.
const STRIKES := ["dash", "leap", "slam", "volley", "hook", "axe", "toss", "whirl", "zone"]
var joined := 0
var links: Array = [] ## {x, d, t, by: which commanders have struck here}
func _join(p: Vector2) -> void:
	var J: Dictionary = T.joint
	for l: Dictionary in links:
		if cur in l.by or Vector2(l.x, l.d).distance_to(p) > float(J.near): continue
		joined += 1; l.by.append(cur); l.t = float(J.secs); var k: int = l.by.size(); var c := Vector2(l.x, l.d); _round(c, float(J.r), float(J.dmg[mini(k, J.dmg.size() - 1)]) * art_k(), 0.6, float(J.stun)); notes.append({"type": "joint", "side": 0, "x": l.x, "d": l.d, "k": k}); return
	if _them().any(func(j: int) -> bool: return not veil[j] and Vector2(x[j], d[j]).distance_to(p) < 2.0): links.append({"x": p.x, "d": p.y, "t": float(J.secs), "by": [cur]})
func _links() -> void:
	for l: Dictionary in links: l.t -= DT
	links = links.filter(func(l: Dictionary) -> bool: return l.t > 0.0)
func _answer() -> bool: ## one who follows strikes where a comrade has just struck
	if not close: return false
	for l: Dictionary in links:
		if cur in l.by: continue
		var p := Vector2(l.x, l.d)
		for i in 4: if H.skills[i].type in STRIKES and H.skills[i].type != "leap" and why_not(i) == "" and at_me().distance_to(p) < (float(H.skills[i].get("r", 1.6)) if H.skills[i].type in ["slam", "whirl"] else float(H.skills[i].range) + 0.8): use(i, p); return true
	return false
func _them() -> Array: return range(n).filter(func(j: int) -> bool: return alive[j] == 1 and foe[j] == 1)
func _stun(j: int, secs: float) -> void: var big := 0.5 if kind[j] in [Kind.GIANT, Kind.GENERAL] else 1.0; slow_t[j] = secs * big; slow_k[j] = 1.0; cd[j] = maxf(cd[j], secs * big)
func _round(at: Vector2, rr: float, dmg: float, push: float, stun: float) -> void: for j: int in _them(): if Vector2(x[j], d[j]).distance_to(at) < rr: _stun(j, stun); hurt(j, dmg, at.x, at.y, Kind.GENERAL, push)
func _zone(s: int, P: Dictionary, at: Vector2) -> void: spells.append({"s": s, "what": P.look, "x": at.x, "d": at.y, "t": float(P.warn), "n": int(P.beats), "P": P})
func _place(id: int, at: Vector2) -> void: ## a squad that appears beside him, not at the gate
	var q: Dictionary = squads[id]; q.gx = at.x; q.gd = at.y + 1.2
	for i: int in q.m: var o := off(q, slot[i]); x[i] = clampf(at.x + o.x, 0.3 - HALF, HALF - 0.3); d[i] = maxf(1.6, at.y + 0.9 + o.y); px[i] = x[i]; pd[i] = d[i]

# ---------------------------------------------------------------- one step
func worn() -> float: return 1.0
func step() -> void:
	if cur != lead: _load(lead)
	for i in n: px[i] = x[i]; pd[i] = d[i]; pyaw[i] = yaw[i]
	if hush or not offer.is_empty(): return # the war waits while they talk or a talent is chosen
	tick += 1
	for s in 2: chiefs[s] = chief(s)
	_grid(); _chief(); _fount(); _dens(); _send_waves(); _pushing(); _sites_(); _paid(); _refort(); _forts(); _arts(); _airs(); _blaze(); _lurk(); _lead_lord(); _convoy(); _raiders(); _retake(); _oath(); _homeward(); _torch(); _banners(); silver += float(T.gear["wait"]) * DT; _each(_own_step); _boats(); _spoils(); _men(); _tugs(); _axes(); _shocks(); _links(); _pass_on(); _separate(); _shore(); _projectiles(); _stones()
	for s in 2: var S: Dictionary = side[s]; S.cd -= DT; if S.cd <= 0.0 and S.hp > 0.0: _tower(s)
	_ends()
func _paid() -> void: ## a ring newly ours pays, once every time it is won
	for e: Dictionary in notes: if e.type == "site" and e.side == 0 and not e.has("paid"): e.paid = true; silver += float(T.gear.site)
func _refort() -> void: for z: Dictionary in sites: if z.own >= 0 and z.fort <= 0.0: z.fort = 0.001 # whoever takes a ring has a watchtower there without asking
func _send_waves() -> void:
	wave_t -= DT
	if wave_t <= 0.0:
		wave_t = float(T.wave.every); waves += 1
		for s in 2:
			var l := ["light", "archer"]; if waves % 3 == 0: l.append("guard" if s == 0 or waves % 2 else "lancer")
			if s == 0 and ("men" in perks or "men" in boons) and waves % 2 == 0: l.append("guard")
			if s == 1 and rule == "tide": l.push_front("lancer")
			if s == 1 and int(tale.hard) >= 3 and waves % 2 == 0: l.append("light")
			if s == 1 and goal.type == "last" and waves % 2 == 1: l.append("lancer")
			if s == 1: for k: String in tale.get("more", []): if waves % 2 == 1 or int(tale.hard) >= 3: l.append(k)
			if waves >= 10 and waves % 2 == 0: l.append("catapult" if s == 0 else "guard") # nobody sits behind walls for ever
			var late: bool = s == 0 and goal.type == "keep" and waves >= 14; if late: l.append("giant"); if waves >= 20 and waves % 2 == 1: l.append("catapult")
			for k: String in l: if count(s) < int(T.wave.most) + int(s == 1 and rule == "tide") + maxi(0, team.size() - 1) + (4 if s == 1 and goal.type == "last" or late else 0): var id := muster(s, kind_id(k)); squads[id].lane = waves % 2
	if tick % 60 != 7: return
	for id in squads.size():
		var q: Dictionary = squads[id]; if q.dead or id == band or q.kind == Kind.GENERAL or q.kind == Kind.HERO or q.has("den"): continue
		if q.has("home"): _march_to(q, keep_at(0) + Vector2(0, 1.9)); continue
		if q.has("oath") and oath == 2 and rival >= 0: _march_to(q, Vector2(x[rival], d[rival]) + Vector2(0.0, -0.9)); continue
		if q.has("back"):
			var z_: Dictionary = sites[q.back]; if z_.own != 1: _march_to(q, Vector2(z_.x, z_.d)); continue
			q.erase("back") # it is his again: they go on with the rest
		var home_ := keep_at(q.side); var to := keep_at(1 - q.side); var best := 1e9
		for j in sites.size():
			var z: Dictionary = sites[j]; if z.own == q.side: continue
			var v := Vector2(z.x, z.d).distance_to(home_) + (6.0 if j % 2 != int(q.get("lane", 0)) else 0.0); if v < best: best = v; to = Vector2(z.x, z.d)
		if q.has("push"): to = keep_at(0) # an assault does not stop at the rings
		if q.side == 0 and goal.type == "keep" and waves >= 14 and int(q.get("lane", 0)) == 0: to = keep_at(1) # late in the war half of ours make straight for the walls
		var aim_ := _prey(q); if aim_ != Vector2.INF: _march_to(q, aim_); continue
		if lie and q.kind == Kind.ARCHER and int(q.get("lane", 0)) == 1: # every other company of archers climbs the height that looks down on the ring
			var v := 3.7; var ring_ := to
			for h: Array in lie.perch: var p := Vector2(h[0], h[1]); if p.distance_to(ring_) < v: v = p.distance_to(ring_); to = p
		_march_to(q, to)
func _prey(q: Dictionary) -> Vector2: ## what a company goes for besides ground, or INF
	var odd: bool = int(q.get("lane", 0)) == 1
	if goal.type == "flags":
		if q.has("thief"): return keep_at(1) if bearer(0) >= 0 else at_stave(0)
		if q.side == 0 and odd: return at_stave(0) if not stave_home(0) else at_stave(1) if bearer(1) >= 0 else Vector2.INF # every other company chases the thief, or comes to cover the bearer
		if q.side == 1 and (q.has("hunt") or odd) and not stave_home(1): return at_stave(1)
	if goal.type == "escort" and not cart.is_empty() and (q.has("hunt") or not odd): var c := Vector2(cart.x, cart.d); return c + (Vector2(goal.to[0], goal.to[1]) - c).limit_length(1.2) if q.side == 0 else c
	if q.side == 1 and q.has("hunt") and goal.type != "bring" and alive_me(): return at_me()
	if goal.type == "bring" and q.side == 1 and (odd or q.has("hunt")):
		var best := 1e9; var to := Vector2.INF; var o := Vector2(x[q.m[0]], d[q.m[0]]) if not q.m.is_empty() else keep_at(q.side)
		for i: int in walkers(): var l := Vector2(x[i], d[i]).distance_to(o); if l < best: best = l; to = Vector2(x[i], d[i])
		return to
	return Vector2.INF
func _flies(i: int) -> bool: var o := owner_of(i); return o >= 0 and not (his(o, "fly") as Dictionary).is_empty()
func _tend() -> void: ## the hero's own clock: skills, wounds, the way back
	for i in 4: cool[i] = maxf(0.0, cool[i] - DT)
	if combo.has(cur): combo[cur] -= DT; if combo[cur] <= 0.0: combo.erase(cur); cool[0] = maxf(cool[0], wait_of(H.skills[0]) - float(H.skills[0].twice))
	if ward > 0.0 and ward <= DT and alive_me() and H.skills[2].has("burst"): _shock(H.skills[2].burst, at_me(), art_k())
	ward = maxf(0.0, ward - DT); gain(float(T.xp["wait"]) * DT); _gear()
	if not alive_me():
		if back <= 0.0: return
		back -= DT; if back <= 0.0: back = 0.0; _rise(); notes.append({"type": "risen", "side": 0, "who": who, "led": cur == lead})
		return
	hp[me] = minf(max_hp(0, kind[me]), hp[me] + max_hp(0, kind[me]) * DT * (float(T.rest.home) if at_me().distance_to(keep_at(0)) < float(T.rest.reach) else float(T.rest.field)))
	if not fly.is_empty():
		var t := minf(1.0, DT / maxf(DT, float(fly.t))); x[me] = lerpf(x[me], fly.x, t); d[me] = lerpf(d[me], fly.d, t); fly.t -= DT; if fly.t <= 0.0: fly = {}
func _gear() -> void: ## the powers that need a clock
	aegis = maxf(0.0, aegis - DT); aegis_t = maxf(0.0, aegis_t - DT); calm += DT
	if not alive_me() or tick % 30 != 3: return
	if rank("boots") > 1 and calm > float(T.gear.items.boots.calm): hp[me] = minf(max_hp(0, kind[me]), hp[me] + max_hp(0, kind[me]) * float(T.gear.items.boots.heal) * 0.5)
	if rank("flag") > 1:
		for j in n: if alive[j] and not foe[j] and j != me and _by_flag(j): hp[j] = minf(full_of(j), hp[j] + full_of(j) * float(T.gear.items.flag.heal) * 0.5)
func _by_flag(j: int) -> bool: return Vector2(x[j], d[j]).distance_to(at_me()) < float(T.gear.items.flag.near)
func _cleave(p: Vector2) -> void: ## every third blow of a tempered blade breaks over all who stand about
	var I: Dictionary = T.gear.items.blade; blows += 1
	if rank("blade") < 2 or blows % int(I.every) != 0: return
	_round(p, float(I.r), blow() * float(I.k), 0.5, 0.2); notes.append({"type": "gear", "side": 0, "id": "blade", "x": p.x, "d": p.y})
func _lord_art(k: float) -> Dictionary: var P: Dictionary = (T.lord.arts[tale.lord] as Dictionary).duplicate(); P.warn = float(T.lord.warn); P.dmg = float(P.dmg) * float(tale.might) * (1.0 + 0.06 * (lord_level - 1)) * k; return P
## His second art, one of his own to each: a road of fire, a cage of frost with one way out, lightning that follows the hero.
func _great(here: Vector2) -> void:
	notes.append({"type": "lord_art", "side": 1, "great": true}); var to := at_me()
	match String(tale.lord):
		"fire":
			var way := (to - here).normalized() if to.distance_to(here) > 0.1 else Vector2(0, -1)
			for q in 4: var P := _lord_art(0.75); P.warn = float(P.warn) + 0.22 * q; _zone(1, P, here + way * (1.5 + 1.9 * q))
		"frost":
			var gap_ := int(rnd() * 5.0) % 5
			for q in 5: if q != gap_: var a := q * TAU / 5.0; _zone(1, _lord_art(0.7), to + Vector2(cos(a), sin(a)) * 2.0)
		"thunder": chase = [0.0, 0.8, 1.6]
func _lead_lord() -> void: ## he turns to whichever commander is nearest to him
	var was := cur; if rival >= 0: _load(_nearest_of(Vector2(x[rival], d[rival])))
	_lord_goes(); _load(was)
func _lord_goes() -> void: ## the enemy commander goes with his men, breaks off when badly hurt, and calls down his art where the hero stands
	if tale.lord == "": return
	if rival < 0 or not alive[rival]:
		if lord_back > 0.0: lord_back -= DT; if lord_back <= 0.0: _lord_rise(); notes.append({"type": "ready", "side": 1, "what": "general"})
		return
	var home_ := keep_at(1); var here := Vector2(x[rival], d[rival]); var full := max_hp(1, Kind.GENERAL); lord_cool -= DT * (1.0 + float(T.suits.k) if suits(tale.lord) else 1.0)
	if here.distance_to(home_) < float(T.rest.reach): hp[rival] = minf(full, hp[rival] + full * float(T.lord.home) * DT)
	if lord_cool <= 0.0 and alive_me() and here.distance_to(at_me()) < 5.6:
		lord_cool = (float(T.lord.every) - 1.2 * int(tale.hard)) * (0.65 if raged else 1.0); turn += 1
		if turn % 2 == 0 and int(tale.hard) >= 2: _great(here)
		else: _zone(1, _lord_art(1.0), at_me()); notes.append({"type": "lord_art", "side": 1, "great": false})
	if not raged and hp[rival] < full * 0.5: raged = true; lord_cool = minf(lord_cool, 1.5); notes.append({"type": "rage", "side": 1})
	for i in chase.size(): chase[i] -= DT
	if not chase.is_empty() and chase[0] <= 0.0: chase.pop_front(); if alive_me(): _zone(1, _lord_art(0.6), at_me())
	if tick % 30 != 11: return
	if hp[rival] < full * float(T.lord.run) and oath != 2: lord_runs = true
	elif hp[rival] > full * 0.85: lord_runs = false
	var q: Dictionary = squads[squad[rival]]; var to := home_ + Vector2(0, -2.4)
	if not lord_runs:
		var best := 1e9; var door := keep_at(0)
		for o: Dictionary in squads: # with the foremost of his squads, a little behind it
			if o.dead or o.side == 0 or o.kind == Kind.GENERAL or o.has("den") or (o.m as Array).is_empty(): continue
			var c := Vector2(x[o.m[0]], d[o.m[0]]); var l := c.distance_to(door); if l < best: best = l; to = c + (c - door).normalized() * 0.8
		if alive_me() and here.distance_to(at_me()) < 4.0 and at_me().distance_to(keep_at(0)) > 4.5: to = at_me()
		if goal.type == "escort" and not cart.is_empty() and not (alive_me() and here.distance_to(at_me()) < 4.0): to = Vector2(cart.x, cart.d)
		if not fount.is_empty() and here.distance_to(Vector2(fount.x, fount.d)) < float(T.fount.lure) and not (alive_me() and here.distance_to(at_me()) < 2.5): to = Vector2(fount.x, fount.d)
		if goal.type == "duel" and to.distance_to(door) < door.distance_to(home_) * 0.40: to = door + (to - door).normalized() * door.distance_to(home_) * 0.40
	_march_to(q, to)

# ---------------------------------------------------------------- the hero fights
func _soldier(i: int, q: Dictionary) -> void:
	var o := owner_of(i)
	if o < 0:
		if _steals(i): return
		if _at_cart(i):
			var t := tgt[i]; if t >= 0 and not alive[t]: t = -1
			if (tick + i) % 8 == 0: t = _seek(i, float(R.sight)); tgt[i] = t
			if t < 0: _hack(i); return
		super(i, q); return
	var was := cur; _load(o); _acts(i); _load(was)
func _acts(i: int) -> void:
	if not fly.is_empty(): return
	if lock >= 0 and (not alive[lock] or veil[lock]): lock = -1; want = at_me()
	var here := at_me(); var reach := float(H.reach); var k := float(H.speed) / float(K[kind[i]].speed) * (1.0 + perk("foot")); var t := lock
	if spins.has(cur): # he goes where he is sent, or after the nearest of them, and strikes nobody in particular
		if not walking: t = lock if lock >= 0 else _nearest(i, 3.2, 1, 9.0)
		var to := want if walking else Vector2(x[t], d[t]) if t >= 0 else here; if to.distance_to(here) > 0.25: _go(i, to, k * 0.9)
		elif walking: walking = false
		return
	if walking:
		if _go(i, want, k): return
		walking = false
	if t < 0: t = _nearest(i, maxf(reach, 2.4), 1, 9.0); if t >= 0 and reach < 2.5 and parted(here, Vector2(x[t], d[t])): t = -1
	if t >= 0 and (lock < 0 and Vector2(x[t], d[t]).distance_to(want) > maxf(reach, 2.4) + 0.4): t = -1 # he holds the place he was given
	tgt[i] = t
	if t >= 0:
		if here.distance_to(Vector2(x[t], d[t])) < reach + float(K[kind[t]].radius) + (float(R.high.reach) * above(here.x, here.y, x[t], d[t]) if reach > 2.5 else 0.0):
			_face(i, t, 14.0); if cd[i] <= 0.0: _state(i, St.ATTACK); cd[i] = float(H.period)
			elif st[i] == St.MOVE: _state(i, St.IDLE)
			return
		_go(i, Vector2(x[t], d[t]), k); return
	var at := keep_at(1); var gap := Vector2(maxf(0.0, absf(here.x - at.x) - float(R.keep.wide)), maxf(0.0, absf(here.y - at.y) - float(R.keep.deep))).length()
	if gap < maxf(1.0, reach - 0.4):
		_turn(i, atan2(at.x - x[i], d[i] - at.y), 9.0); if cd[i] <= 0.0: _state(i, St.ATTACK); cd[i] = float(H.period)
		elif st[i] == St.MOVE: _state(i, St.IDLE)
		return
	if st[i] == St.MOVE: _state(i, St.IDLE)
func _strike(i: int, q: Dictionary) -> void:
	var o := owner_of(i)
	if o < 0:
		if _at_cart(i) and (tgt[i] < 0 or not alive[tgt[i]]): _hack(i)
		else: super(i, q)
		return
	var was := cur; _load(o); _hits(i, q); _load(was)
func _hits(i: int, q: Dictionary) -> void:
	var t := tgt[i]; if t >= 0 and not alive[t]: t = -1
	if t >= 0 and st_t[i] < float(H.contact): _face(i, t, 14.0)
	if not fired[i] and st_t[i] >= float(H.contact):
		fired[i] = 1; q.gx = keep_at(1).x; q.gd = keep_at(1).y
		if t < 0: _at_wall(i, q, blow())
		elif kind[i] == Kind.HERO: _shoot(x[i] + sin(yaw[i]) * 0.2, d[i] - cos(yaw[i]) * 0.2, 0.6, t, blow(), 1); _sip(blow())
		else:
			events.append([Ev.SWEEP, x[i], d[i], yaw[i]])
			for j: int in _them(): var v := Vector2(x[j] - x[i], d[j] - d[i]); if v.length() < float(H.reach) + 0.25 and absf(angle_difference(yaw[i], atan2(v.x, -v.y))) < deg_to_rad(float(H.arc) * 0.5): hurt(j, blow(), x[i], d[i], Kind.GENERAL, 0.4); _sip(blow())
		if t >= 0: _cleave(Vector2(x[t], d[t]))
	if st_t[i] >= float(H.total): _state(i, St.IDLE)
func _sip(v: float) -> void: if perk("leech") > 0.0 and alive_me(): hp[me] = minf(max_hp(0, kind[me]), hp[me] + v * perk("leech"))
## What each commander did, for the page afterwards (PG-REQ-319): how many arts he used, and what brought him down each time.
var casts := {}; var ends: Array = [] ## who -> how often; [who, cause]
func _cause(i: int, fx: float, fd: float, by: int) -> String:
	if by == Kind.GENERAL: return {"fire": "lord_fire"}.get(String(tale.lord), String(tale.lord)) if rival >= 0 and Vector2(fx, fd).distance_to(Vector2(x[rival], d[rival])) < 0.1 else "chief"
	if by == Kind.ARCHER:
		if Vector2(fx, fd).distance_to(keep_at(1)) < 2.5: return "wall"
		for z: Dictionary in sites: if z.own == 1 and Vector2(fx, fd).distance_to(Vector2(z.x, z.d)) < 1.2: return "wall"
		return "bow"
	if by < 0: return "fire" if absf(fx - x[i]) < 0.01 and absf(fd - d[i]) < 0.2 else "art"
	return {Kind.LANCER: "horse", Kind.CATAPULT: "stone"}.get(by, "blade")
func deeds() -> Array: ## one row for each: {who, level, casts, falls, worst}
	return range(maxi(1, team.size())).map(func(j: int) -> Dictionary:
		var w := String(his(j, "who")); var f := ends.filter(func(e: Array) -> bool: return e[0] == w); return {"who": w, "level": int(his(j, "level")), "casts": int(casts.get(w, 0)), "falls": f.size(), "worst": worst(f)})
static func worst(l: Array) -> String: ## what brought them down most often; the latest among equals
	var best := ""; var n_ := 0; var seen := {}
	for e: Array in l:
		seen[e[1]] = int(seen.get(e[1], 0)) + 1; if seen[e[1]] >= n_: n_ = seen[e[1]]; best = e[1]
	return best
func proven() -> bool: return false ## men have no grades in the story, their commanders have
## The last duel of a war is not over with one good blow: badly hurt, he is sworn to by two companies of his own, and as long as one of them stands hardly anything reaches him (PG-REQ-336).
var oath := 0 ## 0 not yet, 1 called, 2 they stand about him, 3 they are gone
var oath_t := 0.0
func _sworn(i: int, dmg: float) -> float:
	var O: Dictionary = T.lord.oath; var full := max_hp(1, Kind.GENERAL)
	if oath == 0 and goal.type == "duel" and felled >= int(goal.n) - 1 and hp[i] - dmg < full * float(O.at): oath = 1; oath_t = float(O.secs); hp[i] = maxf(hp[i], full * float(O.to)); return 0.0
	return dmg * float(O.less) if oath in [1, 2] else dmg
func _oath() -> void:
	if oath == 0 or oath == 3: return
	if rival < 0 or not alive[rival]: oath = 3; return
	var here := Vector2(x[rival], d[rival])
	if oath == 1:
		oath = 2; var j := 0
		for k: String in T.lord.oath.men if int(tale.hard) > 1 else T.lord.oath.first:
			var id := muster(1, kind_id(k)); squads[id].oath = true; _put(id, here + Vector2(1.5 - 3.0 * j, -0.6)); j += 1
		notes.append({"type": "oath", "side": 1, "x": here.x, "d": here.y}); return
	oath_t -= DT
	if oath_t <= 0.0 or not squads.any(func(q: Dictionary) -> bool: return q.has("oath") and q.m.any(func(i: int) -> bool: return alive[i] == 1)): oath = 3; notes.append({"type": "oath_gone", "side": 0, "x": here.x, "d": here.y})
	elif tick % 45 == 0: notes.append({"type": "oath_beat", "side": 1, "x": here.x, "d": here.y})
func hurt(i: int, dmg: float, fx: float, fd: float, by: int, push := 0.0, elemental := false) -> void:
	if i == rival and i >= 0 and alive[i]: dmg = _sworn(i, dmg)
	var o := owner_of(i); var out_ := cur; if o >= 0: _load(o)
	_wound(i, dmg, fx, fd, by, push, elemental); _load(out_)
func _wound(i: int, dmg: float, fx: float, fd: float, by: int, push: float, elemental: bool) -> void:
	if i == me:
		dmg *= (1.0 - minf(0.4, perk("tough"))) * (1.0 - float(H.skills[2].get("cut", 0.0)) if ward > 0.0 else 1.0) * (1.0 - float(T.gear.items.mail.cut) if aegis > 0.0 else 1.0) * (1.0 - float(H.skills[3].get("less", 0.0)) if spins.has(cur) else 1.0); push = 0.0; calm = 0.0
	elif gear.has("flag") and not foe[i] and alive_me() and _by_flag(i): dmg *= 1.0 - float(T.gear.items.flag.less) * rank("flag")
	if gift_k[1 - int(foe[i])] == "might": dmg *= 1.0 + float(T.fount.might)
	if foe[i] and fury > 0.0: dmg *= 1.0 + float(T.chief.more)
	var was := alive[i]; super.hurt(i, dmg, fx, fd, by, push, elemental)
	if was and by == Kind.GENERAL and not elemental and not foe[i] and rival >= 0 and fx == x[rival] and fd == d[rival]: _lord_mark(i)
	if i == me and st[i] == St.HIT: _state(i, St.IDLE)
	if i == me and alive[i] and rank("mail") > 1 and aegis_t <= 0.0 and hp[i] < max_hp(0, kind[i]) * float(T.gear.items.mail.below): aegis = float(T.gear.items.mail.secs); aegis_t = float(T.gear.items.mail.again); notes.append({"type": "gear", "side": 0, "id": "mail", "x": x[i], "d": d[i]})
	if not was or alive[i]: return
	if i == me: ends.append([who, _cause(i, fx, fd, by)])
	if i == me and rule == "once": fallen += 1; _end(1, "once"); return
	if i == me: fallen += 1; back = float(T.back[0]) + float(T.back[1]) * level; me = -1; notes.append({"type": "down", "side": 0, "who": who, "led": cur == lead})
	elif foe[i]:
		var p := Vector2(x[i], d[i]); var k := kind_name(kind[i]); var by_ := _nearest_of(p); var b := body(by_)
		if b >= 0 and alive[b] and Vector2(x[b], d[b]).distance_to(p) < float(T.gear.near): silver += float(T.gear.kill.get(k, 4)) / maxf(1.0, team.size() * 0.6)
		_each(_learns.bind(p, k))
		if i == rival:
			felled += 1; rival = -1; lord_back = float(T.lord.back) * (0.6 if rule == "wrath" else 1.0); lord_cool = 6.0
			if goal.type == "duel" and felled >= int(goal.n): _end(0, "duel")
## What his own blade does besides (PG-REQ-296): the butcher grows strong on every soldier he fells, the frost knight's cut makes slow, and every third blow of the thunderer shakes the ground about him, a moment after it is seen.
func _lord_mark(i: int) -> void:
	var M: Dictionary = T.lord.marks[tale.lord]
	match String(tale.lord):
		"fire": if not alive[i]: hp[rival] = minf(max_hp(1, Kind.GENERAL), hp[rival] + max_hp(1, Kind.GENERAL) * float(M.heal)); notes.append({"type": "sap", "side": 1, "x": x[i], "d": d[i]})
		"frost": if alive[i]: slow_t[i] = float(M.slow); slow_k[i] = float(M.k); events.append([Ev.ICE, x[i], d[i], i])
		"thunder":
			if lord_at == tick: return
			lord_at = tick; lord_blows += 1
			if lord_blows % int(M.every) == 0: var P := _lord_art(float(M.part)); P.r = float(M.r); P.warn = float(M.warn); P.stun = float(M.stun); _zone(1, P, Vector2(x[rival], d[rival])); notes.append({"type": "stamp", "side": 1})
func _learns(p: Vector2, k: String) -> void: ## a foe has fallen near him
	if not alive_me() or p.distance_to(at_me()) >= float(T.gear.near): return
	if p.distance_to(at_me()) < float(T.xp.near): gain(float(T.xp.kill.get(k, 9)))
	if rank("cup") > 1: hp[me] = minf(max_hp(0, kind[me]), hp[me] + max_hp(0, kind[me]) * float(T.gear.items.cup.heal))
	if rank("jade") > 1: for q in 4: cool[q] = maxf(0.0, cool[q] - float(T.gear.items.jade.back))
func _ends() -> void:
	super(); if goal.type == "burn" and clock() >= float(goal.secs): _end(1, "late")
	if tale.has("dawn") and out == Out.RUN and clock() >= float(tale.dawn): _end(1, "dawn") # on the road of beacons every fire must be lit before day
func advice() -> String: return why if why in ["boats", "flags"] else "dawn" if why == "dawn" else "escort" if why == "escort" else "burn" if goal.type == "burn" and why == "late" else ("by_" + worst(ends) if not ends.is_empty() else "fallen") if fallen > 1 else "tale"
func shields() -> int: ## won; in time, or falling not too often is what the last two ask
	if out != Out.WIN: return 0
	return 1 + 2 * int(level >= int(tale.par) if goal.type == "last" else clock() <= float(tale.par)) + 4 * int(fallen <= maxi(1, team.size()))
func state_hash() -> int: return hash([super(), xp, level, cool, perks, lord_level, waves, silver, gear, chief_t, chiefs_down, founts, gift_k, links, lead, close, brought, stolen, staves, burnt, traps, raid_t, range(team.size()).map(func(j: int) -> Array: return [body(j), his(j, "level"), his(j, "xp")])])

# ---------------------------------------------------------------- the way through the story, and the save
static func won(b: Dictionary, id: String) -> bool: return b.get("tales", {}).has(id)
static func tried(b: Dictionary, id: String) -> bool: return b.get("trials", {}).has(id)
static func stars(b: Dictionary, id: String) -> int: var v := int(b.get("tales", {}).get(id, 0)); return (v & 1) + (v >> 1 & 1) + (v >> 2 & 1)
static func open(t: Dictionary, b: Dictionary, id: String) -> bool:
	for i in t.wars.size(): if t.wars[i].id == id: return i == 0 or won(b, String(t.wars[i].get("after", t.wars[i - 1].id))) # a side road opens after a war of its own
	return false
static func next(t: Dictionary, id: String) -> String:
	for i in t.wars.size() - 1: if t.wars[i].id == id: return t.wars[i + 1].id
	return ""
static func front(t: Dictionary, b: Dictionary) -> String:
	for w: Dictionary in t.wars: if not won(b, w.id): return w.id
	return ""
static func settle(b: Dictionary, r: Tale) -> Dictionary:
	var s := r.shields(); if s == 0: return {"gold": 30 if r.clock() >= 120.0 else 0, "fresh": false, "shields": 0}
	if r.rule != "": ## a trial is kept apart from the story
		if not b.get("trials") is Dictionary: b.trials = {}
		var was := int(b.trials.get(r.war, 0)); b.trials[r.war] = was | s; return {"gold": int(float(r.tale.pay) * float(r.T.trial.pay if was == 0 else r.T.trial.again)), "fresh": was == 0, "shields": s}
	if not b.get("tales") is Dictionary: b.tales = {}
	var had := int(b.tales.get(r.war, 0)); var more := 0; for i in 3: more += int((s & ~had) >> i & 1)
	b.tales[r.war] = had | s; return {"gold": int(float(r.tale.pay) * (1.0 if had == 0 else 0.25)) + more * 40, "fresh": had == 0, "shields": s}
## An unfinished battle outlives an update (PG-REQ-298): numbers, words and new things may change under it. A war that has moved to another land is finished where it was begun. Only another aim, or a raised SHAPE, makes it void: raise SHAPE when what is saved can no longer be carried on.
const SHAPE := 1
static func form_of(w: Dictionary) -> String: return "%d %s %s" % [SHAPE, w.land, w.goal.type]
func _mend() -> void: ## what an older version did not know gets its first value, what is no more is dropped
	var known := func(l: Array) -> Array: return l.filter(func(k: Variant) -> bool: return T.perks.has(k) or String(k).begins_with("x_") and T.mastery.has(String(k).substr(2)))
	var blank := {"me": -1, "band": -1, "want": Vector2.ZERO, "walking": false, "lock": -1, "level": 1, "xp": 0.0, "cool": [0.0, 0.0, 0.0, 0.0], "perks": [], "offer": [], "back": 0.0, "ward": 0.0, "fly": {}, "gear": {}, "blows": 0, "aegis": 0.0, "aegis_t": 0.0, "calm": 0.0, "who": who}
	for o: Dictionary in team: o.merge(blank); o.perks = known.call(o.perks); o.offer = known.call(o.offer)
	perks.assign(known.call(perks)); offer.assign(known.call(offer)); boons.assign(boons.filter(func(k: Variant) -> bool: return k == "purse" or T.perks.has(k)))
	for g: String in gear.keys(): if not T.gear.items.has(g): gear.erase(g)
	if T.heroes.has(who): H = T.heroes[who]
func freeze() -> String:
	var v := Battle._vars(self, ["cfg", "K", "R", "T", "H", "made", "tale", "events", "notes", "beats", "walls", "brain", "lie"]); return Marshalls.raw_to_base64(var_to_bytes({"v": 1, "id": war, "again": rule != "", "by": guest, "form": form_of(tale), "sim": v}).compress(FileAccess.COMPRESSION_DEFLATE))
static func wake(text: String, c: Dictionary, t: Dictionary) -> Tale:
	var raw := Marshalls.base64_to_raw(text).decompress_dynamic(8 << 20, FileAccess.COMPRESSION_DEFLATE); if raw.is_empty(): return null
	var o: Variant = bytes_to_var(raw); if not o is Dictionary or o.get("v") != 1 or war_of(t, String(o.get("id", ""))).is_empty(): return null
	var where := String(o.get("form", "")).get_slice(" ", 1); if where != "" and Land.of(where) == null: return null
	var r := Tale.new(c, t, o.id, 1, bool(o.get("again", false)), String(o.get("by", "")), where); if o.has("form") and o.form != form_of(r.tale): return null
	if not o.sim is Dictionary or String(o.sim.get("war", "")) != r.war or not t.heroes.has(String(o.sim.get("who", ""))): return null
	Battle._put(r, o.sim); r._mend(); r._learnt(); if r.tale.has("lords"): r.tale.lord = r.tale.lords[maxi(0, r.felled - int(r.rival < 0)) % (r.tale.lords as Array).size()]
	return r
