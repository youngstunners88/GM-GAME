extends Node
## Measures Lil Blunt's two bow arms from his own eye, per draw phase (H11, founder 2026-12-12 "the poles on his arms are unacceptable"):
## where each arm piece starts and ends in camera space and on a 1600x900 screen, and the elbow angle. No rendering needed (headless).
##   godot --headless --path . res://tools/ep2_shots/bow_arm_probe.tscn
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
var _c: GoldTownChamber = null
var _vp: SubViewport = null


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1600, 900)
	add_child(_vp)
	_c = TOWN.instantiate()
	_vp.add_child(_c)
	_c.setup(0, [], 0)
	await get_tree().process_frame
	_c.set_process(false)
	_c.set_physics_process(false)
	_c.skip_armory_intro()
	var st: Ep2ArmoryState = _c.armory
	st.acquire(Ep2ArmoryState.BOW)
	st.arrows = 12
	(st.firearm(Ep2ArmoryState.BOW) as Ep2Bow).rounds = 12
	_c._player_pos = Ep2GoldTown.local_to_world("Bldg_Armory", Vector3(4.0, 0.0, 9.0))
	_c._look_yaw = PI
	_c._look_pitch = -0.04
	_c.select_weapon(Ep2ArmoryState.BOW)
	_step(0.6)
	_dump("hip")
	surfaces(_c.get_viewmodel().rifle)
	_c.shoot()
	_step(0.23)
	_dump("draw_third")
	_step(0.23)
	_dump("draw_twothird")
	_step(0.2)
	_dump("full")
	_step(0.07)
	_dump("loose")
	_step(0.32)
	_dump("renock")
	_step(0.4)
	_dump("ready_again")
	get_tree().quit()


func _step(seconds: float) -> void:
	for i in int(seconds * 60.0):
		_c.step(1.0 / 60.0)


func _dump(phase: String) -> void:
	var cam: Camera3D = _c._camera
	var view: Node3D = _c.get_viewmodel().rifle
	var inv: Transform3D = cam.global_transform.affine_inverse()
	var line: String = "ARM_PROBE %s" % phase
	for n in ["Grip", "Nock", "RightHand"]:
		var node: Node3D = view.get_node_or_null(n)
		if node != null:
			line += " %s=%s%s" % [n, _v(inv * node.global_position), _px(cam, node.global_position)]
	for arm_name in ["BowUpperArm", "BowForearm", "StringForearm", "StringUpperArm"]:
		var mi: MeshInstance3D = view.find_child(arm_name, true, false) as MeshInstance3D
		if mi == null or not mi.is_visible_in_tree():
			continue
		var a: Vector3 = mi.get_meta("from", Vector3.INF)
		var b: Vector3 = mi.get_meta("to", Vector3.INF)
		if a.is_finite():
			var ga: Vector3 = view.global_transform * a             # the arm solver records its ends in the bow's own space
			var gb: Vector3 = view.global_transform * b
			line += " %s[%s%s -> %s%s len=%.3f]" % [arm_name, _v(inv * ga), _px(cam, ga), _v(inv * gb), _px(cam, gb), ga.distance_to(gb)]
		else:
			var bb: AABB = mi.global_transform * mi.get_aabb()
			line += " %s[aabb cam %s..%s]" % [arm_name, _v(inv * bb.position), _v(inv * bb.end)]
	for k in ["bow_elbow_deg", "string_elbow_deg"]:
		if view.has_meta(k):
			line += " %s=%.1f" % [k, float(view.get_meta(k))]
	print(line)


func _v(p: Vector3) -> String:
	return "(%.3f,%.3f,%.3f)" % [p.x, p.y, p.z]


func _px(cam: Camera3D, p: Vector3) -> String:
	if cam.is_position_behind(p):
		return "@behind"
	var s: Vector2 = cam.unproject_position(p)
	return "@%d,%d" % [roundi(s.x), roundi(s.y)]


## Surfaces of the founder's arm meshes and how far each runs along the cut's axis (mesh-local), so the wrist can be found.
static func surfaces(view: Node3D) -> void:
	for n in ["BowArm", "RightHand"]:
		var mi: MeshInstance3D = view.find_child(n, true, false) as MeshInstance3D
		if mi == null:
			continue
		var fm: Node3D = mi.find_child("*Forearm", true, false) as Node3D
		var at: Vector3 = fm.get_meta("from") if fm != null else Vector3.ZERO
		var to: Vector3 = fm.get_meta("to") if fm != null else Vector3.FORWARD
		var axis: Vector3 = (to - at).normalized()
		for i in mi.mesh.get_surface_count():
			var mat: Material = mi.mesh.surface_get_material(i)
			var vs: PackedVector3Array = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			var lo: float = INF
			var hi: float = -INF
			var hist := {}
			for v in vs:
				var d: float = (v - at).dot(axis)
				lo = minf(lo, d)
				hi = maxf(hi, d)
				var k: int = floori(d / 0.05)
				hist[k] = int(hist.get(k, 0)) + 1
			var keys: Array = hist.keys()
			keys.sort()
			var hs: String = ""
			for k in keys:
				hs += " %.2f:%d" % [float(k) * 0.05, hist[k]]
			print("SURF %s s%d %s verts=%d along=[%.3f, %.3f] hist%s" % [n, i, mat.resource_name if mat else "-", vs.size(), lo, hi, hs])
