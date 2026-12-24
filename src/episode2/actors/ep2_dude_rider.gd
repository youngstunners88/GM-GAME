class_name Ep2DudeRider
extends RefCounted
## Dude on his own horse: the saddle and bridle it wears, the reins, and one clock that takes him from the ground into the saddle.
## Clock 0 is standing at the horse's left side, SECONDS is seated; run it forward to mount and backward to get down. Below 0
## (down to -CHECK) he tugs the cinch tight before he goes up. Points are in the horse's rest space (Ep2HorseFrame).
const SECONDS := 3.3
const CHECK := 2.8
const LET_GO := 0.5                          # seconds to come back to his own standing pose after he is down
const TRACK := preload("res://src/episode2/actors/ep2_motion_track.gd")
const STAND := Vector3(-0.22, 0.0, -0.62)
const FACE := Vector3(0.552, 0.0, 0.834)     # at the stirrup he faces the horse, turned a little to its head
const LEFT_OF := Vector3(0.834, 0.0, -0.552)
const SEAT := Vector3(-0.17, 1.66, 0.05)
const STIRRUP_L := Vector3(-0.150, 0.885, -0.305)
const STIRRUP_R := Vector3(-0.150, 0.885, 0.405)
const PLANT_L := STAND + LEFT_OF * 0.11 + FACE * 0.03 + Vector3(0.0, 0.10, 0.0)
const PLANT_R := STAND - LEFT_OF * 0.11 - FACE * 0.03 + Vector3(0.0, 0.10, 0.0)
const FORK := Vector3(0.0, 1.57, -0.19)
const CANTLE := Vector3(-0.45, 1.60, -0.20)
const REIN_HAND := Vector3(0.03, 1.84, 0.02)
const THIGH := Vector3(0.07, 1.67, 0.27)
const BIT: Array = [Vector3(1.088, 1.428, -0.049), Vector3(1.066, 1.397, 0.102)]
const HORN := Vector3(0.10, 1.73, 0.05)

const HIPS: Array = [[-2.8, Vector3(-0.22, 0.86, -0.62)], [-2.1, Vector3(-0.14, 0.83, -0.58)], [-1.65, Vector3(-0.16, 0.77, -0.63)],
	[-1.25, Vector3(-0.14, 0.83, -0.58)], [-0.8, Vector3(-0.16, 0.76, -0.64)], [-0.35, Vector3(-0.17, 0.84, -0.59)],
	[0.3, Vector3(-0.20, 0.86, -0.59)], [1.0, Vector3(-0.20, 0.83, -0.57)], [1.32, Vector3(-0.17, 0.76, -0.55)],
	[1.85, Vector3(-0.11, 1.38, -0.47)], [2.15, Vector3(-0.10, 1.69, -0.42)], [2.5, Vector3(-0.17, 1.80, -0.24)],
	[2.85, Vector3(-0.19, 1.77, -0.02)], [3.3, SEAT]]
const FOOT_L: Array = [[0.42, PLANT_L], [0.74, Vector3(-0.32, 0.66, -0.47)], [1.02, STIRRUP_L]]
const TOES_L: Array = [[0.42, FACE], [0.74, Vector3(0.95, -0.25, 0.25)], [1.02, Vector3(1.0, 0.12, 0.06)], [2.4, Vector3(1.0, 0.12, 0.06)],
	[3.2, Vector3(1.0, 0.13, -0.18)]]
const FOOT_R: Array = [[1.36, PLANT_R], [1.56, PLANT_R + Vector3(-0.02, 0.13, -0.02)], [1.95, Vector3(-0.44, 0.92, -0.66)],
	[2.22, Vector3(-0.72, 1.46, -0.45)], [2.46, Vector3(-0.76, 1.80, -0.08)], [2.68, Vector3(-0.60, 1.72, 0.30)],
	[2.92, Vector3(-0.34, 1.20, 0.50)], [3.18, STIRRUP_R]]
const TOES_R: Array = [[1.36, FACE], [1.56, Vector3(0.45, -0.75, 0.6)], [2.22, Vector3(0.1, -0.7, 0.4)], [2.46, Vector3(-0.35, -0.55, 0.6)],
	[2.92, Vector3(0.6, -0.6, 0.35)], [3.2, Vector3(1.0, 0.13, 0.18)]]
const HAND_L: Array = [[-2.8, FORK], [2.55, FORK], [3.05, REIN_HAND]]
const HAND_R: Array = [[-2.8, Vector3(-0.10, 0.98, -0.34)], [-2.1, Vector3(-0.06, 1.00, -0.31)], [-1.65, Vector3(-0.10, 1.12, -0.45)],
	[-1.25, Vector3(-0.06, 1.00, -0.31)], [-0.8, Vector3(-0.10, 1.14, -0.46)], [-0.35, Vector3(-0.12, 1.12, -0.42)], [0.25, CANTLE],
	[2.1, CANTLE], [2.42, Vector3(0.03, 1.73, 0.13)], [2.85, Vector3(0.03, 1.73, 0.13)], [3.3, THIGH]]
const LEAN: Array = [[-2.8, Vector3.ZERO], [-2.1, Vector3(0.05, 0.0, 0.26)], [-1.65, Vector3(-0.02, 0.0, -0.06)], [-1.25, Vector3(0.05, 0.0, 0.24)],
	[-0.8, Vector3(-0.02, 0.0, -0.08)], [-0.2, Vector3(0.0, 0.0, 0.10)], [0.9, Vector3(0.0, 0.0, 0.16)], [1.32, Vector3(0.06, 0.0, 0.34)],
	[1.95, Vector3(0.10, 0.0, 0.52)], [2.4, Vector3(0.20, 0.0, 0.34)], [2.9, Vector3(0.16, 0.0, 0.03)], [3.3, Vector3(0.05, 0.0, 0.0)]]
const YAW: Array = [[1.1, 0.585], [2.0, 0.85], [2.65, 1.42], [3.1, PI * 0.5]]
const EYES: Array = [[-2.8, Vector3(-0.05, 1.05, -0.2)], [-0.7, Vector3(-0.05, 1.05, -0.2)], [0.1, Vector3(-0.1, 1.65, 0.0)],
	[1.8, Vector3(0.4, 1.6, 0.1)], [2.7, Vector3(3.0, 1.7, 0.1)]]

## How he carries his upper back, shoulders and neck around the horse (bone rotations). The seat and the hands are laid over it, so it
## is the same whatever clip he came from.
const CARRIAGE: Dictionary = {
	"Spine1": Quaternion(0.0036, 0.07256, -0.13032, 0.98881), "Spine2": Quaternion(-0.01086, 0.00211, -0.20005, 0.97972),
	"LeftShoulder": Quaternion(-0.83495, 0.11106, 0.04849, 0.53682), "RightShoulder": Quaternion(0.15473, -0.62542, -0.7481, 0.15894),
	"Neck": Quaternion(-0.03372, -0.07491, -0.17535, 0.98107), "Head": Quaternion(-0.03009, 0.10724, 0.21143, 0.97103)}

var folk: Ep2TownFolk
var rig: Ep2ContactRig
var frame: Ep2HorseFrame
## Who he is talking to from the saddle (yard space), and how far he has turned to them (0..1).
var attend_at := Vector3.ZERO
var attend: float = 0.0
const TWIST := 0.55                          # radians his chest turns to them; his neck does the rest
var _reins: ImmediateMesh
var _rein_mat: StandardMaterial3D


static func saddle_up(yard: Node3D, who: Ep2TownFolk, horse: Node3D) -> Ep2DudeRider:
	var r := Ep2DudeRider.new()
	r.folk = who
	r.rig = Ep2ContactRig.of(who)
	r.frame = Ep2HorseFrame.of(horse)
	if r.rig == null or r.frame == null or not Ep2StableKit.ready(): return null
	r.frame.wear(Ep2StableKit.piece("Saddle"), "spine")
	r.frame.wear(Ep2StableKit.piece("Bridle"), "head")
	r._reins = ImmediateMesh.new()
	r._rein_mat = StandardMaterial3D.new()
	r._rein_mat.albedo_color = Color(0.13, 0.07, 0.04)
	r._rein_mat.roughness = 0.7
	r._rein_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "DudeReins"
	mi.mesh = r._reins
	yard.add_child(mi)
	return r


## Where he stands to get on, and which way he faces there, in the yard.
func stand() -> Vector3:
	return frame.horse.transform * STAND


func stand_yaw() -> float:
	return frame.horse.rotation.y + float(YAW[0][1])


func root_at(clock: float, seat: Vector3) -> Vector3:
	return stand().lerp(seat, smoothstep(1.32, 2.9, clock))


func yaw_at(clock: float) -> float:
	return frame.horse.rotation.y + float(TRACK.at(YAW, clock))


const FACE_UP := 1.0                         # Lil Blunt's face over his boots
## Lay the pose for `clock` over the clip. `w` blends it in from his standing pose. `gait` (radians through the horse's stride) and
## `sway` (0..1) move him with a walking horse; `turning` (rad/s, + to its left) leans him and turns his head into the bend.
func pose(clock: float, w: float, gait: float = 0.0, sway: float = 0.0, turning: float = 0.0) -> void:
	if w <= 0.0: return
	var on: Transform3D = frame.on("spine")
	var ground: Transform3D = frame.horse.transform
	var dir: Basis = ground.basis
	var yaw: float = float(TRACK.at(YAW, clock))
	var fwd: Vector3 = dir * Vector3(sin(yaw), 0.0, cos(yaw))
	var left: Vector3 = Vector3.UP.cross(fwd)
	var give: float = sin(gait * 2.0) * sway
	var roll: float = sin(gait) * sway
	rig.begin()
	rig.carry(CARRIAGE, w)
	rig.seat((on if clock > 1.3 else ground) * (TRACK.at(HIPS, clock) as Vector3) + fwd * 0.012 * give, w)
	rig.square(left, w)
	var lean: Vector3 = TRACK.at(LEAN, clock)
	lean += Vector3(0.035 * give, 0.0, 0.030 * roll - 0.10 * turning * sway)
	rig.upright(dir * (Vector3.UP + lean), w)
	var heed: float = smoothstep(0.0, 1.0, attend) * smoothstep(2.9, 3.3, clock) * w
	if heed > 0.0:
		var to: Vector3 = attend_at - frame.horse.transform * SEAT
		var off: float = wrapf(atan2(to.x, to.z) - atan2(fwd.x, fwd.z), -PI, PI)
		rig.turn("Spine", Vector3.UP, clampf(off * 0.5, -TWIST, TWIST) * heed)
	var planted_l: bool = clock <= 0.42
	var planted_r: bool = clock <= 1.36
	var knee_l: Vector3 = (fwd + left * 0.45 + Vector3.UP * 0.35)
	var knee_r: Vector3 = (fwd - left * 0.45 + Vector3.UP * 0.25) if clock > 2.6 or planted_r else (fwd * 0.6 - left + Vector3.UP * 0.2)
	rig.foot("Left", (ground if planted_l else on) * (TRACK.at(FOOT_L, clock) as Vector3), knee_l, dir * (TRACK.at(TOES_L, clock) as Vector3), w)
	rig.foot("Right", (ground if planted_r else on) * (TRACK.at(FOOT_R, clock) as Vector3), knee_r, dir * (TRACK.at(TOES_R, clock) as Vector3), w)
	var reins: float = smoothstep(2.55, 3.05, clock)
	var knuckles_l: Vector3 = dir * Vector3(0.25, 0.75, 0.60).lerp(Vector3(0.80, 0.10, 0.60), reins)
	var palm_l: Vector3 = dir * Vector3(0.0, -0.35, 0.9).lerp(Vector3(0.1, -0.35, 0.9), reins)
	rig.hand("Left", on * ((TRACK.at(HAND_L, clock) as Vector3) + Vector3(0.014 * give, 0.0, 0.0)), left * 0.8 - Vector3.UP - fwd * 0.4,
		knuckles_l, palm_l, w, lerpf(1.0, 1.15, reins))
	var thigh: float = smoothstep(2.85, 3.3, clock)
	var saddle: float = smoothstep(-0.35, 0.25, clock)
	var knuckles_r: Vector3 = dir * Vector3(0.35, -0.2, 0.9).lerp(Vector3(0.1, 0.70, 0.70), saddle).lerp(Vector3(0.75, -0.30, -0.35), thigh)
	var palm_r: Vector3 = dir * Vector3(-0.2, 0.9, 0.3).lerp(Vector3(0.0, -0.5, 0.8), saddle).lerp(Vector3(-0.1, -0.95, -0.2), thigh)
	rig.hand("Right", on * (TRACK.at(HAND_R, clock) as Vector3), -left * 0.8 - Vector3.UP * 0.7 - fwd * 0.5, knuckles_r, palm_r, w,
		lerpf(lerpf(1.1, 1.0, saddle), 0.25, thigh))
	var eyes: Vector3 = TRACK.at(EYES, clock)
	eyes.z -= turning * sway * 2.2
	rig.look((ground * eyes).lerp(attend_at + Vector3.UP * FACE_UP, heed), w, 0.95)


## Reins from both bit rings to his rein hand, or lying over the horn when nobody holds them. `held` blends between the two.
func draw_reins(held: float) -> void:
	if DisplayServer.get_name() == "headless": return
	_reins.clear_surfaces()
	var head: Transform3D = frame.on("head")
	var on: Transform3D = frame.on("spine")
	var end: Vector3 = on * HORN
	if held > 0.0:
		rig.begin()
		var fist: Vector3 = rig.at("LeftHand").lerp(rig.at("LeftHandMiddle1"), 0.9) + rig.palm_normal("Left") * 0.02
		end = end.lerp(fist, held)
	_reins.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _rein_mat)
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var a: Vector3 = head * (BIT[i] as Vector3)
		var mid: Vector3 = on * Vector3(0.42, 1.60, 0.03 + side * 0.13)       # they lie either side of the neck
		var last := Vector3.INF
		for k in 13:
			var u: float = float(k) / 12.0
			var p: Vector3 = a.lerp(mid, u).lerp(mid.lerp(end, u), u) - Vector3.UP * 0.05 * sin(PI * u)
			if last != Vector3.INF:
				var h := Vector3.UP * 0.009
				for v in [last - h, last + h, p + h, last - h, p + h, p - h]:
					_reins.surface_set_normal(Vector3.UP)
					_reins.surface_add_vertex(v)
			last = p
	_reins.surface_end()
