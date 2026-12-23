class_name Ep2QuadNetBake
extends Resource
## The baked cloth of the quad's camouflage net (tools/ep2_forge/quad_net_sim.py): int16 millimetres, frame by frame, quad-local.

@export var nx: int = 0
@export var nz: int = 0
@export var cell: float = 0.0
@export var fps: float = 12.0
@export var frames: int = 0
## The vertex in Inferno's fist, and the second he lets go of it.
@export var grip: int = 0
@export var let_go: float = 0.0
@export var data: PackedByteArray = PackedByteArray()


func point(frame: int, vertex: int) -> Vector3:
	var o: int = (frame * nx * nz + vertex) * 6
	return Vector3(data.decode_s16(o), data.decode_s16(o + 2), data.decode_s16(o + 4)) * 0.001


func frame_points(frame: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(nx * nz)
	for v in nx * nz:
		out[v] = point(frame, v)
	return out


func duration() -> float:
	return float(frames - 1) / fps
