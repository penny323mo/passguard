extends SceneTree
## Plays the campaign from the first city to the last with money really earned, one scripted plan per mode. Prints every battle.
func _initialize() -> void:
	var conf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json")); var stages: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/stages.json"))
	var args := OS.get_cmdline_user_args(); var spend: bool = not "poor" in args; var war := Campaign.new({}); var lost := 0; var fights := 0
	while war.s.held.size() < 18 and fights < 60:
		var l: Array = Campaign.MAP.keys().filter(func(k: String) -> bool: return war.open(k) and not war.held(k)); l.sort_custom(func(p: String, q: String) -> bool: return Campaign.depth(p) * 10 + p.unicode_at(0) - 65 < Campaign.depth(q) * 10 + q.unicode_at(0) - 65)
		var id: String = war.s.raid if war.s.raid != "" else l[0]; fights += 1
		if war.has_lead("su"): war.choose("su")
		if spend:
			var want: Array = {"A": ["hero"], "B": ["archer", "guard", "catapult", "lancer"], "C": ["light", "axe", "giant", "general"]}[id[0]]
			for r in 4: for k: String in want: if war.level(k) == r + 1: war.train(k)
		var b := Siege.make(conf, id, stages[id], war.loadout(id)); var bot := Bot.new({"A": "control", "B": "siege", "C": "plan"}[id[0]]); bot.works = true; var n := 0
		while b.out == Battle.Out.RUN and n < 16000: n += 1; bot.step(b); b.step(); b.sim.events.clear(); b.events.clear()
		var win := b.out == Battle.Out.WIN; lost += int(not win); var raid: bool = war.s.raid == id; var r := war.settle(id, win, b.stars())
		print("%s%s %s %d* %3d s  +%d = %d  %s" % [id, " raid" if raid else "", "WIN " if win else "LOSE", b.stars(), b.clock(), r.gold, war.s.gold, war.s.lv])
	print("WAR held %d battles %d lost %d" % [war.s.held.size(), fights, lost]); quit()
