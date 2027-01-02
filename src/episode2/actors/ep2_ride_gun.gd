extends SkeletonModifier3D
## A long gun in the right hand of a man on a saddle or a wagon bench: upright at his thigh while he rides, levelled at `target` when he
## aims, thrown up by the shot. Runs after the seat, so the gun goes where his hand goes.

const TWIST := 1.15                           # how far his trunk turns toward what he aims at (radians)
const ANKLE := 0.09                           # his ankle over the boards he has his boots on
const LEFT_REACH := 1.25                      # aiming across his own chest he gets no further round than this

var rig: Ep2ContactRig
var gun: Node3D                               # origin at the grip, barrel along +z, meta "muzzle"
## On a wagon: his hips, and the boards under his boots. Both hands are on the gun there. ZERO on a horse, where the saddle seats him.
var seat := Vector3.ZERO
var boards: float = 0.0
var reach: float = 0.4                        # boots ahead of his hips
var roofed: bool = false                      # he keeps the barrel low
var target := Vector3.ZERO                    # in the space he sits in
var want: float = 0.0                         # 1 aiming, 0 carrying
var raised: float = 0.0
var kick: float = 0.0


## `own`: a gun of his own to hold instead of the gang's long gun `id` (origin at the grip, barrel along +z, meta "muzzle").
static func give(who: Ep2TownFolk, id: String, names: Dictionary, own: Node3D = null) -> SkeletonModifier3D:
	var of_him: Ep2ContactRig = Ep2ContactRig.of(who)
	if of_him == null:
		of_him = Ep2ContactRig.of(who, names)
	if of_him == null:
		return null
	var arm: SkeletonModifier3D = (load("res://src/episode2/actors/ep2_ride_gun.gd") as GDScript).new()
	arm.name = "RideGun"
	arm.set("rig", of_him)
	arm.set("gun", own if own != null else Ep2HammerLoadout.long_gun_in_hand(id))
	who.get_parent().add_child(arm.get("gun"))
	of_him.skel.add_child(arm)
	return arm


func step(dt: float) -> void:
	raised = move_toward(raised, want, dt * 3.2)
	kick = move_toward(kick, 0.0, dt * 3.5)


## Angle from straight ahead to the target, positive to his left.
func bearing() -> float:
	var to: Vector3 = target - rig.at("Spine2")
	return atan2(to.x, to.z)


func can_aim() -> bool:
	var b: float = bearing()
	return b < LEFT_REACH and b > -2.7


func muzzle() -> Vector3:
	return gun.transform * Vector3(0.0, 0.03, float(gun.get_meta("muzzle", 0.75)))


func _sit() -> void:
	rig.seat(seat)
	rig.square(Vector3.RIGHT)
	rig.upright(Vector3(0.0, 1.0, 0.08))
	for side in [-1.0, 1.0]:
		var name_of: String = "Right" if side < 0.0 else "Left"
		rig.foot(name_of, Vector3(seat.x + side * 0.12, boards + ANKLE, seat.z + reach), Vector3(side * 0.15, 0.8, 0.6), Vector3.BACK)


func _process_modification() -> void:
	if rig == null or not is_instance_valid(gun):
		return
	rig.begin()
	var w: float = smoothstep(0.0, 1.0, raised)
	var bench: bool = seat != Vector3.ZERO
	if bench:
		_sit()
	var rein: Vector3 = rig.at("LeftHand")
	if w > 0.0:
		rig.turn("Spine1", Vector3.UP, clampf(bearing(), -TWIST, TWIST) * w)
	var shoulder: Vector3 = rig.at("RightArm")
	var line: Vector3 = (target - shoulder).normalized()
	var carried: Vector3 = (Vector3(0.10, 0.22, 0.95) if roofed else Vector3(-0.16, 0.95, 0.30)).normalized()
	var along: Vector3 = carried.slerp(line, w).normalized() if carried.dot(line) > -0.98 else line
	var level: Vector3 = Vector3.UP.cross(along).normalized()
	along = along.rotated(level, -0.30 * kick)
	var hold: Vector3 = (rig.at("Hips") + Vector3(-0.27, 0.20, 0.26)).lerp(shoulder + line * 0.36 - Vector3.UP * 0.07, w) - along * 0.06 * kick
	rig.hand("Right", hold, Vector3(-0.7, -0.6, -0.3), along, Vector3.ZERO, 1.0, 1.1)
	var grip: Vector3 = rig.at("RightHand")
	gun.transform = Transform3D(Ep2HammerLoadout.bore_basis(along), grip)
	if bench:
		rig.hand("Left", grip + along * 0.34 + Vector3.UP * 0.02, Vector3(0.5, -0.8, 0.0), along, Vector3.ZERO, 1.0, 1.0)
	elif w > 0.0:
		rig.hand("Left", rein, Vector3(0.7, -0.7, -0.3), Vector3.BACK, Vector3.ZERO, 1.0, 1.0)
	if w > 0.0:
		rig.look(target, w, 1.2)
