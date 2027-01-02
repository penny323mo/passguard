class_name GrandWar extends FreeWar
## A battle for a city of the grand map (PG-REQ-400): a free camp whose end is written on the map.
func _process(dt: float) -> void: ## ?all=1 is for tests: the battle is decided after a few breaths
	if app.arg.has("all") and r.clock() > 4.0 and r.out == Camp.Out.RUN: r.out = Camp.Out.WIN
	super(dt)
func _result() -> void: app.menus.grand_result(r)
func _told(won: bool) -> void: app.grand_told(r, won)
func keep() -> void: snap = 0.0; remember(); if r.out == Camp.Out.RUN: app.save.body.grand_on = r.freeze(); app._store()
