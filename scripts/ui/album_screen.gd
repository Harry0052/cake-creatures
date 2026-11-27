extends Screen
## The recipe album: all twelve recipes. Each one found shows its creature and
## the moods it has been baked in; each one still to find shows exactly what
## makes it - its ears and its frosting - so there's never any guessing. Then
## the four themed trays, and what opens each.


class Card extends Control:
	var bakery: Bakery
	var r: Dictionary
	var got: bool
	var _t: float = 0.0

	func _init(b: Bakery, p_r: Dictionary, p_got: bool) -> void:
		bakery = b
		r = p_r
		got = p_got
		custom_minimum_size = Vector2(150, 150)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var rr := Rect2(Vector2.ZERO, size)
		Draw.rounded_rect(self, rr, Pal.WHITE if got else Color("F3E9DC"), 18.0)
		if got:
			var cake := {"base": "cupcake", "frosting": r["frosting"], "ears": r["ears"], "eyes": "round"}
			CakeArt.draw(self, cake, Vector2(size.x * 0.5, size.y * 0.56), minf(size.x, size.y) / 270.0, 0.0, 1.0, {})
			var ms: Array = bakery.moods_seen(str(r["id"]))
			for k in ms.size():
				Draw.star(self, Vector2(16 + k * 18, size.y - 14), 7.0, Pal.BERRY_DEEP)
		else:
			# the recipe, spelled out: its ears plus its frosting
			var cat := bakery.catalog()
			CakeArt.icon(self, cat[str(r["ears"])], Vector2(size.x * 0.24, size.y * 0.5), size.x * 0.36)
			CakeArt.icon(self, cat[str(r["frosting"])], Vector2(size.x * 0.76, size.y * 0.5), size.x * 0.38)
			var c := Vector2(size.x * 0.5, size.y * 0.5)
			draw_line(c - Vector2(9, 0), c + Vector2(9, 0), Pal.INK_SOFT, 4.0, true)
			draw_line(c - Vector2(0, 9), c + Vector2(0, 9), Pal.INK_SOFT, 4.0, true)


func _enter() -> void:
	App.set_state("HOME")
	var bakery := Progress.bakery(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.CREAM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 640.0)
	add_child(safe)
	var col := UI.vbox(10)
	safe.add_child(col)
	var head := UI.hbox(10)
	col.add_child(head)
	var back := UI.icon_button("home", 60.0, "secondary")
	back.name = "HomeButton"
	back.sound = "back"
	back.pressed.connect(func() -> void: App.go("home", {}))
	head.add_child(back)
	var title := UI.fit(UI.title("Recipe album", 28, Pal.INK))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var go := UI.icon_button("play", 60.0, "primary")
	go.name = "BakeryButton"
	go.pressed.connect(func() -> void: App.go("bakery", {}))
	head.add_child(go)
	var body := UI.vbox(10)
	col.add_child(UI.scroll(body))
	var count := UI.label("%d of %d recipes" % [bakery.found(), bakery.recipes().size()], 22, Pal.INK, true)
	count.name = "AlbumCount"
	body.add_child(count)
	var grid := GridContainer.new()
	grid.name = "Recipes"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for r in bakery.recipes():
		var box := UI.vbox(2)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var got := bakery.discovered(str(r["id"]))
		var card := Card.new(bakery, r, got)
		card.name = "Recipe%s" % str(r["id"]).to_pascal_case()
		box.add_child(card)
		box.add_child(UI.label(str(r["name"]) if got else "? ? ?", 18, Pal.INK if got else Pal.INK_SOFT, true))
		grid.add_child(box)
	body.add_child(grid)
	body.add_child(UI.label("Trays", 22, Pal.INK, true))
	for t in bakery.trays():
		var open := bakery.tray_open(str(t["id"]))
		var c := UI.card(10.0, Color(str(t["color"])).lerp(Color.WHITE, 0.5) if open else Color("EFE6DA"), false)
		var l := UI.label(str(t["name"]) + ("" if open else " - find %d recipes" % int(t["needs"])), 19, Pal.INK, true)
		c.add_child(l)
		body.add_child(c)


func on_back() -> bool:
	App.go("home", {})
	return true
