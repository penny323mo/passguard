extends SceneTree
## The strategy mode through its own screen: every order is given by a finger, the war is kept and taken up again, and it ends on a page.
var fails := 0; var total := 0
func ok(id: String, c: bool, note := "") -> void: total += 1; fails += int(not c); print("PASS " if c else "FAIL ", id, "  " + note if note else "")
func _initialize() -> void: run.call_deferred()
func touch(a: Arena, p: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = 0; e.position = p; e.pressed = down; a._unhandled_input(e)
func drag(a: Arena, from: Vector2, to: Vector2) -> void: touch(a, from, true); var e := InputEventScreenDrag.new(); e.index = 0; e.position = to; a._unhandled_input(e); touch(a, to, false)
func tap(a: Arena, p: Vector2) -> void: touch(a, p, true); touch(a, p, false)
func on_field(a: Arena, x: float, d: float) -> Vector2: return a.hud.spot(x, d) + Vector2(0, 60)
func step(a: Arena, secs: float) -> void: for q in int(secs * 60): if a.r.out == Realm.Out.RUN: a._step()
func run() -> void:
	var app: Node = load("res://main.tscn").instantiate(); root.add_child(app); await process_frame; app.set_process(false); app.save = SaveData.new(); app.open_war()
	app.go_realms(); await process_frame; app.go_realm("wall"); await process_frame; var a: Arena = app.arena; a.set_process(false); var r := a.r; r.brain.next = 1e9 # the computer sits still: this is about the screen
	ok("REQ-178-opens", a.at == Arena.At.PLAY and r.brain.who == "wall" and a.hud.taught == 0)
	tap(a, a.hud.card(0).get_center()); ok("REQ-178-card-trains", r.waiting(0, "peasant") == 1, str(r.side[0].stock)); tap(a, a.hud.card(6).get_center()); ok("REQ-178-shut-card-refused", r.waiting(0) == 1)
	step(a, 0.5); a.hud._teach(); ok("REQ-179-lesson-moves-on", a.hud.taught == 1)
	var army := -1; for i in r.squads.size(): if r.squads[i].side == 0 and r.squads[i].kind == Sim.Kind.LIGHT: army = i
	var bd: RealmHud.Badges = a.hud.get_children().filter(func(q: Node) -> bool: return q is RealmHud.Badges)[0]; bd._process(0.1); var armed := 0
	for q: Dictionary in r.squads: armed += int(not q.dead and q.kind != Sim.Kind.PEASANT)
	ok("REQ-198-a-badge-for-every-squad", bd.at.size() == armed and armed > 0, "%d %d" % [bd.at.size(), armed])
	var lb: Rect2 = a.hud.life(1); ok("REQ-234-no-badge-under-the-bar", not lb.has_point(bd.clear(lb.get_center())) and bd.clear(Vector2(600, 1500)) == Vector2(600, 1500), str(bd.clear(lb.get_center())))
	ok("REQ-232-the-count-stands-aside", a.hud.streak.corner.is_finite() and a.hud.streak.corner.y < a.hud.size.y * 0.2 and a.hud.streak.corner.x < a.hud.size.x * 0.2, str(a.hud.streak.corner))
	var c := r.centre(army); touch(a, app.cam.unproject_position(Vector3(c.x, 0, -c.y)), true); var got := a.held; a._drop(); ok("REQ-178-finger-finds-squad", got >= 0, str(got))
	a.held = army; a.index = 0; a.grab = Vector2.ZERO; touch(a, on_field(a, 0.0, 14.0), false); step(a, 20.0); var z: Dictionary = r.sites[1]; ok("REQ-178-drag-takes-ring", z.own == 0, "%s at %s" % [z.own, r.centre(army)]); ok("REQ-178-standard-shown", true if z.own != 0 else (func() -> bool: a._marks(0.0); return a.poles[1].visible).call())
	r.side[0].stock = [900.0, 900.0, 900.0]; tap(a, a.hud.medal(false).get_center()); ok("REQ-178-age-page", a.hud.choosing); tap(a, a.hud.choice(1).get_center()); ok("REQ-178-landmark-begun", not a.hud.choosing and r.side[0].rise.get("mark", "") == "market", str(r.side[0].rise))
	drag(a, a.hud.medal(true).get_center(), on_field(a, 2.0, 6.0)); var sent := 0
	for q: Dictionary in r.squads: if not q.dead and q.side == 0 and q.kind != Sim.Kind.PEASANT and Vector2(q.gx, q.gd).distance_to(Vector2(2.0, 6.0)) < 2.0: sent += 1
	ok("REQ-178-horn-sends-army", sent > 0, str(sent)); step(a, 45.0); ok("REQ-178-landmark-stands", r.side[0].age == 2 and a.works.size() >= 1, "age %d, %d works" % [r.side[0].age, a.works.size()])
	a.pause(); var kept: String = app.save.body.get("realm", ""); var was := str(r.state_hash()); ok("REQ-180-pause-keeps", a.at == Arena.At.PAUSE and kept != ""); var env := SaveData.load_from(app.save.envelope()); ok("REQ-180-save-file-holds-it", env.body.get("realm", "") == kept)
	app.go_title(); ok("REQ-180-leaves-clean", app.arena == null and not app.crowd.mixed); app.go_realm("", kept); a = app.arena; a.set_process(false); r = a.r; r.brain.next = 1e9; ok("REQ-180-same-war", str(r.state_hash()) == was and r.brain.who == "wall" and a.works.size() == r.side[0].marks.size() + r.side[1].marks.size())
	r.side[1].hp = 0.5; r.muster(0, Sim.Kind.GIANT)
	for i in r.n: if r.alive[i] and r.foe[i] == 0 and r.kind[i] == Sim.Kind.GIANT: r.x[i] = 0.0; r.d[i] = r.keep_at(1).y - 1.1; r.px[i] = r.x[i]; r.pd[i] = r.d[i]
	r.send_all(0, Vector2(0, 25.0)); step(a, 20.0); ok("REQ-181-keep-falls", a.at == Arena.At.OVER and r.out == Realm.Out.WIN, "%s %s hp %s" % [r.out, r.why, r.side[1].hp]); a._result(); ok("REQ-181-page-and-record", app.menus.get_child_count() > 0 and not a.hud.visible and app.save.body.get("realm_won", {}).has("wall") and not app.save.body.has("realm"))
	ok("REQ-183-first-win-pays", a.fresh and a.prize == 400, str(a.prize)); app.go_realm("rush"); a = app.arena; a.set_process(false); a.r.side[0].hp = 0.0; a.r.why = "keep"; a.r.side[1].age = 2; ok("REQ-183-advice", a.r.advice() == "age"); a._end(false); a._result(); ok("REQ-181-defeat-page", app.menus.get_child_count() > 0)
	ok("REQ-183-prize", Realm.prize(r.R, "wall", true, true, 400.0) == 400 and Realm.prize(r.R, "rush", true, false, 400.0) == 120 and Realm.prize(r.R, "rush", false, false, 400.0) == 30 and Realm.prize(r.R, "rush", false, false, 60.0) == 0)
	var one := SaveData.new(); var two := SaveData.new(); one.body.realm_won = {"wall": 500.0}; two.body.realm_won = {"wall": 450.0, "rush": 300.0}; one.body.runs = {"tier": 3, "won": 2, "best": 5, "daily": ""}; two.body.runs = {"tier": 1, "won": 4, "best": 1, "daily": ""}; var both := SaveData.merge(one, two); ok("REQ-183-records-survive-a-merge", both.body.realm_won == {"wall": 450.0, "rush": 300.0} and both.body.runs.tier == 3 and both.body.runs.won == 4, str(both.body.get("realm_won")))
	app.go_realm("wall"); a = app.arena; a.set_process(false); var early := a._air(0); var fight := a._air(20); var lull := a._air(0); a.calm = 20.0; var after := a._air(0); a.r.side[1].hp = 100.0; ok("REQ-184-music-follows-the-war", [early, fight, lull, after, a._air(0)] == ["battle", "siege", "siege", "battle", "boss"], str([early, fight, lull, after]))
	for n: String in Arena.TOIL: ok("REQ-184-tool-heard-%s" % n, app.sfx.bank[n].size() == 3)
	a = null; app.go_realm("wall"); a = app.arena; a.set_process(false); r = a.r; r.brain.next = 1e9; r.sites[2].own = 0; r.sites[2].take = 1.0; var had0: float = r.side[0].mined; var shown := [0]; step(a, 12.0); for e: Array in a.hud.gains.up: shown[0] += e[2]
	ok("REQ-184-income-is-shown-true", shown[0] > 0 and a.hud.gains.up.any(func(e: Array) -> bool: return e[1] == Realm.Res.GOLD) and shown[0] <= r.side[0].mined - had0 + 12.0 * 0.9 + 6.0, "shown %d mined %.1f" % [shown[0], r.side[0].mined - had0])
	app.go_realms(); app.go_realm("rush", "", "ford"); a = app.arena; a.set_process(false); ok("REQ-186-the-ford-opens", app.env.scene == "ford" and a.r.land == "ford" and a.rings.size() == 2)
	a.r.out = Realm.Out.WIN; a.r.why = "keep"; a._end(true); ok("REQ-186-its-own-record", app.save.body.realm_won.has("ford:rush")); a._result()
	app.save.body.realm = "bm90IGEgd2Fy"; app.go_realm("", app.save.body.realm); ok("REQ-186-a-war-of-old-rules-is-let-go", app.arena == null and not app.save.body.has("realm"))
	app.go_realm("wall", "", "vale", 0); a = app.arena; a.set_process(false); ok("REQ-188-easy-is-kept-and-used", a.r.brain.level == 0); a.r.out = Realm.Out.WIN; a.r.why = "keep"; a._end(true); ok("REQ-188-easy-pays-half-and-has-its-own-record", a.prize == 300 and app.save.body.realm_won.has("wall@0"), str(a.prize))
	app.go_realms(); for lf: int in Menus.RULES.size(): app.menus.realm_book(app.go_realms, lf); ok("REQ-193-rules-page-has-every-line-%d" % lf, app.menus.box.find_children("*", "Label", true, false).size() >= Menus.RULES[lf].size() * 2 - 1 and app.menus.box.find_children("*", "Label", true, false).all(func(l: Label) -> bool: return not l.text.begins_with("rb_")))
	 app.menus.back.call(); ok("REQ-193-and-leads-back", app.menus.box != null)
	app.go_realm("wall", "", "vale"); ok("REQ-194-each-foe-has-his-weather", app.env.mood == "rain" and app.sfx.raining); app.go_realm("boom", "", "vale"); ok("REQ-194-and-it-clears", app.env.mood == "day" and not app.sfx.raining)
	app.save.body.wars = {}; app.go_realms(); await process_frame; var marks_: Array = app.menus.find_children("*", "BaseButton", true, false).filter(func(q: Node) -> bool: return q is Menus.WarMark); ok("REQ-243-the-road-shows-five", marks_.size() == 5 and not marks_[0].disabled and marks_[1].disabled)
	app.go_war("V3"); ok("REQ-243-shut-is-shut", app.arena == null); app.go_war_page("V1"); app.go_war("V1"); a = app.arena; a.set_process(false); ok("REQ-243-opens-its-field", a.r.war == "V1" and app.env.mood == "day" and a.hud._aim_line() != ""); a.pause(); a.resume(); var n_: int = app.save.body.realm_won.size(); a.r._end(0, "keep"); a._end(true); a._result(); ok("REQ-243-won-by-screen", a.shields == 7 and app.save.body.wars == {"V1": 7} and a.fresh and app.save.body.realm_won.size() == n_)
	app.go_title(); app.start_stage("A01"); ok("REQ-194-the-campaign-keeps-its-own", app.env.mood == BattleEnv.hour("A01"))
	app.go_reign(); app.reign_begin(); app.reign_fight(); a = app.arena; a.set_process(false); ok("REQ-195-first-war", a.r.reign == 0 and a.r.brain.who == "rush"); a.pause(); ok("REQ-195-is-kept", Realm.thaw(app.save.body.realm, app._realm_conf()).reign == 0); app.go_reign(); app.go_realm("", app.save.body.realm); a = app.arena; a.set_process(false)
	var won_: int = app.save.body.realm_won.size(); a.r.out = Realm.Out.WIN; a.r.why = "keep"; a._end(true); a._result(); ok("REQ-195-pays-and-offers", a.prize == 60 and app.save.body.reign.offer.size() == 3 and app.save.body.realm_won.size() == won_)
	app.go_reign(); app.reign_take(2); ok("REQ-195-taken", app.save.body.reign.gifts.size() == 1); app.save.body.reign.end = "won"; app.go_reign(); app.reign_close(); ok("REQ-195-closed", not app.save.body.has("reign") and app.save.body.reigns == 1)
	app.go_realm("boom", "", "snow"); ok("REQ-204-the-snow-opens", app.env.scene == "snow" and app.arena.rings.size() == 4 and app.env.rain.visible and not app.sfx.raining); app.go_realm("boom", "", "vale"); ok("REQ-204-and-no-snow-elsewhere", not app.env.rain.visible)
	for w: Dictionary in Wars.all(app._realm_conf()): if not app.save.body.get("wars") is Dictionary: app.save.body.wars = {}
	for w: Dictionary in Wars.all(app._realm_conf()): app.save.body.wars[w.id] = 1
	app.go_war("M1"); for q in 6: await process_frame
	var op: Arena = app.arena; var was_: Vector2 = op.mid; var fing := func(at__: Vector2, down_: bool) -> void: var ev := InputEventScreenTouch.new(); ev.index = 0; ev.position = at__; ev.pressed = down_; op._unhandled_input(ev)
	var bare := Vector2(op.hud.size.x * 0.5, op.hud.size.y * 0.45); fing.call(bare, true); var dr := InputEventScreenDrag.new(); dr.index = 0; dr.position = bare + Vector2(0, 400); op._unhandled_input(dr); for q in 40: await process_frame
	fing.call(dr.position, false); ok("REQ-278-the-finger-moves-the-country", op.mid.y > was_.y + 1.0, "%s %s" % [was_, op.mid])
	var tip: Vector2 = op.hud.on_map(Vector2(9, 25)); fing.call(tip, true); fing.call(tip, false); for q in 60: await process_frame
	var seen_: Vector2 = app.ground(op.hud.size * 0.5); ok("REQ-278-the-small-map-leads-there", seen_.distance_to(Vector2(9, 25)) < 5.0, str(seen_))
	var sq := -1; for q in op.r.squads.size(): if op.r.squads[q].side == 0 and op.r.squads[q].kind == Sim.Kind.LIGHT: sq = q
	op.held = sq; op.grab = Vector2.ZERO; op.finger = tip; op._release(tip); ok("REQ-278-an-order-on-the-small-map", Vector2(op.r.squads[sq].gx, op.r.squads[sq].gd).distance_to(Vector2(9, 25)) < 1.0, str(op.r.squads[sq]))
	ok("REQ-285-no-water-on-dry-land", not op.wet(Vector2(0, 19)) and not op.wet(op.r.keep_at(0)))
	op._drop(); op.r.squads[sq].gx = 0.0; op.look_at_(Vector2(0, 33), true); op.to_ = op.mid; for q in 3: await process_frame
	var mark_: Vector2 = op.hud.afar.at.get(sq, Vector2.ZERO); ok("REQ-283-a-squad-off-the-screen-is-at-its-edge", mark_ != Vector2.ZERO and op.hud.over(mark_) == "far_%d" % sq and op.hud.over(mark_) != "map", str(mark_))
	op._press(mark_); var there: Vector2 = op.hud.size * 0.5; op._release(there); var g_: Vector2 = app.ground(there + Vector2(0, -60)); ok("REQ-283-dragged-it-takes-an-order", Vector2(op.r.squads[sq].gx, op.r.squads[sq].gd).distance_to(g_) < 1.0)
	op._press(mark_); op._release(mark_); ok("REQ-283-touched-it-is-gone-to", op.to_.distance_to(op.mid) > 0.5 and op.held < 0); op._note({"type": "struck", "side": 0}); ok("REQ-283-the-small-map-warns", op.hud.pings.size() == 1)
	op.held = op.r.muster(0, Sim.Kind.ARCHER); ok("REQ-278-a-height-is-told", op.aim(Vector2(1.5, 21.5)) == "r_high" and op.aim(Vector2(-6, 9)) != "r_high", op.aim(Vector2(1.5, 21.5)))
	app.go_title(); app.start_stage("B04"); var bs: Sim = app.b.sim; ok("REQ-209-a-bridge", app.env.scene == "bridge" and bs.brink)
	for i in 40: app.b.step()
	bs.events.clear(); var k0 := bs.kills; var edge: int = bs.spawn(Sim.Kind.AXE, true, -1.6, 8.0, -1, 0); var middle: int = bs.spawn(Sim.Kind.AXE, true, 0.0, 8.0, -1, 0); var big: int = bs.spawn(Sim.Kind.GIANT, true, 1.8, 8.0, -1, 0); var ashore: int = bs.spawn(Sim.Kind.AXE, true, -1.6, 4.0, -1, 0)
	bs.cmd_tornado(0); bs.cmd_tornado(2); bs.cmd_tornado(3); bs.cmd_tornado(4)
	var splashes := 0
	for i in 160:
		bs.step()
		for e: Array in bs.events: splashes += int(e[0] == Sim.Ev.PLUNGE and absf(e[1]) > 3.0)
		bs.events.clear()
	ok("REQ-210-over-the-edge", bs.sunk[edge] == 1 and not bs.alive[edge] and splashes == 1 and bs.kills > k0); ok("REQ-210-the-middle-and-the-big-stand", bs.sunk[middle] == 0 and bs.sunk[big] == 0 and bs.alive[big] == 1); ok("REQ-210-not-on-land", bs.sunk[ashore] == 0)
	app.go_title(); app.start_stage("B05"); ok("REQ-210-only-on-the-bridge", not app.b.sim.brink)
	var low: Vector4 = CrowdR3.below(Vector3(0, 12, 0), Vector3(4, -4, -8)); ok("REQ-210-seen-under-water", is_equal_approx(low.x, 3.0) and is_equal_approx(low.w, 0.75))
	for id: String in ["A06", "C06"]:
		app.go_title(); app.start_stage(id); var war: bool = id[0] == "C"; ok("REQ-211-the-last-city-burns-" + id, app.env.scene == "ruin" and app.env.heaps.size() >= 3 and app.env.blazes.att.all(func(q: Node3D) -> bool: return q.visible == war) and app.env.blazes.def.all(func(q: Node3D) -> bool: return q.visible != war))
	var ears := Sfx.new(); root.add_child(ears); ears.play("boom"); var low_ := ears.duck; for q in 30: ears._process(0.05)
	ok("REQ-216-the-music-makes-room", low_ == 5.0 and ears.duck == 0.0 and is_equal_approx(ears.music.volume_db, ears.level) and (ears.bank.boom[0] as AudioStreamWAV).stereo and ears.pool.size() == 28); ears.queue_free()
	ok("REQ-214-evening-in-the-stone-city", BattleEnv.fit("fort", "dusk") == "eve" and BattleEnv.MOODS.has("eve") and BattleEnv.LIFT.has("eve") and BattleEnv.fit("forest", "dusk") == "dusk")
	app.go_title(); app.start_stage("C03"); ok("REQ-207-winter-on-the-road", app.env.scene == "pine" and app.env.rain.visible and app.env.mood != "rain" and BattleEnv.fit("pine", "rain") == "day" and BattleEnv.fit("forest", "rain") == "rain")
	for w: String in ["huo", "yue", "su"]:
		app.b.sim.events.clear(); if w == "huo": app.b.sim.cmd_mend(true, 0.1)
		elif w == "yue": app.b.sim.cmd_dread(false, 1.0)
		else: app.b.sim.cmd_rain(2, true)
		var had: int = app.fx.P.size(); var e: Array = app.b.sim.events[0]; app.fx.event(e); ok("REQ-208-a-skill-is-seen-" + w, e[0] == Sim.Ev.ART and e[3] == w and app.fx.P.size() > had + 5)
	var sk := Streak.new(); var named := []; sk.rank.connect(func(n: int) -> void: named.append(n)); for i in 7: sk.fell(Vector2(100, 100))
	ok("REQ-199-few-are-not-counted-aloud", sk.fade == 0.0 and named.is_empty()); for i in 12: sk.fell(Vector2(100, 100))
	ok("REQ-199-names-are-earned", sk.shown == 19 and named == [1, 2]); sk._process(2.0); sk.fell(Vector2.ZERO); ok("REQ-199-a-pause-ends-it", sk.count == 1 and sk.step == 0 and sk.title == 2); sk.free()
	print("ARENA %d passed, %d failed" % [total - fails, fails]); quit(int(fails > 0))
