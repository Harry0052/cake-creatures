extends Screen
## Home: a cupcake friend bouncing on the counter, one big PLAY button to the
## bakery, and the album. The settings button asks a grown-up first.


class Hello extends Control:
	var _t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(0, size.y * 0.78, size.x, size.y * 0.22), Pal.COUNTER)
		var s := minf(size.x / 260.0, size.y / 250.0)
		var calm := App.reduced_motion()
		var friend := {"base": "cupcake", "frosting": "berry", "ears": "bunny", "eyes": "round", "topping": "cherry"}
		CakeArt.draw(self, friend, Vector2(size.x * 0.5, size.y * 0.5), s, _t, 1.0, CreatureAnimator.pose("happy", _t, calm))


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	var bakery := Progress.bakery(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.CREAM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(16.0, 560.0)
	add_child(safe)
	var col := UI.vbox(12)
	safe.add_child(col)
	var top := UI.hbox(8)
	col.add_child(top)
	var badge := UI.badge("%d of %d recipes" % [bakery.found(), bakery.recipes().size()], Pal.WHITE, Pal.INK, 18)
	badge.name = "ProgressBadge"
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(badge)
	top.add_child(UI.spacer(true))
	var settings := UI.icon_button("gear", 56.0, "secondary")
	settings.name = "SettingsButton"
	settings.pressed.connect(func() -> void: Panels.open_settings())
	top.add_child(settings)
	var logo := UI.vbox(0)
	logo.name = "Logo"
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(logo)
	logo.add_child(UI.snug(UI.fit(UI.title("CAKE", 54.0 / UI.text_scale, Pal.BERRY_DEEP)), 0.8))
	logo.add_child(UI.snug(UI.fit(UI.title("CREATURES", 54.0 / UI.text_scale, Pal.PLUM)), 0.8))
	col.add_child(Hello.new())
	var play := UI.button("PLAY", "primary", "play")
	play.name = "PlayButton"
	play.custom_minimum_size.y = 84
	play.pressed.connect(func() -> void: App.go("bakery", {}))
	col.add_child(play)
	Fx.rise_in(play, 0.05)
	var album := UI.button("Album", "secondary", "book")
	album.name = "AlbumButton"
	album.custom_minimum_size.y = 72
	album.pressed.connect(func() -> void: App.go("album", {}))
	col.add_child(album)


func on_back() -> bool:
	return false
