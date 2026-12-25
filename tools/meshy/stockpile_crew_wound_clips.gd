extends "res://tools/meshy/stockpile_crew_clips.gd"
## Add Fall (shot, over backwards, flat on his back) and Sit (on the ground, knees up) to the crew's library, from bodies in the repo:
##   godot --headless --path . -s tools/meshy/stockpile_crew_wound_clips.gd -- <repo root with a trailing slash>
const FALLER := "src/episode2/assets/bear_rigged.glb"
const BODY := "src/episode2/extras/stockpile/crew/crew_carrier.glb"
const JOINTS := {"LeftFoot": 0.085, "RightFoot": 0.085, "Hips": 0.105, "Spine01": 0.10, "Spine": 0.11, "Head": 0.09}      # lowest a joint may be, in hips heights
const AIMED := {"LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand", "RightArm": "RightForeArm", "RightForeArm": "RightHand",
	"LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot", "RightUpLeg": "RightLeg", "RightLeg": "RightFoot", "Spine02": "Spine01", "Spine01": "Spine", "Spine": "neck"}


func _initialize() -> void:
	var root_dir: String = OS.get_cmdline_user_args()[0]
	var lib := load("res://" + OUT) as AnimationLibrary
	for c in ["Fall", "Sit"]:
		if lib.has_animation(c):
			lib.remove_animation(c)
	var man: Dictionary = _open_body(root_dir + BODY)
	var from: Dictionary = _open(root_dir + FALLER, "Shot_and_Fall_Backward")
	root.add_child(from.node)
	_add(lib, "Fall", _fall(from, man), false)
	_add(lib, "Sit", _sit(_open(root_dir + TOWNSMAN, "Rest"), man), true)
	print("saved ", ResourceSaver.save(lib, root_dir + OUT, ResourceSaver.FLAG_COMPRESS), " ", lib.get_animation_list())
	quit()


func _open_body(path: String) -> Dictionary:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(path, st)
	var n: Node = doc.generate_scene(st)
	root.add_child(n)
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	return {"node": n, "sk": sk, "hips": sk.get_bone_rest(sk.find_bone("Hips")).origin.y,
		"head": sk.get_bone_rest(sk.find_bone("Head")).basis.get_rotation_quaternion()}


func _way(sk: Skeleton3D, a: String, b: String) -> Vector3:
	return (sk.get_bone_global_rest(sk.find_bone(b)).origin - sk.get_bone_global_rest(sk.find_bone(a)).origin).normalized()


## The faller's clip on a man's bones: every bone keeps the turn from rest that the faller's has, limbs matched by direction.
func _fall(src: Dictionary, man: Dictionary) -> Dictionary:
	var a: Animation = src.anim
	var s: Skeleton3D = src.sk
	var m: Skeleton3D = man.sk
	var t0: float = 1.20
	var n: int = roundi((a.length - t0) * 20)
	var poses: Array = []
	for i in n + 1:
		var t: float = lerpf(t0, a.length, float(i) / n)
		for tr in a.get_track_count():
			var b: int = s.find_bone(str(a.track_get_path(tr)).trim_prefix(src.pre))
			if a.track_get_type(tr) == Animation.TYPE_ROTATION_3D:
				s.set_bone_pose_rotation(b, a.rotation_track_interpolate(tr, t))
			elif a.track_get_type(tr) == Animation.TYPE_POSITION_3D:
				s.set_bone_pose_position(b, a.position_track_interpolate(tr, t))
		s.force_update_all_bone_transforms()
		var p: Dictionary = {}
		m.reset_bone_poses()
		for b in m.get_bone_count():
			var bone: String = m.get_bone_name(b)
			var from: int = s.find_bone(bone)
			if from < 0 or bone.ends_with("_end") or bone.contains("Hand") and not bone.ends_with("Hand") or bone.contains("Toe"):
				continue
			var turn: Quaternion = s.get_bone_global_pose(from).basis.get_rotation_quaternion() * s.get_bone_global_rest(from).basis.get_rotation_quaternion().inverse()
			if AIMED.has(bone):
				turn = turn * Quaternion(_way(m, bone, AIMED[bone]), _way(s, bone, AIMED[bone]))
			var world: Quaternion = turn * m.get_bone_global_rest(b).basis.get_rotation_quaternion()
			var up: int = m.get_bone_parent(b)
			var over: Quaternion = m.get_bone_global_pose(up).basis.get_rotation_quaternion() if up >= 0 else Quaternion.IDENTITY
			p[bone] = (over.inverse() * world).normalized()
			m.set_bone_pose_rotation(b, p[bone])
			m.force_update_all_bone_transforms()
			if bone == "Head":
				p[bone] = (man.head as Quaternion).inverse() * (p[bone] as Quaternion)
		p["@hips"] = s.get_bone_global_pose(s.find_bone("Hips")).origin / float(src.hips)
		poses.append(p)
	_heels_home(poses, man)
	return {"poses": poses, "len": a.length - t0}


## Take out his stagger: at the end his heels are where he stood.
func _heels_home(poses: Array, man: Dictionary) -> void:
	var at := func(p: Dictionary) -> Vector3:
		_set_pose(man.sk, p, man)
		var feet: Vector3 = (man.sk.get_bone_global_pose(man.sk.find_bone("LeftFoot")).origin + man.sk.get_bone_global_pose(man.sk.find_bone("RightFoot")).origin) * 0.5
		return feet / float(man.hips) * Vector3(1, 0, 1)
	var start: Vector3 = at.call(poses[0])
	var drift: Vector3 = (at.call(poses[-1]) as Vector3) - start
	print("stagger taken out: ", drift)
	for i in poses.size():
		poses[i]["@hips"] = (poses[i]["@hips"] as Vector3) - start - drift * smoothstep(0.0, 0.7, float(i) / (poses.size() - 1))
	for p in poses:
		_set_pose(man.sk, p, man)
		var low: float = INF
		var falling: bool = (p["@hips"] as Vector3).y < 0.6
		for b in JOINTS:
			if falling and b.ends_with("Foot"):
				continue
			low = minf(low, man.sk.get_bone_global_pose(man.sk.find_bone(b)).origin.y / float(man.hips) - float(JOINTS[b]))
		p["@hips"] = (p["@hips"] as Vector3) - Vector3.UP * low
		_set_pose(man.sk, p, man)
		for side in ["Left", "Right"]:
			var hand: Vector3 = man.sk.get_bone_global_pose(man.sk.find_bone(side + "Hand")).origin
			var elbow: Vector3 = man.sk.get_bone_global_pose(man.sk.find_bone(side + "ForeArm")).origin
			if minf(hand.y, elbow.y) < 0.07 * float(man.hips):
				var shoulder: Vector3 = man.sk.get_bone_global_pose(man.sk.find_bone(side + "Arm")).origin
				var flat := Vector3(hand.x, maxf(hand.y, 0.06 * float(man.hips)), hand.z)
				_limb(man.sk, p, [side + "Arm", side + "ForeArm", side + "Hand"], flat, Vector3(signf(shoulder.x - hand.x + (0.2 if side == "Left" else -0.2)), 0.7, 0.0))
			var heel: Vector3 = man.sk.get_bone_global_pose(man.sk.find_bone(side + "Foot")).origin
			if falling and heel.y < 0.085 * float(man.hips):
				_limb(man.sk, p, [side + "UpLeg", side + "Leg", side + "Foot"], Vector3(heel.x, 0.085 * float(man.hips), heel.z), Vector3(0.0, 1.0, 0.2))
	for i in range(0, poses.size(), 5):
		_set_pose(man.sk, poses[i], man)
		var row: String = "  %.2f" % (i / 20.0)
		for b in ["Hips", "Head", "LeftFoot", "RightFoot", "LeftForeArm", "LeftHand", "RightForeArm", "RightHand"]:
			row += "  %s %s" % [b, (man.sk.get_bone_global_pose(man.sk.find_bone(b)).origin / float(man.hips)).snapped(Vector3.ONE * 0.01)]
		print(row)


## On the ground, leaning back a little, knees up, one leg further out than the other, hands on his thighs.
func _sit(src: Dictionary, man: Dictionary) -> Dictionary:
	var poses: Array = []
	var m: Skeleton3D = man.sk
	var h: float = man.hips
	for i in 5:
		var p: Dictionary = _pose(src, 0.0)
		var breath: float = 0.02 * sin(TAU * i / 4.0)
		p["@hips"] = Vector3(0.0, 0.105, -0.04)
		_set_pose(m, p, man)
		_lean(m, p, "Hips", 0.26)
		_lean(m, p, "Spine01", -0.16 + breath)
		_lean(m, p, "Spine", -0.12)
		for side in ["Left", "Right"]:
			var s: float = 1.0 if side == "Left" else -1.0
			var foot := Vector3(0.17 * s, 0.085, 0.60 if side == "Left" else 0.76) * h
			_limb(m, p, [side + "UpLeg", side + "Leg", side + "Foot"], foot, Vector3(0.12 * s, 1.0, 0.0))
			_limb(m, p, [side + "Arm", side + "ForeArm", side + "Hand"], Vector3(0.17 * s, 0.42 if side == "Left" else 0.36, 0.30) * h, Vector3(1.0 * s, -0.6, -0.3))
			var f: int = m.find_bone(side + "Foot")
			var flat: Quaternion = m.get_bone_global_rest(f).basis.get_rotation_quaternion()
			p[side + "Foot"] = (m.get_bone_global_pose(m.get_bone_parent(f)).basis.get_rotation_quaternion().inverse() * flat).normalized()
		p["Head"] = Quaternion.IDENTITY
		poses.append(p)
	return {"poses": poses, "len": 3.6}


## Tip a bone back (+) about the body's own left-right axis.
func _lean(m: Skeleton3D, p: Dictionary, bone: String, back: float) -> void:
	var b: int = m.find_bone(bone)
	var up: int = m.get_bone_parent(b)
	var over: Quaternion = m.get_bone_global_pose(up).basis.get_rotation_quaternion() if up >= 0 else Quaternion.IDENTITY
	p[bone] = (over.inverse() * Quaternion(Vector3.RIGHT, -back) * over * m.get_bone_pose_rotation(b)).normalized()
	m.set_bone_pose_rotation(b, p[bone])
	m.force_update_all_bone_transforms()


## Two bones from where they hang to `to`, the joint between them toward `pole`.
func _limb(m: Skeleton3D, p: Dictionary, bones: Array, to: Vector3, pole: Vector3) -> void:
	var h: Vector3 = m.get_bone_global_pose(m.find_bone(bones[0])).origin
	var k: Vector3 = m.get_bone_global_pose(m.find_bone(bones[1])).origin
	var f: Vector3 = m.get_bone_global_pose(m.find_bone(bones[2])).origin
	var a: float = h.distance_to(k)
	var b: float = k.distance_to(f)
	var d: float = clampf(h.distance_to(to), absf(a - b) + 0.001, a + b - 0.001)
	var dir: Vector3 = (to - h).normalized()
	var out: Vector3 = (pole - dir * pole.dot(dir)).normalized()
	var along: float = (a * a + d * d - b * b) / (2.0 * d)
	var joint: Vector3 = h + dir * along + out * sqrt(maxf(0.0, a * a - along * along))
	_aim(m, p, bones[0], k - h, joint - h)
	var now: Vector3 = m.get_bone_global_pose(m.find_bone(bones[1])).origin
	_aim(m, p, bones[1], m.get_bone_global_pose(m.find_bone(bones[2])).origin - now, h + dir * d - now)
