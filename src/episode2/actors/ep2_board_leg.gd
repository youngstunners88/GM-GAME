extends Node3D
## Lil Blunt's pushing leg as he sees it from the board: chaps, buckled boot and spur, hung on his camera. `pose` walks it through one
## kick: the boot strikes the road ahead, drives back and lifts out of sight.

const BOARD := preload("res://src/episode2/actors/ep2_trail_board.gd")
# camera-space ankle positions through the stroke: [phase, position, toe pitch]
const STROKE: Array = [[0.0, Vector3(-0.30, -0.66, -0.78), 0.30], [0.22, Vector3(-0.27, -0.40, -0.92), 0.10],
	[0.55, Vector3(-0.29, -0.43, -0.76), -0.10], [0.78, Vector3(-0.33, -0.47, -0.56), -0.45], [1.0, Vector3(-0.31, -0.80, -0.50), -0.30]]


const TURN_OUT := 0.85


func build() -> void:
	name = "BoardLeg"
	var chaps: Material = BOARD._plain(Color(0.115, 0.068, 0.034), 0.85)
	var boot: Material = BOARD._plain(Color(0.050, 0.028, 0.016), 0.6)
	var brass: Material = BOARD._material("brass_worn", Color(0.80, 0.60, 0.26), 0.2, 0.85)
	var sole: Material = BOARD._plain(Color(0.07, 0.055, 0.045), 0.95)
	var knee := Vector3(0.015, 0.035, 0.22)            # low behind the boot, so the boot is what he sees
	_tube(Vector3(0, 0.07, 0.01), knee, 0.052, 0.062, chaps)                          # shin
	_ball(knee, 0.064, chaps)
	_tube(knee, Vector3(0.07, -0.36, 0.38), 0.062, 0.078, chaps)                      # thigh, down out of the picture to his hip
	_ball(Vector3(0, -0.035, -0.13), 0.052, boot)                                     # the toe cap
	_tube(Vector3(0, -0.02, 0), Vector3(0.008, 0.11, 0.04), 0.070, 0.066, boot)      # the boot's shaft
	_tube(Vector3(0, -0.035, 0.015), Vector3(0, -0.035, -0.13), 0.062, 0.052, boot)  # the foot
	_block(Vector3(0.125, 0.028, 0.245), Vector3(0, -0.095, -0.055), sole)
	_block(Vector3(0.10, 0.045, 0.07), Vector3(0, -0.115, 0.03), sole)               # the heel
	for at in [0.035, 0.085]:
		_tube(Vector3(0.0, at - 0.009, at * 0.07), Vector3(0.0, at + 0.009, at * 0.07 + 0.0013), 0.074, 0.074, brass)
	for i in 4:
		var a: float = PI * 0.25 * float(i)
		var arm := Vector3(0, sin(a), cos(a)) * 0.034
		_tube(Vector3(0, -0.075, 0.115) - arm, Vector3(0, -0.075, 0.115) + arm, 0.006, 0.006, brass)
	for part in get_children():                                                     # turned out, so the boot shows its side
		(part as Node3D).transform = Transform3D(Basis(Vector3.UP, TURN_OUT), Vector3.ZERO) * (part as Node3D).transform
	visible = false


## `k` 0..1 through one kick; outside it the leg is out of the picture.
func pose(k: float) -> void:
	visible = k > 0.0 and k < 1.0
	if not visible:
		return
	for i in STROKE.size() - 1:
		var a: Array = STROKE[i]
		var b: Array = STROKE[i + 1]
		if k <= float(b[0]):
			var t: float = inverse_lerp(float(a[0]), float(b[0]), k)
			position = (a[1] as Vector3).lerp(b[1], t)
			rotation.x = lerpf(float(a[2]), float(b[2]), t)
			return


func _tube(a: Vector3, b: Vector3, r_a: float, r_b: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r_a
	c.top_radius = r_b
	c.height = a.distance_to(b)
	c.radial_segments = 14
	c.rings = 1
	var up: Vector3 = (b - a).normalized()
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	_piece(c, Transform3D(Basis(side, up, side.cross(up)), (a + b) * 0.5), mat)


func _ball(at: Vector3, r: float, mat: Material) -> void:
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = r * 2.0
	ball.radial_segments = 14
	ball.rings = 7
	_piece(ball, Transform3D(Basis.IDENTITY, at), mat)


func _block(size: Vector3, at: Vector3, mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	_piece(box, Transform3D(Basis.IDENTITY, at), mat)


func _piece(mesh: Mesh, at: Transform3D, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = at
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
