extends SceneTree
## Lil Blunt's bare forearm skin (founder 2026-12-13: "lil Blunt has never had sleeves ever!! ... his thick forearms are clear from the
## weapons he hold as he is slight leafy and vascular like a boss ... So just extend that text he already has").
## Cuts the leafy, veined forearm patch out of his own gun-hand texture (lil_blunt_gun_hand.glb's Tripo atlas, the patch where the
## forearm's leaves and veins run along the arm), mirrors it 2 x 2 so it tiles with no seam, and saves albedo + normal for the grown
## arms (Ep2BowView.forearm_skin). Nothing is painted: every texel is his.
##   godot --headless --path . -s tools/ep2_forge/bake_forearm_skin.gd
const RECT := Rect2i(142, 742, 72, 192)          # in the 1024 x 1024 atlas: the clean leafy island with its veins (no gold, no leather)
const OUT := "res://src/episode2/assets/lil_blunt_forearm_skin_%s.png"


func _init() -> void:
	var hand: Node = (load(Ep2Extras.GUN_HAND) as PackedScene).instantiate()
	var mi: MeshInstance3D = hand.find_children("*", "MeshInstance3D", true, false)[0]
	var mat := mi.mesh.surface_get_material(0) as StandardMaterial3D
	for kind in ["albedo", "normal"]:
		var tex: Texture2D = mat.albedo_texture if kind == "albedo" else mat.normal_texture
		var img: Image = tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGB8)
		var patch: Image = img.get_region(RECT)
		var tile := Image.create(RECT.size.x * 2, RECT.size.y * 2, false, Image.FORMAT_RGB8)
		for q in 4:
			var part: Image = patch.duplicate()
			var fx: bool = q % 2 == 1
			var fy: bool = q >= 2
			if fx:
				part.flip_x()
			if fy:
				part.flip_y()
			if kind == "normal" and (fx or fy):                     # a mirrored normal map turns its slope the other way: flip that channel
				for y in part.get_height():
					for x in part.get_width():
						var c: Color = part.get_pixel(x, y)
						part.set_pixel(x, y, Color(1.0 - c.r if fx else c.r, 1.0 - c.g if fy else c.g, c.b))
			tile.blit_rect(part, Rect2i(Vector2i.ZERO, RECT.size), Vector2i(RECT.size.x if fx else 0, RECT.size.y if fy else 0))
		tile.save_png(ProjectSettings.globalize_path(OUT % kind))
		print("saved ", OUT % kind, " ", tile.get_size())
	quit()
