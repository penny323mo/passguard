class_name MarchWar extends SagaWar
## One stop of the march on the screen (PG-REQ-407 to 412).
func _face() -> CampHud: return MarchHud.new(self)
func _result() -> void: app.go_march()
func _told(won: bool) -> void: app.march_told(r, won)
func keep() -> void: snap = 0.0; remember(); if r.out == Camp.Out.RUN: app.save.body.march_on = r.freeze(); app._store()
func _mark() -> void: due = false
func _process(dt: float) -> void: ## ?all=1 is for tests: the battle is decided after a few breaths
	if app.arg.has("all") and not app.arg.has("play") and not (app.arg.has("ally") and int(app.save.body.get("march", {}).get("row", 0)) == 7) and r.clock() > 4.0 and r.out == Camp.Out.RUN: r.out = Camp.Out.WIN
	super(dt)
func _note(e: Dictionary) -> void:
	match String(e.type):
		"look": hud.ping(Vector2(e.x, e.d)); app.sfx.play("horn", -4.0, 0.8) # the eye stays where he put it
		"stopped": hud.say(Tx.t("mr_stopped", (r as March).took), 2.2); app.sfx.play("merge"); hud.ping(Vector2(e.x, e.d))
		"through": hud.say(Tx.t("mr_through", (r as March).lost_carts), 2.6, true); app.sfx.play("deny")
		"safe": hud.say(Tx.t("mr_safe", (r as March).safe()), 2.0); app.sfx.play("cheer", -6.0)
		_: super(e)
