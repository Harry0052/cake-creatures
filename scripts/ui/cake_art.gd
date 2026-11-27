class_name CakeArt
extends RefCounted
## Glossy candy-coloured cakes, drawn in their own pixels (a cake is about 200
## px wide; callers scale it). Four bases (cupcake, layer cake, donut, swiss
## roll), each with the same anchors - where the frosting, the eyes, the ears
## and the topping go - so every base takes every part (T01). `alive` (0..1)
## turns a cake into a creature: little feet, a smile and rosy cheeks, and the
## frosting swirling out into a tail. `guide` names an empty slot to outline
## gently (T02).

const FROSTINGS := {"berry": "EE9CBA", "pistachio": "A3C9A3", "plum": "9C7FA0"}


## Where things go on each base (cake pixels, y down, origin at the cake's centre).
static func anchors(base: String) -> Dictionary:
	match base:
		"layer":
			return {"top": Vector2(0, -62), "face": Vector2(0, 8), "ear_l": Vector2(-46, -70), "ear_r": Vector2(46, -70), "topping": Vector2(0, -88), "feet_y": 74.0, "half_w": 78.0, "tail": Vector2(84, 30)}
		"donut":
			return {"top": Vector2(0, -26), "face": Vector2(0, 12), "ear_l": Vector2(-52, -40), "ear_r": Vector2(52, -40), "topping": Vector2(0, -58), "feet_y": 56.0, "half_w": 84.0, "tail": Vector2(88, 14)}
		"roll":
			return {"top": Vector2(-6, -38), "face": Vector2(-18, 8), "ear_l": Vector2(-62, -44), "ear_r": Vector2(26, -44), "topping": Vector2(-6, -66), "feet_y": 50.0, "half_w": 88.0, "tail": Vector2(96, 4)}
	return {"top": Vector2(0, -30), "face": Vector2(0, 14), "ear_l": Vector2(-40, -48), "ear_r": Vector2(40, -48), "topping": Vector2(0, -66), "feet_y": 72.0, "half_w": 62.0, "tail": Vector2(66, 30)}


## The rectangle a cake occupies (cake pixels), ears and topping included.
static func bounds() -> Rect2:
	return Rect2(-110, -130, 220, 220)


static func draw(ci: CanvasItem, cake: Dictionary, at: Vector2, scale: float, t: float = 0.0, alive: float = 0.0, pose: Dictionary = {}, guide: String = "") -> void:
	var a := anchors(str(cake.get("base", "cupcake")))
	var bob := float(pose.get("bob", 0.0)) * alive
	var tilt := float(pose.get("tilt", 0.0)) * alive
	var sq: Vector2 = pose.get("squash", Vector2.ONE)
	if alive <= 0.0:
		sq = Vector2.ONE
	ci.draw_set_transform(at + Vector2(0, -bob * scale), tilt, Vector2(scale * sq.x, scale * sq.y))
	# a soft shadow, then little feet when alive
	Draw.ellipse(ci, Vector2(0, float(a["feet_y"]) + bob + 6), Vector2(float(a["half_w"]) * 0.9, 9), Color(0, 0, 0, 0.12), 24)
	if alive > 0.0:
		for sd in [-1.0, 1.0]:
			Draw.ellipse(ci, Vector2(sd * float(a["half_w"]) * 0.45, float(a["feet_y"]) - 2), Vector2(14, 9) * alive, Pal.SPONGE.darkened(0.15), 16)
	# the tail: frosting swirling out of the side
	var fr := str(cake.get("frosting", ""))
	if alive > 0.0 and fr != "":
		_tail(ci, a["tail"], alive, Color(FROSTINGS.get(fr, "EE9CBA")), t)
	_base(ci, str(cake.get("base", "cupcake")))
	if fr != "":
		_frosting(ci, str(cake.get("base", "cupcake")), Color(FROSTINGS.get(fr, "EE9CBA")), a)
	var ears := str(cake.get("ears", ""))
	if ears != "":
		_ears(ci, ears, a, Color(FROSTINGS.get(fr, "F2C98A")) if fr != "" else Pal.SPONGE)
	var eyes := str(cake.get("eyes", ""))
	if eyes != "":
		_eyes(ci, eyes, a["face"], bool(pose.get("blink", false)) and alive > 0.5, t)
	if alive > 0.0:
		var f: Vector2 = a["face"]
		Draw.arc(ci, f + Vector2(0, 22), 9.0, 0.3, PI - 0.3, Pal.INK, 3.0)
		for sd in [-1.0, 1.0]:
			ci.draw_circle(f + Vector2(sd * 34, 18), 8.0 * alive, Color(0.95, 0.5, 0.6, 0.4))
	var tp := str(cake.get("topping", ""))
	if tp != "":
		_topping(ci, tp, a["topping"], t, alive)
	if float(pose.get("sparkle", 0.0)) > 0.08 and alive > 0.0:
		var k := float(pose["sparkle"])
		for i in 3:
			var p: Vector2 = a["topping"] + Vector2((i - 1) * 46, -14 - (i % 2) * 12)
			Draw.star(ci, p, 6.0 * k, Draw.alpha(Color("FFF1A8"), 0.4 + 0.4 * k))
	if guide != "":
		_guide(ci, guide, a, t)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _base(ci: CanvasItem, base: String) -> void:
	var sponge := Pal.SPONGE
	match base:
		"layer":
			Draw.rounded_rect(ci, Rect2(-78, 10, 156, 64), sponge.darkened(0.05), 14.0)
			Draw.rounded_rect(ci, Rect2(-78, 36, 156, 8), Color("FFF3DC"), 4.0)
			Draw.rounded_rect(ci, Rect2(-60, -52, 120, 66), sponge, 14.0)
			Draw.rounded_rect(ci, Rect2(-60, -22, 120, 7), Color("FFF3DC"), 3.0)
		"donut":
			Draw.ellipse(ci, Vector2(0, 14), Vector2(84, 50), sponge.darkened(0.08), 40)
			Draw.ellipse(ci, Vector2(0, 8), Vector2(80, 46), sponge, 40)
		"roll":
			Draw.rounded_rect(ci, Rect2(-88, -30, 150, 80), sponge, 30.0)
			ci.draw_circle(Vector2(62, 10), 40.0, sponge.darkened(0.06))
			for k in 4:
				Draw.arc(ci, Vector2(62, 10), 8.0 + k * 8.0, 0.0 + k, TAU * 0.8 + k, Color("FFF3DC"), 4.0)
		_:
			# a cupcake: a pleated wrapper and a sponge dome
			var wrap := PackedVector2Array([Vector2(-60, 14), Vector2(60, 14), Vector2(46, 72), Vector2(-46, 72)])
			ci.draw_colored_polygon(wrap, Color("F7B6C9"))
			for k in 7:
				var x := -52.0 + k * 17.0
				ci.draw_line(Vector2(x, 16), Vector2(x * 0.78, 70), Color("E08AA6"), 3.0, true)
			Draw.ellipse(ci, Vector2(0, 8), Vector2(64, 30), sponge, 32)


static func _frosting(ci: CanvasItem, base: String, col: Color, a: Dictionary) -> void:
	var top: Vector2 = a["top"]
	var hi := col.lightened(0.3)
	match base:
		"layer":
			Draw.rounded_rect(ci, Rect2(-64, -58, 128, 22), col, 11.0)
			for k in 5:
				var x := -52.0 + k * 26.0
				Draw.capsule(ci, Vector2(x, -40), Vector2(x, -30 + (k % 2) * 10), 7.0, col)
			Draw.rounded_rect(ci, Rect2(-50, -56, 60, 6), hi, 3.0)
		"donut":
			Draw.ellipse(ci, Vector2(0, -2), Vector2(74, 34), col, 36)
			for k in 4:
				var x2 := -48.0 + k * 32.0
				Draw.capsule(ci, Vector2(x2, 18), Vector2(x2, 24 + (k % 2) * 8), 7.0, col)
			Draw.ellipse(ci, Vector2(0, 6), Vector2(18, 10), Pal.CREAM.darkened(0.1), 20)
			Draw.ellipse(ci, Vector2(-26, -16), Vector2(22, 6), hi, 16)
		"roll":
			Draw.rounded_rect(ci, Rect2(-84, -36, 140, 22), col, 11.0)
			for k in 4:
				var x3 := -70.0 + k * 34.0
				Draw.capsule(ci, Vector2(x3, -18), Vector2(x3, -10 + (k % 2) * 8), 7.0, col)
		_:
			# a cupcake swirl: three stacked soft rolls
			Draw.ellipse(ci, top + Vector2(0, 22), Vector2(66, 22), col.darkened(0.06), 32)
			Draw.ellipse(ci, top + Vector2(0, 8), Vector2(52, 20), col, 32)
			Draw.ellipse(ci, top + Vector2(0, -8), Vector2(34, 16), col.lightened(0.06), 28)
			ci.draw_circle(top + Vector2(0, -20), 10.0, col.lightened(0.1))
			Draw.ellipse(ci, top + Vector2(-18, 0), Vector2(16, 5), hi, 12)


static func _ears(ci: CanvasItem, ears: String, a: Dictionary, col: Color) -> void:
	var inner := Color("F9C8D6")
	for side in ["ear_l", "ear_r"]:
		var p: Vector2 = a[side]
		var sd := -1.0 if side == "ear_l" else 1.0
		match ears:
			"bunny":
				var pts := PackedVector2Array()
				for i in 20:
					var ang := TAU * i / 20.0
					pts.append(p + Vector2(cos(ang) * 13.0, sin(ang) * 34.0 - 28.0).rotated(sd * 0.18))
				ci.draw_colored_polygon(pts, col.lightened(0.15))
				Draw.ellipse(ci, p + Vector2(sd * 4, -30), Vector2(6, 22), inner, 16)
			"kitten":
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-16, 6), p + Vector2(16, 6), p + Vector2(sd * 6, -30)]), col.lightened(0.1))
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 2), p + Vector2(8, 2), p + Vector2(sd * 4, -18)]), inner)
			"bear":
				ci.draw_circle(p + Vector2(0, -4), 18.0, col.lightened(0.05))
				ci.draw_circle(p + Vector2(0, -4), 9.0, inner)
			"chick":
				if sd > 0:
					continue
				for k in 3:
					var base_p: Vector2 = (Vector2(a["ear_l"]) + Vector2(a["ear_r"])) * 0.5 + Vector2(0, 4)
					var tip := base_p + Vector2((k - 1) * 14.0, -38.0 + absf(k - 1) * 8.0)
					Draw.capsule(ci, base_p, tip, 7.0, Color("F6D25E"))


static func _eyes(ci: CanvasItem, eyes: String, f: Vector2, blink: bool, t: float) -> void:
	for sd in [-1.0, 1.0]:
		var e := f + Vector2(sd * 20, 0)
		if blink and eyes != "googly":
			ci.draw_line(e - Vector2(8, 0), e + Vector2(8, 0), Pal.INK, 3.5, true)
			continue
		match eyes:
			"sleepy":
				Draw.arc(ci, e, 9.0, 0.2, PI - 0.2, Pal.INK, 3.5)
			"sparkly":
				ci.draw_circle(e, 11.0, Pal.INK)
				Draw.star(ci, e + Vector2(-2, -2), 6.0, Color("FFF1A8"))
				ci.draw_circle(e + Vector2(4, 4), 2.0, Pal.WHITE)
			"googly":
				ci.draw_circle(e, 13.0, Pal.WHITE)
				Draw.ring(ci, e, 13.0, Pal.INK, 2.0, 20)
				ci.draw_circle(e + Vector2(sd * 3, 4), 6.0, Pal.INK)
			_:
				ci.draw_circle(e, 9.0, Pal.INK)
				ci.draw_circle(e + Vector2(-3, -3), 3.0, Pal.WHITE)


static func _topping(ci: CanvasItem, tp: String, p: Vector2, t: float, alive: float) -> void:
	match tp:
		"sprinkles":
			var cols := [Pal.BERRY, Pal.PISTACHIO, Color("8FC5E8"), Color("F6D25E")]
			for k in 8:
				var q := p + Vector2(-30 + k * 9, 18 + (k % 3) * 5)
				ci.draw_line(q, q + Vector2(4, -3 + (k % 2) * 6), cols[k % 4], 4.0, true)
		"cherry":
			ci.draw_line(p + Vector2(0, 0), p + Vector2(10, -20), Color("5E8F3A"), 3.0, true)
			ci.draw_circle(p + Vector2(0, 6), 12.0, Color("D9475E"))
			ci.draw_circle(p + Vector2(-4, 2), 3.5, Color(1, 1, 1, 0.7))
		"star":
			Draw.star(ci, p + Vector2(0, 2), 16.0, Color("F6D25E"))
			Draw.star(ci, p + Vector2(0, 2), 8.0, Color("FFF1A8"))
		"candle":
			Draw.rounded_rect(ci, Rect2(p + Vector2(-5, -16), Vector2(10, 30)), Color("8FC5E8"), 3.0)
			for k in 3:
				ci.draw_line(p + Vector2(-5, -10 + k * 9), p + Vector2(5, -6 + k * 9), Pal.WHITE, 2.0)
			var fl := 1.0 + 0.08 * sin(t * PI * 1.4)
			Draw.ellipse(ci, p + Vector2(0, -24), Vector2(5, 9) * fl, Color("FFB547"), 14)
			Draw.ellipse(ci, p + Vector2(0, -22), Vector2(2.5, 5) * fl, Color("FFF1A8"), 10)


## The frosting tail: a soft swirl curling out of the side as the creature wakes.
static func _tail(ci: CanvasItem, at: Vector2, k: float, col: Color, t: float) -> void:
	var pts := PackedVector2Array()
	var n := int(18 * k) + 2
	for i in n:
		var u := i / 17.0
		var ang := u * TAU * 0.9
		pts.append(at + Vector2(u * 26.0 + cos(ang) * 10.0 * u, -u * 24.0 + sin(ang) * 10.0 * u))
	if pts.size() >= 2:
		ci.draw_polyline(pts, col.darkened(0.08), 13.0, true)
		ci.draw_polyline(pts, col, 9.0, true)


## A gentle dashed outline where a missing part goes (T02).
static func _guide(ci: CanvasItem, slot: String, a: Dictionary, t: float) -> void:
	var col := Draw.alpha(Pal.BERRY_DEEP, 0.55 + 0.35 * (0.5 + 0.5 * sin(t * PI * 1.2)))
	match slot:
		"frosting":
			_dashed_ellipse(ci, a["top"], Vector2(64, 26), col)
		"ears":
			_dashed_ellipse(ci, a["ear_l"] + Vector2(0, -18), Vector2(20, 26), col)
			_dashed_ellipse(ci, a["ear_r"] + Vector2(0, -18), Vector2(20, 26), col)
		"eyes":
			_dashed_ellipse(ci, a["face"], Vector2(44, 18), col)
		"topping":
			_dashed_ellipse(ci, a["topping"], Vector2(20, 20), col)


static func _dashed_ellipse(ci: CanvasItem, c: Vector2, r: Vector2, col: Color) -> void:
	for k in 16:
		var a0 := TAU * k / 16.0
		var a1 := a0 + TAU / 32.0
		ci.draw_line(c + Vector2(cos(a0) * r.x, sin(a0) * r.y), c + Vector2(cos(a1) * r.x, sin(a1) * r.y), col, 4.0, true)


## A part on its own, for the trays: centred at `at`, fitting `size`.
static func icon(ci: CanvasItem, part: Dictionary, at: Vector2, size: float, t: float = 0.0, locked: bool = false) -> void:
	var k := size / 150.0
	var id := str(part.get("id", ""))
	match str(part.get("kind", "")):
		"base":
			draw(ci, {"base": id}, at + Vector2(0, size * 0.05), k * 0.95, t)
		"frosting":
			ci.draw_set_transform(at + Vector2(0, size * 0.12), 0.0, Vector2(k * 1.4, k * 1.4))
			_frosting(ci, "cupcake", Color(FROSTINGS.get(id, "EE9CBA")), anchors("cupcake"))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"ears":
			ci.draw_set_transform(at + Vector2(0, size * 0.34), 0.0, Vector2(k * 1.9, k * 1.9))
			var a := {"ear_l": Vector2(-20, 0), "ear_r": Vector2(20, 0)}
			_ears(ci, id, a, Pal.SPONGE.darkened(0.18))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"eyes":
			ci.draw_set_transform(at, 0.0, Vector2(k * 1.8, k * 1.8))
			_eyes(ci, id, Vector2.ZERO, false, t)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"topping":
			ci.draw_set_transform(at + Vector2(0, size * 0.06), 0.0, Vector2(k * 1.9, k * 1.9))
			_topping(ci, id, Vector2.ZERO, t, 0.0)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
