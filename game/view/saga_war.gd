class_name SagaWar extends CampWar
## A chapter of the campaign on the screen (PG-REQ-372 to 375): the captains in their own bodies, the eye that goes to a duel, and what is said.
var s: Saga; var was := 0.0; var aim := 0.0; var fast := 1 ## how fast the time went before a duel, in which there must be time to read the man
func _init(a: Node, c: Saga) -> void: super(a, c); s = c
func _ready() -> void:
	for w: String in s.S.chapters[s.chap].get("on_field", s.S.chapters[s.chap].cast): var D: Dictionary = s.S.officers[w]; app.crowd.guest(D.pic, D.moves)
	super(); _bodies()
func _exit_tree() -> void: app.crowd.an.skin.clear(); super()
func _face() -> CampHud: return SagaHud.new(self)
func _result() -> void: app.menus.saga_result(s)
func _told(won: bool) -> void: app.saga_told(s, won)
func keep() -> void: snap = 0.0; if r.out == Camp.Out.RUN: app.save.body.saga_on = r.freeze(); app._store()
func _bodies() -> void:
	var l: Dictionary = app.crowd.an.skin; l.clear()
	for w: String in s.officers:
		var i: int = s.officers[w].i; if i < 0 or s.kind[i] != Sim.Kind.GENERAL: continue
		var D: Dictionary = s.S.officers[w]; var k: int = app.crowd.guest(D.pic, D.moves); l[i] = {"kind": k, "scale": float(D.scale), "contact": float(app.crowd.assets[k].clips.attack.events.contact), "own": float(s.K[Sim.Kind.GENERAL].contact), "pace": s._pace(i, s.squads[s.officers[w].id]), "pass": s.passing() and w in [s.duel.m, s.duel.h]}
func _process(dt: float) -> void:
	_bodies(); if aim > 0.0: tall = lerpf(tall, aim, minf(1.0, dt * 4.0)); if absf(tall - aim) < 0.2: aim = 0.0
	super(dt); _mark()
	if not s.duel.is_empty() and at == At.PLAY and down.is_empty(): to_ = Vector2(s.duel.x, s.duel.d + (0.4 if _vs().y > _vs().x else 1.5))
var due := false ## a new scene has begun: it is written down, so that a defeat does not send him back to the first
func _mark() -> void:
	if not due or at != At.PLAY or s.out != Camp.Out.RUN or not s.duel.is_empty(): return
	due = false; app.save.body.saga_mark = {"id": s.chap, "goal": s.goal, "text": s.freeze()}; app._store()
func zoom(k: float, about: Vector2) -> void: aim = 0.0; super(k, about)
func choose(l: Array) -> void: super(l.filter(func(id: int) -> bool: return _mine(id) or s.squads[id].own != 0))
func _hand_over() -> void: ## who now keeps his post leaves the hand; when one squad alone is ours it is taken up at once
	sel = sel.filter(_mine); var l: Array = s.squads_of(0, true).filter(_mine)
	if sel.is_empty() and l.size() == 1: choose(l)
func _mine(id: int) -> bool: return not s.apart_(id) ## a finger on a captain who keeps his own post means the ground he stands on
func tap(p: Vector2) -> void:
	var h := hud as SagaHud; if h.hush(p): return
	super(p)
func _note(e: Dictionary) -> void:
	var h := hud as SagaHud; var name_ := Tx.t("who_" + String(e.who)) if e.has("who") else ""
	match String(e.type):
		"say": h.hear(e.who, e.t)
		"goal": hud.ping(s.goal_at if s.goal_at != Vector2.INF else s.map.starts[0]); app.sfx.play("place"); _hand_over(); due = not s.goal.ends_with("_g1")
		"look": go(Vector2(e.x, e.d)); hud.ping(Vector2(e.x, e.d)); app.sfx.play("horn", -2.0, 0.8)
		"earned": hud.say(Tx.t("sa_feat", Tx.t("saga_f_" + String(e.id))), 4.0); app.sfx.play("merge")
		"duel": sel = []; pick = {}; lay(""); was = tall; fast = speed; speed = 1; h.said.clear(); aim = 11.0 if _vs().x > _vs().y else 13.0; go(Vector2(e.x, e.d)); hud.say(Tx.t("du_begins", [Tx.t("who_" + String(e.m)), Tx.t("who_" + String(e.h))]), 2.4); app.sfx.play("horn", -2.0); Platform.vibrate(40)
		"joined": hud.say(Tx.t("du_joined", name_), 2.0); app.sfx.play("horn", -4.0, 1.15)
		"bout":
			h.struck(int(e.k)); app.fx.chips(Vector3(e.x, 0.8, -float(e.d)), 14, 1.3); app.sfx.play("breach" if int(e.k) != 0 else "place", -8.0); if app.opt.shake: jolt = 0.7 if int(e.k) != 0 else 0.35
			Platform.vibrate(25)
		"parted": speed = maxi(speed, fast); aim = was if was > 0.0 else 21.0; if at == At.PLAY and s.out == Camp.Out.RUN: hud.say(Tx.t("du_parted"), 1.4)
		"slain": hud.say(Tx.t("sa_slain", name_), 3.5); app.sfx.play("cheer"); jolt = 0.8 * float(app.opt.shake)
		"wounded": hud.say(Tx.t("sa_wounded", name_), 3.5, true); app.sfx.play("horn", -4.0, 0.75)
		"risen": hud.say(Tx.t("sa_risen", name_), 2.4); app.sfx.play("merge")
		"plan": hud.say(Tx.t("sa_plan", Tx.t("pl_" + String(e.k))), 4.0); app.sfx.play("merge")
		"guise": hud.say(Tx.t("pl_guise_on"), 2.6); app.sfx.play("place")
		"bared": hud.say(Tx.t("pl_bared"), 2.2); app.sfx.play("horn", -4.0, 1.1)
		"fled": h.said.clear(); hud.say(Tx.t("sa_fled", name_), 3.5); app.sfx.play("cheer")
		"feat":
			var o := Vector3(e.x, 0.3, -float(e.d)); app.fx.billow(o, 10, 1.6, 1.2, Color(0.62, 0.55, 0.44, 0.6), 0.7); app.fx.chips(o + Vector3(0, 0.5, 0), 18, 1.6); app.sfx.play("horn" if e.kind != "sweep" else "breach", -5.0, 0.9); if int(e.own) == 0: hud.say(name_ + "：" + Tx.t("feat_" + String(e.who)), 1.8); Platform.vibrate(30)
		_: super(e)
func probe() -> Dictionary: ## for the browser tests
	var vs := _vs(); var l := {}; for w: String in s.officers: if s.here(w): var p := spot(s.at_of(w), 0.5); var m: Vector2 = hud.small.position + hud.small.at(s.at_of(w)); l[w] = [s.officers[w].id, snappedf(s.part(w), 0.01), snappedf(p.x / vs.x, 0.001), snappedf(p.y / vs.y, 0.001), snappedf(m.x / vs.x, 0.001), snappedf(m.y / vs.y, 0.001), s.officers[w].state]
	var g: Vector2 = hud.small.position + hud.small.at(s.goal_at if s.goal_at != Vector2.INF else s.map.starts[0]); return {"at": [snappedf(g.x / vs.x, 0.001), snappedf(g.y / vs.y, 0.001)], "goal": s.goal, "duel": {"t": s.duel.t, "tell": s.duel.tell, "his": s.duel.his, "n": s.duel.n, "help": s.duel.help.size()} if not s.duel.is_empty() else {}, "men": l, "feats": s.feats.keys(), "said": (hud as SagaHud).said.size()}
