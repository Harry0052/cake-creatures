class_name Pal
extends RefCounted
## Cake Creatures palette: glossy candy colours on a warm countertop. The four
## blueprint tokens are VANILLA, BERRY, PISTACHIO and PLUM; everything else is
## derived. Text is dark plum ink on light - checked for contrast.

const VANILLA := Color("FFE1B5")
const BERRY := Color("EE9CBA")
const PISTACHIO := Color("A3C9A3")
const PLUM := Color("69516C")

const CREAM := Color("FFF6EA")
const COUNTER := Color("E9C9A0")
const COUNTER_DEEP := Color("B98F62")
const BERRY_DEEP := Color("A8456B")
const PISTACHIO_DEEP := Color("3F7A45")
const PLUM_DEEP := Color("4A3550")
const SPONGE := Color("F2C98A")
const INK := Color("3A2A3E")
const INK_SOFT := Color("5E4C62")
const WHITE := Color("FFFFFF")


static func ui() -> Dictionary:
	return {
		"bg": CREAM,
		"surface": WHITE,
		"surface_alt": Color("FBEBD6"),
		"primary": BERRY,
		"on_primary": INK,
		"accent": PLUM,
		"on_accent": WHITE,
		"text": INK,
		"text_dim": INK_SOFT,
		"danger": BERRY_DEEP,
		"success": PISTACHIO_DEEP,
		"outline": Color(0, 0, 0, 0.13),
	}
