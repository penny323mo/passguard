class_name AnimState extends RefCounted
## Maps simulation states to clips and cross-fades. Shared by both crowd renderers.
const FADE := 0.12
var cheer := false ## the gate held: the defenders shake their weapons
var clip: Array[String] = []; var t := PackedFloat32Array(); var last := PackedInt32Array(); var g := PackedInt32Array(); var st_prev := PackedFloat32Array()
var prev_row := PackedFloat32Array(); var fade := PackedFloat32Array(); var row := PackedFloat32Array(); var assets: Array
const CYC := {"archer": 1.0, "guard": 0.9, "light": 0.9, "axe": 0.95, "giant": 0.75, "lancer": 1.7}
func _init(a: Array) -> void:
	assets = a; clip.resize(Sim.MAXU); clip.fill("")
	for p in [t, prev_row, fade, row, st_prev]: p.resize(Sim.MAXU)
	last.resize(Sim.MAXU); last.fill(-1); g.resize(Sim.MAXU)

var skin := {} ## man -> {kind, scale, contact, own}: a commander who is drawn with another body than his kind's; `own` is when his own blow lands
var pose := {} ## man -> {clip, at, yaw, up}: held in a pose for this picture, whatever the rules say
func body(s: Sim, i: int) -> int: return int(skin[i].kind) if skin.has(i) else int(s.kind[i])
func size(s: Sim, i: int) -> float: return float(skin[i].scale) if skin.has(i) else float(s.K[s.kind[i]].scale)
var toil := {} ## man -> which way he strikes: those who stand idle by a boat and hack at it (looks only)
func glad(s: Sim, i: int) -> bool: return cheer and not s.foe[i] and s.alive[i] == 1 and s.st[i] == Sim.St.IDLE
func want(s: Sim, i: int) -> String:
	if pose.has(i): return pose[i].clip
	if glad(s, i): return "attack"
	match s.st[i]:
		Sim.St.MOVE:
			if skin.has(i) and skin[i].has("pace") and assets[skin[i].kind].clips.has("gallop"): return "gallop" if skin[i].pace > 1.9 or skin[i].pass else "walk"
			else: return "walk" if s.kind[i] != Sim.Kind.LANCER or s.spd[i] < 1.2 else "gallop"
		Sim.St.ATTACK: return "pass" if skin.has(i) and skin[i].get("pass", false) and assets[skin[i].kind].clips.has("pass") else "attack"
		Sim.St.HIT: return "hit"
		Sim.St.LIFT: return "lift"
		Sim.St.BRACE: return "brace" if s.kind[i] == Sim.Kind.GUARD else "idle"
		Sim.St.BLOCK: return "block" if s.kind[i] == Sim.Kind.GUARD else "hit"
		Sim.St.DEAD: return ["death_a", "death_b", "death_c"][s.var_a[i] % 3]
		Sim.St.CHARGE: return "walk" if s.st_t[i] < 0.35 else "gallop"
	return "attack" if _guarding(s, i) or toil.has(i) else "idle"

func _guarding(s: Sim, i: int) -> bool: return s.even and s.kind[i] == Sim.Kind.LANCER and s.st[i] == Sim.St.IDLE and s.cd[i] > 0.0 # between two blows the lance stays down
func update(s: Sim, i: int, dt: float) -> void:
	var A: UnitAssets = assets[body(s, i)]; if A == null: return
	var w := want(s, i); var restart := s.st[i] == Sim.St.ATTACK and s.st_t[i] < st_prev[i]; st_prev[i] = s.st_t[i]
	if g[i] != s.gen[i]: g[i] = s.gen[i]; clip[i] = w; fade[i] = 0.0; t[i] = float(hash(i * 7919 + g[i]) % 1000) / 1000.0 * 2.0
	elif clip[i] != w or restart:
		prev_row[i] = row[i]; fade[i] = 1.0; clip[i] = w
		t[i] = float(hash(i * 31 + 7) % 100) / 100.0 if w == "walk" or w == "idle" or w == "brace" else 0.0
	else: fade[i] = maxf(0.0, fade[i] - dt / FADE)
	var c: Dictionary = A.clips[w]; var rate := 1.0
	if w in ["walk", "gallop"] and skin.has(i) and skin[i].has("pace"): rate = float(skin[i].pace) / (float(c.events.speed) * size(s, i)) * (1.0 if w == "walk" else 1.3)
	elif w == "walk": rate = s.spd[i] / (float(c.events.speed) * size(s, i))        # feet match ground speed
	elif w == "gallop" and s.st[i] == Sim.St.MOVE: rate = s.spd[i] / (7.0 * float(s.K[s.kind[i]].scale)) * 1.25
	t[i] += dt * rate; var tt := t[i]
	if s.st[i] == Sim.St.ATTACK or s.st[i] == Sim.St.DEAD or w == "hit" or w == "block": tt = maxf(0.0, s.st_t[i] - (0.07 * (s.var_a[i] / 3) if s.st[i] == Sim.St.DEAD else 0.0))   # hit frames stay locked to the simulation
	if skin.has(i) and s.st[i] == Sim.St.ATTACK: tt *= float(skin[i].contact) / float(skin[i].own)
	if pose.has(i): tt = float(pose[i].at)
	if _guarding(s, i): tt = float(c.dur)
	elif toil.has(i) and s.st[i] == Sim.St.IDLE: tt = fmod(t[i] + (i % 7) * 0.19, float(c.dur) + 0.15 + (i % 3) * 0.12)
	if glad(s, i): tt = float(c.dur) * 0.32 * (0.5 - 0.5 * cos(t[i] * (6.0 + i % 3) + i))
	var fr: float = tt * float(c.fps); var last_f: float = c.frames - 1
	row[i] = float(c.start) + (fmod(fr, last_f) if c.loop else minf(fr, last_f))
