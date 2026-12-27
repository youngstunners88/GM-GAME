class_name Ep2SeatFit
extends RefCounted
## How a seated body lies on the furniture it is drawn on, in cm, from the skinned mesh and the furniture's own triangles.

const SINK_TOL_CM := 4.0                          # clothes and flesh press this far into a hard seat
const FLOAT_TOL_CM := 6.0
const HIPS_CM := Vector2(7.0, 16.0)               # hip joints over the board: the flesh and clothes under them
const CLOTH := 0.3                               # this share of the underside is loose cloth (a skirt, an apron) that hangs through any seat
const BACK_TOL_CM := 4.0
const SHARE := 0.02                               # this share of the points may be past the reading: a stray fold is not a body
const SEAT_R := 0.2                               # the part of him that rests on the seat: this far round his hip joints
const SEAT_PARTS := ["hips", "pelvis", "upleg", "thigh"]
const BACK_PARTS := ["hips", "pelvis", "spine", "chest"]


## Every visible triangle under `roots`, in world space.
static func triangles(roots: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for root in roots:
		var found: Array = (root as Node).find_children("*", "MeshInstance3D", true, false)
		if root is MeshInstance3D:
			found.append(root)
		for n in found:
			var mi: MeshInstance3D = n
			if mi.mesh == null or not mi.is_visible_in_tree() or mi.skin != null:
				continue
			out.append_array(mi.global_transform * mi.mesh.get_faces())
	return out


## Those of `tris` whose box touches `box`.
static func near(tris: PackedVector3Array, box: AABB) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(0, tris.size() - 2, 3):
		var b := AABB(tris[i], Vector3.ZERO).expand(tris[i + 1]).expand(tris[i + 2])
		if b.grow(0.001).intersects(box):
			out.append(tris[i])
			out.append(tris[i + 1])
			out.append(tris[i + 2])
	return out


## The highest surface of `tris` at or under `from`, NAN when there is none.
static func surface_under(tris: PackedVector3Array, from: Vector3) -> float:
	var best: float = NAN
	for i in range(0, tris.size() - 2, 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.DOWN, tris[i], tris[i + 1], tris[i + 2])
		if hit != null and (is_nan(best) or (hit as Vector3).y > best):
			best = (hit as Vector3).y
	return best


## {"seat": top under the hips (NAN = no seat there), "gap_cm": the body's underside over it (+ floats, - sinks),
##  "back_cm": how far the back is through the backrest, "hip_cm": the hip joints over the seat}. `ahead`: the way the sitter faces.
static func measure(actor: Node, seat_tris: PackedVector3Array, ahead: Vector3) -> Dictionary:
	var out: Dictionary = {"seat": NAN, "gap_cm": NAN, "back_cm": 0.0, "hip_cm": NAN}
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(actor)
	if sk == null:
		return out
	var hip_bones: PackedInt32Array = Ep2SpatialFit.find_bones(sk, ["upleg", "thigh"], ["twist"])
	if hip_bones.size() < 2:
		return out
	var hips: Vector3 = (Ep2SpatialFit.bone_world(sk, hip_bones[0]).origin + Ep2SpatialFit.bone_world(sk, hip_bones[1]).origin) * 0.5
	var tris: PackedVector3Array = near(seat_tris, AABB(hips - Vector3(0.6, 0.7, 0.6), Vector3(1.2, 1.5, 1.2)))
	var seat: float = surface_under(tris, hips + Vector3.UP * 0.35)
	if is_nan(seat):
		return out
	out.seat = seat
	out.hip_cm = (hips.y - seat) * 100.0
	var gaps: Array = []
	for p in _points(actor, sk, SEAT_PARTS):
		if Vector2(p.x - hips.x, p.z - hips.z).length() > SEAT_R or p.y > hips.y:
			continue
		var top: float = surface_under(tris, Vector3(p.x, hips.y + 0.35, p.z))
		if not is_nan(top) and absf(top - seat) < 0.06:
			gaps.append((p.y - top) * 100.0)
	if not gaps.is_empty():
		gaps.sort()
		out.gap_cm = gaps[int(gaps.size() * CLOTH)]
	var fwd := Vector3(ahead.x, 0.0, ahead.z).normalized()
	var depths: Array = []
	for p in _points(actor, sk, BACK_PARTS):
		if p.y < seat + 0.08:
			continue
		var front: float = -INF                      # the backrest's front face behind him, along `fwd`
		var from: Vector3 = p + fwd * (0.15 - (p - hips).dot(fwd))
		for i in range(0, tris.size() - 2, 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(from, -fwd, tris[i], tris[i + 1], tris[i + 2])
			if hit != null:
				front = maxf(front, ((hit as Vector3) - hips).dot(fwd))
		if front > -INF:
			depths.append((front - (p - hips).dot(fwd)) * 100.0)
	if not depths.is_empty():
		depths.sort()
		out.back_cm = maxf(0.0, depths[int((depths.size() - 1) * (1.0 - SHARE))])
	return out


static func _points(actor: Node, sk: Skeleton3D, parts: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for b in Ep2SpatialFit.find_bones(sk, parts, ["twist"]):
		out.append_array(Ep2SpatialFit.skinned_bone_points(actor, sk.get_bone_name(b), 0.5, 6))
	return out


## His thighs lie on the board, whatever his coat does.
static func hips_on(m: Dictionary) -> bool:
	return not is_nan(m.hip_cm) and m.hip_cm >= HIPS_CM.x and m.hip_cm <= HIPS_CM.y


static func fits(m: Dictionary) -> bool:
	return not is_nan(m.gap_cm) and m.gap_cm >= -SINK_TOL_CM and m.gap_cm <= FLOAT_TOL_CM and m.back_cm <= BACK_TOL_CM and hips_on(m)


static func describe(m: Dictionary) -> String:
	return "seat %.3f, body %+.1f cm over it, back %.1f cm through, hip joints %.1f cm over" % [m.seat, m.gap_cm, m.back_cm, m.hip_cm]
