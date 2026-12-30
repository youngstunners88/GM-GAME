extends Node
## The auction crowd's life layer (extras/auction/crowd_life.gd): hips travel while the feet stay where the clip put them, heads turn
## to what they look at, and the dead are left alone.
## Run: godot --headless --path . res://tests/ep2_auction_crowd_life_test.tscn  ->  EP2_AUCTION_CROWD_LIFE: N checks, 0 FAIL
var _n := 0
var _fail := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	_n += 1
	if not ok:
		_fail += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])


## World positions of [hips, left foot, right foot] and the head's facing, sampled after the skeleton's modifiers have run.
func _sample(sk: Skeleton3D) -> Array:
	var got: Array = []
	var take := func() -> void:
		for n in ["Hips", "LeftFoot", "RightFoot"]:
			got.append(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin)
		got.append(sk.global_transform.basis * sk.get_bone_global_pose(sk.find_bone("Head")).basis)
	sk.skeleton_updated.connect(take, CONNECT_ONE_SHOT)
	var hips: int = sk.find_bone("Hips")
	sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips))    # a stopped clip writes nothing: mark it dirty
	for i in 3:
		await get_tree().process_frame
		if not got.is_empty():
			break
	return got.slice(0, 4)


## How far, front to back and side to side, the middle of the head's own skin lies from the Head joint. A rig centred on a gown's
## train had its joints behind the body: the face stretched and the bodice tore, and no other check saw it.
func _head_offset(sk: Skeleton3D) -> float:
	var head: int = sk.find_bone("Head")
	var sum := Vector3.ZERO
	var count := 0
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var skin: Skin = (mi as MeshInstance3D).skin
		if skin == null:
			continue
		var bind := -1
		for i in skin.get_bind_count():
			if skin.get_bind_name(i) == &"Head" or skin.get_bind_bone(i) == head:
				bind = i
		if bind < 0:
			continue
		var to_rest: Transform3D = sk.get_bone_global_rest(head) * skin.get_bind_pose(bind)
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var a: Array = mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var per: int = bones.size() / maxi(1, verts.size())
			for v in verts.size():
				for k in per:
					if bones[v * per + k] == bind and weights[v * per + k] > 0.5:
						sum += to_rest * verts[v]
						count += 1
	if count == 0:
		return INF
	var off: Vector3 = sum / float(count) - sk.get_bone_global_rest(head).origin
	return Vector2(off.x, off.z).length() * sk.global_transform.basis.get_scale().x


func _ready() -> void:
	print("EP2 auction crowd life")
	var house := Ep2AuctionHouse.new()
	add_child(house)
	var calls := 0
	while not house.built and calls < 200:
		house.build_next()
		calls += 1
	for i in 10:
		await get_tree().process_frame
	var life: Node = house.get_node_or_null("CrowdLife")
	check("the hall builds the life layer", life != null)
	var rows: Array = life.get("_rows") if life != null else []
	var fresh: int = rows.filter(func(r: Dictionary) -> bool: return (r.folk as Node).has_meta("auction_new")).size()
	check("all 19 new auction people have it", fresh == 19, "%d new of %d in the crowd" % [fresh, rows.size()])
	var off_head: Array = []
	for r in rows:
		if (r.folk as Node).has_meta("auction_new"):
			var d: float = _head_offset((r.mod as SkeletonModifier3D).get_skeleton())
			if d > 0.12:
				off_head.append("%s %.0f mm" % [(r.folk as Ep2TownFolk).model.scene_file_path.get_file(), d * 1000.0])
	check("every new person's Head joint sits inside their head", off_head.is_empty(), str(off_head))
	var slid: float = 0.0
	var least_travel: float = INF
	var turned: int = 0
	for r in rows:
		var folk: Ep2TownFolk = r.folk
		var mod: SkeletonModifier3D = r.mod
		var sk: Skeleton3D = mod.get_skeleton()
		var ap: AnimationPlayer = folk.anim_player()
		ap.speed_scale = 0.0
		mod.set("want_live", 0.0)
		mod.set("live", 0.0)
		mod.set_process(false)
		var rest: Array = await _sample(sk)
		if rest.size() < 4:
			check("the skeleton updates for " + str(folk.name), false)
			continue
		mod.set("live", 1.0)
		mod.set("_shift", 1.0)
		var right: Array = await _sample(sk)
		mod.set("_shift", -1.0)
		var left: Array = await _sample(sk)
		for a in [right, left]:
			for i in [1, 2]:
				slid = maxf(slid, (a[i] as Vector3).distance_to(rest[i]))
		least_travel = minf(least_travel, (right[0] as Vector3).distance_to(left[0]))
		mod.set("_shift", 0.0)
		mod.set("_yaw", 0.0)
		var ahead: Array = await _sample(sk)
		mod.set("_yaw", 1.0)
		var aside: Array = await _sample(sk)
		var angle: float = (ahead[3] as Basis).orthonormalized().get_rotation_quaternion().angle_to((aside[3] as Basis).orthonormalized().get_rotation_quaternion())
		if angle > 0.6:
			turned += 1
	check("feet stay planted through a full weight shift (worst %.1f mm)" % (slid * 1000.0), slid < 0.012)
	check("hips travel between the two legs (least %.1f mm)" % (least_travel * 1000.0), least_travel > 0.02)
	check("every head turns when its owner looks aside", turned == rows.size(), "%d/%d" % [turned, rows.size()])
	if not rows.is_empty():
		var f: Ep2TownFolk = rows[0].folk
		f.dead = true
		life.call("tick", 0.1, f.position)
		check("the dead are left alone", rows[0].mod.get("live") == 0.0 and not rows[0].mod.active)
	print("EP2_AUCTION_CROWD_LIFE: %d checks, %d FAIL" % [_n, _fail])
	get_tree().quit(0 if _fail == 0 else 1)
