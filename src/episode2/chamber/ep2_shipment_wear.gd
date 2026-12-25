class_name Ep2ShipmentWear
extends Node
## What the river does to one Shipment: its flag in the wind, and the claw marks and torn cloth each bear's grab leaves. A child of the crate.
const CLAWS := preload("res://src/episode2/art/shipment_claws.gdshader")
const MOST_MARKS := 12
const WIND := Vector3(-0.55, 0.0, -3.1)      # m/s: upriver, a little toward the ridge
const FULL_WIND := 4.0                       # m/s at which the cloth stands straight out
const STAFF_AT := Vector2(-0.50, -0.60)      # the crate's stern corner (x, z)
const STAFF_FOOT := 0.55
const STAFF_TOP := 2.34                      # clears the warehouse lintel when the crate is carried under it
const TURN := 3.0                            # 1/s: how fast the cloth comes round to the wind
var grabs: int = 0
var shelter: float = 0.0                     # 0 open river .. 1 behind a wall
var strength: float = 1.0
var _marks: Array[Vector4] = []
var _crate: Node3D
var _staff: MeshInstance3D
var _flag: MeshInstance3D
var _hide_mats: Array[ShaderMaterial] = []
var _yaw: float = NAN
var _last: Vector3 = Vector3.INF
var _moving: Vector3 = Vector3.ZERO
var _t: float = 0.0


static func fit(crate: Node3D, flag_size: Vector2) -> Ep2ShipmentWear:
	var w := Ep2ShipmentWear.new()
	w.name = "Wear"
	crate.add_child(w)
	w._build(crate, flag_size)
	return w


func _build(crate: Node3D, flag_size: Vector2) -> void:
	_crate = crate
	for mi in crate.get_child(0).find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != crate:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var mat := ShaderMaterial.new()
		mat.shader = CLAWS
		mat.set_shader_parameter("to_crate", Projection(xf))
		mat.set_meta("mesh", mi)
		_hide_mats.append(mat)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.35, 0.24, 0.14)
	wood.roughness = 0.9
	_staff = MeshInstance3D.new()
	_staff.name = "PennantPole"
	var rod := CylinderMesh.new()
	rod.top_radius = 0.024
	rod.bottom_radius = 0.032
	rod.height = STAFF_TOP - STAFF_FOOT
	rod.radial_segments = 10
	_staff.mesh = rod
	_staff.material_override = wood
	_staff.position = Vector3(STAFF_AT.x, (STAFF_TOP + STAFF_FOOT) * 0.5, STAFF_AT.y)
	crate.add_child(_staff)
	_flag = Ep2GmFlag.build(flag_size.x, flag_size.y)
	_flag.name = "Pennant"
	_flag.position = Vector3(STAFF_AT.x, STAFF_TOP - 0.04, STAFF_AT.y)
	_flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crate.add_child(_flag)
	_show()


## One bear takes hold at `at` (the crate's own frame): one more set of claw marks there, one more tear in the flag.
func grab(at: Vector3) -> void:
	var n: int = grabs
	grabs += 1
	var mark := Vector4(1.0 if at.x >= 0.0 else -1.0, clampf(at.z, -0.5, 0.5) + 0.16 * sin(float(n) * 2.4), 0.72 + 0.22 * sin(float(n) * 1.7 + 0.6),
		0.32 * sin(float(n) * 3.1 + 1.0))
	if _marks.size() < MOST_MARKS:
		_marks.append(mark)
	_show()


## What a retried gate puts back: the crate as it was when the gate opened.
func snapshot() -> Dictionary:
	return {"grabs": grabs, "marks": _marks.duplicate()}


func restore(was: Dictionary) -> void:
	grabs = int(was["grabs"])
	_marks.assign(was["marks"])
	_show()


func marks() -> Array[Vector4]: return _marks
func flag() -> MeshInstance3D: return _flag


## The way the cloth streams, world.
func fly() -> Vector3:
	return _flag.global_basis.z.normalized()


func _show() -> void:
	(_flag.material_override as ShaderMaterial).set_shader_parameter("grabs", float(grabs))
	var packed: Array[Vector4] = _marks.duplicate()
	packed.resize(MOST_MARKS)
	for mat in _hide_mats:
		mat.set_shader_parameter("marks", packed)
		mat.set_shader_parameter("count", _marks.size())
		(mat.get_meta("mesh") as MeshInstance3D).material_overlay = mat if not _marks.is_empty() else null


## One frame of wind: what the cloth feels is the wind less the crate's own way, so it trails when the current or the bears move it.
func step(delta: float) -> void:
	if not _crate.is_inside_tree() or delta <= 0.0:
		return
	_t += delta
	var at: Vector3 = _crate.global_position
	if _last != Vector3.INF:
		_moving = _moving.lerp(((at - _last) / delta).limit_length(4.0), 1.0 - exp(-delta * 4.0))
	_last = at
	var gust: float = 1.0 + 0.16 * sin(_t * 0.7) + 0.09 * sin(_t * 1.9 + 1.0)
	var felt: Vector3 = (WIND.rotated(Vector3.UP, 0.13 * sin(_t * 0.43)) * gust - _moving) * (1.0 - 0.9 * shelter)
	strength = lerpf(strength, clampf(felt.length() / FULL_WIND, 0.0, 1.0), 1.0 - exp(-delta * 2.5))
	var want: float = atan2(felt.x, felt.z)
	_yaw = want if is_nan(_yaw) else lerp_angle(_yaw, want, 1.0 - exp(-delta * TURN * maxf(strength, 0.1)))
	var local: Vector3 = _crate.global_basis.inverse() * Vector3(sin(_yaw), 0.0, cos(_yaw))
	_flag.rotation.y = atan2(local.x, local.z)
	(_flag.material_override as ShaderMaterial).set_shader_parameter("strength", strength)
