class_name Progress
extends RefCounted
## SaveV1 (kid-safe: nothing personal, nothing typed): the recipe album, the
## shelf of baked friends, the background, and the cake on the stand.

const SAVE_VERSION := 1

const DEFAULTS := {
	"settings": {},
	# empty on purpose: the save store keeps an empty-default dictionary whole, and Bakery.repair()
	# checks every field of it (a listed key here would make the store drop every unlisted one)
	"bakery": {},
}


static func sanitize(d: Dictionary) -> void:
	if typeof(d.get("bakery")) != TYPE_DICTIONARY:
		d["bakery"] = {}
	var b := Bakery.new(GameData.db(), d["bakery"])
	if typeof(d.get("completed_level_ids")) == TYPE_ARRAY:
		for id in b.s["album"]:
			if not (d["completed_level_ids"] as Array).has(str(id)):
				(d["completed_level_ids"] as Array).append(str(id))


static func bakery(d: Dictionary) -> Bakery:
	return Bakery.new(GameData.db(), d["bakery"])
