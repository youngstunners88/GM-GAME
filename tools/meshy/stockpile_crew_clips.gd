extends SceneTree
## Build the stockpile crew's shared clip library from the raw Meshy animate GLBs and the townsman's stand/walk clips.
##   godot --headless --path <any project> -s tools/meshy/stockpile_crew_clips.gd -- <repo root with a trailing slash>
## Tracks are "Bone" paths (crew_man.gd re-points them at each body); hips positions are divided by the source's hips rest height, so a
## body multiplies them by its own. Head turns are kept from the source's head rest (the bodies' head bones rest at different tilts). Loops are made in place: the forward drift is removed and printed as the clip's ground speed.
const OUT := "src/episode2/extras/stockpile/crew/crew_clips.res"
const FARM := ".farm/3d/crew_%s/out_2.glb"
const TOWNSMAN := "src/episode2/extras/people/townsman_rancher.glb"


func _initialize() -> void:
	var root_dir: String = OS.get_cmdline_user_args()[0]
	var lib := AnimationLibrary.new()
	var sledge: Dictionary = _open(root_dir + FARM % "breaker", "")
	_add(lib, "Sledge", _cut(sledge, 0.0, 1.8667, 30), false)
	_hands(sledge, 13)
	var push: Dictionary = _open(root_dir + FARM % "hauler", "")
	var w: Vector2 = _loop_window(push, 2.2, 6.2, 0.9, 2.4)
	_add(lib, "Strain", _close(_cut(push, w.x, w.y, 30), 5), true)
	var lift: Dictionary = _open(root_dir + FARM % "carrier", "")
	_add(lib, "Stoop", _crouch(lift, _reverse(_cut(lift, 2.45, 3.55, 30)), 0.27), false)          # 0 = upright, end = down on bent knees, hands at the ground
	var reach: Dictionary = _open(root_dir + FARM % "weighmaster", "")
	_add(lib, "Reach", _cut(reach, 0.6, 1.5, 30), false)
	for c in ["Walk", "Rest", "Observe"]:
		var src: Dictionary = _open(root_dir + TOWNSMAN, c)
		_add(lib, c, _cut(src, 0.0, (src.anim as Animation).length, 30 if c == "Walk" else 10), true)
	print("saved ", ResourceSaver.save(lib, root_dir + OUT, ResourceSaver.FLAG_COMPRESS), " ", lib.get_animation_list())
	quit()


func _open(path: String, clip: String) -> Dictionary:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(path, st)
	var n: Node = doc.generate_scene(st)
	var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	return {"node": n, "sk": sk, "anim": ap.get_animation(clip if clip != "" else ap.get_animation_list()[0]),
		"pre": str(ap.get_node(ap.root_node).get_path_to(sk)) + ":", "hips": sk.get_bone_rest(sk.find_bone("Hips")).origin.y,
		"head": sk.get_bone_rest(sk.find_bone("Head")).basis.get_rotation_quaternion()}


## Poses sampled every 1/fps from t0 to t1: [{bone: Quaternion, "@hips": Vector3}], and the step between them.
func _cut(src: Dictionary, t0: float, t1: float, fps: int) -> Dictionary:
	var n: int = maxi(2, roundi((t1 - t0) * fps))
	var poses: Array = []
	for i in n + 1:
		poses.append(_pose(src, lerpf(t0, t1, float(i) / n)))
	return {"poses": poses, "len": t1 - t0}


func _pose(src: Dictionary, t: float, raw: bool = false) -> Dictionary:
	var a: Animation = src.anim
	var p: Dictionary = {}
	for tr in a.get_track_count():
		var bone: String = str(a.track_get_path(tr)).trim_prefix(src.pre)
		if a.track_get_type(tr) == Animation.TYPE_ROTATION_3D:
			p[bone] = a.rotation_track_interpolate(tr, t)
			if bone == "Head" and not raw:
				p[bone] = src.head.inverse() * (p[bone] as Quaternion)
		elif a.track_get_type(tr) == Animation.TYPE_POSITION_3D and bone == "Hips":
			p["@hips"] = a.position_track_interpolate(tr, t) / float(src.hips)
	return p


func _gap(a: Dictionary, b: Dictionary) -> float:
	var s: float = 0.0
	for k in a:
		if k != "@hips":
			s += (a[k] as Quaternion).angle_to(b[k]) * (2.0 if String(k).contains("Leg") else 1.0)
	return s


func _loop_window(src: Dictionary, t0: float, t1: float, lo: float, hi: float) -> Vector2:
	var best := Vector2(t0, t1)
	var least: float = INF
	var c: Array = _cut(src, t0, t1, 30).poses
	for i in c.size() - 1:
		for j in range(i + int(lo * 30), mini(c.size() - 1, i + int(hi * 30))):
			var g: float = _gap(c[i], c[j]) + _gap(c[i + 1], c[j + 1])
			if g < least:
				least = g
				best = Vector2(t0 + i / 30.0, t0 + j / 30.0)
	print("loop window ", best, " gap ", least)
	return best


## Ease the last `n` poses into the first so the loop has no seam.
func _close(c: Dictionary, n: int) -> Dictionary:
	var ps: Array = c.poses
	var drift: Vector3 = ((ps[-1]["@hips"] as Vector3) - (ps[0]["@hips"] as Vector3)) * Vector3(1, 0, 1)
	print("ground speed (hips heights per second): ", drift.length() / float(c.len))
	for i in ps.size():
		ps[i]["@hips"] = (ps[i]["@hips"] as Vector3) - drift * (float(i) / (ps.size() - 1))
	var first: Dictionary = ps[0].duplicate()
	for i in range(maxi(1, ps.size() - n), ps.size()):
		var k: float = smoothstep(0.0, 1.0, float(i - (ps.size() - n - 1)) / n)
		for b in ps[i]:
			ps[i][b] = (ps[i][b] as Vector3).lerp(first[b], k) if b == "@hips" else (ps[i][b] as Quaternion).slerp(first[b], k)
	return c


## Sink the hips by `drop` (hips heights) over the second half of the cut; the knees fold to keep each foot where the clip had it.
func _crouch(src: Dictionary, c: Dictionary, drop: float) -> Dictionary:
	var sk: Skeleton3D = src.sk
	root.add_child(src.node)
	var ps: Array = c.poses
	for i in ps.size():
		var p: Dictionary = ps[i]
		_set_pose(sk, p, src)
		var feet: Dictionary = {}
		for side in ["Left", "Right"]:
			feet[side] = sk.get_bone_global_pose(sk.find_bone(side + "Foot"))
		p["@hips"] = (p["@hips"] as Vector3) - Vector3.UP * drop * smoothstep(0.35, 1.0, float(i) / (ps.size() - 1))
		_set_pose(sk, p, src)
		for side in ["Left", "Right"]:
			var bones: Array = [side + "UpLeg", side + "Leg", side + "Foot"]
			var h: Vector3 = sk.get_bone_global_pose(sk.find_bone(bones[0])).origin
			var k: Vector3 = sk.get_bone_global_pose(sk.find_bone(bones[1])).origin
			var f: Vector3 = sk.get_bone_global_pose(sk.find_bone(bones[2])).origin
			var to: Vector3 = (feet[side] as Transform3D).origin
			var a: float = h.distance_to(k)
			var b: float = k.distance_to(f)
			var d: float = clampf(h.distance_to(to), absf(a - b) + 0.001, a + b - 0.001)
			var dir: Vector3 = (to - h).normalized()
			var pole: Vector3 = (k - h) - dir * (k - h).dot(dir) + Vector3(0.0, 0.0, 0.05)
			var out: Vector3 = (pole - dir * pole.dot(dir)).normalized()
			var along: float = (a * a + d * d - b * b) / (2.0 * d)
			var knee: Vector3 = h + dir * along + out * sqrt(maxf(0.0, a * a - along * along))
			_aim(sk, p, bones[0], k - h, knee - h)
			_aim(sk, p, bones[1], sk.get_bone_global_pose(sk.find_bone(bones[2])).origin - knee, to - knee)
			var foot: int = sk.find_bone(bones[2])
			p[bones[2]] = (sk.get_bone_global_pose(sk.get_bone_parent(foot)).basis.get_rotation_quaternion().inverse()
				* (feet[side] as Transform3D).basis.get_rotation_quaternion()).normalized()
	return c


func _aim(sk: Skeleton3D, p: Dictionary, bone: String, from: Vector3, to: Vector3) -> void:
	var b: int = sk.find_bone(bone)
	var g: Quaternion = sk.get_bone_global_pose(b).basis.get_rotation_quaternion()
	var up: Quaternion = sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.get_rotation_quaternion()
	p[bone] = (up.inverse() * Quaternion(from.normalized(), to.normalized()) * g).normalized()
	sk.set_bone_pose_rotation(b, p[bone])
	sk.force_update_all_bone_transforms()


func _set_pose(sk: Skeleton3D, p: Dictionary, src: Dictionary) -> void:
	for b in p:
		if b == "@hips":
			sk.set_bone_pose_position(sk.find_bone("Hips"), (p[b] as Vector3) * float(src.hips))
		elif b != "Head" and sk.find_bone(b) >= 0:
			sk.set_bone_pose_rotation(sk.find_bone(b), p[b])
	sk.force_update_all_bone_transforms()


func _reverse(c: Dictionary) -> Dictionary:
	(c.poses as Array).reverse()
	return c


## The hips stay over the man's own spot: x and z are taken relative to the clip's first pose.
func _add(lib: AnimationLibrary, clip: String, c: Dictionary, loop: bool) -> void:
	var a := Animation.new()
	a.length = c.len
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var ps: Array = c.poses
	var at0: Vector3 = (ps[0]["@hips"] as Vector3) * Vector3(1, 0, 1)
	for b in ps[0]:
		var hips: bool = b == "@hips"
		var tr: int = a.add_track(Animation.TYPE_POSITION_3D if hips else Animation.TYPE_ROTATION_3D)
		a.track_set_path(tr, NodePath("Hips" if hips else str(b)))
		for i in ps.size():
			var t: float = c.len * float(i) / (ps.size() - 1)
			if hips:
				a.position_track_insert_key(tr, t, (ps[i][b] as Vector3) - at0)
			else:
				a.rotation_track_insert_key(tr, t, ps[i][b])
	lib.add_animation(clip, a)
	print("%s %.2f s, %d poses" % [clip, a.length, ps.size()])


## Where the hands go, in metres on a 1 m hips height, for authoring a tool's path along them.
func _hands(src: Dictionary, n: int) -> void:
	var sk: Skeleton3D = src.sk
	root.add_child(src.node)
	for i in n:
		var p: Dictionary = _pose(src, (src.anim as Animation).length * i / (n - 1), true)
		for b in p:
			if b == "@hips":
				sk.set_bone_pose_position(sk.find_bone("Hips"), (p[b] as Vector3) * float(src.hips))
			elif sk.find_bone(b) >= 0:
				sk.set_bone_pose_rotation(sk.find_bone(b), p[b])
		sk.force_update_all_bone_transforms()
		var row: String = "  t %.2f" % ((src.anim as Animation).length * i / (n - 1))
		for b in ["LeftHand", "RightHand", "Head", "LeftArm", "RightArm"]:
			row += "  %s %s" % [b, (sk.get_bone_global_pose(sk.find_bone(b)).origin / float(src.hips)).snapped(Vector3.ONE * 0.01)]
		print(row)
