extends Node
## FIX THE SHIT 4 J8 (founder 2026-12-14, the Sharps weapon card with the two gloves circled: "Why!!!!!!! This is not the display!!!!").
## The card (src/episode2/assets/weapons/armory/sharps_buffalo_icon.png, rendered by tools/ep2_blender/render_weapon_icons.py --which
## sharps) laid two first-person gloves flat along the rifle's side: they read as hands painted onto the gun. Q-J8 default: the card shows
## the GUN ONLY, seen from the Winchester card's raised angle. This gate reads the card the selector shows:
##   - no glove / leaf green on it (an opaque pixel with G > 1.2 R and G > 1.25 B; the old card: 11% of the gun, the new: none);
##   - the gun fills the card's width like the Winchester's (>= 85%) and is not cropped at its edges.
const CARD := "res://src/episode2/assets/weapons/armory/sharps_buffalo_icon.png"
var _checks := 0
var _fails := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(CARD))
	check("the Sharps card loads at 640 x 320", img != null and img.get_width() == 640 and img.get_height() == 320)
	if img == null:
		_done()
		return
	var opaque := 0
	var green := 0
	var x0 := 640
	var x1 := -1
	var edge := 0
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a <= 0.5:
				continue
			opaque += 1
			x0 = mini(x0, x)
			x1 = maxi(x1, x)
			if x == 0 or y == 0 or x == img.get_width() - 1 or y == img.get_height() - 1:
				edge += 1
			if c.g > c.r * 1.2 and c.g > c.b * 1.25:
				green += 1
	check("the card shows a gun", opaque > 8000, "%d opaque px" % opaque)
	check("no glove on the card (no glove / leaf green)", green < 50, "%d green px of %d" % [green, opaque])
	check("the gun fills the card's width like the Winchester card", float(x1 - x0) / 640.0 >= 0.85, "%.2f" % (float(x1 - x0) / 640.0))
	check("the gun is not cropped at the card's edges", edge == 0, "%d px on the border" % edge)
	_done()


func _done() -> void:
	print("EP2_SHARPS_CARD: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
