class_name Ep2SpatialFit
extends RefCounted
## Spatial-fit proof (founder 2026-11-29: "Create a skill that prevents you from making these stupid spatial mistakes").
## ONE implementation of the four measurements every Episode 2 placement must pass, shared by the headless gate
## (tests/ep2_spatial_fit_test.gd), the shot tools and the browser beacon (window.__gm.spatial via harness_hooks.gd).
## Skill: .claude/skills/ep2-spatial-fit-proof/SKILL.md.
##
## Every number is in centimetres and every check MEASURES; nothing is eyeballed:
##   containment      actor body box inside an enclosure box (lift cage, seat, saddle, doorway): overflow per axis
##   ground_contact   lowest foot/hoof sole (or a lying torso) vs the floor straight below: signed gap
##   interpenetration two actors' body capsules: overlap depth (0 = touching at most)
##   hand_contact     a hand bone vs the grip marker it is meant to hold: distance
##
## Bones are read through bone_world(), which uses the pose cached by an Ep2SpatialTap on skeleton_updated when one is
## attached (Godot 4.3 restores modifier poses after the pass, so a bone read later shows the UNMODIFIED pose: IK hands
## look like they are somewhere else). attach_tap() adds one; without it the current bone pose is used.

## Default tolerances (cm). Callers may pass their own.
const GROUND_TOL_CM := 3.0
const HAND_TOL_CM := 3.0
const FIST_TOL_CM := 5.0
const PENETRATION_TOL_CM := 0.0

## Last failure lines (also printed). The browser beacon publishes these.
static var failures: Array[String] = []


## ---------------------------------------------------------------- bones

## The first Skeleton3D under `actor` (an Ep2Actor exposes .skeleton; town folk and props only carry one in their model).
static func skeleton_of(actor: Node) -> Skeleton3D:
	if actor == null:
		return null
	if actor is Skeleton3D:
		return actor
	var s = actor.get("skeleton")
	if s is Skeleton3D:
		return s
	var found: Array = actor.find_children("*", "Skeleton3D", true, false)
	return found[0] if not found.is_empty() else null


## Attach (once) the tap that caches every bone's world transform at the end of each skeleton update.
static func attach_tap(actor: Node) -> Ep2SpatialTap:
	var sk: Skeleton3D = skeleton_of(actor)
	if sk == null:
		return null
	var t: Ep2SpatialTap = sk.get_node_or_null("SpatialTap") as Ep2SpatialTap
	if t == null:
		t = Ep2SpatialTap.new()
		t.name = "SpatialTap"
		sk.add_child(t)
		t.bind(sk)
	return t


## `node`'s transform in `actor`'s own frame (the chain of local transforms up to it: no scene tree needed).
static func to_actor(node: Node3D, actor: Node) -> Transform3D:
	var t: Transform3D = node.transform
	var p: Node = node.get_parent()
	while p != null and p != actor:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


## World transform of `bone` on the final drawn pose (tap cache) or, without a tap, the current pose.
static func bone_world(sk: Skeleton3D, bone: int) -> Transform3D:
	var t: Ep2SpatialTap = sk.get_node_or_null("SpatialTap") as Ep2SpatialTap
	if t != null and t.has_pose(bone):
		return t.world(bone)
	return sk.global_transform * sk.get_bone_global_pose(bone)


## Bones whose lowercase name contains any of `keys` and none of `skip`.
static func find_bones(sk: Skeleton3D, keys: Array, skip: Array = []) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in sk.get_bone_count():
		var n: String = sk.get_bone_name(i).to_lower()
		var hit := false
		for k in keys:
			if n.contains(k):
				hit = true
				break
		for k in skip:
			if n.contains(k):
				hit = false
				break
		if hit:
			out.append(i)
	return out


## The hand bone for `side` ("left"/"right") on Meshy (LeftHand), Mixamo (mixamorig:LeftHand) or UE (hand_l) rigs.
static func hand_bone(sk: Skeleton3D, side: String) -> int:
	var s: String = side.to_lower()
	for i in sk.get_bone_count():
		var n: String = sk.get_bone_name(i).to_lower().replace("mixamorig:", "").replace("mixamorig_", "")
		if n == s + "hand" or n == "hand_" + s.substr(0, 1) or n == s + "_hand" or n == "hand." + s.substr(0, 1):
			return i
	return -1


## ---------------------------------------------------------------- ground contact

## Sole offset (m, world scale): how far the mesh's lowest point sits below the lowest foot bone on the REST pose.
## Calibrated once per skeleton from the bind pose and cached in its metadata, so "foot bone height" becomes "sole height".
static func sole_offset(actor: Node) -> float:
	var sk: Skeleton3D = skeleton_of(actor)
	if sk == null:
		return 0.0
	if sk.has_meta("spatial_sole"):
		return sk.get_meta("spatial_sole")
	# Measured in the skeleton's own frame: a pitched actor (a horse wading in, nose down) must give the same sole as a level one;
	# the world AABB of a tilted mesh drops far below its real soles.
	var to_local: Transform3D = sk.global_transform.affine_inverse()
	var feet: PackedInt32Array = foot_bones(sk)
	var low_bone: float = INF
	for b in feet:
		low_bone = minf(low_bone, sk.get_bone_global_rest(b).origin.y)
	var low_mesh: float = INF
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or not m.visible:
			continue
		low_mesh = minf(low_mesh, (to_local * m.global_transform * m.mesh.get_aabb()).position.y)
	if actor is Node3D and low_mesh == INF:
		for mi in (actor as Node3D).find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = mi
			if m.mesh != null:
				low_mesh = minf(low_mesh, (to_local * m.global_transform * m.mesh.get_aabb()).position.y)
	var sy: float = sk.global_transform.basis.get_scale().y
	low_bone *= sy
	low_mesh *= sy
	var off: float = 0.0
	if low_bone < INF and low_mesh < INF:
		off = clampf(low_bone - low_mesh, 0.0, 0.25)
	sk.set_meta("spatial_sole", off)
	return off


static func foot_bones(sk: Skeleton3D) -> PackedInt32Array:
	var f: PackedInt32Array = find_bones(sk, ["foot", "toe", "hoof", "ball_"], ["end", "upleg", "thigh"])
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).to_lower().ends_with("_ho"):      # the town horse rig: FL_ho / FR_ho / HL_ho / HR_ho
			f.append(i)
	return f


## Signed gap (cm) between the lowest sole of `actor` and the floor under it. +: floating, -: sunk.
## `floor_fn(Vector3) -> float` gives the floor height at a point (the room's own walkable function); without it a physics
## ray straight down is cast in `space` (porch boards, steps, terrain - anything with collision).
static func ground_gap_cm(actor: Node, floor_fn: Callable = Callable(), space: PhysicsDirectSpaceState3D = null, exclude: Array[RID] = []) -> float:
	var sk: Skeleton3D = skeleton_of(actor)
	if sk == null:
		return NAN
	var feet: PackedInt32Array = foot_bones(sk)
	if feet.is_empty():
		return NAN
	var low := Vector3(0, INF, 0)
	for b in feet:
		var p: Vector3 = bone_world(sk, b).origin
		if p.y < low.y:
			low = p
	var sole: float = low.y - sole_offset(actor)
	var floor_y: float = floor_at(low, floor_fn, space, exclude)
	if is_nan(floor_y):
		return NAN
	return (sole - floor_y) * 100.0


## Torso-to-floor gap (cm) for a body lying down: the lowest of hips/spine/chest bones minus a torso half-thickness.
static func torso_gap_cm(actor: Node, half_thickness_m: float, floor_fn: Callable = Callable(), space: PhysicsDirectSpaceState3D = null) -> float:
	var sk: Skeleton3D = skeleton_of(actor)
	if sk == null:
		return NAN
	var low := Vector3(0, INF, 0)
	for b in find_bones(sk, ["hips", "pelvis", "spine", "chest"]):
		var p: Vector3 = bone_world(sk, b).origin
		if p.y < low.y:
			low = p
	if low.y == INF:
		return NAN
	var fy: float = floor_at(low, floor_fn, space)
	return NAN if is_nan(fy) else (low.y - half_thickness_m - fy) * 100.0


static func floor_at(p: Vector3, floor_fn: Callable = Callable(), space: PhysicsDirectSpaceState3D = null, exclude: Array[RID] = []) -> float:
	if floor_fn.is_valid():
		return floor_fn.call(p)
	if space == null:
		return NAN
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 4.0)
	q.exclude = exclude
	var hit: Dictionary = space.intersect_ray(q)
	return hit.position.y if not hit.is_empty() else NAN


## ---------------------------------------------------------------- body volume

## World AABB of the actor's body from its bone cloud, padded by a flesh radius (fraction of the bone-cloud height).
## Bones are what the skin follows, so this tracks the pose in headless runs where skinned mesh bounds stay at bind pose.
static func body_aabb(actor: Node, pad_frac: float = 0.07) -> AABB:
	var sk: Skeleton3D = skeleton_of(actor)
	if sk == null:
		return AABB()
	var box := AABB()
	var first := true
	for b in sk.get_bone_count():
		var n: String = sk.get_bone_name(b).to_lower()
		if n.contains("end") or n.contains("ik") or n.contains("root") or n.contains("pole"):
			continue
		var p: Vector3 = bone_world(sk, b).origin
		if first:
			box = AABB(p, Vector3.ZERO)
			first = false
		else:
			box = box.expand(p)
	var pad: float = maxf(box.size.y, 0.3) * pad_frac
	return box.grow(pad)


## The actor's SKINNED mesh in world space (every `stride`-th vertex), deformed on the CPU exactly as the GPU does it:
## sum of weight * bone_world * bind_pose * vertex. Headless Godot never deforms skins, so this is the only way a gate can see where
## a boot or a fist really is. Slow (a 40k-vertex body at stride 6 is ~10 ms): sample frames, not every frame.
static func skinned_points(actor: Node, stride: int = 6) -> PackedVector3Array:
	var out := PackedVector3Array()
	var sk: Skeleton3D = skeleton_of(actor)
	if sk == null:
		return out
	var poses: Array[Transform3D] = []
	for b in sk.get_bone_count():
		poses.append(bone_world(sk, b))
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.skin == null or not m.is_visible_in_tree():
			continue
		var bind_bone: PackedInt32Array = PackedInt32Array()
		var binds: Array[Transform3D] = []
		for bi in m.skin.get_bind_count():
			var bb: int = m.skin.get_bind_bone(bi)
			if bb < 0:
				bb = sk.find_bone(m.skin.get_bind_name(bi))
			bind_bone.append(bb)
			binds.append(m.skin.get_bind_pose(bi))
		var cache: Array = m.get_meta("spatial_arrays", [])
		if cache.is_empty():
			for si in m.mesh.get_surface_count():
				var arr: Array = m.mesh.surface_get_arrays(si)
				if arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null:
					continue
				cache.append([arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_BONES], arr[Mesh.ARRAY_WEIGHTS]])
			m.set_meta("spatial_arrays", cache)
		for c in cache:
			var v: PackedVector3Array = c[0]
			var bones: PackedInt32Array = c[1]
			var w: PackedFloat32Array = c[2]
			var per: int = bones.size() / maxi(v.size(), 1)
			var i: int = 0
			while i < v.size():
				var p := Vector3.ZERO
				var ws: float = 0.0
				for k in per:
					var wk: float = w[i * per + k]
					if wk <= 0.0:
						continue
					var bi2: int = bones[i * per + k]
					if bi2 >= bind_bone.size() or bind_bone[bi2] < 0:
						continue
					p += (poses[bind_bone[bi2]] * binds[bi2] * v[i]) * wk
					ws += wk
				if ws > 0.0:
					out.append(p / ws)
				i += stride
	return out


## World AABB of the skinned mesh (empty AABB when the actor has no skin).
static func skinned_aabb(actor: Node, stride: int = 6) -> AABB:
	var pts: PackedVector3Array = skinned_points(actor, stride)
	if pts.is_empty():
		return AABB()
	var box := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		box = box.expand(p)
	return box


## Containment against the REAL skinned surface: the worst overflow (cm) of any skinned vertex outside `enclosure`.
static func skinned_containment_cm(actor: Node, enclosure: AABB, stride: int = 6) -> float:
	var box: AABB = skinned_aabb(actor, stride)
	if box.size == Vector3.ZERO:
		return containment_cm(actor, enclosure)
	var o: Vector3 = overflow_cm(box, enclosure)
	return maxf(o.x, maxf(o.y, o.z))


## Overflow (cm) of `inner` outside `outer`, per axis (0 on every axis = contained), and the worst axis.
static func overflow_cm(inner: AABB, outer: AABB) -> Vector3:
	var lo: Vector3 = (outer.position - inner.position).max(Vector3.ZERO)
	var hi: Vector3 = (inner.end - outer.end).max(Vector3.ZERO)
	return (lo.max(hi)) * 100.0


## Containment of an actor in an enclosure (world AABB). Returns the worst-axis overflow in cm.
static func containment_cm(actor: Node, enclosure: AABB, pad_frac: float = 0.07) -> float:
	var o: Vector3 = overflow_cm(body_aabb(actor, pad_frac), enclosure)
	return maxf(o.x, maxf(o.y, o.z))


## Horizontal body radius (m): half the shoulder span, floored, from the bones.
static func body_radius(actor: Node) -> float:
	var sk: Skeleton3D = skeleton_of(actor)
	if sk == null:
		return 0.25
	var l: int = -1
	var r: int = -1
	for i in sk.get_bone_count():
		var n: String = sk.get_bone_name(i).to_lower().replace("mixamorig:", "")
		if l < 0 and (n == "leftarm" or n == "upperarm_l" or n == "leftshoulder"):
			l = i
		if r < 0 and (n == "rightarm" or n == "upperarm_r" or n == "rightshoulder"):
			r = i
	if l < 0 or r < 0:
		return 0.25
	var span: float = bone_world(sk, l).origin.distance_to(bone_world(sk, r).origin)
	return clampf(span * 0.5, 0.12, 0.6)


## Capsule axis of an actor: from its lowest foot to its head (world). Falls back to the node origin + height.
static func capsule(actor: Node) -> Array:
	var sk: Skeleton3D = skeleton_of(actor)
	var a: Vector3 = (actor as Node3D).global_position if actor is Node3D else Vector3.ZERO
	var b: Vector3 = a + Vector3.UP * 1.7
	if sk != null:
		var hips: PackedInt32Array = find_bones(sk, ["hips", "pelvis"])
		var heads: PackedInt32Array = find_bones(sk, ["head"], ["end", "top"])
		if not hips.is_empty():
			var h: Vector3 = bone_world(sk, hips[0]).origin
			a = Vector3(h.x, a.y, h.z)
			b = Vector3(h.x, b.y, h.z)
		if not heads.is_empty():
			b = bone_world(sk, heads[0]).origin
	return [a, b, body_radius(actor)]


## Overlap depth (cm) of two actors' body capsules: >0 means they are inside each other.
static func penetration_cm(a: Node, b: Node) -> float:
	var ca: Array = capsule(a)
	var cb: Array = capsule(b)
	var d: float = _seg_seg_dist(ca[0], ca[1], cb[0], cb[1])
	return maxf(0.0, (ca[2] + cb[2]) - d) * 100.0


## Overlap depth (cm) of an actor's capsule with a body that is only a position (the first-person player: feet at `feet`,
## radius `r`, height `h`).
static func point_penetration_cm(a: Node, feet: Vector3, r: float, h: float) -> float:
	var ca: Array = capsule(a)
	var d: float = _seg_seg_dist(ca[0], ca[1], feet, feet + Vector3.UP * h)
	return maxf(0.0, (ca[2] + r) - d) * 100.0


## Overlap depth (cm) of an actor's capsule with a static box (wall, prop) in world space.
static func box_penetration_cm(a: Node, box: AABB) -> float:
	var c: Array = capsule(a)
	var best: float = 0.0
	for i in 9:
		var p: Vector3 = (c[0] as Vector3).lerp(c[1], i / 8.0)
		var q: Vector3 = p.clamp(box.position, box.end)
		var d: float = p.distance_to(q)
		var inside: bool = box.has_point(p)
		var depth: float = (c[2] + _inside_depth(p, box)) if inside else maxf(0.0, c[2] - d)
		best = maxf(best, depth)
	return best * 100.0


static func _inside_depth(p: Vector3, box: AABB) -> float:
	var lo: Vector3 = p - box.position
	var hi: Vector3 = box.end - p
	return minf(minf(minf(lo.x, hi.x), minf(lo.y, hi.y)), minf(lo.z, hi.z))


static func _seg_seg_dist(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3) -> float:
	var pts: PackedVector3Array = Geometry3D.get_closest_points_between_segments(p1, q1, p2, q2)
	return pts[0].distance_to(pts[1])


## ---------------------------------------------------------------- hands

## Distance (cm) from a hand bone (or a palm landmark in that bone's frame, metres) to a grip marker (world point).
static func hand_contact_cm(actor: Node, side: String, grip_world: Vector3, palm_local_m: Vector3 = Vector3.ZERO) -> float:
	var sk: Skeleton3D = skeleton_of(actor)
	if sk == null:
		return NAN
	var h: int = hand_bone(sk, side)
	if h < 0:
		return NAN
	var xf: Transform3D = bone_world(sk, h)
	var palm: Vector3 = xf.origin + xf.basis.orthonormalized() * palm_local_m
	return palm.distance_to(grip_world) * 100.0


## The skinned vertices a bone mostly carries (its weight >= `min_w`), in world space, CPU-deformed like skinned_points():
## the real fist or palm round a hand bone, not the bone's joint. Empty when the actor has no skin or no such bone.
static func skinned_bone_points(actor: Node, bone_name: String, min_w: float = 0.5, stride: int = 2) -> PackedVector3Array:
	var out := PackedVector3Array()
	var sk: Skeleton3D = skeleton_of(actor)
	if sk == null:
		return out
	var want: int = sk.find_bone(bone_name)
	if want < 0:
		return out
	var poses: Array[Transform3D] = []
	for b in sk.get_bone_count():
		poses.append(bone_world(sk, b))
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.skin == null or not m.is_visible_in_tree():
			continue
		var bind_bone := PackedInt32Array()
		var binds: Array[Transform3D] = []
		for bi in m.skin.get_bind_count():
			var bb: int = m.skin.get_bind_bone(bi)
			if bb < 0:
				bb = sk.find_bone(m.skin.get_bind_name(bi))
			bind_bone.append(bb)
			binds.append(m.skin.get_bind_pose(bi))
		for si in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(si)
			if arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null:
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per: int = bones.size() / maxi(v.size(), 1)
			var i: int = 0
			while i < v.size():
				var mine: float = 0.0
				for k in per:
					var bi2: int = bones[i * per + k]
					if bi2 < bind_bone.size() and bind_bone[bi2] == want:
						mine += w[i * per + k]
				if mine >= min_w:
					var p := Vector3.ZERO
					var ws: float = 0.0
					for k in per:
						var wk: float = w[i * per + k]
						var bi3: int = bones[i * per + k]
						if wk <= 0.0 or bi3 >= bind_bone.size() or bind_bone[bi3] < 0:
							continue
						p += (poses[bind_bone[bi3]] * binds[bi3] * v[i]) * wk
						ws += wk
					if ws > 0.0:
						out.append(p / ws)
				i += stride
	return out


## The vertices a bone mostly carries, in that BONE's own frame (skeleton units, bind pose): the hand's real shape round its bone,
## independent of any pose. Used to calibrate where a palm's skin is before a hand is placed on anything.
static func bone_local_points(actor: Node, bone_name: String, min_w: float = 0.5) -> PackedVector3Array:
	var out := PackedVector3Array()
	var sk: Skeleton3D = skeleton_of(actor)
	if sk == null:
		return out
	var want: int = sk.find_bone(bone_name)
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.skin == null:
			continue
		var bind_of: int = -1
		for bi in m.skin.get_bind_count():
			var bb: int = m.skin.get_bind_bone(bi)
			if bb < 0:
				bb = sk.find_bone(m.skin.get_bind_name(bi))
			if bb == want:
				bind_of = bi
		if bind_of < 0:
			continue
		var bind: Transform3D = m.skin.get_bind_pose(bind_of)
		for si in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(si)
			if arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null:
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per: int = bones.size() / maxi(v.size(), 1)
			for i in v.size():
				var mine: float = 0.0
				for k in per:
					if bones[i * per + k] == bind_of:
						mine += w[i * per + k]
				if mine >= min_w:
					out.append(bind * v[i])
	return out


## Skinning records of the vertices a bone mostly carries: one Array per vertex of [skeleton bone, weight, the vertex in that bone's
## bind frame] triples, so a caller can deform them under ANY trial pose (sum of weight * bone_pose * point) - the same linear blend
## skinned_points() and the GPU use, before the pose is ever applied to the skeleton.
static func skin_records(actor: Node, bone_name: String, min_w: float = 0.5) -> Array:
	var out: Array = []
	var sk: Skeleton3D = skeleton_of(actor)
	if sk == null:
		return out
	var want: int = sk.find_bone(bone_name)
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.skin == null:
			continue
		var bind_bone := PackedInt32Array()
		var binds: Array[Transform3D] = []
		for bi in m.skin.get_bind_count():
			var bb: int = m.skin.get_bind_bone(bi)
			if bb < 0:
				bb = sk.find_bone(m.skin.get_bind_name(bi))
			bind_bone.append(bb)
			binds.append(m.skin.get_bind_pose(bi))
		for si in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(si)
			if arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null:
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per: int = bones.size() / maxi(v.size(), 1)
			for i in v.size():
				var mine: float = 0.0
				var rec: Array = []
				for k in per:
					var bi2: int = bones[i * per + k]
					var wk: float = w[i * per + k]
					if wk <= 0.0 or bi2 >= bind_bone.size() or bind_bone[bi2] < 0:
						continue
					if bind_bone[bi2] == want:
						mine += wk
					rec.append([bind_bone[bi2], wk, binds[bi2] * v[i]])
				if mine >= min_w:
					out.append(rec)
	return out


## How far the skin is torn on the pose drawn now: the most any triangle edge has GROWN (cm) over its length on the REST pose (both
## deformed on the CPU like skinned_points). A hand fused to a thigh pulled up to a bar reads 60-80 cm (a web); a hand left half on
## the hips tears by tens of cm; a clean bend stretches its crease a few cm. `only_bones` (optional): count only edges touching a vertex
## weighted > 0.3 to one of these bones (the arms an IK hold moves), so a stretch the clip puts elsewhere neither hides nor fakes them.
static func skin_stretch_cm(actor: Node, only_bones: PackedStringArray = PackedStringArray()) -> float:
	var sk: Skeleton3D = skeleton_of(actor)
	if sk == null:
		return NAN
	var pose: Array[Transform3D] = []
	var rest: Array[Transform3D] = []
	for b in sk.get_bone_count():
		pose.append(bone_world(sk, b))
		rest.append(sk.global_transform * sk.get_bone_global_rest(b))
	var worst: float = 0.0
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.skin == null or not m.is_visible_in_tree():
			continue
		var bind_bone := PackedInt32Array()
		var binds: Array[Transform3D] = []
		var bind_sel := PackedByteArray()
		for bi in m.skin.get_bind_count():
			var bb: int = m.skin.get_bind_bone(bi)
			if bb < 0:
				bb = sk.find_bone(m.skin.get_bind_name(bi))
			bind_bone.append(bb)
			binds.append(m.skin.get_bind_pose(bi))
			bind_sel.append(1 if only_bones.is_empty() or (bb >= 0 and only_bones.has(sk.get_bone_name(bb))) else 0)
		for si in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(si)
			if arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null or arr[Mesh.ARRAY_INDEX] == null:
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var per: int = bones.size() / maxi(v.size(), 1)
			var p_now := PackedVector3Array()
			var p_rest := PackedVector3Array()
			p_now.resize(v.size())
			p_rest.resize(v.size())
			var sel := PackedByteArray()
			sel.resize(v.size())
			for i in v.size():
				var a := Vector3.ZERO
				var r := Vector3.ZERO
				var ws: float = 0.0
				for k in per:
					var wk: float = w[i * per + k]
					var bi2: int = bones[i * per + k]
					if wk <= 0.0 or bi2 >= bind_bone.size() or bind_bone[bi2] < 0:
						continue
					if wk > 0.3 and bind_sel[bi2] == 1:
						sel[i] = 1
					var lp: Vector3 = binds[bi2] * v[i]
					a += (pose[bind_bone[bi2]] * lp) * wk
					r += (rest[bind_bone[bi2]] * lp) * wk
					ws += wk
				if ws > 0.0:
					p_now[i] = a / ws
					p_rest[i] = r / ws
			var t: int = 0
			while t + 2 < idx.size():
				for e in 3:
					var i0: int = idx[t + e]
					var i1: int = idx[t + (e + 1) % 3]
					if sel[i0] == 0 and sel[i1] == 0:
						continue
					worst = maxf(worst, (p_now[i0].distance_to(p_now[i1]) - p_rest[i0].distance_to(p_rest[i1])) * 100.0)
				t += 3
	return worst


## Mean of a point cloud (NAN vector when empty).
static func centroid(pts: PackedVector3Array) -> Vector3:
	if pts.is_empty():
		return Vector3(NAN, NAN, NAN)
	var c := Vector3.ZERO
	for p in pts:
		c += p
	return c / float(pts.size())


## Distance (cm) from `p` to the nearest point of a cloud (NAN when empty): how far a hand's real skin is from a prop.
static func nearest_cm(pts: PackedVector3Array, p: Vector3) -> float:
	if pts.is_empty():
		return NAN
	var best: float = INF
	for q in pts:
		best = minf(best, q.distance_squared_to(p))
	return sqrt(best) * 100.0


## ---------------------------------------------------------------- reporting

## Record a check result: prints `SPATIAL_FAIL <beat> <actor> <check> <cm>` on failure. Returns ok.
static func report(beat: String, actor: String, check: String, cm: float, ok: bool) -> bool:
	if not ok:
		var line: String = "SPATIAL_FAIL %s %s %s %.1fcm" % [beat, actor, check, cm]
		failures.append(line)
		print(line)
	return ok


## Pass/fail helpers (NaN = could not measure = fail: a probe that cannot see never passes).
static func ok_ground(cm: float, tol: float = GROUND_TOL_CM) -> bool:
	return not is_nan(cm) and absf(cm) <= tol


static func ok_le(cm: float, tol: float) -> bool:
	return not is_nan(cm) and cm <= tol
