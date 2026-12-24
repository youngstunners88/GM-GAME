extends Node
## The gloves on the gun he holds at Logan's Lake are the olive of town: the key light on the gun as he arrives, the trail easing into it,
## and, when there is a display, the glove's own pixels (town reads luma 142-164 of 255).
## Run: godot --headless --path . res://tests/ep2_lake_gun_gloves_test.tscn -> "EP2_LAKE_GUN_GLOVES: ALL PASS"
const MAGENTA := Color(1, 0, 1)
const LUMA_MAX := 160.0
const LUMA_MIN := 115.0
var failures := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	if not ok: failures += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "  ", detail)


func _room(id: String) -> Node:
	var session: Ep2SessionRoot = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(session)
	session.configure([{"chamber": id}], false)
	load("res://src/episode2/session/ep2_playtest.gd").grant(session.armory, "dude")
	session._enter_chamber()
	for i in 20: await get_tree().process_frame
	return session.get_active()


func _frame() -> Image:
	for i in 3: await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


## Median luma of the glove's pixels: found by drawing the glove surface flat magenta once, then read from the lit frame.
func _glove_luma(c: Node) -> float:
	var lit: Image = await _frame()
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.albedo_color = MAGENTA
	flat.disable_fog = true
	var swapped: Array = []
	for mi: MeshInstance3D in c.get_viewmodel().rifle.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(s)
			if m != null and m.resource_name.contains("LilBluntGlove"):
				swapped.append([mi, s, mi.get_surface_override_material(s)])
				mi.set_surface_override_material(s, flat)
	var mask: Image = await _frame()
	for w: Array in swapped:
		w[0].set_surface_override_material(w[1], w[2])
	var lumas: Array = []
	for y in mask.get_height():
		for x in mask.get_width():
			var k: Color = mask.get_pixel(x, y)
			if k.r > 0.75 and k.b > 0.75 and k.g < 0.3:
				lumas.append(lit.get_pixel(x, y).get_luminance() * 255.0)
	lumas.sort()
	return -1.0 if lumas.size() < 500 else float(lumas[lumas.size() / 2])


func _ready() -> void:
	GameManager.personal_armory = {}
	var lake: Node = await _room("logans_lake")
	var vm: Ep2Viewmodel = lake.get_viewmodel()
	check("the key on the gun as he arrives at the lake", vm.key_energy() > 1.5 and vm.key_energy() <= 2.2, "%.2f, needs 1.5-2.2" % vm.key_energy())
	if DisplayServer.get_name() != "headless":
		var luma: float = await _glove_luma(lake)
		check("the glove's pixels as he arrives", luma >= LUMA_MIN and luma <= LUMA_MAX, "luma %.0f, needs %.0f-%.0f" % [luma, LUMA_MIN, LUMA_MAX])
	var trail: LakeTrailChamber = await _room("lake_trail") as LakeTrailChamber
	trail._lake_reference = lake
	for at: Array in [[100.0, WoodsQuadChamber.VM_KEY_ENERGY], [trail._route_total, 2.0]]:
		trail._route_s = at[0]
		trail._blend_lake_light()
		check("the trail's key %.0f m along" % at[0], is_equal_approx(trail.get_viewmodel()._key_max, at[1]), "%.2f, needs %.2f" % [trail.get_viewmodel()._key_max, at[1]])
	print("EP2_LAKE_GUN_GLOVES: ALL PASS" if failures == 0 else "EP2_LAKE_GUN_GLOVES: %d FAILED" % failures)
	get_tree().quit(1 if failures else 0)
