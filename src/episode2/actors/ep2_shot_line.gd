class_name Ep2ShotLine
extends RefCounted
## SHOT TRUTH (founder 2026-12-09, FIX THE SHIT 2 G10: "You shouldnt be able to shoot them through the rock. What would be the point of
## hiding there."). Episode 2's hits are analytic (a ray against capsules, per room): nothing solid stops a round unless the room asks.
## This is the one list of a room's solids a round cannot pass - rocks, cover, ledges - and the one test every hit function in that room
## calls before it lets a target take the round: the nearest of the target and the solids wins. The same line answers for a shot AT him,
## so a rock he hides behind covers him too.
##
## Solids are cheap shapes, never mesh triangles (web frame time): an ellipsoid is a unit sphere under a transform (any scale and turn, so
## a squashed, scaled SphereMesh rock is exact), a box is an AABB under a transform. Coordinates are the room's own frame (the frame its
## `_player_pos` and its targets' capsules are in).

## [inverse transform, radius] per ellipsoid; [inverse transform, AABB] per box.
var _ellipsoids: Array = []
var _boxes: Array = []
## Names, for probes and gates ("which rock took it").
var _labels: Array = []


func size() -> int:
	return _ellipsoids.size() + _boxes.size()


func clear() -> void:
	_ellipsoids.clear()
	_boxes.clear()
	_labels.clear()


## A sphere of `radius` under `xf` (its scale / squash / turn make it an ellipsoid).
func add_ellipsoid(xf: Transform3D, radius: float, label: String = "") -> void:
	_ellipsoids.append([xf.affine_inverse(), radius, label])


## A SphereMesh MeshInstance3D as it stands (its mesh's height/radius squash and the node's transform relative to `frame`).
func add_sphere_mesh(mi: MeshInstance3D, frame: Node3D = null, label: String = "") -> void:
	var sm: SphereMesh = mi.mesh as SphereMesh
	if sm == null:
		return
	var squash: Vector3 = Vector3(1.0, sm.height / maxf(2.0 * sm.radius, 0.0001), 1.0)
	add_ellipsoid(relative(mi, frame) * Transform3D(Basis.from_scale(squash), Vector3.ZERO), sm.radius, label if label != "" else str(mi.name))


## An axis-aligned `box` in the frame `xf` maps into the room.
func add_box(xf: Transform3D, box: AABB, label: String = "") -> void:
	_boxes.append([xf.affine_inverse(), box, label])


## `node`'s transform in `frame`'s space (the room frame), whether or not the tree is live.
static func relative(node: Node3D, frame: Node3D) -> Transform3D:
	var xf: Transform3D = node.transform
	var n: Node = node.get_parent()
	while n != null and n != frame and n is Node3D:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


## The distance along the ray (eye, unit dir) to the first solid, or INF when nothing solid is on the line within `t_max`.
func first_solid(eye: Vector3, dir: Vector3, t_max: float = INF) -> float:
	var best: float = INF
	for e in _ellipsoids:
		var inv: Transform3D = e[0]
		var t: float = ray_sphere(inv * eye, inv.basis * dir, float(e[1]))
		if t >= 0.0 and t < best and t <= t_max:
			best = t
	for b in _boxes:
		var inv: Transform3D = b[0]
		var t: float = ray_box(inv * eye, inv.basis * dir, b[1])
		if t >= 0.0 and t < best and t <= t_max:
			best = t
	return best


## True when a solid stands on the line before `t` (a target at distance t is covered). `margin` forgives a target whose own body pokes
## into its rock (a crouched man's shoulder grazing the crest is still behind it only if the rock is in front of where the round meets him).
func blocked(eye: Vector3, dir: Vector3, t: float, margin: float = 0.05) -> bool:
	return first_solid(eye, dir, t - margin) < INF


## Label of the first solid on the line (probes); "" when none.
func first_label(eye: Vector3, dir: Vector3, t_max: float = INF) -> String:
	var best: float = INF
	var label: String = ""
	for e in _ellipsoids:
		var inv: Transform3D = e[0]
		var t: float = ray_sphere(inv * eye, inv.basis * dir, float(e[1]))
		if t >= 0.0 and t < best and t <= t_max:
			best = t
			label = str(e[2])
	for b in _boxes:
		var inv: Transform3D = b[0]
		var t: float = ray_box(inv * eye, inv.basis * dir, b[1])
		if t >= 0.0 and t < best and t <= t_max:
			best = t
			label = str(b[2])
	return label


## Ray o + d*t (d NOT normalised: it carries the inverse transform's scale, so t stays in the room's metres) against the sphere of
## radius r at the origin: the entry t, 0 when o is already inside, or -1.
static func ray_sphere(o: Vector3, d: Vector3, r: float) -> float:
	var a: float = d.dot(d)
	if a < 1e-12:
		return -1.0
	var b: float = 2.0 * o.dot(d)
	var c: float = o.dot(o) - r * r
	if c <= 0.0:
		return 0.0
	var disc: float = b * b - 4.0 * a * c
	if disc < 0.0:
		return -1.0
	var t: float = (-b - sqrt(disc)) / (2.0 * a)
	return t if t >= 0.0 else -1.0


## Slab test (d may be unnormalised, as above): the entry t into `box`, 0 when o is inside, or -1.
static func ray_box(o: Vector3, d: Vector3, box: AABB) -> float:
	var t0: float = 0.0
	var t1: float = INF
	for ax in 3:
		var lo: float = box.position[ax]
		var hi: float = box.end[ax]
		if absf(d[ax]) < 1e-10:
			if o[ax] < lo or o[ax] > hi:
				return -1.0
			continue
		var a: float = (lo - o[ax]) / d[ax]
		var b: float = (hi - o[ax]) / d[ax]
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
		if t0 > t1:
			return -1.0
	return t0
