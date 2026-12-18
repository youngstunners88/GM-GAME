class_name Ep2BullHero
extends Node
## Inferno Bull as the founder's character sheet (2026-10-11, skill ep2-bull-repose-hero "Game GLB"):
## upright, arms relaxed (right fist on his flask pouch, left fist closed round a rifle held VERTICALLY at his side).
##
## The GLB's Idle_02 is now the Tripo bind pose (tools/ep2_forge/bull_hero_fix.py), which already IS that stance. This
## node keeps it while he walks: the Meshy walk clip swings the arms, and the Tripo right fist is sculpted INTO the
## flask pouch, so an arm swing tears the fist/pouch surface ("the melted arm"). Arms stay at rest (Ep2BullRestArm)
## unless he is sitting (quad / crate clips) or an IK reach is running; legs, hips and spine still walk.
## His rifle is a separate rigid prop placed from the LeftHand bone every skeleton update (never skinned: "liquid arm").
## Hidden while seated (both hands on the quad / on his knees).

const RIFLE_MODEL := "res://src/episode2/extras/weapons/inferno_gm_winchester.glb"
## Streamed in ep2_extras.pck (index.pck is at its 190 MiB cap); the old Winchester stands in until it arrives.
const RIFLE_FALLBACK := "res://src/episode2/assets/winchester_1886.glb"
## Rifle GLB: 1.2 m, muzzle +Z, centred (skill ep2-handoff-props). The fist holds it just below the receiver.
const GRIP_ALONG := 0.10
const RIFLE_SCALE_PER_M := 1.42 / 2.5    # a touch over the hideout BULL_RIFLE_SCALE (1.3 @ 2.5 m): the sheet rifle is chunky
## His helmet lamp is LIT on the sheet. Lens centre on the bind pose (skeleton space, rig cm), found from the bright
## lens texels of the atlas (bull_hero_fix.py era measurement: x -0.01, y 2.24-2.35, z 0.39 m).
const LAMP_REST := Vector3(-0.7, 222.0, 37.0)

var bull: Ep2Actor = null
var rifle: Node3D = null
var rest_arm: Ep2BullRestArm = null
var _hand: int = -1
var _scale: float = 1.5
var motion: Ep2MotionLayer = null
var hip: Ep2BullHipFire = null
## The fist's world position on the FINAL drawn pose (after every modifier), refreshed on skeleton_updated. Godot 4.3 restores modified bone
## poses after the pass, so anything measuring contact outside it (the lever's gate, proofs) must read this, not the bones.
var final_grip: Vector3 = Vector3.INF
var final_wrist: Vector3 = Vector3.INF
var aim_target: Vector3 = Vector3.ZERO
var aim_until: float = -1.0
var shot_time: float = -99.0
## Hand-bone-local landmarks in metres of the native 2.4 m model (scaled by height_m / 2.4 / skeleton scale at runtime).
## LEFT_PALM_M is the centre of the painted left fist ON the sculpted rifle's axis (motion fix 2026-11-21, measured from
## the GLB: barrel PCA axis at fist height). The old value (vertex 61101 of the pre-2026-10-16 Tripo body) sat 0.196 m
## off the painted fist, so every grip number measured a point beside his hand. Right: vertex 28464 (old body, unused
## by the painted rifle).
## 2026-11-23 NEW INFERNO (the founder's "Inferno New.glb" on this same skeleton, tools/ep2_blender/rig_inferno_new.py): no rifle is
## sculpted in; his Winchester is the visible prop through his real left palm, measured with tools/ep2_shots/bull_palm_probe.gd.
const LEFT_PALM_M := Vector3(-0.0281, -0.1396, -0.0229)
## Muzzle tip of the sculpted rifle, and the barrel's direction, in the same LeftHand frame (rigid to the fist since
## tools/ep2_forge/bull_rifle_rigid.py). Shots, flashes and the invisible aim prop all come from these.
## The prop's muzzle: the palm + the axis x (GRIP_ALONG + half the 1.2 m prop) x RIFLE_SCALE_PER_M x 2.4 (0.954 m).
const RIFLE_MUZZLE_M := Vector3(0.9249, -0.1544, 0.0190)
const RIFLE_AXIS := Vector3(0.9989, -0.0155, 0.0439)
const RIGHT_PALM_M := Vector3(-0.0049, 0.1093, 0.0185)
var _palm_m := Vector3.ZERO
## True while he should be carrying the rifle (standing, visible); the prop itself shows only once both hands are on it.
var _want_rifle: bool = false


## Dress `b` once: rest-arm lock + the vertical rifle in his left fist. Safe on a fallback (no skeleton) actor.
static func dress(b: Ep2Actor, with_rifle: bool = true) -> Ep2BullHero:
	if b == null or b.skeleton == null:
		return null
	var h := Ep2BullHero.new()
	h.name = "BullHero"
	h.bull = b
	b.add_child(h)
	h._setup(with_rifle)
	return h


## Sheet grade (founder: "muddy"): black fur, dark denim, brown leather, brass. The restored PBR is an orange-tinted
## self-glow over a copper-leaning atlas, so in golden woods light he read as a bronze statue. Cool and darken the
## albedo a touch, take the glow down to a neutral lift and keep the metal low: measured in _measure / the report.
## True when inferno_bull_rigged.glb is the painted Hunyuan3D Bull (own UVs and textures, its own lamp, cigar and
## rifle modelled in; v3 head grafted on the v2 body). The old Bull's grade, lamp prop and rifle prop do not apply:
## the painted albedo is already dark, and the props would sit mid-face or double the rifle in his fist.
const PAINTED_GLB := true
## True when the rifle is sculpted into the model's left fist (the 2026-11 painted Hunyuan Bull). The founder's new Inferno (2026-11-23) has
## empty hands: the Winchester prop is drawn, through his own palm, and every "never draw it twice" rule keys off this, not PAINTED_GLB.
const RIFLE_IN_MESH := false
const GRADE_ALBEDO := Color(1.0, 1.0, 1.0) if PAINTED_GLB else Color(0.60, 0.66, 1.04)
const GRADE_EMISSION := Color(0.85, 0.85, 0.9)
const GRADE_EMISSION_ENERGY := 0.0
const GRADE_METALLIC := 0.35


static func grade(model: Node) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var d := m.get_surface_override_material(i) as StandardMaterial3D
			if d == null:
				continue
			d.albedo_color = GRADE_ALBEDO
			d.emission = GRADE_EMISSION
			d.emission_energy_multiplier = GRADE_EMISSION_ENERGY
			d.metallic = minf(d.metallic, GRADE_METALLIC)
			d.rim_tint = 0.2


func _setup(with_rifle: bool) -> void:
	var sk: Skeleton3D = bull.skeleton
	if bull.model:
		grade(bull.model)
	rest_arm = Ep2BullRestArm.new()
	rest_arm.name = "BullHeroRestArm"
	rest_arm.hold_left = PAINTED_GLB
	sk.add_child(rest_arm)
	motion = Ep2MotionLayer.new()
	motion.actor = bull
	motion.bull_carry = true
	sk.add_child(motion)
	hip = add_hip_fire(bull)
	hip.hold = 1.0 if with_rifle and not RIFLE_IN_MESH else 0.0    # dressed with the rifle: in both hands from the first frame
	bull.pose_stepped.connect(_step)
	sk.skeleton_updated.connect(_sync_rifle)
	_add_lamp(sk)
	_hand = sk.find_bone("LeftHand")
	_palm_m = LEFT_PALM_M * bull.height_m / 2.4
	if not with_rifle or _hand < 0 or not ResourceLoader.exists(RIFLE_FALLBACK):
		return
	_scale = RIFLE_SCALE_PER_M * bull.height_m
	rifle = (load(RIFLE_MODEL if ResourceLoader.exists(RIFLE_MODEL) else RIFLE_FALLBACK) as PackedScene).instantiate() as Node3D
	rifle.name = "BullHeroRifle"
	_solid(rifle)
	# Kept under the LeftHand holder for scene-tree ownership, but placed in WORLD space from the final drawn hand
	# every skeleton update (place_on_rifle), so it sits exactly on the sculpted rifle whatever the arm does.
	var hold: Node3D = bull.holder("LeftHand")
	if hold == null:
		return
	hold.add_child(rifle)
	rifle.top_level = true
	# A sculpted-rifle model keeps this prop as the invisible grip/aim reference (never drawn twice); the new Inferno draws it.
	rifle.visible = not RIFLE_IN_MESH
	hip.rifle_scale = _scale
	_want_rifle = rifle.visible
	place_on_rifle(rifle, bull, _scale)


func _add_lamp(sk: Skeleton3D) -> void:
	if PAINTED_GLB:
		return    # the painted model has its own lamp on the hat; the old rest-pose lamp prop would float on his face
	var head: int = sk.find_bone("Head")
	var hold: Node3D = bull.holder("Head")
	if head < 0 or hold == null:
		return
	var sc: float = maxf(sk.global_transform.basis.get_scale().x, 0.0001)
	var local: Vector3 = (sk.get_bone_global_rest(head).affine_inverse() * LAMP_REST) * sc
	var lens := MeshInstance3D.new()
	lens.name = "BullHelmetLamp"
	var sm := SphereMesh.new()
	sm.radius = 0.042 * bull.height_m / 2.4
	sm.height = sm.radius * 1.2
	lens.mesh = sm
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(1.0, 0.86, 0.5)
	lens.material_override = lm
	lens.position = local
	hold.add_child(lens)
	var glow := OmniLight3D.new()
	glow.name = "BullHelmetLampLight"
	glow.light_color = Color(1.0, 0.82, 0.55)
	glow.light_energy = 0.5
	glow.omni_range = 2.2
	glow.shadow_enabled = false
	glow.position = local * 1.15
	hold.add_child(glow)


func _step(dt: float) -> void:
	if bull == null or rest_arm == null:
		return
	var clip: String = bull.current_clip()
	var seated: bool = clip.contains("Sit") or clip.contains("sit")
	var reaching: bool = bull.reach_weight("Right") > 0.01 or bull.reach_weight("Left") > 0.01
	# The quad ride's seated clip (Chair_Sit_Idle) swings the sculpted arms into a torn, half-invisible elbow (founder 2026-10-11): only the
	# drinking clip is allowed to move the arms; every other pose keeps them at the imported rest pose.
	rest_arm.resting = (not seated or clip.contains("Chair")) and not reaching
	rest_arm.hold_left = PAINTED_GLB and bull.reach_weight("Left") < 0.01
	if rifle:
		# Drawn unless the model carries a sculpted rifle (then it is only the invisible grip/aim reference).
		# B1 2026-12-01: drawn only once both hands are on it - the hands come to it (hold ramps in over 0.2 s) and the rifle shows in them,
		# never a visible rifle with the hands still on their way (measured 0.55 m off the stock for 12 frames before).
		var want: bool = not RIFLE_IN_MESH and not seated and bull.is_visible_in_tree()
		rifle.visible = want and (hip == null or hip.hold >= 0.999)
		# riding with both hands on the bars: the rifle shows in its boot on the quad, and in his hand while he draws and fires
		if seated and hip != null and hip.boot_valid and hip.bars >= 0.999 and not RIFLE_IN_MESH and bull.is_visible_in_tree():
			rifle.visible = true
		_want_rifle = want
	var aiming: bool = bull.motion_time < aim_until and not seated
	motion.aim_weight = move_toward(motion.aim_weight, 1.0 if aiming else 0.0, dt * 4.0)
	motion.recoil = exp(-maxf(0.0, bull.motion_time - shot_time) * 14.0) if bull.motion_time - shot_time < 0.5 else 0.0
	if hip:
		hip.weight = motion.aim_weight
		hip.recoil = motion.recoil
		hip.has_target = aiming
		hip.aim_target = aim_target
		hip.rifle_scale = _scale
		# both hands on the rifle whenever it is drawn (B1, 2026-11-29); seated (quad, crate) the rifle is away and the hands are free
		hip.hold = move_toward(hip.hold, 1.0 if (rifle != null and _want_rifle) else 0.0, dt * 5.0)
		_tick_ride_shot(dt)


## --- shooting from the quad (founder 2026-12-01) --------------------------------------------------------------------------------------
## One shot = right hand off its bar to the rifle's wrist in the boot -> draw (the rifle follows the hand) -> [two-handed: the left hand
## leaves its bar for the fore-end as the rifle arrives] -> a beat on the target -> FIRE (the chamber takes it: take_ride_shot) -> hold
## through the recoil -> [left hand back on its bar first] -> stow -> right hand back on its bar. The quad's chamber eases off while
## `hip.ride_left` > 0 (no hand on the bars).
enum RideShot { IDLE, REACH, DRAW, AIM, HOLD, STOW, BACK, CARRY }
const RIDE_REACH_S := 0.22
const RIDE_DRAW_S := 0.34
const RIDE_AIM_ONE_S := 0.12
const RIDE_AIM_TWO_S := 0.30
const RIDE_HOLD_S := 0.32
const RIDE_STOW_S := 0.34
const RIDE_GRAB_S := 0.22
var ride_state: int = RideShot.IDLE
## World point the ride shot aims at (the chamber keeps it on the bear).
var ride_target: Vector3 = Vector3.ZERO
var _ride_t: float = 0.0
var _ride_ready: bool = false


## Start a shot from the saddle at `target` (world), one- or two-handed. False when he cannot (not riding with both hands on the bars,
## no rifle, or already mid-shot).
func ride_shoot(target: Vector3, two_hands: bool) -> bool:
	if ride_state != RideShot.IDLE or hip == null or rifle == null or not hip.boot_valid or hip.bars < 0.999:
		return false
	ride_target = target
	hip.ride_two = two_hands
	ride_state = RideShot.REACH
	_ride_t = 0.0
	_ride_ready = false
	return true


## He has just sat down with the rifle in both hands (the carry) and his hands set on the bars: he puts it in the boot - left hand to its bar,
## the rifle down into the boot in his right, right hand to its bar. False (nothing to stow) when the rifle was not in his hands.
func ride_stow_from_hands() -> bool:
	if hip == null or rifle == null or not hip.boot_valid or hip.bars < 0.999 or hip.hold < 0.999:
		return false
	hip.ride_carry = true
	hip.ride_two = true
	hip.ride_right = 1.0
	hip.ride_left = 1.0
	hip.ride_draw = 1.0
	ride_state = RideShot.STOW
	_ride_ready = false
	return true


## Before he swings off: the rifle out of the boot into both hands at the carry (ride_in_hands() once it is there).
func ride_unstow() -> bool:
	if ride_state != RideShot.IDLE or hip == null or rifle == null or not hip.boot_valid or hip.bars < 0.999:
		return false
	hip.ride_carry = true
	hip.ride_two = true
	ride_state = RideShot.REACH
	_ride_t = 0.0
	return true


func ride_in_hands() -> bool:
	return ride_state == RideShot.CARRY


## He is off the saddle with the rifle in his hands: the standing two-handed hold takes it at once (no hands-empty gap). Call BEFORE the
## chamber lets go of the bars.
func ride_hand_over() -> void:
	if hip == null:
		return
	if ride_state == RideShot.CARRY:
		hip.hold = 1.0
	ride_state = RideShot.IDLE
	hip.ride_carry = false


func ride_busy() -> bool:
	return ride_state != RideShot.IDLE


## True once, at the frame the rifle is on the target: the chamber fires then (fire_at gives the muzzle and the recoil).
func take_ride_shot() -> bool:
	if not _ride_ready:
		return false
	_ride_ready = false
	return true


func _tick_ride_shot(dt: float) -> void:
	if hip == null:
		return
	if not hip.boot_valid or hip.bars < 0.999:
		ride_state = RideShot.IDLE                                   # off the quad: no shot in progress
		_ride_ready = false
		hip.ride_carry = false
		hip.ride_right = 0.0
		hip.ride_draw = 0.0
		hip.ride_left = 0.0
		return
	hip.aim_target = ride_target
	_ride_t += dt
	match ride_state:
		RideShot.REACH:
			hip.ride_right = move_toward(hip.ride_right, 1.0, dt / RIDE_REACH_S)
			if hip.ride_right >= 1.0:
				ride_state = RideShot.DRAW
		RideShot.DRAW:
			hip.ride_draw = move_toward(hip.ride_draw, 1.0, dt / RIDE_DRAW_S)
			if hip.ride_two:
				hip.ride_left = clampf((hip.ride_draw - 0.4) / 0.6, 0.0, 1.0)     # the left hand comes off as the rifle comes up
			if hip.ride_draw >= 1.0 and (not hip.ride_two or hip.ride_left >= 1.0):
				ride_state = RideShot.CARRY if hip.ride_carry else RideShot.AIM
				_ride_t = 0.0
		RideShot.AIM:
			if _ride_t >= (RIDE_AIM_TWO_S if hip.ride_two else RIDE_AIM_ONE_S):
				_ride_ready = true
				ride_state = RideShot.HOLD
				_ride_t = 0.0
		RideShot.HOLD:
			if _ride_t >= RIDE_HOLD_S:
				_ride_ready = false
				ride_state = RideShot.STOW
		RideShot.STOW:
			if hip.ride_left > 0.0:
				hip.ride_left = move_toward(hip.ride_left, 0.0, dt / RIDE_GRAB_S)    # the left hand back on its bar first
			else:
				hip.ride_draw = move_toward(hip.ride_draw, 0.0, dt / RIDE_STOW_S)
				if hip.ride_draw <= 0.0:
					ride_state = RideShot.BACK
		RideShot.BACK:
			hip.ride_right = move_toward(hip.ride_right, 0.0, dt / RIDE_REACH_S)
			if hip.ride_right <= 0.0:
				ride_state = RideShot.IDLE
				hip.ride_carry = false


func aim_at(target_world: Vector3) -> void:
	aim_target = target_world
	aim_until = bull.motion_time + 0.7


func fire_at(target_world: Vector3) -> Vector3:
	aim_at(target_world)
	shot_time = bull.motion_time
	# At the emission event use the actual barrel frame, with its contact pivot retained.
	_sync_rifle()
	# The REAL barrel (sculpted into his fist), not a prop's guess.
	return muzzle_world(bull)


func _sync_rifle() -> void:
	if _hand >= 0:
		final_grip = grip_world(bull)
		final_wrist = bull.skeleton.global_transform * bull.skeleton.get_bone_global_pose(_hand).origin
	if rifle == null or _hand < 0:
		return
	place_on_rifle(rifle, bull, _scale)


## --- the ONE rifle placement used by the hideout/smelting range, woods and every other Bull scene ---

## Add the hip-fire arm modifier last on `b`'s skeleton (after the rest-arm lock and the motion layer).
static func add_hip_fire(b: Ep2Actor) -> Ep2BullHipFire:
	if b == null or b.skeleton == null:
		return null
	var h := Ep2BullHipFire.new()
	h.name = "BullHipFire"
	h.actor = b
	b.skeleton.add_child(h)
	return h


## The rifle's barrel direction in skeleton space, from the current LeftHand pose.
static func rifle_axis_skeleton(sk: Skeleton3D, hand: int) -> Vector3:
	return (sk.get_bone_global_pose(hand).basis.orthonormalized() * RIFLE_AXIS).normalized()


## The fist on the final drawn pose (see final_grip); falls back to the current bones when the Bull is not dressed.
static func final_grip_world(b: Ep2Actor) -> Vector3:
	var h: Ep2BullHero = b.get_node_or_null("BullHero") as Ep2BullHero if b != null else null
	return h.final_grip if h != null and h.final_grip.is_finite() else grip_world(b)


## Where the LEFT wrist must go for the fist to land on `point` (world), from the fist's offset on the final drawn pose: feed it back every
## frame of a reach and it converges as the hand settles.
static func wrist_for_fist_at(b: Ep2Actor, point: Vector3) -> Vector3:
	var h: Ep2BullHero = b.get_node_or_null("BullHero") as Ep2BullHero if b != null else null
	if h == null or not h.final_grip.is_finite() or not h.final_wrist.is_finite():
		return point
	return point - (h.final_grip - h.final_wrist)


## A LeftHand-local landmark (metres, native 2.4 m) -> world, on the final drawn pose.
static func hand_point_world(b: Ep2Actor, local_m: Vector3) -> Vector3:
	var sk: Skeleton3D = b.skeleton
	var hand: int = sk.find_bone("LeftHand")
	if hand < 0:
		return b.global_position + Vector3.UP * b.height_m * 0.6
	var s: float = maxf(sk.global_transform.basis.get_scale().x, 0.0001)
	var hw: Transform3D = sk.global_transform * sk.get_bone_global_pose(hand)
	return Transform3D(hw.basis.orthonormalized().scaled(Vector3.ONE * s), hw.origin) * (local_m * b.height_m / 2.4 / s)


## World point of the sculpted rifle's muzzle (shots and the flash start here).
static func muzzle_world(b: Ep2Actor) -> Vector3:
	var hold: Ep2BullHipFire = Ep2BullHipFire.of(b)
	if hold != null and hold.rifle_valid:
		return hold.rifle_xf * RIFLE_MUZZLE_LOCAL
	return hand_point_world(b, RIFLE_MUZZLE_M)


## The muzzle in the rifle GLB's own frame (winchester_1886.glb: 1.2 m, muzzle +Z, bore at y ~0.065).
const RIFLE_MUZZLE_LOCAL := Vector3(0.0, 0.065, 0.6)


## World point of the grip in the fist.
static func grip_world(b: Ep2Actor) -> Vector3:
	return hand_point_world(b, LEFT_PALM_M)


## Put a 1.2 m rifle prop (muzzle +Z, centred) exactly on the sculpted rifle: origin GRIP_ALONG past the fist along
## the barrel, scaled by `scale`. On the painted Bull the prop is the invisible aim/grip reference; it can never part
## from the fist because both come from the same hand pose.
static func place_on_rifle(prop: Node3D, b: Ep2Actor, scale: float) -> void:
	# The two-handed hold (Ep2BullHipFire, B1 2026-11-29) owns the rifle's frame whenever it is holding it: the hands are on it.
	var hold: Ep2BullHipFire = Ep2BullHipFire.of(b)
	if hold != null and hold.rifle_valid:
		prop.global_transform = hold.rifle_xf
		return
	var sk: Skeleton3D = b.skeleton
	var hand: int = sk.find_bone("LeftHand")
	if hand < 0:
		return
	var muzzle: Vector3 = (sk.global_transform.basis * rifle_axis_skeleton(sk, hand)).normalized()
	var hb: Basis = (sk.global_transform.basis * sk.get_bone_global_pose(hand).basis).orthonormalized()
	var lift: Vector3 = hb.y - muzzle * hb.y.dot(muzzle)
	if lift.length_squared() < 1e-6:
		lift = Vector3.UP - muzzle * muzzle.y
	lift = lift.normalized()
	var side: Vector3 = lift.cross(muzzle).normalized()
	prop.global_transform = Transform3D(Basis(side, lift, muzzle).scaled(Vector3.ONE * scale),
		grip_world(b) + muzzle * (GRIP_ALONG * scale))


## Double-sided, opaque (skill ep2-solid-models): the rifle GLB is an open Tripo shell.
static func _solid(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var src: Material = m.mesh.surface_get_material(i)
			if src is BaseMaterial3D:
				var d: BaseMaterial3D = (src as BaseMaterial3D).duplicate()
				d.cull_mode = BaseMaterial3D.CULL_DISABLED
				d.emission_energy_multiplier = minf(d.emission_energy_multiplier, 0.1)
				d.metallic = 0.35           # metallic 1.0 everywhere mirrored the warm sky: an orange stick at range
				d.roughness_texture = null  # a glossy ORM (G ~0.3) put a sun-orange sheen on the whole stock
				d.roughness = 0.62
				# The sheet's rifle is dark walnut and blued steel; this GLB's orange stock read as a toy at range.
				# founder's GM Winchester (2026-12-17) keeps its own texture: no tint
				m.set_surface_override_material(i, d)


