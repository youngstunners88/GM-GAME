extends Node
## FIX THE SHIT 5 (founder 2026-12-15, image4) on the lake trail:
##  K7a  "Hammer's men's horses should be mountable so that if Lil Blunt loses his horse he can still ride": a rider shot out of the
##       saddle leaves his horse standing; on foot, in reach, the interact control mounts it and it is the horse he rides on.
##  K7b  "the controls of the horse dont work well on the trail": looking to the side (to shoot) never stops the horse; only a clear
##       look back turns it round; A/D move toward HIS right.
##  K7c  "coherent gallop and horse hoofs sounds": walk / trot / gallop follow the horse's pace, silent standing still.
##  K8   "If Lil Blunt arrives without the horse he mustnt stupidly tell it to drink": the arrival line fits what he arrives on.
## Each check fails on the 12-14 build (mutation: no _take_bandit_horse; direction from the look; no Ep2HoofSound; one fixed line).
## Run: godot --headless res://tests/ep2_fix5_trail_test.tscn

const TRAIL := preload("res://src/episode2/chamber/lake_trail.tscn")
var _failures: int = 0
var _checks: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("  [PASS] %s" % label)
	else:
		_failures += 1
		print("  [FAIL] %s %s" % [label, detail])


func _step(c: LakeTrailChamber, seconds: float) -> void:
	for i in int(seconds * 60.0):
		c.step(1.0 / 60.0)


func _stand(c: LakeTrailChamber, s: float, lane: float) -> void:
	c._in_departure_area = false
	c._route_s = s
	c._lane = lane
	c._speed = 0.0
	c._move_input = Vector2.ZERO
	c._sync_route_pose(0.0)


func _ready() -> void:
	print("== FIX THE SHIT 5: trail ==")
	_test_hooves()
	_test_controls()
	_test_take_horse()
	_test_arrival_line()
	print("EP2_FIX5_TRAIL: %d checks, %d failed" % [_checks, _failures])
	if _failures == 0:
		print("ALL PASS")
	get_tree().quit(1 if _failures > 0 else 0)


func _new_trail() -> LakeTrailChamber:
	var c: LakeTrailChamber = TRAIL.instantiate() as LakeTrailChamber
	add_child(c)
	c.set_physics_process(false)
	c.setup(0, [], 0)
	c.debug_invulnerable = true
	return c


func _test_hooves() -> void:
	print("-- K7c hoof sounds")
	_check("standing still: no hoof sound", Ep2HoofSound.weights(0.0) == PackedFloat32Array([0, 0, 0]))
	var walk: PackedFloat32Array = Ep2HoofSound.weights(1.6)
	var trot: PackedFloat32Array = Ep2HoofSound.weights(3.6)
	var gallop: PackedFloat32Array = Ep2HoofSound.weights(7.0)
	_check("a walk sounds like a walk", walk[0] > 0.99, str(walk))
	_check("a trot sounds like a trot", trot[1] > 0.99, str(trot))
	_check("a gallop (the trail's 7 m/s) sounds like a gallop", gallop[2] > 0.99, str(gallop))
	var blended: bool = true
	var s: float = 0.2
	while s < 8.0:
		var w: PackedFloat32Array = Ep2HoofSound.weights(s)
		if absf(w[0] + w[1] + w[2] - 1.0) > 0.01:
			blended = false
		s += 0.1
	_check("every pace in between is one whole sound (cross-faded, never a gap)", blended)
	for f in ["horse_walk_loop.ogg", "horse_trot_loop.ogg", "horse_gallop_loop.ogg"]:
		_check("the %s recording is in the build" % f, ResourceLoader.exists(Ep2HoofSound.DIR + f))
	var c := _new_trail()
	_stand(c, 120.0, 0.0)
	c._look_yaw = c._travel_yaw
	c.set_move_input(Vector2(0.0, 1.0))
	_step(c, 3.0)
	_check("riding the trail at speed: the trail plays the gallop", c._hooves != null and c._hooves.gait() == "gallop", c._hooves.gait() if c._hooves != null else "none")
	c.set_move_input(Vector2.ZERO)
	_step(c, 3.0)
	_check("reined in: the hooves fall silent", c._hooves.gait() == "", c._hooves.gait())
	c.queue_free()


func _test_controls() -> void:
	print("-- K7b riding controls")
	var c := _new_trail()
	_stand(c, 120.0, 0.0)
	c._look_yaw = c._travel_yaw + deg_to_rad(95.0)          # turned to shoot a man on the flank
	c.set_move_input(Vector2(0.0, 1.0))
	var s0: float = c.get_route_distance()
	_step(c, 2.0)
	_check("looking to the side, W still carries the horse on down the trail", c.get_route_distance() - s0 > 5.0 and c.get_route_speed() > 4.0,
		"%.1f m, %.1f m/s" % [c.get_route_distance() - s0, c.get_route_speed()])
	c._look_yaw = c._travel_yaw + PI                         # a clear look back
	_step(c, 2.5)
	_check("a clear look back turns the ride round toward town", c.get_route_speed() < -2.0, "%.2f" % c.get_route_speed())
	c.set_move_input(Vector2.ZERO)
	_step(c, 2.0)
	_stand(c, 120.0, 0.0)
	c._look_yaw = c._travel_yaw + PI                         # facing back toward town
	c.set_move_input(Vector2(1.0, 0.0))                     # D = his right
	_step(c, 0.4)
	var right := Vector3(-cos(c._travel_yaw), 0.0, sin(c._travel_yaw))   # the trail's right
	var his_right := Vector3(-cos(c._look_yaw), 0.0, sin(c._look_yaw))
	_check("D moves him toward HIS right even facing back", c.get_lane_offset() * right.dot(his_right) > 0.3, "lane %.2f" % c.get_lane_offset())
	c.queue_free()


func _test_take_horse() -> void:
	print("-- K7a take an outlaw's horse")
	var c := _new_trail()
	var rider: int = -1
	for i in c._bandits.size():
		if bool(c._bandits[i]["rider"]):
			rider = i
			break
	_check("Hammer's riders come with horses", rider >= 0)
	if rider < 0:
		c.queue_free()
		return
	var b: Dictionary = c._bandits[rider]
	var spec: Dictionary = b["spec"]
	(b["root"] as Node3D).visible = true
	_stand(c, float(spec["start"]) + 20.0, 0.0)
	var root: Node3D = b["root"]
	var sample: Array = c._route_sample(float(spec["start"]) + 20.0)
	var r := Vector3(-cos(float(sample[1])), 0.0, sin(float(sample[1])))
	root.position = (sample[0] as Vector3) + r * 2.4
	root.rotation.y = float(sample[1])
	c._drop_bandit(rider, true)
	var horse: Node3D = b["horse"]
	_check("shot out of the saddle, his horse stays standing", horse != null and horse.is_visible_in_tree())
	_check("on Dude's horse nothing is offered (he has a horse)", c._spare_horse_in_reach() < 0)
	c._unhorse()
	_step(c, 2.0)
	_check("his own horse is down: on foot", not c.is_mounted())
	var at: Vector3 = c._to_trail(horse.global_position)
	var where: Vector2 = c._route_s_lat(at)
	_stand(c, where.x, where.y - 2.0)
	_check("on foot beside the outlaw's horse: it is his to take", c._spare_horse_in_reach() == rider)
	c._tick_spare_horse_prompt()
	_check("...and the prompt says so", c._hud == null or c._hud._search.text.begins_with("Mount the outlaw's horse"), c._hud._search.text if c._hud != null else "")
	var own: Node3D = c.get_horse_node()
	_check("the interact control mounts it", c.start_rig())
	_step(c, 1.0)
	_check("he is riding again", c.is_mounted() and c.is_riding() and absf(c.eye_height - LakeTrailChamber.MOUNTED_EYE) < 0.01, "eye %.2f" % c.eye_height)
	_check("the horse under him is the outlaw's horse he walked up to (one horse, one world)", c.get_horse_node() == horse)
	_check("Dude's horse still lies where it went down", is_instance_valid(own) and own.is_visible_in_tree() and own != c.get_horse_node())
	_check("a sound horse: the armory knows it", c.armory.horse_is_sound() and c.get_horse_hp() == LakeTrailChamber.HORSE_HP_MAX)
	c._look_yaw = c._travel_yaw
	var s0: float = c.get_route_distance()
	c.set_move_input(Vector2(0.0, 1.0))
	_step(c, 2.0)
	var h: Node3D = c.get_horse_node()
	_check("he rides on, on that horse, under him", c.get_route_distance() - s0 > 4.0
		and Vector2(h.position.x - c.get_player_position().x, h.position.z - c.get_player_position().z).length() < 0.05)
	c.queue_free()


func _test_arrival_line() -> void:
	print("-- K8 the arrival line")
	var c := _new_trail()
	c.armory.treat_horse()
	_check("on a sound horse he tells it to drink", c.arrival_line_id() == "trail_lb_lake")
	c.armory.wound_horse()
	_check("on a shot horse he does not tell it to drink", c.arrival_line_id() == "trail_lb_lake_hurt")
	c._mounted = false
	c._horse_left = true
	_check("on foot he never talks to a horse that is not there", c.arrival_line_id() == "trail_lb_lake_foot")
	for id in ["trail_lb_lake_foot", "trail_lb_lake_hurt"]:
		_check("the '%s' line is voiced" % id, Ep2TownVoiceBank.stream(id) != null)
		_check("...and never mentions drinking", not str(LakeTrailChamber.LB_LINES[id]).to_lower().contains("drink"))
	c.armory.treat_horse()
	c.queue_free()
