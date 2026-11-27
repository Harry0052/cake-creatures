extends Screen
## The decorating counter. The cake sits on its stand; the trays below hold
## bases, frostings, ears, eyes and toppings (parts from trays not open yet
## are greyed, with what opens them). Drag a part anywhere onto the cake - it
## snaps to its own place - or just tap it. Undo takes back the last change;
## the bin clears the decorations. Bake: if something is missing, its place on
## the cake glows, the tray turns to it and a short line says what to add
## (T02); otherwise the cake wakes up as a creature - the frosting swirls into
## a tail and the eyes blink - and joins the shelf. Calm: no flashing, and
## with reduce motion on the creature simply appears (T06).

const TABS := [["base", "Bases", "grid"], ["frosting", "Frosting", "heart"], ["ears", "Ears", "star"], ["eyes", "Eyes", "eye"], ["topping", "Toppings", "plus"]]

var bakery: Bakery
var cake: Cake
var tab: String = "base"
var guide: String = ""
var alive: float = 0.0
var revealing: bool = false
var drag_id: String = ""
var drag_pos: Vector2
var _t: float = 0.0
var _stage: Stage
var _ghost: Ghost
var _cards: Array = []
var _tabs: Dictionary = {}
var _hint: Label
var _undo: KitButton
var _bake: KitButton
var _leaving: bool = false
var _coach: Coach
var _coach_wait: float = 0.0


class Stage extends Control:
	var screen: Variant

	func _init(p: Variant) -> void:
		screen = p
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		screen.draw_stage(self)


class Ghost extends Control:
	var screen: Variant

	func _init(p: Variant) -> void:
		screen = p
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if str(screen.drag_id) == "":
			return
		var p: Dictionary = screen.bakery.catalog()[str(screen.drag_id)]
		CakeArt.icon(self, p, screen.drag_pos + Vector2(0, -30), 96.0, float(screen._t))


## A part in the tray: drag it to the cake, or tap it.
class Card extends Control:
	var screen: Variant
	var id: String = ""
	var _held: bool = false
	var _start: Vector2

	func _init(p: Variant) -> void:
		screen = p
		mouse_filter = Control.MOUSE_FILTER_STOP
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(72, 92)

	func _gui_input(event: InputEvent) -> void:
		if id == "":
			return
		var at := Vector2.ZERO
		if event is InputEventMouse:
			at = get_global_rect().position + (event as InputEventMouse).position
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			if (event as InputEventMouseButton).pressed:
				_held = true
				_start = at
				screen.drag_begin(id, at)
			elif _held:
				_held = false
				screen.drag_end(at, at.distance_to(_start) < 14.0)
			accept_event()
		elif event is InputEventMouseMotion and _held:
			screen.drag_move(at)
			accept_event()

	func _draw() -> void:
		if id == "":
			return
		var p: Dictionary = screen.bakery.catalog()[id]
		var open: bool = screen.bakery.tray_open(str(p["tray"]))
		var on: bool = screen.cake.part("base" if str(p["kind"]) == "base" else str(p["kind"])) == id or (str(p["kind"]) == "base" and screen.cake.base() == id)
		var tray_col := Color("FFFFFF")
		for t in screen.bakery.trays():
			if str(t["id"]) == str(p["tray"]):
				tray_col = Color(str(t["color"])).lerp(Color.WHITE, 0.55)
		var r := Rect2(Vector2.ZERO, size)
		Draw.rounded_rect(self, r, tray_col if open else Color("EFE6DA"), 16.0)
		Draw.rounded_outline(self, r, Pal.PISTACHIO_DEEP if on else Color(0, 0, 0, 0.12), 16.0, 3.0 if on else 2.0)
		if screen.drag_id == id:
			return
		CakeArt.icon(self, p, r.get_center() - Vector2(0, 4), minf(size.x, size.y) * 0.86, float(screen._t))
		if not open:
			Draw.rounded_rect(self, r, Color(1, 1, 1, 0.55), 16.0)
			draw_set_transform(r.get_center() - Vector2(12, 12), 0.0, Vector2.ONE)
			KitIcon.paint(self, "lock", Pal.INK_SOFT)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _enter() -> void:
	bakery = Progress.bakery(Save.data)
	cake = bakery.cake()
	Save.flush()
	App.set_state("TUTORIAL" if not bool(Save.data["tutorial_complete"]) else "PLAYING")
	Audio.play_music("theme")
	var bg := ColorRect.new()
	bg.color = Pal.CREAM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 640.0)
	add_child(safe)
	var col := UI.vbox(8)
	safe.add_child(col)
	var top := UI.hbox(8)
	col.add_child(top)
	var pause := UI.icon_button("pause", 60.0, "secondary")
	pause.name = "PauseButton"
	pause.pressed.connect(func() -> void: App.pause())
	top.add_child(pause)
	var title := UI.label("Decorate", 26, Pal.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_undo = UI.icon_button("undo", 60.0, "secondary")
	_undo.name = "UndoButton"
	_undo.pressed.connect(_do_undo)
	top.add_child(_undo)
	var reset := UI.icon_button("trash", 60.0, "secondary")
	reset.name = "ResetButton"
	reset.pressed.connect(_do_reset)
	top.add_child(reset)
	_stage = Stage.new(self)
	_stage.name = "Stage"
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size = Vector2(0, 220)
	col.add_child(_stage)
	_hint = UI.label("", 20, Pal.BERRY_DEEP, true)
	_hint.name = "HintLabel"
	col.add_child(_hint)
	var tabs := UI.hbox(6)
	col.add_child(tabs)
	for tb in TABS:
		var b := UI.icon_button(str(tb[2]), 56.0, "secondary")
		b.name = "Tab%sButton" % str(tb[0]).to_pascal_case()
		b.tooltip_text = str(tb[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var kind := str(tb[0])
		b.pressed.connect(func() -> void: _set_tab(kind))
		tabs.add_child(b)
		_tabs[kind] = b
	var row := UI.hbox(8)
	row.name = "Tray"
	col.add_child(row)
	for i in 4:
		var c := Card.new(self)
		row.add_child(c)
		_cards.append(c)
	_bake = UI.button("Bake!", "primary", "star")
	_bake.name = "BakeButton"
	_bake.custom_minimum_size.y = 72
	_bake.pressed.connect(_do_bake)
	col.add_child(_bake)
	_ghost = Ghost.new(self)
	add_child(_ghost)
	_coach = Coach.new()
	_coach.max_width = 250.0
	_coach.font_size = 20.0
	_coach.bubble_color = Pal.WHITE
	_coach.text_color = Pal.INK
	add_child(_coach)
	var start := cake.missing()
	_set_tab(start if start != "" and start != "base" else "frosting")
	_refresh()


func _set_tab(kind: String) -> void:
	tab = kind
	var ids: Array = bakery.parts(kind).map(func(p: Dictionary) -> String: return str(p["id"]))
	for i in _cards.size():
		var c: Card = _cards[i]
		c.id = str(ids[i]) if i < ids.size() else ""
		c.name = "Part%sButton" % c.id.to_pascal_case() if c.id != "" else "EmptyPart%d" % i
		c.visible = c.id != ""
		c.queue_redraw()
	for k in _tabs:
		(_tabs[k] as KitButton).set_kind("primary" if k == kind else "secondary")


func _refresh() -> void:
	_undo.disabled = not cake.can_undo() or revealing
	_bake.disabled = revealing
	for c in _cards:
		(c as Control).queue_redraw()
	_update_coach()


func _update_coach() -> void:
	if _coach == null or not is_inside_tree():
		return
	if App.state != "TUTORIAL" or revealing or drag_id != "" or App.modal_count() > 0:
		_coach.hide_hint()
		return
	var first: Control = _cards[0]
	if _stage.size.y < 10.0 or first.size.y < 10.0:
		return  # not laid out yet: placed on the next frame
	# the bubble sits on the countertop, under the cake, never over the buttons
	var counter_y := _stage.get_global_rect().end.y - 34.0
	var miss := cake.missing()
	if miss != "":
		var at := first.get_global_rect().get_center()
		_coach.gap = maxf(24.0, at.y - counter_y)
		_coach.path_to = _stage.get_global_rect().get_center()
		_coach.show_hint("Drag it onto the cake!", at, "path", "above")
	else:
		var at := _bake.get_global_rect().get_center()
		_coach.gap = maxf(24.0, at.y - counter_y)
		_coach.show_hint("Now bake it!", at, "tap", "above")


# ---- parts -------------------------------------------------------------------------------------------------

func drag_begin(id: String, at: Vector2) -> void:
	if revealing or _leaving:
		return
	drag_id = id
	drag_pos = at
	_coach.hide_hint()
	Audio.play("tap", -8.0)


func drag_move(at: Vector2) -> void:
	drag_pos = at


func drag_end(at: Vector2, was_tap: bool) -> void:
	if drag_id == "":
		return
	var id := drag_id
	drag_id = ""
	# snap-safe: anywhere on the cake (the whole stage) counts
	if was_tap or _stage.get_global_rect().has_point(at):
		_put(id)
	else:
		Audio.play("back", -8.0)
	_refresh()


func _put(id: String) -> void:
	var r := cake.apply(id)
	match r:
		"ok":
			Audio.play("pop")
			App.haptic(12)
			if guide != "" and cake.missing() != guide:
				guide = ""
				_hint.text = ""
			var next := cake.missing()
			if next != "" and next != "base" and bakery.catalog()[id]["kind"] != "topping":
				_set_tab(next)
			Save.flush()
		"locked":
			var p: Dictionary = bakery.catalog()[id]
			for t in bakery.trays():
				if str(t["id"]) == str(p["tray"]):
					App.toast("Find %d recipes to open the %s tray!" % [int(t["needs"]), str(t["name"])])
			Audio.play("boop", -6.0)
	cake.events.clear()


func _do_undo() -> void:
	if cake.undo():
		Audio.play("back")
		Save.flush()
	_refresh()


func _do_reset() -> void:
	if revealing:
		return
	cake.reset()
	guide = ""
	_hint.text = ""
	Audio.play("swish", -4.0)
	Save.flush()
	_refresh()


# ---- baking ------------------------------------------------------------------------------------------------

func _do_bake() -> void:
	if revealing or _leaving:
		return
	var miss := cake.missing()
	if miss != "":
		# T02: the missing place glows on the cake, the tray turns to it, and a short line says what to add
		guide = miss
		if miss != "base":
			_set_tab(miss)
		for sl in bakery.slots():
			if str(sl["id"]) == miss:
				_hint.text = str(sl["hint"])
		if miss == "base":
			_hint.text = "Pick a cake base!"
		Audio.play("boop", -4.0)
		Fx.punch(_tabs.get(miss, _bake), 0.15)
		return
	revealing = true
	_coach.hide_hint()
	_refresh()
	var res := bakery.bake()
	if App.state == "TUTORIAL":
		Save.data["tutorial_complete"] = true
	Save.flush()
	App.set_state("RESULTS")
	Audio.play("bake")
	var secs := 0.3 if App.reduced_motion() else float(GameData.db()["tuning"]["reveal_secs"])
	var tw := create_tween()
	tw.tween_property(self, "alive", 1.0, secs).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if not is_inside_tree():
		return
	Audio.play("awake")
	await get_tree().create_timer(0.1 if App.reduced_motion() else 0.6).timeout
	if not is_inside_tree():
		return
	_show_result(res)


func _show_result(res: Dictionary) -> void:
	var cr: Dictionary = res["creature"]
	var m := KitModal.new(str(cr["name"]), false, 380.0)
	m.name = "CreatureModal"
	var pic := FriendPic.new(cr)
	pic.name = "NewFriend"
	m.add(pic)
	var line := "A new recipe for the album!" if bool(res["new_recipe"]) else ("A new mood: %s!" % str(cr["mood"]) if bool(res["new_mood"]) else "Another %s - it's %s!" % [str(cr["name"]), str(cr["mood"])])
	var l := UI.body(line, 20, Pal.INK)
	l.name = "FriendLine"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.add(l)
	if not bool(res["shelved"]):
		var full := UI.body("The shelf is full of favourites - un-heart one to make room.", 17, Pal.INK_SOFT)
		full.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		m.add(full)
	for tid in res["trays_opened"]:
		for t in bakery.trays():
			if str(t["id"]) == str(tid):
				m.add(UI.label("New tray: %s!" % str(t["name"]), 20, Pal.PISTACHIO_DEEP, true))
				Audio.play("unlock", -2.0)
	m.add_button("Bake another", "primary", "again", Callable(), "star")
	m.add_button("To the shelf", "secondary", "shelf", Callable(), "home")
	if bool(res["new_recipe"]):
		Audio.play("chime", -2.0)
	App.push_modal(m)
	var choice: String = await m.closed
	# a fresh cake on the stand (same base), ready for the next friend
	cake.reset()
	(cake.s["history"] as Array).clear()
	Save.flush()
	if choice == "shelf":
		_leaving = true
		App.go("bakery", {})
		return
	revealing = false
	alive = 0.0
	guide = ""
	_hint.text = ""
	App.set_state("PLAYING")
	_set_tab("frosting")
	_refresh()


class FriendPic extends Control:
	var cr: Dictionary
	var _t: float = 0.0

	func _init(p_cr: Dictionary) -> void:
		cr = p_cr
		custom_minimum_size = Vector2(220, 210)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		draw_circle(size * 0.5, size.y * 0.48, Color("FBEBD6"))
		var calm := App.reduced_motion()
		CakeArt.draw(self, cr, size * 0.5 + Vector2(0, 14), 0.82, _t, 1.0, CreatureAnimator.pose(str(cr["mood"]), _t, calm))


func leave_to_bakery() -> void:
	if _leaving:
		return
	_leaving = true
	Save.flush()
	App.go("bakery", {})


func on_back() -> bool:
	if revealing:
		return true
	App.pause()
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		drag_id = ""
		if Save != null and cake != null:
			Save.flush()


func _process(delta: float) -> void:
	_t += delta
	_coach_wait -= delta
	if _coach_wait <= 0.0:
		_coach_wait = 0.25
		_update_coach()
	if _stage != null:
		_stage.queue_redraw()
		_ghost.queue_redraw()


func draw_stage(ci: Control) -> void:
	if cake == null:
		return
	var r := Rect2(Vector2.ZERO, ci.size)
	# the warm countertop and the cake stand
	ci.draw_rect(Rect2(0, r.size.y * 0.72, r.size.x, r.size.y * 0.28), Pal.COUNTER)
	ci.draw_rect(Rect2(0, r.size.y * 0.72, r.size.x, 6), Pal.COUNTER_DEEP)
	var scale := clampf(minf(r.size.x / 260.0, r.size.y / 250.0), 0.7, 1.8)
	var at := Vector2(r.size.x * 0.5, r.size.y * 0.5 + 10 * scale)
	Draw.ellipse(ci, at + Vector2(0, 86 * scale), Vector2(110, 14) * scale, Color("FFFFFF"), 32)
	Draw.ellipse(ci, at + Vector2(0, 90 * scale), Vector2(110, 10) * scale, Color("E6DCD0"), 32)
	var calm := App.reduced_motion()
	var pose := CreatureAnimator.pose(cake.creature()["mood"], _t, calm) if alive > 0.0 else {}
	if revealing and not calm:
		Draw.glow(ci, at, 150.0 * scale * (0.6 + 0.4 * alive), Draw.alpha(Color("FFF1C9"), 0.5 * alive), 18)
	CakeArt.draw(ci, cake.s, at, scale, _t, alive, pose, guide)
