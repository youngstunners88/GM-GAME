class_name Ep2GlassHold
extends SkeletonModifier3D
## A townsperson drinking: the glass stands on the table or the bar with their right hand closed round it, comes up level, tips with its rim on
## their lips, and goes back to the same place. The glass is moved in the room and the arm is solved onto it, so it can never slip in the hand.
## The sip's timing comes from the playing clip (Ep2DrinkPose: meta "lift" = the seconds it leaves the wood, reaches the lips, leaves them, is down).

const GLASS_H := 0.088
const SLIM := 0.84                                  # a tumbler a hand closes round
const TILT_SIP := deg_to_rad(14.0)
const TILT_FULL := deg_to_rad(52.0)
const HEAD_BACK := deg_to_rad(12.0)
## Where the glass's middle sits in the hand: along the fingers from the wrist, and how much palm is between the bone and the glass (metres, 1.76 m body).
const ALONG := 0.080
const PALM := 0.026
const LOW := 0.012                                  # the hand's middle under the glass's middle
## The fingers point this far across the body (radians) at rest and at the lips.
const TURN_REST := 0.35
const TURN_LIPS := 0.95
## A fingertip's length beyond its last joint, how far a finger may press into the glass's outline, and how tightly the fingers may close.
const TIP := 0.024
const PRESS := 0.005
const CURL_MOST := 0.80
const CURL_LEAST := 0.40

var folk: Ep2TownFolk = null
var glass: Node3D = null
## The middle of the glass's foot at rest: to their right, above the feet, in front (metres).
var rest_at := Vector3(0.12, 0.80, 0.50)
var radius := 0.04
## The last drawn pose (gates): the rim's edge at the mouth, the mouth, how far the grip is from the glass, 0..1 of the lift.
var rim := Vector3.ZERO
var mouth := Vector3.ZERO
var grip_error := NAN
var lift := 0.0
var _fingers: Dictionary = {}
var _palm := Vector3.ZERO
var _lean := -1.0                                   # < 0 = not measured yet at this place


static func install(p_folk: Ep2TownFolk, p_glass: Node3D, at: Vector3, r: float) -> Ep2GlassHold:
	var sk := p_folk.model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var h := sk.get_node_or_null("GlassHold") as Ep2GlassHold
	if h == null:
		h = Ep2GlassHold.new()
		h.name = "GlassHold"
		h.folk = p_folk
		sk.add_child(h)
	h.glass = p_glass
	h.rest_at = at
	h._lean = -1.0
	h.radius = r
	h.active = true
	p_glass.position = Vector3(-at.x, at.y, at.z)             # their right is -x
	return h


## A whiskey tumbler standing on its own origin, `tall` high.
static func tumbler(path: String, tall: float) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Glass"
	var g: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	var box: AABB = aabb_of(g)
	var s: float = tall / maxf(box.size.y, 0.001)
	g.scale = Vector3(s * SLIM, s, s * SLIM)
	g.position = -Vector3(box.get_center().x * SLIM, box.position.y, box.get_center().z * SLIM) * s
	holder.add_child(g)
	whiskey_look(holder)
	return holder


## How far the glass is on its way up (x, 0..1) and how far through the swallow (y, 0..1) at `t` seconds of a sip whose beats are `b`.
static func sip_at(b: Array, t: float) -> Vector2:
	if b.size() < 4 or t <= b[0] or t >= b[3]:
		return Vector2.ZERO
	if t < b[1]:
		return Vector2(smoothstep(b[0], b[1], t), 0.0)
	if t <= b[2]:
		return Vector2(1.0, (t - b[1]) / maxf(b[2] - b[1], 0.01))
	return Vector2(1.0 - smoothstep(b[2], b[3], t), 1.0)


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or folk == null or not is_instance_valid(glass):
		return
	var player: AnimationPlayer = folk.anim_player()
	var beats: Array = []
	if player != null and player.current_animation != "":
		beats = player.get_animation(player.current_animation).get_meta("lift", [])
	var sip: Vector2 = sip_at(beats, player.current_animation_position if not beats.is_empty() else 0.0)
	lift = sip.x
	var xf: Transform3D = sk.global_transform
	var body: Basis = folk.global_basis.orthonormalized()
	var fwd: Vector3 = body.z
	var up := Vector3.UP
	var right: Vector3 = fwd.cross(up)
	var tall: float = folk.height_m / 1.76 if folk.height_m > 0.0 else 1.0
	# --- they lean to a glass that stands further off than their arm is long
	var ids: Array = ["RightArm", "RightForeArm", "RightHand"].map(func(n: String) -> int: return Ep2DrinkPose._find(sk, n))
	if ids.has(-1):
		return
	var stand: Vector3 = folk.global_position + right * rest_at.x + up * rest_at.y + fwd * rest_at.z
	if _lean < 0.0:
		_lean = _lean_needed(sk, xf, ids, stand + up * GLASS_H * 0.5, right)
	if _lean > 0.0 and lift < 1.0:
		Ep2BullBar.turn_bone(sk, xf, Ep2DrinkPose._find(sk, "Spine"), Basis(right, -_lean * (1.0 - lift)))
	# --- the head goes back a little with the swallow
	var swallow: float = sin(PI * clampf(sip.y, 0.0, 1.0)) if sip.x >= 1.0 else 0.0
	for n in ["neck", "Head"]:
		var b: int = Ep2DrinkPose._find(sk, n)
		if b >= 0 and lift > 0.0:
			Ep2BullBar.turn_bone(sk, xf, b, Basis(right, HEAD_BACK * 0.5 * (0.35 * lift + 0.65 * swallow)))
	mouth = _mouth(sk, xf, fwd)
	# --- the glass: by its foot at rest, by its rim at the lips
	var tilt: float = TILT_SIP * smoothstep(0.7, 1.0, lift) + (TILT_FULL - TILT_SIP) * swallow
	var tip := Basis(right, tilt)
	var glass_up: Vector3 = tip * up
	var at_lips: Vector3 = mouth + tip * fwd * radius - glass_up * GLASS_H
	var foot: Vector3 = stand.lerp(at_lips, lift) + (fwd * 0.05 + up * 0.03) * sin(PI * lift)
	glass.global_transform = Transform3D(tip * body, foot)
	rim = foot + glass_up * GLASS_H - tip * fwd * radius
	# --- the hand round it
	var turn: float = lerpf(TURN_REST, TURN_LIPS, lift)
	var along: Vector3 = tip * (fwd * cos(turn) - right * sin(turn))
	var palm: Vector3 = tip * (-right * cos(turn) - fwd * sin(turn))
	var rest: Basis = (xf.basis.orthonormalized() * sk.get_bone_global_rest(ids[2]).basis.orthonormalized()).orthonormalized()
	# bind pose: arms out to the side, palms down, thumbs forward
	var hand: Basis = Basis(along, palm, along.cross(palm)) * Basis(right, -up, right.cross(-up)).transposed() * rest
	if _palm == Vector3.ZERO:
		_palm = rest.inverse() * -up
	var in_hand: Vector3 = hand.inverse() * (along * ALONG * tall + palm * (PALM * tall + radius))
	var at: Vector3 = foot + glass_up * (GLASS_H * 0.5 - LOW)
	var pole: Vector3 = right * 0.55 - up * 0.8 - fwd * 0.25
	grip_error = Ep2BullHipFire._place_hand(sk, ids, at, hand, in_hand, xf.affine_inverse(), pole, 1.0)
	if _fingers.is_empty():
		_close_fingers(sk, Transform3D(glass.global_basis.orthonormalized(), foot))
	for b in _fingers:
		sk.set_bone_pose_rotation(b, _fingers[b])


## The least forward bend of the spine (radians) that brings the glass at `to` within the arm's reach.
func _lean_needed(sk: Skeleton3D, xf: Transform3D, ids: Array, to: Vector3, right: Vector3) -> float:
	var pivot: Vector3 = xf * sk.get_bone_global_pose(Ep2DrinkPose._find(sk, "Spine")).origin
	var arm: Vector3 = xf * sk.get_bone_global_pose(ids[0]).origin - pivot
	var reach: float = Ep2BullHipFire._reach_m(sk, ids, xf) * 0.96 + ALONG * 0.7      # the hand's own length counts for most of itself
	var a: float = 0.0
	while a < LEAN_MOST and (pivot + arm.rotated(right, -a)).distance_to(to) > reach:
		a += 0.03
	return a

const LEAN_MOST := 0.36


## Each finger closes as far as it can without going into the glass.
func _close_fingers(sk: Skeleton3D, g: Transform3D) -> void:
	var inv: Transform3D = g.affine_inverse() * sk.global_transform
	var tip := Vector3(0.0, TIP / maxf(sk.global_basis.get_scale().y, 0.0001), 0.0)
	for finger in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
		var bones: Array = [1, 2, 3].map(func(j: int) -> int: return sk.find_bone("RightHand%s%d" % [finger, j]))
		if bones.has(-1):
			continue
		var curl: float = CURL_MOST
		while true:
			var pose: Dictionary = Ep2HandCurl.pose(sk, "Right", curl, _palm)
			for b in bones:
				_fingers[b] = pose[b]
				sk.set_bone_pose_rotation(b, pose[b])
			var last: Transform3D = inv * sk.get_bone_global_pose(bones[2])
			var deep: float = 0.0
			for q: Vector3 in [last.origin, last * (tip * 0.5), last * tip]:
				deep = maxf(deep, radius - Vector2(q.x, q.z).length())
			if deep <= PRESS or curl <= CURL_LEAST:
				break
			curl -= 0.05


func _mouth(sk: Skeleton3D, xf: Transform3D, fwd: Vector3) -> Vector3:
	var top: int = Ep2DrinkPose._find(sk, "LipTop")
	var jaw: int = Ep2DrinkPose._find(sk, "LipJaw")
	if top >= 0 and jaw >= 0:
		return xf * ((sk.get_bone_global_pose(top).origin + sk.get_bone_global_pose(jaw).origin) * 0.5)
	return xf * sk.get_bone_global_pose(Ep2DrinkPose._find(sk, "Head")).origin + fwd * 0.12


## The glass is gone and the hand goes back to its clip (they leave).
func release() -> void:
	active = false
	if is_instance_valid(glass):
		glass.queue_free()
	glass = null
	var sk: Skeleton3D = get_skeleton()
	if sk != null:
		for b in _fingers:
			sk.reset_bone_pose(b)


## Clear glass with whiskey in it, for the tumbler model in `holder`.
static func whiskey_look(holder: Node3D) -> void:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.86, 0.93, 1.0, 0.22)
	glass.roughness = 0.05
	glass.metallic_specular = 1.0
	glass.rim_enabled = true
	glass.rim = 0.9
	glass.rim_tint = 0.2
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = glass
	var bx: AABB = aabb_of(holder)
	if bx.size.y <= 0.0:
		return
	var r: float = minf(bx.size.x, bx.size.z) * 0.5
	var cyl := CylinderMesh.new()
	cyl.top_radius = r * 0.84
	cyl.bottom_radius = r * 0.78
	cyl.height = bx.size.y * 0.5
	cyl.radial_segments = 20
	var amber := StandardMaterial3D.new()
	amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amber.albedo_color = Color(0.78, 0.40, 0.09, 0.86)
	amber.roughness = 0.12
	amber.emission_enabled = true
	amber.emission = Color(0.45, 0.20, 0.04)
	amber.emission_energy_multiplier = 0.5
	var liquid := MeshInstance3D.new()
	liquid.name = "Whiskey"
	liquid.mesh = cyl
	liquid.material_override = amber
	liquid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	liquid.position = Vector3(bx.get_center().x, bx.position.y + bx.size.y * 0.09 + cyl.height * 0.5, bx.get_center().z)
	holder.add_child(liquid)


static func aabb_of(n: Node3D) -> AABB:
	var out := AABB()
	var first: bool = true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		var bx: AABB = (n.global_transform.affine_inverse() * m.global_transform) * m.mesh.get_aabb() if n.is_inside_tree() else _local_xf(n, m) * m.mesh.get_aabb()
		out = bx if first else out.merge(bx)
		first = false
	return out


static func _local_xf(root: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var c: Node = n
	while c != null and c != root:
		if c is Node3D:
			t = (c as Node3D).transform * t
		c = c.get_parent()
	return t
