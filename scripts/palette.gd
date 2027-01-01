class_name Palette
## Field-notebook paper against a dark shaft.

static var paper := Color("efe0c4")
static var card := Color("fffaf0")
static var ink := Color("33211a")
static var soft := Color("76594a")
static var line := Color("dcc6a0")
const ORANGE := Color("c94f0c")
const GREEN := Color("2c7a45")
const BLUE := Color("1f5f99")
const NIGHT := Color("1a1210")
const GOLD := Color("ffd35a")

static func apply(high_contrast: bool) -> void:
	paper = Color("ffffff") if high_contrast else Color("efe0c4")
	card = Color("ffffff") if high_contrast else Color("fffaf0")
	ink = Color("000000") if high_contrast else Color("33211a")
	soft = Color("2b2b2b") if high_contrast else Color("76594a")
	line = Color("000000") if high_contrast else Color("dcc6a0")
