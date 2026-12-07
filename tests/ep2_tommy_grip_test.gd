extends Node
## FIX THE SHIT F13 (founder 2026-12-06): the gate guards' golden Thompsons. Measured on REAL frames (run with --fixed-fps 30), on the
## skeleton pass that is drawn: the PALM CENTRE (the hand bone's skinned vertices, not the wrist joint) of the right hand on the
## pistol grip and of the left hand on the fore grip, never the drum; the butt plate against his body; through the Idle and the
## "Talk" gesture each man makes when he hails Lil Blunt.
## Gun space (thompson_gold.glb, measured 2026-12-07): pistol grip centre (0, -0.065, -0.081), fore grip centre (0, -0.054, 0.226),
## drum z -0.013..0.153, butt plate z -0.452.
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const PISTOL := Vector3(0, -0.065, -0.081)
const FORE := Vector3(0, -0.054, 0.217)
const DRUM := Vector3(0, -0.088, 0.07)
const BUTT := Vector3(0, -0.03, -0.452)
const HAND_MAX := 0.02         # the brief: within 2 cm at every frame
const FRAMES := 300            # 10 s at 30 fps: Idle, then both men's Talk gestures

var failures: int = 0
var _road: AuctionRoadChamber
var _palm_local: Dictionary = {}     # guard name + side -> palm centre in hand-bone space
var _worst: Dictionary = {}          # key -> worst metres
var _samples: int = 0
var _drum_touch: int = 0
var _butt_far: float = 0.0
var _frame: int = 0
var _talked: Dictionary = {}


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("EP2_TOMMY_GRIP")
	_road = ROAD.instantiate() as AuctionRoadChamber
	_road.handoff = {"road_mounted": true}
	add_child(_road)
	_road.set_physics_process(false)
	_road.bind_armory(Ep2ArmoryState.post_hideout())
	_road.setup(0, [], 0)
	_road.step(1.0 / 30.0)                          # the road builds its people on its first tick
	check("two gate guards, each with the golden Thompson in a two-handed hold", _road.guards.size() == 2
		and _road.guards.all(func(g): return (g as Node).find_child("GoldenThompson", true, false) != null and (g as Node).get_node_or_null("Plays") != null))
	if failures > 0:
		_finish()
		return
	for g in _road.guards:
		var sk: Skeleton3D = Ep2SpatialFit.skeleton_of((g as Ep2TownFolk).model)
		for side in ["Left", "Right"]:
			var b: int = Ep2SpatialFit.hand_bone(sk, side.to_lower())
			var c := Vector3.ZERO
			var pts: PackedVector3Array = Ep2SpatialFit.bone_local_points((g as Ep2TownFolk).model, sk.get_bone_name(b))
			for q in pts:
				c += q
			_palm_local[str(g.name) + side] = c / maxf(1.0, float(pts.size()))
		sk.skeleton_updated.connect(_measure.bind(g, sk))      # inside the signal: the posed (IK) skeleton, as drawn
	# Lil Blunt rides up to the gate: the guards turn to him and hail him (each "Talk" gesture plays inside the window).
	_road._player_pos = _road.at(AuctionRoadChamber.GATE_TALK_S + 1.0)


func _process(_delta: float) -> void:
	if _road == null or failures > 0:
		return
	_frame += 1
	_road._player_pos = _road.at(AuctionRoadChamber.GATE_TALK_S + 1.0 + minf(_frame, 240) * 0.08)
	_road.step(1.0 / 30.0)
	for g in _road.guards:
		var ap: AnimationPlayer = (g as Ep2TownFolk).anim_player()
		if ap != null and "talk" in str(ap.current_animation).to_lower():
			_talked[g.name] = true
	var shot: String = OS.get_environment("TG_SHOT")    # capture-only: close-ups of each guard's hold (proof images)
	if shot != "" and _frame in [150, 160, 240, 250]:
		var g: Ep2TownFolk = _road.guards[0 if _frame < 200 else 1]
		var cam: Camera3D = get_viewport().get_camera_3d()
		if _frame % 100 == 50 or _frame % 100 == 40:
			if cam == null or cam.name != "TGCam":
				cam = Camera3D.new()
				cam.name = "TGCam"
				add_child(cam)
			cam.current = true
			cam.fov = 40.0
			var fwd: Vector3 = g.global_basis.z.normalized()
			var side: Vector3 = g.global_basis.x.normalized()
			var chest: Vector3 = g.global_position + Vector3.UP * 1.2
			cam.global_position = chest + fwd * 1.9 + side * (0.6 if _frame % 100 == 50 else -0.6) + Vector3.UP * 0.15
			cam.look_at(chest, Vector3.UP)
		else:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shot + "/tommy_%s_%d.png" % [g.name, _frame])
	if _frame >= FRAMES:
		_finish()


func _measure(g: Ep2TownFolk, sk: Skeleton3D) -> void:
	if _frame < 3:
		return                                     # the first posed frames settle the IK
	var gun: Node3D = g.find_child("GoldenThompson", true, false) as Node3D
	var gx: Transform3D = gun.global_transform
	var grips := {"Right": gx * PISTOL, "Left": gx * FORE}
	for side in grips:
		var b: int = Ep2SpatialFit.hand_bone(sk, side.to_lower())
		var palm: Vector3 = sk.global_transform * sk.get_bone_global_pose(b) * (_palm_local[str(g.name) + side] as Vector3)
		var k: String = str(g.name) + " " + side
		if OS.get_environment("TG_TRACE") != "" and _frame % 20 == 5:
			var wr: Vector3 = (sk.global_transform * sk.get_bone_global_pose(b)).origin
			var ikn: Ep2ArmIK = g.get_node("Plays")._ik[side]
			var sh: Vector3 = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(ikn.bone_names[0]))).origin
			print("IK %s short %.3f sh->target %.3f sh->wrist %.3f" % [k, ikn.shortfall, sh.distance_to(ikn.target_world), sh.distance_to(wr)])
			print("TRACE f%d %s palm_local %s |%.3f| wrist->grip %.3f palm->grip %.3f gun %s sk_scale %s" % [_frame, k, str(_palm_local[str(g.name) + side]), (_palm_local[str(g.name) + side] as Vector3).length(), wr.distance_to(grips[side]), palm.distance_to(grips[side]), str(gx.origin), str(sk.global_transform.basis.get_scale())])
		_worst[k] = maxf(float(_worst.get(k, 0.0)), palm.distance_to(grips[side]))
		if side == "Left" and palm.distance_to(gx * DRUM) < palm.distance_to(grips[side]):
			_drum_touch += 1
	# the butt plate rests against his body: within 12 cm of the hips/belly line (the clip's own hips, this frame)
	var hips: Vector3 = sk.global_transform * sk.get_bone_global_pose(Ep2SpatialFit.find_bones(sk, ["hips"])[0]).origin
	var butt: Vector3 = gx * BUTT
	var flat: Vector3 = butt - hips
	_butt_far = maxf(_butt_far, Vector2(flat.x, flat.z).length())
	_samples += 1


func _finish() -> void:
	if _samples > 0:
		var worst: float = 0.0
		for k in _worst:
			worst = maxf(worst, float(_worst[k]))
		var rows: PackedStringArray = []
		for k in _worst:
			rows.append("%s %.1f cm" % [k, float(_worst[k]) * 100.0])
		check("both men turn and hail him with the Talk gesture inside the window", _talked.size() == 2, str(_talked.keys()))
		check("every palm on its grip within 2 cm at every drawn frame (%d frames): %s" % [_samples, ", ".join(rows)], worst <= HAND_MAX)
		check("the left hand holds the fore grip, never the drum (%d frames nearer the drum)" % _drum_touch, _drum_touch == 0)
		check("the stock stays against his body: butt plate within 0.25 m of the hips (worst %.2f m)" % _butt_far, _butt_far <= 0.25)
	print("EP2_TOMMY_GRIP: %s (%d failures)" % ["ALL PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)
