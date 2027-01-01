class_name Ep2SaddleSale
extends Node3D
## The saddle that goes with the horse Dude sells. There is one, and it always has one owner: the rack, Dude, Lil Blunt or the horse.
## Dude fetches it while the two of them talk, holds it out, and lets go once Lil Blunt's hand is on it, on the line that closes the deal.
## Lil Blunt carries it on his left side and throws it on the horse he mounts. Every movement is a pure function of its own clock.
signal handed_over

const RACK := "rack"
const DUDE := "dude"
const BLUNT := "blunt"
const HORSE := "horse"

## The middle of the rack on the yard's ground. He stands east of it and faces the barn; the saddle's horn points south (+z).
const RACK_AT := Vector3(-14.85, 0.0, 1225.3)
const RACK_YAW := -PI * 0.5
const DROP := 0.35                            # it sits this much lower on the rack and in his arms than on a horse
const SEAT_AT := Vector3(-0.17, 1.50, 0.05)   # the middle of the saddle, horse rest space
## The saddle's origin in Dude's own space (he faces +z, his left is +x): at arm's length over the rack, in his arms, held out.
const REACH := Vector3(0.22, -DROP, 0.56)
const CARRY := Vector3(0.22, -DROP, 0.39)
const OFFER := Vector3(0.22, -DROP + 0.05, 0.54)
const WALK := 1.2
const GRASP := 0.65                           # his hands close on it at this clock
const LIFTED := 1.55
const OFFER_SECONDS := 0.45
const GIVE_AT := 1.25                         # metres between the two of them
const NEAR := 1.6
const FOLLOW := 4.0                           # metres outside the yard's fence he still brings it
const WAIT_MAX := 15.0                        # the closing line waits this long for the saddle to be there
const TAKE_SECONDS := 0.40                    # Lil Blunt's hand reaches the horn
const SETTLE_SECONDS := 0.55
const FROM_RACK := 1.5                        # Dude gone, he can lift it off the rack himself from here

## The throw: both hands on it, over the horse's back, down, the cinch drawn up, the reins run out to the bit.
const SADDLE_SECONDS := 1.9
const SWING_FROM := 0.25
const LANDS := 1.0
const CINCH_FROM := 1.1
const CINCHED := 1.35
const CINCH_TO := 1.75
const STAND_OFF := 0.92                       # Lil Blunt's feet from the horse's middle line
const GIRTH := Vector3(-0.02, 1.16, 0.0)
## On his left side: the middle of the saddle from his eye, along his own left, up and forward.
const HIP := Vector3(0.44, -0.66, 0.34)
const HAND_SIZE := 0.62

var yard: Ep2StableYard
var owner_now: String = RACK
var lift: float = 0.0                         # Dude's clock: 0 his arms are empty, GRASP his hands are on it, LIFTED it is in his arms
var offer: float = 0.0
var take: float = -1.0                        # Lil Blunt's clock for taking it; -1 before the deal is struck
var throw_t: float = -1.0                     # the throw's clock; -1 when he is not at it
var waited: float = 0.0
var _agreed: bool = false
var _saddle: MeshInstance3D
var _arms: Ep2PushArms
var _from := Transform3D.IDENTITY             # where the saddle was when it changed hands
var _came: Array = []
var _goal := Vector3.INF
var _horse: Node3D
var _side: float = -1.0


static func open(where: Ep2StableYard, props: Array) -> Ep2SaddleSale:
	if not Ep2StableKit.ready(): return null
	var s := Ep2SaddleSale.new()
	s.name = "SaddleSale"
	s.yard = where
	s.process_priority = Ep2ReinHand.LATE
	where.add_child(s)
	s._build_rack(props)
	s._saddle = Ep2StableKit.piece("SaddleLoose")
	s._saddle.name = "SaleSaddle"
	s.add_child(s._saddle)
	s._saddle.transform = on_rack()
	return s


func _build_rack(props: Array) -> void:
	var wood: StandardMaterial3D = yard._wood()
	var rack := Node3D.new()
	rack.name = "SaddleRack"
	add_child(rack)
	rack.position = RACK_AT
	rack.rotation.y = RACK_YAW
	var log := MeshInstance3D.new()
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.235
	barrel.bottom_radius = 0.235
	barrel.height = 0.98
	barrel.radial_segments = 16
	log.mesh = barrel
	log.material_override = wood
	log.rotation.z = PI * 0.5
	log.position.y = 1.235 - DROP
	rack.add_child(log)
	for x in [-0.36, 0.36]:
		for z in [-1.0, 1.0]:
			var leg: MeshInstance3D = yard._part(rack, "RackLeg", Vector3(x, 0.40, z * 0.20), Vector3(0.075, 0.86, 0.075), wood)
			leg.rotation.x = -z * 0.20
		yard._part(rack, "RackTie", Vector3(x, 0.24, 0.0), Vector3(0.05, 0.07, 0.46), wood)
	yard._solid(rack, 0.42, 1.2, props)
	yard.obstacles.append([Vector2(RACK_AT.x, RACK_AT.z - 0.35), Vector2(RACK_AT.x, RACK_AT.z + 0.35), 0.2])


## The saddle's place on the rack, in the yard.
static func on_rack() -> Transform3D:
	var turn := Basis(Vector3.UP, RACK_YAW)
	return Transform3D(turn, RACK_AT - turn * Vector3(SEAT_AT.x, DROP, SEAT_AT.z))


## Where Dude stands to lift it, in the yard.
static func stand() -> Vector3:
	var at: Vector3 = on_rack() * -REACH
	return Vector3(at.x, 0.0, at.z)


# --- the sale --------------------------------------------------------------------------------------------------------------------


## The line that closes the deal is still to come in this talk.
func _wanted() -> bool:
	if yard._horse_deal_done: return owner_now in [RACK, DUDE]
	if not yard._conv_active: return false
	for line in yard._conv_queue:
		if str(line.get("action", "")) == "horse_deal": return true
	return false


func _dude() -> Ep2TownFolk:
	if yard.rider == null or yard.actors.is_empty(): return null
	var who: Ep2TownFolk = yard.actors[0]
	return who if is_instance_valid(who) and not who.dead else null


## The closing line may be spoken: the saddle is between them, or nobody can bring it.
func ready_to_close(delta: float) -> bool:
	if owner_now in [BLUNT, HORSE] or _dude() == null or offer >= 1.0: return true
	waited += delta
	return waited >= WAIT_MAX


## The deal is struck (cash or credit).
func agree() -> void:
	if _agreed: return
	_agreed = true
	waited = 0.0


## The horse is paid for and the saddle is still on its way to him.
func coming() -> bool:
	return yard._horse_deal_done and owner_now in [RACK, DUDE]


func in_his_hands() -> bool:
	return owner_now == BLUNT


func dude_hands_full() -> bool:
	return lift > 0.0


## Dude's part, in place of his routine. False when the sale does not need him.
func tick(delta: float, player: Vector3) -> bool:
	var dude: Ep2TownFolk = _dude()
	var wanted: bool = _wanted()
	if dude == null:
		if yard._horse_deal_done and owner_now in [RACK, DUDE] and player.distance_to(RACK_AT) < FROM_RACK: _pass_to_blunt()
		return false
	if not wanted and lift <= 0.0: return false
	match yard._ride_state:
		"ride":
			yard._begin_dismount()
			return false
		"mount":
			yard._ride_state = "dismount"
			return false
		"dismount":
			return false
		"to_horse":
			yard._ride_state = ""
			yard._ride_next = yard._time + 12.0
			dude.stop()
	if owner_now == BLUNT: _empty_arms(delta, dude, player)
	elif lift > 0.0 and lift < LIFTED or _at_rack(dude, wanted): _lift_or_lay(delta, dude, wanted)
	elif wanted and owner_now == DUDE: _bring(delta, dude, player)
	else: _go(delta, dude, stand(), player)
	return true


## At the rack with something to do there: lift it, or lay back what he carries.
func _at_rack(dude: Ep2TownFolk, wanted: bool) -> bool:
	var here: bool = Vector2(dude.position.x - stand().x, dude.position.z - stand().z).length() < 0.14
	return here and (owner_now == RACK and wanted or owner_now == DUDE and not wanted)


func _go(delta: float, dude: Ep2TownFolk, to: Vector3, player: Vector3) -> void:
	offer = move_toward(offer, 0.0, delta / OFFER_SECONDS)
	if _goal == Vector3.INF or _goal.distance_to(to) > 0.3 or not dude.is_walking():
		_goal = to
		dude.hold_clip("idle")
		var round_him: Vector3 = player if to == stand() else Vector3.INF
		dude.walk_path(yard.hand.plan(dude.position, to, round_him, 0) if yard.hand != null else [to], WALK)
	_came = []
	yard._advance_folk(dude, delta)


func _lift_or_lay(delta: float, dude: Ep2TownFolk, wanted: bool) -> void:
	if _came.is_empty():
		_came = [Vector3(dude.position.x, 0.0, dude.position.z), dude.rotation.y, lift]
		_goal = Vector3.INF
		dude.stop()
		dude.hold_clip("idle")
		dude.play_clip("idle")
	var was: float = lift
	lift = clampf(lift + (delta if wanted else -delta), 0.0, LIFTED)
	if was < GRASP and lift >= GRASP: _pass(DUDE)
	elif was >= GRASP and lift < GRASP: _pass(RACK)
	var k: float = smoothstep(0.0, 0.45, absf(lift - float(_came[2])))
	dude.position = (_came[0] as Vector3).lerp(stand(), k) + Vector3.UP * dude.sole_fix()
	dude.rotation.y = lerp_angle(float(_came[1]), RACK_YAW, k)
	dude.facing = dude.rotation.y
	dude._t += delta
	dude.anim_player().advance(delta)
	if lift <= 0.0: _came = []


## To Lil Blunt, wherever he has got to, and hold it out.
func _bring(delta: float, dude: Ep2TownFolk, player: Vector3) -> void:
	var gap := Vector3(dude.position.x - player.x, 0.0, dude.position.z - player.z)
	if gap.length() <= NEAR and (not dude.is_walking() or gap.length() <= GIVE_AT + 0.05) or not _reachable(player):
		_goal = Vector3.INF
		dude.stop()
		dude.face_point(player)
		yard._advance_folk(dude, delta)
		var turned: bool = absf(wrapf(dude.rotation.y - dude.facing, -PI, PI)) < 0.22
		offer = move_toward(offer, 1.0 if turned and gap.length() <= NEAR else 0.0, delta / OFFER_SECONDS)
		if _agreed and offer >= 1.0:
			take = maxf(take, 0.0) + delta
			if take >= TAKE_SECONDS: _pass_to_blunt()
		return
	take = -1.0
	_go(delta, dude, player + gap.normalized() * GIVE_AT, player)


static func _reachable(player: Vector3) -> bool:
	return Ep2StableYard.PADDOCK.grow(FOLLOW).has_point(Vector2(player.x, player.z))


func _empty_arms(delta: float, dude: Ep2TownFolk, player: Vector3) -> void:
	lift = maxf(0.0, lift - delta * 3.0)
	offer = move_toward(offer, 0.0, delta / OFFER_SECONDS)
	dude.stop()
	dude.face_point(player)
	yard._advance_folk(dude, delta)


func _pass(to: String) -> void:
	_from = _saddle.transform
	owner_now = to
	if is_inside_tree(): yard._sfx3d("horse_tack_1", to_local(_saddle.global_transform * SEAT_AT), -8.0, 18.0)


func _pass_to_blunt() -> void:
	_pass(BLUNT)
	take = TAKE_SECONDS
	_agreed = true
	handed_over.emit()


# --- Dude's hands ---------------------------------------------------------------------------------------------------------------


## Lay his hands on the saddle, and the saddle in his hands, over the clip he is in.
func pose(seen: bool) -> void:
	var dude: Ep2TownFolk = _dude()
	if dude == null or lift <= 0.0:
		if owner_now == RACK: _saddle.transform = on_rack()
		return
	var his := Transform3D(Basis(Vector3.UP, dude.rotation.y), Vector3(dude.position.x, 0.0, dude.position.z))
	var up: float = smoothstep(GRASP, LIFTED, lift)
	var held := Transform3D(his.basis, his * (REACH.lerp(CARRY, up) + Vector3.UP * 0.14 * sin(PI * up)).lerp(OFFER, smoothstep(0.0, 1.0, offer)))
	var w: float = smoothstep(0.0, GRASP, lift)
	var rig: Ep2ContactRig = yard.rider.rig
	if seen:
		rig.begin()
		if up > 0.0: held.origin.y += clampf((rig.at("Spine2").y - dude.position.y - 1.33) * 0.8, -0.04, 0.04)
	if owner_now == RACK: _saddle.transform = on_rack()
	elif owner_now == DUDE: _saddle.transform = held
	if not seen: return
	var on: Transform3D = _saddle.transform if owner_now != BLUNT else held
	var fwd: Vector3 = his.basis.z
	var left: Vector3 = his.basis.x
	rig.upright(Vector3.UP + fwd * lerpf(0.30, -0.07, up) * w, w)
	rig.hand("Left", on * Ep2DudeRider.FORK, left * 0.8 - Vector3.UP - fwd * 0.4, on.basis * Vector3(0.25, 0.75, 0.60), on.basis * Vector3(0.0, -0.35, 0.9), w, 1.0)
	rig.hand("Right", on * Ep2DudeRider.CANTLE, -left * 0.8 - Vector3.UP * 0.7 - fwd * 0.5, on.basis * Vector3(0.1, 0.70, 0.70),
		on.basis * Vector3(0.0, -0.5, 0.8), w, 1.0)
	rig.look(on * SEAT_AT if lift < LIFTED else yard._last_player + Vector3.UP * 1.5, w, 0.8)


# --- Lil Blunt's hands ------------------------------------------------------------------------------------------------------------


## Throw it on `horse`. Returns the seconds it takes: 0 when it is not in his hands.
func throw_on(horse: Node3D) -> float:
	if owner_now != BLUNT:
		_dress(horse)
		return 0.0
	_horse = horse
	_side = signf((horse.global_transform.affine_inverse() * _eye_at()).z - SEAT_AT.z)
	if _side == 0.0: _side = -1.0
	_from = _saddle.transform
	throw_t = 0.0
	return SADDLE_SECONDS


## Where he stands to throw it on, in the horse's parent's space.
func stand_by(horse: Node3D) -> Vector3:
	return horse.transform * Vector3(SEAT_AT.x + 0.06, 0.0, SEAT_AT.z + _side * STAND_OFF)


func throwing() -> bool:
	return throw_t >= 0.0 and throw_t < SADDLE_SECONDS


## The gun is out of the way of both his hands.
func needs_both_hands() -> bool:
	return throwing()


func _dress(horse: Node3D) -> Ep2HorseTack:
	owner_now = HORSE
	_saddle.visible = false
	return Ep2HorseTack.put_on(horse)


## Lil Blunt's clocks. The yard may be quiet while he mounts, so the room that seats him runs this.
func step_his(delta: float) -> void:
	if owner_now == BLUNT and throw_t < 0.0: take = minf(take + delta, TAKE_SECONDS + SETTLE_SECONDS)
	if throw_t < 0.0 or throw_t >= SADDLE_SECONDS + 1.0: return
	throw_t += delta
	if throw_t >= LANDS and owner_now == BLUNT:
		var new: Ep2HorseTack = _dress(_horse)
		if new != null:
			new.cinched(false)
			new.run_out = 0.0
		yard._sfx3d("horse_tack_2", _horse.position + Vector3(0, 1.4, 0), -3.0, 20.0)
	var tack: Ep2HorseTack = Ep2HorseTack.of(_horse)
	if tack == null: return
	if throw_t >= CINCHED and not tack.is_cinched():
		tack.cinched(true)
		yard._sfx3d("horse_tack_4", _horse.position + Vector3(0, 1.1, 0), -5.0, 20.0)
	tack.run_out = smoothstep(CINCH_FROM, CINCH_TO, throw_t)


func _process(_delta: float) -> void:
	lay()


func _eye() -> Camera3D:
	return get_viewport().get_camera_3d() if is_inside_tree() else null


func _eye_at() -> Vector3:
	var cam: Camera3D = _eye()
	return cam.global_position if cam != null else global_position


## The saddle and his hands where they are this frame, from his own eye.
func lay() -> void:
	var cam: Camera3D = _eye()
	var taking: bool = owner_now == DUDE and take >= 0.0
	var after: bool = owner_now == HORSE and throw_t >= 0.0 and throw_t < SADDLE_SECONDS + 1.0
	if cam == null or not (taking or owner_now == BLUNT or after):
		if _arms != null: _arms.visible = false
		return
	var eye: Vector3 = cam.global_position
	var ahead: Vector3 = -cam.global_transform.basis.z * Vector3(1, 0, 1)
	if ahead.length() < 0.05: ahead = cam.global_transform.basis.y * Vector3(1, 0, 1)
	var yaw: float = atan2(ahead.x, ahead.z)
	var body := Basis(Vector3.UP, yaw)
	# the horn points the way he faces; his own left is +x in `body`
	var turn := Basis(Vector3.UP, yaw - PI * 0.5)
	var hip := Transform3D(turn, eye + body * HIP - turn * SEAT_AT)
	var world: Transform3D = global_transform * _from
	var at: Transform3D = global_transform * _saddle.transform
	var near := -1.0
	if owner_now == BLUNT:
		at = hip if throw_t < 0.0 else world
		if throw_t < 0.0:
			at = world.interpolate_with(hip, smoothstep(0.0, 1.0, (take - TAKE_SECONDS) / SETTLE_SECONDS))
		else:
			near = _side
			var k: float = smoothstep(SWING_FROM, LANDS, throw_t)
			at = world.interpolate_with(_back(), k)
			# out from his chest and over the horse's back, never past his face
			at.origin += (Vector3.UP * 0.26 + (_back().origin - world.origin).normalized() * Vector3(1, 0, 1) * 0.34) * sin(PI * k)
		_saddle.transform = global_transform.affine_inverse() * at
	elif after:
		near = _side
		at = _back()
	_lay_hands(eye, yaw, at, near, taking, after)


func _back() -> Transform3D:
	var model: Node3D = Ep2HorseTack.model_of(_horse)
	var f: Ep2HorseFrame = Ep2HorseFrame.of(model)
	return (model.get_parent() as Node3D).global_transform * f.on("spine")


func _lay_hands(eye: Vector3, yaw: float, at: Transform3D, near: float, taking: bool, after: bool) -> void:
	if _arms == null:
		_arms = Ep2PushArms.new()
		_arms.size = HAND_SIZE
		_arms.build()
		_arms.top_level = true
		add_child(_arms)
		for hand in _arms._hands:
			for vi in hand.find_children("*", "GeometryInstance3D", true, false):
				(vi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arms.visible = true
	_arms.transform = Transform3D.IDENTITY
	var horn: Vector3 = at * Ep2HorseTack.HORN
	var low: Array = []
	for side in [-1.0, 1.0]:
		low.append(Ep2PushArms.shoulder(eye, yaw, side) + Basis(Vector3.UP, yaw) * Vector3(0.0, -0.55, 0.22))
	var grips: Array = [horn, low[1]]
	var both: float = 0.0
	if taking: grips[0] = (low[0] as Vector3).lerp(horn, smoothstep(0.0, TAKE_SECONDS, take))
	if near != 0.0 and throw_t >= 0.0:
		both = smoothstep(0.0, SWING_FROM, throw_t)
		# standing on its left side his left hand has the fork, on its right side the cantle
		var fork := Vector3(Ep2DudeRider.FORK.x, Ep2DudeRider.FORK.y, SEAT_AT.z + near * 0.24)
		var cantle := Vector3(Ep2DudeRider.CANTLE.x, Ep2DudeRider.CANTLE.y, SEAT_AT.z + near * 0.25)
		var l: Vector3 = at * (fork if near < 0.0 else cantle)
		var r: Vector3 = at * (cantle if near < 0.0 else fork)
		grips = [horn.lerp(l, both), (low[1] as Vector3).lerp(r, both)]
		if after:
			var tug: float = smoothstep(LANDS, CINCH_FROM + 0.1, throw_t) * (1.0 - smoothstep(CINCH_TO, SADDLE_SECONDS, throw_t))
			var pull: float = smoothstep(CINCHED - 0.1, CINCH_TO - 0.1, throw_t)
			for i in 2:
				var x: float = GIRTH.x + (0.09 if (i == 0) == (near < 0.0) else -0.09)
				var girth: Vector3 = at * Vector3(x, GIRTH.y + 0.12 * pull, SEAT_AT.z + near * (0.33 + 0.05 * pull))
				grips[i] = (grips[i] as Vector3).lerp(girth, tug)
			# up he goes: the left hand stays on the horn, the right leaves the saddle
			var rise: float = smoothstep(SADDLE_SECONDS, SADDLE_SECONDS + 0.35, throw_t)
			grips[0] = (grips[0] as Vector3).lerp(horn, rise)
			grips[1] = (grips[1] as Vector3).lerp(low[1], rise)
			both = 1.0 - rise
	for i in _arms._hands.size():
		_arms._hands[i].visible = i == 0 or both > 0.02
		if not _arms._hands[i].visible: continue
		var side: float = -1.0 if i == 0 else 1.0
		_arms.reach(i, grips[i], Vector3.UP if i == 0 and both < 0.5 else Basis(Vector3.UP, yaw) * Vector3(-side, 0.15, 0.0), Ep2PushArms.shoulder(eye, yaw, side), yaw, eye)


# --- hand-over between rooms --------------------------------------------------------------------------------------------------------


func snapshot() -> Dictionary:
	return {"owner": owner_now, "lift": lift, "offer": offer, "take": take, "agreed": _agreed, "waited": waited,
		"came": _came.duplicate(), "from": _from}


## `data` is empty for a yard saved without a saddle: then the sale itself says whose it is.
func restore(data: Dictionary) -> void:
	owner_now = str(data.get("owner", HORSE if yard._taken > 0 else BLUNT if yard._horse_deal_done else RACK))
	lift = float(data.get("lift", 0.0))
	offer = float(data.get("offer", 0.0))
	take = float(data.get("take", TAKE_SECONDS + SETTLE_SECONDS if owner_now == BLUNT else -1.0))
	waited = float(data.get("waited", 0.0))
	_agreed = bool(data.get("agreed", yard._horse_deal_done))
	_came = (data.get("came", []) as Array).duplicate()
	_from = data.get("from", on_rack())
	_goal = Vector3.INF
	throw_t = -1.0
	_saddle.visible = owner_now != HORSE
	if owner_now == RACK: _saddle.transform = on_rack()


## He rode off on one of the yard's horses: its saddle went with it.
func gone() -> void:
	owner_now = HORSE
	lift = 0.0
	throw_t = -1.0
	_saddle.visible = false
