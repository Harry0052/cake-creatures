class_name Cake
extends RefCounted
## A cake on the decorating stand (CakeRecipe + DecorSlots). It has a base and
## four decoration slots - frosting, ears, eyes and a topping. A part goes to
## the slot for its kind wherever it is dropped on the cake ("snap-safe"),
## replacing what was there; a part from a tray that isn't open yet is
## refused. Undo takes back the last change; reset clears the decorations.
## Ready to bake needs a frosting, ears and eyes; missing() says which comes
## first, for the gentle hint (T02). The cake's look decides the creature
## (TraitResolver): the ears give the animal, the frosting its flavour (the
## two make the recipe), the base its body, the eyes its mood.
## `s` is the cake dictionary in the save, edited in place.

const SLOTS := ["frosting", "ears", "eyes", "topping"]
const NEEDED := ["frosting", "ears", "eyes"]

var catalog: Dictionary        # id -> part (IngredientCatalog)
var recipes: Array
var open_ids: Array
var undo_depth: int = 20
var s: Dictionary
var events: Array[Dictionary] = []


func _init(p_catalog: Dictionary, p_recipes: Array, p_open: Array, state: Dictionary) -> void:
	catalog = p_catalog
	recipes = p_recipes
	open_ids = p_open
	s = state
	repair()


func kind(id: String) -> String:
	return str(catalog.get(id, {}).get("kind", ""))


func part(slot: String) -> String:
	return str(s.get(slot, ""))


func base() -> String:
	return str(s.get("base", ""))


func _snapshot() -> Dictionary:
	var out := {"base": base()}
	for sl in SLOTS:
		out[sl] = part(sl)
	return out


func _remember() -> void:
	var h: Array = s["history"]
	h.append(_snapshot())
	while h.size() > undo_depth:
		h.pop_front()


## Puts a part on the cake, in its own slot. Returns "ok", "same", "locked" or "unknown".
func apply(id: String) -> String:
	if not catalog.has(id):
		return "unknown"
	if not open_ids.has(id):
		events.append({"type": "locked", "part": id})
		return "locked"
	var k := kind(id)
	var slot := "base" if k == "base" else k
	if str(s.get(slot, "")) == id:
		return "same"
	_remember()
	s[slot] = id
	events.append({"type": "placed", "part": id, "slot": slot})
	return "ok"


func remove(slot: String) -> bool:
	if not SLOTS.has(slot) or part(slot) == "":
		return false
	_remember()
	s[slot] = ""
	return true


func can_undo() -> bool:
	return not (s["history"] as Array).is_empty()


func undo() -> bool:
	if not can_undo():
		return false
	var prev: Dictionary = (s["history"] as Array).pop_back()
	for key in prev:
		s[key] = prev[key]
	events.append({"type": "undo"})
	return true


## Clears every decoration (the base stays). Undoable.
func reset() -> void:
	if SLOTS.all(func(sl: String) -> bool: return part(sl) == ""):
		return
	_remember()
	for sl in SLOTS:
		s[sl] = ""
	events.append({"type": "reset"})


## The first needed slot still empty ("" when ready to bake).
func missing() -> String:
	if base() == "":
		return "base"
	for sl in NEEDED:
		if part(sl) == "":
			return sl
	return ""


func ready() -> bool:
	return missing() == ""


## The recipe this cake makes (from its ears and frosting), or {}.
func recipe() -> Dictionary:
	for r in recipes:
		if str(r["ears"]) == part("ears") and str(r["frosting"]) == part("frosting"):
			return r
	return {}


## The creature this cake becomes: every trait it has, resolved (TraitResolver).
func creature() -> Dictionary:
	var r := recipe()
	var ears: Dictionary = catalog.get(part("ears"), {})
	var eyes: Dictionary = catalog.get(part("eyes"), {})
	return {
		"base": base(), "frosting": part("frosting"), "ears": part("ears"), "eyes": part("eyes"), "topping": part("topping"),
		"recipe": str(r.get("id", "")), "name": str(r.get("name", "")), "animal": str(ears.get("animal", "")), "mood": str(eyes.get("mood", "happy")),
	}


## Makes any loaded cake valid, in place: only open parts, each in the slot for its kind.
func repair() -> void:
	var b := str(s.get("base", "")) if typeof(s.get("base")) == TYPE_STRING else ""
	if kind(b) != "base" or not open_ids.has(b):
		b = ""
		for id in open_ids:
			if kind(str(id)) == "base":
				b = str(id)
				break
	s["base"] = b
	for sl in SLOTS:
		var id := str(s.get(sl, "")) if typeof(s.get(sl)) == TYPE_STRING else ""
		s[sl] = id if (kind(id) == sl and open_ids.has(id)) else ""
	if typeof(s.get("history")) != TYPE_ARRAY:
		s["history"] = []
	var clean: Array = []
	for h in s["history"]:
		if typeof(h) == TYPE_DICTIONARY:
			var ok := kind(str(h.get("base", ""))) == "base" and open_ids.has(str(h.get("base", "")))
			for sl in SLOTS:
				var v := str(h.get(sl, ""))
				if v != "" and (kind(v) != sl or not open_ids.has(v)):
					ok = false
			if ok:
				clean.append(h)
	(s["history"] as Array).assign(clean.slice(maxi(0, clean.size() - undo_depth)))
	for key in s.keys():
		if key != "base" and key != "history" and not SLOTS.has(key):
			s.erase(key)
