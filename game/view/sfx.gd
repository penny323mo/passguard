class_name Sfx extends Node
## Sound for battle and interface. A volley or a melee is played as a few voices, not one per soldier.
const GAP := {"splash": 0.08, "bow": 0.05, "hit": 0.06, "clang": 0.07, "fall": 0.09, "slam": 0.15, "ice": 0.12, "zap": 0.09, "fire": 0.12, "arcane": 0.10, "boom": 0.10, "ram": 0.12, "mend": 0.6, "dread": 0.8, "volley": 0.22, "cheer": 2.0, "chop": 0.16, "mine": 0.18, "reap": 0.16}
const VOL := {"bow": -13.0, "hit": -13.0, "clang": -15.0, "fall": -12.0, "slam": -8.0, "ice": -12.0, "zap": -7.0, "fire": -11.0, "arcane": -12.0, "boom": -11.0, "hoof": -6.5, "throw": -7.0, "wind": -3.0, "splash": -5.0, "gate": -3.0, "ram": -4.0, "breach": -7.0, "sweep": -5.0, "tap": -8.0, "page": -7.0, "coin": -6.0, "pick": -8.0, "place": -4.0, "card": -8.0, "deny": -6.0, "merge": -3.0, "enchant": -5.0, "count": -4.0, "start": -3.0, "win": -3.0, "lose": -3.0, "horn": -9.0, "mend": -4.0, "dread": -3.0, "drum": -7.0, "volley": -4.0, "cheer": -3.0, "roar": -5.0, "thunder": -13.0, "chop": -21.0, "mine": -23.0, "reap": -24.0}
var bank := {}; var before := {}; var pool: Array[AudioStreamPlayer] = []; var last := {}; var turn := 0; var music := AudioStreamPlayer.new(); var tune := ""; var sound_on := true; var music_on := true; var muted := false; var din := AudioStreamPlayer.new(); var swell := 0.0; var attack := false ## the gate on the field is the enemy's
func _init() -> void:
	for n: String in VOL:
		var v := []
		if ResourceLoader.exists("res://assets/audio/%s.wav" % n): v.append(load("res://assets/audio/%s.wav" % n))
		for i in 7: if ResourceLoader.exists("res://assets/audio/%s%d.wav" % [n, i]): v.append(load("res://assets/audio/%s%d.wav" % [n, i]))
		bank[n] = v
	for i in 28: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for i in 20: var p := AudioStreamPlayer2D.new(); p.attenuation = 0.0001; p.max_distance = 1e6; p.panning_strength = 2.0; add_child(p); placed.append(p)
	add_child(music); din.stream = load("res://assets/audio/din.wav"); add_child(din); boots.stream = load("res://assets/audio/march.wav"); add_child(boots); shower.stream = load("res://assets/audio/rain.wav"); shower.volume_db = -17.0; add_child(shower); add_child(breeze)
## A blow is heard from where it falls (PG-REQ-423): to the left or the right as the eye sees it, and fainter the farther it is from the middle of the picture.
var placed: Array[AudioStreamPlayer2D] = []; var next := 0; var cam: Camera3D; var side := NAN ## -1 the left edge of the screen, 1 the right, NAN for sounds that have no place
var ear := Vector3.ZERO ## on open lands: where the eye rests, and how much of the land it takes in
func _side(e: Array) -> float:
	if cam == null or not cam.is_inside_tree() or e.size() < 3 or e[0] in NEAR or not (e[1] is float or e[1] is int) or not (e[2] is float or e[2] is int): return NAN
	var p := Vector3(e[1], 0.5, -float(e[2])); if cam.is_position_behind(p): return NAN
	var w := cam.get_viewport().get_visible_rect().size.x; return clampf(cam.unproject_position(p).x / maxf(w, 1.0) * 2.0 - 1.0, -1.0, 1.0)
func _from(n: String, s: AudioStream, db: float, pitch: float) -> bool: ## false when every voice is busy
	for i in placed.size():
		var q := placed[(next + i) % placed.size()]; if q.playing: continue
		next = (next + i + 1) % placed.size(); var v := get_viewport().get_visible_rect().size; q.position = v * 0.5 + Vector2(side * WIDE * v.x, 0); q.stream = s; q.volume_db = db + 6.0; q.pitch_scale = pitch; q.play(); return true
	return false
const WIDE := 0.5 ## how far apart the edges of the screen are heard
func play(n: String, vol := 0.0, pitch := 1.0) -> void:
	if not sound_on or bank.get(n, []).is_empty(): return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last.get(n, -9.0)) < float(GAP.get(n, 0.0)): return
	last[n] = now; duck = maxf(duck, float(HEAVY.get(n, 0.0))); var p: AudioStreamPlayer = null
	if not is_nan(side):
		var l: int = bank[n].size(); var k := randi() % l
		if l > 1 and k == int(before.get(n, -1)): k = (k + 1 + randi() % (l - 1)) % l
		if _from(n, bank[n][k], float(VOL[n]) + vol, pitch * (randf_range(0.94, 1.07) if n in GAP else 1.0)): before[n] = k; return
	for i in pool.size(): var q := pool[(turn + i) % pool.size()]; if not q.playing: p = q; turn = (turn + i + 1) % pool.size(); break
	if p == null: # steal only for sounds that matter
		if n in GAP and n != "boom" and n != "slam" and n != "cheer": return
		p = pool[turn]; turn = (turn + 1) % pool.size()
	var of: int = bank[n].size(); var pick := randi() % of
	if of > 1 and pick == int(before.get(n, -1)): pick = (pick + 1 + randi() % (of - 1)) % of # never the same recording twice running
	before[n] = pick; p.stream = bank[n][pick]; p.volume_db = float(VOL[n]) + vol; p.pitch_scale = pitch * (randf_range(0.94, 1.07) if n in GAP else 1.0); p.play()
## A great blow is heard because the music makes room for it: down at once, back within a second (PG-REQ-216).
const HEAVY := {"boom": 5.0, "breach": 7.0, "gate": 4.0, "thunder": 4.0, "slam": 2.0, "roar": 5.0, "dread": 4.0, "horn": 3.0}
var duck := 0.0; var level := -11.0
func _process(dt: float) -> void:
	if duck <= 0.0: return
	duck = maxf(0.0, duck - dt * 5.0)
	if not (turnover and turnover.is_running()): music.volume_db = level - duck
## The roar of the whole field, under the single blows: it swells with the number of men fighting (0 to 1) and dies away when they stop.
func rumble(want: float, dt: float) -> void:
	if muted or not sound_on: want = 0.0; swell = 0.0
	swell = move_toward(swell, want, dt * (0.9 if want > swell else 0.45))
	if swell < 0.01: din.stop(); return
	din.volume_db = -11.0 + linear_to_db(swell)
	if not din.playing: din.play(randf() * 11.0)
## Under the single blows lie whole layers, each with its own loudness: the drums behind the lines, horses at the gallop, banners in the wind (PG-REQ-384).
const BEDS := {"drums": -9.0, "hooves": -6.0, "flags": -10.0}
var beds := {}; var risen := {}
func layer(n: String, want: float, dt: float) -> void:
	if muted or not sound_on: want = 0.0; risen[n] = 0.0
	var v := move_toward(float(risen.get(n, 0.0)), want, dt * (0.7 if want > float(risen.get(n, 0.0)) else 0.3)); risen[n] = v
	if v < 0.02:
		if beds.has(n): beds[n].stop()
		return
	if not beds.has(n): var p := AudioStreamPlayer.new(); p.stream = load("res://assets/audio/bed_%s.wav" % n); add_child(p); beds[n] = p
	beds[n].volume_db = float(BEDS[n]) + linear_to_db(v)
	if not beds[n].playing: beds[n].play(randf() * 6.0)
func still() -> void: for n: String in beds: beds[n].stop(); risen[n] = 0.0
var shower := AudioStreamPlayer.new(); var raining := false
var breeze := AudioStreamPlayer.new(); var airs := {"day": load("res://assets/audio/air.wav"), "night": load("res://assets/audio/night.wav"), "river": load("res://assets/audio/river.wav"), "gale": load("res://assets/audio/gale.wav"), "blaze": load("res://assets/audio/blaze.wav")}
## The hour gives the field its own air: rain, crickets by night, or wind in the leaves; a river and snow have a voice of their own.
func weather(mood: String, scene := "") -> void:
	raining = mood == "rain"; var s: AudioStream = null if raining else airs["blaze" if scene == "ruin" else "river" if scene in ["bridge", "ford", "rift", "marsh", "bank"] and mood != "gale" else "gale" if scene in BattleEnv.WINTERS or scene == "steppe" or mood == "gale" else "night" if mood == "night" else "day"]
	if breeze.stream != s: breeze.stop(); breeze.stream = s
## Heard between the fights and lost under them (din: how loud the field is, 0 to 1).
func _breathe() -> void:
	if muted or not sound_on or breeze.stream == null: breeze.stop(); return
	breeze.volume_db = -15.0 - 12.0 * swell
	if not breeze.playing: breeze.play(randf() * 9.0)
var boots := AudioStreamPlayer.new(); var tread := 0.0
## Boots on the road: louder with more men walking and the nearer they are (0 to 1).
func tramp(want: float, dt: float) -> void:
	if muted or not sound_on: want = 0.0; tread = 0.0
	if raining and sound_on and not muted:
		if not shower.playing: shower.play(randf() * 8.0)
	elif shower.playing: shower.stop()
	_breathe(); tread = move_toward(tread, want, dt * 0.8)
	if tread < 0.02: boots.stop(); return
	boots.volume_db = -15.0 + linear_to_db(tread)
	if not boots.playing: boots.play(randf() * 6.0)
## What one walking man adds, by his distance from the listener.
static func step_of(away: float) -> float: return 1.0 / (18.0 * (1.0 + maxf(0.0, away) * 0.18))
## A blow at the far end of the field is fainter than one under the wall: up to 8 dB.
func far(e: Array) -> float:
	if ear.z > 0.0 and e.size() > 2 and not e[0] in NEAR and (e[1] is float or e[1] is int) and (e[2] is float or e[2] is int): return -8.0 * clampf(Vector2(e[1], e[2]).distance_to(Vector2(ear.x, ear.y)) / ear.z, 0.0, 1.2) - clampf((ear.z - 20.0) * 0.25, 0.0, 4.0)
	return 0.0 if e.size() < 3 or e[0] in NEAR else -clampf((float(e[2]) + 1.0 if not attack else 10.2 - float(e[2])) - 3.0, 0.0, 10.0) * 0.8
const NEAR := [Sim.Ev.GATE, Sim.Ev.MERGE, Sim.Ev.DROP, Sim.Ev.LIFT, Sim.Ev.ENCHANT, Sim.Ev.DRUM, Sim.Ev.MEND, Sim.Ev.BUILD, Sim.Ev.BOND, Sim.Ev.PROMOTE, Sim.Ev.WARN, Sim.Ev.REFUSE, Sim.Ev.DREAD]
## How loud a fight of this many men is: the first dozen count most.
static func heat(men: int) -> float: return minf(sqrt(men / 30.0), 1.0) if men > 2 else 0.0
var coming: AudioStream ## the warlord's piece, read before the battle so that his entrance does not stutter
var leaving := AudioStreamPlayer.new(); var turnover: Tween ## the piece that is dying away under the new one
const LOUD := {"menu": -2.0, "field": -4.0, "war": -4.5, "battle": -4.5, "siege": -4.5, "boss": -4.5} ## what each piece is turned to
func song(n: String) -> void:
	if n == tune and music.playing and music_on: return
	tune = n
	if not music_on or n == "": music.stop(); leaving.stop(); return
	var s: AudioStreamWAV = load("res://assets/audio/music_%s.wav" % n)
	if music.stream == s and music.playing: return
	var loud := float(LOUD.get(n, -9.0)); level = loud
	if turnover: turnover.kill()
	if music.playing: # one piece gives way to the other, with no hole between them
		if leaving.get_parent() == null: add_child(leaving)
		var old := music; music = leaving; leaving = old; turnover = create_tween().set_parallel(); music.volume_db = -30.0; turnover.tween_property(music, "volume_db", loud, 0.5); turnover.tween_property(leaving, "volume_db", -50.0, 1.4); turnover.chain().tween_callback(leaving.stop)
	else: music.volume_db = loud
	music.stream = s; music.play()
func options(sound: bool, mus: bool) -> void:
	sound_on = sound; var was := music_on; music_on = mus
	if was != mus or not mus: song(tune)
func event(e: Array) -> void:
	if muted: return
	var o := far(e); side = _side(e); _heard(e, o); side = NAN
func _heard(e: Array, o: float) -> void:
	match e[0]:
		Sim.Ev.SHOT: play("bow", o + (3.0 if e.size() > 4 and e[4] >= 0 else 0.0))
		Sim.Ev.HIT: play("hit", o + (4.0 if e[3] == Sim.Kind.LANCER else 0.0))
		Sim.Ev.STEEL: play("clang", o)
		Sim.Ev.PLUNGE: play("splash", o)
		Sim.Ev.DEATH: play("fall", o + (5.0 if e[3] == Sim.Kind.GIANT or e[3] == Sim.Kind.GENERAL else 0.0), 0.7 if e[3] == Sim.Kind.GIANT or e[3] == Sim.Kind.GENERAL else 1.0)
		Sim.Ev.SLAM: play("slam", o)
		Sim.Ev.SWEEP: play("sweep", o); play("slam", o - 5.0)
		Sim.Ev.GATE: # the alarm bell and the long buzz are for our own gate only
			if attack: play("ram"); Platform.vibrate(15)
			else: play("gate"); Platform.vibrate(60)
		Sim.Ev.CHARGE: play("horn", -3.0); play("hoof"); play("cheer", -10.0)
		Sim.Ev.MERGE: play("merge")
		Sim.Ev.DROP: play("place")
		Sim.Ev.ICE: play("ice", o)
		Sim.Ev.ZAP: play("zap", o)
		Sim.Ev.FIRE: play("fire", o + (0.0 if e[3] > 0 else -7.0), 1.0 if e[3] > 0 else 1.25)
		Sim.Ev.ARCANE: play("arcane", o)
		Sim.Ev.ENCHANT: play("enchant")
		Sim.Ev.VORTEX: play("wind", o)
		Sim.Ev.DRUM: play("drum")
		Sim.Ev.MEND: play("mend")
		Sim.Ev.ART:
			match e[3]:
				"tower": play("ice", 3.0, 0.85); play("volley", -2.0)
				"foundry": play("fire", 6.0, 0.7); play("boom", 3.0, 0.8)
				"drill": play("zap", 5.0, 0.8); play("thunder", 2.0)
				"market": play("enchant", 0.0, 1.15)
				"huo": play("enchant", 3.0, 0.9); play("cheer", -2.0)
				"yue": play("dread", 4.0, 0.8); play("thunder", 0.0, 0.7)
				"su": play("volley", 0.0, 0.8); play("horn", -6.0, 1.2)
		Sim.Ev.RAIN: play("volley", -5.0)
		Sim.Ev.DREAD: play("dread")
		Sim.Ev.THROW: play("throw")
		Sim.Ev.BUILD: play("place"); play("throw", -6.0, 0.8)
		Sim.Ev.BREAK: play("ram", o - 7.0, 1.3); if e[3] == 1: play("breach", o - 9.0, 1.4)
		Sim.Ev.KINDLE: play("fire", o + 4.0, 0.8)
		Sim.Ev.BOND: play("merge", -7.0, 1.25)
		Sim.Ev.PROMOTE: play("merge", 2.0, 0.85); play("horn", -8.0, 1.2)
		Sim.Ev.FALLIN: play("fall", 3.0, 0.8); play("place", -5.0, 0.7)
		Sim.Ev.SALLY: play("horn", -5.0, 1.25); play("cheer", -10.0, 1.1)
		Sim.Ev.BOOM: play("boom", o)
