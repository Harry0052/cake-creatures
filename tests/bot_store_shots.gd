extends Bot
## Captures the store-listing screenshots at full device resolution (portrait).
##   tools/run_bot.sh bot_store_shots.gd store/screenshots 430x932
## (Helpers here must not be named _start or _finish: those belong to Bot.)

const SIZE := Vector2i(1290, 2796)


## Bakes a friend straight into the save (for staging a busy shelf).
func _friend(b: Bakery, base: String, frosting: String, ears: String, eyes: String, topping: String, fav: bool = false) -> void:
	var c := b.cake()
	c.reset()
	for id in [base, frosting, ears, eyes, topping]:
		if id != "":
			c.apply(id)
	var r := b.bake()
	if fav and int(r["slot"]) >= 0:
		b.toggle_fav(int(r["slot"]))


func _decorate(ids: Array) -> void:
	var b := Progress.bakery(Save.data)
	var c := b.cake()
	c.reset()
	for id in ids:
		c.apply(str(id))
	(c.s["history"] as Array).clear()
	Save.flush()


func run() -> void:
	await wait_state("HOME")
	await wait(1.5)
	await shot_hires("01_cake_creatures", SIZE)
	# a cake halfway decorated, its tray open
	Save.data["tutorial_complete"] = true
	_decorate(["cupcake", "pistachio", "kitten"])
	App.go("decorate", {})
	await wait_screen("decorate")
	await wait(0.4)
	App.current.call("_set_tab", "eyes")
	await wait(0.8)
	await shot_hires("02_decorate_your_cake", SIZE)
	# a part dragged by finger toward the cake
	var card := find("PartSleepyButton")
	var from := card.get_global_rect().get_center()
	var to := (find("Stage") as Control).get_global_rect().get_center() + Vector2(0, 30)
	touch_down(from)
	await wait_frames(2)
	for k in 10:
		touch_move(from.lerp(to, (k + 1) / 14.0))
		await wait_frames(1)
	await wait(0.2)
	await shot_hires("03_drag_parts_onto_it", SIZE)
	touch_up(to)
	await wait(0.4)
	# bake: the creature wakes up
	await tap_node("BakeButton")
	await wait(2.2)
	await shot_hires("04_bake_and_it_wakes_up", SIZE)
	expect(await wait_for("CreatureModal", 6.0) != null, "the creature card")
	await wait(1.0)
	await shot_hires("05_meet_your_new_friend", SIZE)
	await tap_node("ShelfButton")
	await wait_screen("bakery")
	# a busy shelf of friends
	var b := Progress.bakery(Save.data)
	# the staged friends' recipes count as found, so every tray is open
	for rid in ["berry_bunny", "plum_bear", "berry_kitten", "mint_chick", "plum_bunny", "berry_chick", "plum_kitten"]:
		b.s["album"][rid] = ["happy"]
	b = Progress.bakery(Save.data)
	_friend(b, "cupcake", "berry", "bunny", "round", "cherry", true)
	_friend(b, "layer", "plum", "bear", "sleepy", "")
	_friend(b, "cupcake", "berry", "kitten", "sparkly", "sprinkles")
	_friend(b, "donut", "pistachio", "chick", "round", "star")
	_friend(b, "roll", "plum", "bunny", "googly", "candle")
	_friend(b, "layer", "berry", "chick", "sleepy", "cherry", true)
	_friend(b, "donut", "plum", "kitten", "round", "")
	_friend(b, "cupcake", "pistachio", "bear", "sparkly", "star")
	_friend(b, "roll", "berry", "bear", "round", "sprinkles")
	b.events.clear()
	_decorate(["layer", "plum", "chick", "googly", "candle"])
	Save.flush()
	App.go("bakery", {})
	await wait_screen("bakery")
	await wait(1.2)
	await shot_hires("06_fill_your_bakery_shelf", SIZE)
	App.go("album", {})
	await wait_screen("album")
	await wait(0.8)
	await shot_hires("07_twelve_recipes_to_find", SIZE)
	Progress.bakery(Save.data).next_background()
	Save.flush()
	App.go("bakery", {})
	await wait_screen("bakery")
	await wait(1.2)
	await shot_hires("08_a_starry_bakery", SIZE)
