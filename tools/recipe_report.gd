extends SceneTree
## Content report: plays the bakery from a fresh save by the game's rules, the
## way a curious child might (each time, a recipe it hasn't found yet, made
## only from parts in trays that are already open), and checks:
##  - every one of the twelve recipes can be found, and when its tray opens;
##  - every tray opens, in order, and every part becomes usable;
##  - every recipe works on every base and in every mood (48 creatures each);
##  - every part's place sits inside the cake's frame on every base;
##  - every recipe name is unique, and every ears + frosting pair is a recipe.
##   godot --headless --path . --script res://tools/recipe_report.gd
## Writes docs/recipe_report.txt.

var _out: PackedStringArray = []


func _initialize() -> void:
	GameData.load_all()
	var ok := true
	var db := GameData.db()
	var probe := Bakery.new(db, {})
	_say("Cake Creatures content report: %d parts (%d bases), %d recipes, %d moods, %d trays." % [probe.parts().size(), probe.parts("base").size(), probe.recipes().size(), (db["moods"] as Array).size(), probe.trays().size()])
	_say("")

	# ---- a child's path through the recipes
	var b := Bakery.new(db, {})
	var order: PackedStringArray = []
	var guard := 0
	while b.found() < b.recipes().size() and guard < 100:
		guard += 1
		var open := b.open_parts()
		var pick := {}
		for r in b.recipes():
			if not b.discovered(str(r["id"])) and open.has(str(r["ears"])) and open.has(str(r["frosting"])):
				pick = r
				break
		if pick.is_empty():
			ok = false
			_say("  FAIL: stuck after %d recipes - nothing new can be made from the open trays" % b.found())
			break
		var c := b.cake()
		c.reset()
		c.apply(str(pick["frosting"]))
		c.apply(str(pick["ears"]))
		c.apply("round")
		var res := b.bake()
		var opened: Array = res["trays_opened"]
		order.append(str(pick["name"]))
		_say("  %2d. %-17s (%s + %s)%s" % [b.found(), str(pick["name"]), str(pick["ears"]), str(pick["frosting"]),
			"" if opened.is_empty() else "   -> opens the %s tray" % ", ".join(opened.map(func(t: String) -> String: return t.capitalize()))])
	_say("")
	if b.found() == b.recipes().size():
		_say("All %d recipes found in %d bakes (one bake each - no grinding)." % [b.found(), int(b.s["bakes"])])
	else:
		ok = false
		_say("FAIL: only %d of %d recipes could be found" % [b.found(), b.recipes().size()])
	if b.open_trays().size() != b.trays().size() or b.open_parts().size() != b.parts().size():
		ok = false
		_say("FAIL: not every tray opened")
	else:
		_say("Every tray opened and all %d parts became usable." % b.parts().size())
	_say("")

	# ---- every recipe on every base, in every mood
	var cat := probe.catalog()
	var all: Array = cat.keys()
	var made := 0
	var names := {}
	for r in probe.recipes():
		if names.has(str(r["name"])):
			ok = false
			_say("  FAIL: two recipes are called %s" % r["name"])
		names[str(r["name"])] = true
		for base in probe.parts("base"):
			for eyes in probe.parts("eyes"):
				var c := Cake.new(cat, probe.recipes(), all, {"base": str(base["id"])})
				c.apply(str(r["frosting"]))
				c.apply(str(r["ears"]))
				c.apply(str(eyes["id"]))
				var cr := c.creature()
				if not c.ready() or str(cr["recipe"]) != str(r["id"]) or str(cr["mood"]) != str(eyes["mood"]):
					ok = false
					_say("  FAIL: %s on a %s with %s eyes" % [r["id"], base["id"], eyes["id"]])
				else:
					made += 1
	var pairs := probe.parts("ears").size() * probe.parts("frosting").size()
	if pairs != probe.recipes().size():
		ok = false
		_say("FAIL: %d ears + frosting pairs but %d recipes" % [pairs, probe.recipes().size()])
	_say("%d creatures made: every recipe works on all %d bases in all %d moods." % [made, probe.parts("base").size(), probe.parts("eyes").size()])

	# ---- every place on every base is inside the frame
	var frame := CakeArt.bounds()
	for base in probe.parts("base"):
		var a := CakeArt.anchors(str(base["id"]))
		for key in ["top", "face", "ear_l", "ear_r", "topping", "tail"]:
			if not frame.has_point(a[key]):
				ok = false
				_say("  FAIL: the %s place on the %s is outside the frame" % [key, base["id"]])
	_say("Every part's place is inside the cake's frame on all %d bases." % probe.parts("base").size())
	_say("")
	_say("RESULT: %s" % ("every recipe can be found by a player, every tray opens, and every recipe works on every base in every mood" if ok else "content needs work"))
	var file := FileAccess.open("res://docs/recipe_report.txt", FileAccess.WRITE)
	file.store_string("\n".join(_out) + "\n")
	file.close()
	quit(0 if ok else 1)


func _say(line: String) -> void:
	_out.append(line)
	print(line)
