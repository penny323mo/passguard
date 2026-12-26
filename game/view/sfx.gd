class_name Sfx extends Node
## Sound for battle and interface. A volley or a melee is played as a few voices, not one per soldier.
const GAP := {"bow": 0.05, "hit": 0.06, "clang": 0.07, "fall": 0.09, "slam": 0.15, "ice": 0.12, "zap": 0.09, "fire": 0.12, "arcane": 0.10, "boom": 0.10, "ram": 0.12}
const VOL := {"bow": -13.0, "hit": -13.0, "clang": -15.0, "fall": -12.0, "slam": -4.0, "ice": -12.0, "zap": -9.0, "fire": -11.0, "arcane": -12.0, "boom": -3.0, "hoof": -4.0, "throw": -7.0, "wind": -3.0, "gate": -1.0, "ram": -4.0, "breach": -1.0, "sweep": -5.0, "tap": -8.0, "pick": -8.0, "place": -4.0, "card": -8.0, "deny": -6.0, "merge": -3.0, "enchant": -5.0, "count": -4.0, "start": -3.0, "win": -3.0, "lose": -3.0, "horn": -5.0}
var bank := {}; var pool: Array[AudioStreamPlayer] = []; var last := {}; var turn := 0; var music := AudioStreamPlayer.new(); var tune := ""; var sound_on := true; var music_on := true; var muted := false; var duck := 0.0; var attack := false ## the gate on the field is the enemy's
func _init() -> void:
	for n: String in VOL:
		var v := []
		if ResourceLoader.exists("res://assets/audio/%s.wav" % n): v.append(load("res://assets/audio/%s.wav" % n))
		for i in 3: if ResourceLoader.exists("res://assets/audio/%s%d.wav" % [n, i]): v.append(load("res://assets/audio/%s%d.wav" % [n, i]))
		bank[n] = v
	for i in 16: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	add_child(music)
func play(n: String, vol := 0.0, pitch := 1.0) -> void:
	if not sound_on or bank.get(n, []).is_empty(): return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last.get(n, -9.0)) < float(GAP.get(n, 0.0)): return
	last[n] = now; var p: AudioStreamPlayer = null
	for i in pool.size(): var q := pool[(turn + i) % pool.size()]; if not q.playing: p = q; turn = (turn + i + 1) % pool.size(); break
	if p == null: # steal only for sounds that matter
		if n in GAP and n != "boom" and n != "slam": return
		p = pool[turn]; turn = (turn + 1) % pool.size()
	p.stream = bank[n][randi() % bank[n].size()]; p.volume_db = float(VOL[n]) + vol; p.pitch_scale = pitch * (randf_range(0.94, 1.07) if n in GAP else 1.0); p.play()
func song(n: String) -> void:
	tune = n
	if not music_on or n == "": music.stop(); return
	var s: AudioStreamWAV = load("res://assets/audio/music_%s.wav" % n)
	if music.stream == s and music.playing: return
	music.stream = s; music.volume_db = -11.0 if n == "battle" else -8.0; music.play()
func options(sound: bool, mus: bool) -> void:
	sound_on = sound; var was := music_on; music_on = mus
	if was != mus or not mus: song(tune)
func event(e: Array) -> void:
	if muted: return
	match e[0]:
		Sim.Ev.SHOT: play("bow", 3.0 if e.size() > 4 and e[4] >= 0 else 0.0)
		Sim.Ev.HIT: play("hit", 4.0 if e[3] == Sim.Kind.LANCER else 0.0)
		Sim.Ev.STEEL: play("clang")
		Sim.Ev.DEATH: play("fall", 5.0 if e[3] == Sim.Kind.GIANT or e[3] == Sim.Kind.GENERAL else 0.0, 0.7 if e[3] == Sim.Kind.GIANT or e[3] == Sim.Kind.GENERAL else 1.0)
		Sim.Ev.SLAM: play("slam")
		Sim.Ev.SWEEP: play("sweep"); play("slam", -5.0)
		Sim.Ev.GATE: # the alarm bell and the long buzz are for our own gate only
			if attack: play("ram"); Platform.vibrate(15)
			else: play("gate"); Platform.vibrate(60)
		Sim.Ev.CHARGE: play("horn", -3.0); play("hoof")
		Sim.Ev.MERGE: play("merge")
		Sim.Ev.DROP: play("place")
		Sim.Ev.ICE: play("ice")
		Sim.Ev.ZAP: play("zap")
		Sim.Ev.FIRE: play("fire")
		Sim.Ev.ARCANE: play("arcane")
		Sim.Ev.ENCHANT: play("enchant")
		Sim.Ev.VORTEX: play("wind")
		Sim.Ev.DRUM: play("slam", 2.0, 1.5); play("horn", -4.0, 1.2)
		Sim.Ev.MEND: play("enchant", -6.0, 1.2)
		Sim.Ev.RAIN: play("bow", 6.0, 0.9); play("hit", -2.0)
		Sim.Ev.DREAD: play("horn", -2.0, 0.7); play("slam", -8.0, 0.8)
		Sim.Ev.THROW: play("throw")
		Sim.Ev.BOOM: play("boom")
