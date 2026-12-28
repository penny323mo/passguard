extends SceneTree
## Balance table: every plan on every stage. godot --headless --path game --script <abs>/tests/tune.gd -- [stage] [seeds]
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var conf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")); var st: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/stages.json"))
	for id: String in ([a[0]] if a.size() > 0 and a[0] != "all" else st.order.A + st.order.B + st.order.C):
		for p: String in (["idle", "rush", "plan"] if st[id].mode == "C" else ["idle", "careless", "control", "burst"] if st[id].mode == "A" else ["idle", "careless", "line", "siege"]):
			var won := 0; var peak := 0; var out := []; var n := int(a[1]) if a.size() > 1 else 4
			for q in n:
				var s: Dictionary = st[id].duplicate(true); s.seed = int(s.seed) + q * 17; var b := Siege.make(conf, id, s); var bot := Bot.new(p, 0.6 + 0.2 * (q % 3)); bot.works = true
				while b.out == Battle.Out.RUN and b.clock() < 180.0: b.sim.events.clear(); b.events.clear(); bot.step(b); b.step()
				peak = maxi(peak, b.peak); won += int(b.out == Battle.Out.WIN); out.append("%s%d@%ds" % ["W" if b.out == Battle.Out.WIN else "L", b.sim.gate_hp, b.clock()])
			print(id, " ", p, " ", won, "/", n, "  peak ", peak, "  ", " ".join(out))
	quit()
