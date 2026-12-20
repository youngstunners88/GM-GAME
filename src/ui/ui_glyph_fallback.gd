extends RefCounted

const FALLBACK_PATH := "res://src/assets/fonts/ui_glyph_fallback.ttf"

## Every font a player-facing string is drawn with. ThemeDB.fallback_font is
## added at runtime (Godot's built-in default theme font).
const UI_FONT_PATHS: Array[String] = [
	"res://src/episode2/assets/weapons/armory/western_bookman.otf",
]

## Fonts kept alive here so the resource cache hands every preload() of the
## same path this exact object, fallback included.
static var _held: Array[Font] = []


## Gives every UI font the glyph fallback. Safe to call more than once.
static func install() -> void:
	var fallback: Font = load(FALLBACK_PATH) as Font
	if fallback == null:
		push_error("[UiGlyphFallback] missing " + FALLBACK_PATH)
		return
	for font in ui_fonts():
		_add_fallback(font, fallback)


## The fonts the gate checks: the default theme font plus every UI face.
static func ui_fonts() -> Array[Font]:
	var out: Array[Font] = []
	if ThemeDB.fallback_font != null:
		out.append(ThemeDB.fallback_font)
	for path in UI_FONT_PATHS:
		var f: Font = load(path) as Font
		if f != null:
			out.append(f)
			if not _held.has(f):
				_held.append(f)
	return out


static func _add_fallback(font: Font, fallback: Font) -> void:
	if font == fallback or font.fallbacks.has(fallback):
		return
	var list: Array[Font] = font.fallbacks.duplicate()
	list.append(fallback)
	font.fallbacks = list
