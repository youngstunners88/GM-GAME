extends Node
## Inferno as the game imports and builds him: one skinned body with its clips, drawing the founder's T-pose picture on his front, the red
## cloth on his bandana and the second texture on his sides and back, all of them in the web pack. What those textures show (fur without
## straps, no smears, the back like the front) is measured on the model itself by tools/ep2_forge/inferno_look.py.
const GLB := "res://src/episode2/assets/inferno_bull_rigged.glb"
const SHEET := "res://src/episode2/assets/inferno_bull_rigged_tpose_ref.jpg"   # the same image the GLB embeds
const CLOTH := "res://src/episode2/assets/inferno_bull_rigged_bandana_cloth.jpg"   # his bandana, surface 1 of the body mesh
const GRAIN := "res://src/episode2/assets/inferno_bull_rigged_back_grain.jpg"   # his sides and back, surface 2
var _checks := 0
var _fails := 0
var _img: Image


func check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s" % ["PASS" if ok else "FAIL", label])


func _ready() -> void:
	_img = Image.load_from_file(ProjectSettings.globalize_path(SHEET))
	check("the T-pose sheet loads (%s)" % SHEET, _img != null and _img.get_width() == 2048)
	var scene: Node = (load(GLB) as PackedScene).instantiate()
	add_child(scene)
	var mi: MeshInstance3D = null
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		if str(n.name) == "Inferno":
			mi = n
	check("Inferno's body mesh is in the model", mi != null and mi.skin != null)
	if mi == null or mi.skin == null or _img == null:
		_done()
		return
	var total := 0
	for k in mi.mesh.get_surface_count():
		total += (mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	check("his body is the shipped mesh (%d vertices)" % total, total > 20000)
	var anim: AnimationPlayer = scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	check("his four clips are still there", anim != null and anim.get_animation_list().size() >= 4)
	_every_inferno()
	_done()


## Inferno exactly as the hideout and every interlude room build him: Ep2Actor, the walk / run / sit clips and the rooms' material pass.
func _every_inferno() -> void:
	var rooms := {
		"res://src/episode2/chamber/smelting_facility.gd": "const BULL_RIG_MODEL := \"%s\"" % GLB,
		"res://src/episode2/chamber/interlude_base.gd": "b.setup(SmeltingFacilityChamber.BULL_RIG_MODEL",
		"res://src/episode2/cinematic/cliff_jump_cinematic.gd": "const BULL_MODEL := \"%s\"" % GLB,
	}
	for path in rooms:
		check("%s builds Inferno from %s" % [path.get_file(), GLB.get_file()], FileAccess.get_file_as_string(path).contains(rooms[path]))
	var b := Ep2Actor.new()
	add_child(b)
	var ok: bool = b.setup(GLB, SmeltingFacilityChamber.BULL_RIG_H, SmeltingFacilityChamber.BULL_HEIGHT,
		{"walk": SmeltingFacilityChamber.BULL_WALK_CLIP, "run": SmeltingFacilityChamber.BULL_RUN_CLIP}, ["Idle_02"])
	b.add_all_clips(SmeltingFacilityChamber.BULL_SIT_CLIPS)
	Ep2Interlude._fix_bull_materials(b.model)
	check("Inferno builds as the rooms build him", ok and b.model != null)
	var skinned := 0
	var textured := 0
	var wrong := []
	for node in b.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.name == "MouthInside":
			continue
		if mi.skin != null:
			skinned += 1
		for k in mi.mesh.get_surface_count():
			var m := mi.get_active_material(k) as BaseMaterial3D
			if m == null or m.albedo_texture == null:
				continue
			textured += 1
			if m.albedo_texture.resource_path != [SHEET, CLOTH, GRAIN][mini(k, 2)]:
				wrong.append("%s:%d %s" % [mi.name, k, m.albedo_texture.resource_path])
	check("one skinned body (the clip GLBs give animations, never a second mesh): %d" % skinned, skinned == 1)
	check("his front samples %s, his bandana %s, his back %s %s" % [SHEET.get_file(), CLOTH.get_file(), GRAIN.get_file(), wrong], textured == 3 and wrong.is_empty())
	var tex: Texture2D = load(SHEET)
	check("the sheet is an imported texture (%s)" % SHEET.get_file(), tex != null and tex.get_width() == 2048)
	var stored := true
	for path in [SHEET, CLOTH, GRAIN]:
		var imp := FileAccess.get_file_as_string(path + ".import")
		stored = stored and imp.contains("compress/mode=1") and imp.contains("mipmaps/generate=true")
	check("the sheet, the cloth and the second texture are lossy-compressed and mipmapped (pack budget, no sparkle)", stored)
	var ci := FileAccess.get_file_as_string("res://.github/workflows/export-game.yml")
	var shipped := true
	for line in ci.split("\n"):
		if line.strip_edges().begins_with("exclude_filter=") and (line.contains(SHEET.trim_prefix("res://")) or line.contains(CLOTH.trim_prefix("res://")) or line.contains(GRAIN.trim_prefix("res://"))):
			shipped = false
	check("the web export does not leave the sheet, the cloth or the second texture out of the pack (0fda85b)", ci != "" and shipped)
	b.queue_free()


func _done() -> void:
	print("EP2_INFERNO_DELTS: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
