class_name Ep2ArmoryIntro
extends RefCounted
## RICH AND UTAH INTRODUCE LIL BLUNT TO THE SHARPS 1874 BUFFALO GUN AND THE COLT GATLING GUN (founder 2026-10-20; skill ep2-armory-guns).
##
## One story beat inside the Armory, run by the two shopkeepers' Ep2ArmoryBrains (they are DIRECTED for its length, then released back to their work):
##   1. SHARPS  - Rich walks to the lit case, opens its glass lid, lifts the rifle out into his hands and introduces it (the buffalo hunters' gun, falling block, 30 in octagon
##                barrel, set triggers, tang sight), holds it out for Lil Blunt to look at, then locks it back. It is the long rifle on his counter: the
##                price is the shop's own (Ep2ArmoryState.SHOP "sniper"), paid in Episode 1 crypto, nothing handed over free.
##   2. GATLING - Utah takes him out the door to the yard, where the Colt Gatling stands on its post. It is NOT FOR SALE (never in the shop): Utah lays it
##                on the iron plates and cranks a burst, then steps aside and offers Lil Blunt the crank. The chamber's mounted mode does the rest.
## Dialogue is timed text (no voice key exists on this box; voice later reads design/ep2/armory/RICH_UTAH_LINES.md section 4 verbatim).
## Pure logic: `step(delta, player_world)` is called by the chamber, a fixed seed and fixed timings replay exactly (tests/ep2_armory_guns_test.gd).

signal said(who: String, text: String, seconds: float)
signal objective_changed(text: String)
signal sharps_lifted(in_hand: bool)            # the chamber swaps the case rifle for the one in Rich's hand
signal finished

enum Stage { IDLE, RICH_WALK, SHARPS_SETDOWN, SHARPS_REACH, SHARPS_TALK, SHARPS_BACK, GATLING_WALK, GATLING_WAIT, GATLING_DEMO, GATLING_OFFER, GATLING_FREE, DONE }

const LINE_S := 4.2                              # a line stays up this long
const GESTURE_FADE := 0.6                         # crossfade into a talking gesture while he holds a rifle
## THE HAND-OVER AT THE CASE (founder 2026-11-07: "improve the way Rich takes it out the glass so that it's not tacky"). Stage seconds; Ep2SharpsCase
## animates the lid, the rifle and his arms from the same clock. Out: his hand lifts the lid, takes the grip, raises the rifle clear of the glass and
## brings it to his chest, where the support hand takes the fore-end. Back: the reverse, and he shuts the lid by hand.
## HANDS FREE FIRST (founder 2026-11-15: "let him put down his gold that is in his hand so his hands are free and then let him turn around and reveal the weapon
## as opposed to his body just inverting into position"). SHARPS_SETDOWN: both hands go down to the counter, whatever he holds is set on it (SETDOWN_RELEASE_AT),
## the hands come away empty, and only then does he turn - slowly, about TURN_RATE rad/s - to face the case. The old step snapped his facing to the case on the
## first frame of the reach, so the body whipped round while the arms were already reaching.
const SETDOWN_S := 2.1                           # SHARPS_SETDOWN length
const SETDOWN_RELEASE_AT := 0.75                 # the held thing leaves his hand here (hand on the counter)
const SETDOWN_TURN_AT := 1.15                    # ...hands are free; from here he turns to the case
const TURN_RATE := 2.8                           # the unhurried turn (the folk default of 7 is a spin)
## G2 round 2 (founder 2026-12-09, "the Sharps lesson was never fixed"): his walk to the case ends in the Counter stance over this crossfade.
## At his usual 0.25 s every bone moved more than 4 deg a frame off its own path for 8 frames; Rich's pose-inertia layer (Ep2PoseInertia)
## holds such a bone and lets it go when the fade ends, so his spine built a 27 deg lag and snapped back in one frame - the 4.6 cm shoulder
## step at SHARPS_SETDOWN (measured with tests/ep2_rich_everywhere_test). Over 0.8 s each frame's change stays under the hold, and nothing
## snaps. Only the arrival: the talk and the put-back keep their own fades (0.8 there swung his arm 18 deg a frame at the put-back).
const ARRIVE_BLEND := 0.8
const REACH_S := 3.9                             # SHARPS_REACH length (+0.15 s: the slower carry out, founder 2026-12-10; +0.15 s again 2026-12-11, the low swing)
const IN_HAND_AT := 3.5                          # the rifle is his (on his hand bone) from here
const FACE_CASE_OUT := 2.1                       # he looks at the case until the rifle is clear of it
const BACK_S := 4.75                             # SHARPS_BACK length (3.8 -> 4.75, founder 2026-12-10: the lift-then-turn put-back)
const OUT_OF_HAND_AT := 0.25                     # he lets go of the hand-held rifle here, and lowers it into the case
const FACE_CASE_BACK := 4.2                       # 3.25 + the put-back's extra 0.95 s
## Founder 2026-12-10 (low case): he faces Lil Blunt until his hand has let go (OUT_OF_HAND_AT), then turns square to the case on one even
## S-curve that ends here. Turning from the stage's first frame at the folk's own rate put him square to the case while the rifle was still
## at his chest: he stands 18 cm from the near pane, so its butt went 10 cm into the glass (measured). Lift first, turn after.
const BACK_TURN_TO := 1.6
## The lift's turn from the case to Lil Blunt, scheduled from FACE_CASE_OUT to here on one S-curve (the carry to his chest ends at OUT to_chest, 3.2).
const OUT_TURN_TO := 3.2
## Rich at the lit case. {price} is filled from the shop's own price list.
const SHARPS_LINES: Array = [
	["RICH", "Lil Blunt. Come in off the street. Mind the glass. This is what the river wants."],
	["RICH", "A Sharps, Model 1874. The buffalo hunters called her the Buffalo Gun."],
	["UTAH", "Falling block. One shot, then you earn the next one."],
	["RICH", "Thirty-inch octagon barrel, double set triggers, a tang sight you can read at six hundred yards."],
	["RICH", "Set the back trigger and the front one breaks at a whisper. Take a look. Don't take her home yet."],
	["RICH", "{price} BTC or WBTC and she's yours, cartridges by the box. Coin, never credit."],   # founder 2026-11-22: either coin, said out loud
]
## Utah at the post.
const GATLING_CALL: Array = [["UTAH", "Now the one that is not for sale. Follow me out front."]]
const GATLING_LINES: Array = [
	["UTAH", "Colt Gatling Gun. Six barrels, a drum on top, a crank on the side."],
	["UTAH", "Doctor Gatling's patent, built by Colt. Turn the crank and the barrels turn with it. Watch the plates."],
]
const GATLING_AFTER: Array = [
	["UTAH", "Bolted to the porch. Not for coin, not for gold. Rich will not sell her and I will not let him."],
	["RICH", "She stays on the post, Lil Blunt. When the river comes you will want her near the bank."],
	["UTAH", "Go on. Take the crank. Short bursts. The drum is all there is."],
]
const CLOSING := ["UTAH", "Steady hands. Remember her when the shipment comes down."]
const APPROACH_STUCK_S := 12.0                   # allow a long walk, never an indefinite stop
const FOLLOW_R := 7.0                            # how close he must come to Utah at the post for the demonstration to start
const FOLLOW_WAIT_MAX := 45.0                    # ...or Utah starts anyway
const FREE_MAX := 120.0                          # how long the offer stands before Utah closes it himself

var stage: int = Stage.IDLE
var rich: Ep2ArmoryBrain = null
var utah: Ep2ArmoryBrain = null
var gatling: Ep2GatlingPost = null
var sharps_price: int = 3
var demo_target: Vector3 = Vector3.ZERO          # a world point on the first plate: Utah lays the gun on it
var mounted: bool = false                        # set by the chamber
var player_bursts: int = 0                       # bursts Lil Blunt has fired from the post
var shown_lines: Array = []                      # every [who, text] said, in order (the test reads it)
var voice_seconds: Callable = Callable()         # the chamber supplies actual recorded duration; standalone logic keeps LINE_S
var case_point: Vector3 = Vector3.INF            # the rifle in the case (world): Rich looks at it while he works there (INF = he faces Lil Blunt)
var reach_spot: String = "sniper_case"           # where he stands to reach in (the chamber names "case_reach" beside the case when it has one)

var _t: float = 0.0
var _i: int = 0
var _line_t: float = 0.0
var _lifted: bool = false
var _out_yaw0: float = 0.0                       # his facing as the lift's turn to Lil Blunt began (towards the case)
var _out_turning: bool = false
var _back_yaw0: float = 0.0                      # his facing as the put-back began (towards Lil Blunt)
var _utah_arrived: bool = false
var _utah_route_pos := Vector3.ZERO
var _utah_route_still := 0.0
var _rich_arrived: bool = false
var _burst_done: bool = false
var _free_t: float = 0.0
var _demo_step: int = 0
## Utah's hands on the Gatling (motion fix T5): an Ep2ArmIK per arm on his rig, right -> the crank handle, left -> the frame.
var _gat_ik: Dictionary = {}
var _gat_w: float = 0.0
var _blend_keep: float = -1.0                    # Rich's own clip_blend while ARRIVE_BLEND is on (-1: not on)


## Seconds into the current stage (Ep2SharpsCase reads it to pose the lid, the rifle and his arms).
func stage_time() -> float:
	return _t


func is_busy() -> bool:
	return stage != Stage.IDLE and stage != Stage.DONE


func is_done() -> bool:
	return stage == Stage.DONE


## Lil Blunt may take the crank once Utah has offered it (and for good afterwards).
func mount_allowed() -> bool:
	return stage == Stage.GATLING_OFFER or stage == Stage.GATLING_FREE or stage == Stage.DONE


func begin() -> void:
	if stage != Stage.IDLE:
		return
	stage = Stage.RICH_WALK
	_t = 0.0
	_i = 0
	_rich_arrived = false
	_utah_arrived = false
	rich.directed_arrived.connect(_on_arrived)
	utah.directed_arrived.connect(_on_arrived)
	_blend_keep = rich.folk.clip_blend
	rich.folk.clip_blend = ARRIVE_BLEND
	rich.folk.turn_rate = TURN_RATE                # F4: the unhurried turn for the WHOLE beat (the put-back spun him at the folk's 7/s)
	# G2 round 2 (founder 2026-12-09 "the Sharps lesson was never fixed"): he arrives straight into the Counter stance SHARPS_SETDOWN holds.
	# Arriving in "Idle" and cutting to "Counter" a frame later made two crossfades in two frames; the pose-inertia layer read them as cuts,
	# carried his spine on at the walk's turn (26 deg offset) and let it go in one frame: the 4.6 cm shoulder step at the set-down (measured).
	rich.direct(reach_spot, "Counter", Vector3(0.4, 1.5, -3.1))
	utah.direct("front_mid", "Idle", Vector3(0.4, 1.5, -3.1))
	objective_changed.emit("Rich is calling you over to the lit case.")


## Hand both men back to their work and put everything away (the beat ended, or the room is being left).
func cancel() -> void:
	if stage == Stage.IDLE or stage == Stage.DONE:
		return
	_finish_directing()
	if _lifted:
		_lifted = false
		sharps_lifted.emit(false)
	stage = Stage.DONE
	finished.emit()


## Skip the introduction outright (a visit that has already had it, or a test): put anything away and mark it DONE, so the Gatling is
## free to take even when the introduction never began.
func skip() -> void:
	cancel()
	stage = Stage.DONE


func _on_arrived(who: String, spot: String) -> void:
	if who == "rich":
		_rich_arrived = true
	elif who == "utah" and spot == "gatling_stand":
		_utah_arrived = true


func step(delta: float, player_world: Vector3) -> void:
	_utah_hands_on_gun(delta)
	_look(player_world)
	if stage == Stage.IDLE or stage == Stage.DONE:
		return
	_t += delta
	_line_t = maxf(0.0, _line_t - delta)
	match stage:
		Stage.RICH_WALK:
			if _rich_arrived:
				_restore_blend()                                   # the arrival's fade has begun at ARRIVE_BLEND; the beat's own fades follow
				stage = Stage.SHARPS_SETDOWN                      # hands free first (founder 2026-11-15); the reach follows
				_t = 0.0
				rich.direct_here("Counter", player_world, true)    # he stands at the case; Ep2SharpsCase solves his arms (the Reach clip bent him double over it)
		Stage.SHARPS_SETDOWN:
			# his hands go to the counter facing Lil Blunt; only once they are empty does he turn, slowly, to the case
			if _t >= SETDOWN_TURN_AT:
				rich.folk.face_point(case_point if case_point.is_finite() else player_world)
			else:
				rich.folk.face_point(player_world)
			if _t >= SETDOWN_S:
				stage = Stage.SHARPS_REACH
				_t = 0.0
		Stage.SHARPS_REACH:
			if case_point.is_finite() and _t >= FACE_CASE_OUT and _t < OUT_TURN_TO:
				# founder 2026-12-11 ("upright in front of his face"): the rifle now holds its bearing in the room while he turns under it
				# (Ep2SharpsCase._low_turn), so the turn is scheduled like the put-back's - the folk's own chase swung him 90 deg in 0.4 s
				# and his hands had to race round his body to keep the rifle still (spine 9.6 deg, arm 5.5 cm a frame, ep2_rich_jitter)
				if not _out_turning:
					_out_turning = true
					_out_yaw0 = rich.folk.rotation.y
				var to_player: float = atan2(player_world.x - rich.folk.position.x, player_world.z - rich.folk.position.z)
				var y: float = lerp_angle(_out_yaw0, to_player, smoothstep(FACE_CASE_OUT, OUT_TURN_TO, _t))
				rich.folk.face_yaw(y)
				rich.folk.rotation.y = y
			else:
				_out_turning = false if _t < FACE_CASE_OUT else _out_turning
				rich.folk.face_point(case_point if case_point.is_finite() and _t < FACE_CASE_OUT else player_world)
			if not _lifted and _t >= IN_HAND_AT:
				_lifted = true
				sharps_lifted.emit(true)
			if _t >= REACH_S:
				stage = Stage.SHARPS_TALK
				_t = 0.0
				_i = 0
				_say_next(SHARPS_LINES, "InspectRifle")
		Stage.SHARPS_TALK:
			rich.folk.face_point(player_world)
			utah.folk.face_point(player_world)
			if _line_t <= 0.0:
				if _i >= SHARPS_LINES.size():
					stage = Stage.SHARPS_BACK
					_t = 0.0
					_back_yaw0 = rich.folk.rotation.y
					rich.direct_here("Counter", player_world, true)  # standing, not the floor-level PutDown: the case is waist high
				else:
					# the rifle held up while he describes it, then offered, then back to rest
					# G2 round 2 (founder 2026-12-09, "the Sharps lesson was never fixed"): the price is said at rest in the Counter stance, so the
					# put-back starts from a still body with his hand on the grip. From the "Talk" gesture the put-back's Counter fade turned his
					# body 3.5 deg a frame and was cut off 0.28 s in by the lift take: a 4.3 cm shoulder step and his head turning back (measured).
					_say_next(SHARPS_LINES, "InspectRifle" if _i == 1 or _i == 3 else ("Reach" if _i == 4 else ("Counter" if _i == SHARPS_LINES.size() - 1 else "Talk")))
		Stage.SHARPS_BACK:
			if case_point.is_finite() and _t < BACK_TURN_TO:
				# the scheduled turn (see BACK_TURN_TO): set, not chased, so Ep2SharpsCase plans the rifle on the turn he really makes
				var to_case: float = atan2(case_point.x - rich.folk.position.x, case_point.z - rich.folk.position.z)
				var y: float = lerp_angle(_back_yaw0, to_case, smoothstep(OUT_OF_HAND_AT, BACK_TURN_TO, _t))
				rich.folk.face_yaw(y)
				rich.folk.rotation.y = y
			else:
				rich.folk.face_point(case_point if case_point.is_finite() and _t < FACE_CASE_BACK else player_world)
			if _lifted and _t >= OUT_OF_HAND_AT:
				_lifted = false
				sharps_lifted.emit(false)
			if _t >= BACK_S:
				rich.release()
				_begin_gatling()
		Stage.GATLING_WALK:
			var at: Vector3 = utah.folk.position
			if at.distance_to(_utah_route_pos) >= 0.3:
				_utah_route_pos = at
				_utah_route_still = 0.0
			else:
				_utah_route_still += delta
			if _line_t <= 0.0 and _utah_arrived:
				stage = Stage.GATLING_WAIT
				_t = 0.0
				objective_changed.emit("Join Utah at the Gatling post, out front.")
			elif _line_t <= 0.0 and _utah_route_still > APPROACH_STUCK_S:
				# A blocked or missing route is not an arrival. Leave him free
				# to continue the visit instead of blocking the story clock.
				cancel()
		Stage.GATLING_WAIT:
			utah.folk.face_point(demo_target)
			if player_world.distance_to(utah.folk.position) < FOLLOW_R or _t > FOLLOW_WAIT_MAX:
				stage = Stage.GATLING_DEMO
				_t = 0.0
				_i = 0
				_demo_step = 0
				utah.direct_here("Crank", demo_target, true)
				_say_next(GATLING_LINES, "")
		Stage.GATLING_DEMO:
			_step_demo(delta)
		Stage.GATLING_OFFER:
			if mounted:
				stage = Stage.GATLING_FREE
				_free_t = 0.0
				objective_changed.emit("At the Gatling: click to fire, [E] to step away." if TouchUi.keys_shown() else "At the Gatling: shoot, then step away.")
			elif _line_t <= 0.0 and _i < GATLING_AFTER.size():
				_say_next(GATLING_AFTER, "")
		Stage.GATLING_FREE:
			_free_t += delta
			utah.folk.face_point(demo_target)
			# he fired a burst, or he stepped away after trying it, or the offer stood long enough: Utah closes it
			if (player_bursts > 0 and not mounted and _line_t <= 0.0) or _free_t > FREE_MAX:
				_close()


func _begin_gatling() -> void:
	stage = Stage.GATLING_WALK
	_t = 0.0
	_utah_arrived = false
	_utah_route_pos = utah.folk.position
	_utah_route_still = 0.0
	_i = 0
	_say(GATLING_CALL[0][0], GATLING_CALL[0][1])
	utah.direct("gatling_stand", "Idle", demo_target, true)
	objective_changed.emit("Follow Utah out the door.")


## Utah lays the gun on the first plate, cranks a burst, then the closing lines (the gun and the plates are the chamber's).
func _step_demo(delta: float) -> void:
	utah.folk.face_point(demo_target)
	match _demo_step:
		0:
			if gatling != null:
				gatling.aim_toward(demo_target, delta, 1.5)
			if _line_t <= 0.0:
				if _i < GATLING_LINES.size():
					_say_next(GATLING_LINES, "")                 # he explains the gun while he lays it on the plate
				elif gatling == null or gatling.aim_error(demo_target) < 0.05 or _t > 12.0:
					_demo_step = 1
					_t = 0.0
		1:
			if gatling != null:
				gatling.fire_burst(1.6)
				gatling.aim_toward(demo_target + Vector3(0.0, 0.0, 0.0), delta, 0.8)
			if _t > 2.2:
				_demo_step = 2
				_t = 0.0
				if gatling != null:
					gatling.cease()
				_i = 0
				_say_next(GATLING_AFTER, "Talk")
		2:
			if _line_t <= 0.0:
				if _i < GATLING_AFTER.size():
					_say_next(GATLING_AFTER, "Talk")
				else:
					stage = Stage.GATLING_OFFER
					_t = 0.0
					utah.direct("gatling_look", "Idle", demo_target, true)
					objective_changed.emit("Take the crank [E]." if TouchUi.keys_shown() else "Take the crank.")


func _close() -> void:
	_say(CLOSING[0], CLOSING[1])
	_finish_directing()
	stage = Stage.DONE
	objective_changed.emit("")
	finished.emit()


## F4 (founder 2026-12-06, image2): while he presents the rifle he LOOKS at Lil Blunt (his head turned over his shoulder before), eased
## in and out by Rich's Ep2PoseInertia layer.
const LOOK_EYE := 0.95                           # Lil Blunt's face above his feet (he is small)
func _look(player_world: Vector3) -> void:
	if rich == null or rich.folk == null or rich.folk.model == null:
		return
	var sks: Array = rich.folk.model.find_children("*", "Skeleton3D", true, false)
	var inertia: Ep2PoseInertia = (sks[0] as Skeleton3D).get_node_or_null("PoseInertia") as Ep2PoseInertia if not sks.is_empty() else null
	if inertia == null:
		return
	inertia.look_on = stage == Stage.SHARPS_TALK
	inertia.look_target = player_world + Vector3(0.0, LOOK_EYE, 0.0)


func _restore_blend() -> void:
	if _blend_keep >= 0.0 and rich != null and rich.folk != null:
		rich.folk.clip_blend = _blend_keep
	_blend_keep = -1.0


func _finish_directing() -> void:
	_restore_blend()
	if rich != null:
		rich.folk.turn_rate = -1.0
		if rich.directed_arrived.is_connected(_on_arrived):
			rich.directed_arrived.disconnect(_on_arrived)
		rich.release()
	if utah != null:
		if utah.directed_arrived.is_connected(_on_arrived):
			utah.directed_arrived.disconnect(_on_arrived)
		utah.release()
	if gatling != null:
		gatling.cease()


func _say_next(lines: Array, clip: String) -> void:
	var ln: Array = lines[_i]
	_i += 1
	_say(str(ln[0]), str(ln[1]).replace("{price}", _price_words()))
	var who: Ep2ArmoryBrain = rich if str(ln[0]) == "RICH" else utah
	if clip != "" and who != null and who.directed:
		# a held-rifle gesture changes over a longer crossfade: at his normal 0.25 s the cut into InspectRifle flicked his rifle hand
		# 21 degrees out and back in two frames (B6 2026-11-29, measured with the spatial-fit probe)
		var keep: float = who.folk.clip_blend
		who.folk.clip_blend = maxf(keep, GESTURE_FADE)
		who.folk.hold_clip(clip)
		who.folk.clip_blend = keep


func _say(who: String, text: String) -> void:
	shown_lines.append([who, text])
	_line_t = LINE_S
	if not voice_seconds.is_null():
		# the recorded take decides (founder 2026-11-01: no awkward pause); LINE_S is only the standalone/no-voice default
		var voiced_t: float = float(voice_seconds.call(who, text))
		_line_t = voiced_t if voiced_t > 0.0 else LINE_S
	said.emit(who, text, _line_t - 0.15)


func _price_words() -> String:
	var words: Array = ["No", "One", "Two", "Three", "Four", "Five", "Six"]
	return words[sharps_price] if sharps_price >= 0 and sharps_price < words.size() else str(sharps_price)


## MOTION FIX T5 (2026-11-21): the crank turns under Utah's hand. While he demonstrates, his right hand rides the crank handle's grip (the crank
## is driven by the same angle as the barrels, so hand, crank and barrels can never drift apart) and his left hand braces the frame; his
## "Crank" clip keeps only the body. In over 0.35 s once he is at the gun, out over 0.35 s when he steps back to offer it.
func _utah_hands_on_gun(delta: float) -> void:
	var want: float = 1.0 if stage == Stage.GATLING_DEMO and gatling != null and utah != null and utah.folk != null else 0.0
	_gat_w = move_toward(_gat_w, want, delta / 0.35)
	if _gat_w <= 0.0 and _gat_ik.is_empty():
		return
	if _gat_ik.is_empty():
		_install_gat_ik()
	for side in _gat_ik:
		var ik: Ep2ArmIK = _gat_ik[side]
		ik.influence = _gat_w
		ik.reaching = _gat_w > 0.001
		if gatling == null or utah == null:
			continue
		var at: Vector3 = gatling.crank_handle_position() if side == "Right" else gatling.brace_position()
		# the IK places the WRIST: the palm closes round the grip a hand's length beyond it, so the wrist sits short of it toward him
		var toward: Vector3 = (utah.folk.global_position + Vector3.UP * 1.3) - at
		ik.target_world = at + toward.normalized() * 0.07


func _install_gat_ik() -> void:
	if utah == null or utah.folk == null or utah.folk.model == null:
		return
	var found: Array = utah.folk.model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	var sk: Skeleton3D = found[0]
	for side in ["Right", "Left"]:
		var ik := Ep2ArmIK.new()
		ik.name = "GatlingHand" + side
		ik.side = side
		var names := PackedStringArray()
		for part in [side + "Arm", side + "ForeArm", side + "Hand", "Hips"]:
			var b: int = Ep2SharpsCase.SOLVE._find(sk, part)
			if b < 0:
				ik.free()
				return
			names.append(sk.get_bone_name(b))
		ik.bone_names = names
		ik.influence = 0.0
		sk.add_child(ik)
		_gat_ik[side] = ik


## Hand-to-crank numbers for proofs and tests (palm-side wrist target vs the handle, metres; -1 when not demonstrating).
func crank_hand_error() -> float:
	if not _gat_ik.has("Right") or _gat_w < 0.99:
		return -1.0
	return (_gat_ik["Right"] as Ep2ArmIK).shortfall

