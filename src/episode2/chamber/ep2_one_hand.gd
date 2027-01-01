class_name Ep2OneHand
extends RefCounted
## Takes the supporting (left) hand off a held gun while that hand has something else in it, and puts it back. The trigger hand, the gun and
## every material stay as they are. Scanned guns carry both gloves in one mesh: the left one's triangles are cut once per gun and kept.

## The left glove and its bracer on a scanned gun: everything of the glove ahead of this z is the left hand (model frame, muzzle +z).
const LEFT_FROM := {Ep2ArmoryState.WIN: -0.18, Ep2ArmoryState.SHOT: -0.05, Ep2ArmoryState.MP18: -0.12, Ep2ArmoryState.TOMMY: -0.02}
## Crumbs of that hand the scan left on the gun's own surface, hanging in the air under it once the hand is gone.
const CRUMBS := {
	Ep2ArmoryState.SHOT: AABB(Vector3(-0.07, -0.19, 0.04), Vector3(0.07, 0.08, 0.08)),
	Ep2ArmoryState.MP18: AABB(Vector3(-0.05, -0.15, -0.04), Vector3(0.08, 0.075, 0.08)),
	Ep2ArmoryState.TOMMY: AABB(Vector3(-0.026, -0.156, 0.028), Vector3(0.036, 0.038, 0.068)),
}
## The bow is drawn with one hand and held with the other: nothing is left for reins.
const BOTH_HANDS := [Ep2ArmoryState.BOW]

static var _cut: Dictionary = {}               # mesh -> the same mesh without the left hand


static func can(id: String) -> bool:
	return not id in BOTH_HANDS


## Show the view `id` with the left hand on the gun (`off` false) or away from it.
static func apply(view: Node3D, id: String, off: bool) -> void:
	if view == null or bool(view.get_meta("left_off", false)) == off or off and not can(id): return
	view.set_meta("left_off", off)
	for path in ["Hands/GunHandLeft", "Hands/LeftArm"]:
		var hand: Node3D = view.get_node_or_null(path) as Node3D
		if hand != null: hand.visible = not off
	for n in view.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.has_meta(Ep2LilBluntArms.SUPPORT_ARM):
			mi.visible = not off
		elif mi.has_meta("two_handed"):
			if not off: mi.mesh = mi.get_meta("two_handed")
			else: mi.mesh = _cut[mi.get_meta("two_handed")]
		elif off and LEFT_FROM.has(id) and _has_glove(mi):
			mi.set_meta("two_handed", mi.mesh)
			mi.mesh = _without_left(mi.mesh, mi.transform, id)


static func _has_glove(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or mi.has_meta("his_own"): return false
	for s in mi.mesh.get_surface_count():
		if Ep2LilBluntArms.is_glove(mi.mesh.surface_get_material(s)): return true
	return false


static func _without_left(mesh: Mesh, place: Transform3D, id: String) -> Mesh:
	if _cut.has(mesh): return _cut[mesh]
	var arm: Dictionary = Ep2LilBluntArms.SCAN_ARMS[id][0]
	var cuff: Vector3 = arm["cuff"]
	var out: Vector3 = (arm["along"] as Vector3).normalized()
	var wide: float = float(arm["mouth_r"]) * 1.9
	var crumbs: AABB = CRUMBS.get(id, AABB())
	var bare := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var mat: Material = mesh.surface_get_material(s)
		var glove: bool = Ep2LilBluntArms.is_glove(mat)
		var a: Array = mesh.surface_get_arrays(s)
		var v: PackedVector3Array = place * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var gone := PackedByteArray()
		gone.resize(v.size())
		for i in v.size():
			var p: Vector3 = v[i]
			if glove and p.z > float(LEFT_FROM[id]) or crumbs.has_point(p):
				gone[i] = 1
				continue
			var d: Vector3 = p - cuff
			var along: float = d.dot(out)
			if along > 0.012 and (d - out * along).length_squared() < wide * wide: gone[i] = 1
		var kept := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			if gone[idx[t]] == 0 or gone[idx[t + 1]] == 0 or gone[idx[t + 2]] == 0:
				kept.append(idx[t])
				kept.append(idx[t + 1])
				kept.append(idx[t + 2])
		a[Mesh.ARRAY_INDEX] = kept
		bare.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		bare.surface_set_material(s, mat)
	_cut[mesh] = bare
	return bare


## Cut the gun he rides with most ahead of the ride, while the room is built.
static func warm(vm: Ep2Viewmodel) -> void:
	var view: Node3D = vm._weapon_views.get(Ep2ArmoryState.WIN) if vm != null else null
	if view == null: return
	for n in view.find_children("*", "MeshInstance3D", true, false):
		if _has_glove(n): _without_left((n as MeshInstance3D).mesh, (n as MeshInstance3D).transform, Ep2ArmoryState.WIN)
