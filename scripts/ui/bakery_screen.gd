extends Screen
## The bakery: the display shelf of baked friends (three shelves of four),
## moving gently in their moods. Tap a friend to see it and make it a
## favourite (favourites stay when the shelf is full); drag a friend to
## another place on the shelf (ShelfPlacement). Swap between the sunny and the
## starry bakery. One big button goes to the decorating counter.

var bakery: Bakery
var _t: float = 0.0
var _slots: Array = []
var drag_from: int = -1
var drag_pos: Vector2
var _shelf: Control
var _art: Control


class Slot extends Control:
	var screen: Variant
	var index: int
	var _held: bool = false
	var _start: Vector2

	func _init(p: Variant, i: int) -> void:
		screen = p
		index = i
		mouse_filter = Control.MOUSE_FILTER_STOP
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(72, 84)

	func _gui_input(event: InputEvent) -> void:
		var at := Vector2.ZERO
		if event is InputEventMouse:
			at = get_global_rect().position + (event as InputEventMouse).position
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			if (event as InputEventMouseButton).pressed:
				_held = true
				_start = at
				screen.press(index, at)
			elif _held:
				_held = false
				screen.release(index, at, at.distance_to(_start) < 14.0)
			accept_event()
		elif event is InputEventMouseMotion and _held:
			screen.drag_pos = at
			accept_event()

	func _draw() -> void:
		screen.draw_slot(self, index)


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	bakery = Progress.bakery(Save.data)
	var bgd := bakery.background()
	var bg := ColorRect.new()
	bg.color = Color(str(bgd["wall"]))
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 640.0)
	add_child(safe)
	var col := UI.vbox(10)
	safe.add_child(col)
	var top := UI.hbox(8)
	col.add_child(top)
	var home := UI.icon_button("home", 60.0, "secondary")
	home.name = "HomeButton"
	home.sound = "back"
	home.pressed.connect(func() -> void: App.go("home", {}))
	top.add_child(home)
	var count := UI.badge("%d of %d recipes" % [bakery.found(), bakery.recipes().size()], Pal.WHITE, Pal.INK, 18)
	count.name = "RecipeCount"
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(count)
	var swap := UI.icon_button("eye", 60.0, "secondary")
	swap.name = "BackgroundButton"
	swap.pressed.connect(func() -> void:
		var b := Progress.bakery(Save.data)
		b.next_background()
		Save.flush()
		App.go("bakery", {}, true))
	top.add_child(swap)
	var album := UI.icon_button("book", 60.0, "secondary")
	album.name = "AlbumButton"
	album.pressed.connect(func() -> void: App.go("album", {}))
	top.add_child(album)
	_shelf = Control.new()
	_shelf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_shelf)
	var art := ShelfArt.new(self)
	_art = art
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shelf.add_child(art)
	var grid := GridContainer.new()
	grid.name = "Shelf"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 14)
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.offset_left = 8
	grid.offset_right = -8
	grid.offset_top = 8
	grid.offset_bottom = -8
	_shelf.add_child(grid)
	for i in bakery.shelf_size():
		var sl := Slot.new(self, i)
		sl.name = "Friend%dButton" % (i + 1)
		grid.add_child(sl)
		_slots.append(sl)
	var go := UI.button("Decorate a cake", "primary", "star")
	go.name = "DecorateButton"
	go.custom_minimum_size.y = 80
	go.pressed.connect(func() -> void: App.go("decorate", {}))
	col.add_child(go)
	Fx.rise_in(go, 0.05)


class ShelfArt extends Control:
	var screen: Variant

	func _init(p: Variant) -> void:
		screen = p
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var bgd: Dictionary = screen.bakery.background()
		var plank := Color(str(bgd["shelf"]))
		if str(bgd["id"]) == "starry":
			for k in 14:
				Draw.star(self, Vector2(fposmod(k * 83.0 + 20.0, size.x), fposmod(k * 131.0, size.y)), 4.0, Color(1, 1, 0.8, 0.6))
		# a plank under each row of friends
		var slots: Array = screen._slots
		for i in range(0, slots.size(), 3):
			var r := (slots[i] as Control).get_global_rect()
			var y := r.end.y - get_global_rect().position.y - 4.0
			Draw.rounded_rect(self, Rect2(0, y, size.x, 12), plank, 4.0)
			draw_rect(Rect2(0, y + 10, size.x, 4), plank.darkened(0.25))


func press(i: int, at: Vector2) -> void:
	if not bakery.friend(i).is_empty():
		drag_from = i
		drag_pos = at


func release(i: int, at: Vector2, was_tap: bool) -> void:
	var from := drag_from
	drag_from = -1
	if from < 0:
		return
	if was_tap:
		_friend_card(from)
		return
	for j in _slots.size():
		if (_slots[j] as Control).get_global_rect().has_point(at) and j != from:
			if bakery.move(from, j):
				Audio.play("pop", -4.0)
				Save.flush()
			return


func _friend_card(i: int) -> void:
	var f := bakery.friend(i)
	var m := KitModal.new(str(f["name"]), true, 360.0)
	m.name = "FriendModal"
	var pic := DecorateFriend.new(f)
	m.add(pic)
	m.add(UI.label("It's %s." % str(f["mood"]), 20, Pal.INK, true))
	var fav := bool(f.get("fav", false))
	m.add_button("Not a favourite" if fav else "Favourite", "primary", "fav", Callable(), "heart")
	m.add_button("Back to the shelf", "secondary", "ok", Callable(), "home")
	App.push_modal(m)
	var res: String = await m.closed
	if res == "fav":
		bakery.toggle_fav(i)
		Save.flush()
		Audio.play("chime", -6.0)


class DecorateFriend extends Control:
	var cr: Dictionary
	var _t: float = 0.0

	func _init(p: Dictionary) -> void:
		cr = p
		custom_minimum_size = Vector2(200, 190)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		CakeArt.draw(self, cr, size * 0.5 + Vector2(0, 14), 0.75, _t, 1.0, CreatureAnimator.pose(str(cr["mood"]), _t, App.reduced_motion()))


func on_back() -> bool:
	App.go("home", {})
	return true


func _process(delta: float) -> void:
	_t += delta
	for s in _slots:
		(s as Control).queue_redraw()
	if _art != null:
		_art.queue_redraw()


func draw_slot(ci: Control, i: int) -> void:
	var f := bakery.friend(i)
	if f.is_empty():
		ci.draw_circle(Vector2(ci.size.x * 0.5, ci.size.y - 16.0), 6.0, Color(1, 1, 1, 0.35))
		return
	# a friend stands on its plank (its feet at the bottom of its place)
	var s := minf(ci.size.x / 200.0, ci.size.y / 180.0)
	var a := CakeArt.anchors(str(f["base"]))
	var at := Vector2(ci.size.x * 0.5, ci.size.y - 6.0 - (float(a["feet_y"]) + 4.0) * s)
	if drag_from == i:
		at = drag_pos - ci.get_global_rect().position
	CakeArt.draw(ci, f, at, s, _t + i, 1.0, CreatureAnimator.pose(str(f["mood"]), _t + i * 0.7, App.reduced_motion()))
	if bool(f.get("fav", false)):
		Draw.heart(ci, Vector2(ci.size.x - 14, 14), 16.0, Pal.BERRY_DEEP)
