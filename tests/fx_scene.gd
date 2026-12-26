extends SceneTree
## FX-01 on one picture: a general's warning, landing marks, ice, lightning, fire, a merge and a stone, all at once.  godot --path game --script tests/fx_scene.gd -- --phone=1 --tour=B06 --out=<folder>
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var app: Node = load("res://main.tscn").instantiate(); root.add_child(app); await process_frame; app.arg["tour"] = "none"; app.save = SaveData.new(); app.open_war()
	app.start_stage("B06"); app.at = app.At.BATTLE; app.count = 0.0; var s: Sim = app.b.sim
	for c in 10: var q := s.squad_at(c); if q >= 0: s.squads[q].dead = true; for i: int in s.squads[q].m.duplicate(): s._release(i)
	for c in [0, 1, 3, 4]: s.add_friend(Sim.Kind.GUARD, c, 2 if c == 1 else 1)
	s.add_friend(Sim.Kind.ARCHER, 6); var mv := s.add_friend(Sim.Kind.ARCHER, 7); s.add_friend(Sim.Kind.CATAPULT, 9); s.add_friend(Sim.Kind.CATAPULT, 5)
	var g := s.spawn(Sim.Kind.GENERAL, true, -0.9, 3.1, -1, 0); s.home[g] = -0.9; s.spawn(Sim.Kind.GIANT, true, 1.2, 3.0, -1, 0)
	for i in 30: s.spawn(Sim.Kind.LIGHT if i % 3 else Sim.Kind.AXE, true, -2.0 + 0.44 * (i % 10), 3.6 + 0.44 * (i / 10), -1, 0)
	var n := 0; var warned := false
	while n < 900 and not warned:
		await process_frame; n += 1
		warned = s.st[g] == Sim.St.ATTACK and s.st_t[g] < 0.3 and s.alive[g]
		s.hp[g] = maxf(s.hp[g], 300.0)
	s.cmd_lift(mv); s.cmd_drop(mv, s.cell_x(6), s.cell_d(6))
	for k in 6: s.events.append([Sim.Ev.ICE, -1.6 + 0.5 * k, 3.7, 0]); s.events.append([Sim.Ev.ZAP, -1.0 + 0.4 * k, 3.4, -0.6 + 0.4 * k, 3.9, 0]); s.events.append([Sim.Ev.FIRE, -1.2 + 0.5 * k, 4.3, 2])
	s.events.append([Sim.Ev.BOOM, 0.4, 3.2, 0]); s.events.append([Sim.Ev.BOOM, -1.8, 3.6, 0])
	for k in 24:
		await process_frame
		if k in [4, 12, 20]: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/fx01_%d.png" % [app.arg.out, k])
	print("warned %s after %d pictures" % [warned, n]); quit()
