extends RefCounted
## A two-handed overhead swing read off a man's own Sledge clip: where the tool's shaft runs at every moment, in his frame. The tool's
## butt is at the origin, its shaft along +y, and +z is the side of its head that comes down first.

const CLIP := "Sledge"
const TOP := 0.63                        # the clip's overhead pose, as a fraction of its length
const N := 60

var hit: float = 0.9                     # the fraction at which the head lands
var _palms: Array = []                   # [left palm, right palm] in his frame


## Sample `m`, and find the first moment on the way down that `tip` (in the tool's frame) is as low as `crown` above his soles.
func measure(m: Node3D, tip: Vector3, crown: float) -> void:
	_palms.clear()
	var long: float = m.ap.get_animation(CLIP).length
	m.play(CLIP, 1.0, 0.0)
	for i in N + 1:
		m.ap.seek(long * i / N * 0.999, true)
		m.skel.force_update_all_bone_transforms()
		var inv: Transform3D = m.global_transform.affine_inverse()
		_palms.append([inv * m.hand("Left"), inv * m.hand("Right")])
	var low: float = INF
	for i in range(38, N + 1):
		var y: float = (at(float(i) / N) * tip).y
		if y < low:
			low = y
			hit = float(i) / N
		if y <= crown:
			break
	m.play("Observe", 1.0, 0.0)
	m.ap.advance(0.0)


## The tool in his frame at fraction `k` of the swing.
func at(k: float) -> Transform3D:
	var f: float = clampf(k, 0.0, 1.0) * N
	var i: int = mini(int(f), N - 1)
	var l: Vector3 = (_palms[i][0] as Vector3).lerp(_palms[i + 1][0], f - i)
	var r: Vector3 = (_palms[i][1] as Vector3).lerp(_palms[i + 1][1], f - i)
	var up: Vector3 = (r - l).normalized()
	return upright(l - up * 0.08, up, Vector3.UP.cross(up) if absf(up.y) < 0.98 else Vector3.RIGHT)


func palm(k: float, side: int) -> Vector3:
	return _palms[clampi(roundi(k * N), 0, N)][side]


static func upright(origin: Vector3, up: Vector3, across: Vector3) -> Transform3D:
	var x: Vector3 = (across - up * up.dot(across)).normalized()
	return Transform3D(Basis(x, up, x.cross(up)), origin)
