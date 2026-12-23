class_name Ep2CertificateShow
extends Node3D
## Lil Blunt's licence to bid, held up in his left hand in front of the camera for the man who asked for it.
## Child of the first-person camera (camera space: -Z ahead). show_for() brings it up from below, holds it, and puts it away.
## The hand is his weapon hand (Ep2LilBluntArms.glove): same mesh, material, size and light as on the rifles. Never a stand-in.

const TEXTURE := "res://src/episode2/extras/auction/certificate/bid_certificate.jpg"
const CARD := Vector2(0.30, 0.2125)                  # metres: the paper's width and height (the picture is 768 x 544)
const HELD := Vector3(-0.03, -0.045, -0.40)          # the card's centre when held up to be read
const STOWED := Vector3(-0.16, -0.42, -0.30)         # below the frame, where it comes from and goes back to
const HELD_TILT := Vector3(-0.10, 0.10, 0.035)       # a little back, a little turned in, a hand's slight cant
const STOWED_TILT := Vector3(-1.25, 0.35, 0.4)
const HAND_SIZE := 0.6 * Ep2Viewmodel.VM_SCALE       # the size his hands are on the long guns
const GRIP := Vector3(-0.146, -0.094, 0.0)           # card space: where the paper runs into his fist (its lower-left corner)
const FOREARM := Vector3(-0.3, -0.25, 0.93)          # his pistol hold, mirrored: the back of the hand and the bracer toward him
const AROUND := Vector3.UP                           # the paper stands in the fist where a pistol grip does (it hides the cut palm)
const SHOULDER := Vector3(-0.30, -0.62, 0.12)        # camera space: his left shoulder, out of the frame
const RAISE := 0.5
const STOW := 0.45

var amount: float = 0.0                              # 0 put away .. 1 held up
var _hold: float = 0.0
var _up: bool = false
var _card: MeshInstance3D = null


func _ready() -> void:
	name = "CertificateShow"
	_build()
	_pose()


func _build() -> void:
	var paper := StandardMaterial3D.new()
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED          # a document read in the hand, never lost to the dusk
	paper.albedo_color = Color(0.93, 0.9, 0.84)
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	if Ep2Extras.has(TEXTURE):
		paper.albedo_texture = load(TEXTURE)
	else:
		paper.albedo_color = Color(0.86, 0.79, 0.62)
	_card = MeshInstance3D.new()
	_card.name = "Certificate"
	var qm := QuadMesh.new()
	qm.size = CARD
	_card.mesh = qm
	_card.material_override = paper
	_card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_card)
	_build_hand()


func _build_hand() -> void:
	if not Ep2Extras.has(Ep2Extras.GUN_HAND):
		return
	var hand: Node3D = Ep2LilBluntArms.glove(true)
	if hand == null:
		return
	hand.scale = Vector3.ONE * HAND_SIZE
	_card.add_child(hand)
	Ep2ArmoryGunView._regrip(hand, GRIP, FOREARM, AROUND, true)
	var held := Transform3D(Basis.from_euler(HELD_TILT), HELD)
	Ep2LilBluntArms.grow_arm(hand, true, (held.affine_inverse() * SHOULDER - GRIP).normalized(), 1.0)
	for vi in hand.find_children("*", "GeometryInstance3D", true, false):
		(vi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(vi as VisualInstance3D).layers = 1 | Ep2Viewmodel.VM_LIGHT_LAYER      # lit by the same key light as his hands on a gun


## Hold the certificate up for `seconds` after it has come up.
func show_for(seconds: float) -> void:
	if _card.get_child_count() == 0:                     # the streamed pack was not in yet when this was built
		_build_hand()
	_up = true
	_hold = maxf(seconds, 0.2)


func put_away() -> void:
	_up = false
	_hold = 0.0


## True from the moment it starts up until it is fully put away.
func is_out() -> bool:
	return _up or amount > 0.001


## True while it is up and readable.
func is_held() -> bool:
	return amount >= 0.98


func step(delta: float) -> void:
	if _up:
		amount = minf(1.0, amount + delta / RAISE)
		if amount >= 1.0:
			_hold -= delta
			if _hold <= 0.0:
				_up = false
	else:
		amount = maxf(0.0, amount - delta / STOW)
	_pose()


func _pose() -> void:
	visible = amount > 0.001
	if _card == null:
		return
	var k: float = amount * amount * (3.0 - 2.0 * amount)
	_card.position = STOWED.lerp(HELD, k)
	var tilt: Vector3 = STOWED_TILT.lerp(HELD_TILT, k)
	_card.rotation = tilt
