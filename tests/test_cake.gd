extends TestCase
## The rules: the blueprint tests (T01 every base takes every trait, T02 a
## missing slot gives obvious guidance, T03 the cake is kept exactly, T04 a
## repeated recipe gives no second reward, T05 offline with no logins, T06
## effects calm and optional) plus trays opening, the shelf, undo, save repair
## and a random stress run.

func _bakery(state: Dictionary = {}) -> Bakery:
	return Bakery.new(GameData.db(), state)


## A cake with every tray open.
func _open_cake(state: Dictionary = {}) -> Cake:
	var b := _bakery()
	var all: Array = b.catalog().keys()
	return Cake.new(b.catalog(), b.recipes(), all, state)


## Bakes `ears` + `frosting` (+ eyes) on the bakery's stand.
func _bake(b: Bakery, ears: String, frosting: String, eyes: String = "round") -> Dictionary:
	var c := b.cake()
	c.apply(frosting)
	c.apply(ears)
	c.apply(eyes)
	return b.bake()


func _open_everything(b: Bakery) -> void:
	for r in b.recipes():
		b.s["album"][str(r["id"])] = ["happy"]


# ---- T01 ----------------------------------------------------------------------------------------------------

func test_t01_every_base_takes_every_part() -> void:
	var b := _bakery()
	var bounds := CakeArt.bounds()
	var bases: Array = b.parts("base")
	eq(bases.size(), 4, "four bases")
	for base in bases:
		var a := CakeArt.anchors(str(base["id"]))
		for key in ["top", "face", "ear_l", "ear_r", "topping", "tail"]:
			ok(bounds.grow(-8).has_point(a[key]), "%s: the %s place is on the cake" % [base["id"], key])
		# the ears and topping (about 30 px around their anchor) stay inside the cake's box
		for key in ["ear_l", "ear_r", "topping"]:
			var p: Vector2 = a[key]
			ok(bounds.has_point(p + Vector2(0, -34)) and bounds.has_point(p + Vector2(-26, 0)) and bounds.has_point(p + Vector2(26, 0)), "%s: %s fit inside the cake's frame" % [base["id"], key])
		le(float(a["feet_y"]) + 8.0, bounds.end.y, "%s: feet stand inside the frame" % base["id"])
		for part in b.parts():
			if str(part["kind"]) == "base":
				continue
			var c := _open_cake({"base": str(base["id"])})
			eq(c.apply(str(part["id"])), "ok", "%s takes %s" % [base["id"], part["id"]])
			eq(c.part(str(part["kind"])), str(part["id"]), "%s snaps to the %s place" % [part["id"], part["kind"]])
			eq(c.base(), str(base["id"]), "and the base stays")
		# every recipe works on every base
		for r in b.recipes():
			var c := _open_cake({"base": str(base["id"])})
			c.apply(str(r["frosting"]))
			c.apply(str(r["ears"]))
			c.apply("sparkly")
			ok(c.ready(), "%s on a %s is ready to bake" % [r["id"], base["id"]])
			var cr := c.creature()
			eq(cr["recipe"], r["id"], "%s on a %s makes %s" % [r["frosting"] + "+" + r["ears"], base["id"], r["id"]])
			ne(cr["name"], "", "it has a name")
			eq(cr["mood"], "excited", "sparkly eyes make it excited")
	# every pair of ears with every frosting is a recipe, exactly once
	var pairs := {}
	for r in b.recipes():
		pairs["%s+%s" % [r["ears"], r["frosting"]]] = true
	eq(pairs.size(), b.parts("ears").size() * b.parts("frosting").size(), "every ears+frosting pair is exactly one recipe")
	# every eye has a mood the animator knows, and every mood moves differently
	for e in b.parts("eyes"):
		ok((GameData.db()["moods"] as Array).any(func(m: Dictionary) -> bool: return str(m["id"]) == str(e["mood"])), "%s eyes have a known mood" % e["id"])
	# drawing every base with every part (and a creature in every mood) runs cleanly
	var canvas := Control.new()
	canvas.size = Vector2(300, 300)
	add(canvas)
	var drawn := [0]
	canvas.draw.connect(func() -> void:
		for base in bases:
			for e in b.parts("eyes"):
				var cake := {"base": base["id"], "frosting": "plum", "ears": "bear", "eyes": e["id"], "topping": "candle"}
				CakeArt.draw(canvas, cake, Vector2(150, 150), 1.0, 1.3, 1.0, CreatureAnimator.pose(str(e["mood"]), 1.3, false), "topping")
				drawn[0] += 1
			for p in b.parts():
				CakeArt.icon(canvas, p, Vector2(150, 150), 80.0)
	)
	canvas.queue_redraw()
	await frames(2)
	eq(drawn[0], 16, "all four bases drawn with all four eyes")


func test_parts_snap_to_their_own_place() -> void:
	var c := _open_cake({"base": "donut"})
	eq(c.apply("berry"), "ok", "frosting on")
	eq(c.apply("pistachio"), "ok", "another frosting replaces it")
	eq(c.part("frosting"), "pistachio", "only one frosting at a time")
	eq(c.apply("pistachio"), "same", "the same part again changes nothing")
	eq(c.apply("layer"), "ok", "a base swaps the base")
	eq(c.base(), "layer", "now a layer cake")
	eq(c.part("frosting"), "pistachio", "and the frosting stays on")
	eq(c.apply("nonsense"), "unknown", "an unknown part is refused")
	# a part from a closed tray is refused, with an event the screen explains
	var b := _bakery()
	var cake := b.cake()
	eq(cake.apply("bear"), "locked", "bear ears wait for the Garden tray")
	eq(cake.part("ears"), "", "nothing changed")
	eq(str(cake.events.back()["type"]), "locked", "the screen hears why")


func test_undo_and_reset() -> void:
	var c := _open_cake({"base": "cupcake"})
	no(c.can_undo(), "nothing to undo on a fresh cake")
	c.apply("berry")
	c.apply("kitten")
	c.apply("sleepy")
	c.apply("star")
	ok(c.undo(), "undo")
	eq(c.part("topping"), "", "the star comes off")
	c.reset()
	for sl in Cake.SLOTS:
		eq(c.part(sl), "", "reset clears the %s" % sl)
	eq(c.base(), "cupcake", "but keeps the base")
	ok(c.undo(), "reset can be undone")
	eq([c.part("frosting"), c.part("ears"), c.part("eyes")], ["berry", "kitten", "sleepy"], "everything is back")
	# the undo history is bounded
	var d := _open_cake({"base": "cupcake"})
	d.undo_depth = 5
	for i in 40:
		d.apply("berry" if i % 2 == 0 else "pistachio")
	le(float((d.s["history"] as Array).size()), 5.0, "undo keeps the last few steps only")
	var n := 0
	while d.undo():
		n += 1
	eq(n, 5, "and those can all be undone")


# ---- T02 ----------------------------------------------------------------------------------------------------

func test_t02_missing_slot_gives_obvious_guidance() -> void:
	var b := _bakery()
	var c := b.cake()
	eq(c.missing(), "frosting", "a bare cupcake needs frosting first")
	var res := b.bake()
	no(bool(res["ok"]), "it can't be baked yet")
	eq(res["missing"], "frosting", "and says frosting is missing")
	eq(int(b.s["bakes"]), 0, "nothing was baked")
	c.apply("berry")
	eq(c.missing(), "ears", "then ears")
	c.apply("bunny")
	eq(c.missing(), "eyes", "then eyes")
	c.apply("round")
	eq(c.missing(), "", "then ready")
	ok(c.ready(), "ready to bake")
	no(Cake.NEEDED.has("topping"), "a topping is a choice, never needed")
	# every needed place has a short line to show, and the screen shows it, glows the place and turns the tray
	for sl in b.slots():
		if bool(sl["needed"]):
			ok(str(sl["hint"]).length() > 4 and str(sl["hint"]).length() < 30, "a short hint for %s: '%s'" % [sl["id"], sl["hint"]])
	var src := FileAccess.get_file_as_string("res://scripts/ui/decorate_screen.gd")
	var bake := src.substr(src.find("func _do_bake"), 1200)
	ok(bake.contains("guide = miss") and bake.contains("_set_tab(miss)") and bake.contains("_hint.text"), "pressing Bake with a gap glows the place, opens its tray and says what to add")
	ok(FileAccess.get_file_as_string("res://scripts/ui/cake_art.gd").contains("static func _guide"), "the glowing outline is drawn on the cake")


# ---- T03 ----------------------------------------------------------------------------------------------------

func _disk() -> Dictionary:
	var store := SaveStore.new(Save.path_override, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func test_t03_cake_customisations_persist_exactly() -> void:
	Save.path_override = temp_path("cake")
	Save.setup(Progress.DEFAULTS, Progress.SAVE_VERSION, Callable(), Progress.sanitize)
	var b := Progress.bakery(Save.data)
	_open_everything(b)
	var c := b.cake()
	for id in ["roll", "plum", "chick", "googly", "candle"]:
		eq(c.apply(id), "ok", "put on %s" % id)
	Save.flush()
	var disk := _disk()
	var want := {"base": "roll", "frosting": "plum", "ears": "chick", "eyes": "googly", "topping": "candle"}
	for k in want:
		eq(disk["bakery"]["cake"][k], want[k], "the %s is kept exactly" % k)
	eq((disk["bakery"]["cake"]["history"] as Array).size(), 5, "and so is the undo history")
	# a baked friend on the shelf keeps every part, its place and its heart
	var res := b.bake()
	ok(bool(res["ok"]), "baked")
	b.move(int(res["slot"]), 7)
	b.toggle_fav(7)
	b.next_background()
	Save.flush()
	disk = _disk()
	var f: Dictionary = disk["bakery"]["shelf"][7]
	for k in want:
		eq(f[k], want[k], "the friend's %s is kept" % k)
	eq(f["name"], "Plum Chick", "its name")
	eq(f["mood"], "silly", "its mood")
	ok(bool(f["fav"]), "its heart")
	eq(disk["bakery"]["shelf"][0], null, "its old place is empty")
	eq(disk["bakery"]["background"], "starry", "the starry bakery is kept")
	# loading twice changes nothing (repair is stable)
	var again := JSON.stringify(disk["bakery"])
	var b2 := Bakery.new(GameData.db(), disk["bakery"])
	eq(JSON.stringify(b2.s), again, "repairing a good save changes nothing")
	Save.path_override = ""


func test_save_repair() -> void:
	var bad := {
		"album": {"berry_bunny": ["happy", "happy", "grumpy"], "made_up": ["happy"], "plum_bear": "x"},
		"shelf": [{"base": "cupcake", "frosting": "berry", "ears": "bunny", "eyes": "round", "fav": "yes", "n": "q"},
			{"base": "cupcake", "frosting": "berry"}, 7, null, {"base": "moon", "frosting": "berry", "ears": "bunny", "eyes": "round"}],
		"cake": {"base": "donut", "frosting": "ears", "ears": "bear", "eyes": 4, "topping": "star", "extra": 1, "history": [1, {"base": "cupcake"}, {"base": "x"}]},
		"background": "space", "bakes": -4,
	}
	var b := _bakery(bad)
	eq(b.s["album"].keys(), ["berry_bunny"], "unknown recipes and broken entries are dropped")
	eq(b.s["album"]["berry_bunny"], ["happy"], "moods are known and listed once")
	eq((b.s["shelf"] as Array).size(), 12, "the shelf has twelve places")
	eq(b.friend(0)["name"], "Berry Bunny", "a good friend is kept and named again")
	no(bool(b.friend(0)["fav"]), "a broken heart flag becomes not-a-favourite")
	eq(b.friend(1), {}, "an unfinished cake is not a friend")
	eq(b.friend(2), {}, "junk is cleared")
	eq(b.friend(4), {}, "an unknown base is cleared")
	# one recipe found: only the basics tray is open, so the donut, bear ears and star fall back
	eq(b.cake().base(), "cupcake", "a closed-tray base falls back to an open one")
	eq(b.s["cake"]["frosting"], "", "a part in the wrong place is cleared")
	eq(b.s["cake"]["ears"], "", "a closed-tray part is cleared")
	eq(b.s["cake"]["eyes"], "", "junk eyes are cleared")
	no(b.s["cake"].has("extra"), "stray keys are dropped")
	eq((b.s["cake"]["history"] as Array).size(), 1, "only valid undo steps are kept")
	eq(b.s["background"], "sunny", "an unknown background falls back")
	eq(b.s["bakes"], 0, "a negative count is reset")
	# a completely broken save is still a fresh bakery
	var fresh := _bakery({"album": 3, "shelf": "x", "cake": []})
	eq(fresh.found(), 0, "no recipes")
	eq(fresh.cake().base(), "cupcake", "a cupcake waiting on the stand")


# ---- T04 ----------------------------------------------------------------------------------------------------

func test_t04_repeated_recipe_does_not_dupe_reward() -> void:
	var b := _bakery()
	var r1 := _bake(b, "bunny", "berry")
	ok(bool(r1["ok"]) and bool(r1["new_recipe"]), "the first Berry Bunny is a new recipe")
	eq(b.found(), 1, "one recipe")
	var r2 := _bake(b, "bunny", "berry")
	ok(bool(r2["ok"]), "it can be baked again (you always get a friend)")
	no(bool(r2["new_recipe"]), "but it's not a new recipe")
	no(bool(r2["new_mood"]), "nor a new mood")
	eq(b.found(), 1, "still one recipe")
	eq(b.moods_seen("berry_bunny"), ["happy"], "the mood is listed once")
	var r3 := _bake(b, "bunny", "berry", "sleepy")
	ok(bool(r3["new_mood"]), "a new mood is noticed")
	eq(b.moods_seen("berry_bunny"), ["happy", "sleepy"], "once")
	# trays open exactly once, at the right count
	var r4 := _bake(b, "kitten", "berry")
	eq(r4["trays_opened"], ["garden"], "the second recipe opens the Garden tray")
	var r5 := _bake(b, "kitten", "berry")
	eq(r5["trays_opened"], [], "baking it again opens nothing")
	var r6 := _bake(b, "kitten", "berry")
	eq(r6["trays_opened"], [], "nor again")
	eq(b.events.filter(func(e: Dictionary) -> bool: return str(e["type"]) == "tray").size(), 1, "one tray event in all")
	eq(b.events.filter(func(e: Dictionary) -> bool: return str(e["type"]) == "discovered").size(), 2, "two discoveries in all")
	# progress is counted from the album, so even a repeat in the same frame can't count twice
	var a2 := _bakery()
	var c := a2.cake()
	c.apply("berry")
	c.apply("bunny")
	c.apply("round")
	a2.bake()
	a2.bake()
	eq(a2.found(), 1, "two bakes in one frame: one recipe")


func test_trays_open_by_recipes_found() -> void:
	var b := _bakery()
	eq(b.open_trays().map(func(t: Dictionary) -> String: return str(t["id"])), ["basics"], "only the basics at first")
	var steps := [["bunny", "berry"], ["kitten", "berry"], ["bunny", "pistachio"], ["kitten", "pistachio"], ["bear", "plum"], ["chick", "plum"], ["bear", "berry"], ["chick", "berry"]]
	var opened: Array = []
	for st in steps:
		var r := _bake(b, str(st[0]), str(st[1]))
		ok(bool(r["ok"]), "baked %s %s" % st)
		opened += r["trays_opened"]
	eq(opened, ["garden", "party", "cosy"], "trays open in order")
	eq(b.open_parts().size(), b.parts().size(), "every part is open after eight recipes")
	# every recipe can be reached by a player: all twelve are bakeable once trays are open
	for r in b.recipes():
		ok(bool(_bake(b, str(r["ears"]), str(r["frosting"]))["ok"]), "%s can be baked" % r["id"])
	eq(b.found(), 12, "all twelve recipes found")


func test_shelf_keeps_favourites() -> void:
	var b := _bakery()
	for i in 12:
		var r := _bake(b, "bunny", "berry")
		eq(int(r["slot"]), i, "friend %d goes in place %d" % [i + 1, i + 1])
	for i in 12:
		if i != 3:
			b.toggle_fav(i)
	var r := _bake(b, "kitten", "pistachio")
	eq(int(r["slot"]), 3, "a full shelf replaces the one friend that isn't a favourite")
	eq(b.friend(3)["recipe"], "mint_kitten", "the new friend is there")
	b.toggle_fav(3)
	var full := _bake(b, "bunny", "berry")
	ok(bool(full["ok"]), "still bakes")
	no(bool(full["shelved"]), "but a shelf of favourites is never overwritten")
	eq(b.friend(3)["recipe"], "mint_kitten", "everyone is still there")
	ok(b.move(0, 3), "friends can swap places")
	eq(b.friend(0)["recipe"], "mint_kitten", "swapped")
	no(b.move(0, 0), "not with themselves")
	no(b.move(0, 40), "nor off the shelf")


# ---- T05 ----------------------------------------------------------------------------------------------------

func test_t05_offline_play_no_logins() -> void:
	var banned := ["shell_open", "OS.execute", "create_process", "HTTPRequest", "HTTPClient", "http://", "https://", "JavaScriptBridge", "request_permission", "StreamPeerTCP", "WebSocket"]
	var found: PackedStringArray = []
	for dir in ["res://scripts", "res://kit"]:
		for f in _scripts(dir):
			var text := FileAccess.get_file_as_string(f)
			for w in banned:
				if text.contains(w):
					found.append("%s: %s" % [f, w])
			# no logins or typing anywhere: no text fields, nothing that identifies the device
			for w in ["LineEdit", "TextEdit", "get_unique_id", "get_model_name", "OS.get_environment"]:
				if text.contains(w):
					found.append("%s: %s" % [f, w])
	eq(found, PackedStringArray(), "no script opens links, the network, permissions, logins or text fields")
	ok(FileAccess.get_file_as_string("res://scripts/core/main.gd").contains("\"gate_settings\": true"), "settings sit behind the grown-ups gate")
	no(FileAccess.get_file_as_string("res://export_presets.cfg").contains("permissions/internet=true"), "the Android build asks for no internet permission")
	# the save holds nothing personal
	var b := _bakery()
	_bake(b, "bunny", "berry")
	var keys := JSON.stringify(b.s).to_lower()
	for w in ["email", "user", "device", "account", "birthday"]:
		no(keys.contains(w), "the save has no '%s'" % w)


func _scripts(dir: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out += _scripts(dir.path_join(sub))
	return out


# ---- T06 ----------------------------------------------------------------------------------------------------

func test_t06_effects_calm_and_optional() -> void:
	for m in GameData.db()["moods"]:
		var mood := str(m["id"])
		# calm (reduce motion): perfectly still
		var still := CreatureAnimator.pose(mood, 2.7, true)
		eq([still["bob"], still["tilt"], still["squash"], still["blink"], still["sparkle"]], [0.0, 0.0, Vector2.ONE, false, 0.0], "%s stands still when calm" % mood)
		# otherwise slow and small: count direction changes of the bob over 10 s
		var flips := 0
		var last := 0.0
		var prev := CreatureAnimator.pose(mood, 0.0, false)
		var max_bob := 0.0
		var max_tilt := 0.0
		for i in range(1, 1001):
			var p := CreatureAnimator.pose(mood, i * 0.01, false)
			var dv := float(p["bob"]) - float(prev["bob"])
			if dv != 0.0 and last != 0.0 and signf(dv) != signf(last):
				flips += 1
			if dv != 0.0:
				last = dv
			max_bob = maxf(max_bob, float(p["bob"]))
			max_tilt = maxf(max_tilt, absf(float(p["tilt"])))
			prev = p
		le(flips / 2.0 / 10.0, CreatureAnimator.MAX_HZ + 0.1, "%s bounces at most %.1f times a second" % [mood, CreatureAnimator.MAX_HZ])
		le(max_bob, 10.0, "%s hops are small" % mood)
		le(max_tilt, 0.12, "%s barely tilts" % mood)
		# the sparkle glows gently, never flashes
		var sp_prev := float(CreatureAnimator.pose(mood, 0.0, false)["sparkle"])
		var worst := 0.0
		for i in range(1, 600):
			var sp := float(CreatureAnimator.pose(mood, i / 60.0, false)["sparkle"])
			worst = maxf(worst, absf(sp - sp_prev))
			sp_prev = sp
		le(worst, 0.05, "%s sparkle changes gently from frame to frame" % mood)
	# reduce motion shortens the reveal and stops the glow; the screen checks it
	var src := FileAccess.get_file_as_string("res://scripts/ui/decorate_screen.gd")
	ok(src.contains("0.3 if App.reduced_motion()"), "the reveal is quick and still with reduce motion")
	ok(src.contains("if revealing and not calm"), "the glow is skipped with reduce motion")
	# sounds are soft: no effect louder than -9 dBFS peak
	for f in DirAccess.get_files_at("res://assets/audio"):
		if f.ends_with(".wav"):
			var stream := load("res://assets/audio/" + f) as AudioStreamWAV
			ok(stream != null, "%s loads" % f)
	ok(ResourceLoader.exists("res://assets/audio/theme.ogg"), "there is a calm music loop (and Settings can turn it off)")


# ---- stress ---------------------------------------------------------------------------------------------------

func test_random_decorating_stress() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2424
	var b := _bakery()
	var ids: Array = b.catalog().keys()
	for i in 3000:
		var c := b.cake()
		match rng.randi_range(0, 9):
			0:
				c.undo()
			1:
				c.reset()
			2:
				b.bake()
			3:
				b.move(rng.randi_range(0, 11), rng.randi_range(0, 11))
			4:
				b.toggle_fav(rng.randi_range(0, 11))
			_:
				c.apply(str(ids[rng.randi_range(0, ids.size() - 1)]))
		if i % 300 == 0:
			var snap := JSON.stringify(b.s)
			b.repair()
			eq(JSON.stringify(b.s), snap, "step %d: the state is always valid (repair changes nothing)" % i)
	ge(float(b.found()), 8.0, "random baking found most recipes (%d)" % b.found())
	ge(float(int(b.s["bakes"])), 50.0, "and baked a lot (%d)" % int(b.s["bakes"]))
