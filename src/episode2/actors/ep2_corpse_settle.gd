class_name Ep2CorpseSettle
extends RefCounted
## J9 (founder 2026-12-14, FIX THE SHIT 4, a repeat): "the dead ... must not be floating. They must have blood on them and they must be level
## with the ground!!!" One helper every death uses (skill ep2-corpses-lie-down):
##  - flat_mesh(): a static (unrigged) man is a statue posed mid-stride with his gun held out - laid on his back, a boot and his hands stood a
##    metre off the ground (the founder's ridge image, measured 0.97 m). His front-to-back depth is pressed flat, so he lies ~0.3 m deep.
##  - lie(): where the body goes - his fall line first, turned only as far as needed so the ground under the WHOLE body is even (a man on the
##    ridge lip no longer lies with his head out over the cliff), tilted with the slope it lies on.
##  - the blood is the game's own (Ep2BloodFx): a pool that spreads under him and a stain on the wound. No gore models: the game's tone.

## How much of a static body's front-to-back depth is kept when it lies down.
const LIE_FLAT := 0.3
## A lie is even when no point of the ground under the body is further than this from the straight line from his feet to his head.
const EVEN_M := 0.06
## The steepest ground a body lies along without turning (radians, ~20 degrees).
const MAX_SLOPE := 0.35
## The width across a lying body the ground is read over for its roll (m).
const WIDTH := 0.5
## The ways the body may turn from its fall line, tried in this order (radians).
const TURNS: Array = [0.0, 0.45, -0.45, 0.9, -0.9, 1.4, -1.4, 1.9, -1.9, 2.5, -2.5, PI]

static var _flat_cache: Dictionary = {}


## A copy of `mesh` with its depth (local Z, front to back) pressed toward the body's middle by LIE_FLAT; normals follow. Cached per mesh;
## a mesh whose vertex data cannot be read comes back unchanged.
static func flat_mesh(mesh: Mesh) -> Mesh:
	if mesh == null:
		return null
	var key: int = mesh.get_rid().get_id()
	if _flat_cache.has(key):
		return _flat_cache[key]
	var zs: Array = []
	var surfaces: Array = []
	for si in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(si)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
			_flat_cache[key] = mesh
			return mesh
		surfaces.append(arrays)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in range(0, v.size(), 13):
			zs.append(v[i].z)
	if zs.is_empty():
		_flat_cache[key] = mesh
		return mesh
	zs.sort()
	var zc: float = zs[zs.size() / 2]
	var out := ArrayMesh.new()
	for si in surfaces.size():
		var arrays: Array = surfaces[si]
		var v: PackedVector3Array = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		for i in v.size():
			v[i].z = zc + (v[i].z - zc) * LIE_FLAT
		arrays[Mesh.ARRAY_VERTEX] = v
		if arrays[Mesh.ARRAY_NORMAL] != null:
			var n: PackedVector3Array = (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
			for i in n.size():
				n[i] = Vector3(n[i].x, n[i].y, n[i].z / LIE_FLAT).normalized()
			arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_TANGENT] = null              # recomputed tangents are not worth it on a body on the ground
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(si, mesh.surface_get_material(si))
	_flat_cache[key] = out
	return out


## Where a body `length` m long lies when it falls from `feet` with its head going towards `fall_yaw` (all in the frame `ground` reads):
## {"yaw": the head's heading, "pitch": the rise from feet to head, "roll": the turn about that line that lays his
## shoulders on a cross slope (radians), "y": the height of his feet on the ground (lifted over any hump under him), "even": true when the ground under
## the whole body is even}. `ground` takes a point and returns the ground height there (NAN = no ground: that way is refused).
static func lie(feet: Vector3, fall_yaw: float, length: float, ground: Callable) -> Dictionary:
	var best: Dictionary = {}
	var best_score: float = INF
	for turn in TURNS:
		var yaw: float = fall_yaw + float(turn)
		var dir := Vector3(sin(yaw), 0.0, cos(yaw))
		var gs: Array = []
		var ok: bool = true
		for k in 5:
			var g: float = float(ground.call(feet + dir * length * float(k) / 4.0))
			if is_nan(g):
				ok = false
				break
			gs.append(g)
		if not ok:
			continue
		var rise: float = float(gs[4]) - float(gs[0])
		var dev: float = 0.0
		for k in 5:
			dev = maxf(dev, absf(float(gs[k]) - (float(gs[0]) + rise * float(k) / 4.0)))
		var pitch: float = atan2(rise, length)
		var lift: float = 0.0                              # a hump under him lifts the line, never through him
		for k in 5:
			lift = maxf(lift, float(gs[k]) - (float(gs[0]) + rise * float(k) / 4.0))
		# across him: the body's own +X (Basis(UP, yaw - PI) * X) - the ground's rise that way rolls him onto it
		var side: Vector3 = Basis(Vector3.UP, yaw - PI) * Vector3.RIGHT
		var mid: Vector3 = feet + dir * length * 0.5
		var gp: float = float(ground.call(mid + side * WIDTH * 0.5))
		var gm: float = float(ground.call(mid - side * WIDTH * 0.5))
		var roll: float = 0.0 if is_nan(gp) or is_nan(gm) else -atan2(gp - gm, WIDTH)
		var lie_at: Dictionary = {"yaw": yaw, "pitch": pitch, "roll": roll, "y": float(gs[0]) + lift, "even": dev <= EVEN_M and absf(pitch) <= MAX_SLOPE}
		var score: float = dev + maxf(0.0, absf(pitch) - MAX_SLOPE) * 2.0 + maxf(0.0, absf(roll) - MAX_SLOPE) * 2.0 + absf(float(turn)) * 0.01
		if bool(lie_at["even"]) and absf(roll) <= MAX_SLOPE:
			return lie_at
		if score < best_score:
			best_score = score
			best = lie_at
	if best.is_empty():
		return {"yaw": fall_yaw, "pitch": 0.0, "roll": 0.0, "y": NAN, "even": false}
	return best
