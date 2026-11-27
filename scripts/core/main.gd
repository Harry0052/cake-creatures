extends Node
## Boot: load content and the save file, configure the UI kit, start the flow.
## A children's game: settings sit behind the grown-ups gate, there are no
## links, ads, purchases, accounts or logins, no losing, and every sound can
## be switched off at once.

const HOW_TO_PLAY := "For grown-ups: Cake Creatures is a calm creative game for young children.\n\nChoose a cake base, then drag frosting, ears and eyes onto the cake (a topping is a bonus). A part dropped anywhere on the cake snaps to its own place; tapping a part works too. Undo takes back the last change.\n\nTap Bake: the cake always wakes up as a little animal friend. If something is missing, the empty place glows and the tray shows what to add. The ears choose the animal and the frosting its flavour: those two make each of the 12 recipes, shown in the album with their ingredients - no guessing needed. The eyes choose a mood.\n\nFriends live on the bakery shelf; tap one to make it a favourite (favourites stay when the shelf is full). New recipes open themed trays of ingredients. Reduce motion keeps the friends still.\n\nThe game works offline, has no accounts or logins, shows no ads, has no purchases, no chat, no links and collects nothing. Settings are behind this grown-ups question."


func _ready() -> void:
	GameData.load_all()
	Save.setup(Progress.DEFAULTS, Progress.SAVE_VERSION, Callable(), Progress.sanitize)
	var body: FontFile = load("res://assets/fonts/Nunito-Variable.ttf")
	var display: FontFile = load("res://assets/fonts/Baloo2-Variable.ttf")
	UI.configure(Pal.ui(), UI.weight(body, 700), UI.weight(body, 800), UI.weight(display, 800), 24.0)
	UI.text_scale = 1.15 if bool(Save.setting("large_text", false)) else 1.0
	Save.settings_changed.connect(_on_setting)
	apply_mute()
	App.start(self, {
		"screens": {
			"home": load("res://scenes/home.tscn"),
			"bakery": load("res://scenes/bakery.tscn"),
			"decorate": load("res://scenes/decorate.tscn"),
			"album": load("res://scenes/album.tscn"),
		},
		"first": "home",
		"bg": Pal.CREAM,
		"gate_settings": true,
		"pause_modal": _pause_modal,
		"how_to_play": _how_to_play,
		"extra_toggles": [{"label": "All sound off", "key": "mute_all", "icon": "sound_on"}],
		"version": "Cake Creatures %s" % str(ProjectSettings.get_setting("application/config/version", "1.0.0")),
		"credits": "Cake Creatures\nGame design, cakes, creatures, code, art and sound are original to this project.\n\nFonts: Nunito and Baloo 2, used under the SIL Open Font License 1.1.",
	})


func _how_to_play() -> void:
	App.push_modal(Panels.text_modal("For grown-ups", HOW_TO_PLAY))


## The pause menu: nothing is ever lost - play on, settings, or the bakery.
static func _pause_modal() -> KitModal:
	var m := KitModal.new("Paused", true, 360.0)
	m.add_button("Resume", "primary", "resume", Callable(), "play")
	m.add_action("Settings", "secondary", func() -> void: Panels.open_settings(), "gear")
	m.add_action("Bakery", "ghost", func() -> void:
		m.close("bakery")
		App.resume()
		if App.current != null and App.current.has_method("leave_to_bakery"):
			App.current.call("leave_to_bakery")
		else:
			App.go("bakery"), "home")
	return m


func _on_setting(key: String) -> void:
	if key == "mute_all":
		apply_mute()


## "All sound off" silences everything at once: music, sounds, every bus.
static func apply_mute() -> void:
	AudioServer.set_bus_mute(0, bool(Save.setting("mute_all", false)))
