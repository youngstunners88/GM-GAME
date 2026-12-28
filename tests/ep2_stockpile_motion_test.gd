extends Node
## How the Stockpile's men move: the digger's hands stay on his shovel with his arms in front of him and his soles still, the smoker and
## the men at rest are never statues, and nobody's feet skate while he stands.
## godot --headless --fixed-fps 30 --path . res://tests/ep2_stockpile_motion_test.tscn   -> EP2_STOCKPILE_MOTION: N checks, 0 failed
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const CREW := preload("res://src/episode2/extras/stockpile/stockpile_workers.gd")
const DT := 1.0 / 30.0
const ON_SHAFT := 0.08                   # m from a palm to the shaft's own line
const GRIPS := 0.8                       # how far a finger is closed on the shaft (1 = a fist)
const STILL := 0.03                      # m a sole may creep in a stroke
var checks := 0
var failures := 0
var crew: Node3D


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	failures += 0 if ok else 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	print("EP2_STOCKPILE_MOTION")
	var world := Node3D.new()
	add_child(world)
	SITE.build_site(world, [], [])
	crew = CREW.new()
	world.add_child(crew)
	crew.build([], null)
	crew.set_process(false)
	await _digger()
	await _standing()
	print("EP2_STOCKPILE_MOTION: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _step() -> void:
	crew.tick(DT)
	await get_tree().process_frame


## A bone as drawn, the arm solvers included.
func _drawn(m: Node3D, side: String) -> Vector3:
	var s: Ep2ArmIK = m.ik[side]
	var mark: Node3D = m.skel.get_node_or_null("Mark" + side)
	if mark == null:
		var b := BoneAttachment3D.new()
		b.name = "Mark" + side
		m.skel.add_child(b)
		b.bone_name = side + "Hand"
		mark = b
	return mark.global_transform * s.palm_local


func _digger() -> void:
	var m: Node3D = crew.hands.by_id.digger.m
	var s = crew.hands.shovels.digger
	for side in ["Left", "Right"]: _drawn(m, side)
	for i in 400:
		await _step()
		if crew.hands.by_id.digger.state == "dig" and s.held >= 1.0 and s.t < 0.1: break
	for i in 100:                                # one stroke to settle into
		await _step()
	var off := {"Left": 0.0, "Right": 0.0}
	var at := {"Left": 0.0, "Right": 0.0}
	var behind := 0.0
	var soles := {}
	var creep := 0.0
	var low := INF
	var high := -INF
	var near := INF
	var far := -INF
	var n := 0
	var trace: Array = []
	for i in 95:
		await _step()
		if crew.hands.by_id.digger.state != "dig" or s.held < 1.0: continue
		n += 1
		var slid: float = (_drawn(m, "Left") - s.node.global_position).dot(s.node.global_basis.y.normalized())
		near = minf(near, slid)
		far = maxf(far, slid)
		var up: Vector3 = s.node.global_basis.y.normalized()
		for side in ["Left", "Right"]:
			var p: Vector3 = _drawn(m, side)
			var d: float = (p - s.node.global_position).slide(up).length()
			if side == "Left" and i % 6 == 0: trace.append("%.1f:%.2f" % [s.t, d])
			if d > off[side]:
				off[side] = d
				at[side] = s.t
			var foot: Vector3 = m.skel.global_transform * m.skel.get_bone_global_pose(m.skel.find_bone(side + "Foot")).origin
			if not soles.has(side): soles[side] = foot
			creep = maxf(creep, foot.distance_to(soles[side]))
		# his right elbow against his own chest: the way his chest faces, how far the hand is behind it
		var l: Vector3 = m.skel.global_transform * m.skel.get_bone_global_pose(m.skel.find_bone("LeftArm")).origin
		var r: Vector3 = m.skel.global_transform * m.skel.get_bone_global_pose(m.skel.find_bone("RightArm")).origin
		var fwd: Vector3 = (l - r).cross(Vector3.UP).normalized()
		behind = maxf(behind, -(_drawn(m, "Right") - r).dot(fwd))
		var hy: float = (m.skel.global_transform * m.skel.get_bone_global_pose(m.skel.find_bone("Hips")).origin).y
		low = minf(low, hy)
		high = maxf(high, hy)
	check("the digger was seen through a stroke", n > 60, "%d frames, left palm off the shaft %s" % [n, trace])
	for side in ["Left", "Right"]:
		check("his %s hand never leaves the shaft" % side.to_lower(), off[side] < ON_SHAFT, "%.3f m at %.2f s" % [off[side], at[side]])
	var loose: Array = []
	for man in [crew.hands.by_id.digger.m, crew.hands.by_id.barrowman.m]:
		for side in ["Left", "Right"]:
			if (man._finger[side] as Array).size() < 5: loose.append("%s's %s hand has no fingers" % [man.id, side.to_lower()])
	for side in ["Left", "Right"]:
		if (crew.hands.by_id.digger.m._curl[side] as Array).min() < GRIPS: loose.append("digger's %s hand is open: %s" % [side.to_lower(), crew.hands.by_id.digger.m._curl[side]])
	check("his fingers are closed round the shaft, and the barrow man has fingers to close", loose.is_empty(), str(loose))
	check("his leading hand goes down the shaft to lift and back up it to throw", near < 0.80 and far - near > 0.15, "%.2f to %.2f m from the blade's tip" % [near, far])
	check("his right arm is never dragged behind his back", behind < 0.22, "%.2f m" % behind)
	check("his soles stay where he set them", creep < STILL, "%.3f m" % creep)
	check("his knees do the lifting", high - low > 0.08, "hips travel %.2f m" % (high - low))


func _standing() -> void:
	var men := {"smoker": crew.by_id.hauler.folk, "clerk": crew.hands.by_id.clerk.m}
	for i in 40: await _step()
	for who in men:
		var m: Node3D = men[who]
		var hips: Array = []
		var feet := {}
		var skate := 0.0
		for i in 330:
			await _step()
			if m.speed > 0.01 or not m.clip in m.STANDS: 
				feet.clear()
				continue
			hips.append(m.global_transform.affine_inverse() * (m.skel.global_transform * m.skel.get_bone_global_pose(m.skel.find_bone("Hips")).origin))
			for side in ["Left", "Right"]:
				var f: Vector3 = m.skel.global_transform * m.skel.get_bone_global_pose(m.skel.find_bone(side + "Foot")).origin
				if feet.has(side): skate = maxf(skate, Vector2(f.x - feet[side].x, f.z - feet[side].z).length())
				feet[side] = f
		var xs: Array = hips.map(func(p: Vector3) -> float: return p.x)
		check("the %s shifts his weight from leg to leg" % who, xs.size() > 60 and xs.max() - xs.min() > 0.045, "%d frames, %.3f m" % [xs.size(), (xs.max() - xs.min()) if not xs.is_empty() else 0.0])
		check("...over feet that do not skate", skate < 0.03, "%.3f m a frame" % skate)
