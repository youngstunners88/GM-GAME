class_name Ep2TrayHand
extends Ep2AskHand
## A waiter's arm: the right forearm stays up in front with the hand laid level under a tray, whatever clip plays under it.
## The tray sits still in the hand (install seats it), so it is level because the hand is. With no tray held the arm comes down.

const UPPER := Vector3(0.30, -0.90, 0.30)          # the elbow a little out and forward of the ribs
const FORE := Vector3(0.10, 0.20, 0.97)
const ALONG := 0.085                               # m: from the wrist to under the tray's middle
const PALM := 0.028                                # m: from the wrist's line up to the skin the tray stands on (a rig's own: install's `rise`)

var folk: Ep2TownFolk = null
var piece: String = ""
var _along_local: Vector3 = Vector3.ZERO           # the fingers' line in the hand bone's own frame, square to the palm


## Raise `p_folk`'s arm under the prop `p_piece` they hold and seat it on the palm. Null when the rig has no right arm or holds no such prop.
static func install(p_folk: Ep2TownFolk, p_piece: String, rise: float = PALM) -> Ep2TrayHand:
	var tray: Node3D = p_folk.held_prop(p_piece)
	if tray == null:
		return null
	var sk: Skeleton3D = tray.get_parent().get_parent() as Skeleton3D
	var arm: PackedInt32Array = find_arm(sk)
	if arm.size() != 3:
		return null
	var m := Ep2TrayHand.new()
	m.name = "TrayHand"
	m.folk = p_folk
	m.piece = p_piece
	m.upper_dir = UPPER
	m.fore_dir = FORE
	m.amount = 1.0
	# bind pose: arms out level, palms down
	var rest: Transform3D = sk.get_bone_global_rest(arm[2])
	var inv: Basis = rest.basis.orthonormalized().inverse()
	var palm: Vector3 = (inv * Vector3.DOWN).normalized()
	var along: Vector3 = inv * (rest.origin - sk.get_bone_global_rest(arm[1]).origin)
	m._along_local = (along - palm * along.dot(palm)).normalized()
	sk.add_child(m)
	var size: Vector3 = tray.scale                  # attach_prop's: real metres inside the scaled model
	tray.transform = Transform3D(Basis(palm.cross(m._along_local), palm, m._along_local) * Basis.from_scale(size),
		(m._along_local * ALONG + palm * rise) * size.x)
	return m


func step(delta: float) -> void:
	var up: bool = not folk.dead and folk.held_prop(piece) != null
	amount = move_toward(amount, 1.0 if up else 0.0, delta / (RISE if up else FALL))


func _process_modification() -> void:
	super()
	var sk: Skeleton3D = get_skeleton()
	if sk == null or amount <= 0.001 or _bones.size() != 3:
		return
	# the wrist: palm to the ceiling, fingers ahead
	var inv: Basis = sk.global_basis.orthonormalized().inverse()
	var up: Vector3 = inv * Vector3.UP
	var ahead: Vector3 = inv * folk.global_basis.z.normalized()
	var level: Basis = Basis(up.cross(ahead), up, ahead) * Basis(_palm_local.cross(_along_local), _palm_local, _along_local).transposed()
	var now: Basis = sk.get_bone_global_pose(_bones[2]).basis.orthonormalized()
	_set_global_rot(sk, _bones[2], now.slerp(level.orthonormalized(), smoothstep(0.0, 1.0, amount)))
