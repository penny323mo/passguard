class_name Arena extends Node3D
## One war of the strategy mode on the screen: it steps a Realm, shows it with the game's own crowd and effects, and turns one finger into orders.
enum At { PLAY, PAUSE, OVER }
var app: Node; var r: Realm; var hud: RealmHud; var at := At.PLAY; var acc := 0.0; var speed := 1; var over := 0.0; var beat := 0.0; var snap := 0.0; var jolt := 0.0
var held := -1; var horn := false; var skill := ""; var warns: Array[MeshInstance3D] = []; var finger := Vector2.ZERO; var grab := Vector2.ZERO; var rings: Array[MeshInstance3D] = []; var poles: Array[Node3D] = []; var spot: MeshInstance3D; var cloth := {}; var index := -1
func _init(a: Node, realm: Realm) -> void: app = a; r = realm
func _ready() -> void:
	app.get_viewport().disable_3d = false; Land.now = r.lie; app._scene(r.land); app.env.lie_down(r.lie); app.fx.bend(r.lie != null); app.litter.bend(r.lie != null); app._sides(false); sky_of = _sky() if _sky() != "" else BattleEnv.SKIES.get(Realm.record(r.land, r.brain.who), "day"); fall = float(Wars.war(r.R, r.war).get("fall", 0.0)) if r.war != "" and r.lie and r.proven() else 0.0; sky_of = "night" if fall > 0.0 and r.clock() >= fall + FALLS else sky_of; sky_k = float(r.air != ""); sky_to = AIRS.get(r.air, ""); _turn_sky(); app.crowd.mixed = true; app.crowd.far_from = 99.0; app.crowd.an.cheer = false; app.env.grid.visible = false
	var fx: Fx = app.fx; fx.P.clear(); fx.segs.clear(); fx.falls.clear(); fx.spikes.clear(); fx.shards.clear(); fx.lamps.clear(); app.litter.clear(); app.litter.ground(app.env.noise); app.litter.attack = false; app.machines.clear(); app.env.place(app.cam, _vs()); app.scrim.visible = true; app.scrim.offset_top = -330; app.sfx.muted = false; app.sfx.song("battle")
	hud = _hud(); app.layer.add_child(hud); hud.streak.calm = app.opt.flash; hud.streak.rank.connect(app.cheer_on); app.layer.move_child(hud, 1); hud.resized.connect(_frame); _frame.call_deferred(); get_viewport().size_changed.connect(_frame)
	for z: Dictionary in r.sites: var m: MeshInstance3D = app.machines.mark(4, Color.WHITE); m.reparent(self); m.position = Vector3(z.x, 0.03, -z.d); m.scale = Vector3(1.28, 1, 1.28); rings.append(m); poles.append(_pole(z))
	_reeds(); _hour(); if not r is Tale: for z: Dictionary in r.nodes: if r.lie or z.what == Realm.Res.GOLD: _source(z)
	for q in 2: for m: String in r.side[q].marks: _raise(q, m, true)
	spot = app.machines.mark(3, Color.WHITE); spot.reparent(self); spot.visible = false; speed = clampi(int(app.opt.speed), 1, 3); hud.taught = 9 if app.save.body.get("realm_seen", false) or r.clock() > 1.0 else 0; if hud.taught > 0: hud.say(Tx.t("r_start"), 4.0); app.sfx.play("start")
	if r.told() and not r is Tale and r.clock() < 1.0 and hud.taught > 0: hud.say(Wars.aim(r.goal), 4.5)
	elif r.creed[1] != "" and r.clock() < 1.0 and hud.taught > 0: hud.say(Tx.t("c_foe", Tx.t("c_" + r.creed[1])), 4.5, true)
## Where two lines first meet there is a shock: dust thrown up along the front, steel, a jolt. While they fight the ground under them smokes.
var fronts: Array = [] # [where, when the last blow fell there]
func _meet(p: Vector2) -> void:
	var now := r.clock(); var o := Vector3(p.x, 0.0, -p.y); fronts = fronts.filter(func(f: Array) -> bool: return now - float(f[1]) < 3.0)
	for f: Array in fronts:
		if p.distance_to(f[0]) < 1.9:
			f[1] = now; f[0] = (f[0] as Vector2).lerp(p, 0.05)
			if randf() < 0.45: app.fx.dust(o, 1, 1.25)
			return
	fronts.append([p, now]); app.fx.billow(o, 7, 1.5, 1.0, Color(0.76, 0.66, 0.50, 0.62), 0.45)
	for k in 4: app.fx.spark(o + Vector3(randf_range(-0.7, 0.7), 0.6, randf_range(-0.2, 0.2)), Vector3(randf_range(-0.6, 0.6), 0.8, 0), 5, Color(1.0, 0.78, 0.42))
	jolt = maxf(jolt, 0.42); app.sfx.play("clang", 1.0, 0.85); app.sfx.play("hit", 0.0, 0.8)
func _charged(e: Dictionary) -> void: ## horses at full gallop go through a line
	var o := Vector3(e.x, 0.0, -float(e.d)); var way := Vector3(sin(e.yaw), 0, cos(e.yaw)); var fx: Fx = app.fx; fx.billow(o, 6, 1.9, 1.15, Color(0.78, 0.67, 0.50, 0.70), 0.6)
	for k in 9: fx.add(o + Vector3(randf_range(-0.3, 0.3), 0.1, randf_range(-0.3, 0.3)), way * randf_range(1.2, 3.4) + Vector3(randf_range(-0.9, 0.9), randf_range(1.6, 3.4), 0), randf_range(0.45, 0.8), randf_range(0.10, 0.19), 0.06, Color(0.36, 0.26, 0.17), 0.0, 0.0, 7.5)
	fx.ring(o, Color(1.0, 0.86, 0.60, 0.8), 1.9, 0.35); jolt = maxf(jolt, 0.6); app.sfx.play("slam", -3.0, 1.15); app.sfx.play("hoof", 0.0)
	if r.clock() - told > 6.0: told = r.clock(); hud.say(Tx.t("r_charge_us" if e.side == 0 else "r_charge_foe"), 1.6, e.side == 1)
func _speared(e: Dictionary) -> void:
	var o := Vector3(e.x, 0.6, -float(e.d)); app.fx.spark(o, Vector3(0, 1.0, 0), 9, Color(1.0, 0.88, 0.62)); app.fx.splinters(o, Vector3(0, 0.6, 0.4), 8); app.sfx.play("clang", 2.0, 0.7)
	if r.clock() - told > 6.0: told = r.clock(); hud.say(Tx.t("r_spears_us" if e.side == 0 else "r_spears_foe"), 1.6, e.side == 1)
var told := -9.0
## An ambush breaks out: the grass is thrown aside, straw and earth fly up under every man, and for as long as their blows fall harder their steps smoke.
var reed: ShaderMaterial; var sway := 9.0; var straw := 0.0
func _spring(id: int) -> void:
	var q: Dictionary = r.squads[id]; var c := r.centre(id); if c == Vector2.ZERO: return
	var fx: Fx = app.fx; var o := Vector3(c.x, 0.0, -c.y); sway = 0.0; reed.set_shader_parameter("burst", Vector4(o.x, o.z, 1.0, 0.0))
	fx.ring(o, Color(0.55, 0.80, 1.0, 0.75) if q.side == 0 else Color(1.0, 0.42, 0.22, 1.0), 3.4, 0.55); fx.billow(o, 11, 2.3, 1.35, Color(0.80, 0.70, 0.52, 0.70), 0.8)
	for i: int in q.m:
		if r.alive[i]: var p := Vector3(r.x[i], 0.0, -r.d[i]); _straws(p, 16, (p - o).normalized() * 1.6 + Vector3(0, 1.0, 0)); fx.dust(p, 3, 1.3)
	jolt = maxf(jolt, 0.55); app.sfx.play("reap", 0.0, 0.8); app.sfx.play("sweep", -3.0, 0.85)
	if q.side == 0: app.sfx.play("cheer", -5.0, 1.15); Platform.vibrate(30)
func _straws(p: Vector3, n: int, v: Vector3) -> void:
	for k in n: var pale := randf_range(0.7, 1.15); app.fx.add(p + Vector3(randf_range(-0.2, 0.2), randf_range(0.15, 0.45), randf_range(-0.2, 0.2)), v + Vector3(randf_range(-0.8, 0.8), randf_range(1.4, 3.2), randf_range(-0.8, 0.8)), randf_range(0.5, 0.95), randf_range(0.12, 0.20), 0.09, Color(0.98 * pale, 0.86 * pale, 0.42 * pale) if not r.land in BattleEnv.WINTERS else Color(0.72 * pale, 0.68 * pale, 0.58 * pale), 0.0, 0.0, 5.5)
func _stir(v: float) -> void: ## men wading through it, seen or not, set a few stalks flying: the only sign an unseen enemy gives
	if v <= 0.0: return
	if sway < 1.4: sway += v; reed.set_shader_parameter("burst", Vector4(reed.get_shader_parameter("burst").x, reed.get_shader_parameter("burst").y, exp(-sway * 3.4) if sway < 1.4 else 0.0, sway))
	straw -= v; var now := straw <= 0.0
	if now: straw = 0.12
	for q: Dictionary in r.squads:
		if q.dead or q.kind == Sim.Kind.PEASANT: continue
		if float(q.get("amb", 0.0)) > 0.0: for i: int in q.m: if r.alive[i] and randf() < v * 7.0: app.fx.dust(Vector3(r.x[i], 0.0, -r.d[i]), 1, 1.0)
		if now: for i: int in q.m: if r.alive[i] and r.st[i] == Sim.St.MOVE and randf() < 0.22 and r.bush_at(Vector2(r.x[i], r.d[i])) >= 0: _straws(Vector3(r.x[i], 0.0, -r.d[i]), 1, Vector3.ZERO)
func _reeds() -> void: ## the high grass, standing
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var g := RandomNumberGenerator.new(); g.seed = 71
	for b in 11:
		var a := g.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * g.randf_range(0.0, 0.13); var lean := Vector3(cos(a), 0, sin(a)) * g.randf_range(0.05, 0.22); var h := g.randf_range(0.34, 0.62); var w := Vector3(-sin(a + 0.6), 0, cos(a + 0.6)) * 0.017
		var p := [o - w, o + w, o + lean * 0.35 + Vector3(0, h * 0.6, 0) - w * 0.8, o + lean * 0.35 + Vector3(0, h * 0.6, 0) + w * 0.8, o + lean + Vector3(0, h, 0)]; var u := [0.0, 0.0, 0.6, 0.6, 1.0]
		for j: int in [0, 1, 2, 2, 1, 3, 2, 3, 4]: st.set_uv(Vector2(0, u[j])); st.set_normal(Vector3.UP); st.add_vertex(p[j])
	var s := ShaderMaterial.new(); reed = s; s.shader = load("res://shaders/reed.gdshader"); var blade := st.commit()
	if r.land in BattleEnv.WINTERS: s.set_shader_parameter("root", Color(0.30, 0.27, 0.21)); s.set_shader_parameter("tip", Color(0.70, 0.66, 0.58))
	for z: Array in r.bush:
		var at_: Array[Transform3D] = []
		for q in int(75.0 * float(z[2]) * float(z[2])): var a := g.randf() * TAU; var l := float(z[2]) * sqrt(g.randf()); at_.append(Transform3D(Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3.ONE * g.randf_range(0.8, 1.15) * (1.0 - 0.25 * pow(l / float(z[2]), 3.0))), Vector3(float(z[0]) + cos(a) * l, 0, -float(z[1]) - sin(a) * l)))
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = blade; m.instance_count = at_.size(); for i in at_.size(): m.set_instance_transform(i, at_[i])
		var n := MultiMeshInstance3D.new(); n.multimesh = m; n.material_override = s; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); tufts.append(n)
var damp := -9.0
# ---- the sky that turns (PG-REQ-311): it comes over the field in a few seconds
const AIRS := {"rain": "rain", "fog": "fog", "gale": "gale", "calm": "day"}
var sky_of := "day"; var sky_to := ""; var sky_k := 0.0; var air_heard := ""
func _hour() -> void: ## the tall grass has the light of the ground it stands on
	if reed == null: return
	if not r.lie: return
	var H := {"night": Vector3(0.42, 0.52, 0.72), "dusk": Vector3(0.84, 0.76, 0.70)}; var a_ := BattleEnv.fit(app.env.scene, sky_of); var b_ := sky_to if sky_to != "" and a_ != "night" else a_
	reed.set_shader_parameter("hour", (H.get(a_, Vector3.ONE) as Vector3).lerp(H.get(b_, Vector3.ONE), sky_k)); reed.set_shader_parameter("pale", lerpf(float(BattleEnv.MUTE.get(a_, 0.0)), float(BattleEnv.MUTE.get(b_, 0.0)), sky_k))
func _turn_sky() -> void:
	var n := BattleEnv.fit(app.env.scene, sky_of); app.env.weather(sky_of, sky_to, sky_k); var lift: float = BattleEnv.LIFT[n]; if sky_to != "": lift = lerpf(lift, BattleEnv.LIFT[sky_to], BattleEnv.share(n, sky_k))
	app.crowd.lift(lift)
	if reed: reed.set_shader_parameter("gale", sky_k if sky_to == "gale" else 0.0); _hour()
	if app.env.mood != air_heard: air_heard = app.env.mood; app.sfx.weather(app.env.mood, app.env.scene)
func _soaked() -> float: ## how hard it rains just now
	if sky_to == "rain": return sky_k
	return 1.0 - (sky_k if sky_to != "" else 0.0) if BattleEnv.fit(app.env.scene, sky_of) == "rain" else 0.0
func _spot(x0: float, x1: float, y0: float, y1: float) -> Vector3: ## a place on the ground that is seen
	var at: Vector2 = _vs() * Vector2(randf_range(x0, x1), randf_range(y0, y1)); var o: Vector3 = app.cam.project_ray_origin(at); var n: Vector3 = app.cam.project_ray_normal(at); return o - n * (o.y / n.y)
func _drops(v: float) -> void: ## rain strikes the ground: small rings, wider upon water, and a drop thrown up
	var k := _soaked(); app.fx.wind = sky_k if sky_to == "gale" else 0.0
	if k <= 0.05 or v <= 0.0: return
	for q in 4:
		if randf() > v * 26.0 * k: continue
		var p := _spot(0.0, 1.0, 0.05, 0.95); var w := wet(Vector2(p.x, -p.z)); app.fx.lay(p, 0.6 if w else 0.32, 0.05, 0.50 if w else 0.26, Color(0.80, 0.88, 0.94, 0.42 if w else 0.34), 2.0)
		if q < 2: app.fx.add(p + Vector3(0, 0.05, 0), Vector3(randf_range(-0.3, 0.3), randf_range(0.7, 1.2), 0), 0.24, 0.09, 0.04, Color(0.86, 0.92, 0.96, 0.85), Fx.MOTE, 0.3, 6.0)
func _hooves() -> void: ## horses and giants throw up mud from soaked ground
	if _soaked() < 0.5: return
	var many := 0; var from := randi() % maxi(1, r.n)
	for k in r.n:
		var i := (from + k) % r.n; if not r.alive[i] or r.st[i] != Sim.St.MOVE or not r.kind[i] in [Sim.Kind.LANCER, Sim.Kind.GIANT] or wet(Vector2(r.x[i], r.d[i])): continue
		many += 1; if many > 6: break
		for q in 3: app.fx.add(Vector3(r.x[i] + randf_range(-0.2, 0.2), 0.06, -r.d[i]), Vector3(randf_range(-0.8, 0.8), randf_range(0.9, 1.9), randf_range(-0.4, 0.4)), randf_range(0.35, 0.55), 0.10, 0.06, Color(0.24, 0.18, 0.12, 0.9), 0.0, 0.0, 6.0)
## Night falls in the middle of some evening wars (PG-REQ-349): fall is when it begins, FALLS how long it takes. Weather that comes meanwhile waits for it to the eye.
var fall := 0.0; const FALLS := 16.0; var dusk_told := false
func falling() -> bool: return fall > 0.0 and sky_of != "night" and r.clock() >= fall
func _nightfall() -> void:
	if fall <= 0.0 or sky_of == "night": return
	if not dusk_told and r.clock() > fall - 30.0: dusk_told = true; app.sfx.play("horn", -8.0, 0.7); hud.say(Tx.t("r_fall_soon"), 4.0, false, true)
	if r.clock() < fall: return
	if sky_to != "" and sky_to != "night":
		sky_k = maxf(0.0, sky_k - 0.02); _turn_sky()
		if sky_k <= 0.0: sky_to = ""
	else:
		sky_to = "night"; sky_k = clampf((r.clock() - fall) / FALLS, 0.0, 1.0)
		if sky_k >= 1.0: sky_of = "night"; sky_to = ""; sky_k = 0.0
		_turn_sky()
func _over(v: float) -> void:
	_nightfall(); if falling(): return
	var to: String = AIRS.get(r.air, ""); var k := sky_k
	if to != "" and sky_to != to: sky_to = to; sky_k = 0.0
	sky_k = move_toward(sky_k, float(to != ""), v / 3.5)
	if sky_k != k: _turn_sky(); if sky_k == 0.0: sky_to = ""
	if sky_to != "gale" or v <= 0.0: return
	for q in 2: # dust and straw flying across what is seen
		if randf() > v * 26.0 * sky_k: continue
		var p := _spot(-0.35, 0.8, 0.08, 0.85); p.y = randf_range(0.4, 1.6)
		app.fx.add(p, Vector3(randf_range(6.0, 9.0), randf_range(-0.1, 0.5), 1.3), randf_range(0.7, 1.2), 0.5, 2.1, Color(0.70, 0.60, 0.44, 0.38), Fx.SMOKE)
		if q == 0: app.fx.chips(p, 1, 0.9)
func _gleam(s: int) -> void: ## the whole army shines for a moment: it has been bettered
	var c := Color(0.55, 0.80, 1.0) if s == 0 else Color(1.0, 0.45, 0.22); var h := r.keep_at(s); app.fx.ring(Vector3(h.x, 0.0, -h.y), c, 4.2, 0.8)
	for i in r.n: if r.alive[i] and int(r.foe[i]) == s and r.kind[i] != Sim.Kind.PEASANT: for q in 3: app.fx.add(Vector3(r.x[i], 0.2 + 0.2 * q, -r.d[i]), Vector3(randf_range(-0.2, 0.2), randf_range(0.8, 1.6), 0), randf_range(0.5, 0.9), 0.14, 0.03, c, Fx.MOTE, 1.0, 1.0)
func _fly(i: int, j: int) -> void: ## burning straw carried from one patch of grass to the next
	var a := Vector3(r.bush[i][0], 0.5, -float(r.bush[i][1])); var b := Vector3(r.bush[j][0], 0.3, -float(r.bush[j][1]))
	for k in 26: var u := randf(); var p := a.lerp(b, u * 0.6); app.fx.add(p + Vector3(randf_range(-0.4, 0.4), randf_range(0.0, 0.5), randf_range(-0.4, 0.4)), (b - a) * randf_range(0.5, 0.9) + Vector3(0, randf_range(1.0, 2.2), 0), randf_range(0.6, 1.1), 0.16, 0.05, Color(1.0, 0.60, 0.20), Fx.MOTE, 1.0, 2.5)
var tufts: Array = [] ## the grass of each patch
var black := {} ## patches whose ground has been drawn black
func _ablaze(v: float) -> void: ## a patch on fire: it sinks into its flames, leaves black ground, and grows again at the end
	var B: Dictionary = r.R.blaze; var fx: Fx = app.fx
	for i in tufts.size():
		var t := float(r.ash.get(i, -1.0)); var g: Node3D = tufts[i]; var high := 1.0 if t < 0.0 else maxf(0.0, 1.0 - t / float(B.secs) * 1.1) if t < float(B.secs) else smoothstep(float(B.secs) + float(B.bare) - 9.0, float(B.secs) + float(B.bare), t)
		g.visible = high > 0.02; g.scale.y = maxf(0.02, high)
		if t < 0.0: black.erase(i); continue
		var z: Array = r.bush[i]; var o := Vector3(z[0], 0.0, -float(z[1])); var w := float(z[2])
		if not black.has(i): black[i] = 1; fx.lay(o, float(B.secs) + float(B.bare) - t, w * 2.5, w * 2.6, Color(1, 1, 1, 0.9), Fx.SCORCH)
		if t > float(B.secs) + 4.0 or v <= 0.0: continue
		var on := t < float(B.secs); var k := clampf(t * 1.5, 0.15, 1.0) * clampf((float(B.secs) + 0.6 - t) * 0.7, 0.0, 1.0)
		if on:
			for q in 2: if randf() < v * 26.0 * k * w: var a := randf() * TAU; var l := w * sqrt(randf()) * clampf(t * 0.6 + 0.3, 0.0, 1.0); fx.stand(o + Vector3(cos(a) * l, 0, sin(a) * l), randf_range(0.5, 0.9), randf_range(0.6, 0.95), randf_range(0.9, 1.6), Color.WHITE, Fx.FLAME, 0.0)
			if randf() < v * 12.0 * k: fx.add(o + Vector3(randf_range(-w, w) * 0.7, 0.4, randf_range(-w, w) * 0.7), Vector3(randf_range(-0.4, 0.4), randf_range(1.4, 2.8), randf_range(-0.3, 0.3)), randf_range(0.8, 1.5), 0.12, 0.03, Color(1.0, 0.58, 0.18), Fx.MOTE, 1.0, 0.8)
			if randf() < v * 7.0: fx.lamp(o + Vector3(randf_range(-0.4, 0.4), 0.7, 0), Color(1.0, 0.50, 0.14), 4.4, 2.4 * k, 0.35, 0.3)
		if randf() < v * (5.0 if on else 1.6): fx.add(o + Vector3(randf_range(-w, w) * 0.6, 0.7, randf_range(-w, w) * 0.5), Vector3(0.18, randf_range(0.7, 1.2), 0), randf_range(1.6, 2.6), 0.6, 2.0, Color(0.16, 0.14, 0.13, 0.42 if on else 0.22), Fx.SMOKE)
func _exit_tree() -> void: app.crowd.riders.clear(); app.crowd.an.toil.clear(); Land.now = null; app.env.lie_down(null); app.scrim.offset_top = -640; app.crowd.far_from = 7.0; app.crowd.lift(0.0); app.cam.projection = Camera3D.PROJECTION_PERSPECTIVE; app.cam.frustum_offset = Vector2.ZERO; if hud: hud.queue_free()
func _sky() -> String: return String(Wars.war(r.R, r.war).sky) if r.war != "" else String(Reign.war(r.R, app.save.body.reign)[4]) if r.reign >= 0 and app.save.body.get("reign") is Dictionary and Reign.war(r.R, app.save.body.reign).size() > 4 else ""
func _hud() -> RealmHud: return RealmHud.new(self)
func _vs() -> Vector2: return get_viewport().get_visible_rect().size
func _frame() -> void:
	app.env.place(app.cam, _vs()); app.env.grid.visible = false
	if not is_instance_valid(hud) or not hud.is_inside_tree() or hud.turned or r.lie: return
	for i in 24: # our own keep stands clear of the cards, as long as the enemy's stays below the store
		if hud.life(0).end.y < hud.card(0).position.y - 10.0 or hud.life(1).position.y < hud.top + 190.0 * hud.k: break
		app.cam.position.z += 0.08
func _pole(z: Dictionary) -> Node3D: ## the standard of whoever holds the ring
	var n := Node3D.new(); add_child(n); n.position = Land.on(Vector3(z.x, 0, -z.d)); var g: Node = load("res://assets/env/spoil_flag.glb").instantiate()
	for m in g.find_children("*", "MeshInstance3D", true, false):
		var c := MeshInstance3D.new(); c.mesh = m.mesh; var k := String(m.name).get_slice("_", 1); c.material_override = app.machines.mats[k]; n.add_child(c)
		if k == "cloth": var own: ShaderMaterial = app.machines.mats[k].duplicate(); c.material_override = own; cloth[n] = own
	g.free(); n.scale = Vector3.ONE * 1.25; return n

var stakes := {} ## place -> the row of stakes that stands there (PG-REQ-340)
func _stakes() -> void:
	for p: Vector2 in stakes.keys(): if r._pale_at(p) < 0: stakes[p].queue_free(); stakes.erase(p)
	for f: Dictionary in r.pales:
		var p := Vector2(f.x, f.d)
		if not stakes.has(p): # three lengths side by side, bent a little towards whoever guards them
			var n := Node3D.new(); add_child(n); n.rotation.y = 0.0 if f.s == 0 else PI; stakes[p] = n
			for k: int in [-1, 0, 1]: var w: Node3D = app.machines._work(Sim.STAKES); w.reparent(n); w.position = Vector3(k * 0.86, 0.0, 0.16 * absi(k)); w.rotation = Vector3(-0.10, -0.22 * k, 0.03 * k); w.scale = Vector3(0.95, 1.10 + 0.06 * absi(k), 1.25)
		var m: Node3D = stakes[p]; m.position = Land.on(Vector3(p.x, 0.0, -p.y)) + Vector3(0, (float(f.t) - 1.0) * 0.55, 0)
var duty_ring := 0.0
func _duty_mark(v: float) -> void: ## a golden ring on the ground where the order is to be carried out (PG-REQ-338)
	if r is Tale or r.duty.is_empty(): return
	duty_ring -= v; if duty_ring > 0.0: return
	duty_ring = 1.3; var p := r.duty_at(); if p != Vector2.INF: app.fx.ring(Land.on(Vector3(p.x, 0.0, -p.y)), Color(1.0, 0.80, 0.34, 0.8), 1.7, 1.0)
## The best squads march under colours of their own (PG-REQ-332).
var colours := {} ## squad -> its standard
var praised := 0; var hush2 := 0.0; var hush_ := 0.0 ## the first veterans are announced, the best always; a retreat once a minute at most
func _colours(v: float) -> void:
	if not r.proven(): return
	for id: int in colours.keys():
		if id < r.squads.size() and not r.squads[id].dead: continue
		var n: Node3D = colours[id]; app.fx.dust(n.position, 4, 0.8); cloth.erase(n); n.queue_free(); colours.erase(id)
	for id in r.squads.size():
		var q: Dictionary = r.squads[id]; if q.dead or r.grade(q) < 2: continue
		var c := r.centre(id); if c == Vector2.ZERO: continue
		var at_ := Land.on(Vector3(c.x + 0.80, 0.0, -c.y))
		if not colours.has(id):
			if colours.size() >= 10: continue
			var n := _pole({"x": c.x, "d": c.y}); n.scale = Vector3(1.45, 1.75, 1.45); n.position = at_; cloth[n].set_shader_parameter("dye", Color(0.10, 0.18, 0.33) if q.side == 0 else Color(0.34, 0.052, 0.04)); colours[id] = n
		var f: Node3D = colours[id]; f.visible = not (q.side == 1 and (q.get("hid", false) or murk.has(id))); f.position = f.position.lerp(at_, minf(1.0, v * 8.0))
func _process(dt: float) -> void:
	var hd := Platform.hides()
	if (dt > 1.0 or hd != hides) and not app.arg.has("tour"): pause() # the page was asleep or hidden
	hides = hd; _pace(dt); dt = minf(dt, 0.1); if r.lie and not r is Tale: _pan(dt)
	var run := at != At.PAUSE; var n := 0; var rate := float(speed if held < 0 and not horn and skill == "" else 1) * (0.35 if at == At.OVER and over < 1.2 else 1.0)
	if run:
		acc += dt * rate
		while acc >= Sim.DT and n < 4 * speed: acc -= Sim.DT; n += 1; _step()
		if n >= 4 * speed: acc = 0.0
	var a := acc / Sim.DT if run else 1.0; var v := dt * rate if run else 0.0
	app.crowd.stand_on(app.env.lit); app.crowd.refresh(r, a, v); app.fx.refresh(r, a, v); app.litter.refresh(r, v); app.machines.refresh(r, a, v); app.fx.shine(app.crowd.mats + [app.env.field, app.env.masonry], app.lamps_for(get_viewport().scaling_3d_scale)); _marks(v); _burning(v); _pillage(v); _night(v); _stir(v); _ablaze(v); _living(v)
	for w: Array in works:
		if w[1] < 2.0: w[1] += v; w[0].scale.y = w[0].scale.x * smoothstep(0.0, 1.8, w[1]); if randf() < v * 9.0: app.fx.chips(w[0].position + Vector3(randf_range(-0.5, 0.5), 0.1, randf_range(-0.4, 0.4)), 1, 0.7)
	_over(v); _drops(v)
	if app.env.sky_tick(v, app.opt.flash) and not app.sfx.muted: app.sfx.play("thunder", randf_range(-3.0, 1.0), randf_range(0.85, 1.1))
	beat -= dt
	if beat <= 0.0: beat = 0.2; _noise(); _wade(); _hooves(); _dig()
	jolt = maxf(0.0, jolt - dt * 3.2); var j := jolt * jolt * 0.055 if app.opt.shake and held < 0 else 0.0; var t := Time.get_ticks_msec() * 0.001; app.cam.h_offset = j * sin(t * 61.0); app.cam.v_offset = j * sin(t * 73.0)
	if at == At.PLAY:
		snap += dt; if snap > 8.0: keep()
	elif at == At.OVER:
		over += dt; if over > 3.0 and over - dt <= 3.0: _result()
## Open country is larger than the screen. The camera never leaves the place the ground was painted from; only the part of its picture that is shown moves, with the finger, with a touch on the small map, or by itself when an order is carried to the edge.
var tall := 0.0; var mid := Vector2.INF; var to_ := Vector2.INF; var pans := false; var roam := true
func _wide() -> float: ## how much is shown, as half the height of the picture
	var vs := _vs(); var asp := vs.x / vs.y; var full: Vector2 = app.env.span * app.cam.near; return minf(minf(full.y, full.x / asp), sqrt(0.0108 / asp) * app.cam.near)
func look_at_(p: Vector2, at_once := false) -> void:
	var cam: Camera3D = app.cam; var v := cam.global_transform.affine_inverse() * Vector3(p.x, Land.up(p.x, -p.y), -p.y); to_ = Vector2(v.x, v.y) / maxf(0.1, -v.z) * cam.near
	if at_once: mid = to_
func _pan(dt: float) -> void:
	var cam: Camera3D = app.cam; var vs := _vs(); var asp := vs.x / vs.y; tall = _wide()
	if mid == Vector2.INF: look_at_(r.keep_at(0) + Vector2(0, 0.6 if _vs().y > _vs().x * 1.6 else 2.2), true)
	if not roam and hud.afar.sees().grow(-150.0 * hud.k).has_point(finger): roam = true # an order that began at the edge must first come away from it
	if roam and (held >= 0 or horn or skill != "") and finger.distance_to(grab) > 90.0 and hud.over(finger) == "":
		var e := 130.0 * hud.k; var free := Rect2(0, hud.top + 112.0 * hud.k, vs.x, vs.y).intersection(Rect2(0, 0, hud.card(0).position.x if hud.turned else vs.x, vs.y if hud.turned else hud.card(0).position.y)); var way := Vector2(float(finger.x > free.end.x - e) - float(finger.x < free.position.x + e), float(finger.y < free.position.y + e) - float(finger.y > free.end.y - e * 0.6)); to_ = (mid if to_ == Vector2.INF else to_) + way * dt * tall * 1.3
	var room: Vector2 = (app.env.span * cam.near - Vector2(tall * asp, tall)).max(Vector2.ZERO)
	if to_ != Vector2.INF: to_ = to_.clamp(-room, room); mid = mid.lerp(to_, minf(1.0, dt * 12.0))
	mid = mid.clamp(-room, room); cam.set_frustum(2.0 * tall, mid, cam.near, cam.far)
var hides := Platform.hides(); var ages := PackedFloat32Array(); var span := 0.0
func _pace(dt: float) -> void: ## once a second the usual frame decides whether the 3D view must give up pixels, as in the other modes
	if at != At.PLAY: ages.clear(); span = 0.0; return
	ages.append(dt * 1000.0); span += dt
	if span < 1.0: return
	ages.sort(); var mid := ages[ages.size() / 2]; app._adapt(1000.0 / maxf(1.0, mid) if ages.size() > 5 else 60.0, absf(mid - 33.3) < 0.9 and ages[int(ages.size() * 0.95)] < 37.0); ages.clear(); span = 0.0
var walk := 0.0
func wet(p: Vector2) -> bool: ## whether one who stands there stands in water
	if r.lie: return r.lie.river and r.lie.at(p.x, p.y) < -0.22
	return not r.river.is_empty() and absf(p.y - r.LONG * 0.5) < float(r.river.half) * 0.9
func _dig() -> void:
	for h: Array in hoards: var u := clampf(float(h[0].left) / float(r.R.mine), 0.0, 1.0); h[1].position.y = -0.42 * (1.0 - u); h[1].visible = u > 0.0; h[2].visible = u > 0.0
func _wade() -> void: ## whoever goes through water parts it: a widening ring, a little spray; a horse throws up more
	var many := 0; var from := randi() % maxi(1, r.n)
	for k in r.n:
		var i := (from + k) % r.n; if not r.alive[i] or r.st[i] != Sim.St.MOVE or not wet(Vector2(r.x[i], r.d[i])): continue
		many += 1; if many > 7: break
		var big := r.kind[i] in [Sim.Kind.LANCER, Sim.Kind.GIANT, Sim.Kind.GENERAL, Sim.Kind.HERO]; app.fx.wade(Vector3(r.x[i], 0.0, -r.d[i]), big)
	if many > 0 and randf() < 0.10 + 0.05 * many: app.sfx.play("splash", -19.0 + many, randf_range(1.15, 1.6))
func _noise() -> void:
	var men := 0; walk = 0.0
	if at == At.PLAY: for i in r.n: if r.alive[i]: men += int(r.st[i] in [Sim.St.ATTACK, Sim.St.HIT, Sim.St.BLOCK] and r.kind[i] != Sim.Kind.PEASANT); walk += 0.02 * int(r.st[i] == Sim.St.MOVE)
	if at == At.PLAY: app.sfx.song(_air(men))
	app.sfx.rumble(Sfx.heat(men), 0.2); app.sfx.tramp(minf(1.0, sqrt(walk)), 0.2)
func _step() -> void:
	if r.out == Realm.Out.RUN: r.step(); _toil()
	else: r.tick += 1; for i in r.n: r.px[i] = r.x[i]; r.pd[i] = r.d[i]; r.pyaw[i] = r.yaw[i]; if r.used[i]: r.st_t[i] += Sim.DT
	for e: Array in r.events:
		if e[0] == Sim.Ev.GATE:
			if randf() < 0.5: app.fx.chips(Vector3(e[1], 0.3, -float(e[2])), 1, 0.6)
			if randf() < 0.12: app.sfx.play("ram%d" % (randi() % 3), -9.0)
			continue
		app.fx.event(e); app.litter.event(e); app.machines.event(e); if e[0] != Sim.Ev.DROP or app.arg.has("x"): app.sfx.event(e)
		if e[0] == Sim.Ev.HIT or e[0] == Sim.Ev.STEEL: if int(e[3]) >= 0 and int(e[3]) != Sim.Kind.ARCHER and int(e[3]) != Sim.Kind.CATAPULT: _meet(Vector2(e[1], e[2]))
		if e[0] == Sim.Ev.DEATH and int(e[4]) == 1: hud.streak.fell(hud.spot(e[1], e[2], 0.5))
		jolt = maxf(jolt, float(app.JOLT.get(int(e[0]), 0.0)) * 0.5)
	r.events.clear()
	for e: Dictionary in r.notes: _note(e)
	r.notes.clear()
## Every stroke of a peasant's tool that lands throws up a little of what he gathers; only our own are heard.
## A place that is being plundered burns (PG-REQ-346): dark smoke that is seen from the other end of the land, flames at its foot, and bundles thrown out.
func _pillage(v: float) -> void:
	if v <= 0.0: return
	for z: Dictionary in r.nodes:
		if not z.has("rob"): continue
		var p := Land.on(Vector3(z.x, 0.0, -z.d)); var o := Vector3(randf_range(-0.6, 0.6), 0.25, randf_range(-0.4, 0.4))
		if randf() < v * 9.0: var g := randf_range(0.34, 0.52); app.fx.add(p + o * 0.6 + Vector3(0, 0.5, 0), Vector3(randf_range(1.3, 1.9), randf_range(1.6, 2.2), randf_range(-0.5, -0.1)), randf_range(2.6, 3.6), 0.35, 2.2, Color(g, g * 0.93, g * 0.85, 0.34), Fx.SMOKE)
		if randf() < v * 9.0: app.fx.stand(p + o, randf_range(0.35, 0.6), randf_range(0.5, 0.9), randf_range(0.8, 1.3), Color.WHITE, Fx.FLAME, 0.0)
		if randf() < v * 2.5: app.fx.spark(p + o, Vector3(0.2, 1.0, 0.0), 3, Color(1.0, 0.66, 0.26))
		if randf() < v * 1.6: app.fx.chips(p + o, 2, 1.0)
const TOIL := ["reap", "chop", "mine"]
func _toil() -> void:
	var hit: float = r.K[Sim.Kind.PEASANT].contact; var more: float = float(r.R.marks.market) if r.has(0, "market") else 1.0
	for z: Dictionary in r.sites: if z.own == 0: _earn(Vector2(z.x, z.d), Realm.Res.GOLD, float(z.pay) * (1.0 + r.gift(0, "road")) * Sim.DT)
	for z: Dictionary in r.nodes: if z.get("rob", -1) == 0: _earn(Vector2(z.x, z.d), z.what, float(r.R.loot.rate) * Sim.DT)
	for q: Dictionary in r.squads:
		if not q.dead and q.has("mend"): _hammer(q, hit)
		if q.dead or q.node < 0: continue
		var nd: Dictionary = r.nodes[q.node]
		for i: int in q.m:
			if q.side == 0 and r.alive[i] and r.st[i] == Sim.St.ATTACK: _earn(Vector2(nd.x, nd.d), nd.what, float(r.R.gather[nd.what]) * more * Sim.DT)
			if not r.alive[i] or r.st[i] != Sim.St.ATTACK or r.st_t[i] < hit or r.st_t[i] >= hit + Sim.DT: continue
			var p := Vector3(r.x[i] + sin(r.yaw[i]) * 0.3, 0.22, -(r.d[i] - cos(r.yaw[i]) * 0.3))
			for c in 5: app.fx.add(p + Vector3(0, 0.1, 0.1), Vector3(randf_range(-0.9, 0.9), randf_range(1.2, 2.3), randf_range(-0.2, 1.0)), randf_range(0.45, 0.7), randf_range(0.10, 0.15), 0.07, [Color(1.0, 0.84, 0.42), Color(0.86, 0.62, 0.36), Color(0.60, 0.56, 0.52)][nd.what], 0.0, 0.0, 6.0)
			app.fx.add(p, Vector3(0, 0.3, 0.1), 0.6, 0.22, 0.6, Color(0.74, 0.64, 0.50, 0.30), Fx.SMOKE)
			if nd.what == Realm.Res.GOLD: app.fx.spark(p + Vector3(0, 0.15, 0.15), Vector3(0, 0.5, 0.2), 5, Color(1.0, 0.76, 0.28))
			if q.side == 0: app.sfx.play(TOIL[nd.what])
## What each place has brought in is shown over it every few seconds, the rings too: that is how one sees that ground is worth holding.
var earned := {}
func _earn(at_: Vector2, what: int, much: float) -> void:
	if not earned.has(at_): earned[at_] = [0.0, r.tick + int(at_.x * 20.0) % 60]
	var e: Array = earned[at_]; e[0] += much
	if r.tick - int(e[1]) >= 240 and e[0] >= 1.0: hud.gains.add(at_, what, int(round(e[0]))); e[0] = 0.0; e[1] = r.tick
## The music follows the war: one piece while the valley is at peace, another once armies meet, the darkest when a keep is close to falling. It never turns back in the middle of a fight.
var calm := 99.0
func _air(men: int) -> String:
	calm = 0.0 if men >= 8 else calm + 0.2
	if minf(r.side[0].hp / r.side[0].full, r.side[1].hp / r.side[1].full) < 0.35: return "boss"
	return "siege" if calm < 12.0 else "battle"
func _note(e: Dictionary) -> void:
	var us: bool = e.side == 0; var s: Sfx = app.sfx
	match e.type:
		"lord_fell": s.play("breach" if us else "cheer", -3.0, 1.1); hud.say(Tx.t("r_lord_us" if us else "r_lord_foe", int(r.R.lead.bounty)), 3.0, us); jolt = maxf(jolt, 0.7)
		"ready":
			if e.what == "general": s.play("horn", -2.0, 1.1 if us else 0.75); hud.say(Tx.t("r_lord_come" if us else "r_lord_foe_come"), 2.6, not us)
			elif us: s.play("place", -4.0); hud.say(Tx.t("r_ready", Tx.t("r_" + e.what)), 1.4)
		"shut": s.play("horn", 0.0, 0.8); hud.say(Tx.t("r_shut_us" if us else "r_shut_foe"), 3.5, us)
		"free": if us: s.play("cheer", -4.0); hud.say(Tx.t("r_free"), 2.4)
		"alms": if us: s.play("drum", -4.0); hud.say(Tx.t("r_alms"), 3.0)
		"struck": if us: hud.ping(r.keep_at(0)); s.play("horn", 0.0, 1.3); hud.say(Tx.t("r_struck"), 2.4, true); Platform.vibrate(40)
		"age": s.play("enchant" if us else "horn", 0.0, 1.0 if us else 0.7); var n: String = Tx.t("r_age_%d" % r.side[e.side].age); hud.say(Tx.t("r_age_us", n) if us else Tx.t("r_age_foe", [n, Tx.t("r_" + e.mark)]), 3.0, not us); _raise(e.side, e.mark)
		"site":
			if not us: hud.ping(Vector2(r.sites[e.id].x, r.sites[e.id].d))
			s.play("merge" if us else "deny"); hud.say(Tx.t("r_site_us" if us else "r_site_foe"), 2.0, not us)
		"fort": if us: s.play("place"); hud.say(Tx.t("r_fort_done"), 1.6)
		"fort_lost": s.play("breach", -3.0, 1.25); hud.say(Tx.t("r_fort_lost" if us else "r_fort_down"), 2.2, us)
		"art": if not us: s.play("dread", -4.0); hud.say(Tx.t("r_art_foe", Tx.t("r_art_" + e.what)), 2.0, true)
		"charge": _charged(e)
		"spears": _speared(e)
		"blaze": s.play("fire", 5.0, 0.7); jolt = maxf(jolt, 0.35); hud.say(Tx.t("r_blaze" if int(e.get("from", -1)) < 0 else "r_leap"), 1.8); if int(e.get("from", -1)) >= 0: _fly(int(e.from), int(e.i))
		"forged": s.play("enchant" if us else "horn", 0.0, 1.1 if us else 0.7); hud.say(Tx.t("r_forged_us" if us else "r_forged_foe", Tx.t("r_" + e.mark)), 2.8, not us); _gleam(e.side)
		"flank": if not us: s.play("horn", -1.0, 0.85); hud.say(Tx.t("r_flank", Tx.t("r_at_%d" % e.what)), 3.0, true); app.fx.ring(Vector3(e.x, 0.0, -e.d), Color(1.0, 0.3, 0.18), 3.0, 1.2); hud.ping(Vector2(e.x, e.d))
		"creep": hud.say(Tx.t("r_creep"), 2.0, true)
		"air_soon": s.play("wind" if e.k != "rain" else "thunder", -4.0, 0.8); hud.say(Tx.t("r_soon_" + e.k), 3.2)
		"tent": if r.clock() - told > 20.0: told = r.clock(); s.play("horn", -8.0, 1.25); hud.ping(Vector2(e.x, e.d)); hud.say(Tx.t("r_tent", Tx.t("r_" + e.what)), 3.2)
		"raised":
			app.fx.ring(Vector3(e.x, 0.0, -e.d), Color(1.0, 0.84, 0.40, 0.85), 2.2, 0.6); if us: s.play("merge", -5.0, 1.15); praised += 1; if praised <= 3 or int(e.grade) == 2: hud.say(Tx.t("r_raised_%d" % int(e.grade), Tx.t("r_" + e.what)), 2.4)
		"colours": s.play("cheer" if us else "fall", -3.0); jolt = maxf(jolt, 0.4); hud.say(Tx.t("r_colours_us" if us else "r_colours_foe", int(r.R.vets.prize)), 2.8, not us)
		"spared": if not us and r.clock() > hush_: hush_ = r.clock() + 60.0; hud.say(Tx.t("r_spared", Tx.t("r_" + e.what)), 2.2)
		"filled": if us: s.play("place", -5.0)
		"hired": s.play("cheer" if us else "deny", -4.0); hud.say(Tx.t("r_hired_us" if us else "r_hired_foe", Tx.t("r_" + e.what)), 2.4, not us)
		"mended": if us: var kp := r.keep_at(0); app.fx.ring(Vector3(kp.x, 0.0, -kp.y), Color(1.0, 0.86, 0.50, 0.8), 3.2, 0.7); s.play("merge", -4.0); hud.say(Tx.t("r_mended" if e.whole else "r_mend_out"), 2.4)
		"worn": s.play("horn", 0.0, 0.7); hud.say(Tx.t("r_worn"), 4.0)
		"air": hud.say(Tx.t("r_air_" + e.k), 3.2)
		"loot": app.fx.dust(Vector3(e.x, 0.0, -e.d), 8, 1.0); s.play("horn" if not us else "merge", -7.0, 1.2); hud.say(Tx.t("r_loot_us" if us else "r_loot_foe", Tx.t("r_loot_%d" % int(e.what))), 2.2, false, true)
		"ride": s.play("horn", 0.0, 0.7); Platform.vibrate(30); hud.ping(Vector2(e.x, e.d)); hud.say(Tx.t("r_ride"), 4.0, false, true)
		"ride_home": hud.say(Tx.t("r_ride_hurt" if e.hurt else "r_ride_home"), 2.6, false, true)
		"ward": if not us: hud.say(Tx.t("r_ward", Tx.t("r_" + e.what)), 2.6, false, true)
		"pale": app.fx.dust(Vector3(e.x, 0.0, -e.d), 6, 0.9); if us: s.play("merge", -6.0, 0.9); hud.say(Tx.t("r_fenced_lit" if gloom else "r_fenced"), 2.2)
		"pale_hit": app.fx.splinters(Vector3(e.x, 0.4, -e.d), Vector3(0, 0.4, 0.4), 5); s.play("breach", -10.0, 1.4); if r.clock() > hush2: hush2 = r.clock() + 25.0; hud.say(Tx.t("r_fence_hit" if us else "r_fence_us"), 1.8)
		"pale_down": app.fx.dust(Vector3(e.x, 0.0, -e.d), 8, 1.0); app.fx.splinters(Vector3(e.x, 0.4, -e.d), Vector3(0, 0.5, 0.3), 9); s.play("breach", -8.0, 1.2)
		"duty": s.play("horn", -6.0, 1.1); hud.say(Tx.t("r_duty_in"), 2.4); duty_ring = 0.0
		"duty_done": s.play("cheer", -4.0); var paid: Array = e.pay; hud.say(Tx.t("r_duty_done", "　".join(range(3).filter(func(i: int) -> bool: return int(paid[i]) > 0).map(func(i: int) -> String: return Tx.t("r_duty_pay_%d" % i, int(paid[i]))))), 3.0, false, true)
		"foil": s.play("horn", -5.0, 0.8); hud.say(Tx.t("r_foil", Tx.t("r_" + e.what)), 3.0, true, true)
		"duty_off": hud.say(Tx.t("r_duty_off"), 1.8)
		"news": s.play("horn", -5.0, 1.25); Platform.vibrate(20); hud.say(Tx.t("r_news_in", Tx.t("r_nw_" + e.k)), 3.0)
		"news_off": hud.say(Tx.t("r_news_off"), 1.8)
		"news_took": var what := Tx.t("r_nw_%s_%d" % [e.k, e.i]); hud.say(Tx.t("r_news_us" if us else "r_news_foe", what), 2.4, not us)
		"in_fog": if not us: s.play("horn", -2.0, 0.8); hud.say(Tx.t("r_in_fog"), 3.0, true)
		"spent": if us: hud.say(Tx.t("r_spent"), 2.6)
		"air_off": hud.say(Tx.t("r_air_wet" if r.wet0 else "r_air_off"), 2.4)
		"damp": if r.clock() - damp > 8.0: damp = r.clock(); hud.say(Tx.t("r_damp"), 1.8)
		"raid":
			if r.goal.type == "raid": hud.say(Tx.t("w_now_raid", [int(e.n), int(r.goal.n)]), 2.4, false, true)
		"ambush": _spring(e.id); s.play("horn" if us else "dread", -5.0, 1.35 if us else 1.0); hud.say(Tx.t("r_raid_us" if e.get("dim", false) else "r_amb_us" if us else "r_amb_foe"), 2.2, not us)
		"cart_soon": s.play("horn", -6.0, 1.2); hud.say(Tx.t("r_cart_soon"), 3.2)
		"cart": s.play("cheer" if us else "deny", -5.0); hud.say(Tx.t("r_cart_us" if us else "r_cart_foe"), 2.8, not us)
		"cart_home":
			hud.say(Tx.t("r_cart_home" if us else "r_cart_lost", int(r.R.caravan.load[0])), 2.8, not us)
			if us: s.play("merge"); for i in 3: hud.gains.add(Vector2(e.x + (i - 1) * 1.3, e.d), i, int(r.R.caravan.load[i]))
		"boat": s.play("horn", -5.0, 0.85); hud.ping(Vector2(e.x, e.d)); hud.say(Tx.t("r_boat"), 2.8, true)
		"boat_us": s.play("cheer", -2.0); s.play("splash", -2.0, 0.7); jolt = maxf(jolt, 0.6); hud.say(Tx.t("r_boat_us", int(r.R.boats.load[0])), 2.8); for i in 3: hud.gains.add(Vector2(e.x + (i - 1) * 1.3, e.d), i, int(r.R.boats.load[i]))
		"boat_foe": s.play("deny"); hud.say(Tx.t("r_boat_foe", int(r.goal["let"]) - r.hauled[1]), 3.2, true)
		"razed": s.play("breach"); s.play("cheer", -3.0); jolt = 1.0; hud.say(Tx.t("r_razed", [int(r.tally[0]), r.posts().size()]), 3.0)
		"brace": if us and e.on: s.play("drum"); hud.say(Tx.t("r_brace"), 3.0)
		"ground": s.play("horn", -3.0); hud.say(Tx.t("r_ground"), 4.0)
		"holding": s.play("horn"); hud.say(Tx.t("r_hold_us", int(r.hold_need(0))) if us else Tx.t("r_hold_foe"), 3.0, not us)
		"end": _end(us)
## A landmark rises beside its keep, out of the dust.
const PLOT := {"tower": 0, "market": 0, "foundry": 1, "drill": 1}
const BULK := {"tower": 0.70, "market": 0.84, "foundry": 0.80, "drill": 0.92} ## none stands higher than the keep it belongs to
func _coat(stripes: float) -> ShaderMaterial: var c := ShaderMaterial.new(); c.shader = load("res://shaders/coat.gdshader"); c.set_shader_parameter("noise", app.env.noise); c.set_shader_parameter("stripes", stripes); c.set_shader_parameter("snow", 1.0 if r.land in BattleEnv.WINTERS else 0.0); return c
func _yard(n: Node3D) -> void: ## it does not rise with the walls: it is there from the first spadeful
	var y := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(2.3, 2.2); y.mesh = p; var m := ShaderMaterial.new(); m.shader = load("res://shaders/yard.gdshader"); m.set_shader_parameter("noise", app.env.noise); m.render_priority = -1; y.material_override = m; y.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(y); y.position = n.position + Vector3(0.16 * signf(n.position.x), 0.012, 0)
var prize := 0; var fresh := false ## what this war paid, and whether this foe was beaten for the first time
var works: Array = [] # [node, seconds since it was begun, height it rises from]
func _raise(s: int, m: String, at_once := false) -> void:
	var n := Node3D.new(); add_child(n); var far := s == 1; var side := -1.0 if (PLOT[m] == 0) != far else 1.0; n.position = Vector3(side * (2.35 if far else 2.55), 0, -(r.LONG - 1.1 if far else 0.4)) if not r.lie else Land.on(Vector3(r.keep_at(s).x + side * 2.45, 0, -r.keep_at(s).y + (1.2 if not far else -0.7))); n.scale = Vector3.ONE * float(BULK[m]); var g: Node = load("res://assets/env/mark_%s.glb" % m).instantiate(); _yard(n)
	for q in g.find_children("*", "MeshInstance3D", true, false): var c := MeshInstance3D.new(); c.mesh = q.mesh; var stuff := String(q.name).get_slice("_", 1); c.material_override = _stuff(stuff, s) if not r.lie or not stuff in ["stone", "wood"] else _lit(stuff); n.add_child(c)
	if m == "market": for c: Node in n.get_children(): if c is MeshInstance3D and c.material_override == _stuff("cloth", s): c.material_override = c.material_override.duplicate(); c.material_override.next_pass = _coat(1.0)
	g.free(); works.append([n, 9.0 if at_once else 0.0, m])
	if not at_once: app.fx.chips(Vector3(n.position.x, 0.4, n.position.z), 14, 1.2); jolt = 0.6
var hoards: Array = [] ## [mine, its heap, its veins]: the heap sinks as the gold is carried off (PG-REQ-288)
func _source(z: Dictionary) -> void: ## the gold always stands there; open country has no field or timber painted on it either
	var n := Node3D.new(); add_child(n); n.position = Land.on(Vector3(z.x, 0, -z.d)); n.scale = Vector3.ONE * 1.05; var g: Node = load("res://assets/env/node_%s.glb" % Realm.STOCK[z.what]).instantiate()
	for q in g.find_children("*", "MeshInstance3D", true, false): var c := MeshInstance3D.new(); c.mesh = q.mesh; c.material_override = _lit(String(q.name).get_slice("_", 1)) if z.what != Realm.Res.GOLD or not "stone" in q.name else _crag(); n.add_child(c); c.name = q.name
	if z.what == Realm.Res.GOLD: hoards.append([z, n.get_node("gold_ore_heap"), n.get_node("gold_ore")])
	g.free()
func _crag() -> Material: ## the knoll round a mine is living rock, darker than dressed stone
	if not stuffs.has("crag"): var m: Material = _stuff("stone", 2).duplicate(); stuffs["crag"] = m; if m is StandardMaterial3D: m.albedo_color = Color(m.albedo_color.r * 1.45, m.albedo_color.g * 1.42, m.albedo_color.b * 1.42)
	return stuffs["crag"]
func _lit(k: String) -> Material: ## the same stuffs, lighter: these lie out in the sun
	if not stuffs.has("lit_" + k): var m: Material = _stuff(k, 2).duplicate(); stuffs["lit_" + k] = m; if m is StandardMaterial3D and k != "ore": var c: Color = m.albedo_color * (2.6 if k == "straw" else 1.9); c.a = 1.0; m.albedo_color = c
	return stuffs["lit_" + k]
var forts := {} ## ring -> [its watchtower, whose]
func _fort(i: int, z: Dictionary) -> void:
	if z.fort <= 0.0:
		if forts.has(i): (poles[i] as Node3D).position.x = z.x
		if forts.has(i): var o: Node3D = forts[i]; forts.erase(i); app.fx.chips(o.position + Vector3(0, 0.6, 0), 14, 1.3); jolt = maxf(jolt, 0.6); o.queue_free()
		return
	if not forts.has(i):
		var n := Node3D.new(); add_child(n); n.scale = Vector3.ONE * 0.74; var g: Node = load("res://assets/env/mark_tower.glb").instantiate()
		for q in g.find_children("*", "MeshInstance3D", true, false): var c := MeshInstance3D.new(); c.mesh = q.mesh; c.material_override = _stuff(String(q.name).get_slice("_", 1), z.own); n.add_child(c)
		g.free(); forts[i] = n
	(poles[i] as Node3D).position.x = z.x + (0.0 if z.fort <= 0.0 else 0.62) # the standard stands beside it
	var t: Node3D = forts[i]; t.position = Land.on(Vector3(z.x, -1.9 * (1.0 - z.fort), -z.d - 0.62))
	if z.fort < 1.0 and randf() < 0.10: app.fx.chips(Vector3(z.x, 0.1, -z.d - 0.3), 1, 0.5)
## The merchant's wagon: drawn from the same model in every state, its horse stepping through twelve poses of a walk.
var wagon: Node3D; var steps: Array[MeshInstance3D] = []; var wheels: Array[Node3D] = []; var gone := 0.0; var pool: MeshInstance3D; var canvas_: ShaderMaterial
const CART := 0.52
func _cart(v: float) -> void:
	if r.cart.is_empty():
		if wagon: wagon.visible = false; pool.visible = false
		gone = 0.0; return
	if not wagon:
		wagon = Node3D.new(); add_child(wagon); wagon.scale = Vector3.ONE * CART; var g: Node = load("res://assets/env/caravan.glb").instantiate()
		for q: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
			var c := MeshInstance3D.new(); c.mesh = q.mesh; c.transform = q.transform; c.material_override = _stuff(String(q.name).get_slice("_", 1), 2); wagon.add_child(c)
			if String(q.name).begins_with("step"): steps.append(c); c.visible = false
			elif String(q.name).begins_with("wheel"): wheels.append(c)
			elif String(q.name).begins_with("roof"): canvas_ = c.material_override.duplicate(); c.material_override = canvas_
		g.free(); pool = app.machines.mark(4, Color.WHITE); pool.reparent(self); pool.scale = Vector3.ONE * float(r.R.caravan.reach)
	var z: Dictionary = r.cart; wagon.visible = true; pool.visible = true; var up := Land.up(z.x, -z.d); wagon.position = Vector3(z.x, up, -z.d); wagon.rotation.y = PI - float(z.yaw); pool.position = Vector3(z.x, up + 0.034, -z.d)
	var ran := float(z.gone) - gone; gone = z.gone; for w: Node3D in wheels: w.rotate_x(ran / (CART * 0.48))
	for i in steps.size(): steps[i].visible = i == int(float(z.gone) / (CART * 1.35) * steps.size()) % steps.size()
	if ran > 0.0 and randf() < v * 5.0: app.fx.dust(wagon.position + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), 1, 0.7)
	canvas_.set_shader_parameter("dye", DYE[z.own] if z.own >= 0 else Color(0.52, 0.44, 0.31))
	var m: ShaderMaterial = pool.material_override; m.set_shader_parameter("col", Color(1.0, 0.80, 0.36, 0.8) if absf(z.take) < 0.02 else (Color(0.35, 0.68, 1.0, 0.9) if z.take > 0.0 else Color(1.0, 0.30, 0.14, 0.9))); m.set_shader_parameter("k", maxf(absf(z.take), 0.12))
var fleet := {} ## boat -> its node
func _fleet(v: float) -> void:
	var here := {}; app.crowd.riders.clear(); app.crowd.an.toil.clear(); _swim(v)
	for b: Dictionary in r.boats:
		here[b.id] = true
		if not fleet.has(b.id):
			var n := Node3D.new(); add_child(n); n.scale = Vector3.ONE * 0.95; var g: Node = load("res://assets/env/boat.glb").instantiate()
			for q in g.find_children("*", "MeshInstance3D", true, false): var c := MeshInstance3D.new(); c.mesh = q.mesh; var stuff := String(q.name).get_slice("_", 1); c.material_override = _stuff("cloth", 1) if stuff == "cloth" else _lit(stuff); n.add_child(c)
			g.free(); fleet[b.id] = n
		var o: Node3D = fleet[b.id]; var sway := Time.get_ticks_msec() * 0.001 + float(b.id); var lean := r.lie.slope + r.lie.bend * 0.5 * cos(float(b.x) * 0.5)
		o.position = Land.on(Vector3(b.x, 0.02 + 0.03 * sin(sway * 1.7), -b.d)); o.rotation = Vector3(0.025 * sin(sway * 1.3), atan2(-1.0, lean), 0.05 * sin(sway) + (0.07 * sin(sway * 7.0) if b.held > 0 else 0.0))
		_crew(b, o, sway)
		if b.held > 0:
			for i in r.n:
				if r.alive[i] and not r.foe[i] and r.kind[i] != Sim.Kind.PEASANT and r.kind[i] != Sim.Kind.ARCHER and r.kind[i] != Sim.Kind.CATAPULT and Vector2(r.x[i] - b.x, r.d[i] - b.d).length() < float(r.R.boats.reach): app.crowd.an.toil[i] = atan2(float(b.x) - r.x[i], r.d[i] - float(b.d))
		if v > 0.0 and randf() < v * 5.0: app.fx.wade(Vector3(b.x + randf_range(-0.5, 0.5), 0.0, -b.d + randf_range(-0.5, 0.5)), true)
		if b.held > 0 and randf() < v * 6.0: app.fx.chips(o.position + Vector3(randf_range(-0.4, 0.4), 0.5, randf_range(-0.4, 0.4)), 2, 0.6)
	for id: int in fleet.keys(): if not here.has(id): _founder(fleet[id]); fleet.erase(id)
const DECK := [Vector3(0.0, 0.34, -0.66), Vector3(0.06, 0.44, 0.52), Vector3(0.0, 0.36, 1.0)] ## where the two bowmen and the steersman stand aboard
var facing := {} ## boat -> where its bowmen look, turned gently
func _crew(b: Dictionary, o: Node3D, sway: float) -> void: ## they draw and loose with the arrows that really leave the boat
	var P := float(r.R.boats.period); var c := float(b.cd); var busy := c > 0.0; facing[b.id] = lerp_angle(float(facing.get(b.id, o.rotation.y + PI)), float(b.get("aim", 0.0)) if busy else o.rotation.y + PI, 0.12)
	for j in 3:
		var bow: bool = j < 2; var k := Sim.Kind.ARCHER if bow else Sim.Kind.PEASANT; var s := float(r.K[k].scale) * 1.04; var T := Transform3D(Basis(Vector3.UP, float(facing[b.id]) + (j - 0.5) * 0.10 if bow else o.rotation.y + PI).scaled(Vector3.ONE * s), o.transform * (DECK[j] as Vector3)); var at_ := sway + j * 0.7; var clip := "idle"
		if bow and busy: # the string is let go 0.45 s into the draw
			var u := 0.45 - c + j * -0.05 if c < 0.45 else 0.45 + P - c
			if u < 1.0: clip = "attack"; at_ = maxf(u, 0.0)
		app.crowd.riders.append([T, k, clip, at_, true])
var over_ := [] ## men who jumped from a boat that was taken: [from, which way, seconds, kind]
func _swim(v: float) -> void:
	for q: Array in over_:
		q[2] += v; var u: float = q[2] / 0.75; if u < 0.0: continue
		var p: Vector3 = q[0] + q[1] * u * 1.5; p.y += 2.2 * u - 2.7 * u * u; var s := float(r.K[q[3]].scale) * 1.04
		if u >= 1.0: app.fx.wade(Vector3(p.x, 0, p.z), true); app.fx.wade(Vector3(p.x + 0.1, 0, p.z), true); app.sfx.play("splash", -9.0, 1.3); continue
		app.crowd.riders.append([Transform3D(Basis(Vector3.UP, atan2(q[1].x, q[1].z)) * Basis(Vector3.RIGHT, u * 1.9) * Basis().scaled(Vector3.ONE * s), p), q[3], "hit", 0.2, true])
	over_ = over_.filter(func(q: Array) -> bool: return q[2] < 0.75)
func _founder(n: Node3D) -> void: ## stripped, or gone down the river: it heels over and slips under
	if absf(n.position.x) < r.HALF - 1.6: for j in 3: over_.append([n.transform * (DECK[j] as Vector3), (n.basis.x.normalized() * (1.0 if j % 2 else -1.0) + n.basis.z.normalized() * (j - 1) * 0.4), -0.12 * j, Sim.Kind.ARCHER if j < 2 else Sim.Kind.PEASANT])
	app.fx.chips(n.position + Vector3(0, 0.5, 0), 16, 1.2); app.fx.wade(Vector3(n.position.x, 0, n.position.z), true); var w := create_tween().set_parallel(); w.tween_property(n, "position:y", n.position.y - 1.6, 2.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE); w.tween_property(n, "rotation:z", 0.9, 2.0); w.chain().tween_callback(n.queue_free)
var stuffs := {}
func _stuff(k: String, s: int) -> Material:
	var key := k + str(s) if k in ["cloth", "roof"] else k
	if stuffs.has(key): return stuffs[key]
	var m: Material
	match k:
		"cloth": m = app.machines.mats.cloth.duplicate(); m.set_shader_parameter("dye", DYE[s] * (0.85 if s == 0 else 1.1)); m.set_shader_parameter("badge", 0.0)
		"roof": m = app.machines.mats.stone.duplicate(); m.albedo_color = Color(0.40, 0.66, 1.25) if s == 0 else Color(0.90, 0.36, 0.30)
		"straw": m = app.machines.mats.rope.duplicate(); m.albedo_color = Color(1.0, 0.80, 0.36)
		"ore": m = StandardMaterial3D.new(); m.albedo_color = Color(1.0, 0.72, 0.20); m.metallic = 0.25; m.roughness = 0.38; m.emission_enabled = true; m.emission = Color(0.8, 0.52, 0.10); m.emission_energy_multiplier = 0.10
		"hide": m = StandardMaterial3D.new(); m.albedo_color = Color(0.150, 0.095, 0.062); m.roughness = 0.86
		"ember": m = StandardMaterial3D.new(); m.albedo_color = Color(0.2, 0.05, 0.02); m.emission_enabled = true; m.emission = Color(1.0, 0.33, 0.06); m.emission_energy_multiplier = 1.6
		_: m = app.machines.mats[k]
	if r.land in BattleEnv.WINTERS and k != "ember": m = m.duplicate(); m.next_pass = _coat(0.0)
	stuffs[key] = m; return m
var shields := 0
func _end(won: bool) -> void:
	at = At.OVER; over = 0.0; _drop(); app.save.body.realm_seen = true
	if r.reign >= 0: prize = app.reign_over(won, r.clock()); fresh = false
	elif r.war != "": var w := Wars.settle(app.save.body, r); prize = w.gold; fresh = w.fresh; shields = w.shields
	var had: Dictionary = app.save.body.get("realm_won", {}); var name_ := Realm.record(r.land, r.brain.who, r.brain.level); 
	var free_: bool = r.reign < 0 and r.war == ""
	if free_: fresh = won and not had.has(name_); prize = Realm.prize(r.R, r.brain.who, won, fresh, r.clock(), r.brain.level)
	app.war.s.gold = int(app.war.s.gold) + prize; Merits.realm(app.save.body, won, r.kills, r.creed[0]); Merits.add(app.save.body, "burnt", r.scorched); Merits.add(app.save.body, "elites", r.elites)
	if won and free_: had[name_] = minf(float(had.get(name_, 9999.0)), r.clock()); app.save.body.realm_won = had
	app.save.body.erase("realm"); app._store(); app.sfx.song(""); app.sfx.play("win" if won else "lose"); app.sfx.play("cheer" if won else "fall"); app.crowd.an.cheer = won
	if r.why == "keep": var p := r.keep_at(1 if won else 0); app.fx.breach(Vector3(p.x, 0.3, -p.y)); app.sfx.play("breach"); jolt = 1.0; for q in 3: app.fx.event([Sim.Ev.BOOM, p.x + (q - 1) * 0.7, p.y, 0])
func _result() -> void: hud.visible = false; app.menus.realm_result(r, prize, fresh, shields)
func keep() -> void: snap = 0.0; if r.out == Realm.Out.RUN and not app.arg.has("tour"): app.save.body.realm = r.freeze(); app._store()
func pause() -> void: if at == At.PLAY: _drop(); at = At.PAUSE; hud.line_t = 0.0; hud.line.visible = false; hud.queue_redraw(); keep(); app.menus.realm_paused()
func resume() -> void: app.menus.close(); at = At.PLAY
func faster() -> void: speed = speed % 3 + 1; app.opt.speed = speed; app.save.body.settings = app.opt.duplicate(); app._store(); app.sfx.play("tap")

## A keep under attack shows it: smoke from three quarters down, fire on the roofs from a half, more of both the nearer it is to falling.
const HEARTHS := [Vector3(0.62, 1.05, 0.10), Vector3(-0.70, 0.95, -0.25), Vector3(0.05, 1.25, 0.0), Vector3(-0.35, 0.75, 0.55), Vector3(0.95, 0.8, 0.45)]
var glow := 0.0
func _burning(v: float) -> void:
	if v <= 0.0: return
	for s in 2: _wreck(s)
	var fx: Fx = app.fx; glow -= v
	for s in 2:
		var left: float = float(r.side[s].hp) / float(r.side[s].full); if left >= 0.75: continue
		var at_ := r.keep_at(s); var base := Vector3(at_.x, 0.0, -at_.y + (0.55 if s == 0 else 0.0)); var many := clampi(int((0.80 - left) * 7.0), 1, HEARTHS.size())
		for q in many:
			var p: Vector3 = base + HEARTHS[q]
			if randf() < v * 5.0: fx.add(p + Vector3(randf_range(-0.1, 0.1), 0.25, 0), Vector3(0.16, randf_range(0.7, 1.1), 0.0), randf_range(1.4, 2.0), 0.35, 1.1, Color(0.13, 0.12, 0.11, 0.42), Fx.SMOKE)
			if left < 0.5 and randf() < v * 8.0: fx.stand(p + Vector3(randf_range(-0.12, 0.12), -0.08, randf_range(-0.05, 0.08)), randf_range(0.35, 0.6), 0.7, randf_range(0.6, 1.0), Color(1, 1, 1, 1), Fx.FLAME, 0.0)
		if left < 0.5 and glow <= 0.0: fx.lamp(base + Vector3(0, 1.3, 0.3), Color(1.0, 0.42, 0.10), 2.8, 2.2, 0.4, 0.4)
	if glow <= 0.0: glow = 0.25
## What is struck off the walls lies at their foot, and goes back up when they are mended; while hands are at it a scaffold stands against them (PG-REQ-330).
const HEAP := 30
var wrecks := {} ## side -> [its stones, how many lie there, its scaffold]
func _wreck(s: int) -> void:
	var k := r.keep_at(s); var o := Vector3(k.x, 0.0, -k.y); var left: float = clampf(float(r.side[s].hp) / float(r.side[s].full), 0.0, 1.0); var many := int(ceilf((0.92 - left) / 0.92 * HEAP)) if left < 0.92 else 0
	if not wrecks.has(s):
		if many == 0: return
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = app.fx.rubble.mesh; mm.instance_count = HEAP; mm.visible_instance_count = 0; var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = _debris(); add_child(n)
		for i in HEAP: # the same stones in the same places every time
			var a := PI * 0.5 + (fposmod(i * 0.618, 1.0) - 0.5) * TAU * 0.66; var far := 1.0 + 0.16 * sin(i * 7.3); var z := lerpf(0.21, 0.09, fposmod(i * 0.382, 1.0)); # most of them on the side one looks from
			var p := Land.on(o + Vector3(cos(a) * 1.78 * far, 0.0, sin(a) * 1.30 * far)); mm.set_instance_transform(i, Transform3D(Basis(Vector3(sin(i), 1.0, cos(i)).normalized(), i * 1.7).scaled(Vector3(z, z * 0.75, z * 1.1)), p + Vector3(0, z * 0.3, 0)))
		wrecks[s] = [n, many, null]; mm.visible_instance_count = many
	var w: Array = wrecks[s]; var mm: MultiMesh = (w[0] as MultiMeshInstance3D).multimesh
	if many > int(w[1]): # it comes down with dust
		for i in range(int(w[1]), many): var p := mm.get_instance_transform(i).origin; app.fx.dust(p, 2, 1.0); app.fx.splinters(p + Vector3(0, 0.7, 0), Vector3(0, 0.3, 0.6), 3)
	if many != int(w[1]): w[1] = many; mm.visible_instance_count = many
	var busy := r.menders(s) > 0
	if busy and w[2] == null: w[2] = _scaffold(o)
	if w[2] != null: (w[2] as Node3D).visible = busy
func _debris() -> Material: ## broken stone, dull and dusty: never brighter than the wall it came from
	if not stuffs.has("debris"): var m := StandardMaterial3D.new(); m.albedo_color = Color(0.25, 0.23, 0.21); m.roughness = 0.95; m.cull_mode = BaseMaterial3D.CULL_DISABLED; stuffs["debris"] = m
	return stuffs["debris"]
func _scaffold(o: Vector3) -> Node3D: ## poles, two decks and a ladder on each side of the walls
	var all := Node3D.new(); add_child(all)
	for side: float in [-1.0, 1.0]:
		var n := Node3D.new(); all.add_child(n); n.position = Land.on(o + Vector3(side * 1.30, 0, 0.62)); n.rotation.y = side * 0.25
		var bars: Array = [] # [middle, size, lean]
		for x: float in [-0.42, 0.42]: for z: float in [-0.16, 0.16]: bars.append([Vector3(x, 0.62, z), Vector3(0.045, 1.24, 0.045), 0.0])
		for y: float in [0.52, 1.02]: bars.append([Vector3(0, y, 0), Vector3(1.0, 0.035, 0.24), 0.0]); bars.append([Vector3(0, y + 0.16, 0.17), Vector3(0.94, 0.025, 0.025), 0.0])
		bars.append([Vector3(0, 0.28, 0.17), Vector3(0.98, 0.03, 0.03), 0.52])
		for x: float in [0.52, 0.66]: bars.append([Vector3(x, 0.52, 0.20), Vector3(0.028, 1.06, 0.028), 0.0])
		for q in 6: bars.append([Vector3(0.59, 0.12 + q * 0.17, 0.20), Vector3(0.15, 0.022, 0.022), 0.0])
		for b: Array in bars: var c := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = b[1]; c.mesh = m; c.material_override = _lit("wood"); c.position = b[0]; c.rotation.z = b[2]; n.add_child(c)
	app.fx.dust(o + Vector3(0, 0, 0.9), 6, 1.0); return all
func _hammer(q: Dictionary, hit: float) -> void:
	for i: int in q.m:
		if not r.alive[i] or r.st[i] != Sim.St.ATTACK or r.st_t[i] < hit or r.st_t[i] >= hit + Sim.DT: continue
		var p := Vector3(r.x[i] + sin(r.yaw[i]) * 0.32, 0.34, -(r.d[i] - cos(r.yaw[i]) * 0.32)); app.fx.splinters(p, Vector3(0, 0.6, 0.4), 5); app.fx.dust(p, 1, 0.7)
		if q.side == 0: app.sfx.play("chop", -2.0, 0.85)
## A keep that is lived in: from the second age two fires burn before its gate, and a foundry at work smokes.
var ember := 0.0; var bowls := {}
func _bowls(at_: Vector3) -> void: ## iron fire bowls on three legs
	for x: float in [-1.45, 1.45]:
		var c := CylinderMesh.new(); c.top_radius = 0.15; c.bottom_radius = 0.07; c.height = 0.11; c.radial_segments = 10; c.rings = 1; var b := MeshInstance3D.new(); b.mesh = c; b.material_override = app.machines.mats.iron; add_child(b); b.position = Land.on(at_) + Vector3(x, 0.27, 0)
		for i in 3: var l := CylinderMesh.new(); l.top_radius = 0.014; l.bottom_radius = 0.014; l.height = 0.30; l.radial_segments = 4; l.rings = 1; var g := MeshInstance3D.new(); g.mesh = l; g.material_override = app.machines.mats.iron; b.add_child(g); var a := i * TAU / 3.0; g.position = Vector3(cos(a) * 0.12, -0.13, sin(a) * 0.12); g.rotation = Vector3(-sin(a) * 0.25, 0, cos(a) * 0.25)
## The night (PG-REQ-348): torches where we or he hold something, and nothing to be seen of him between them.
var murk := {}; var murk_t := 0.0; var beacons: Array = []; var stolen := -99.0; var gloom := false; var warned := false; var crept := false
func _night(v: float) -> void:
	gloom = (sky_of == "night" or sky_to == "night" and sky_k > 0.6) and r.lie != null and r.proven() and at != At.OVER
	if not gloom:
		if not murk.is_empty(): murk = {}; app.crowd.murk = murk
		for b: Array in beacons: app.fx.lamps.erase(b)
		beacons = []; return
	if not warned and r.clock() > 5.5: warned = true; hud.say(Tx.t("r_dark"), 5.0)
	if r.reign >= 0 and sky_of == "night": r.dark_from = 0.0
	if not crept and r.clock() > 20.0 and hud.line_t <= 0.0 and r.squads.any(func(q: Dictionary) -> bool: return q.side == 0 and not q.dead and q.get("dim", false) and q.get("hid", false)): crept = true; hud.say(Tx.t("r_creep"), 4.0)
	murk_t -= v; var near := r.fires().filter(func(f: Array) -> bool: return Rect2(-120, -120, hud.size.x + 240, hud.size.y + 240).has_point(hud.spot(f[0], f[1])))
	if murk_t <= 0.0:
		murk_t = 0.25; var was := murk; murk = r.unseen(); app.crowd.murk = murk
		for id: int in was: if not murk.has(id) and not r.squads[id].dead and r.clock() - stolen > 25.0 and r.centre(id) != Vector2.ZERO and r.centre(id).distance_to(r.keep_at(0)) < 11.0: stolen = r.clock(); var c := r.centre(id); hud.ping(c); app.sfx.play("dread", -6.0, 1.1); hud.say(Tx.t("r_stolen"), 2.6, true)
		for b: Array in beacons: app.fx.lamps.erase(b)
		beacons = []
		for f: Array in near:
			var big := float(f[2]) > 6.5; app.fx.lamp(Vector3(f[0], 2.3 if big else 1.2, -float(f[1]) + (1.7 if big else 0.5)), Color(1.0, 0.56, 0.22), float(f[2]) * (0.95 if big else 1.0), 11.0 if big else 6.5, 1e6, 0.10)
			if not app.fx.lamps.is_empty(): app.fx.lamps[-1][4] = 1.0; beacons.append(app.fx.lamps[-1])
	for f: Array in near: if f[2] < 6.5 and randf() < v * 8.0: for q in 2 if f[2] > 4.0 else 1: app.fx.stand(Land.on(Vector3(float(f[0]) + (0.95 if q == 0 else -0.95) * (1.0 if f[2] > 4.0 else 0.8), 0.25, -float(f[1]) + 0.25)), randf_range(0.3, 0.5), 0.34, randf_range(0.45, 0.65), Color.WHITE, Fx.FLAME, 0.0)
func _living(v: float) -> void:
	if v <= 0.0: return
	var fx: Fx = app.fx; ember -= v; var lit_ := ember <= 0.0
	if lit_: ember = 0.3
	for s in 2:
		if r.side[s].age < 2 or r.side[s].hp <= 0.0: continue
		var k := r.keep_at(s); var front := -1.0 if s == 0 else 1.0
		if not bowls.has(s): bowls[s] = true; _bowls(Vector3(k.x, 0.0, -k.y + front))
		for x: float in [-1.45, 1.45]:
			var p := Vector3(k.x + x, 0.30, -k.y + front)
			if randf() < v * 9.0: fx.stand(p + Vector3(randf_range(-0.03, 0.03), 0.0, 0.0), randf_range(0.3, 0.5), 0.30, randf_range(0.38, 0.55), Color.WHITE, Fx.FLAME, 0.0)
			if lit_: fx.lamp(p + Vector3(0, 0.5, 0), Color(1.0, 0.52, 0.16), 1.7, 1.3, 0.36, 0.4)
	for w: Array in works:
		if w[2] == "foundry" and w[1] >= 1.8 and randf() < v * 4.5: fx.add((w[0] as Node3D).to_global(Vector3(CHIMNEY.x, CHIMNEY.y, CHIMNEY.z)), Vector3(0.18, randf_range(0.5, 0.8), 0.05), randf_range(1.8, 2.6), 0.30, 1.15, Color(0.42, 0.40, 0.39, 0.75), Fx.SMOKE)
const CHIMNEY := Vector3(0.62, 1.55, -0.30)
const DYE := [Color(0.085, 0.145, 0.27), Color(0.30, 0.045, 0.035), Color(0.30, 0.28, 0.24)]
func _marks(_dt: float) -> void:
	for i in r.sites.size():
		var z: Dictionary = r.sites[i]; _fort(i, z); var m: ShaderMaterial = rings[i].material_override; var c := Color(0.35, 0.68, 1.0, 0.9) if z.take > 0.0 else Color(1.0, 0.30, 0.14, 0.9); if absf(z.take) < 0.02: c = Color(1.0, 0.80, 0.30, 0.95) if r.goal.type == "crown" and i == int(r.goal.at) else Color(0.9, 0.82, 0.62, 0.5)
		m.set_shader_parameter("col", c); m.set_shader_parameter("k", absf(z.take)); var n: Node3D = poles[i]; n.visible = z.own >= 0; rings[i].visible = not z.has("ash"); if z.has("ash"): _smoulder(z, _dt)
		if z.own >= 0: cloth[n].set_shader_parameter("dye", DYE[z.own])
	_cart(_dt); _fleet(_dt); _colours(_dt); _duty_mark(_dt); _stakes()
	for s in 2: # the ground a commander holds sway over
		if halos.size() <= s: var h: MeshInstance3D = app.machines.mark(4, Color(0.42, 0.70, 1.0, 0.55) if s == 0 else Color(1.0, 0.34, 0.16, 0.55)); h.reparent(self); h.scale = Vector3.ONE * float(r.R.lead.r); halos.append(h)
		var l := r.chief(s); halos[s].visible = l >= 0; if l >= 0: halos[s].position = Vector3(r.x[l], 0.032, -r.d[l])
	for i in maxi(r.spells.size(), warns.size()): # where an art is about to come down
		if i >= warns.size(): var w: MeshInstance3D = app.machines.mark(1, Color.WHITE); w.reparent(self); warns.append(w)
		warns[i].visible = i < r.spells.size(); if not warns[i].visible: continue
		var z: Dictionary = r.spells[i]; var P: Dictionary = z.get("P", r.R.arts[z.what]); var m: ShaderMaterial = warns[i].material_override; warns[i].position = Vector3(z.x, 0.04, -z.d); warns[i].scale = Vector3(P.r, 1, P.r) * 1.15
		m.set_shader_parameter("shape", 4 if z.what == "market" else 1); m.set_shader_parameter("col", ART_TINT[z.what] if z.s == 0 else Color(1.0, 0.22, 0.10)); m.set_shader_parameter("k", 1.0 - z.t / maxf(0.01, float(P.get("warn", r.R.arts.warn))) if z.n == int(P.beats) else 1.0)
		if z.what == "foundry" and z.t < 0.45 and _dt > 0.0: var u := float(z.t) / 0.45; var a := Vector3(z.x + 1.4 * u, 7.0 * u, -z.d - 1.2 * u); app.fx.stand(a, 0.22, 1.3, 1.7, Color.WHITE, Fx.FLAME, 0.0); app.fx.add(a, Vector3.ZERO, 0.45, 0.8, 0.25, Color(1.0, 0.55, 0.15, 0.9), Fx.GLOW, 1.0); app.fx.lamp(a, Color(1.0, 0.5, 0.15), 3.0, 2.0, 0.08)
	var on := held >= 0 or horn or skill != ""; spot.visible = on and hud.over(finger) in ["", "map"]
	if spot.visible: var g := goal(finger); var hot := aim(g); spot.position = Vector3(g.x, 0.035, -g.y); spot.scale = Vector3(0.8, 1, 0.8) if held >= 0 else Vector3(1.7, 1, 0.9); spot.material_override.set_shader_parameter("col", Color(1.0, 0.45, 0.12) if hot == "r_storm" else Color(0.30, 0.72, 1.0)); spot.material_override.set_shader_parameter("k", 0.3); if skill != "": spot.scale = Vector3(1, 1, 1) * float(r.R.arts[skill].r); spot.material_override.set_shader_parameter("col", ART_TINT[skill])
func _smoulder(z: Dictionary, v: float) -> void: ## a camp set alight burns on to the end of the war
	if v <= 0.0: return
	var o := Vector3(z.x, 0.0, -z.d)
	if randf() < v * 12.0: app.fx.stand(o + Vector3(randf_range(-0.7, 0.7), 0.0, randf_range(-0.6, 0.4)), randf_range(0.4, 0.8), 0.8, randf_range(0.8, 1.6), Color.WHITE, Fx.FLAME, 0.0)
	if randf() < v * 4.0: app.fx.add(o + Vector3(randf_range(-0.4, 0.4), 1.0, 0.0), Vector3(0.22, randf_range(0.8, 1.3), 0.0), randf_range(1.8, 2.8), 0.6, 2.2, Color(0.12, 0.11, 0.10, 0.45), Fx.SMOKE)
	if randf() < v * 4.0: app.fx.lamp(o + Vector3(0, 0.9, 0), Color(1.0, 0.48, 0.12), 3.6, 2.2, 0.5, 0.35)
func goal(p: Vector2) -> Vector2:
	var g: Vector2 = hud.place(p) if r.lie and not r is Tale and hud.over(p) == "map" else app.ground(p + Vector2(0, -60)); return Vector2(clampf(g.x, 0.3 - r.HALF, r.HALF - 0.3), clampf(g.y, 1.5, r.LONG - 1.5))
var halos: Array[MeshInstance3D] = []
const ART_TINT := {"tower": Color(0.40, 0.80, 1.0), "foundry": Color(1.0, 0.50, 0.12), "drill": Color(0.62, 0.66, 1.0), "market": Color(1.0, 0.82, 0.38)}
func aim(g: Vector2) -> String: ## what the order under the finger would mean
	if skill != "": return "r_art_" + skill
	if held >= 0 and r.squads[held].kind == Sim.Kind.PEASANT: var nd := r.node_near(g, 0); return "r_" + Realm.STOCK[r.nodes[nd].what] if nd >= 0 else "r_mend" if r.can_mend(0, g) else "r_fence" if r.can_fence(0, g) else "r_go"
	if held >= 0 and r.proven() and g.distance_to(r.keep_at(0)) < 3.0 and r.worn_out(r.squads[held]): return "r_rest"
	if g.distance_to(r.keep_at(1)) < 3.0: return "r_storm"
	if r.proven() and r.node_near(g, 1) >= 0 and not String(r.war) in (r.R.loot.never as Array): return "r_loot"
	if not r.cart.is_empty() and g.distance_to(Vector2(r.cart.x, r.cart.d)) < 1.2: return "r_cart"
	for z: Dictionary in r.sites: if g.distance_to(Vector2(z.x, z.d)) < 1.0 and not z.has("ash"): return "r_burn" if z.has("post") and r.goal.type == "raze" else "r_take"
	for z: Dictionary in r.tents: if g.distance_to(Vector2(z.x, z.d)) < 1.5 and r.hiring(z): return "r_hire"
	if r.lie and held >= 0 and r.squads[held].kind == Sim.Kind.ARCHER and r.lie.at(g.x, g.y) > 0.8 and not r.lie.closed(g.x, g.y): return "r_high"
	if held >= 0 and r.squads[held].kind in Realm.LOW and r.bush_at(g, -0.2) >= 0: return "r_hide"
	return "r_go"
func _drop() -> void: pans = false; held = -1; horn = false; skill = ""; index = -1; hud.pressed("")
func _unhandled_input(e: InputEvent) -> void:
	if at == At.OVER and over > 1.0 and over < 3.0 and e is InputEventScreenTouch and e.pressed: over = 2.99; return
	if at != At.PLAY: return
	if e is InputEventScreenTouch:
		if e.pressed and index < 0: index = e.index; _press(e.position)
		elif not e.pressed and e.index == index: index = -1; _release(e.position)
	elif e is InputEventScreenDrag and e.index == index:
		if pans: to_ = (mid if to_ == Vector2.INF else to_) + Vector2(finger.x - e.position.x, e.position.y - finger.y) * 2.0 * tall / _vs().y
		finger = e.position
		if hud.down == "map" and r.lie and not r is Tale: look_at_(hud.place(finger))
func _press(p: Vector2) -> void:
	finger = p; grab = p; var what := hud.over(p); hud.pressed(what)
	if what == "all": horn = true; app.sfx.play("pick"); return
	if what.begins_with("art_"): if r.why_not_cast(0, what.trim_prefix("art_")) == "": skill = what.trim_prefix("art_"); app.sfx.play("pick")
	if what == "map": look_at_(hud.place(p)); return
	roam = true
	if what.begins_with("far_"): held = int(what.trim_prefix("far_")); roam = false; app.sfx.play("pick"); return
	if what != "": return
	var q := r.squad_near(app.ground(p), 0, 0.85)
	if q >= 0: held = q; app.sfx.play("pick")
	elif r.lie: pans = true
func _release(p: Vector2) -> void:
	finger = p; var what := hud.over(p); var was := hud.down; var tap := p.distance_to(grab) < 40.0
	if was == "map": _drop(); return
	if what == "map" and (horn or skill != "" or held >= 0): what = "" # an order can be given on the small map too
	if horn:
		if what == "": r.send_all(0, goal(p)); app.sfx.play("horn", -4.0); Platform.vibrate(20)
		elif tap: r.send_all(0, r.keep_at(0) + Vector2(0, 2.2)); app.sfx.play("horn", -6.0, 0.85); hud.say(Tx.t("r_home"), 1.4)
	elif skill != "":
		if what == "": _said(r.cast(0, skill, goal(p)), "pick"); Platform.vibrate(20)
		elif tap: hud.say(Tx.t("r_art_" + skill) + "：" + Tx.t("r_art_" + skill + "_d"), 2.8)
	elif held >= 0:
		if tap and was.begins_with("far_"): look_at_(r.centre(held)); app.sfx.play("tap")
		elif tap:
			var k: String = Realm.kind_name(r.squads[held].kind); hud.say(Tx.t("r_" + k) + "：" + Tx.t("r_" + k + "_d"), 2.4)
		elif what == "": _said(r.send(held, goal(p)), "place")
	elif was != "" and was == what:
		if was == "post": hud.reading = true; hud.choosing = false; app.sfx.play("tap")
		elif was.begins_with("news_"): _said(r.take_news(0, int(was.trim_prefix("news_"))), "merge")
		elif was == "rise": hud.reading = false; hud.choosing = not hud.choosing and not r.ladder(0).is_empty() and r.side[0].rise.is_empty(); app.sfx.play("tap")
		elif was.begins_with("mark_"):
			_said(r.rise(0, was.trim_prefix("mark_")), "place"); hud.choosing = r.side[0].rise.is_empty()
		elif was.begins_with("art_"): _said("cool", "")
		elif was.begins_with("safe_"):
			if r.shelter(0, int(was.trim_prefix("safe_"))) > 0: app.sfx.play("horn", -4.0, 1.3); hud.say(Tx.t("r_safe_done"), 2.2); hud.woe_t = 0.0
		elif was.begins_with("fort_"): _said(r.fort(0, int(was.trim_prefix("fort_"))), "place")
		elif was.begins_with("buy_"): _said(r.trade(0, int(was.trim_prefix("buy_"))), "pick")
		else: _said(r.train(0, was), "card")
	elif was == "" and (hud.choosing or hud.reading): hud.choosing = false; hud.reading = false
	_drop()
func _said(no: String, good: String) -> void: ## an order was carried out, or why not
	if no == "": app.sfx.play(good, -3.0); Platform.vibrate(12)
	else: app.sfx.play("deny"); hud.say(Tx.t("r_no_" + no), 1.5, true)
