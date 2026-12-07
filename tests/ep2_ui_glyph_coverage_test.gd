extends Node
## EP2 UI GLYPH COVERAGE (FIX THE SHIT F1, founder 2026-12-06, image3: "These numbers keep appearing in the game. I dont
## ever want to see them in the game again."). The "numbers" were missing-glyph boxes: Godot draws a box with the hex
## code inside for any character the font cannot draw. The Episode 2 HUD's Bookman has only ASCII, and the browser has
## no system font to fall back to, so a curly apostrophe in "Dude’s stables" became two boxes on itch.
##
## This gate walks every string literal the game can put on screen (src/**/*.gd, .tscn, .tres, .json; comments and
## log-only calls skipped) and checks each non-ASCII character against EVERY UI font the game draws with, fallbacks
## included, exactly as GameManager installs them at boot. Any undrawable codepoint fails with file:line U+XXXX font.
## Mutation check: comment out the install() call in GameManager._ready() and the gate fails on U+2026, U+2192, ...
## Run: godot --headless res://tests/ep2_ui_glyph_coverage_test.tscn
const UiGlyphs := preload("res://src/ui/ui_glyph_fallback.gd")
const EXTS := ["gd", "tscn", "tres", "json"]
## Data that never reaches the screen (model rigs, asset manifests).
const SKIP_DIRS := ["res://src/assets/models", "res://src/episode2/extras", "res://src/episode2/assets"]
## Calls whose text only goes to the log, never to a Label.
const LOG_ONLY := ["push_warning(", "push_error(", "print(", "printerr(", "print_rich(", "assert("]
var failures := 0
var checked_chars := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("EP2_UI_GLYPH_COVERAGE")
	# The fallback is installed by the GameManager autoload, which ran before this scene.
	var fonts: Array[Font] = UiGlyphs.ui_fonts()
	check("two UI fonts in play (theme default + Western Bookman)", fonts.size() >= 2, "got %d" % fonts.size())
	var fallback: Font = load(UiGlyphs.FALLBACK_PATH) as Font
	check("the glyph fallback face ships", fallback != null)
	for f in fonts:
		check("%s carries the glyph fallback" % _font_name(f), f.fallbacks.has(fallback))
	# image3's exact moment: the Dude's stables objective, drawn with the HUD's Bookman.
	var bookman: Font = load(UiGlyphs.UI_FONT_PATHS[0]) as Font
	for cp in [0x2019, 0x2026, 0x00D7, 0x2713, 0x2192, 0x25B8, 0x25B2, 0x25BC, 0x2715, 0x2022, 0x2605, 0x25C2]:
		check("the HUD Bookman draws U+%04X %s" % [cp, String.chr(cp)], bookman.has_char(cp))
	var gt := FileAccess.get_file_as_string("res://src/episode2/chamber/gold_town.gd")
	check("the stables objective uses a straight apostrophe (image3's line)", gt.contains("Mount your horse at Dude's stables") and not gt.contains("Dude’s stables"))
	var bad: Array[String] = []
	for path in _walk("res://src"):
		_scan(path, fonts, bad)
	check("every on-screen character in src/ is drawable by every UI font (%d checked)" % checked_chars, bad.is_empty(),
		"\n      " + "\n      ".join(bad.slice(0, 40)))
	check("the scan saw the HUD text (sanity)", checked_chars > 100, str(checked_chars))
	print("EP2_UI_GLYPH_COVERAGE: %s" % ("ALL PASS" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(1 if failures > 0 else 0)


func _font_name(f: Font) -> String:
	return f.resource_path.get_file() if f.resource_path != "" else "theme default font"


func _walk(dir: String) -> Array[String]:
	var out: Array[String] = []
	if dir in SKIP_DIRS:
		return out
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for sub in d.get_directories():
		if not sub.begins_with("."):
			out.append_array(_walk(dir.path_join(sub)))
	for f in d.get_files():
		if f.get_extension() in EXTS:
			out.append(dir.path_join(f))
	return out


func _scan(path: String, fonts: Array[Font], bad: Array[String]) -> void:
	var text := FileAccess.get_file_as_string(path)
	var lines := text.split("\n")
	for i in lines.size():
		var line: String = lines[i]
		var s := line.strip_edges()
		if s.begins_with("#") or s.begins_with(";"):
			continue
		var log_only := false
		for call in LOG_ONLY:
			if s.contains(call):
				log_only = true
		if log_only:
			continue
		var in_str := false
		var esc := false
		for j in line.length():
			var c := line.unicode_at(j)
			if in_str:
				if esc:
					esc = false
				elif c == 92:          # backslash
					esc = true
				elif c == 34:          # closing quote
					in_str = false
				elif c > 126:
					checked_chars += 1
					for f in fonts:
						if not f.has_char(c):
							bad.append("%s:%d U+%04X %s  font=%s" % [path, i + 1, c, String.chr(c), _font_name(f)])
			else:
				if c == 35 and path.get_extension() == "gd":   # '#' starts a comment outside a string
					break
				if c == 34:
					in_str = true
