extends Node3D
## THE HEIST (founder brief PROMPT_EPISODE2_AUCTION_GRAND_HAMMER_STEAL_CARRIAGE_2026-11-29): Jack Hammer does not just walk out of the hall.
## With his crew he takes the week's pot off the block - the strongbox of GOLD bars, the Bitcoin chest and a sack of coin - and THAT is why he
## runs. They leave together by the side door, climb onto the surrey waiting by the wall with his driver on the box, and drive off toward the
## rail line, in view long enough to read.
##
## Streamed (extras/auction, loaded by path, no class_name - keeps main-pack bytes down) and ticked from Ep2AuctionHouse.tick, so the room's
## headless gate drives it frame by frame exactly as the game does.
##   - every grab is contact-gated (skill ep2-contact-gated-prop-motion): an arm IK reaches the handle and the prop only moves once that hand
##     is on it, then rides the hand's own frame; a man shot before contact leaves it on the block, one shot after drops it where he falls,
##   - the crew are people (COMMON-SENSE RULE): shootable, they fall, and their walks go round the band and the bidders, not through them,
##   - the getaway is one of the visitor rigs (visitor_common_pair, the open surrey, so the riders read); its wheels are split out of the
##     fused mesh once at build time and turn with the road, and the team walks at the carriage's pace (the game's only horse gait).

const STAGE_H := 1.1
const FLOOR_Y := 0.12
const REACH_Z := 23.74                              # the floor just short of the stage lip (the stage front is z 24)
const RIG_PATH := "res://src/episode2/extras/auction/visitors/visitor_common_pair.glb"
const COIN_SOUND := "res://src/episode2/assets/audio/ep2_runner_gold_pickup_01.wav"
const PEOPLE := "res://src/episode2/extras/people/"
const DUDE := "res://src/episode2/assets/town/dude_stable_owner.glb"

## The week's pot at the lip of the block, stage-left of Renegade between the two left flame jets (x -4.4 and -1.6): a man on the floor
## at the lip reaches it (shoulder to handle ~0.7 m).
## id -> [kind, position on the stage (house-local), yaw, carrier ("jack" or a crew index)]
const POT := {
	"gold_box": ["box", Vector3(-3.0, STAGE_H, 24.3), 0.0, "jack"],
	"btc_chest": ["btc", Vector3(-2.28, STAGE_H, 24.28), 0.1, 1],
	"gold_sack": ["sack", Vector3(-3.76, STAGE_H, 24.24), -0.3, 0],
}
## Handles in the prop's own frame: [right hand, left hand] (a sack is carried by its neck in one hand).
const HANDLES := {
	"box": [Vector3(0.42, 0.21, 0.0), Vector3(-0.42, 0.21, 0.0)],
	"btc": [Vector3(0.32, 0.19, 0.0), Vector3(-0.32, 0.19, 0.0)],
	"sack": [Vector3(0.0, 0.48, 0.0)],
}
## Hammer's crew: they stand in the room as bidders until he moves. [model, mark, job, height]. Their marks are on open floor near the block,
## clear of the aisle's centre, the band pocket and the paddle bidders; the guard holds the floor while the others lift.
const CREW := [
	["townsman_rancher", Vector3(-2.3, FLOOR_Y, 21.3), "gold_sack", 1.8],
	["townsman_youth", Vector3(-1.15, FLOOR_Y, 22.35), "btc_chest", 1.76],
	["townsman_bald_worker", Vector3(-4.05, FLOOR_Y, 22.85), "guard", 1.84],   # not the sack man's rancher body: no twins 2 m apart
]
const DRIVER_MODEL := "townsman_bald_worker"
const CREW_SHADE := Color(0.62, 0.56, 0.52)          # trail dust: darker than the Sunday-best floor around them
const BANDANA := Color(0.55, 0.06, 0.04)             # Hammer's red, the same mark his men wear on the lake trail
const JACK_WAY := [Vector3(-7.9, FLOOR_Y, 20.3), Vector3(-6.5, FLOOR_Y, 20.0), Vector3(-4.6, FLOOR_Y, 20.45), Vector3(-3.6, FLOOR_Y, 22.3)]
const GUARD_FACE := Vector3(0.0, 0.0, 14.0)
## Out: along the stage's front past its left end, through the side door (Ep2AuctionHouse.SIDE_DOOR_Z 26, wall x -11) to the surrey.
const OUT_WAY := [Vector3(-6.95, FLOOR_Y, 23.55), Vector3(-9.8, FLOOR_Y, 25.45), Vector3(-12.6, 0.0, 26.0)]
## The surrey waits by the hall's west wall, team toward the open country; the walk-in side is its right (house +x).
const RIG_AT := Vector3(-17.0, 0.0, 25.4)
const RIG_YAW := 0.0
const BOARD := Vector3(-15.85, 0.0, 25.4)
## Seats in the rig's frame (x right, y up, z toward the team), hips height on the cushions (build_visitor_carriages.py build_mud_wagon:
## zb 0.95, cushion tops zb + 0.85, the driver's box at f 1.12, benches at f 0.05 and -0.75).
## 2026-11-29 upgrade: the hips bone sits 0.14 m over the cushion top (the hip joints ~6 cm above it, as a seated man's are), not 0.06 m - at
## 1.86 the thighs went 12 cm into the leather.
const SEAT_BOX := Vector3(0.0, 1.97, 1.12)
const SEATS := [Vector3(0.28, 1.94, 0.05), Vector3(-0.28, 1.94, 0.05), Vector3(0.28, 1.94, -0.75), Vector3(-0.28, 1.94, -0.75)]
## Wheels of visitor_common_pair (x, hub height = radius, z): front pair R 0.55 at f 1.0, rear pair R 0.72 at f -1.15.
const WHEELS := [[0.8, 0.55, 1.0], [-0.8, 0.55, 1.0], [0.8, 0.72, -1.15], [-0.8, 0.72, -1.15]]
## The road out (house-local): north along the wall, then north-west across open ground toward the rail line, out of the lamp-light.
const ROAD_OUT := [Vector3(-17.0, 0, 25.4), Vector3(-17.4, 0, 33.0), Vector3(-21.5, 0, 43.0), Vector3(-31.0, 0, 55.0), Vector3(-47.0, 0, 70.0),
	Vector3(-70.0, 0, 90.0), Vector3(-98.0, 0, 114.0)]
const TOP_SPEED := 5.6
const HORSE_CLIP_SPEED := 1.9                       # ground m/s that horse_walk shows at speed_scale 1 (lake_trail / auction_road)
const REACH_SECONDS := 0.45
const CLIMB_SECONDS := 0.7                          # a rig with no board clip: the old short arc
## The surrey as built (build_visitor_carriages.py build_mud_wagon, hw 0.66, zb 0.95): the floor boards' top at zb + 0.6 + 0.03, the driver's
## footboard about zb + 0.35, the body sides at x +-0.66.
const FLOOR_BOARDS := 1.58
const DRIVER_FOOT := 1.30                           # the footboard's middle (it is pitched 30 deg: its low front edge is DRIVER_FOOT_LOW)
const DRIVER_FOOT_LOW := 1.21
const RIG_HALF_W := 0.66
## Feet ahead of the hips on each bench (the rear bench's feet stop short of the front bench's base, the front's short of the driver's box).
const FRONT_FEET := 0.62
const REAR_FEET := 0.42
const REAR_BENCH := "RanchRearBench"
## How each load is held: [handle half-width, carried lift above the hips, carried reach ahead of them, seated lap lift, seated hand
## half-width]. The carry clip puts the wrists exactly on the handles, so the load rides BETWEEN the hands, level, long axis across the body
## (U1, 2026-11-29 upgrade). Seated, the load sits on his thighs and his hands rest on top of it (LAP_GRIPS): a 0.78 m box held by its end
## handles would put his hands out over the surrey's side.
const LOAD := {"box": [0.42, 0.17, 0.34, 0.48, 0.25], "btc": [0.32, 0.16, 0.32, 0.49, 0.22], "sack": [0.07, 0.0, 0.0, 0.46, 0.07]}
const LAP_GRIPS := {
	"box": [Vector3(0.25, 0.40, 0.1), Vector3(-0.25, 0.40, 0.1)],
	"btc": [Vector3(0.22, 0.41, 0.0), Vector3(-0.22, 0.41, 0.0)],
	"sack": [Vector3(0.0, 0.48, 0.0)],
}
const LIFT_SECONDS := 0.35                          # off the block into the carry
const SETTLE_SECONDS := 0.25                        # after which the gate holds the hands to the handles
const FALL_SECONDS := 0.55                          # a rider shot off the moving surrey: seat to road
## A dropped piece of the pot can be carried back to the block (U8): Renegade's finder's fee is paid in an existing purse token.
const PIECE_NAMES := {"gold_box": "the GOLD strongbox", "btc_chest": "the Bitcoin chest", "gold_sack": "the sack of gold coin"}
const PICK_RANGE := 1.7
const RETURN_RANGE := 3.4
const FINDERS_FEE := 1                              # ETH rings per piece (GameManager.purse_add; no new yield asset)
const RETURN_LINE := "RENEGADE: Back on the block where it belongs! The house thanks you, friend - a finder's fee for your trouble."
const STEAL_LINE := "JACK HAMMER: Change of plan, auctioneer. The pot rides with me."
const OUTCRY_LINE := "RENEGADE: That's the WEEK'S POT! Hands off the gold - hands off the Bitcoin! Stop them!"
const BOARD_LINE := "JACK HAMMER: Drive!"

class Hand:
	var folk: Ep2TownFolk
	var sk: Skeleton3D
	var ik: Dictionary = {}                         # "Right"/"Left" -> Ep2ArmIK
	var hand: int = -1
	var lhand: int = -1
	var hips: int = -1
	var hand_xf: Transform3D = Transform3D.IDENTITY   # world, last solved frame
	var lhand_xf: Transform3D = Transform3D.IDENTITY
	var hips_xf: Transform3D = Transform3D.IDENTITY
	var posed_at: int = -100                         # Engine process frame of the last solved pose
	var posed_from: Vector3 = Vector3.INF            # where his body stood for that pose

	## A solved hand this frame or the one before, for the body where it stands now (a gate or a capture steps the room many ticks
	## between frames: then the last pose is stale and the geometry stands in).
	func live() -> bool:
		return posed_at >= Engine.get_process_frames() - 2 and folk.global_position.distance_to(posed_from) < 0.03

var house: Node3D
var props: Dictionary = {}                          # id -> Node3D (children of this node)
var crew: Array = []                                # Ep2TownFolk, CREW order
var driver: Ep2TownFolk
var rig: Node3D
var phase: String = ""                              # "", "steal", "out", "ride", "gone"
var gone: bool = false
var quick: bool = false
var _cue_wait: Dictionary = {}                       # F11: crew index -> seconds until he moves on Jack's cue
## Gate-readable record of the beat.
var contacts: Dictionary = {}                       # prop id -> {"t": seconds into the steal, "moved_before": metres, "hand_gap": metres or -1}
var boarded: Array = []                             # who is on the surrey (folk names, in order)
var travelled: float = 0.0
var ride_seconds: float = 0.0
var away: Dictionary = {}                           # prop id -> true when it left on the surrey
var _hands: Dictionary = {}                         # folk -> Hand
var _carry: Dictionary = {}                         # prop id -> folk carrying it
var _held_off: Dictionary = {}                      # prop id -> Transform3D (hand-local) once a solved hand is known
var _reach: Dictionary = {}                         # folk -> [prop id, seconds reaching]
var _home: Dictionary = {}                          # prop id -> Transform3D on the block
var _seat_of: Dictionary = {}                       # folk -> Vector3 seat (rig frame)
var _climb: Dictionary = {}                         # folk -> [from (house-local), seconds]
var _seated: Dictionary = {}                        # folk -> true
var _seat_hips: Dictionary = {}                     # folk -> hips height in the folk's own frame (bench pose), or -1 when it has none
var _clips: Dictionary = {}                         # folk -> {"carry", "bench", "rear", "drive", "board"} -> installed
## Gate-readable: prop id (carried walking) or "<id>@lap" (on a seated man's lap) -> [worst hand-to-handle gap in metres on posed frames
## once the hold settled, posed frames measured].
var carry_gap: Dictionary = {}
var dropped: Dictionary = {}                        # prop id -> true while it lies where its carrier fell
var held_by_player: String = ""                     # the piece Lil Blunt is carrying back to the block
var returned: Array = []                            # pieces he brought back
var falls: Array = []                               # riders shot off the moving surrey (names)
var _lift: Dictionary = {}                          # prop id -> seconds since it left the block / the boards
var _from: Dictionary = {}                          # prop id -> Transform3D (world) it is lifted from
var _stowed: Dictionary = {}                        # prop id -> Transform3D (rig frame) on the floor boards while its man climbs
var _falling: Dictionary = {}                       # folk -> [from, to (house-local), seconds]
var _team_players: Array = []                       # the hitched team's AnimationPlayers (cached once: no find_children per frame)
var _t: float = 0.0
var _speed: float = 0.0
var _seg: int = 0
var _seg_t: float = 0.0
var _wheels: Array = []                             # [MeshInstance3D, radius]
var _horses: Array = []
var _hooves: AudioStreamPlayer3D
var _dust: Array = []
var _said_board: bool = false
var _depart_wait: float = -1.0
var _lifted_t: float = -1.0
var _spot: SpotLight3D


func setup(owner_house: Node3D) -> void:
	for step in setup_steps(owner_house):
		(step as Callable).call()


## J11 (founder 2026-12-14, the pause while Logan speaks): setup in slices - the pot and its light, each of the crew, Jack's hands and the
## rig, the driver, then their clips - so the auction house can build it one slice a frame (it was ~0.4 s in one). Same order as before.
func setup_steps(owner_house: Node3D) -> Array:
	house = owner_house
	name = "Heist"
	var steps: Array = []
	steps.append(func() -> void:
		for id in POT:
			var row: Array = POT[id]
			var p: Node3D = _make_prop(str(row[0]))
			p.name = "Pot_" + str(id)
			p.position = row[1]
			p.rotation.y = float(row[2])
			add_child(p)
			props[id] = p
			_home[id] = p.transform
		_make_pot_sign()
		# a warm key from the rafters on the pot, so the block's prize reads from the floor before and while it goes
		_spot = SpotLight3D.new()
		_spot.name = "PotKey"
		_spot.light_color = Color(1.0, 0.8, 0.52)
		_spot.light_energy = 5.0
		_spot.spot_range = 9.0
		_spot.spot_angle = 17.0
		_spot.spot_attenuation = 0.6
		_spot.shadow_enabled = false
		add_child(_spot)
		_spot.position = Vector3(-2.9, 6.6, 22.4)
		_spot.look_at_from_position(_spot.position, Vector3(-2.95, STAGE_H + 0.2, 24.25), Vector3.UP))
	for i in CREW.size():
		steps.append(func() -> void:
			var row: Array = CREW[i]
			var f: Ep2TownFolk = house.call("_person", str(row[0]), row[1], float(row[3]))
			f.name = "HammerCrew%d" % i
			_dress_crew(f, i)
			house.call("lend", f, DUDE, {"Run": "run_001"})
			f.face_point(Vector3(-0.4, 0, 26.0))
			crew.append(f)
			_rig_hands(f))
	steps.append(func() -> void:
		_rig_hands(house.get("jack"))
		_build_rig())
	steps.append(func() -> void:
		driver = house.call("_person", DRIVER_MODEL, RIG_AT, 1.78)
		driver.name = "HammerDriver"
		_dress_crew(driver, 3)
		_rig_hands(driver))
	steps.append(func() -> void:
		for f in crew + [driver, house.get("jack")]:
			_seat_hips[f] = _install_clips(f)
		reset())
	return steps


## Back to the start of the visit: the pot on the block, the crew at their marks, the driver waiting on the box.
func reset() -> void:
	phase = ""
	gone = false
	quick = false
	_t = 0.0
	_speed = 0.0
	_seg = 0
	_seg_t = 0.0
	travelled = 0.0
	ride_seconds = 0.0
	_said_board = false
	_depart_wait = -1.0
	_lifted_t = -1.0
	_cue_wait.clear()
	contacts.clear()
	boarded.clear()
	away.clear()
	carry_gap.clear()
	dropped.clear()
	held_by_player = ""
	returned.clear()
	falls.clear()
	_lift.clear()
	_from.clear()
	_stowed.clear()
	_falling.clear()
	var jack0: Ep2TownFolk = house.get("jack")
	if jack0 != null:
		jack0.walk_clip = "Walk"
		jack0.hold_clip("Idle")
	_carry.clear()
	_held_off.clear()
	_reach.clear()
	_seat_of.clear()
	_climb.clear()
	_seated.clear()
	for id in props:
		(props[id] as Node3D).transform = _home[id]
		(props[id] as Node3D).visible = true
	for i in crew.size():
		var f: Ep2TownFolk = crew[i]
		_revive(f)
		f.walk_clip = "Walk"
		f.place(CREW[i][1])
		f.face_point(Vector3(-0.4, 0, 26.0))
		f.hold_clip("Idle")
		f.visible = true
	for h in _hands.values():
		for ik in (h as Hand).ik.values():
			(ik as Ep2ArmIK).reaching = false
			(ik as Ep2ArmIK).influence = 0.0
	if rig != null:
		rig.visible = true
		rig.position = RIG_AT
		rig.rotation.y = RIG_YAW
		for w in _wheels:
			(w[0] as Node3D).rotation.x = 0.0
		_set_team(0.0)
		for d in _dust:
			(d as CPUParticles3D).emitting = false
		if _hooves != null:
			_hooves.stop()
	if driver != null:
		_revive(driver)
		driver.visible = true
		_seat(driver, SEAT_BOX)


## Every person the heist adds to the room (the crew and the driver): the house steps them and lets them be shot.
func people() -> Array:
	return crew + [driver]


# --- the steal ------------------------------------------------------------------------------------------------------------------

## Jack moves on the pot. `fast`: a shot in the room - he does not wait for the floor, he goes for it at a run.
func begin(fast: bool = false) -> void:
	if phase != "":
		return
	phase = "steal"
	quick = fast
	_t = 0.0
	var jack: Ep2TownFolk = house.get("jack")
	jack.walk_clip = "Run" if fast else "Walk"
	var reach: Vector3 = _reach_spot("gold_box")
	# F11: a shot before he is in the hall: he comes through the side door at a run, straight on to the pot
	var way_in: Array = house.call("jack_way_in") if house.has_method("jack_way_in") else []
	jack.walk_path(way_in + JACK_WAY + [reach], 4.0 if fast else 2.1)
	# F11: the crew move on HIS move, not on the same frame: each a beat after him (the nod came on the auctioneer's last line)
	_cue_wait.clear()
	for i in crew.size():
		_cue_wait[i] = (0.1 + 0.15 * i) if fast else (0.45 + 0.25 * i)
	house.call("_say", STEAL_LINE, 3.0)


## A crewman's walk to his job once his beat after Jack has passed (F11).
func _crew_go(i: int) -> void:
	var f: Ep2TownFolk = crew[i]
	if f.dead:
		return
	var job: String = CREW[i][2]
	if job == "guard":
		f.walk_to(Vector3(-4.35, FLOOR_Y, 22.65), 1.6)
	else:
		f.walk_clip = "Run" if quick else "Walk"
		f.walk_path([_reach_spot(job)], 3.2 if quick else 1.8)


func _reach_spot(id: String) -> Vector3:
	var p: Vector3 = POT[id][1]
	return Vector3(p.x, FLOOR_Y, REACH_Z)


## Who lifts what (null when nobody is meant to).
func _carrier(id: String) -> Ep2TownFolk:
	var c: Variant = POT[id][3]
	if str(c) == "jack":
		return house.get("jack")
	return crew[int(c)]


func tick(delta: float) -> void:
	_t += delta
	match phase:
		"steal":
			_tick_steal(delta)
		"out":
			_tick_out(delta)
		"ride":
			_tick_ride(delta)
	for id in _lift:
		_lift[id] = float(_lift[id]) + delta
	_tick_hands(delta)
	_tick_seated(delta)
	_tick_falls(delta)
	var down: Array = []
	for id in _carry:
		if (_carry[id] as Ep2TownFolk).dead:
			down.append(id)
	for id in down:
		_drop(id, _carry[id])


func _tick_steal(delta: float) -> void:
	var jack: Ep2TownFolk = house.get("jack")
	for i in _cue_wait.keys():
		_cue_wait[i] = float(_cue_wait[i]) - delta
		if float(_cue_wait[i]) <= 0.0:
			_cue_wait.erase(i)
			_crew_go(int(i))
	for id in POT:
		if contacts.has(id) or _reach.has(_carrier(id)) and str(_reach[_carrier(id)][0]) == id:
			continue
		var f: Ep2TownFolk = _carrier(id)
		if f == null or f.dead or f.is_walking():
			continue
		if Vector2(f.position.x, f.position.z).distance_to(Vector2(_reach_spot(id).x, _reach_spot(id).z)) > 0.3:
			continue
		f.face_point(Vector3((POT[id][1] as Vector3).x, 0, 30.0))
		_reach[f] = [id, 0.0]
	for f in _reach.keys():
		var r: Array = _reach[f]
		var id: String = r[0]
		r[1] = float(r[1]) + delta
		var h: Hand = _hands.get(f)
		var k: float = clampf(float(r[1]) / REACH_SECONDS, 0.0, 1.0)
		_aim_hands(h, id, k)
		# contact: with a posed skeleton the hand itself must be on the handle (within 12 cm); a slow reach gets 0.9 s more before the
		# geometry rules (the arm's span from the shoulder), which is also what a headless gate, stepping without frames, measures
		var touching: bool = false
		if h != null and h.live():
			touching = h.hand_xf.origin.distance_to((props[id] as Node3D).global_transform * (HANDLES[POT[id][0]][0] as Vector3)) < 0.12
		if k >= 1.0 and _reachable(f, id) and (touching or h == null or not h.live() or float(r[1]) > REACH_SECONDS + 0.9):
			_reach.erase(f)
			_grab(id, f)
	# the guard holds the floor: back to the room, a warning, the floor scatters off the stage
	for i in crew.size():
		if CREW[i][2] == "guard" and not (crew[i] as Ep2TownFolk).dead and not crew[i].is_walking() and _t > 0.4 and not _cue_wait.has(i):
			(crew[i] as Ep2TownFolk).face_point(GUARD_FACE)
			if (crew[i] as Ep2TownFolk).current_clip() != "alert":
				(crew[i] as Ep2TownFolk).play_clip("Alert")
	var all_in: bool = contacts.has("gold_box")
	for id in POT:
		var f: Ep2TownFolk = _carrier(id)
		if f != jack and not f.dead and not contacts.has(id):
			all_in = false
	if all_in and _lifted_t < 0.0:
		_lifted_t = _t
	if (all_in and _t - _lifted_t > 1.3) or _t > 10.0 or (jack.dead):  # the lift is held a moment: the room sees it go before they turn
		house.call("_flee")


## Is the handle inside his reach? (the arm's length from the shoulder: a man at the stage lip reaches a box 0.2-0.4 m onto the block)
func _reachable(f: Ep2TownFolk, id: String) -> bool:
	var handle: Vector3 = (props[id] as Node3D).transform * (HANDLES[POT[id][0]][0] as Vector3)
	var shoulder: Vector3 = f.position + Vector3(0, f.height_m * 0.81, 0)
	return shoulder.distance_to(handle) <= f.height_m * 0.47


func _grab(id: String, f: Ep2TownFolk) -> void:
	var p: Node3D = props[id]
	var h: Hand = _hands.get(f)
	var gap: float = -1.0
	if h != null and h.live():
		gap = (house.to_local(h.hand_xf.origin)).distance_to(p.transform * (HANDLES[POT[id][0]][0] as Vector3))
	contacts[id] = {"t": _t, "moved_before": p.transform.origin.distance_to((_home[id] as Transform3D).origin), "hand_gap": gap}
	_carry[id] = f
	_held_off.erase(id)
	_from[id] = p.global_transform
	_lift[id] = 0.0
	if _two_handed(f):
		# the load comes up to his belly and his legs keep their own gait under it (Carry* clips: Ep2RanchPose.install_carry_load)
		f.walk_clip = "CarryRun" if f.walk_clip == "Run" else "CarryWalk"
		f.hold_clip("CarryIdle")
	if id == "gold_box":
		_shout_outcry()
	_play_at(COIN_SOUND, p.position, 2.0)
	var grand: Node = house.get("grand")
	if grand != null:
		# the gold leaf falls over the block as the pot goes - without the flame jets, which would hide the hands on the handles
		var leaf: Variant = grand.get("_shower")
		if leaf is GPUParticles3D or leaf is CPUParticles3D:
			leaf.restart()
			leaf.emitting = true
			grand.set("showers", int(grand.get("showers")) + 1)
		else:
			grand.call("shower")


func _shout_outcry() -> void:
	var ren: Ep2TownFolk = house.get("renegade")
	if ren != null and not ren.dead:
		house.call("_say", OUTCRY_LINE, 3.6)
		ren.face_point((house.get("jack") as Ep2TownFolk).position)
		ren.play_clip("Point")


## A carrier shot down drops what he holds where he falls.
func _drop(id: String, f: Ep2TownFolk) -> void:
	_carry.erase(id)
	_stowed.erase(id)
	_lift.erase(id)
	away.erase(id)
	var p: Node3D = props[id]
	# on the ground where he lands: the hall's boards, or the road beside a surrey he was shot off
	var at: Vector3 = (_falling[f][1] as Vector3) if _falling.has(f) else f.position
	var side: Vector3 = Vector3(0.5, 0, 0) if not _falling.has(f) else ((_falling[f][1] as Vector3) - (_falling[f][0] as Vector3)) * Vector3(1, 0, 1)
	side = side.normalized() * 0.5 if side.length() > 0.01 else Vector3(0.5, 0, 0)
	var ground: Vector3 = at + side
	ground.y = FLOOR_Y if house.call("inside", ground) else 0.0
	p.transform = Transform3D(Basis(Vector3.UP, randf() * TAU), ground)
	p.visible = true
	dropped[id] = true


# --- out of the door and onto the surrey -----------------------------------------------------------------------------------------

## Called from Ep2AuctionHouse._flee: everyone still standing goes for the side door and the surrey together.
func flee() -> void:
	if phase in ["out", "ride", "gone"]:
		return
	phase = "out"
	_t = 0.0
	_reach.clear()
	var jack: Ep2TownFolk = house.get("jack")
	var order: Array = [jack]
	for i in crew.size():
		if CREW[i][2] != "guard":
			order.append(crew[i])
	for i in crew.size():
		if CREW[i][2] == "guard":
			order.append(crew[i])                   # the guard backs out last
	var seats: Array = SEATS.duplicate()
	var n: int = 0
	for f in order:
		var folk: Ep2TownFolk = f
		if folk.dead:
			continue
		folk.walk_clip = "CarryRun" if _two_handed(folk) else "Run"
		var lag := Vector3(0.0, 0.0, -0.55 * n)     # single file through the door, a pace apart
		var path: Array = []
		for w in OUT_WAY:
			path.append(w + (lag if (w as Vector3).x > -12.0 else Vector3.ZERO))
		path.append(BOARD + Vector3(0, 0, 0.45 * float(n % 2) - 0.2))
		folk.walk_path(path, 4.6 - 0.15 * n)
		_seat_of[folk] = SEAT_BOX if (driver.dead and folk == jack) else seats[mini(n, seats.size() - 1)]
		n += 1


func _tick_out(delta: float) -> void:
	for f in _seat_of:
		var folk: Ep2TownFolk = f
		if folk.dead or _seated.has(folk) or _climb.has(folk) or folk.is_walking():
			continue
		if Vector2(folk.position.x, folk.position.z).distance_to(Vector2(BOARD.x, BOARD.z)) < 0.9:
			_climb[folk] = [folk.position, 0.0, atan2(rig.position.x - folk.position.x, rig.position.z - folk.position.z)]
			# his load goes up onto the floor boards first (a man cannot climb with a strongbox in both hands), then he climbs after it
			for id in _carry:
				if _carry[id] == folk:
					_stowed[id] = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.34, FLOOR_BOARDS, (_seat_of[folk] as Vector3).z + 0.3))
					_from[id] = (props[id] as Node3D).global_transform
					_lift[id] = 0.0
			if bool((_clips.get(folk, {}) as Dictionary).get("board", false)):
				folk.clip_blend = 0.15
				folk.play_clip(Ep2RanchPose.BOARD)
				folk.hold_clip(Ep2RanchPose.BOARD)
			elif float(_seat_hips.get(folk, -1.0)) > 0.0:
				folk.hold_clip(Ep2RanchPose.BENCH)
	for f in _climb.keys():
		var c: Array = _climb[f]
		var folk: Ep2TownFolk = f
		c[1] = float(c[1]) + delta
		var boards: bool = bool((_clips.get(folk, {}) as Dictionary).get("board", false))
		var k: float = clampf(float(c[1]) / (Ep2RanchPose.BOARD_LENGTH if boards else CLIMB_SECONDS), 0.0, 1.0)
		var seat_v: Vector3 = _seat_of[f]
		var hips_h: float = float(_seat_hips.get(f, -1.0))
		var to: Vector3 = rig.transform * Vector3(seat_v.x, seat_v.y - (hips_h if hips_h > 0.0 else folk.height_m * 0.53), seat_v.z)
		var from: Vector3 = c[0]
		if boards:
			# a hand on the rail and a foot on the step (the clip's first 45 %), the weight comes up, he swings in and turns to sit
			var across: float = smoothstep(0.25, 0.85, k)
			var rise: float = smoothstep(0.3, 0.8, k)
			folk.position = Vector3(lerpf(from.x, to.x, across), lerpf(from.y, to.y, rise), lerpf(from.z, to.z, across))
			folk.facing = lerp_angle(float(c[2]), rig.rotation.y, smoothstep(0.5, 0.95, k))
			folk.rotation.y = folk.facing
		else:
			var e: float = k * k * (3.0 - 2.0 * k)
			folk.position = from.lerp(to, e) + Vector3(0, sin(k * PI) * 0.35, 0)
		folk.set("_floor_y", folk.position.y)
		if k >= 1.0:
			_climb.erase(f)
			folk.clip_blend = 0.25
			_seat(f, _seat_of[f])
			boarded.append(str((f as Node).name))
	for id in _stowed:
		# the heave up onto the boards: 0.35 s from his arms to the floor by the walk-in side
		var k2: float = clampf(float(_lift.get(id, 1.0)) / LIFT_SECONDS, 0.0, 1.0)
		var on_boards: Transform3D = rig.global_transform * (_stowed[id] as Transform3D)
		(props[id] as Node3D).global_transform = (_from[id] as Transform3D).interpolate_with(on_boards, k2 * k2 * (3.0 - 2.0 * k2)) \
			if _from.has(id) and k2 < 1.0 else on_boards
	var waiting: bool = false
	for f in _seat_of:
		if not (f as Ep2TownFolk).dead and not _seated.has(f):
			waiting = true
	if (not waiting and not _seat_of.is_empty()) or _t > 16.0:
		if _depart_wait < 0.0:
			_depart_wait = 0.7
			if not _said_board:
				_said_board = true
				house.call("_say", BOARD_LINE, 1.6)
				_play_at("res://src/episode2/extras/audio/town/horse_whinny.ogg", rig.position + Vector3(0, 1.5, 3.0), 8.0)
		_depart_wait -= delta
		if _depart_wait <= 0.0:
			phase = "ride"
			_t = 0.0
			for id in _carry:
				away[id] = true
			if _hooves != null and _hooves.stream != null:
				_hooves.play()


func _tick_ride(delta: float) -> void:
	ride_seconds += delta
	_speed = move_toward(_speed, TOP_SPEED, delta * TOP_SPEED / 2.4)
	var step: float = _speed * delta
	travelled += step
	while step > 0.0 and _seg < ROAD_OUT.size() - 1:
		var a: Vector3 = ROAD_OUT[_seg]
		var b: Vector3 = ROAD_OUT[_seg + 1]
		var seg_len: float = a.distance_to(b)
		var left: float = seg_len - _seg_t
		if step < left:
			_seg_t += step
			step = 0.0
		else:
			step -= left
			_seg += 1
			_seg_t = 0.0
	if _seg >= ROAD_OUT.size() - 1:
		phase = "gone"
		gone = true
		rig.visible = false
		for f in _seated:
			(f as Ep2TownFolk).visible = false
		for id in _carry:
			(props[id] as Node3D).visible = false
		if _hooves != null:
			_hooves.stop()
		return
	var a2: Vector3 = ROAD_OUT[_seg]
	var b2: Vector3 = ROAD_OUT[_seg + 1]
	rig.position = a2.lerp(b2, _seg_t / a2.distance_to(b2))
	var want: float = atan2(b2.x - a2.x, b2.z - a2.z)
	rig.rotation.y = lerp_angle(rig.rotation.y, want, clampf(delta * 1.6, 0.0, 1.0))
	for w in _wheels:
		(w[0] as Node3D).rotation.x += _speed * delta / float(w[1])
	_set_team(_speed)
	for d in _dust:
		(d as CPUParticles3D).emitting = _speed > 1.0


## The team's legs keep the carriage's pace (horse_walk scaled, as every ridden horse in Episode 2).
func _set_team(speed: float) -> void:
	for ap in _team_players:
		var player: AnimationPlayer = ap
		var clip: String = "horse_walk" if speed > 0.05 else "horse_stand"
		if player.has_animation(clip) and player.current_animation != clip:
			player.play(clip, 0.3)
		player.speed_scale = clampf(speed / HORSE_CLIP_SPEED, 0.4, 3.4) if speed > 0.05 else 0.85


# --- people -------------------------------------------------------------------------------------------------------------------

## Hammer's mark on a crewman: dust-dark clothes and a red bandana up over the face.
func _dress_crew(f: Ep2TownFolk, i: int) -> void:
	if f.model == null:
		return
	for mi in f.model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for k in (mesh.get_surface_count() if mesh != null else 0):
			var m := (mi as MeshInstance3D).get_active_material(k) as StandardMaterial3D
			if m != null:
				var own := m.duplicate() as StandardMaterial3D
				own.albedo_color = own.albedo_color * CREW_SHADE.lerp(Color(0.7, 0.6, 0.5), 0.15 * float(i % 2))
				(mi as MeshInstance3D).set_surface_override_material(k, own)
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = BANDANA
	cloth.roughness = 0.9
	var sk: Skeleton3D = _skeleton(f)
	var head: int = _find(sk, "Head") if sk != null else -1
	if sk != null and head >= 0:
		var att := BoneAttachment3D.new()
		att.bone_name = sk.get_bone_name(head)
		sk.add_child(att)
		var band := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.105
		cyl.bottom_radius = 0.125
		cyl.height = 0.11
		cyl.radial_segments = 14
		band.mesh = cyl
		band.material_override = cloth
		att.add_child(band)
		# in the head bone's frame, whose units are the skeleton's (a Mixamo armature is often 0.01): undo that scale so the band is
		# metres, then sit it over the nose and mouth just above the head bone's origin (the neck joint)
		var unit: float = maxf(0.0001, sk.global_transform.basis.get_scale().y / maxf(0.0001, f.global_transform.basis.get_scale().y))
		band.scale = Vector3.ONE / unit
		band.position = Vector3(0, 0.075, 0.03) / unit
	else:
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.24, 0.1, 0.05)
		box.mesh = bm
		box.material_override = cloth
		box.position = Vector3(0, f.height_m * 0.9, 0.11)
		f.add_child(box)


func _revive(f: Ep2TownFolk) -> void:
	f.dead = false
	f.set("_fall", 0.0)
	if f.model != null:
		f.model.rotation = Vector3.ZERO
		f.model.position.y = 0.0
	_seated.erase(f)


func _skeleton(f: Ep2TownFolk) -> Skeleton3D:
	if f == null or f.model == null:
		return null
	var sks: Array = f.model.find_children("*", "Skeleton3D", true, false)
	return sks[0] if not sks.is_empty() else null


static func _find(sk: Skeleton3D, n: String) -> int:
	var want: String = n.to_lower()
	for i in sk.get_bone_count():
		var have: String = sk.get_bone_name(i).to_lower()
		if have == want or have.ends_with(":" + want) or have.ends_with("_" + want):
			return i
	return -1


## Two arm IKs (eased in only while reaching or carrying) and the hand's solved frame, read when the skeleton has really posed.
func _rig_hands(f: Ep2TownFolk) -> void:
	var sk: Skeleton3D = _skeleton(f)
	if sk == null:
		return
	var h := Hand.new()
	h.folk = f
	h.sk = sk
	h.hand = _find(sk, "RightHand")
	h.lhand = _find(sk, "LeftHand")
	h.hips = _find(sk, "Hips")
	if h.hand < 0 or h.hips < 0:
		return
	for side in ["Right", "Left"]:
		var a: int = _find(sk, side + "Arm")
		var fa: int = _find(sk, side + "ForeArm")
		var hd: int = _find(sk, side + "Hand")
		if a < 0 or fa < 0 or hd < 0:
			continue
		var ik := Ep2ArmIK.new()
		ik.name = "Heist%sArm" % side
		ik.side = side
		ik.bone_names = PackedStringArray([sk.get_bone_name(a), sk.get_bone_name(fa), sk.get_bone_name(hd), sk.get_bone_name(h.hips)])
		ik.reaching = false
		ik.influence = 0.0
		sk.add_child(ik)
		h.ik[side] = ik
	sk.skeleton_updated.connect(_on_posed.bind(h))
	_hands[f] = h


## The skeleton has posed (clip + IK): the carried prop rides the right hand's frame from here.
func _on_posed(h: Hand) -> void:
	h.hand_xf = h.sk.global_transform * h.sk.get_bone_global_pose(h.hand)
	if h.lhand >= 0:
		h.lhand_xf = h.sk.global_transform * h.sk.get_bone_global_pose(h.lhand)
	h.hips_xf = h.sk.global_transform * h.sk.get_bone_global_pose(h.hips)
	h.posed_at = Engine.get_process_frames()
	h.posed_from = h.folk.global_position
	for id in _carry:
		if _carry[id] != h.folk or _stowed.has(id):
			continue
		var p: Node3D = props[id]
		var want: Transform3D = _held_xf(id, h)
		var k: float = clampf(float(_lift.get(id, 9.0)) / LIFT_SECONDS, 0.0, 1.0)
		p.global_transform = (_from[id] as Transform3D).interpolate_with(want, k * k * (3.0 - 2.0 * k)) if k < 1.0 and _from.has(id) else want
		if float(_lift.get(id, 9.0)) > LIFT_SECONDS + SETTLE_SECONDS and not _climb.has(h.folk):
			var key: String = id + ("@lap" if _seated.has(h.folk) else "")
			var g: Array = carry_gap.get(key, [0.0, 0])
			carry_gap[key] = [maxf(float(g[0]), _hand_gap(id, h)), int(g[1]) + 1]


## Where a carried piece sits in his hands this frame: a box or chest BETWEEN the two wrists, level, long axis across him and its face
## (the Bitcoin seal) forward; the sack hanging upright from the right hand by its neck.
func _held_xf(id: String, h: Hand) -> Transform3D:
	var hs: Array = _grips(h.folk, id)
	var yaw := Basis(Vector3.UP, h.folk.global_rotation.y)
	if hs.size() > 1 and h.lhand >= 0:
		var r: Vector3 = h.hand_xf.origin
		var l: Vector3 = h.lhand_xf.origin
		# across the body from wrist to wrist; it rolls with his hands a little (as a held box does) but never pitches or yaws off them
		var across: Vector3 = l - r
		var x: Vector3 = across.normalized() if across.length() > 0.05 else yaw.x
		var y: Vector3 = (Vector3.UP - x * Vector3.UP.dot(x)).normalized()
		var b := Basis(x, y, x.cross(y))
		return Transform3D(b, (r + l) * 0.5 - b * (((hs[0] as Vector3) + (hs[1] as Vector3)) * 0.5))
	return Transform3D(yaw, h.hand_xf.origin - yaw * (hs[0] as Vector3))


## The handle on his `side` (a two-handled piece is gripped right hand to the handle on his right, whichever way it was set down).
func _handle_for(h: Hand, id: String, side: String) -> Vector3:
	var p: Node3D = props[id]
	var hs: Array = _grips(h.folk, id)
	if hs.size() == 1:
		return p.global_transform * (hs[0] as Vector3)
	var a: Vector3 = p.global_transform * (hs[0] as Vector3)
	var b: Vector3 = p.global_transform * (hs[1] as Vector3)
	var right: Vector3 = -h.folk.global_transform.basis.x
	var a_right: bool = (a - b).dot(right) > 0.0
	if side == "Right":
		return a if a_right else b
	return b if a_right else a


## Metres between each gripping wrist and its handle on this posed frame (the worse hand).
func _hand_gap(id: String, h: Hand) -> float:
	var g: float = h.hand_xf.origin.distance_to(_handle_for(h, id, "Right"))
	if (HANDLES[POT[id][0]] as Array).size() > 1 and h.lhand >= 0:
		g = maxf(g, h.lhand_xf.origin.distance_to(_handle_for(h, id, "Left")))
	return g


## Where his hands go on a piece: its handles while he carries it, its top while it sits on his lap.
func _grips(f: Node, id: String) -> Array:
	return LAP_GRIPS[POT[id][0]] if _seated.has(f) else HANDLES[POT[id][0]]


func _two_handed(f: Ep2TownFolk) -> bool:
	if not bool((_clips.get(f, {}) as Dictionary).get("carry", false)):
		return false
	for id in _carry:
		if _carry[id] == f and (HANDLES[POT[id][0]] as Array).size() > 1:
			return true
	return false


## Hands on the handles while reaching (k 0..1 eases the arm in); hands keep it in front of the body once it is carried.
func _aim_hands(h: Hand, id: String, k: float) -> void:
	if h == null:
		return
	var hs: Array = HANDLES[POT[id][0]]
	for side in h.ik:
		var ik: Ep2ArmIK = h.ik[side]
		if side == "Left" and hs.size() < 2:
			ik.reaching = false
			continue
		ik.reaching = true
		ik.influence = k
		ik.target_world = _handle_for(h, id, side)


func _tick_hands(delta: float) -> void:
	for f in _hands:
		var h: Hand = _hands[f]
		if _reach.has(f):
			continue
		var carried: String = ""
		for id in _carry:
			if _carry[id] == f:
				carried = id
		var lifting: bool = carried != "" and not _stowed.has(carried) and float(_lift.get(carried, 9.0)) < LIFT_SECONDS + 0.1 \
			and not _seated.has(f)
		# the IK only holds the hands on the handles while the piece comes off the block; from then on the carry clip (or the bench's
		# lap pose) holds the wrists where the handles are and the piece rides between them
		var hs: Array = HANDLES[POT[carried][0]] if carried != "" else []
		for side in h.ik:
			var ik: Ep2ArmIK = h.ik[side]
			var use: bool = lifting and not (f as Ep2TownFolk).dead and (side == "Right" or hs.size() > 1)
			ik.influence = move_toward(ik.influence, 1.0 if use else 0.0, delta * (6.0 if use else 4.0))
			ik.reaching = use or ik.influence > 0.0
			if use:
				ik.target_world = _handle_for(h, carried, side)
		if carried == "" or (f as Ep2TownFolk).dead or h.live() or _stowed.has(carried):
			continue
		# no solved frame to ride (a headless gate steps without frames): the piece sits where the clip would put it
		var p: Node3D = props[carried]
		var body: Transform3D = (f as Node3D).global_transform
		var yaw := Basis(Vector3.UP, (f as Node3D).global_rotation.y)
		var load: Array = LOAD[POT[carried][0]]
		var hips_h: float = float(_seat_hips.get(f, -1.0))
		var hips: Vector3 = body.origin + Vector3.UP * (hips_h if hips_h > 0.0 else (f as Ep2TownFolk).height_m * 0.53)
		var grips: Array = _grips(f, carried)
		var handle_mid: Vector3 = ((grips[0] as Vector3) + (grips[mini(1, grips.size() - 1)] as Vector3)) * 0.5
		var lift: float = float(load[3]) if _seated.has(f) else float(load[1])
		var hold: Vector3 = hips + Vector3.UP * lift + yaw.z * (float(load[2]) if hs.size() > 1 else 0.0)
		if hs.size() == 1 and not _seated.has(f):
			hold = hips - yaw.x * 0.3 - Vector3.UP * 0.05
		p.global_transform = Transform3D(yaw, hold - yaw * handle_mid)


# --- the pot back on the block (U8) ------------------------------------------------------------------------------------------

## The dropped piece within reach of Lil Blunt's feet at `p` (house-local), or "".
func loot_near(p: Vector3) -> String:
	if held_by_player != "":
		return ""
	for id in dropped:
		var at: Vector3 = (props[id] as Node3D).position
		if Vector2(at.x - p.x, at.z - p.z).length() <= PICK_RANGE and absf(at.y - p.y) < 0.8:
			return id
	return ""


## He picks the piece up: it is in his arms (off the floor) until he hands it back.
func pick_loot(id: String) -> bool:
	if not dropped.has(id) or held_by_player != "":
		return false
	dropped.erase(id)
	held_by_player = id
	(props[id] as Node3D).visible = false
	_play_at(COIN_SOUND, (props[id] as Node3D).position, 3.0)
	return true


## True when he holds a piece and stands at the block's lip in front of a living Renegade.
func can_return(p: Vector3) -> bool:
	var ren: Ep2TownFolk = house.get("renegade")
	if held_by_player == "" or ren == null or ren.dead or not ren.visible:
		return false
	return Vector2(ren.position.x - p.x, ren.position.z - p.z).length() <= RETURN_RANGE


## The piece goes back on the block where it stood, Renegade thanks him and pays a finder's fee.
func return_loot() -> bool:
	if held_by_player == "":
		return false
	var id: String = held_by_player
	held_by_player = ""
	var p: Node3D = props[id]
	p.transform = _home[id]
	p.visible = true
	returned.append(id)
	house.call("_say", RETURN_LINE, 4.0)
	var ren: Ep2TownFolk = house.get("renegade")
	if ren != null:
		ren.play_clip("Cheer")
	var gm: Node = Engine.get_main_loop().root.get_node_or_null("GameManager") if Engine.get_main_loop() is SceneTree else null
	if gm != null and gm.has_method("purse_add"):
		gm.call("purse_add", "eth", FINDERS_FEE)
	_play_at(COIN_SOUND, p.position, 3.0)
	return true


func piece_name(id: String) -> String:
	return str(PIECE_NAMES.get(id, "the pot"))


# --- seats ----------------------------------------------------------------------------------------------------------------------

## The ranch's solved RanchRide pose (Ep2RanchPose: legs over a seat, hands forward to the reins). Returns the hips' height in the folk's
## frame for that pose, or -1 when this rig has no pose (then he sits as a standing figure lowered onto the bench).
func _install_clips(f: Ep2TownFolk) -> float:
	var sk: Skeleton3D = _skeleton(f)
	var ap: AnimationPlayer = f.anim_player()
	if sk == null or ap == null:
		return -1.0
	var rel: Transform3D = Transform3D.IDENTITY
	var c: Node = sk
	while c != null and c != f.model:
		if c is Node3D:
			rel = (c as Node3D).transform * rel
		c = c.get_parent()
	var inverse: Basis = rel.basis.inverse()
	var unit: float = maxf(0.0001, f.model.scale.y * rel.basis.get_scale().y)
	var fwd: Vector3 = (inverse * Vector3.BACK).normalized()
	var up: Vector3 = (inverse * Vector3.UP).normalized()
	var kind: String = ""
	for id in POT:
		if _carrier(id) == f:
			kind = str(POT[id][0])
	var load: Array = LOAD.get(kind, [0.14, 0.0, 0.0, 0.1, 0.14])
	var have: Dictionary = {}
	if kind == "box" or kind == "btc":
		have["carry"] = Ep2RanchPose.install_carry_load(ap, sk, fwd, up, unit, ["Walk", "Run", "Idle"], float(load[0]), float(load[1]),
			float(load[2])).size() >= 2
	have["bench"] = Ep2RanchPose.install_bench(ap, sk, fwd, up, unit, (SEATS[0] as Vector3).y - FLOOR_BOARDS, FRONT_FEET, false, float(load[4]),
		float(load[3]))
	have["rear"] = Ep2RanchPose.install_bench(ap, sk, fwd, up, unit, (SEATS[2] as Vector3).y - FLOOR_BOARDS, REAR_FEET, false, float(load[4]),
		float(load[3]), REAR_BENCH)
	have["drive"] = Ep2RanchPose.install_bench(ap, sk, fwd, up, unit, SEAT_BOX.y - DRIVER_FOOT - 0.06, 0.34, true)
	have["board"] = bool(have["bench"]) and Ep2RanchPose.install_board(ap, sk, fwd, up, unit, Ep2RanchPose.BENCH)
	_clips[f] = have
	if not bool(have["bench"]):
		return -1.0
	var anim: Animation = ap.get_animation(Ep2RanchPose.BENCH)
	var hips: int = _find(sk, "Hips")
	if anim == null or hips < 0:
		return -1.0
	# the seated hips position is the clip's first position key on the hips (the pose is authored, so read it, do not wait a frame)
	var hip_local := Vector3(0, 0.95, 0)
	for t in anim.get_track_count():
		if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and NodePath(anim.track_get_path(t)).get_concatenated_subnames() == sk.get_bone_name(hips):
			var bone_pos: Vector3 = anim.position_track_interpolate(t, 0.0)
			var parent_xf: Transform3D = sk.get_bone_global_rest(sk.get_bone_parent(hips)) if sk.get_bone_parent(hips) >= 0 else Transform3D.IDENTITY
			hip_local = (f.model.transform * rel) * (parent_xf * bone_pos)
			break
	return hip_local.y


func _seat(f: Ep2TownFolk, seat: Vector3) -> void:
	_seated[f] = seat
	f.stop()
	var have: Dictionary = _clips.get(f, {})
	var clip: String = "Idle"
	if seat == SEAT_BOX and bool(have.get("drive", false)):
		clip = Ep2RanchPose.DRIVE
	elif seat.z < -0.3 and bool(have.get("rear", false)):
		clip = REAR_BENCH
	elif bool(have.get("bench", false)):
		clip = Ep2RanchPose.BENCH
	f.walk_clip = "Walk"
	f.hold_clip(clip)
	var hip_y: float = float(_seat_hips.get(f, -1.0))
	f.set_meta("seat_drop", (hip_y if hip_y > 0.0 else f.height_m * 0.53))
	# a passenger pulls his piece of the pot up off the boards onto his lap; the man on the box leaves it at his feet (his hands are on the reins)
	if clip != Ep2RanchPose.DRIVE:
		for id in _carry:
			if _carry[id] == f and _stowed.has(id):
				_stowed.erase(id)
				_from[id] = (props[id] as Node3D).global_transform
				_lift[id] = 0.0
	_tick_seated(0.0)


## Riders stay on their seats as the surrey moves (the room steps them first; the seat wins).
func _tick_seated(_delta: float) -> void:
	if rig == null:
		return
	var shot_off: Array = []
	for f in _seated:
		var folk: Ep2TownFolk = f
		if folk.dead:
			shot_off.append(folk)
			continue
		var seat: Vector3 = _seated[f]
		var at: Vector3 = rig.transform * Vector3(seat.x, seat.y - float(folk.get_meta("seat_drop", 0.95)), seat.z)
		folk.position = at
		folk.set("_floor_y", at.y)
		folk.facing = rig.rotation.y
		folk.rotation.y = rig.rotation.y
	for folk in shot_off:
		# shot on the box or a bench: he goes over the side he sits on and lands in the road; the surrey goes on without him
		var seat: Vector3 = _seated[folk]
		_seated.erase(folk)
		var out: Vector3 = rig.transform.basis * Vector3(signf(seat.x) if absf(seat.x) > 0.01 else 1.0, 0, 0) * (RIG_HALF_W + 0.55)
		var land: Vector3 = rig.transform * Vector3(seat.x, 0, seat.z) + out
		land.y = 0.0
		_falling[folk] = [(folk as Node3D).position, land, 0.0]
		falls.append(str((folk as Node).name))
	for id in _stowed:
		if _carry.has(id) and _seated.has(_carry[id]):
			(props[id] as Node3D).global_transform = rig.global_transform * (_stowed[id] as Transform3D)


## A rider shot off the surrey: from the seat to the road under gravity, then he lies where he landed.
func _tick_falls(delta: float) -> void:
	for f in _falling:
		var r: Array = _falling[f]
		if float(r[2]) >= 1.0:
			continue
		r[2] = minf(1.0, float(r[2]) + delta / FALL_SECONDS)
		var k: float = float(r[2])
		var from: Vector3 = r[0]
		var to: Vector3 = r[1]
		var at: Vector3 = from.lerp(to, k)
		at.y = lerpf(from.y, to.y, k * k)
		(f as Ep2TownFolk).position = at
		(f as Ep2TownFolk).set("_floor_y", at.y)


# --- the surrey -----------------------------------------------------------------------------------------------------------------

func _build_rig() -> void:
	if not ResourceLoader.exists(RIG_PATH):
		return
	rig = (load(RIG_PATH) as PackedScene).instantiate() as Node3D
	rig.name = "Getaway"
	add_child(rig)
	rig.position = RIG_AT
	rig.rotation.y = RIG_YAW
	Ep2CarriageLook.dress(rig)
	var horse_scene: PackedScene = load(LogansLakeChamber.HORSE_MODEL) if ResourceLoader.exists(LogansLakeChamber.HORSE_MODEL) else null
	_horses = Ep2CarriageLook.hitch_team(rig, horse_scene, ["black", "brown"], false)
	for h in _horses:
		_team_players.append_array((h as Node).find_children("*", "AnimationPlayer", true, false))
	_split_wheels()
	_hooves = AudioStreamPlayer3D.new()
	_hooves.bus = "SFX"
	_hooves.unit_size = 9.0
	_hooves.max_distance = 140.0
	_hooves.position = Vector3(0, 1.0, 2.5)
	var hooves_path: String = "res://src/episode2/extras/audio/town/horse_hooves_loop.ogg"
	if ResourceLoader.exists(hooves_path):
		var s: AudioStream = (load(hooves_path) as AudioStream).duplicate()
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		_hooves.stream = s
	rig.add_child(_hooves)
	for x in [-0.8, 0.8]:
		var d := CPUParticles3D.new()
		d.name = "Dust"
		d.amount = 26
		d.lifetime = 1.6
		d.emitting = false
		d.local_coords = false
		d.position = Vector3(x, 0.1, -1.3)
		d.direction = Vector3(0, 0.5, -1)
		d.spread = 35.0
		d.initial_velocity_min = 0.4
		d.initial_velocity_max = 1.1
		d.gravity = Vector3(0, 0.25, 0)
		d.scale_amount_min = 0.5
		d.scale_amount_max = 1.3
		var q := QuadMesh.new()
		q.size = Vector2(0.9, 0.9)
		var m := StandardMaterial3D.new()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(0.66, 0.55, 0.40, 0.35)
		var puff := GradientTexture2D.new()                 # a soft round puff, not a hard square
		puff.fill = GradientTexture2D.FILL_RADIAL
		puff.fill_from = Vector2(0.5, 0.5)
		puff.fill_to = Vector2(1.0, 0.5)
		puff.width = 64
		puff.height = 64
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		puff.gradient = g
		m.albedo_texture = puff
		q.material = m
		d.mesh = q
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 0.55))
		ramp.set_color(1, Color(1, 1, 1, 0.0))
		d.color_ramp = ramp
		rig.add_child(d)
		_dust.append(d)


## The visitor rigs are one fused mesh (build_visitor_carriages.py). Every triangle that lies wholly inside a wheel's disc (its x band and
## its rim radius) moves into that wheel's own mesh, centred on its hub, so the wheel can turn; the body keeps the rest. Once, at build.
func _split_wheels() -> void:
	var mis: Array = rig.find_children("*", "MeshInstance3D", true, false)
	var body: MeshInstance3D = null
	for mi in mis:
		if (mi as MeshInstance3D).mesh != null and (mi as MeshInstance3D).mesh.get_surface_count() >= 3 and not str((mi as Node).name).begins_with("TeamHorse"):
			if (mi as Node).get_parent() == rig or (mi as Node).get_parent().get_parent() == rig:
				body = mi
				break
	if body == null:
		return
	var src: Mesh = body.mesh
	var to_rig: Transform3D = Transform3D.IDENTITY
	var c: Node = body
	while c != null and c != rig:
		to_rig = (c as Node3D).transform * to_rig
		c = c.get_parent()
	var from_rig: Transform3D = to_rig.affine_inverse()
	var kept := ArrayMesh.new()
	var wheel_meshes: Array = []
	for w in WHEELS:
		wheel_meshes.append(ArrayMesh.new())
	for s in src.get_surface_count():
		var arrays: Array = src.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(verts.size())
			for i in verts.size():
				idx[i] = i
		var buckets: Array = []                     # 0 = body, 1..4 = wheels
		for i in WHEELS.size() + 1:
			buckets.append(PackedInt32Array())
		var where := PackedInt32Array()
		where.resize(verts.size())
		for v in verts.size():
			var p: Vector3 = to_rig * verts[v]
			where[v] = 0
			for wi in WHEELS.size():
				var w: Array = WHEELS[wi]
				if absf(p.x - float(w[0])) < 0.14 and Vector2(p.y - float(w[1]), p.z - float(w[2])).length() < float(w[1]) + 0.025:
					where[v] = wi + 1
					break
		for t in range(0, idx.size(), 3):
			# the canopy comes off: this surrey's benches sit 0.75 m under its canvas roof, too low for a seated man - everything whose
			# centre is above 2.3 m (roof, roof rail, luggage, curtain rolls) is left out, the posts stay as bare stanchions
			var centroid: Vector3 = (to_rig * verts[idx[t]] + to_rig * verts[idx[t + 1]] + to_rig * verts[idx[t + 2]]) / 3.0
			if centroid.y > 2.3:
				continue
			var a: int = where[idx[t]]
			var b: int = 0 if a == 0 else a
			if a != 0 and where[idx[t + 1]] == a and where[idx[t + 2]] == a:
				b = a
			else:
				b = 0
			buckets[b].append(idx[t])
			buckets[b].append(idx[t + 1])
			buckets[b].append(idx[t + 2])
		var mat: Material = body.get_active_material(s)
		for bi in buckets.size():
			if (buckets[bi] as PackedInt32Array).is_empty():
				continue
			var out: Array = arrays.duplicate()
			out[Mesh.ARRAY_INDEX] = buckets[bi]
			if bi > 0:
				# wheel vertices re-centred on the hub (in the body mesh's own frame) so the wheel turns about its axle
				var w: Array = WHEELS[bi - 1]
				var hub_local: Vector3 = from_rig * Vector3(float(w[0]), float(w[1]), float(w[2]))
				var moved := PackedVector3Array(verts)
				for v in moved.size():
					moved[v] -= hub_local
				out[Mesh.ARRAY_VERTEX] = moved
			var target: ArrayMesh = kept if bi == 0 else wheel_meshes[bi - 1]
			target.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
			target.surface_set_material(target.get_surface_count() - 1, mat)
	if kept.get_surface_count() == 0:
		return
	body.mesh = kept
	for si in kept.get_surface_count():
		body.set_surface_override_material(si, null)
	for wi in WHEELS.size():
		var wm: ArrayMesh = wheel_meshes[wi]
		if wm.get_surface_count() == 0:
			continue
		var w: Array = WHEELS[wi]
		var pivot := Node3D.new()
		pivot.name = "WheelHub%d" % wi
		rig.add_child(pivot)
		pivot.position = Vector3(float(w[0]), float(w[1]), float(w[2]))
		var wheel := MeshInstance3D.new()
		wheel.name = "Wheel"
		wheel.mesh = wm
		pivot.add_child(wheel)
		wheel.transform = Transform3D(to_rig.basis, Vector3.ZERO)
		_wheels.append([pivot, float(w[1])])


# --- props --------------------------------------------------------------------------------------------------------------------

func _mat(c: Color, metal: float = 0.0, rough: float = 0.8, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## The pot, built from primitives (no pack bytes): a lidded iron-strapped strongbox heaped with GOLD bars, the Bitcoin chest with its orange
## B seal, and a tied sack of coin. Origins sit on the stage boards.
func _make_prop(kind: String) -> Node3D:
	var n := Node3D.new()
	var wood := _mat(Color(0.30, 0.18, 0.09), 0.0, 0.75)
	var iron := _mat(Color(0.16, 0.15, 0.14), 0.85, 0.45)
	var gold := _mat(Color(1.0, 0.74, 0.22), 1.0, 0.24, 0.35)
	match kind:
		"box":
			_box(n, Vector3(0.78, 0.36, 0.46), Vector3(0, 0.18, 0), wood)
			for x in [-0.27, 0.27]:
				_box(n, Vector3(0.06, 0.37, 0.47), Vector3(x, 0.185, 0), iron)
			for x in [-0.41, 0.41]:
				_box(n, Vector3(0.035, 0.05, 0.2), Vector3(x, 0.23, 0), iron)          # side handles
			_box(n, Vector3(0.78, 0.045, 0.46), Vector3(0, 0.53, -0.24), wood, Vector3(-1.15, 0, 0))   # the lid thrown back
			for i in 9:
				var row: int = i / 5
				_box(n, Vector3(0.2, 0.065, 0.1), Vector3(-0.27 + 0.135 * float(i % 5) + 0.07 * row, 0.39 + 0.065 * row, -0.07 + 0.13 * float(i % 2)), gold,
					Vector3(0, 0.08 * float(i % 3 - 1), 0))
		"btc":
			var dark := _mat(Color(0.14, 0.09, 0.06), 0.0, 0.7)
			var brass := _mat(Color(0.78, 0.6, 0.28), 0.9, 0.35)
			_box(n, Vector3(0.6, 0.34, 0.4), Vector3(0, 0.17, 0), dark)
			_box(n, Vector3(0.62, 0.07, 0.42), Vector3(0, 0.375, 0), dark)
			for x in [-0.29, 0.29]:
				for z in [-0.19, 0.19]:
					_box(n, Vector3(0.05, 0.41, 0.05), Vector3(x, 0.205, z), brass)
			for x in [-0.31, 0.31]:
				_box(n, Vector3(0.03, 0.045, 0.14), Vector3(x, 0.2, 0), brass)
			# the orange Bitcoin seal on its face: a disc, a white B, the two strokes through it
			var seal := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.13
			cyl.bottom_radius = 0.13
			cyl.height = 0.012
			cyl.radial_segments = 28
			seal.mesh = cyl
			seal.material_override = _mat(Color(0.97, 0.58, 0.1), 0.2, 0.4, 0.45)
			seal.rotation.x = PI * 0.5
			seal.position = Vector3(0, 0.19, 0.206)
			n.add_child(seal)
			var b := Label3D.new()
			b.text = "B"
			b.font_size = 64
			b.pixel_size = 0.0034
			b.outline_size = 0
			b.modulate = Color(1, 1, 1)
			b.position = Vector3(0, 0.19, 0.214)
			b.shaded = true
			n.add_child(b)
			for x in [-0.018, 0.018]:
				_box(n, Vector3(0.014, 0.18, 0.004), Vector3(x, 0.19, 0.215), _mat(Color(1, 1, 1), 0.0, 0.5))
		"sack":
			var burlap := _mat(Color(0.55, 0.43, 0.27), 0.0, 0.95)
			var body := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.25
			sm.height = 0.44
			body.mesh = sm
			body.material_override = burlap
			body.position = Vector3(0, 0.21, 0)
			body.scale = Vector3(1.0, 1.0, 0.92)
			n.add_child(body)
			var neck := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.06
			cm.bottom_radius = 0.035
			cm.height = 0.1
			neck.mesh = cm
			neck.material_override = burlap
			neck.position = Vector3(0, 0.46, 0)
			n.add_child(neck)
			_box(n, Vector3(0.1, 0.03, 0.1), Vector3(0, 0.43, 0), _mat(Color(0.3, 0.2, 0.1), 0.0, 0.9))
			var word := Label3D.new()
			word.text = "GOLD"
			word.font_size = 40
			word.pixel_size = 0.0035
			word.modulate = Color(0.2, 0.12, 0.05)
			word.outline_size = 0
			word.shaded = true
			word.position = Vector3(0, 0.22, 0.235)
			n.add_child(word)
			for i in 5:                                 # spilled coin at its foot
				var coin := MeshInstance3D.new()
				var cc := CylinderMesh.new()
				cc.top_radius = 0.028
				cc.bottom_radius = 0.028
				cc.height = 0.006
				cc.radial_segments = 12
				coin.mesh = cc
				coin.material_override = gold
				coin.position = Vector3(0.22 + 0.04 * float(i % 3), 0.004 + 0.006 * float(i / 3), 0.05 * float(i % 2) - 0.03)
				n.add_child(coin)
	return n


## A brass placard on the block in front of the pot so the floor (and the player) know what is up there before it goes.
func _make_pot_sign() -> void:
	var plate := _box(self, Vector3(1.9, 0.26, 0.03), Vector3(-3.0, STAGE_H - 0.24, 23.86), _mat(Color(0.42, 0.26, 0.1), 0.6, 0.4))
	plate.name = "PotPlacard"
	plate.visible = false                         # F12: the painted board replaces the brass plate and its floating label
	var words: Node3D = Ep2PaintedSign.board("POT", 1.9)
	if words != null:
		words.name = "PotSign"
		words.position = Vector3(-3.0, STAGE_H - 0.24, 23.83)
		words.rotation.y = PI
		add_child(words)


func _play_at(path: String, pos: Vector3, unit: float) -> void:
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.unit_size = unit
	p.max_distance = 80.0
	p.position = pos
	p.stream = load(path)
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
