class_name CampWar extends Node3D
## One free camp on the screen (PG-REQ-359, 360): steps a Camp, shows it, and turns fingers into orders. One finger moves the land or touches what is meant; held still and then drawn it takes in many; two fingers bring the land nearer or farther.
enum At { PLAY, PAUSE, OVER }
const PITCH := 50.0; const FOV := 30.0
var app: Node; var r: Camp; var land: Country; var hud: CampHud; var at := At.PLAY; var acc := 0.0; var speed := 1; var over := 0.0; var beat := 0.0; var snap := 0.0; var jolt := 0.0
var focus := Vector2.ZERO; var to_ := Vector2.INF; var tall := 22.0; var sel: Array = []; var pick := {}; var chart: ImageTexture; var laying := ""; var lay_at := Vector2.INF
func _init(a: Node, c: Camp) -> void: app = a; r = c
func _ready() -> void:
	if app.arg.has("all") and r.clock() < 1.0: r.players[0].age = 3; r.players[0].stock = [2000.0, 2000.0, 2000.0]; r.muster(0, "bow", r.map.near_open(r.map.starts[0] + Vector2(3.5, -2.5))); if r.players[0].faction in ["jiang", "wolf"]: r.raise(0, "store", r.map.near_open(r.map.starts[0] + (r.map.mid - r.map.starts[0]).normalized() * 9.0), true)
	if app.arg.has("all") and r.clock() < 1.0: for k in 2: r.raise(0, "house", r.map.near_open(r.map.starts[0] - (r.map.mid - r.map.starts[0]).normalized().rotated(k * 1.4 - 0.7) * 6.0), true)
	if app.arg.has("all") and app.arg.has("ally") and r.clock() < 1.0: # a landmark that stood and fell
		var lm: Dictionary = r.halls[r.raise(0, "pride", r.pride_spot(0), true)]; var mk: Dictionary = r.marks(0)[0]; lm["mark"] = mk.id; lm["look"] = mk.look; lm["rank"] = 2; r.strike_hall(lm, 1e6, 1)
	if app.arg.has("all") and r.clock() < 1.0 and r.players[0].faction == "ember": r.muster(0, "bow", r.map.near_open(r.map.thicket(r.map.starts[0]) + Vector2(0, -5.0))) # ?all=1 is for tests
	app.get_viewport().disable_3d = false; Land.now = null if r.map.rise.is_empty() else Land.country(r.map, Country.RIM); RenderingServer.global_shader_parameter_set("land_on", 1.0 if Land.now else 0.0); land = Country.new(r); add_child(land); app._sides(false)
	var fx: Fx = app.fx; fx.P.clear(); fx.segs.clear(); fx.falls.clear(); fx.spikes.clear(); fx.shards.clear(); fx.lamps.clear(); fx.bend(Land.now != null); app.litter.bend(Land.now != null); if Land.now: chart = ImageTexture.create_from_image(Land.now.chart()); RenderingServer.global_shader_parameter_set("land_map", chart); RenderingServer.global_shader_parameter_set("land_box", Vector4(Land.now.x0, Land.now.d0, Land.now.inch, 0.0))
	app.litter.clear(); app.litter.ground(land.noise); app.litter.attack = false; app.machines.clear(); _reach(land.whole())
	app.crowd.mixed = true; app.crowd.an.cheer = false; app.crowd.stand_on({"in_field": 0.0}); app.crowd.lift(0.75); app.sfx.muted = false; app.sfx.song("field"); app.scrim.visible = false
	_misty(); hud = _face(); app.layer.add_child(hud); app.layer.move_child(hud, 1); speed = clampi(int(app.opt.speed), 1, 3)
	for h: Dictionary in r.halls: if h.built >= 1.0 and seen_hall(h): land.tread(Vector2(h.x, h.d), float(r.C.buildings[h.k].half) + 2.4, 0.9)
	for z: Dictionary in r.map.nodes: land.tread(Vector2(z.x, z.d), 2.2, 0.55)
	for o: Dictionary in r.posts: land.tread(Vector2(o.x, o.d), 3.0, 0.8)
	focus = r.map.starts[0] + (r.map.mid - r.map.starts[0]).normalized() * (5.0 if _vs().x > _vs().y or r is Saga else 1.0); tall = 25.0 if _vs().y > _vs().x else 21.0; _look(); app.sfx.play("start"); if r.clock() < 1.0 and not r is Saga: hud.say(Tx.t("fc_start" if _vs().x > _vs().y else "fc_turn"), 5.0)
func _face() -> CampHud: return CampHud.new(self)
# ---------------------------------------------------------------- what is in sight (PG-REQ-403)
var mist: Mist; var murk := {}; var mist_t := 0.0; var sheets: Array = []; const GLANCE := 0.3
func _misty() -> void:
	if not r.setup.get("fog", false): return
	mist = Mist.new(r, String(r.setup.get("known", "")), r.setup.get("met", [])); land.mist = mist; for k in 2: sheets.append(ImageTexture.create_from_image(_sheet()))
	RenderingServer.global_shader_parameter_set("mist_box", Vector4(-r.map.half, 0.0, 1.0 / r.map.size, 1.0 / r.map.deep)); _lay_mist(0.0); _hide(); land.show_halls()
func _sheet() -> Image: return Image.create_from_data(r.map.size, r.map.deep, false, Image.FORMAT_L8, mist.now)
func _lay_mist(k: float) -> void: RenderingServer.global_shader_parameter_set("mist_was", sheets[0]); RenderingServer.global_shader_parameter_set("mist_now", sheets[1]); RenderingServer.global_shader_parameter_set("mist_on", Vector2(1.0, k))
func _hide() -> void: murk = mist.lost(); app.crowd.murk = murk; app.machines.murk = murk
func _glance(dt: float) -> void:
	if mist == null: return
	if at == At.OVER: _clear_up(); return
	mist_t += dt; if mist_t < GLANCE: RenderingServer.global_shader_parameter_set("mist_on", Vector2(1.0, mist_t / GLANCE)); return
	mist_t = 0.0; var old := mist.met.size(); mist.look(); sheets.reverse(); sheets[1].update(_sheet()); _lay_mist(0.0); _hide()
	if mist.met.size() > old: for h: Dictionary in r.halls: if h.built >= 1.0 and not r.ally(h.own, 0) and mist.sees(Vector2(h.x, h.d)): land.tread(Vector2(h.x, h.d), float(r.C.buildings[h.k].half) + 1.8, 0.85)
func _clear_up() -> void: mist = null; land.mist = null; murk = {}; app.crowd.murk = {}; app.machines.murk = {}; RenderingServer.global_shader_parameter_set("mist_on", Vector2.ZERO)
func seen_hall(h: Dictionary) -> bool: return mist == null or mist.knows(h)
func sees(p: Vector2) -> bool: return mist == null or mist.sees(p)
func _result() -> void: app.menus.free_result(r)
func _told(won: bool) -> void: app.save.body.erase("free"); app.free_won(r, won) ## what is remembered when it is over
func _exit_tree() -> void:
	app.fx.hearths = [] # the other modes have their own fires
	_clear_up()
	Land.now = null; RenderingServer.global_shader_parameter_set("land_on", 0.0)
	app.sfx.still(); _reach(AABB()); app.crowd.far_from = 7.0; app.crowd.lift(0.0); app.crowd.mixed = false; app.crowd.an.cheer = false; app.cam.h_offset = 0.0; app.cam.v_offset = 0.0; if is_instance_valid(hud): hud.queue_free()
func _reach(b: AABB) -> void: ## what is drawn in one piece must not be left out because its box lies elsewhere
	for o: Node in [app.crowd, app.fx, app.litter]: for g: GeometryInstance3D in o.find_children("*", "GeometryInstance3D", true, false): g.custom_aabb = b
func _vs() -> Vector2: return get_viewport().get_visible_rect().size
# ---------------------------------------------------------------- the eye
func _look() -> void:
	var cam: Camera3D = app.cam; var a := deg_to_rad(PITCH); var m: CampMap = r.map; focus = Vector2(clampf(focus.x, -m.half + 2.0, m.half - 2.0), clampf(focus.y, 1.0, m.deep - 2.0)); var far_ := tall * sin(a) / (2.0 * tan(deg_to_rad(FOV * 0.5))); var low: float = hud.shade() if hud else 0.0
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.frustum_offset = Vector2.ZERO; cam.fov = FOV; cam.rotation = Vector3(-a, 0, 0); cam.position = Vector3(focus.x, Land.up(focus.x, -focus.y), -focus.y) + Vector3(0, sin(a), cos(a)) * far_ + Vector3(0, 0, low * tall * 0.5); cam.near = far_ * 0.35; cam.far = far_ * 2.2 + 20.0
	app.sfx.ear = Vector3(focus.x, focus.y, tall); land.air.fog_depth_begin = far_ * 1.02; land.air.fog_depth_end = far_ * 1.55
	land.sun.directional_shadow_max_distance = far_ + tall * 0.8; app.crowd.far_from = -99.0 if tall > 27.0 else 999.0
func spot(p: Vector2, h := 0.0) -> Vector2: return app.cam.unproject_position(Vector3(p.x, h + Land.up(p.x, -p.y), -p.y))
func ground(p: Vector2) -> Vector2: return app.ground(p)
func zoom(k: float, about: Vector2) -> void:
	var was := ground(about); var vs := _vs(); tall = clampf(tall * k, 10.0, minf(36.0 if vs.y > vs.x else 32.0, r.map.deep * 0.9)); _look(); focus += was - ground(about); to_ = Vector2.INF; _look()
func go(p: Vector2) -> void: to_ = p
# ---------------------------------------------------------------- the clock
var hides := Platform.hides(); var ages := PackedFloat32Array(); var span := 0.0
func _process(dt: float) -> void:
	var hd := Platform.hides(); if (dt > 1.0 or hd != hides) and at == At.PLAY: pause()
	hides = hd; _pace(dt); dt = minf(dt, 0.1); var run := at != At.PAUSE; var n := 0; var rate := float(speed) * (0.35 if at == At.OVER and over < 1.2 else 1.0)
	if run:
		acc += dt * rate; while acc >= Sim.DT and n < 4 * speed: acc -= Sim.DT; n += 1; _step()
		if n >= 4 * speed: acc = 0.0
	if to_ != Vector2.INF: focus = focus.lerp(to_, minf(1.0, dt * 9.0)); if focus.distance_to(to_) < 0.05: to_ = Vector2.INF
	_hold(dt); _look(); var a := acc / Sim.DT if run else 1.0; var v := dt * rate if run else 0.0
	app.crowd.refresh(r, a, v); app.fx.refresh(r, a, v); app.litter.refresh(r, v); app.machines.refresh(r, a, v); land.hearth.refresh(dt, focus, tall, sees); app.fx.hearths = land.hearth.lit; app.fx.shine(app.crowd.mats + land.lit_by(), app.lamps_for(get_viewport().scaling_3d_scale)); _rings(a); land.haul(); _glance(dt * float(run))
	beat -= dt; if beat <= 0.0: beat = 0.15; land.show_halls(); _noise(); _alive(0.15 * float(run))
	jolt = maxf(0.0, jolt - dt * 3.2); var j := jolt * jolt * 0.06 if app.opt.shake else 0.0; var t := Time.get_ticks_msec() * 0.001; app.cam.h_offset = j * sin(t * 61.0); app.cam.v_offset = j * sin(t * 73.0)
	if at == At.PLAY: snap += dt; if snap > 15.0: keep()
	if at == At.OVER: over += dt; if over > 3.2 and over - dt <= 3.2: hud.visible = false; _result()
func _pace(dt: float) -> void:
	if at != At.PLAY: ages.clear(); span = 0.0; return
	ages.append(dt * 1000.0); span += dt; if span < 1.0: return
	ages.sort(); var mid := ages[ages.size() / 2]; app._adapt(1000.0 / maxf(1.0, mid) if ages.size() > 5 else 60.0, absf(mid - 33.3) < 0.9 and ages[int(ages.size() * 0.95)] < 37.0); ages.clear(); span = 0.0
func _step() -> void:
	r.step(); var near_ := tall * 1.1
	for e: Array in r.events:
		if e.size() > 2 and (e[1] is float or e[1] is int) and (e[2] is float or e[2] is int) and Vector2(e[1], e[2]).distance_to(focus) > near_ and e[0] in [Sim.Ev.HIT, Sim.Ev.SHOT, Sim.Ev.DEATH, Sim.Ev.STEEL]: continue
		if mist and e[0] in [Sim.Ev.HIT, Sim.Ev.SHOT, Sim.Ev.DEATH, Sim.Ev.STEEL] and not mist.sees(Vector2(e[1], e[2])): continue
		app.fx.event(e); app.litter.event(e); app.machines.event(e); if e[0] != Sim.Ev.DROP: app.sfx.event(e)
	r.events.clear()
	for e: Dictionary in r.notes: _note(e)
	r.notes.clear(); sel = sel.filter(func(id: int) -> bool: return not r.squads[id].dead); if not pick.is_empty() and not r.halls.has(pick): pick = {}
var alarm := -99.0
func _note(e: Dictionary) -> void:
	var mine: bool = int(e.own) == 0
	if e.get("k", "") == "wall" or e.get("k", "") == "gate" and e.type == "built": return
	if not mine and mist and e.has("x") and not mist.sees(Vector2(e.x, e.d)) and int(e.get("by", -1)) != 0 and int(e.get("on", -1)) != 0: return # nobody of ours was there to see it
	match e.type:
		"post":
			land.show_halls(); app.fx.billow(Vector3(e.x, 0.3, -float(e.d)), 8, 1.4, 1.2, Color(0.6, 0.54, 0.44, 0.5), 0.8)
			if mine: hud.say(Tx.t("fc_post_" + String(e.k)), 2.8); hud.ping(Vector2(e.x, e.d)); app.sfx.play("merge"); Platform.vibrate(20)
			elif not r.ally(e.own, 0): hud.say(Tx.t("fc_post_foe", Tx.t("fc_pn_" + String(e.k))), 2.2, true)
		"reign":
			var we := r.ally(e.own, 0); hud.say(Tx.t("fc_reign_us") if we else Tx.t("fc_reign_foe", hud.who(e.own)), 5.0, not we); app.sfx.play("horn", -2.0, 1.0 if we else 0.8); Platform.vibrate(40)
		"reign_off": hud.say(Tx.t("fc_reign_off"), 2.6, r.ally(e.own, 0)); app.sfx.play("horn", -6.0, 0.9)
		"post_lost": land.show_halls(); if mine: hud.say(Tx.t("fc_post_lost", Tx.t("fc_pn_" + String(e.k))), 2.6, true); hud.ping(Vector2(e.x, e.d)); app.sfx.play("horn", -5.0, 0.8)
		"lurk": if mine: hud.say(Tx.t("fc_lurk"), 2.2); app.sfx.play("place")
		"trade": if mine: _sign(Vector2(e.x, e.d)); app.sfx.play("pick", -8.0)
		"robbed":
			if mine: hud.say(Tx.t("fc_robbed"), 2.4, true); hud.ping(Vector2(e.x, e.d)); app.sfx.play("horn", -5.0, 0.8)
			elif int(e.by) == 0: hud.say(Tx.t("fc_plunder", int(e.gold)), 2.4); app.sfx.play("merge")
			app.fx.chips(Vector3(e.x, 0.5, -e.d), 12, 1.0)
		"kindle": app.sfx.play("fire", -4.0); if mine: hud.say(Tx.t("fc_kindled"), 2.0)
		"ambush": if mine or int(e.on) == 0: hud.say(Tx.t("fc_sprung" if mine else "r_amb_foe"), 2.4, not mine); app.sfx.play("horn", -4.0, 1.15); app.fx.chips(Vector3(e.x, 0.4, -e.d), 10, 1.0)
		"built":
			land.tread(Vector2(e.x, e.d), float(r.C.buildings[e.k].half) + 1.8, 0.85); if mine: hud.say(Tx.t("fc_built", called(e)), 2.0); app.sfx.play("merge")
		"pride": land.tread(Vector2(e.x, e.d), 3.0, 0.85); app.fx.billow(Vector3(e.x, 0.2, -float(e.d)), 10, 1.8, 1.4, Color(0.55, 0.49, 0.41, 0.6), 0.8); if mine: hud.say(Tx.t("fc_pride", Tx.t("fm_" + String(e.mark))), 3.4); hud.ping(Vector2(e.x, e.d))
		"ready":
			if mine: app.sfx.play("card", -4.0)
			if mine and e.u == "hands": _first_work(int(e.id))
		"learnt": if mine: hud.say(Tx.t("fc_learnt", Tx.t("ft_" + e.k)), 2.6); app.sfx.play("merge")
		"age": hud.say(Tx.t("fc_age_us" if mine else "fc_age_foe", Tx.t("fc_age%d" % int(e.age))), 3.0, not mine); app.sfx.play("horn", -3.0 if mine else -9.0)
		"fell":
			app.fx.breach(Vector3(e.x, 0.4, -float(e.d))); app.fx.billow(Vector3(e.x, 0.2, -float(e.d)), 12, 2.2, 1.6, Color(0.55, 0.49, 0.41, 0.7), 0.8); jolt = 1.0 if Vector2(e.x, e.d).distance_to(focus) < tall else 0.2; app.sfx.play("breach", 0.0 if jolt > 0.5 else -14.0)
			hud.say(Tx.t("fc_lost" if mine else "fc_took", called(e)), 2.6, mine)
		"out": if r.out == Camp.Out.RUN and not mine: hud.say(Tx.t("fc_out", hud.who(e.own)), 3.5)
func _end() -> void:
	at = At.OVER; over = 0.0; drop(); var won := r.out == Camp.Out.WIN; _told(won); app.sfx.song(""); app.sfx.play("win" if won else "lose"); app.sfx.play("cheer" if won else "fall"); app.crowd.an.cheer = won
var calm := 99.0 ## how long the field on the screen has been quiet; the war drums do not stop at every pause
func _noise() -> void:
	if r.out != Camp.Out.RUN and at == At.PLAY: _end()
	var men := 0; var walk := 0.0
	if at == At.PLAY: for i in r.n: if r.alive[i] and not murk.has(r.squad[i]) and Vector2(r.x[i], r.d[i]).distance_to(focus) < tall: men += int(r.st[i] in [Sim.St.ATTACK, Sim.St.HIT, Sim.St.BLOCK] and r.kind[i] != Sim.Kind.PEASANT); walk += 0.02 * int(r.st[i] == Sim.St.MOVE)
	if at == At.PLAY: calm = 0.0 if men >= 10 else calm + 0.15; app.sfx.song("war" if calm < 12.0 else "field")
	var ride := 0; var poles := 0
	if at == At.PLAY:
		for i in r.n: ride += int(r.alive[i] and not murk.has(r.squad[i]) and r.kind[i] in [Sim.Kind.LANCER, Sim.Kind.GENERAL] and r.st[i] == Sim.St.MOVE and Vector2(r.x[i], r.d[i]).distance_to(focus) < tall)
		for h: Dictionary in r.halls: poles += int(Vector2(h.x, h.d).distance_to(focus) < tall * 0.7)
	app.sfx.layer("hooves", clampf(ride / 14.0, 0.0, 1.0), 0.15); app.sfx.layer("drums", clampf((men - 14) / 40.0, 0.0, 1.0), 0.15); app.sfx.layer("flags", 0.8 * float(poles > 0) * (1.0 - Sfx.heat(men)), 0.15)
	app.sfx.rumble(Sfx.heat(men), 0.15); app.sfx.tramp(minf(1.0, sqrt(walk)), 0.15)
var gust := 1.0 ## a wind makes the fire taller
func _alive(v: float) -> void: ## smoke where it burns, chips where they build and fell, and a cry when our own are struck
	if v <= 0.0: return
	for k: int in r.fires: # the grass alight
		var g := r.map.spot(Vector2i(k % r.map.size, k / r.map.size)); var t: float = r.fires[k]; if t > 2.4: land.char_(k)
		if g.distance_to(focus) > tall * 1.2 or not sees(g): continue
		var o2 := Vector3(g.x + randf_range(-0.5, 0.5), 0.0, -g.y + randf_range(-0.5, 0.5)); if randf() < 0.55: app.fx.stand(o2, 0.55, 0.7 * gust, 1.3 * gust * (1.0 if t < 3.0 else 0.6), Color(1, 0.62, 0.28, 1), Fx.FLAME, 1.0)
		if randf() < 0.10: app.fx.billow(o2 + Vector3(0, 0.8, 0), 1, 0.3, 1.5, Color(0.10, 0.09, 0.08, 0.5), 1.6)
	for o3: Dictionary in r.posts: if o3.k == "fire" and land.post_own(o3) >= 0 and Vector2(o3.x, o3.d).distance_to(focus) < tall and randf() < 0.6: app.fx.stand(Vector3(o3.x + randf_range(-0.12, 0.12), 1.36, -float(o3.d) + 0.1), 0.55, 0.9, 1.2, Color(1, 0.62, 0.28, 1), Fx.FLAME, 1.0) # lit while somebody holds it
	for k: int in r.ash: if land.blades.has(k): land.char_(k)
	for h: Dictionary in r.halls:
		var p := Vector2(h.x, h.d); var o := Vector3(h.x, 0.0, -float(h.d)); var half := float(r.C.buildings[h.k].half); if h.own == 0 and h.has("hit") and r.tick - int(h.hit) < 20 and r.clock() - alarm > 14.0: alarm = r.clock(); hud.say(Tx.t("fc_attacked"), 2.4, true); app.sfx.play("horn", -5.0, 0.8); hud.ping(p)
		if p.distance_to(focus) > tall or not r.ally(h.own, 0) and not sees(p): continue
		if h.built < 1.0:
			if randf() < 0.5: app.fx.chips(o + Vector3(randf_range(-half, half), land.tall(h) * float(h.built), randf_range(-half, half)), 2, 0.7)
		elif h.get("fire", 0.0) > 0.0:
			for k in 2: app.fx.stand(o + Vector3(randf_range(-half, half) * 0.8, land.tall(h) * randf_range(0.1, 0.75), randf_range(0.0, half)), 0.5, 0.6, 1.0, Color(1, 0.62, 0.28, 1), Fx.FLAME, 1.0)
			if randf() < 0.5: app.fx.billow(o + Vector3(0, land.tall(h), 0), 1, 0.3, 1.6, Color(0.10, 0.09, 0.08, 0.6), 1.5)
		elif h.hp < h.full * 0.6:
			var hurt_ := 1.0 - float(h.hp) / float(h.full); var w := o + Vector3(randf_range(-half, half) * 0.6, land.tall(h) * randf_range(0.35, 0.7), randf_range(-half, half) * 0.5); if randf() < hurt_: app.fx.billow(w, 1, 0.2, 1.1 + hurt_, Color(0.10, 0.09, 0.08, 0.6), 1.5)
			if h.hp < h.full * 0.4 and randf() < 0.8: app.fx.stand(w, 0.5, 0.7, 1.0, Color(1, 0.62, 0.28, 1), Fx.FLAME, 1.0)
	for id in r.squads.size():
		var q: Dictionary = r.squads[id]; if q.dead or q.u != "hands" or q.node < 0 or murk.has(id) or randf() > 0.3: continue
		var c: Vector2 = r.centre(q); if c.distance_to(focus) > tall: continue
		for i: int in q.m: if r.alive[i] and r.st[i] == Sim.St.ATTACK and randf() < 0.4: app.fx.chips(Vector3(r.x[i] + sin(r.yaw[i]) * 0.4, 0.25, -r.d[i] + cos(r.yaw[i]) * 0.4), 1, 0.5)
func lain(s: float, x: float, d: float) -> Transform3D: ## a ring on the ground, leaning as the ground leans
	var b := Basis.IDENTITY; if Land.now: var n := Vector3(Land.up(x - 0.3, -d) - Land.up(x + 0.3, -d), 0.6, Land.up(x, -d - 0.3) - Land.up(x, -d + 0.3)).normalized(); b = Basis(Quaternion(Vector3.UP, n))
	return Transform3D(b * Basis.from_scale(Vector3(s, 1, s)), Vector3(x, 0.03 + 0.03 * float(Land.now != null) + Land.up(x, -d), -d))
func _rings(a: float) -> void:
	var m := land.ring; var n := 0
	for id: int in sel: for i: int in r.squads[id].m: if r.alive[i] and n < 500: var s := 0.62 if r.kind[i] != Sim.Kind.LANCER else 1.0; m.set_instance_transform(n, lain(s, lerpf(r.px[i], r.x[i], a), lerpf(r.pd[i], r.d[i], a))); m.set_instance_color(n, Color(0.55, 0.85, 1.0, 0.95)); n += 1
	if not pick.is_empty():
		var s := float(r.C.buildings[pick.k].half) * 3.1; m.set_instance_transform(n, lain(s, pick.x, pick.d)); m.set_instance_color(n, Color(1.0, 0.82, 0.42, 0.9)); n += 1
		if not pick.k in ["house", "store", "tower", "college", "wall", "gate", "pride"]: m.set_instance_transform(n, lain(0.9, pick.rally.x, pick.rally.y)); m.set_instance_color(n, Color(1.0, 0.82, 0.42, 0.9)); n += 1
	for o: Dictionary in r.posts:
		if n > 500 or Vector2(o.x, o.d).distance_to(focus) > tall * 1.3: continue
		var w := land.post_own(o); m.set_instance_transform(n, lain(float(r.C.posts.r) * 1.9, o.x, o.d)); m.set_instance_color(n, Color(Color(CampHud.Ink[w]) if w >= 0 else Color(0.85, 0.82, 0.74), 0.55)); n += 1
	for g: Array in signs: # where the order was given
		g[1] -= 1.0 / 60.0; if g[1] > 0.0 and n < 511: var s: float = 0.5 + 1.1 * g[1] / 0.6; m.set_instance_transform(n, lain(s, g[0].x, g[0].y)); m.set_instance_color(n, g[2]); n += 1
	signs = signs.filter(func(g: Array) -> bool: return g[1] > 0.0); m.visible_instance_count = n
var signs: Array = []
func _sign(p: Vector2, bad := false) -> void: signs.append([p, 0.6, Color(1.0, 0.35, 0.2) if bad else Color(0.5, 1.0, 0.6)])
func called(h: Dictionary) -> String: return Tx.t("fm_" + String(h.mark)) if h.get("mark", "") != "" else Tx.t("fb_" + name_of(h.k, h.own)) ## a building by its name
func name_of(k: String, p: int) -> String: return k + "_" + String(r.players[p].faction) if k == "castle" or k == "keep" else "tent" if k == "house" and r.tented else k
# ---------------------------------------------------------------- orders
func workers(what: int) -> int: return r.squads_of(0, false).filter(func(id: int) -> bool: var k: int = r.squads[id].node; return k >= 0 and int(r.map.nodes[k].what) == what).size()
func _first_work(id: int) -> void: ## new villagers go where the hall sends them, or where hands are fewest
	var c: Vector2 = r.centre(r.squads[id]); var w := 0; var bv := 99.0; for k in 3: var v: float = workers(k) / float([0.45, 0.32, 0.23][k]); if v < bv: bv = v; w = k
	for h: Dictionary in r.halls_of(0, "keep"): if h.has("work") and h.rally.distance_to(c) < 4.0 and float(r.map.nodes[h.work].left) > 0.0: r.gather(id, h.work); return
	r.gather(id, r.near_node(0, w, c))
func assign(what: int) -> void: ## a touch on the store: those who are chosen, or an idle squad, or one of the fullest trade goes to fetch more of it
	var l := sel.filter(func(id: int) -> bool: return r.squads[id].u == "hands"); if l.is_empty(): l = idle().slice(0, 1)
	if l.is_empty():
		var most := -1; for k in 3: if k != what and (most < 0 or workers(k) > workers(most)): most = k
		l = r.squads_of(0, false).filter(func(id: int) -> bool: var k: int = r.squads[id].node; return k >= 0 and int(r.map.nodes[k].what) == most).slice(0, 1)
	if l.is_empty(): app.sfx.play("deny"); return
	for id: int in l: var nd := r.near_node(0, what, r.centre(r.squads[id])); if nd >= 0: r.gather(id, nd); _sign(Vector2(r.map.nodes[nd].x, r.map.nodes[nd].d))
	app.sfx.play("place"); hud.say(Tx.t("fc_sent", [l.size(), Tx.t("fc_gather%d" % what)]), 1.8)
func drop() -> void: hud.drilling = false; sel = []; pick = {}; lay("")
var moving := {} ## the building that is to be struck and put up again elsewhere
func lay(k: String) -> void:
	laying = k; if k == "": moving = {}; land.plan("", Vector2.ZERO, false); land.plan_line([], false); lay_at = Vector2.INF; return
	if k == "wall": # before the home, across the way out
		var o: Vector2 = r.map.starts[0]; var u := (r.map.mid - o).normalized(); var m := o + u * 8.0; var v := (Vector2(1, 0) if absf(u.y) > absf(u.x) else Vector2(0, 1)) * 5.0; go(m); _draw_wall(m - v, m + v); return
	var c: Vector2 = r.centre(r.squads[sel[0]]) if not sel.is_empty() else focus; var best: Vector2 = Vector2.INF # beside the builders, toward the middle of what is seen
	for q in range(3, 40): var p: Vector2 = (c + Vector2.from_angle(q * 2.4) * (1.5 + q * 0.28)).round(); if r.can_place(0, k, p): best = p; break
	lay_at = best if best != Vector2.INF else c.round(); if lay_at.distance_to(focus) > tall * 0.3: go(lay_at)
	land.plan(k, lay_at, r.can_place(0, k, lay_at))
var wall_from := Vector2.ZERO; var run: Array = []
func _draw_wall(a: Vector2, b: Vector2) -> void: wall_from = a; lay_at = b; run = r.line_of(0, a, b); land.plan("", Vector2.ZERO, false); land.plan_line(run, not run.is_empty() and r.can_pay(0, r.line_price(0, run)))
func lay_ok() -> bool: return r.can_place(0, laying, lay_at) if laying != "wall" else not run.is_empty() and r.can_pay(0, r.line_price(0, run))
func lay_here() -> void:
	if laying == "" or lay_at == Vector2.INF: return
	if laying == "wall":
		if r.build_line(0, run, sel if not sel.is_empty() else idle() if not idle().is_empty() else r.squads_of(0, false).slice(0, 1)): app.sfx.play("place"); Platform.vibrate(20); _sign((wall_from + lay_at) * 0.5); lay("")
		else: app.sfx.play("deny"); hud.say(Tx.t("fc_no_place" if run.is_empty() else "fc_no_stock"), 1.8, true)
		return
	if not moving.is_empty():
		var h := moving; if r.pack(0, h, lay_at): app.sfx.play("place"); Platform.vibrate(20); _sign(lay_at); hud.say(Tx.t("fc_struck"), 2.4); pick = {}; lay("")
		elif not r.may_pack(0, h): lay("")
		else: app.sfx.play("deny"); hud.say(Tx.t("fc_no_place"), 1.8, true)
		return
	if sel.is_empty(): sel = idle() if not idle().is_empty() else r.squads_of(0, false).slice(0, 1)
	if r.build(0, laying, lay_at, sel):
		app.sfx.play("place"); Platform.vibrate(20); land.tread(lay_at, float(r.C.buildings[laying].half) + 1.2, 0.7); _sign(lay_at); lay("")
	else: app.sfx.play("deny"); hud.say(Tx.t("fc_no_stock" if not r.can_pay(0, r.price(0, r.C.buildings[laying].cost, laying)) else "fc_no_place"), 1.8, true)
func idle() -> Array: return r.squads_of(0, false).filter(func(id: int) -> bool: return r.squads[id].node < 0 and not r.squads[id].has("hall"))
func choose(l: Array) -> void: pick = {}; lay(""); sel = l; if not l.is_empty(): app.sfx.play("pick")
func _mine(_id: int) -> bool: return true ## whether a squad of our side takes our orders
func near_squad(p: Vector2, side: int, reach: float) -> int: ## the squad under the finger, measured on the screen; side 0 = ours, 1 = theirs
	var best := -1; var bv := reach
	for i in r.n:
		if not r.alive[i] or murk.has(r.squad[i]) or side == 0 and r.squads[r.squad[i]].u == "cart" or r.veil[i] and side == 1 or (r.own[i] == 0) != (side == 0) or side == 1 and r.ally(r.own[i], 0) or side == 0 and not _mine(r.squad[i]): continue
		var v := spot(Vector2(r.x[i], r.d[i]), 0.4).distance_to(p) * (1.25 if r.kind[i] == Sim.Kind.PEASANT else 1.0); if v < bv: bv = v; best = r.squad[i]
	return best
func hall_at(g: Vector2, p: Vector2) -> Dictionary:
	for h: Dictionary in r.halls: if seen_hall(h) and maxf(absf(h.x - g.x), absf(h.d - g.y)) < float(r.C.buildings[h.k].half) + 0.2: return h
	for h: Dictionary in r.halls: if seen_hall(h) and not h.k in Camp.WALLS and spot(Vector2(h.x, h.d), land.tall(h) * 0.5).distance_to(p) < 70.0 * hud.k: return h
	return {}
func order(g: Vector2, p: Vector2) -> void: ## those who are chosen are sent: what it means depends on what is there
	var foe := near_squad(p, 1, 60.0 * hud.k); var h := hall_at(g, p); var hands := sel.filter(func(id: int) -> bool: return r.squads[id].u == "hands"); var men := sel.filter(func(id: int) -> bool: return r.squads[id].u != "hands")
	if not h.is_empty() and not r.ally(h.own, 0):
		for id: int in sel: r.storm(id, h)
		if h.k in ["keep", "castle", "tower"] and sel.all(func(id: int) -> bool: return r.squads[id].u in ["bow", "repeater"]): hud.say(Tx.t("fc_h_bows"), 3.0, true)
	if not h.is_empty() and not r.ally(h.own, 0): _sign(Vector2(h.x, h.d), true); app.sfx.play("horn", -6.0); Platform.vibrate(20); return
	if foe >= 0: g = r.centre(r.squads[foe]); _sign(g, true)
	else: _sign(g)
	if not hands.is_empty() and foe < 0:
		for k in r.map.nodes.size():
			var z: Dictionary = r.map.nodes[k]; if z.left > 0.0 and Vector2(z.x, z.d).distance_to(g) < 1.5: for id: int in hands: r.gather(id, k)
			if z.left > 0.0 and Vector2(z.x, z.d).distance_to(g) < 1.5: hands = []; app.sfx.play("place"); hud.say(Tx.t("fc_gather%d" % int(z.what)), 1.4); break
		if not hands.is_empty() and not h.is_empty() and h.own == 0 and (h.built < 1.0 or h.hp < h.full): for id: int in hands: r.help(id, h)
		if not hands.is_empty() and not h.is_empty() and h.own == 0 and (h.built < 1.0 or h.hp < h.full): hands = []; app.sfx.play("place")
	var l: Array = men + hands; if l.is_empty(): return
	app.sfx.play("place"); Platform.vibrate(15); var c := Vector2.ZERO; for id: int in l: c += r.centre(r.squads[id]) / l.size()
	var way := (g - c).normalized() if g.distance_to(c) > 0.5 else Vector2(0, 1); var wide := ceili(sqrt(l.size() * 1.8)); l.sort_custom(func(a: int, b: int) -> bool: return RANK.find(r.squads[a].u) < RANK.find(r.squads[b].u)) # those who hold go in front
	for k in l.size(): var row := k / wide; var n_ := mini(wide, l.size() - row * wide); var to: Vector2 = g + way.orthogonal() * ((k % wide) - (n_ - 1) * 0.5) * 1.5 - way * row * 1.5; r.order(l[k], r.map.near_open(to) if r.map.inside(to, 0.6) else g)
const RANK := ["ironwall", "shield", "spear", "wolfrider", "horse", "oiler", "repeater", "bow", "engine", "hands"]
func tap(p: Vector2) -> void:
	var g := ground(p); if laying == "wall": var d2 := (lay_at - wall_from) * 0.5; _draw_wall(g - d2, g + d2); app.sfx.play("tap"); return
	if laying != "": lay_at = g.round(); land.plan(laying, lay_at, r.can_place(0, laying, lay_at)); app.sfx.play("tap"); return
	var q := near_squad(p, 0, 62.0 * hud.k); var now := Time.get_ticks_msec(); var twice: bool = now - tapped < 380 and p.distance_to(tap_at) < 70.0 * hud.k; tapped = now; tap_at = p
	if q >= 0 and twice: # touched twice: all of the same arm that are in sight
		choose(r.squads_of(0, r.squads[q].u != "hands").filter(func(id: int) -> bool: return r.squads[id].u == r.squads[q].u and Rect2(Vector2.ZERO, _vs()).has_point(spot(r.centre(r.squads[id]))))); return
	var home_ := hall_at(g, p) if q < 0 else {}; if not sel.is_empty() and not home_.is_empty() and home_.own == 0 and home_.built >= 1.0 and home_.hp >= home_.full and not (home_.k == "wall" and sel.any(func(id: int) -> bool: return r.squads[id].kind == Sim.Kind.ARCHER)): sel = []; pick = home_; app.sfx.play("tap"); return
	if not home_.is_empty() and home_.k == "wall" or not sel.is_empty() and not h_wall(g).is_empty():
		var top := h_wall(g); var up := sel.filter(func(id: int) -> bool: return not top.is_empty() and r.man(id, top))
		if not up.is_empty(): _sign(Vector2(top.x, top.d)); app.sfx.play("place"); Platform.vibrate(15); hud.say(Tx.t("fc_manned"), 2.2); return
	if not sel.is_empty() and not (q >= 0 and not sel.has(q) and r.squads[q].u != "hands" and r.squads[sel[0]].u == "hands"):
		if q >= 0 and not near_node_(g): choose([q]); return
		order(g, p); return
	if q >= 0: choose([q]); return
	var h := hall_at(g, p); if not h.is_empty() and h.own == 0: sel = []; pick = h; app.sfx.play("tap"); return
	if not pick.is_empty() and h.is_empty() and r.map.inside(g, 0.5) and not pick.k in ["house", "store", "tower", "college", "wall", "gate", "pride"]: 
		pick.rally = r.map.near_open(g); pick.erase("work"); for k in r.map.nodes.size(): if pick.k == "keep" and Vector2(r.map.nodes[k].x, r.map.nodes[k].d).distance_to(g) < 1.6: pick["work"] = k
		_sign(g); app.sfx.play("place"); hud.say(Tx.t("fc_rally"), 1.4); return
	drop()
func h_wall(g: Vector2) -> Dictionary: ## a standing wall of ours under the finger: its top is seen a little higher than its foot
	for up_: float in [0.0, -0.45, -0.8]: for h: Dictionary in r.halls: if h.k == "wall" and h.own == 0 and h.built >= 1.0 and maxf(absf(h.x - g.x), absf(h.d - g.y - up_)) < 0.6: return h
	return {}
func near_node_(g: Vector2) -> bool: return not sel.is_empty() and r.squads[sel[0]].u == "hands" and r.map.nodes.any(func(z: Dictionary) -> bool: return z.left > 0.0 and Vector2(z.x, z.d).distance_to(g) < 1.5)
var tapped := 0; var tap_at := Vector2.ZERO
# ---------------------------------------------------------------- fingers
var down := {}; var began := Vector2.ZERO; var moved := false; var held := 0.0; var box := Rect2(); var boxing := false; var apart := 0.0
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and at == At.PLAY: zoom(0.92 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.087, e.position); return
	if not e is InputEventScreenTouch or not e.pressed: return
	if at == At.OVER and over > 1.0 and over < 3.2: over = 3.19; return
	if at != At.PLAY: return
	down[e.index] = e.position
	if down.size() == 1: began = e.position; moved = false; held = 0.0; boxing = false
	elif down.size() == 2: var l: Array = down.values(); apart = (l[0] as Vector2).distance_to(l[1]); moved = true; boxing = false
func _input(e: InputEvent) -> void: ## a finger that began on the land is ours until it is lifted, wherever it goes
	if at != At.PLAY: down.clear(); boxing = false; return
	if e is InputEventScreenDrag and down.has(e.index):
		var was: Vector2 = down[e.index]; down[e.index] = e.position
		if down.size() == 2:
			var l: Array = down.values(); var now: float = (l[0] as Vector2).distance_to(l[1]); var mid: Vector2 = (l[0] + l[1]) * 0.5; focus += (ground(was) - ground(e.position)) * 0.5; _look(); if apart > 10.0 and now > 10.0: zoom(apart / now, mid)
			apart = now; to_ = Vector2.INF
		elif boxing: box = Rect2(began, Vector2.ZERO).expand(e.position)
		elif laying == "wall" and (moved or e.position.distance_to(began) > 16.0 * hud.k): moved = true; _draw_wall(ground(began), ground(e.position))
		elif laying != "" and (moved or e.position.distance_to(began) > 16.0 * hud.k): moved = true; lay_at = ground(e.position).round(); land.plan(laying, lay_at, r.can_place(0, laying, lay_at))
		elif moved or e.position.distance_to(began) > 18.0 * hud.k: moved = true; focus += ground(was) - ground(e.position); to_ = Vector2.INF; _look()
	elif e is InputEventScreenTouch and not e.pressed and down.has(e.index):
		down.erase(e.index); if not down.is_empty(): return
		if boxing: boxing = false; _take(box)
		elif not moved: tap(e.position)
func _hold(dt: float) -> void: ## held still for a moment: from here on the finger draws a frame round those who are meant
	if down.size() != 1 or moved or boxing or laying != "": return
	held += dt; if held > 0.32: boxing = true; box = Rect2(began, Vector2.ZERO); Platform.vibrate(25); app.sfx.play("pick")
func _take(b: Rect2) -> void:
	if b.size.length() < 30.0 * hud.k: return
	var men := []; var hands := []
	for id in r.squads.size(): var q: Dictionary = r.squads[id]; if q.own == 0 and not q.dead and q.u != "cart" and q.m.any(func(i: int) -> bool: return b.has_point(spot(Vector2(r.x[i], r.d[i]), 0.4))): (hands if q.u == "hands" else men).append(id)
	choose(men if not men.is_empty() else hands)
# ---------------------------------------------------------------- pause and keeping
func remember() -> void: if mist: r.setup["known"] = mist.pack(); r.setup["met"] = mist.met.keys()
func keep() -> void: snap = 0.0; remember(); if r.out == Camp.Out.RUN and not app.arg.has("tour"): app.save.body.free = r.freeze(); app._store()
func pause() -> void: if at == At.PLAY: down.clear(); boxing = false; lay(""); at = At.PAUSE; keep(); app.menus.free_paused()
func resume() -> void: app.menus.close(); at = At.PLAY
func faster() -> void: speed = speed % 3 + 1; app.opt.speed = speed; app.save.body.settings = app.opt.duplicate(); app._store(); app.sfx.play("tap")
