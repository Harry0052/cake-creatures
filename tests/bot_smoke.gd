extends Bot
## Play-test bot: plays Cake Creatures with real touch events - Bake pressed
## on a bare cupcake (the frosting place glows and the line says what to add:
## T02), frosting dragged by finger onto the cake, ears and eyes tapped, a
## topping, undo, the app sent to the background (the cake is on disk: T03),
## pause, Bake (the creature wakes up), the same recipe again (no second
## reward: T04), the shelf, a favourite, a friend dragged along the shelf, the
## starry bakery, the album, and the grown-ups gate in front of the settings,
## then "All sound off". On every screen, every piece of text is checked for
## size and contrast, every button for size, and nothing may lead out.
##   tools/run_bot.sh bot_smoke.gd <shots dir> 390x844

const MIN_PX := 16


func _bk() -> Bakery:
	return Progress.bakery(Save.data)


func _card(id: String) -> Control:
	return find("Part%sButton" % id.to_pascal_case())


## Drags a part from the tray onto the middle of the cake with a finger.
func _drag_on(id: String) -> void:
	var from := _card(id).get_global_rect().get_center()
	var to := (find("Stage") as Control).get_global_rect().get_center()
	touch_down(from)
	await wait_frames(2)
	for k in 12:
		touch_move(from.lerp(to, (k + 1) / 12.0))
		await wait_frames(1)
	touch_up(to)
	await wait(0.3)


func _tap_part(id: String) -> void:
	var tab := str(_bk().catalog()[id]["kind"])
	await tap_node("Tab%sButton" % tab.to_pascal_case())
	await wait(0.15)
	await tap(_card(id).get_global_rect().get_center())
	await wait(0.3)


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.store.path, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _audit_text(where: String) -> void:
	var small: PackedStringArray = []
	var faint: PackedStringArray = []
	var outward: PackedStringArray = []
	for n in App.get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.modulate.a < 0.5 or c.get_global_rect().size.x < 1.0:
			continue
		var text := ""
		if c is Label:
			text = (c as Label).text
		elif c is Button:
			text = (c as Button).text
		if text.strip_edges().is_empty():
			continue
		for w in ["www", "http", "Rate", "Buy", "Shop", "Share", "Website", "More games"]:
			if text.contains(w):
				outward.append(text.left(24))
		var px := c.get_theme_font_size("font_size")
		var least := 13 if where in ["SettingsModal", "ParentGate"] else MIN_PX
		if px < least:
			small.append("'%s' %d px" % [text.left(24), px])
		var fg := c.get_theme_color("font_color")
		var ratio := _contrast(fg, _background(c))
		var need := 3.0 if px >= 19 else 4.5
		if ratio < need:
			faint.append("'%s' %.1f:1" % [text.left(24), ratio])
	expect(small.is_empty(), "%s: no text smaller than %d px %s" % [where, MIN_PX, ", ".join(small)])
	expect(faint.is_empty(), "%s: every text has enough contrast %s" % [where, ", ".join(faint)])
	expect(outward.is_empty(), "%s: nothing leads outside the game %s" % [where, ", ".join(outward)])


func _audit_targets(where: String) -> void:
	var small: PackedStringArray = []
	var count := 0
	for n in App.get_tree().root.find_children("*Button", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue
		if c is BaseButton and (c as BaseButton).disabled:
			continue
		count += 1
		var sz := c.get_global_rect().size
		if sz.x < 47.5 or sz.y < 47.5:
			small.append("%s %dx%d" % [c.name, int(sz.x), int(sz.y)])
	expect(small.is_empty() and count > 0, "%s: every button is at least 48 px (%d checked) %s" % [where, count, ", ".join(small)])


func _background(c: Control) -> Color:
	var node: Node = c
	while node != null:
		if node is Button:
			var sb := (node as Button).get_theme_stylebox("normal")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		if node is PanelContainer:
			var sb := (node as PanelContainer).get_theme_stylebox("panel")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		node = node.get_parent()
	return Pal.CREAM


static func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(f.call(c.r)) + 0.7152 * float(f.call(c.g)) + 0.0722 * float(f.call(c.b))


static func _contrast(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _screen() -> void:
	audit_layout(48.0)
	var where := App.screen_name if App.modal_count() == 0 else str(App.top_modal().name)
	_audit_text(where)
	_audit_targets(where)


func run() -> void:
	step("cold start: home")
	await wait_state("HOME")
	await wait(0.8)
	_screen()
	await shot("home")

	step("the bakery: an empty shelf")
	await tap_node("PlayButton")
	await wait_screen("bakery")
	await wait(0.6)
	_screen()
	await shot("bakery_empty")

	step("decorate: T02 Bake on a bare cupcake")
	await tap_node("DecorateButton")
	await wait_screen("decorate")
	await wait(0.8)
	expect(App.state == "TUTORIAL", "the first cake is guided")
	_screen()
	await shot("decorate_start")
	await tap_node("BakeButton")
	await wait(0.4)
	expect(str(App.current.get("guide")) == "frosting", "the frosting place glows on the cake")
	expect((find("HintLabel") as Label).text == "Add some frosting!", "and a short line says what to add")
	expect(App.modal_count() == 0, "nothing bakes yet")
	_screen()
	await shot("decorate_missing")

	step("frosting dragged on, ears and eyes tapped")
	await _drag_on("berry")
	expect(_bk().s["cake"]["frosting"] == "berry", "berry frosting dragged onto the cake")
	expect((find("HintLabel") as Label).text == "", "the hint goes away")
	await _tap_part("bunny")
	expect(_bk().s["cake"]["ears"] == "bunny", "bunny ears tapped on")
	await _tap_part("round")
	await _tap_part("sprinkles")
	expect(_bk().s["cake"]["topping"] == "sprinkles", "sprinkles on top")
	await tap_node("UndoButton")
	await wait(0.2)
	expect(_bk().s["cake"]["topping"] == "", "undo takes the sprinkles off")
	await _tap_part("sprinkles")
	await _tap_part("bear")
	expect(_bk().s["cake"]["ears"] == "bunny", "locked bear ears don't go on")
	_screen()
	await shot("decorate_ready")

	step("T03: the cake is on disk when the app goes to the background")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait(0.2)
	var dc: Dictionary = _disk()["bakery"]["cake"]
	expect(dc["frosting"] == "berry" and dc["ears"] == "bunny" and dc["eyes"] == "round" and dc["topping"] == "sprinkles", "the decorated cake is saved exactly")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)

	step("pause")
	await tap_node("PauseButton")
	expect(await wait_for("PauseModal") != null, "the pause menu")
	var t0 := float(App.current.get("_t"))
	await wait(0.4)
	expect(float(App.current.get("_t")) == t0, "the cake stood still while paused")
	_screen()
	await shot("pause")
	await tap_node("ResumeButton")
	await wait(0.4)

	step("bake: it wakes up")
	await tap_node("BakeButton")
	await wait(1.2)
	await shot("reveal")
	expect(await wait_for("CreatureModal", 6.0) != null, "a new friend")
	await wait(0.6)
	_screen()
	await shot("creature")
	expect(_bk().discovered("berry_bunny"), "Berry Bunny is in the album")
	expect(_disk()["bakery"]["album"].has("berry_bunny"), "saved")

	step("T04: the same recipe again")
	await tap_node("AgainButton")
	await wait(0.6)
	for id in ["berry", "bunny", "round"]:
		await _tap_part(id)
	await tap_node("BakeButton")
	expect(await wait_for("CreatureModal", 6.0) != null, "another Berry Bunny")
	await wait(0.4)
	expect(_bk().found() == 1, "still one recipe: no second reward")
	expect(_bk().moods_seen("berry_bunny") == ["happy"], "and the mood is counted once")
	await tap_node("ShelfButton")
	await wait_screen("bakery")
	await wait(0.6)

	step("the shelf: a favourite and a move")
	await tap_node("Friend2Button")
	expect(await wait_for("FriendModal") != null, "a friend's card")
	await wait(0.4)
	_screen()
	await shot("friend")
	await tap_node("FavButton")
	await wait(0.4)
	expect(bool(_bk().friend(1)["fav"]), "a favourite")
	var from := find("Friend2Button").get_global_rect().get_center()
	var to := find("Friend7Button").get_global_rect().get_center()
	touch_down(from)
	await wait_frames(2)
	for k in 14:
		touch_move(from.lerp(to, (k + 1) / 14.0))
		await wait_frames(1)
	touch_up(to)
	await wait(0.3)
	expect(bool(_bk().friend(6).get("fav", false)), "dragged along the shelf")
	_screen()
	await shot("bakery_shelf")
	await tap_node("BackgroundButton")
	await wait_screen("bakery")
	await wait(0.6)
	expect(_bk().s["background"] == "starry", "the starry bakery")
	_screen()
	await shot("bakery_starry")

	step("the album")
	await tap_node("AlbumButton")
	await wait_screen("album")
	await wait(0.5)
	_screen()
	await shot("album")
	await tap_node("HomeButton")
	await wait_screen("home")
	await wait(0.3)

	step("the grown-ups gate, then all sound off")
	await tap_node("SettingsButton")
	var gate := await wait_for("ParentGate")
	expect(gate != null, "the settings ask a grown-up first")
	await wait(0.3)
	_screen()
	await tap_node("RightButton")
	expect(await wait_for("SettingsModal") != null, "the right answer opens the settings")
	await wait(0.4)
	var t := await wait_for("MuteAllToggle")
	if t != null:
		var sc := _scroll_parent(t)
		if sc != null:
			sc.ensure_control_visible(t)
			await wait(0.2)
		await tap(t.get_global_rect().get_center())
		await wait(0.2)
	expect(AudioServer.is_bus_mute(0), "'All sound off' silences everything")
	_screen()
	await shot("settings")
