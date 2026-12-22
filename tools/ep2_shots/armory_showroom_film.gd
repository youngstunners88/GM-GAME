extends Node
## First-person film of the Armory walk in tests/ep2_armory_showroom_test.gd: in at the door, up, round all eight displays, back down and out.
##   xvfb-run -a godot --path . --resolution 1280x720 --fixed-fps 30 --write-movie /abs/x.avi res://tools/ep2_shots/armory_showroom_film.tscn
const WALK := preload("res://tests/ep2_armory_showroom_test.gd")


func _ready() -> void:
	var c: GoldTownChamber = WALK.open_town(self)
	await get_tree().process_frame
	var xf: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Armory"))
	c._player_pos = xf * Vector3(0.0, 0.0, 1.2)
	c._look_yaw = atan2((xf.basis * Vector3(0, 0, -1)).x, (xf.basis * Vector3(0, 0, -1)).z)
	for l in c.find_children("*", "CanvasLayer", true, false): l.visible = false
	for leg in WALK.ROUTE:
		var hold := 2.4
		for i in 30 * 14:
			var here: Vector3 = xf.affine_inverse() * c._player_pos
			var there := Vector3(leg[0].x, 0, leg[0].y)
			var look: Vector3 = there - Vector3(here.x, 0, here.z)
			if int(leg[1]) > 0 and look.length() < 1.0:
				var bay: Vector3 = (Ep2GoldTown.armory_shows[int(leg[1]) - 1] as Transform3D).origin if "armory_shows" in Ep2GoldTown else there
				look = bay - Vector3(here.x, 0, here.z)
			if look.length() > 0.15:
				var w: Vector3 = xf.basis * look
				c._look_yaw = lerp_angle(c._look_yaw, atan2(w.x, w.z), 0.11)
			c._look_pitch = lerpf(c._look_pitch, -0.12 if int(leg[1]) > 0 else (-0.05), 0.1)
			var done: bool = WALK.stride(c, xf, leg[0])
			done = WALK.stride(c, xf, leg[0]) and done
			await get_tree().process_frame
			if done:
				hold -= 1.0 / 30.0
				if int(leg[1]) == 0 or hold <= 0.0: break
	get_tree().quit()
