class_name Ep2ReinHand
extends Ep2PushArms
## Lil Blunt's left hand on his horse's reins, riding or leading, seen from his own eye; the gun is then his right hand's alone.
## To reload or draw the bow he lays the reins over the horn. The glove is set in the world, on the leather, never on the camera.

## Where he holds them, in the horse's rest space (Ep2HorseFrame): over the withers, a forearm ahead of him and left of the neck.
const GRIP := Vector3(0.56, 2.00, -0.18)
## Leading it: from his eye, along his own left, up and forward.
const LEAD := Vector3(0.25, -0.31, 0.52)
const SIZE := Ep2SaddleSale.HAND_SIZE
const RATE := 2.6                            # of the whole movement a second: down by his side -> the horn -> the grip
const AT_HORN := 0.5
const LATE := 100

var horse: Node3D = null
var tack: Ep2HorseTack = null
var hold: float = 0.0                        # 0 off the reins, AT_HORN on the horn, 1 at the grip
var led: bool = false
var want: bool = false
var _vm: Ep2Viewmodel = null
var _eye: Camera3D = null
var _look: float = 0.0
var _fold: MeshInstance3D = null            # leading, the spare leather is doubled up in his fist and fills it


func build() -> void:
	name = "LilBluntReinHand"
	top_level = true
	process_priority = LATE                  # after the horse's own legs and head have moved
	_glb = Ep2Extras.has(Ep2Extras.GUN_HAND)
	if not _glb: return
	var hand: Node3D = Ep2LilBluntArms.glove(true)
	Ep2LilBluntArms.bare_fist(hand, true)
	hand.scale = Vector3.ONE * SIZE
	add_child(hand)
	_hands.append(hand)
	_fold = MeshInstance3D.new()
	_fold.name = "FoldedLead"
	var fold := CapsuleMesh.new()
	fold.radius = 0.017
	fold.height = 0.15
	_fold.mesh = fold
	_fold.material_override = Ep2HorseTack.leather()
	_fold.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fold)
	visible = false


## One step of the room: `on` is the horse he rides or leads, null when there is none.
func step(delta: float, on: Node3D, leading: bool, vm: Ep2Viewmodel, eye: Camera3D, look_yaw: float) -> void:
	if on != horse or tack != null and not is_instance_valid(tack):
		if is_instance_valid(tack):
			tack.let_go()
		horse = on
		hold = 0.0
		tack = Ep2HorseTack.put_on(on) if on != null else null
	led = leading
	_vm = vm
	_eye = eye
	_look = look_yaw
	if _dim <= 0.0 and vm != null: _dim = vm._scene_dim
	want = horse != null and tack != null and not busy()
	hold = move_toward(hold, 1.0 if want else 0.0, delta * RATE)
	if vm != null and vm.one_handed != (want or hold > 0.0): vm.one_handed = want or hold > 0.0


## His left hand is needed on the gun.
func busy() -> bool:
	if _vm == null or _vm.gun == null or led and _vm.lowered: return false       # the gun is put away while he leads
	var id: String = _vm.armory.equipped if _vm.armory != null else Ep2ArmoryState.WIN
	return not Ep2OneHand.can(id) or _vm.gun.reloading and id != Ep2ArmoryState.PICK


## The reins are in his fist.
func holding() -> bool:
	return tack != null and is_instance_valid(tack) and hold >= (0.02 if led else AT_HORN)


func _process(_delta: float) -> void:
	lay()


## Put the hand and the leather where they are this frame.
func lay() -> void:
	if tack == null or not is_instance_valid(tack) or not is_instance_valid(horse) or not horse.is_inside_tree() or _eye == null or not _eye.is_inside_tree():
		visible = false
		return
	var seen: bool = horse.is_visible_in_tree()
	visible = seen and hold > 0.0 and not _hands.is_empty() and (_vm == null or _vm._shown and _vm.scope_k() < 0.5)
	var model: Node3D = tack.frame.horse
	var world: Transform3D = (model.get_parent() as Node3D).global_transform
	var on: Transform3D = world * tack.frame.on("spine")
	var eye: Vector3 = _eye.global_position
	var fwd: Vector3 = Vector3(sin(_look), 0.0, cos(_look)) if led else (on.basis.x * Vector3(1, 0, 1)).normalized()
	var yaw: float = atan2(fwd.x, fwd.z)
	var left: Vector3 = Vector3.UP.cross(fwd)
	var sh: Vector3 = shoulder(eye, yaw, -1.0)
	var low: Vector3 = sh + fwd * 0.20 + Vector3.DOWN * 0.55 + left * 0.08
	var at: Vector3
	var neck: Vector3 = on * Vector3(Ep2HorseTack.NECK.x, Ep2HorseTack.NECK.y, Ep2HorseTack.NECK_MID)
	if led:
		at = low.lerp(eye + left * LEAD.x + Vector3.UP * LEAD.y + fwd * LEAD.z, smoothstep(0.0, 1.0, hold))
		neck = world * (tack.frame.on("head") * (Ep2HorseTack.BIT[0] as Vector3))
	else:
		var horn: Vector3 = on * Ep2HorseTack.HORN
		at = low.lerp(horn, smoothstep(0.0, AT_HORN, hold)) if hold < AT_HORN else horn.lerp(on * GRIP, smoothstep(AT_HORN, 1.0, hold))
	# the leather comes up out of his fist past the thumb, from the horse's mouth
	var through: Vector3 = ((at - neck).normalized() + Vector3.UP * 0.9).normalized()
	if holding():
		var back: Transform3D = world.affine_inverse()
		tack.hold(back * at, back.basis * through, smoothstep(0.0, 0.6, hold) if led else 1.0)
	else:
		tack.let_go()
	set_meta("grip", at)
	if not visible: return
	_fold.visible = led
	_fold.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, through)), at)
	reach(0, at, through, sh, yaw, eye)
