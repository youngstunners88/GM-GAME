extends Node
## The Grand Hotel's five women: planted boots while they stand and talk, weight that really shifts, five different stances, a walk whose
## boots stay where they land, a step round when they turn, and baked clips that match the code. Run headless.

const PLANT_M := 0.012                     # m a standing boot may drift
const SLIDE_M := 0.03                      # m a landed boot may slide while her body passes over it

var checks := 0
var failures := 0


func check(what: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failures += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", what, detail])


func _ready() -> void:
	var stands: Dictionary = {}
	for asset in Ep2GrandHotel.ladies():
		var f := Ep2TownFolk.new()
		add_child(f)
		f.setup(Ep2GrandHotel.PEOPLE + str(asset) + ".glb", 1.7)
		check("%s has her own moves" % asset, Ep2GrandHotel.teach(f, asset) and f.walk_clip == "GroundedWalk")
		var worst := 0.0
		var sway := Vector2(INF, -INF)
		for clip in ["Idle", "Talk", "Greet", "Kiss", "Shift", "Beckon"]:
			var from: Dictionary = {}
			for k in 41:
				var at: Dictionary = _at(f, clip, k / 40.0)
				if from.is_empty(): from = at
				worst = maxf(worst, maxf(at.foot_l.distance_to(from.foot_l), at.foot_r.distance_to(from.foot_r)))
				if clip == "Idle":
					sway.x = minf(sway.x, at.hips.x)
					sway.y = maxf(sway.y, at.hips.x)
		check("%s: her boots stay planted while she stands, talks and waves" % asset, worst < PLANT_M, "%.3f m" % worst)
		check("%s: her weight goes from one hip to the other" % asset, sway.y - sway.x > 0.05, "%.3f m" % (sway.y - sway.x))
		var mid: Dictionary = _at(f, "Idle", 0.02)
		stands[asset] = [mid.hand_l - mid.hips, mid.hand_r - mid.hips]
		_walk(f, asset)
		_baked(f, asset)
		await _turn(f, asset)
		f.queue_free()
		await get_tree().process_frame
	var least := INF
	for a in stands:
		for b in stands:
			if a != b: least = minf(least, stands[a][0].distance_to(stands[b][0]) + stands[a][1].distance_to(stands[b][1]))
	check("no two of them stand with their hands the same way", least > 0.12, "%.2f m apart at least" % least)
	print("EP2_LADY_MOVES: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _at(f: Ep2TownFolk, clip: String, u: float) -> Dictionary:
	var ap: AnimationPlayer = f.anim_player()
	ap.play(clip, 0.0)
	ap.seek(ap.get_animation(clip).length * minf(u, 0.999), true)
	ap.advance(0.0)
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(f)
	var idx: Dictionary = Ep2SeatPose.bones(sk)
	var to: Transform3D = Ep2SpatialFit.to_actor(sk, f)
	var out: Dictionary = {}
	for b in ["foot_l", "foot_r", "hand_l", "hand_r", "hips", "shin_l", "shin_r"]: out[b] = to * sk.get_bone_global_pose(idx[b]).origin
	return out


func _walk(f: Ep2TownFolk, asset: String) -> void:
	var long: float = f.anim_player().get_animation("GroundedWalk").length
	var slide := 0.0
	var reach := Vector2(INF, -INF)
	for side in ["l", "r"]:
		var start: float = 0.18 if side == "l" else 0.68            # flat on the floor: after the heel has come down, before it lifts
		var from := Vector3.INF
		for k in 7:
			var u: float = fposmod(start + 0.03 * k, 1.0)
			var at: Vector3 = _at(f, "GroundedWalk", u)["foot_" + side] + Vector3(0, 0, Ep2GrandHotel.LADY_PACE * long * 0.03 * k)
			if from == Vector3.INF: from = at
			slide = maxf(slide, at.distance_to(from))
	for k in 24:
		var z: float = _at(f, "GroundedWalk", k / 24.0).foot_l.z
		reach = Vector2(minf(reach.x, z), maxf(reach.y, z))
	check("%s: a landed boot stays put as she walks over it" % asset, slide < SLIDE_M, "%.3f m" % slide)
	check("%s: she takes real steps" % asset, reach.y - reach.x > 0.3, "%.2f m" % (reach.y - reach.x))


func _baked(f: Ep2TownFolk, asset: String) -> void:
	var fresh := Ep2TownFolk.new()
	add_child(fresh)
	fresh.setup(Ep2GrandHotel.PEOPLE + asset + ".glb", 1.7)
	Ep2LadyMoves.build(fresh, Ep2GrandHotel.way_of(asset), Ep2GrandHotel.LADY_PACE)
	var off := 0.0
	for clip in ["Idle", "Talk", "Kiss", "Shift", "GroundedWalk"]:
		for u in [0.1, 0.4, 0.7]:
			var a: Dictionary = _at(f, clip, u)
			var b: Dictionary = _at(fresh, clip, u)
			for bone in a: off = maxf(off, a[bone].distance_to(b[bone]))
	fresh.queue_free()
	check("%s: the baked clips are the code's (else run tools/ep2_shots/bake_ladies.tscn)" % asset, off < 0.004, "%.4f m" % off)


func _turn(f: Ep2TownFolk, asset: String) -> void:
	f.position = Vector3.ZERO
	f._clip = ""
	f.play_clip("Idle")
	f.face_yaw(2.4)
	var stepped := false
	for k in 60 * 5:
		Ep2LadyMoves.step_round(f)
		f.step(1.0 / 60.0)
		stepped = stepped or f.current_clip() == "stepround"
	check("%s: she steps round when she turns, then stands" % asset, stepped and f.current_clip() == "idle" and absf(wrapf(f.rotation.y - 2.4, -PI, PI)) < 0.1, "%s %.2f" % [f.current_clip(), f.rotation.y])
	await get_tree().process_frame
