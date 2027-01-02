class_name FreeWar extends SagaWar
## The free camp with captains in it (PG-REQ-397): the land and its end are those of the free camp, the captains and their duels those of the campaign.
var look_t := 0.0
func _result() -> void: app.menus.free_result(r)
func _told(won: bool) -> void: app.save.body.erase("free"); app.free_won(r, won)
func keep() -> void: snap = 0.0; remember(); if r.out == Camp.Out.RUN and not app.arg.has("tour"): app.save.body.free = r.freeze(); app._store()
func _process(dt: float) -> void:
	look_t -= dt
	if look_t <= 0.0: # his body is fetched while he is still on his way
		look_t = 1.0; for h: Dictionary in s.halls: for e: Dictionary in h.line: var w := String(e.get("u", "")); if w.begins_with("o_"): var D: Dictionary = s.S.officers[w.substr(2)]; app.crowd.guest(D.pic, D.moves)
	super(dt)
