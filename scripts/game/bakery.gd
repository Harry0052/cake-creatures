class_name Bakery
extends RefCounted
## The player's progress (RecipeAlbumSave): the recipes discovered (the
## album, each with the moods it has been seen in), the display shelf of baked
## friends (ShelfPlacement - favourites are kept when the shelf is full), the
## themed trays open (from how many recipes have been found), the bakery's
## background, and the cake on the decorating stand. Baking always makes a
## friend; a recipe is discovered only once, however often it is baked (T04).
## `s` is the "bakery" dictionary in the save, edited in place.

var db: Dictionary
var s: Dictionary
var events: Array[Dictionary] = []


func _init(p_db: Dictionary, state: Dictionary) -> void:
	db = p_db
	s = state
	repair()


# ---- content -----------------------------------------------------------------------------------

func catalog() -> Dictionary:
	var out := {}
	for p in db["parts"]:
		out[str(p["id"])] = p
	return out


func parts(kind: String = "") -> Array:
	return (db["parts"] as Array).filter(func(p: Dictionary) -> bool: return kind == "" or str(p["kind"]) == kind)


func recipes() -> Array:
	return db["recipes"]


func recipe(id: String) -> Dictionary:
	for r in recipes():
		if str(r["id"]) == id:
			return r
	return {}


func trays() -> Array:
	return db["trays"]


func slots() -> Array:
	return db["slots"]


func shelf_size() -> int:
	return int(db["tuning"]["shelf_slots"])


# ---- trays -------------------------------------------------------------------------------------

func found() -> int:
	return (s["album"] as Dictionary).size()


func tray_open(tid: String) -> bool:
	for t in trays():
		if str(t["id"]) == tid:
			return found() >= int(t["needs"])
	return false


func open_trays() -> Array:
	return trays().filter(func(t: Dictionary) -> bool: return tray_open(str(t["id"])))


## Every part in an open tray.
func open_parts() -> Array:
	return (db["parts"] as Array).filter(func(p: Dictionary) -> bool: return tray_open(str(p["tray"]))).map(func(p: Dictionary) -> String: return str(p["id"]))


func cake() -> Cake:
	var c := Cake.new(catalog(), recipes(), open_parts(), s["cake"])
	c.undo_depth = int(db["tuning"]["undo_depth"])
	return c


# ---- baking ------------------------------------------------------------------------------------

func discovered(rid: String) -> bool:
	return (s["album"] as Dictionary).has(rid)


func moods_seen(rid: String) -> Array:
	return s["album"].get(rid, [])


## Bakes the cake on the stand. Always makes a friend when the cake is ready.
## Returns {"ok", "creature", "new_recipe", "new_mood", "shelved", "slot", "trays_opened"}.
func bake() -> Dictionary:
	var c := cake()
	var out := {"ok": false, "creature": {}, "new_recipe": false, "new_mood": false, "shelved": false, "slot": -1, "trays_opened": []}
	if not c.ready():
		out["missing"] = c.missing()
		return out
	var cr := c.creature()
	out["ok"] = true
	out["creature"] = cr
	var before := open_trays().size()
	var rid := str(cr["recipe"])
	if rid != "":
		if not discovered(rid):
			s["album"][rid] = []
			out["new_recipe"] = true
			events.append({"type": "discovered", "recipe": rid})
		var ms: Array = s["album"][rid]
		if not ms.has(str(cr["mood"])):
			ms.append(str(cr["mood"]))
			out["new_mood"] = not bool(out["new_recipe"])
	var slot := _shelf_slot()
	if slot >= 0:
		var friend := cr.duplicate()
		friend["fav"] = false
		friend["n"] = int(s["bakes"])
		(s["shelf"] as Array)[slot] = friend
		out["shelved"] = true
		out["slot"] = slot
	var now := open_trays()
	for i in range(before, now.size()):
		(out["trays_opened"] as Array).append(str(now[i]["id"]))
		events.append({"type": "tray", "tray": str(now[i]["id"])})
	s["bakes"] = int(s["bakes"]) + 1
	return out


## Where a new friend goes: the first empty place, else the oldest that isn't a favourite, else nowhere.
func _shelf_slot() -> int:
	var shelf: Array = s["shelf"]
	for i in shelf.size():
		if typeof(shelf[i]) != TYPE_DICTIONARY:
			return i
	var oldest := -1
	var oldest_n := 1 << 30
	for i in shelf.size():
		var f: Dictionary = shelf[i]
		if not bool(f.get("fav", false)) and int(f.get("n", 0)) < oldest_n:
			oldest = i
			oldest_n = int(f.get("n", 0))
	if oldest >= 0:
		return oldest
	return -1


func friend(i: int) -> Dictionary:
	var shelf: Array = s["shelf"]
	return shelf[i] if i >= 0 and i < shelf.size() and typeof(shelf[i]) == TYPE_DICTIONARY else {}


func toggle_fav(i: int) -> bool:
	var f := friend(i)
	if f.is_empty():
		return false
	f["fav"] = not bool(f.get("fav", false))
	return true


## Swaps two places on the shelf (dragging a friend to another place).
func move(i: int, j: int) -> bool:
	var shelf: Array = s["shelf"]
	if i < 0 or j < 0 or i >= shelf.size() or j >= shelf.size() or i == j or friend(i).is_empty():
		return false
	var tmp: Variant = shelf[i]
	shelf[i] = shelf[j]
	shelf[j] = tmp
	return true


func background() -> Dictionary:
	for b in db["backgrounds"]:
		if str(b["id"]) == str(s["background"]):
			return b
	return db["backgrounds"][0]


func next_background() -> void:
	var bs: Array = db["backgrounds"]
	var i := 0
	for k in bs.size():
		if str(bs[k]["id"]) == str(s["background"]):
			i = k
	s["background"] = str(bs[(i + 1) % bs.size()]["id"])


# ---- repair ------------------------------------------------------------------------------------

func repair() -> void:
	for key in ["album", "cake"]:
		if typeof(s.get(key)) != TYPE_DICTIONARY:
			s[key] = {}
	for rid in (s["album"] as Dictionary).keys():
		if recipe(str(rid)).is_empty() or typeof(s["album"][rid]) != TYPE_ARRAY:
			s["album"].erase(rid)
			continue
		var ms: Array = []
		for m in s["album"][rid]:
			if (db["moods"] as Array).any(func(x: Dictionary) -> bool: return str(x["id"]) == str(m)) and not ms.has(str(m)):
				ms.append(str(m))
		(s["album"][rid] as Array).assign(ms)
	if typeof(s.get("shelf")) != TYPE_ARRAY:
		s["shelf"] = []
	var shelf: Array = s["shelf"]
	while shelf.size() < shelf_size():
		shelf.append(null)
	while shelf.size() > shelf_size():
		shelf.pop_back()
	var cat := catalog()
	var open := open_parts()
	for i in shelf.size():
		if typeof(shelf[i]) != TYPE_DICTIONARY:
			shelf[i] = null
			continue
		# a friend is a baked cake: it must be a complete, real cake; its name and traits are resolved again
		var fb: Variant = (shelf[i] as Dictionary).get("base")
		var c := Cake.new(cat, recipes(), cat.keys(), (shelf[i] as Dictionary).duplicate())
		if typeof(fb) != TYPE_STRING or c.kind(str(fb)) != "base" or not c.ready():
			shelf[i] = null
			continue
		var cr := c.creature()
		var keep_fav: bool = bool((shelf[i] as Dictionary).get("fav", false)) if typeof((shelf[i] as Dictionary).get("fav")) == TYPE_BOOL else false
		var n: int = int((shelf[i] as Dictionary).get("n", i)) if typeof((shelf[i] as Dictionary).get("n")) in [TYPE_INT, TYPE_FLOAT] else i
		(shelf[i] as Dictionary).clear()
		(shelf[i] as Dictionary).merge(cr)
		shelf[i]["fav"] = keep_fav
		shelf[i]["n"] = n
	if typeof(s.get("background")) != TYPE_STRING or not (db["backgrounds"] as Array).any(func(b: Dictionary) -> bool: return str(b["id"]) == str(s["background"])):
		s["background"] = str(db["backgrounds"][0]["id"])
	if not (typeof(s.get("bakes")) in [TYPE_INT, TYPE_FLOAT]) or not is_finite(float(s["bakes"])) or int(s["bakes"]) < 0:
		s["bakes"] = 0
	s["bakes"] = int(s["bakes"])
	# a new baker's stand: a cupcake, ready to decorate
	if (s["cake"] as Dictionary).is_empty():
		s["cake"]["base"] = "cupcake"
	cake()  # repairs the cake in place
