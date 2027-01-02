extends SkeletonModifier3D
## A rider on a moving horse: his seat in the saddle, a boot in each stirrup with the legs down the outside of the barrel, the reins in his
## left fist. Laid over the riding clip after the horse has been posed, so he goes where the saddle goes.

const SEAT := Ep2DudeRider.SEAT - Vector3(0.03, 0.095, 0.0)          # lower than Dude: deep in the saddle, knees bent
const LEAN_STAND := 0.05                      # how far forward he leans (tangent) standing ...
const LEAN_RUN := 0.26                        # ... and at a gallop
const RISE_RUN := 0.02                       # metres he stands up out of the saddle at a gallop
const GIVE := 0.85                            # share of the saddle's rise and fall his knees do not take up
const LEG_OUT := 0.075                        # metres between the coat and the middle of his shin
## The Meshy rigs' names for the bones Ep2ContactRig asks for.
const NAMES := {"Spine": "Spine02", "Spine1": "Spine01", "Spine2": "Spine", "Neck": "neck"}

var folk: Ep2TownFolk
var horse: Node3D                             # the actor the horse model hangs in, beside `folk` under one parent
var rig: Ep2ContactRig
var frame: Ep2HorseFrame
var tack: Ep2HorseTack
var run: float = 0.0                          # 0 standing, 1 galloping
var aiming: bool = false
var gaze := Vector3.INF                       # who he looks at, in the space he sits in; INF looks where he rides


## Seats `who` on `mount` (siblings). Null when either has no rig for it: the caller keeps the plain clip.
static func seat_on(who: Ep2TownFolk, mount: Node3D) -> Node:
	var model: Node3D = Ep2HorseTack.model_of(mount)
	if model == null or model.get_parent() != mount:
		return null
	var seat: SkeletonModifier3D = (load("res://src/episode2/actors/ep2_rider_seat.gd") as GDScript).new()
	seat.set("folk", who)
	seat.set("horse", mount)
	seat.set("rig", _rig_of(who))
	seat.set("frame", Ep2HorseFrame.of(model))
	seat.set("tack", Ep2HorseTack.of(mount))
	if seat.get("rig") == null or seat.get("frame") == null:
		seat.free()
		return null
	seat.name = "RiderSeat"
	(seat.get("rig") as Ep2ContactRig).skel.add_child(seat)
	return seat


static func _rig_of(who: Ep2TownFolk) -> Ep2ContactRig:
	var made: Ep2ContactRig = Ep2ContactRig.of(who)
	return made if made != null else Ep2ContactRig.of(who, NAMES)


## Rest space of the horse -> the space he and the horse stand in, moving with its back.
func on_back() -> Transform3D:
	return horse.transform * frame.on("spine")


func standing() -> Transform3D:
	return horse.transform * frame.horse.transform


## The stirrup on that side (-1 left, +1 right) and his knee's way out, clear of the coat.
func boot(side: float) -> Vector3:
	var at: Vector3 = Ep2DudeRider.STIRRUP_L if side < 0.0 else Ep2DudeRider.STIRRUP_R
	var clear: float = absf(frame.coat(side, at.x, 1.05).z) + LEG_OUT
	return Vector3(at.x + 0.06, at.y + 0.045, side * maxf(absf(at.z), clear))


func lay() -> void:
	if folk == null or not is_instance_valid(horse) or folk.dead:
		return
	rig.begin()
	var still: Transform3D = standing()
	var on: Transform3D = on_back()
	var dir: Basis = still.basis.orthonormalized()
	var fwd: Vector3 = dir.x
	var left: Vector3 = -dir.z
	var arm: Quaternion = _facing("RightArm")
	var hips: Vector3 = on * SEAT
	hips.y = lerpf((still * SEAT).y, hips.y, GIVE) + RISE_RUN * run
	rig.seat(hips)
	rig.square(left)
	rig.upright(Vector3.UP + fwd * lerpf(LEAN_STAND, LEAN_RUN * (0.55 if aiming else 1.0), run))
	rig.turn("Spine", Vector3.UP, clampf(wrapf(folk.rotation.y, -PI, PI), -0.5, 0.5))
	if aiming:                                # the gun stays on the line it is held on, however he leans
		rig._turn(rig._b["RightArm"], arm * _facing("RightArm").inverse())
	for side in [-1.0, 1.0]:
		var name_of: String = "Left" if side < 0.0 else "Right"
		var out: Vector3 = left * -side
		rig.foot(name_of, on * boot(side), fwd + out * 0.75 + Vector3.UP * 0.35, fwd + Vector3.UP * 0.13 + out * 0.22)
	rig.hand("Left", on * Ep2DudeRider.REIN_HAND + fwd * 0.10 * run, left * 0.8 - Vector3.UP - fwd * 0.4, fwd + Vector3.UP * 0.1)
	rig.look(gaze if gaze.is_finite() else rig.at("Head") + fwd * 10.0 - Vector3.UP * 0.6, 1.0, 1.1)
	if tack != null:
		tack.hold(horse.transform.affine_inverse() * rig.at("LeftHand"), horse.transform.basis.inverse() * Vector3.UP, 1.0)


func _facing(bone: String) -> Quaternion:
	return (rig._to.basis * rig.skel.get_bone_global_pose(rig._b[bone]).basis).get_rotation_quaternion()


## He is out of the saddle: his body is his own again and the reins lie over the horn.
func leave() -> void:
	active = false
	if tack != null:
		tack.let_go()


func _process_modification() -> void:
	lay()


## The deepest any part of his legs is inside the horse's coat right now (metres, 0 when they are clear): a gate reads it.
func legs_inside() -> float:
	rig.begin()
	var into: Transform3D = on_back().affine_inverse()
	var worst: float = 0.0
	for side in [-1.0, 1.0]:
		var n: String = "Left" if side < 0.0 else "Right"
		for pair in [[n + "UpLeg", n + "Leg"], [n + "Leg", n + "Foot"]]:
			for k in 9:
				var p: Vector3 = into * rig.at(pair[0]).lerp(rig.at(pair[1]), float(k) / 8.0)
				if p.y < Ep2HorseFrame.COAT_Y or p.y > Ep2HorseFrame.COAT_Y + 0.3:
					continue
				worst = maxf(worst, absf(frame.coat(side, p.x, p.y).z) - p.z * side)
	return worst
