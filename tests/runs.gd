extends SceneTree
## Plays whole expeditions with the scripted player and random relics. args: runs per school, tier
func _initialize() -> void:
	var conf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")); var a := OS.get_cmdline_user_args(); var N := int(a[0]) if a.size() > 0 else 6; var tier := int(a[1]) if a.size() > 1 else 1; var lv := int(a[2]) if a.size() > 2 else 1; var levels := {}
	for k: String in Campaign.TROOPS: levels[k] = lv
	for sc: String in Expedition.SCHOOLS:
		var won := 0; var rows := []; var secs := 0.0; var fights := 0; var peak := 0; var first := []
		for g in N:
			var e := Expedition.start(g * 7919 + 5, sc, tier, "huo", levels); var r := RandomNumberGenerator.new(); r.seed = g; var guard := 0
			while e.s.end == "" and guard < 60:
				guard += 1
				if e.s.fight:
					var b := Siege.make(conf, Expedition.ID, e.stage(), e.loadout()); var bot := Bot.new({"E": "control", "B": "siege", "C": "plan"}[sc]); bot.works = true; var n := 0
					while b.out == Battle.Out.RUN and n < 21000: n += 1; bot.step(b); b.step(); b.sim.events.clear(); b.events.clear()
					secs += b.clock(); fights += 1; peak = maxi(peak, b.peak); if e.s.row == 0: first.append(b.sim.gate_hp)
					if b.out == Battle.Out.RUN: print("STUCK ", sc, g, " row ", e.s.row)
					e.settle(b.out == Battle.Out.WIN, b.sim.gate_hp, b.sim.kills)
				elif not e.s.choice.is_empty(): e.take(r.randi() % e.s.choice.size())
				elif e.s.event != "": var o: Array = e.options().filter(e.can); e.answer("mend" if e.s.event == "camp" and e.s.hp < 8 else o[r.randi() % o.size()])
				else: var o := e.open(); e.enter(int(o[r.randi() % o.size()]))
			won += int(e.s.end == "won"); rows.append(int(e.s.row) + 1)
		print("RUNS %s tier %d lv %d won %d/%d rows %s  %.0f s a battle, %.1f battles a run, peak %d" % [sc, tier, lv, won, N, rows, secs / maxi(1, fights), float(fights) / N, peak])
	quit()
