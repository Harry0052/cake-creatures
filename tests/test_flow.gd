extends TestCase
## Boots the real main scene headless and walks the whole flow: BOOT -> HOME
## -> PLAY (the bakery) -> Decorate (guided: TUTORIAL) -> Bake with nothing on
## (the gentle guidance) -> frosting dragged on, ears and eyes tapped (saved at
## once) -> the app closed and reopened (the cake is exactly as it was) ->
## Bake -> the creature card -> the shelf -> a favourite -> the album -> pause
## -> the settings, behind the grown-ups gate -> reset.

var _main: Node


func _wait(cond: Callable, max_frames: int = 1800) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await tree.process_frame
	return bool(cond.call())


func _button(node_name: String) -> BaseButton:
	for n in tree.root.find_children(node_name, "BaseButton", true, false):
		if (n as BaseButton).is_visible_in_tree():
			return n
	return null


func _press(node_name: String) -> bool:
	var b := _button(node_name)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await tree.process_frame
	return true


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.path_override, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _boot() -> void:
	App.reset_for_tests()
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	add(_main)


func _close_app() -> void:
	Save.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_main.queue_free()
	await tree.process_frame
	await tree.process_frame
	App.reset_for_tests()


func _on(screen: String) -> bool:
	return await _wait(func() -> bool: return App.screen_name == screen and not App.transitioning)


func _modal(n: String) -> bool:
	return await _wait(func() -> bool: return App.modal_count() > 0 and App.top_modal().name == n)


func test_full_screen_flow_and_state_machine() -> void:
	Save.path_override = temp_path("flow")
	App.clock.synthetic = true
	App.clock.reset()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "boots to HOME")
	ok(App.state_log.has("BOOT>HOME"), "BOOT>HOME transition recorded")
	ok(await _press("PlayButton"), "PLAY")
	ok(await _on("bakery"), "the bakery")
	ok(await _press("DecorateButton"), "Decorate a cake")
	ok(await _on("decorate"), "the decorating counter")
	eq(App.state, "TUTORIAL", "the first cake is guided")
	var scr: Node = App.current

	# ---- T02: baking a bare cake explains what's missing
	ok(await _press("BakeButton"), "Bake with nothing on")
	eq(str(scr.get("guide")), "frosting", "the frosting place glows")
	eq(str(scr.get("tab")), "frosting", "the frosting tray is open")
	eq((scr.get("_hint") as Label).text, "Add some frosting!", "and it says what to add")
	eq(App.modal_count(), 0, "no creature yet")

	# ---- a frosting dragged onto the cake, ears and eyes tapped
	var stage: Control = scr.get("_stage")
	var c := stage.get_global_rect().get_center()
	scr.call("drag_begin", "berry", Vector2(60, 700))
	scr.call("drag_move", c)
	scr.call("drag_end", c, false)
	eq(Progress.bakery(Save.data).s["cake"]["frosting"], "berry", "berry frosting on")
	eq((scr.get("_hint") as Label).text, "", "the hint goes away")
	eq(str(scr.get("tab")), "ears", "the tray moves on to the ears")
	# a drag dropped away from the cake puts nothing on
	scr.call("drag_begin", "bunny", Vector2(60, 700))
	scr.call("drag_end", Vector2(5, 5), false)
	eq(Progress.bakery(Save.data).s["cake"]["ears"], "", "a part dropped off the cake goes back")
	scr.call("drag_begin", "bunny", Vector2(60, 700))
	scr.call("drag_end", Vector2(60, 700), true)
	eq(Progress.bakery(Save.data).s["cake"]["ears"], "bunny", "tapping bunny ears puts them on")
	scr.call("drag_begin", "sleepy", Vector2(60, 700))
	scr.call("drag_end", Vector2(60, 700), true)
	scr.call("drag_begin", "sprinkles", Vector2(60, 700))
	scr.call("drag_end", Vector2(60, 700), true)
	eq(_disk()["bakery"]["cake"]["eyes"], "sleepy", "saved at once")
	# a locked part says what opens it
	scr.call("drag_begin", "bear", Vector2(60, 700))
	scr.call("drag_end", Vector2(60, 700), true)
	eq(Progress.bakery(Save.data).s["cake"]["ears"], "bunny", "bear ears wait for the Garden tray")
	# undo
	ok(await _press("UndoButton"), "undo")
	eq(Progress.bakery(Save.data).s["cake"]["topping"], "", "the sprinkles come off")
	var cake_before: Dictionary = (_disk()["bakery"]["cake"] as Dictionary).duplicate(true)

	# ---- closed and reopened (T03)
	await _close_app()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "reopened")
	eq(_disk()["bakery"]["cake"], cake_before, "the cake on the stand is exactly as it was")
	ok(await _press("PlayButton"), "PLAY")
	ok(await _on("bakery"), "the bakery")
	ok(await _press("DecorateButton"), "Decorate")
	ok(await _on("decorate"), "the counter")
	scr = App.current

	# ---- pause
	App.pause()
	eq(App.state, "PAUSED", "paused")
	ok(tree.paused, "the scene tree is frozen")
	var t0 := float(scr.get("_t"))
	for i in 5:
		await tree.process_frame
	eq(float(scr.get("_t")), t0, "the cake stops moving while paused")
	App.resume()
	ok(await _wait(func() -> bool: return App.state == "TUTORIAL" or App.state == "PLAYING"), "resumed")

	# ---- bake: it wakes up
	ok(await _press("BakeButton"), "Bake!")
	eq(App.state, "RESULTS", "baking")
	ok(await _modal("CreatureModal"), "a new friend!")
	ok(tree.root.find_children("NewFriend", "", true, false).size() == 1, "its picture is on the card")
	var bk := Progress.bakery(Save.data)
	ok(bk.discovered("berry_bunny"), "the recipe is in the album")
	eq(bk.moods_seen("berry_bunny"), ["sleepy"], "seen sleepy")
	eq(bk.friend(0)["name"], "Berry Bunny", "on the shelf")
	ok(bool(Save.data["tutorial_complete"]), "the guide is done")
	ok(bool(_disk()["bakery"]["album"].has("berry_bunny")), "saved straight away")
	# ---- bake another: same recipe, no second reward (T04)
	ok(await _press("AgainButton"), "Bake another")
	ok(await _wait(func() -> bool: return App.modal_count() == 0 and App.state == "PLAYING"), "back to decorating")
	eq(Progress.bakery(Save.data).s["cake"]["frosting"], "", "a fresh cake on the stand")
	for id in ["berry", "bunny", "round"]:
		scr.call("drag_begin", id, Vector2(60, 700))
		scr.call("drag_end", Vector2(60, 700), true)
	ok(await _press("BakeButton"), "the same recipe again")
	ok(await _modal("CreatureModal"), "another friend")
	eq(Progress.bakery(Save.data).found(), 1, "still one recipe")
	ok((tree.root.find_children("FriendLine", "Label", true, false)[0] as Label).text.begins_with("A new mood"), "but a new mood is noticed")
	ok(await _press("ShelfButton"), "to the shelf")
	ok(await _on("bakery"), "the bakery shelf")

	# ---- a favourite
	scr = App.current
	scr.call("press", 1, Vector2(100, 300))
	scr.call("release", 1, Vector2(100, 300), true)
	ok(await _modal("FriendModal"), "the friend's card")
	ok(await _press("FavButton"), "Favourite")
	ok(await _wait(func() -> bool: return App.modal_count() == 0), "closed")
	ok(bool(Progress.bakery(Save.data).friend(1)["fav"]), "a favourite")
	# drag it to another place
	scr.call("press", 1, Vector2(100, 300))
	var dest: Control = (scr.get("_slots") as Array)[6]
	scr.call("release", 1, dest.get_global_rect().get_center(), false)
	ok(bool(Progress.bakery(Save.data).friend(6).get("fav", false)), "moved along the shelf")
	ok(bool(_disk()["bakery"]["shelf"][6]["fav"]), "and saved")
	# the starry bakery
	ok(await _press("BackgroundButton"), "swap the background")
	ok(await _on("bakery"), "the bakery again")
	eq(Progress.bakery(Save.data).s["background"], "starry", "starry")

	# ---- the album
	ok(await _press("AlbumButton"), "to the album")
	ok(await _on("album"), "the album")
	ok((tree.root.find_children("AlbumCount", "Label", true, false)[0] as Label).text.begins_with("1 of 12"), "one of twelve recipes")

	# ---- settings ask a grown-up first
	App.go("home", {})
	ok(await _on("home"), "home")
	ok(await _press("SettingsButton"), "the gear")
	ok(await _modal("ParentGate"), "the grown-ups question comes first")
	ok(await _press("CancelButton"), "a child taps cancel")
	await _wait(func() -> bool: return App.modal_count() == 0)
	no(tree.root.find_children("SettingsModal", "", true, false).any(func(n: Node) -> bool: return (n as Control).is_visible_in_tree()), "and the settings never open")

	# ---- reset
	Save.reset_progress()
	var b2 := Progress.bakery(Save.data)
	eq(b2.found(), 0, "no recipes after a reset")
	eq(b2.friend(0), {}, "an empty shelf")
	eq(b2.cake().base(), "cupcake", "a plain cupcake on the stand")

	App.reset_for_tests()
	App.clock.synthetic = false
	App.clock.reset()
	Save.path_override = ""
