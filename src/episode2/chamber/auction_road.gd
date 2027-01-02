class_name AuctionRoadChamber
extends Ep2Interlude

enum Beat { QUIET, CLAIM, SPOOK, ARRIVE, HALL, JACK, FLEE, AFTER }
const ROAD_YAW := Ep2LakeRoad.FORK_YAW                        # bearing 135 deg (south-east): off the lake trail at its fork (Ep2LakeRoad.FORK_YAW)
const ROAD_HALF := Ep2SharedFacts.ROAD_HALF
const CORRIDOR := 24.0                             # how far either side of the road he may roam (open ground, not a canyon)
const START_S := -4.0
const ROAD_FROM_S := -12.0                         # the drawn road: from just behind the fork (the trail's lane covers the join) ...
const ROAD_TO_S := ARRIVE_S + 40.0                 # ... to the grounds' own yard past the gate
const CLAIM_S := 130.0                             # the claim wagon across the road
const CLAIM_TALK_R := 9.0
const ROAD_DUST_TINT := Vector3(0.58, 0.40, 0.25)    # the road to the gate: packed earth, darker and browner than the desert (F9)
const ROAD_RUT_DARK := 0.24
const WAGON_D := 0.4                               # the claim cart's origin off the road's line (it stands broadside, nose to the left)
enum CartMove { BLOCKING, CLEARING_WAIT, PULLING_OUT, PARKED }
var cart_move: int = CartMove.BLOCKING
const CART_WAIT_S := 1.4                           # the driver's nod before he shakes the reins
const CART_SPEED := 1.6                            # a donkey's walk, m/s
const CART_TURN_R := 6.0                           # the arc's radius: a quarter turn from across the road to up the road
const CART_STRAIGHT := 3.0                         # then straight on to its spot on the verge
const CART_HALF := Vector2(2.55, 0.95)             # solid half extents in its own frame: (along: donkey's nose to tailboard, across: wheel to wheel)
const CART_MID_Z := 0.2                            # the footprint's centre along the cart (its origin is the shafts)
const CART_HORSE_PAD := 0.6                        # half a horse's width
const OFFICER_D := 4.6                             # the certificate officer, behind the tailboard (the cart's tail reaches d ~2.7)
## The two shade trees over the certificate men at the claim wagon: [road s, road d, seed]. Small ornamental oaks in stone beds.
const SHADE_TREES := [[CLAIM_S - 2.6, -6.3, 4407], [CLAIM_S + 1.0, OFFICER_D + 2.8, 7713]]
const SHADE_TREE_SIZE := 0.42                      # x the landmark oak: a 4.5 m crown over the man, ~9 m tall, nothing below 3 m over the road
const SHADE_TRUNK_PAD := 0.9                       # half a horse beyond the trunk
## The carriage road's dressing: whitewashed kerb stones both edges, and lamp posts lining the last stretch to the gate.
const KERB_EVERY := 6.0
const KERB_D := ROAD_HALF + 0.55
const LAMP_FROM_S := 200.0
const LAMP_EVERY := 30.0
const LAMP_D := ROAD_HALF + 1.6
const ROCK_CLEAR := ROAD_HALF + 7.0                # loose stones lie well off the carriage way
const SPOOK_S := 235.0                             # the carcass beside the road
const SPOOK_R := 28.0
const ROAD_SONG := "res://src/episode2/extras/music/ep2_gm_og_smoke.ogg"
const HALL_SCORE := "res://src/episode2/extras/music/ep2_auction_hall.ogg"
## The heist film's song; the game carries it on from the film's last frame until the remount.
const HEIST_SONG := "res://src/episode2/extras/music/ep2_hammers_men.ogg"
const HALL_SCORE_IN := 3.0
const HALL_SCORE_OUT := 2.5
const SONG_FADE_IN := 2.5
const SONG_FADE_OUT := 2.4
const SONG_END_S := 365.0                          # = PORCH_S - 30: the hall's lamps and voices begin to take over here
const ARRIVE_S := 345.0                            # the auction grounds' gate
const PORCH_S := Ep2SharedFacts.AUCTION_PORCH_S                             # the auction house's porch edge (Ep2AuctionHouse's origin)
const HORSE_POST_PAD := 1.25                        # from a ridden horse's middle to a lamp post
const HORSE_ROUND := 0.8                            # the room a ridden horse needs from a fence or a stone
const HITCH_RUN_IN := 2.8                           # how far out from the rail the horse lines up before walking in
const HITCH_GROUND := Rect2(-26.0, -46.0, 52.0, 42.0)   # house x/z searched for the horse's walk
const DISMOUNT_S := PORCH_S - 26.0                 # level with the hitching rail: he gets down and walks the last stretch
const MOUNTED_SPEED := 7.0
## Mounting up goes after the gang: the horse rides on by itself past the cemetery and down the carriage road to GoldMine Station,
## and the episode ends when he reaches the train there. This is only the safety cap on that ride (the lap is about 30 s).
const CHASE_END_S := 75.0
const CHASE_LEAD := 7.0                            # metres up the gang's track the horse steers for
const CHASE_RIDE_SPEED := 10.5                     # at a gallop after the gang: faster than their pace when he presses
const REMOUNT_REACH := 3.2
const MOUNTED_EYE := 2.18
const BOLT_SPEED := 11.5
const BOLT_SECONDS := 3.6
const HORSE_GAIT := preload("res://src/episode2/actors/ep2_horse_gait.gd")
const PERSON_HEIGHT := 1.78
const CLERK_MODEL := "res://src/episode2/extras/people/townsman_clerk.glb"
const CLAIMANT_MODEL := "res://src/episode2/extras/people/townsman_bald_worker.glb"   # stand-in until the officer's GLB is in the pack
const WAGON_MODEL := "res://src/episode2/assets/town/donkey_cart.glb"
const CLAIM_LINES := [
	["CLAIM CLERK", "Hold up, rider. Claim office business - licenses before the auction. Let's see the paper."],
	["LIL BLUNT", "Mike Dean's four. Signed and hanging on his wall. And this horse is paid for."],
	["CERTIFICATE OFFICER", "Papers don't hurry a dead axle. The big ones are already taking numbers at the auction - day-eighty-eight's got everybody moving."],
	["CLAIM CLERK", "You're in order. Ride on, and mind the birds past the bend. Something died out there."],
]
const SPOOK_LINE := "LIL BLUNT: Whoa - easy, easy! It's just birds... and a whole lot of dust."
const ARRIVE_LINE := "The auction grounds. Numbers are being taken."

const LAKE_YAW_DELTA := ROAD_YAW - Ep2LakeLandform.ROAD_YAW
const LAKE_BACK_S := START_S - 1.5                 # walking back past here hands him to the lake (world_routes); the lake hands over at START_S
const NEAR_LAKE_HALF := ROAD_HALF + 1.0            # at the lake end he keeps to the road's width (the lake's ground around it is the lake's)

## Lake-room coordinates -> this room's.
static func lake_xform() -> Transform3D:
	var b := Basis(Vector3.UP, LAKE_YAW_DELTA)
	return Transform3D(b, Vector3(sin(ROAD_YAW), 0.0, cos(ROAD_YAW)) * START_S - b * Ep2LakeLandform.ROAD_FROM)


static func from_lake(p: Vector3) -> Vector3:
	var q: Vector3 = lake_xform() * Vector3(p.x, 0.0, p.z)
	return Vector3(q.x, 0.0, q.z)


const TRAIL_BACK_S := START_S - 1.5

## Porch in road coordinates. The trail and town translate this same frame.
static func porch_transform() -> Transform3D:
	var basis := Basis(Vector3.UP, ROAD_YAW)
	return Transform3D(basis, basis.z * PORCH_S)


static func trail_xform() -> Transform3D:
	return Transform3D(Basis.IDENTITY, -Ep2LakeRoad.fork_point())


static func from_trail(p: Vector3) -> Vector3:
	var q: Vector3 = trail_xform() * Vector3(p.x, 0.0, p.z)
	return Vector3(q.x, 0.0, q.z)


static func to_trail(p: Vector3) -> Vector3:
	var q: Vector3 = trail_xform().affine_inverse() * Vector3(p.x, 0.0, p.z)
	return Vector3(q.x, 0.0, q.z)


static func to_lake(p: Vector3) -> Vector3:
	var q: Vector3 = lake_xform().affine_inverse() * Vector3(p.x, 0.0, p.z)
	return Vector3(q.x, 0.0, q.z)


var _lake_root: Node3D = null
var _lake_visuals: Node3D = null
var _lake_horse: Node3D = null
var _lent_from: Node3D = null                      # the lake room the visuals belong to
var _forward := Vector3(sin(ROAD_YAW), 0.0, cos(ROAD_YAW))
var _right := Vector3(cos(ROAD_YAW), 0.0, -sin(ROAD_YAW))
var _mounted: bool = true
var _horse: Node3D
var _horse_anim: AnimationPlayer
var _wagon: Node3D
var _cart: Ep2RoadCart                             # M6: the same node as _wagon once built
var _farmer: Ep2RoadCart = null                     # waiting for the wagon step to stand him here
var _cart_t: float = 0.0
var _cart_path: float = 0.0                        # metres driven along the planned path
var _clerk: Ep2TownFolk
var _claimant: Ep2TownFolk
var _down: Dictionary = {}                        # "clerk"/"claimant" -> true once shot
var _claim_line: int = -1
var _claim_t: float = 0.0
var shade_trees: Array = []                       # the two small oaks over the clerk and the officer
var _asks: Dictionary = {}                        # folk name -> Ep2AskHand
var cert: Ep2CertificateShow = null               # his licence to bid, held up in first person
var _look_left: float = 0.0                      # seconds his view is still drawn to the man asking for papers
const ASK_LOOK_S := 1.2
var _chat_t: float = 3.0                          # the certificate men talk between themselves while nobody is at the wagon
var _chat_who: int = 0
const GATE_GUARDS := [["GateGuardChris", "hammer_tommy_a", -3.3], ["GateGuardWyatt", "hammer_tommy_b", 3.3]]
## The third man: [node name, model, house-local spot]. Across the door from the doorman (house x +2.6), on the porch boards.
const DOOR_GUARD := ["DoorGuardGold", "hammer_tommy_gold", Vector3(-2.6, 0.12, 1.3)]
const GATE_GUARD_S := ARRIVE_S + 4.6                   # just in front of the arch's posts (the gate stands at ARRIVE_S + 6)
const GATE_TALK_S := ARRIVE_S - 26.0                   # where they hail him
## [voice-bank id, which guard speaks]
const GATE_LINES := [["gate_chris_hold", 0], ["gate_wyatt_iron", 1], ["gate_chris_through", 0]]
var guards: Array = []                                   # Ep2TownFolk
var _gate_line: int = -1
var _gate_t: float = 0.0
var gate_said: Array = []                                # ids spoken (tests read it)
enum GateTalk { APPROACH, HALTED, TALKING, RELEASED }
var gate_talk: int = GateTalk.APPROACH
const GATE_HALT_S := GATE_GUARD_S - 4.5              # 4.5 m short of the pair (~5.6 m from each, they stand 3.3 m off the crown)
const GATE_SLOW_M := 12.0
const GATE_JUMP_M := 3.0
const GATE_SAFETY_S := 1.0
const GATE_VOICE_UNIT := 14.0                            # near-field: at 6 m the take is heard at full level
const GATE_VOICE_DB := 4.0
var _gate_take_done: bool = false
var _gate_wait: float = 0.0
var _gate_prev_s: float = -INF
var _gate_walk: float = -1.0                             # the speed he had before the hold eased it (restored on RELEASED)
## The heist as a film (Ep2HeistFilm): it takes the screen the moment he steps into the hall; behind it the hall becomes the film's last
## moment (Ep2HeistAftermath), and when it ends (or is skipped) play resumes there, in front of the wounded auctioneer.
var _film: Ep2VideoFilm = null
var film_played: bool = false
var _film_wait: float = 0.0                              # seconds the visit has held for a film still downloading
const FILM_FADE := 0.8
const FILM_LOOK_FRAMES := 10     # the hall's first view is drawn in at most this many frames under the film's last picture
const FILM_LOOKS_LIMIT_MS := 5000
const FILM_STAGE_MS := 3.0      # of each frame of the heist film goes to staging the hall behind it: too little to hold a picture up
var _film_fade: float = 0.0                               # the black fading out: the room still holds, so the picture comes back ON the last frame
var _claim_done: bool = false
var _vultures: Ep2TrailVultures
var _carcass: Node3D
var _dust: CPUParticles3D
var _spooked: bool = false
var _bolt_t: float = -1.0
var _rise_t: float = -1.0
var _arrived: bool = false
var _house: Ep2AuctionHouse
var _foot_speed: float = 3.4
var _hitched: bool = false
var _hitch_way: Array[Vector3] = []             # corners still to walk to the rail
var _posts: Array[Vector3] = []
var _hooves: Ep2HoofSound = null                # K7: hoof sounds under the ridden horse
var _hoof_prev: Vector3 = Vector3.ZERO
var _dismount_t: float = -1.0
var _song_on: bool = false                       # GM OG Smoke has been started (once per ride, never restarted)
var _song_faded: bool = false
var _hall_score_on: bool = false
const EliteRide := preload("res://src/episode2/chamber/ep2_elite_ride.gd")
var _elite: EliteRide
const HEARTS := 3
var _health: int = HEARTS
var chase_hits: int = 0                       # rounds the coat took on this ride
var _rejoin_due: bool = false
var _rejoined: bool = false                   # the room was built for a save in which Rich and Utah are with him
const REJOIN_AT := Vector3(-3.1, 0.0, -16.6)  # where such a save stands him: by his horse at the rail (house space)
const PULL_UP := Vector2(46.0, 31.0)          # metres from the train over which his horse comes back to PULL_UP_PACE of its speed
const PULL_UP_PACE := 0.3
var _chase_done: bool = false
var _chase_t: float = -1.0                         # seconds in the saddle after the gang; < 0 until he mounts up
var _heist_song_on: bool = false                 # Hammer's Men carries on from the film; the hall score stays out of it
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _light_s: float = -999.0
var _wind: AudioStreamPlayer


func _init() -> void:
	title_card = "THE ROAD TO THE AUCTION"
	viewmodel_exposure = 0.82
	camera_min = Vector3(-400, -3, -400)
	camera_max = Vector3(600, 120, 600)


func _chamber_id() -> String: return "auction_road"
func _beat_label(b: int) -> String: return Beat.keys()[clampi(b, 0, Beat.size() - 1)]
func _gun_in_the_sun() -> bool:
	return true

## J11: the house takes one call per slice (shell, furniture, then its people one small job a frame), so it gets BUILD_CALLS steps.
func _build_steps() -> Array:
	var steps: Array = [_light, _ground, _build_rim, _road_props, _far_markers, _build_wagon, _build_shade_trees, _build_spook, _build_gate, _build_horse]
	for i in Ep2AuctionHouse.BUILD_CALLS:
		steps.append(_build_house)
	for i in GATE_GUARDS.size() + 3:
		steps.append(_build_people)
	return steps + [_build_cemetery, _ensure_hooves, _build_rejoin]


## A save from after Rich and Utah joined him opens on the robbed hall: it is staged, and the riders are made, with the room.
func _build_rejoin() -> void:
	if armory == null or not armory.partners_joined or _rejoined or _house == null or not _house.built:
		return
	_rejoined = true
	film_played = true
	_house.film_heist(hammer_men(), true)
	while not _house.stage_more(FILM_STAGE_MS):
		if Ep2Slice.due(): await Ep2Slice.next()
	while not _ready_gang(FILM_STAGE_MS):
		if Ep2Slice.due(): await Ep2Slice.next()


## Waits for the hall when its pack is still on the way.
func _tick_rejoin() -> void:
	if not _rejoin_due or _house == null or not _house.built:
		return
	_rejoin_due = false
	_build_rejoin()
	_rejoin()
	_rejoined = false


## He stands at the rail after the robbery with Rich and Utah beside him, free to mount up.
func _rejoin() -> void:
	_claim_done = true
	_spooked = true
	_arrived = true
	film_played = true
	_player_pos = from_house(REJOIN_AT)
	var to_them: Vector3 = from_house(_elite.partners.MEN.rich.spot) - _player_pos
	_look_yaw = atan2(to_them.x, to_them.z)
	_look_pitch = 0.0
	_hitched = true
	_mounted = true
	walk_speed = _foot_speed
	eye_height = FPS_EYE_HEIGHT
	_horse.visible = true
	_place_horse(from_house(Ep2AuctionHouse.HITCH + Vector3(1.3, 0, 0)), ROAD_YAW - PI * 0.5)
	_house.film_done()
	_elite.partners.stand_with_him()
	_advance_to(Beat.AFTER)


## The certificate comes after the guns: it is held by the same hand.
func _first_person_steps() -> Array:
	return super() + [_ensure_cert]


## The auction house in three slices (shell, furniture, people); if the streamed pack is not mounted yet, _tick finishes it later.
func _build_house() -> void:
	if _house == null:
		_house = Ep2AuctionHouse.new()
		_house.name = "AuctionHouse"
		_visuals.add_child(_house)
		_house.transform = porch_transform()
		_house.phase_changed.connect(_on_house_phase)
		_house.say = func(text: String, secs: float) -> void: _caption(text, secs)
		_house.door_asked.connect(_on_door_asked)
	await _house.build_sliced()


func _build_cemetery() -> void:
	var ground := Node3D.new()
	ground.name = "CemeteryGround"
	ground.transform = porch_transform()
	_visuals.add_child(ground)
	await Ep2Cemetery.build(ground)
	await Ep2TrainStation.build_road(ground)
	if _house != null and _house.built:
		await _house.build_station_now()


## Off this road's own ground: on the cemetery's track, or in its yard.
func off_road(p: Vector3) -> bool:
	return absf(p.dot(_right)) > CORRIDOR or road_s(p) > PORCH_S + 38.0


## How far down the road he is for the story. At the cemetery he is no nearer the gate than where its track leaves the road.
func story_s() -> float:
	return minf(road_s(_player_pos), Ep2Cemetery.LEAVES_S) if off_road(_player_pos) else road_s(_player_pos)


func to_house(p: Vector3) -> Vector3:
	return Vector3(p.dot(_right), p.y, road_s(p) - PORCH_S)


func from_house(l: Vector3) -> Vector3:
	return at(PORCH_S + l.z, l.x) + Vector3(0, l.y, 0)


func _warm_views() -> Array:
	return [{"eye": at(START_S) + Vector3(0, MOUNTED_EYE, 0), "yaw": ROAD_YAW}, {"eye": at(ARRIVE_S - 12.0) + Vector3(0, MOUNTED_EYE, 0), "yaw": ROAD_YAW},
		{"eye": from_house(Vector3(0, FPS_EYE_HEIGHT, 5.0)), "yaw": ROAD_YAW, "pitch": 0.05}]


## Road frame: s along the diagonal, d to its right.
func at(s: float, d: float = 0.0) -> Vector3:
	return _forward * s + _right * d


func road_s(p: Vector3) -> float:
	return p.dot(_forward)


func _light() -> void:
	var env := Environment.new()
	_env = env
	_env_node.environment = env
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	_sky_mat = sky_mat
	sky_mat.ground_horizon_color = Color(0.70, 0.58, 0.40)
	sky_mat.ground_bottom_color = Color(0.30, 0.22, 0.14)
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	Ep2SunShadows.open_air(_sun)
	_light_s = -999.0
	_tick_light(START_S)


const DUSK_SKY_TOP := Color(0.10, 0.12, 0.25)
const DUSK_SKY_HORIZON := Color(0.95, 0.50, 0.26)
const DUSK_AMBIENT := Color(0.34, 0.28, 0.32)
const DUSK_FOG := Color(0.58, 0.38, 0.26)
const DUSK_SUN := Color(1.0, 0.55, 0.30)
var _light_from: Dictionary = {}
## The road's own grade at the gate (its _light() env: a fresh Environment's defaults + the ground colours it sets), as [property, value].
const GRADE := {"tonemap_exposure": 1.0, "tonemap_white": 1.0, "adjustment_saturation": 1.0, "adjustment_contrast": 1.0,
	"adjustment_brightness": 1.0, "fog_sun_scatter": 0.0, "fog_sky_affect": 1.0, "sky:sky_energy_multiplier": 1.0, "sky:sun_angle_max": 30.0,
	"sky:ground_horizon_color": Color(0.70, 0.58, 0.40), "sky:ground_bottom_color": Color(0.30, 0.22, 0.14)}


func _lake_light_from() -> Dictionary:
	return {"sky_top": Color(0.32, 0.48, 0.58), "sky_horizon": Color(0.71, 0.77, 0.76), "ambient": Color(0.53, 0.65, 0.63), "ambient_e": 0.55,
		"fog": Color(0.60, 0.69, 0.65), "fog_d": 0.0015, "sun_q": Basis.from_euler(Vector3(deg_to_rad(-31.0), deg_to_rad(-34.0), 0)).get_rotation_quaternion(),
		"sun": Color(1.0, 0.88, 0.70), "sun_e": 1.25, "grade": {"tonemap_exposure": Ep2SharedFacts.LAKE_EXPOSURE}}


## The trail's light as it stands at the fork, in this room's frame: its whole Environment (grade, glow, exposure) becomes the road's, and
## _tick_light walks its colours and its sun from there to the dusk at the gate.
func _take_trail_light(trail: Node) -> void:
	var env_node: WorldEnvironment = trail.get("_env_node")
	var sun: DirectionalLight3D = trail.get("_sun")
	if env_node == null or env_node.environment == null or sun == null or _env_node == null:
		return
	var env: Environment = env_node.environment.duplicate(true)
	var psm := env.sky.sky_material as ProceduralSkyMaterial if env.sky != null else null
	if psm == null:
		return
	_env = env
	_sky_mat = psm
	_env_node.environment = env
	var sun_basis: Basis = trail_xform().basis * (trail as Node3D).global_transform.basis.inverse() * sun.global_transform.basis
	_light_from = {"sky_top": psm.sky_top_color, "sky_horizon": psm.sky_horizon_color, "ambient": env.ambient_light_color,
		"ambient_e": env.ambient_light_energy, "fog": env.fog_light_color, "fog_d": env.fog_density,
		"sun_q": sun_basis.orthonormalized().get_rotation_quaternion(), "sun": sun.light_color, "sun_e": sun.light_energy}
	# the trail's grade, walked back to this room's own by the gate (the hall was lit and signed off under it: F11)
	var grade: Dictionary = {}
	for prop in GRADE:
		grade[prop] = env.get(prop) if not prop.begins_with("sky:") else psm.get(prop.substr(4))
	grade["glow_intensity"] = env.glow_intensity if env.glow_enabled else 0.0
	_light_from["grade"] = grade
	env.adjustment_enabled = true                     # neutral at saturation / contrast / brightness 1, as the road's own env
	_light_s = -999.0
	_tick_light(road_s(_player_pos))                   # the hand-over frame itself is lit from here (the sun included), not one tick later


func _tick_light(s: float) -> void:
	if _env == null or absf(s - _light_s) < 1.5:
		return
	_light_s = s
	var from: Dictionary = _light_from if not _light_from.is_empty() else _lake_light_from()
	var k: float = smoothstep(20.0, 330.0, s)
	_sky_mat.sky_top_color = (from.sky_top as Color).lerp(DUSK_SKY_TOP, k)
	_sky_mat.sky_horizon_color = (from.sky_horizon as Color).lerp(DUSK_SKY_HORIZON, k)
	_env.ambient_light_color = (from.ambient as Color).lerp(DUSK_AMBIENT, k)
	_env.ambient_light_energy = lerpf(float(from.ambient_e), 0.42, k)
	_env.fog_light_color = (from.fog as Color).lerp(DUSK_FOG, k)
	_env.fog_density = lerpf(float(from.fog_d), 0.0026, k)
	Ep2GoldTown.mesa_air(_env, 1.0)
	var dusk_q: Quaternion = Basis.from_euler(Vector3(deg_to_rad(-7.0), deg_to_rad(-20.0), 0)).get_rotation_quaternion()
	_sun.basis = Basis((from.sun_q as Quaternion).slerp(dusk_q, k))
	_sun.light_color = (from.sun as Color).lerp(DUSK_SUN, k)
	_sun.light_energy = lerpf(float(from.sun_e), 0.62, k)
	var grade: Dictionary = from.get("grade", {})
	for prop in grade.keys():
		if prop == "glow_intensity":
			_env.glow_intensity = lerpf(float(grade[prop]), 0.0, k)
			_env.glow_enabled = _env.glow_intensity > 0.01
			continue
		var target: Variant = GRADE[prop]
		var v: Variant = (grade[prop] as Color).lerp(target, k) if target is Color else lerpf(float(grade[prop]), float(target), k)
		if prop.begins_with("sky:"):
			_sky_mat.set(prop.substr(4), v)
		else:
			_env.set(prop, v)
	if _vm != null: _vm.match_scene(_env)


func _ground() -> void:
	var plane := MeshInstance3D.new()
	plane.name = "Desert"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(900, 900)
	plane.mesh = mesh
	var pbr: bool = Ep2Pbr.available()        # the streamed photo sets: dry earth, the packed trail, rock (a flat colour without them)
	plane.material_override = Ep2Pbr.make("bank_dry", Color(0.62, 0.50, 0.34), 8.0) if pbr else _plain(Color(0.62, 0.50, 0.34), 0.97)
	plane.position = at(170.0)
	_visuals.add_child(plane)
	if Ep2Slice.due(): await Ep2Slice.next()
	draw_road()
	if Ep2Slice.due(): await Ep2Slice.next()
	var water := MeshInstance3D.new()                 # Logan's still water behind the road's first metre: the lake he just left
	water.name = "LakeBehind"
	var wm := PlaneMesh.new()
	wm.size = Vector2(150, 90)
	water.mesh = wm
	water.material_override = _plain(Color(0.20, 0.32, 0.34), 0.08, 0.25)
	water.position = at(-70.0) + Vector3(0, 0.03, 0)
	water.rotation.y = ROAD_YAW
	_visuals.add_child(water)
	# the ground past the lake's own terrain, built in the lake's frame: shown when the real lake stands behind him (adopt_lake) and copied
	# into the lake's look ahead; "Desert" and the flat "LakeBehind" are the stand-alone room's (warps, tests)
	var beyond := Node3D.new()
	beyond.name = "DesertBeyond"
	beyond.transform = lake_xform()
	beyond.visible = false
	_visuals.add_child(beyond)
	var ground := ShaderMaterial.new()
	ground.shader = load("res://src/episode2/art/auction_ground.gdshader")
	if Ep2Slice.due(): await Ep2Slice.next()
	if ResourceLoader.exists(Ep2LakeLandscape.FLOOR):
		ground.set_shader_parameter("forest", load(Ep2LakeLandscape.FLOOR))
	var dry_set: Texture2D = Ep2Pbr._load("bank_dry", "albedo") if pbr else null
	ground.set_shader_parameter("has_dry", dry_set != null)
	if dry_set != null:
		ground.set_shader_parameter("dry", dry_set)
		ground.set_shader_parameter("dry_tint", (plane.material_override as StandardMaterial3D).albedo_color)
	# the lake's terrain grid is x -130..170, z -100..210 (Ep2LakeLandscape.build_ground): the road leaves it across the south edge
	for part in [["South", Vector2(1600.0, 1200.0), Vector3(50.0, -0.012, -700.0)], ["East", Vector2(700.0, 620.0), Vector3(520.0, -0.012, 210.0)]]:
		var flat := MeshInstance3D.new()
		flat.name = "Ground" + str(part[0])
		var pm := PlaneMesh.new()
		pm.size = part[1]
		pm.center_offset = part[2]                    # vertices in the lake's frame: the shader reads them as such
		flat.mesh = pm
		flat.material_override = ground
		beyond.add_child(flat)


## The carriage road from the fork to the grounds' yard.
func draw_road() -> void:
	var pts := PackedVector3Array()
	var rs: float = ROAD_FROM_S
	while rs <= ROAD_TO_S:
		pts.append(at(rs))
		rs += 4.0
	var road_mat: ShaderMaterial = Ep2LakeRoad.dirt_road_material()
	# a wagon road packed darker than the desert it crosses, with wheel ruts, so it reads as a road to the gate (the trail's pale dust
	# alone vanished into the plain); eased in over its first 30 m from the trail's own dust, so the fork has no colour seam
	road_mat.set_shader_parameter("dust_tint", ROAD_DUST_TINT)
	road_mat.set_shader_parameter("rut_dark", ROAD_RUT_DARK)
	road_mat.set_shader_parameter("tint_ramp", 30.0 / (ROAD_TO_S - ROAD_FROM_S))
	var road: MeshInstance3D = Ep2LakeRoad.ribbon(_visuals, pts, Ep2LakeRoad.BRANCH_W, road_mat, 0.021)
	road.name = "AuctionRoad"


## What stands round this road however he came to it, in the town's own frame: the desert's mesas, and (when no lake trail brings them)
## the town and the wood.
const RIM_NAME := "WorldRim"
const RIM_MESAS := "Mesas"
var _rim: Node3D
var _rim_filled := false


func _build_rim() -> void:
	_rim = Node3D.new()
	_rim.name = RIM_NAME
	_rim.transform = trail_xform() * Transform3D(Basis.IDENTITY, -Ep2LakeRoad.ORIGIN)
	_visuals.add_child(_rim)
	var rock: Mesh = Ep2GoldTown.desert_meshes()[1]
	if rock == null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = rock
	var places: Array = Ep2GoldTown.mesa_transforms(rock.get_aabb())
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
	var mesas := MultiMeshInstance3D.new()
	mesas.name = RIM_MESAS
	mesas.multimesh = mm
	mesas.material_override = Ep2GoldTown.mesa_mat()
	_rim.add_child(mesas)


## True when no lake trail stands behind him: the town and the wood are then this road's to show.
func stands_alone() -> bool:
	return _lake_root == null or not _lent_from.has_method("fork_steer")


## The room's own mesas give way to a lent set that is drawn, so they are never drawn twice.
func _show_rim() -> void:
	var own: Node3D = _rim.get_node_or_null(RIM_MESAS) as Node3D if is_instance_valid(_rim) else null
	if own == null:
		return
	var lent := false
	if _lake_root != null:
		for n in _lake_root.find_children(RIM_MESAS, "MultiMeshInstance3D", true, false):
			lent = lent or _drawn_under(n as Node3D, _lake_root)
	own.visible = not lent


static func _drawn_under(node: Node3D, root: Node3D) -> bool:
	var n: Node = node
	while n != null and n != root:
		if n is Node3D and not (n as Node3D).visible:
			return false
		n = n.get_parent()
	return true


## The town's street as it stands up the trail, built once, a step a frame.
func fill_world() -> void:
	if _rim_filled or not is_instance_valid(_rim) or not stands_alone():
		return
	_rim_filled = true
	var town := Node3D.new()
	town.name = "FarTown"
	_rim.add_child(town)
	var survey: Dictionary = {}
	for step in Ep2GoldTown.build_steps(town, false, false, survey):
		if not is_instance_valid(town):
			return
		await step.call()
		if Ep2Slice.due(): await Ep2Slice.next()


## The wood on the northern horizon, for a road entered with no wood yet built.
func show_woods(woods: Node3D) -> void:
	if is_instance_valid(_rim) and stands_alone():
		Ep2WoodsHorizon.adopt(_rim, woods, Vector3.ZERO, ["ForestFloor"])


## The lake he just left stands behind him: its own visuals, in its own place (lake_xform), as the ridge does it. The stand-alone ground goes.
func adopt_lake(lake: Node3D) -> void:
	var visuals: Node3D = lake.get("_visuals")
	if visuals == null or _lake_root != null:
		return
	_lent_from = lake
	_lake_root = Node3D.new()
	_lake_root.name = "LakeBehindReal"
	_lake_root.transform = lake_xform()
	_visuals.add_child(_lake_root)
	visuals.reparent(_lake_root, false)
	visuals.transform = Transform3D.IDENTITY
	_lake_visuals = visuals
	_hide_copies_of_me(visuals)                                  # the lake's copy of this road: here the road is the real one
	if not bool(lake.get("_riding")):
		_lake_horse = lake.get("_horse")
		if _lake_horse != null: _lake_horse.reparent(visuals, false)  # a horse he left at the water stays at the water
	for n in ["Desert", "LakeBehind"]:
		var node: Node3D = _visuals.get_node_or_null(n) as Node3D
		if node != null: node.visible = false
	(_visuals.get_node("DesertBeyond") as Node3D).visible = true
	_show_rim()


## The lake trail behind him at the fork (C7): its visuals stand where they stand in the world (trail_xform), as adopt_lake does for the lake.
## The road room's own stand-in ground and the lake-shaped pieces go while the real trail is lent.
func adopt_trail(trail: Node3D) -> void:
	var visuals: Node3D = trail.get("_visuals")
	if visuals == null or _lake_root != null:
		return
	_lent_from = trail
	_lake_root = Node3D.new()
	_lake_root.name = "TrailBehindReal"
	_lake_root.transform = trail_xform()
	_visuals.add_child(_lake_root)
	visuals.reparent(_lake_root, false)
	visuals.transform = Transform3D.IDENTITY
	_lake_visuals = visuals
	Ep2LakeRoad.show_branch(visuals, false)            # this room's road is the branch from here (one road, not two: F9)
	_hide_copies_of_me(visuals)
	_take_trail_light(trail)
	for n in ["Desert", "LakeBehind", "DesertBeyond"]:
		var node: Node3D = _visuals.get_node_or_null(n) as Node3D
		if node != null: node.visible = false
	var far: Node = _rim.get_node_or_null("FarTown") if is_instance_valid(_rim) else null
	if far != null:
		far.queue_free()                                # the trail brings the real town with it
		_rim_filled = false
	var wood: Node = _rim.get_node_or_null(Ep2WoodsHorizon.NAME) if is_instance_valid(_rim) else null
	if wood != null:
		wood.queue_free()
	_show_rim()


## Every copy of this road inside visuals lent to it (the trail's RoadAhead and its early view of the grounds, the lake's inside that): hidden while lent, shown on return.
var _hidden_copies: Array = []
func _hide_copies_of_me(visuals: Node) -> void:
	for ahead in visuals.find_children("RoadAhead", "Node3D", true, false) + visuals.find_children(Ep2AuctionEarly.NAME, "Node3D", true, false):
		if (ahead as Node3D).visible:
			(ahead as Node3D).visible = false
			_hidden_copies.append(ahead)


## Back to the room that lent its visuals (the lake, or the trail at the fork): they go home before it is shown again (world_routes.travel).
func return_lake() -> void:
	if _lake_root == null:
		return
	if is_instance_valid(_lent_from) and is_instance_valid(_lake_visuals):
		_lake_visuals.reparent(_lent_from, false)
		_lake_visuals.transform = Transform3D.IDENTITY
		for ahead in _hidden_copies:
			if is_instance_valid(ahead): (ahead as Node3D).visible = true
		Ep2LakeRoad.show_branch(_lake_visuals, _lake_visuals.get_node_or_null("RoadAhead") == null and _lake_visuals.get_node_or_null(Ep2AuctionEarly.NAME) == null)   # back on the trail the copy of this road stands for it (lake_trail preview_road)
		if _lake_horse != null and is_instance_valid(_lake_horse):
			_lake_horse.reparent(_lent_from, false)
	_lake_horse = null
	_hidden_copies.clear()
	_lent_from = null
	_lake_root.queue_free()
	_lake_root = null
	_lake_visuals = null
	for n in ["Desert", "LakeBehind"]:
		var node: Node3D = _visuals.get_node_or_null(n) as Node3D
		if node != null: node.visible = true
	(_visuals.get_node("DesertBeyond") as Node3D).visible = false
	_show_rim()


const FAR_SMOKE := Ep2Barbecue.SPOTS
const FAR_FLAGS := [Vector3(-14.0, 0.0, -7.0), Vector3(14.0, 0.0, -7.0), Vector3(-14.0, 0.0, 35.0), Vector3(14.0, 0.0, 35.0)]
const FAR_LAMPS := [Vector3(-4.6, 0.0, -50.0), Vector3(4.6, 0.0, -50.0)]

func _far_markers() -> void:
	add_far_markers(_visuals)


static func add_far_markers(parent: Node3D, smoke_only: bool = false) -> void:
	var root := Node3D.new()
	root.name = "FarMarkers"
	parent.add_child(root)
	var porch := porch_transform()
	var smoke_sh := Shader.new()
	smoke_sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(0.46, 0.42, 0.39, 0.85);
// The grounds' beacon: the desert fog (~0.0095, ~2% left at 400 m) would swallow it, so it carries its own gentler aerial haze instead.
uniform float turn = 0.0;               // a second plane crossed at 90 deg gives the plume body from any side
varying float vh;                      // 0 at the fire, 1 at the top of the column
// a soft column: billboarded about Y, puffs scroll up with TIME, widening and fading with height
void vertex() {
	vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 d = normalize(cam.xz + vec2(1e-4));
	vec3 right = vec3(d.y, 0.0, -d.x);
	right = mix(right, vec3(-right.z, 0.0, right.x), turn);
	float h = VERTEX.y;
	vh = h / 46.0;
	float w = (1.2 + h * 0.13) * (UV.x - 0.5) * 2.0;     // ~2.4 m at the fire, ~14 m at the top: a plume, not a thread
	VERTEX = right * w + vec3(sin(h * 0.12 + TIME * 0.3) * h * 0.06, h, 0.0);
}
float n(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float sn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(n(i), n(i + vec2(1, 0)), f.x), mix(n(i + vec2(0, 1)), n(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = vec2(UV.x * 3.0, vh * 6.0 - TIME * 0.35);
	float puff = sn(p) * 0.6 + sn(p * 2.3) * 0.4;
	float edge = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x);
	float a = edge * smoothstep(0.15, 0.55, puff) * smoothstep(1.0, 0.55, vh) * smoothstep(0.0, 0.04, vh);
	ALBEDO = tint.rgb * (0.8 + 0.35 * puff) + vec3(0.08) * vh;     // sunlit tops a touch paler
	float dist = length(VERTEX);
	ALBEDO = mix(ALBEDO, vec3(0.93, 0.86, 0.74), clamp(dist / 900.0, 0.0, 0.4));    // paler with distance, like the land, never lost
	ALPHA = a * tint.a * (1.0 - smoothstep(900.0, 1400.0, dist));
}"""
	for si in FAR_SMOKE.size():
		var p: Vector3 = FAR_SMOKE[si]
		var col := MeshInstance3D.new()
		col.name = "FarSmoke%d" % si
		var pm := PlaneMesh.new()
		pm.size = Vector2(1.0, 46.0)
		pm.subdivide_depth = 16
		pm.orientation = PlaneMesh.FACE_Z
		pm.center_offset = Vector3(0.5, 23.0, 0.0)
		col.mesh = pm
		var m := ShaderMaterial.new()
		m.shader = smoke_sh
		col.material_override = m
		col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		col.extra_cull_margin = 40.0
		col.position = porch * p
		root.add_child(col)
		var col2: MeshInstance3D = col.duplicate() as MeshInstance3D
		col2.name = "FarSmokeCross%d" % si
		var m2: ShaderMaterial = m.duplicate() as ShaderMaterial
		m2.set_shader_parameter("turn", 1.0)
		col2.material_override = m2
		root.add_child(col2)
		if smoke_only:
			continue
		var fire: Node3D = Ep2Barbecue.kettle_fire() if si == 0 else Ep2Barbecue.hog_roast()
		fire.transform = Transform3D(porch.basis, porch * p)
		root.add_child(fire)
	if smoke_only:
		return
	var flag_sh := Shader.new()
	flag_sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec4 color : source_color = vec4(0.85, 0.62, 0.12, 1.0);
void vertex() { VERTEX.z += sin(VERTEX.x * 2.6 - TIME * 4.0) * 0.18 * VERTEX.x; }
void fragment() { ALBEDO = color.rgb; ROUGHNESS = 0.8; }"""
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.32, 0.22, 0.13)
	for i in FAR_FLAGS.size():
		var base: Vector3 = porch * FAR_FLAGS[i]
		var pole := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.07
		cm.bottom_radius = 0.11
		cm.height = 13.0
		pole.mesh = cm
		pole.material_override = pole_mat
		pole.position = base + Vector3(0.0, 6.5, 0.0)
		root.add_child(pole)
		var flag := MeshInstance3D.new()
		flag.name = "FarFlag%d" % i
		var qm := QuadMesh.new()
		qm.size = Vector2(3.2, 1.5)
		qm.subdivide_width = 8
		qm.center_offset = Vector3(1.6, 0.0, 0.0)
		flag.mesh = qm
		var fm2 := ShaderMaterial.new()
		fm2.shader = flag_sh
		fm2.set_shader_parameter("color", Color(0.85, 0.62, 0.12) if i % 2 == 0 else Color(0.62, 0.1, 0.08))
		flag.material_override = fm2
		flag.position = base + Vector3(0.0, 12.0, 0.0)
		flag.rotation.y = ROAD_YAW + PI * 0.5
		root.add_child(flag)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.82, 0.5)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.72, 0.35)
	glow.emission_energy_multiplier = 3.0
	for li in FAR_LAMPS.size():
		var base: Vector3 = porch * FAR_LAMPS[li]
		var post := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 0.06
		cm2.bottom_radius = 0.09
		cm2.height = 4.6
		post.mesh = cm2
		post.material_override = pole_mat
		post.position = base + Vector3(0.0, 2.3, 0.0)
		root.add_child(post)
		var globe := MeshInstance3D.new()
		globe.name = "FarLamp%d" % li
		var sm := SphereMesh.new()
		sm.radius = 0.32
		sm.height = 0.64
		globe.mesh = sm
		globe.material_override = glow
		globe.position = base + Vector3(0.0, 4.75, 0.0)
		root.add_child(globe)


## The carriage road: whitewashed kerb stones along both edges, iron lamp posts lining the last stretch to the gate, stone milestones,
## and the open ground's scrub and weathered stones kept well off the way.
func _road_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 881
	var rock: StandardMaterial3D = Ep2Pbr.make("stone_rustic", Color(0.47, 0.38, 0.30), 1.6) if Ep2Pbr.available() else _plain(Color(0.47, 0.38, 0.30), 0.95)
	if Ep2Slice.due(): await Ep2Slice.next()
	var scrub: StandardMaterial3D = _plain(Color(0.42, 0.44, 0.26), 0.95)
	var stones := MultiMesh.new()
	stones.transform_format = MultiMesh.TRANSFORM_3D
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 10
	sm.rings = 6
	stones.mesh = sm
	var stone_xf: Array = []
	for i in 90:
		var s: float = rng.randf_range(-20.0, ARRIVE_S + 60.0)
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var d: float = side * rng.randf_range(ROCK_CLEAR, 70.0)
		if absf(s - SPOOK_S) < 8.0 and absf(d - 9.0) < 6.0:
			continue                              # keep the carcass clear
		var p: Vector3 = at(s, d)
		var on_trail: bool = Ep2LakeRoad.trail_dist(to_trail(p)) < 8.0 or _on_cart_way(p, 3.0)
		if rng.randf() < 0.45:
			var size: float = rng.randf_range(0.4, 1.8)
			var rot: float = rng.randf() * TAU
			if not on_trail:
				# a weathered stone half sunk in the ground, never a block
				var b := Basis(Vector3.UP, rot).scaled(Vector3(size * 1.3, size * 0.55, size))
				stone_xf.append(Transform3D(b, p + Vector3(0, size * 0.12, 0)))
		else:
			var r: float = rng.randf_range(0.35, 0.8)
			if not on_trail:
				_sphere(r, p + Vector3(0, 0.3, 0), scrub, _visuals, 0.6)
	stones.instance_count = stone_xf.size()
	for i in stone_xf.size():
		stones.set_instance_transform(i, stone_xf[i])
	var field := MultiMeshInstance3D.new()
	field.name = "FieldStones"
	field.multimesh = stones
	field.material_override = rock
	_visuals.add_child(field)
	if Ep2Slice.due(): await Ep2Slice.next()
	_kerbs()
	if Ep2Slice.due(): await Ep2Slice.next()
	_lamps()
	if Ep2Slice.due(): await Ep2Slice.next()
	var mile: StandardMaterial3D = _plain(Color(0.78, 0.74, 0.66), 0.9)
	for s in [30.0, 90.0, 180.0, 290.0]:
		var post := MeshInstance3D.new()
		post.name = "Milestone%d" % int(s)
		var cm := CapsuleMesh.new()
		cm.radius = 0.2
		cm.height = 1.2
		post.mesh = cm
		post.material_override = mile
		post.scale = Vector3(1.0, 1.0, 0.6)
		post.position = at(s, ROAD_HALF + 1.0) + Vector3(0, 0.35, 0)
		post.rotation.y = ROAD_YAW
		_visuals.add_child(post)


## `p` is where the undertaker's cart passes off this road: round the claim office, and on to the cemetery.
func _on_cart_way(p: Vector3, half: float) -> bool:
	var down: float = road_s(p)
	if absf(p.dot(_right)) < ROAD_HALF or absf(p.dot(_right)) > CORRIDOR * 2.5 or down < 92.0 or (down > 172.0 and down < 280.0):
		return false
	var q: Vector3 = to_trail(p) + Ep2LakeRoad.ORIGIN
	var s: float = Ep2BurialDetail.nearest_s(q)
	return Vector2(Ep2BurialDetail.at(s).x - q.x, Ep2BurialDetail.at(s).z - q.z).length() < half


## Whitewashed kerb stones along both edges of the carriage way, clear of the fork, the claim wagon's turn and the gate.
func _kerbs() -> void:
	var white: StandardMaterial3D = _plain(Color(0.86, 0.83, 0.76), 0.85)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 8
	m.rings = 4
	mm.mesh = m
	var xf: Array = []
	var s: float = 10.0
	while s < ARRIVE_S - 3.0:
		if absf(s - CLAIM_S - 4.0) > 11.0:
			for side in [-1.0, 1.0]:
				var p: Vector3 = at(s, side * KERB_D)
				if Ep2LakeRoad.trail_dist(to_trail(p)) < 6.0 or _on_cart_way(p, 3.2):
					continue
				xf.append(Transform3D(Basis(Vector3.UP, ROAD_YAW).scaled(Vector3(0.46, 0.3, 0.62)), p + Vector3(0, 0.06, 0)))
		s += KERB_EVERY
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var kerb := MultiMeshInstance3D.new()
	kerb.name = "KerbStones"
	kerb.multimesh = mm
	kerb.material_override = white
	_visuals.add_child(kerb)


## Iron lamp posts in pairs on the last stretch to the gate: the way in to the grounds is lit.
func _lamps() -> void:
	var iron: StandardMaterial3D = _plain(Color(0.12, 0.11, 0.1), 0.6)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.84, 0.55)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.7, 0.34)
	glow.emission_energy_multiplier = 2.4
	var root := Node3D.new()
	root.name = "RoadLamps"
	_visuals.add_child(root)
	var s: float = LAMP_FROM_S
	while s <= ARRIVE_S - 8.0:
		for side in [-1.0, 1.0]:
			if absf(s - SPOOK_S) < 6.0 and side > 0.0:
				continue                              # the carcass's side of the road
			var base: Vector3 = at(s, side * LAMP_D)
			var post := MeshInstance3D.new()
			post.name = "LampPost%d" % root.get_child_count()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.045
			cm.bottom_radius = 0.07
			cm.height = 3.4
			post.mesh = cm
			post.material_override = iron
			post.position = base + Vector3(0, 1.7, 0)
			root.add_child(post)
			var foot := MeshInstance3D.new()
			var fm := CylinderMesh.new()
			fm.top_radius = 0.1
			fm.bottom_radius = 0.16
			fm.height = 0.4
			foot.mesh = fm
			foot.material_override = iron
			foot.position = base + Vector3(0, 0.2, 0)
			root.add_child(foot)
			var cap := MeshInstance3D.new()
			var capm := CylinderMesh.new()
			capm.top_radius = 0.02
			capm.bottom_radius = 0.16
			capm.height = 0.14
			cap.mesh = capm
			cap.material_override = iron
			cap.position = base + Vector3(0, 3.72, 0)
			root.add_child(cap)
			var lamp := MeshInstance3D.new()
			lamp.name = "RoadLamp%d" % root.get_child_count()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.13
			lm.bottom_radius = 0.1
			lm.height = 0.3
			lamp.mesh = lm
			lamp.material_override = glow
			lamp.position = base + Vector3(0, 3.5, 0)
			root.add_child(lamp)
		s += LAMP_EVERY


## Two small oaks in dressed stone beds, one over each certificate man at the claim wagon: shade that marks their standing.
func _build_shade_trees() -> void:
	if not shade_trees.is_empty() or not Ep2Extras.has(Ep2AuctionHouse.OAK):
		return
	var stone: StandardMaterial3D = Ep2Pbr.make("stone_rustic", Color(0.66, 0.6, 0.52), 1.0) if Ep2Pbr.available() else _plain(Color(0.66, 0.6, 0.52), 0.9)
	var soil: StandardMaterial3D = _plain(Color(0.24, 0.17, 0.11), 1.0)
	for row in SHADE_TREES:
		if Ep2Slice.due(): await Ep2Slice.next()
		var spot: Vector3 = at(float(row[0]), float(row[1]))
		var kind: GDScript = load(Ep2AuctionHouse.OAK)
		if Ep2Slice.due(): await Ep2Slice.next()
		var tree: Node3D = kind.new()
		tree.name = "ShadeTree%d" % shade_trees.size()
		tree.set("with_apples", false)
		_visuals.add_child(tree)
		tree.position = spot
		tree.rotation.y = float(int(row[2]) % 628) / 100.0
		await tree.call("build", int(row[2]), SHADE_TREE_SIZE)
		var bed := MeshInstance3D.new()
		bed.name = "Bed"
		var tm := TorusMesh.new()
		tm.inner_radius = 0.95
		tm.outer_radius = 1.25
		tm.rings = 24
		tm.ring_segments = 8
		bed.mesh = tm
		bed.material_override = stone
		bed.scale = Vector3(1.0, 0.9, 1.0)
		bed.position = Vector3(0, 0.08, 0)
		tree.add_child(bed)
		var earth := MeshInstance3D.new()
		earth.name = "Earth"
		var em := CylinderMesh.new()
		em.top_radius = 1.0
		em.bottom_radius = 1.0
		em.height = 0.06
		earth.mesh = em
		earth.material_override = soil
		earth.position = Vector3(0, 0.03, 0)
		tree.add_child(earth)
		shade_trees.append(tree)


## `p` (road s, d) pushed out of the shade trees' trunks and stone beds.
func _tree_push(s: float, d: float) -> Vector2:
	for row in SHADE_TREES:
		var off := Vector2(s - float(row[0]), d - float(row[1]))
		var r: float = 1.25 + SHADE_TRUNK_PAD
		if off.length() < r:
			var dir: Vector2 = off.normalized() if off.length() > 0.001 else Vector2(-1.0, 0.0)
			var q: Vector2 = Vector2(float(row[0]), float(row[1])) + dir * r
			s = q.x
			d = q.y
	return Vector2(s, d)


## The farmer Inferno drove past, with his own donkey and cart, before this room is built. Without him (a save loaded here) the wagon step
## builds the same man.
func receive_farmer(cart: Ep2RoadCart) -> void:
	if cart != null:
		_farmer = cart


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_farmer) and _farmer.get_parent() == null:
		_farmer.free()


func _build_wagon() -> void:
	if is_instance_valid(_farmer):
		_cart = _farmer
		_farmer = null
		_visuals.add_child(_cart)
	else:
		_cart = Ep2RoadCart.new()
		_visuals.add_child(_cart)
		await _cart.build(WoodsQuadChamber.CART_MODEL, WoodsQuadChamber.CART_SCALE)
	_cart.name = "ClaimWagon"
	_wagon = _cart
	_cart.set_parked(true)
	_place_cart()
	for side in CLAIM_PANELS:
		if Ep2Slice.due(): await Ep2Slice.next()
		var board: Node3D = Ep2PaintedSign.board("CLAIMOFFICE", CLAIM_BOARD_W, false, 0.5, CLAIM_POST)
		if board == null:
			break
		board.name = "ClaimBoard_" + str(side["name"])
		board.transform = claim_board_xform(side)
		_cart.add_child(board)
		_hang_lantern(side)


## M6: a small iron lantern on a bracket standing out from the placard's top edge (above the lettering, never over it), lighting the face.
func _hang_lantern(side: Dictionary) -> void:
	var out: Vector3 = side["out"]
	var base: Vector3 = side["at"] as Vector3
	var top: float = CLAIM_BOARD_BOTTOM + CLAIM_BOARD_W * 480.0 / 1024.0
	var iron: StandardMaterial3D = _plain(Color(0.14, 0.13, 0.12))
	var arm := MeshInstance3D.new()
	arm.name = "LanternArm_" + str(side["name"])
	var am := BoxMesh.new()
	am.size = Vector3(0.03, 0.03, 0.03) + out.abs() * 0.5
	arm.mesh = am
	arm.material_override = iron
	arm.position = base + out * 0.25 + Vector3(0, top + 0.12, 0)
	_cart.add_child(arm)
	var lamp_at: Vector3 = base + out * 0.46 + Vector3(0, top + 0.12 - 0.17, 0)
	var cap := MeshInstance3D.new()
	cap.name = "LanternCap_" + str(side["name"])
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.08
	cm.height = 0.07
	cap.mesh = cm
	cap.material_override = iron
	cap.position = lamp_at + Vector3(0, 0.13, 0)
	_cart.add_child(cap)
	var lamp := MeshInstance3D.new()
	lamp.name = "Lantern_" + str(side["name"])
	var lm := CylinderMesh.new()
	lm.top_radius = 0.06
	lm.bottom_radius = 0.06
	lm.height = 0.18
	lamp.mesh = lm
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.55, 0.36, 0.14)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.62, 0.26)
	glow.emission_energy_multiplier = 0.9
	lamp.material_override = glow
	lamp.position = lamp_at
	_cart.add_child(lamp)
	var light := OmniLight3D.new()
	light.name = "LanternLight_" + str(side["name"])
	light.light_color = Color(1.0, 0.74, 0.42)
	light.light_energy = 1.4
	light.omni_range = 4.0
	light.position = lamp_at + out * 0.3
	_cart.add_child(light)


## M6: where the placards stand, in the road cart's own frame (nose +Z, the cart body behind the driver's seat at z ~-1.3; its side rails
## at x +-0.88, rail top y 1.44 - measured from extras/road_cart/cart.glb). Each board's bottom edge sits on the rail outside the planks, its
## width along the body (clear of the wheels below and of the driver, who sits at z -0.77 on the centre line).
const CLAIM_PANELS := [
	{"name": "A", "at": Vector3(0.93, 0.0, -1.35), "out": Vector3(1, 0, 0)},
	{"name": "B", "at": Vector3(-0.93, 0.0, -1.35), "out": Vector3(-1, 0, 0)},
]
const CLAIM_BOARD_W := 2.45           # the placard: 2.45 x 1.15 m (sign_CLAIMOFFICE.png is 1024 x 480), CLAIM OFFICE capitals ~0.2 m tall
const CLAIM_BOARD_BOTTOM := 1.38      # just under the rail top, nailed to it
const CLAIM_POST := 0.45              # its two posts run down the outside of the side planks


## Where a CLAIM OFFICE placard stands on the cart (cart-local): upright, its painted face looking out, its width along the cart.
static func claim_board_xform(side: Dictionary) -> Transform3D:
	var out: Vector3 = side["out"]
	var x: Vector3 = Vector3.UP.cross(out).normalized()
	var h: float = CLAIM_BOARD_W * 480.0 / 1024.0
	var origin: Vector3 = (side["at"] as Vector3) + Vector3(0, CLAIM_BOARD_BOTTOM + h * 0.5, 0)
	return Transform3D(Basis(x, Vector3.UP, out), origin)


## M6: the cart's planned path, `m` metres in: a quarter arc from across the road (nose to the left, -d) round to up the road (+s), away from
## Lil Blunt who waits short of it, then straight on to the verge. Returns [origin, heading]; the heading is always the path's tangent.
func cart_pose(m: float) -> Array:
	var arc: float = CART_TURN_R * PI * 0.5
	if m <= arc:
		var phi: float = m / CART_TURN_R
		return [at(CLAIM_S + CART_TURN_R * (1.0 - cos(phi)), WAGON_D - CART_TURN_R * sin(phi)), -_right * cos(phi) + _forward * sin(phi)]
	return [at(CLAIM_S + CART_TURN_R + (m - arc), WAGON_D - CART_TURN_R), _forward]


func cart_path_length() -> float:
	return CART_TURN_R * PI * 0.5 + CART_STRAIGHT


func _place_cart() -> void:
	if _cart == null:
		return
	var pose: Array = cart_pose(_cart_path)
	var h: Vector3 = pose[1]
	_cart.position = pose[0]
	_cart.rotation = Vector3(0.0, atan2(h.x, h.z), 0.0)


## The point `p` pushed out of the cart's solid footprint at path position `m` (padded by `pad`), or `p` itself when it is clear.
func cart_push(p: Vector3, m: float, pad: float) -> Vector3:
	var pose: Array = cart_pose(m)
	var h: Vector3 = pose[1]
	var side := Vector3(h.z, 0.0, -h.x)
	var c: Vector3 = (pose[0] as Vector3) + h * CART_MID_Z
	var rel := Vector3(p.x - c.x, 0.0, p.z - c.z)
	var a: float = rel.dot(h)
	var b: float = rel.dot(side)
	var ea: float = CART_HALF.x + pad
	var eb: float = CART_HALF.y + pad
	if absf(a) >= ea or absf(b) >= eb:
		return p
	if ea - absf(a) < eb - absf(b):
		a = signf(a if a != 0.0 else 1.0) * ea
	else:
		b = signf(b if b != 0.0 else 1.0) * eb
	var q: Vector3 = c + h * a + side * b
	return Vector3(q.x, p.y, q.z)


## Would the cart, a step further on, run into Lil Blunt's horse or a standing person? Then it waits (a driver stops for a man in the road).
func _cart_way_blocked(step: float) -> bool:
	var ahead: float = minf(_cart_path + step + 0.6, cart_path_length())
	var who: Array = [_player_pos]
	for folk in [_clerk, _claimant]:
		if folk != null and not _down.has(folk.name):
			who.append(folk.position)
	for p in who:
		var q: Vector3 = p as Vector3
		if cart_push(q, ahead, 0.5).distance_to(q) > 0.001:
			return true
	return false


func _tick_cart(delta: float) -> void:
	if _cart == null:
		return
	var travelled: float = 0.0
	match cart_move:
		CartMove.BLOCKING:
			if _claim_done:
				cart_move = CartMove.CLEARING_WAIT
				_cart_t = 0.0
				_cart.greet()
		CartMove.CLEARING_WAIT:
			_cart_t += delta
			if _cart_t >= CART_WAIT_S:
				cart_move = CartMove.PULLING_OUT
				_cart.set_parked(false)
		CartMove.PULLING_OUT:
			var step: float = minf(CART_SPEED * delta, cart_path_length() - _cart_path)
			if not _cart_way_blocked(step):
				travelled = step
				_cart_path += step
				_place_cart()
			if _cart_path >= cart_path_length() - 0.0001:
				cart_move = CartMove.PARKED
				_cart.set_parked(true)
	_cart.advance_motion(delta, travelled)


func _build_people() -> void:
	if guards.size() < GATE_GUARDS.size() + 1:
		var before := guards.size()
		await _build_guards()
		if guards.size() > before:
			return
	var clerk_model: String = clerk_model_path()
	if _clerk == null and Ep2Extras.has(clerk_model):
		await Ep2Slice.warm(clerk_model)
		_clerk = _person("ClaimClerk", clerk_model, at(CLAIM_S - 2.6, -2.2))
		return
	if _claimant == null and Ep2Extras.has(officer_model_path()):
		await Ep2Slice.warm(officer_model_path())
		_claimant = _person("CertificateOfficer", officer_model_path(), at(CLAIM_S + 0.5, OFFICER_D))
		_claimant.hold_clip("Idle")


func _drop_guard(g: Ep2TownFolk) -> void:
	_down[g.name] = true
	var hold: Node = g.get_node_or_null("Plays")
	var gun: Node3D = g.find_child("GoldenThompson", true, false) as Node3D
	if hold != null:
		hold.queue_free()
	if gun != null:
		var at_ground: Vector3 = g.global_position + g.global_basis.x * 0.7 + Vector3(0, 0.05, 0)
		gun.get_parent().remove_child(gun)
		_visuals.add_child(gun)
		gun.global_transform = Transform3D(Basis(Vector3.UP, g.rotation.y + 1.2) * Basis(Vector3.FORWARD, PI * 0.5), at_ground)
	g.fall_dead()
	person_died.emit("road_" + g.name, g, false)


func _build_guards() -> void:
	var spots: Array = []
	for row in GATE_GUARDS:
		spots.append([str(row[0]), str(row[1]), at(GATE_GUARD_S, float(row[2])), at(GATE_TALK_S)])
	spots.append([str(DOOR_GUARD[0]), str(DOOR_GUARD[1]), from_house(DOOR_GUARD[2]), from_house(Vector3(0, 0, -20))])
	for sp in spots.slice(guards.size(), guards.size() + 1):
		var path: String = Ep2AuctionHouse.PEOPLE + str(sp[1]) + ".glb"
		if not Ep2Extras.has(path):
			continue
		await Ep2Slice.warm(path)
		var g: Ep2TownFolk = _person(str(sp[0]), path, sp[2])
		g.face_point(sp[3])
		g.rotation.y = g.facing
		g.turn_rate = 2.5                              # a guard's turn, not a whip
		g.set_meta("hammer_man", true)                 # one of Hammer's crew in disguise (the heist and the tests read it)
		guards.append(g)


## The heist film takes the screen the moment he steps through the hall's doors (once it has arrived; until then the visit plays in the
## engine as it always has).
func _tick_film(delta: float) -> void:
	_film_fade = maxf(0.0, _film_fade - delta)
	if (_film == null or _house.stage_more(FILM_STAGE_MS)) and film_played and _chase_t < 0.0:
		_ready_gang(FILM_STAGE_MS)
	if _film != null or film_played or not _house.built or _house.phase != "":
		return
	var p: Vector3 = to_house(_player_pos)
	if not (_house.inside(p) and p.z > Ep2AuctionHouse.Z0 + Ep2HeistFilm.STEP_IN):
		return
	var fp: String = Ep2HeistFilm.path()
	if fp == "" and Ep2HeistFilm.pending() and _film_wait < Ep2HeistFilm.WAIT_MAX:
		_film_wait += delta
		return
	film_played = true
	_house.film_owed = false
	if fp == "":
		print("[VIDEO] heist film: MISSED, not downloaded after %.0f s in the hall; the robbery plays in the engine" % _film_wait)
		return
	var f := Ep2VideoFilm.new()
	f.name = "HeistFilm"
	if not Ep2HeistFilm.prepare(f, fp):
		f.free()
		return
	if Ep2Extras.has(HEIST_SONG):
		f.continue_track = HEIST_SONG
		f.song_video_offset = Ep2HeistFilm.SONG_AT
		f.music_fade = 1.2
	f.hold_picture = true                             # the hall is drawn once behind the film's end before he sees it
	f.defer_song = true
	add_child(f)
	f.finished.connect(_on_heist_film_finished)
	draw_world(false)
	f.start()
	_film = f
	_house.film_heist(hammer_men(), true)


## The film covers the whole screen, so the 3D world behind it is not drawn while it plays: the video decoder gets that time.
func draw_world(on: bool) -> void:
	if is_inside_tree():
		get_viewport().disable_3d = not on


func _exit_tree() -> void:
	if _film != null:
		draw_world(true)


## The film is here or on its way and has not played: the hall keeps the robbery for it.
func film_owed() -> bool:
	return not film_played and (Ep2HeistFilm.path() != "" or Ep2HeistFilm.pending())


## Hammer's men who stood guard outside (the gate pair and the man at the door), still on their feet.
func hammer_men() -> Array:
	return guards.filter(func(g: Ep2TownFolk) -> bool: return not _down.has(g.name) and not g.dead)


## The film is over (or skipped) and its last picture (or black) holds the screen: the hall as he will see it is drawn into a tiny
## hidden view first, a few shader looks a frame, so the picture lifts on a hall that already runs.
func _on_heist_film_finished() -> void:
	var f: Ep2VideoFilm = _film
	if f != null and Ep2LookWarm.wanted():
		_house.finish_staging()
		_ready_gang(1.0e6)
		_stand_before_block()
		await get_tree().process_frame                 # the camera takes his new place
		await _draw_hall_behind_film(f)
		if not is_instance_valid(f) or _film != f:
			return                                      # the road started over meanwhile
		f.start_song()
	_on_heist_film_done()


func _draw_hall_behind_film(f: Ep2VideoFilm) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(64, 36)
	vp.world_3d = get_viewport().find_world_3d()
	vp.positional_shadow_atlas_size = get_viewport().positional_shadow_atlas_size
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.global_transform = _camera.global_transform
	cam.fov = _camera.fov
	cam.near = _camera.near
	cam.far = _camera.far
	var looks := Ep2LookWarm.new()
	looks.begin(self)
	looks.aim(_camera)
	var total: int = looks.waiting()
	var share: int = ceili(float(total) / float(FILM_LOOK_FRAMES))
	var until: int = Time.get_ticks_msec() + FILM_LOOKS_LIMIT_MS
	while looks.waiting() > 0 and is_inside_tree() and is_instance_valid(f) and Time.get_ticks_msec() < until:
		for i in maxi(share, looks.next_batch()):
			looks.reveal()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		f.show_wait(1.0 - float(looks.waiting()) / float(total))
		await get_tree().process_frame
	looks.finish()
	vp.queue_free()


## On the aisle in front of the block looking at Renegade, as the film's last shot does.
func _stand_before_block() -> void:
	var e: Vector3 = from_house(Ep2HeistAftermath.RESUME_EYE * Vector3(1, 0, 1))
	var t: Vector3 = from_house(Ep2AuctionHouse.RENEGADE_MARK + Vector3(0, 1.45, 0))
	_player_pos = e
	_look_yaw = atan2(t.x - e.x, t.z - e.z)
	_look_pitch = atan2(t.y - 1.6, Vector2(t.x - e.x, t.z - e.z).length())


## The film lets go of the screen and the gang's carriages pull out.
func _on_heist_film_done() -> void:
	draw_world(true)
	_stand_before_block()
	_film_fade = FILM_FADE
	if _film != null:
		_heist_song_on = _film.continue_track != ""
		if _heist_song_on:
			_hall_score_on = false
		_film.release(FILM_FADE)
	_film = null
	_house.film_done()
	print("[EP2] heist film done: resumed in front of the block, the gang boarding the royal carriages")


## The gang has driven off for the train after the film: the ground along their track is open for the chase.
func chase_open() -> bool:
	return _house != null and _house.built and _house.aftermath != null and _house.aftermath.staged \
		and _house.aftermath.getaway != null and _house.aftermath.getaway.released


## Hammer's mounted gang is got ready a little a frame, behind the film and while he walks out to his horse.
func _ready_gang(budget_ms: float) -> bool:
	if _house == null or _house.aftermath == null or not _house.aftermath.staged or _house.aftermath.getaway == null \
			or _house.aftermath.getaway.carriages.is_empty():
		return false
	if _elite == null:
		_elite = EliteRide.new()
		_elite.struck.connect(_chase_shot.bind(true))
		_elite.missed.connect(_chase_shot.bind(false))
		_elite.dropped.connect(_on_rider_shot)
		_elite.fell.connect(_on_rider_fell)
		_elite.lies.connect(func(id: String, man: Ep2TownFolk) -> void: person_died.emit("road_" + id, man, false))
		_house.add_child(_elite)
	_elite.coaches = _house.aftermath.getaway.carriages
	return _elite.prepare(_elite.coaches[0].path, budget_ms)


func _on_rider_shot(man: Ep2TownFolk, at_h: Vector3, dir_h: Vector3) -> void:
	Ep2BloodFx.wound(_visuals, man, from_house(at_h), from_house(at_h + dir_h) - from_house(at_h), 1.0, "round", false)


func _on_rider_fell(at_h: Vector3) -> void:
	var dust := CPUParticles3D.new()
	dust.one_shot = true
	dust.explosiveness = 0.9
	dust.amount = 9
	dust.lifetime = 0.9
	dust.direction = Vector3.UP
	dust.spread = 75.0
	dust.initial_velocity_min = 0.6
	dust.initial_velocity_max = 1.8
	dust.gravity = Vector3(0, -0.8, 0)
	dust.scale_amount_min = 0.35
	dust.scale_amount_max = 0.8
	dust.color = Color(0.40, 0.24, 0.16, 0.30)
	var quad := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.albedo_texture = dust_puff()
	quad.material = mat
	dust.mesh = quad
	_visuals.add_child(dust)
	dust.position = from_house(Vector3(at_h.x, 0.25, at_h.z))
	dust.emitting = true
	dust.finished.connect(dust.queue_free)
	if not ResourceLoader.exists(Ep2Stampede.HIT_FALLBACK):
		return
	var thud := AudioStreamPlayer3D.new()
	thud.stream = load(Ep2Stampede.HIT_FALLBACK)
	thud.bus = "SFX"
	thud.unit_size = 14.0
	_visuals.add_child(thud)
	thud.position = from_house(at_h)
	thud.finished.connect(thud.queue_free)
	if thud.is_inside_tree():
		thud.play()


## Rich and Utah, when they are in the game at all.
func partners() -> Node3D:
	return _elite.partners if _elite != null and _elite.partners != null and _elite.partners.ready_to_come() else null


## They ride in from the moment the gang has left the hall, wherever he is, and wait for him by the rail.
func _tick_partners(delta: float) -> void:
	if partners() == null or _chase_t >= 0.0 or not _house.aftermath.released:
		return
	var here: Vector3 = to_house(_player_pos)
	var look: Vector3 = to_house(_player_pos + Vector3(sin(_look_yaw), 0.0, cos(_look_yaw))) - here
	partners().arrive(self, here, look, not _house.inside(here), delta)


## He may mount up once he has told them what happened. They may still be on their way to him, or not in this build.
func _partners_told() -> bool:
	if not Ep2Extras.has(Ep2Extras.RICH) or not Ep2Extras.has(Ep2Extras.UTAH):
		return true
	return _elite != null and _elite.partners != null and _elite._ready_to_ride and _elite.partners.told()


## The fact is kept and the save stands here from now on.
func _partners_join() -> void:
	armory.mark_partners_joined()
	var n: Node = get_parent()
	while n != null and not n.has_method("capture_section_checkpoint"):
		n = n.get_parent()
	if n != null:
		n.call("capture_section_checkpoint")


## Back in the saddle at the hitching rail for the chase.
func _remount() -> void:
	if _chase_t >= 0.0:
		return
	_hitched = false
	_mounted = true
	_dismount_t = -1.0
	walk_speed = CHASE_RIDE_SPEED
	eye_height = MOUNTED_EYE
	_horse.visible = true
	_place_horse(_player_pos, _look_yaw)
	_hud.objective = "After Jack Hammer!"
	_chase_t = 0.0
	_heist_song_on = false
	_hall_score_on = false
	Ep2SectionMusic.enter(self, WoodsQuadChamber.MUSIC, WoodsQuadChamber.QUAD_MUSIC_FADE)
	_ready_gang(1.0e6)
	_health = HEARTS
	_heart_worn = 0.0
	_elite.begin()


## A round of the gang's on the ride. Without Renegade's coat on him they only ever shoot past him.
func _chase_shot(muzzle: Vector3, on_him: bool) -> void:
	var from: Vector3 = from_house(muzzle)
	if not on_him or not armory.gold_coat:
		react_near_miss(from)
		return
	chase_hits += 1
	_health -= _bullet_hearts()
	react_to_hit("coat", from)
	if _health <= 0:
		if _auto_bud_revive():
			_health = HEARTS
			_heart_worn = 0.0
		else:
			_health = 1                          # worn to a thread, the coat still keeps him in the saddle as far as the train
			_heart_worn = 0.95


func get_health() -> int:
	return _health


func _shows_health() -> bool:
	return _chase_t >= 0.0 and not _chase_done


func _heal_full() -> bool:
	if not _shows_health() or (_health >= HEARTS and _heart_worn < 0.001):
		return false
	_health = HEARTS
	_heart_worn = 0.0
	return true


## The horse sets off along the gang's track by itself, round the hall, and holds back from a carriage still in front of it.
func _ride_after_gang(delta: float) -> void:
	var gang: Ep2HeistGetaway = _house.aftermath.getaway
	var here: Vector3 = to_house(_player_pos) * Vector3(1, 0, 1)
	var track: Curve3D = gang.carriages[0].path
	var to: Vector3 = from_house(track.sample_baked(track.get_closest_offset(here) + CHASE_LEAD)) - _player_pos
	_look_yaw = lerp_angle(_look_yaw, atan2(to.x, to.z), clampf(delta * 4.0, 0.0, 1.0))
	_look_pitch = lerpf(_look_pitch, 0.0, clampf(delta * 3.0, 0.0, 1.0))
	var gap: float = INF
	for c in gang.carriages:
		if c.gone:
			continue                                   # a carriage already parked at the station does not hold him back: he rides round it
		gap = minf(gap, _player_pos.distance_to((c.rig as Node3D).global_position))
	var pace: float = CHASE_RIDE_SPEED * smoothstep(0.0, 0.8, _chase_t) * smoothstep(6.0, 12.0, gap)
	pace *= lerpf(PULL_UP_PACE, 1.0, smoothstep(PULL_UP.y, PULL_UP.x, here.distance_to(Ep2HeistGetaway.STATION)))
	var step: Vector3 = Vector3(sin(_look_yaw), 0.0, cos(_look_yaw)) * pace * delta
	var next: Vector3 = _collide(_player_pos + step)
	var moved: float = Vector2(next.x - _player_pos.x, next.z - _player_pos.z).length()
	if moved < step.length() * 0.6 and step.length() > 0.0005:
		# something in the way (the hall's east landing, a post): lean round it on whichever side is open, never stop dead
		var best: Vector3 = next
		var best_d: float = moved
		for turn: float in [0.35, -0.35, 0.65, -0.65, 0.95, -0.95, 1.3, -1.3]:
			var side: Vector3 = Vector3(sin(_look_yaw + turn), 0.0, cos(_look_yaw + turn)) * step.length()
			var cand: Vector3 = _collide(_player_pos + side)
			var cd: float = Vector2(cand.x - _player_pos.x, cand.z - _player_pos.z).length()
			if cd > best_d + 0.002:
				best = cand
				best_d = cd
		next = best
	_player_pos.x = next.x
	_player_pos.z = next.z
	eye_height = MOUNTED_EYE + 0.05 * sin(_chase_t * 19.0)


## In the saddle after the gang the horse has the lead: his own steps are off.
func _move_player(delta: float) -> void:
	if _chase_t < 0.0:
		super(delta)


func _can_remount() -> bool:
	return chase_open() and _hitched and _partners_told() and _horse != null and not _house.inside(to_house(_player_pos)) \
		and Vector2(_horse.position.x - _player_pos.x, _horse.position.z - _player_pos.z).length() < REMOUNT_REACH


## The episode ends as he sets off after the gang; without a horse to mount, it ends when he reaches their train on foot.
func _tick_chase(delta: float) -> void:
	if not chase_open() or _chase_done:
		return
	if _chase_t >= 0.0:
		_chase_t += delta
		if _elite != null:
			_elite.hold_fire = not armory.gold_coat
			_elite.advance(to_house(_player_pos), delta)
			if partners() != null and partners().join(self, delta):
				_partners_join()
	if _chase_t >= CHASE_END_S or _house.aftermath.getaway.at_train(to_house(_player_pos)):
		_chase_done = true
		_resolve({"end_session": true, "auction_arrived": true, "auction_seen": true, "jack_fled": true, "chase_begun": true,
			"road_mounted": _mounted, "claim_talked": _claim_line >= CLAIM_LINES.size() and not _down.has("clerk"),
			"spooked": _spooked, "companion": ""})


func has_player_control() -> bool:
	return super() and _film == null


## The guards hail him at the arch (once), each line his own recorded take, said by the man whose voice it is. M8: he is held at the
## arch until the last take has finished (GateTalk above).
func _tick_guards(delta: float, s: float) -> void:
	for g in guards:
		var gf: Ep2TownFolk = g
		if gf.has_meta("aboard"):
			continue                                   # riding off with Hammer: the getaway places him
		if not _down.has(gf.name) and _player_pos.distance_to(gf.position) < 30.0:
			gf.face_point(_player_pos)
		gf.step(delta)
	var prev: float = _gate_prev_s
	_gate_prev_s = s
	if gate_talk == GateTalk.RELEASED:
		return
	if guards.size() < GATE_GUARDS.size():
		return                                         # the guards are not built yet (their GLBs stream): nothing to hold for
	if not _gate_any_standing():
		_gate_release()
		return
	match gate_talk:
		GateTalk.APPROACH:
			if prev == -INF and s > GATE_HALT_S + 0.5:
				_gate_release()                        # he starts past the arch (a run loaded at the grounds): no hail, no pull back
				return
			# ease the horse (or his walk) down over the last GATE_SLOW_M before the line, never a snap stop
			if s > GATE_HALT_S - GATE_SLOW_M:
				if _gate_walk < 0.0:
					_gate_walk = walk_speed
				walk_speed = _gate_walk * maxf(0.12, clampf((GATE_HALT_S - s) / GATE_SLOW_M, 0.0, 1.0))
			elif _gate_walk >= 0.0:
				walk_speed = _gate_walk                # he turned back before the line: his own speed again
				_gate_walk = -1.0
			if s >= GATE_HALT_S - 0.05:
				gate_talk = GateTalk.HALTED
				walk_speed = 0.0
		GateTalk.HALTED:
			gate_talk = GateTalk.TALKING
			walk_speed = 0.0
			_gate_line = -1
			_next_gate_line()
		GateTalk.TALKING:
			walk_speed = 0.0
			if _gate_take_done:
				_gate_wait -= delta
				if _gate_wait <= 0.0:
					_next_gate_line()
			elif _gate_t > 0.0:
				# a line with no take (voice pack not here yet): its reading time. A voiced line moves on at its take's `finished`;
				# _gate_t is then only the safety net (take + GATE_SAFETY_S) so muted / blocked audio can never hold him at the arch
				_gate_t -= delta
				if _gate_t <= 0.0:
					_gate_take_done = true
					_gate_wait = 0.0
	# the hold: until RELEASED he cannot cross the line (a bolt, a shove or one frame of speed included). A jump of more than GATE_JUMP_M
	# in one frame is a hand-over or a placed start, not riding: the talk still plays, but nobody is dragged back across the grounds.
	if gate_talk != GateTalk.RELEASED and s > GATE_HALT_S and prev <= GATE_HALT_S + 0.5 and s - prev < GATE_JUMP_M:
		_player_pos -= _forward * (s - GATE_HALT_S)


func _gate_any_standing() -> bool:
	for row in GATE_GUARDS:
		if not _down.has(str(row[0])):
			return true
	return false


func _gate_release() -> void:
	gate_talk = GateTalk.RELEASED
	if _gate_walk >= 0.0:
		walk_speed = _gate_walk
	elif walk_speed <= 0.0:
		walk_speed = MOUNTED_SPEED if _mounted else _foot_speed
	_gate_walk = -1.0


func _next_gate_line() -> void:
	_gate_line += 1
	while _gate_line < GATE_LINES.size() and _down.has(str(GATE_GUARDS[int(GATE_LINES[_gate_line][1])][0])):
		_gate_line += 1                                # a downed guard says nothing; the other still speaks
	if _gate_line >= GATE_LINES.size():
		_gate_release()
		return
	var id: String = str(GATE_LINES[_gate_line][0])
	var who: Ep2TownFolk = guards[int(GATE_LINES[_gate_line][1])]
	var text: String = str(Ep2TownVoiceBank.LINES[id]["text"]) if Ep2TownVoiceBank.LINES.has(id) else ""
	var caption: String = "GATE GUARD: " + text
	_gate_t = Ep2Speech.pace(id, caption)
	_gate_take_done = false
	_gate_wait = Ep2Speech.GAP
	if _hud != null:
		_hud.speech(caption, _gate_t, Ep2Speech.voiced(id))
	var take: AudioStream = Ep2TownVoiceBank.stream(id)
	if take != null:
		_gate_t = take.get_length() + GATE_SAFETY_S     # the take's own `finished` moves the talk on; this only catches a lost signal
		var voice := AudioStreamPlayer3D.new()
		voice.name = "GateVoice%d" % _gate_line
		voice.unit_size = GATE_VOICE_UNIT
		voice.volume_db = GATE_VOICE_DB
		who.add_child(voice)
		voice.position = Vector3(0, 1.6, 0)
		voice.finished.connect(func() -> void: _gate_take_done = true)
		voice.finished.connect(voice.queue_free)
		# he is halted within 6 m: the music goes down to the voice level for the whole take (AudioManager holds it to the last line)
		Ep2Speech.play_3d(voice, take, _player_pos.distance_to(who.position), Ep2Speech.HEARD_M, AudioManager.VOICE_DUCK_DB)
	who.gesture("Talk")
	gate_said.append(id)


static func officer_model_path() -> String:
	return Ep2Extras.CHECKER_B if ResourceLoader.exists(Ep2Extras.CHECKER_B) else CLAIMANT_MODEL


static func clerk_model_path() -> String:
	return Ep2Extras.CHECKER_A if ResourceLoader.exists(Ep2Extras.CHECKER_A) else CLERK_MODEL


func _person(label: String, path: String, p: Vector3) -> Ep2TownFolk:
	var folk := Ep2TownFolk.new()
	folk.name = label
	folk.looping_clips.assign(["Idle", "Talk", "Greet", "Rest", "Alert"])
	_visuals.add_child(folk)
	folk.setup(path, PERSON_HEIGHT, Color(0.35, 0.3, 0.25))
	folk.use_height = true
	folk.place(p)
	folk.face_point(at(CLAIM_S - 20.0))
	folk.hold_clip("Idle")
	return folk


func _build_spook() -> void:
	_carcass = Node3D.new()
	_carcass.name = "BisonCarcass"
	_visuals.add_child(_carcass)
	_carcass.position = at(SPOOK_S, 9.0)
	_carcass.rotation.y = 0.7
	var hide_mat: StandardMaterial3D = _plain(Color(0.25, 0.17, 0.10), 0.95)
	var bone: StandardMaterial3D = _plain(Color(0.86, 0.82, 0.72), 0.8)
	_sphere(0.9, Vector3(0, 0.45, 0), hide_mat, _carcass, 0.55)
	_sphere(0.55, Vector3(0, 0.4, 1.1), hide_mat, _carcass, 0.7)
	for i in 4:
		_box(Vector3(0.06, 0.06, 0.9), Vector3(-0.3 + 0.2 * i, 0.75, -0.2), bone, _carcass).rotation.x = 0.4
	_vultures = Ep2TrailVultures.new()
	_vultures.name = "CarcassVultures"
	_visuals.add_child(_vultures)
	_vultures.position = _carcass.position + Vector3(0, -22.0, 0)    # down on the carcass until something spooks them
	_vultures.visible = false
	_dust = CPUParticles3D.new()
	_dust.name = "DustGust"
	_dust.emitting = false
	_dust.one_shot = true
	_dust.amount = 90
	_dust.lifetime = 3.2
	_dust.explosiveness = 0.55
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(10, 1, 10)
	_dust.direction = Vector3(-1, 0.3, 0)
	_dust.spread = 35.0
	_dust.initial_velocity_min = 4.0
	_dust.initial_velocity_max = 9.0
	_dust.gravity = Vector3(0, 0.4, 0)
	_dust.scale_amount_min = 2.0
	_dust.scale_amount_max = 4.5
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(0.78, 0.66, 0.48, 0.28)
	# F9: a soft round puff, not a flat square - the bare quads read as pale cards floating over the road (ride frames s 220-240)
	mat.albedo_texture = dust_puff()
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	var fade := Gradient.new()                         # in, hang, and thin out to nothing
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.15, Color(1, 1, 1, 1))
	fade.add_point(0.55, Color(1, 1, 1, 0.8))
	_dust.color_ramp = fade
	_dust.mesh = quad
	_dust.position = at(SPOOK_S - 6.0, 4.0) + Vector3(0, 1.2, 0)
	_visuals.add_child(_dust)


## A soft round dust puff: a radial fade from the centre, wobbled so neighbouring puffs do not repeat as discs.
static func dust_puff() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.55))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


func _build_gate() -> void:
	var gate := Node3D.new()
	gate.name = "AuctionGate"
	_visuals.add_child(gate)
	gate.position = at(ARRIVE_S + 6.0)
	gate.rotation.y = ROAD_YAW
	# F12: the gate and its fence in the town's timber (a flat brown read as plastic beside the hall)
	var wood: StandardMaterial3D = Ep2GoldTown._tex_mat("", Color(0.62, 0.46, 0.32), 0.9, Ep2GoldTown.TIMBER_TEX)
	for side in [-1.0, 1.0]:
		_box(Vector3(0.3, 4.2, 0.3), Vector3(side * 4.0, 2.1, 0), wood, gate)
		for k in 6:
			_box(Vector3(0.14, 1.3, 0.14), Vector3(side * (6.0 + 3.0 * k), 0.65, 0), wood, gate)
			_box(Vector3(3.0, 0.1, 0.06), Vector3(side * (7.5 + 3.0 * k), 1.0, 0), wood, gate)
	_box(Vector3(8.6, 0.6, 0.18), Vector3(0, 4.0, 0), wood, gate)
	# F12: the painted board nailed to the gate's cross-timber (was a floating Label3D)
	var words: Node3D = Ep2PaintedSign.board("AUCTIONGROUNDS", 7.4)        # between the gate posts
	if words != null:
		words.position = Vector3(0, 4.0, -0.12)
		words.rotation.y = PI
		gate.add_child(words)
	# F12: ridge tents of weathered canvas (the pale flat boxes read as plastic), on a low skirt, guyed at the corners
	var canvas: StandardMaterial3D = _plain(Color(0.74, 0.68, 0.56), 0.95)
	for i in 4:
		var tent := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(5.0, 2.6, 5.0)
		tent.mesh = pm
		tent.material_override = canvas
		tent.position = Vector3([-22.0, -14.0, 14.0, 22.0][i], 0.6 + 1.3, 18.0 + 3.0 * (i % 2))   # clear of the lamp-lit approach
		tent.rotation.y = 0.2 * i
		gate.add_child(tent)
		var skirt := _box(Vector3(5.0, 0.6, 5.0), Vector3(0, -1.6, 0), canvas, tent)
		skirt.name = "Skirt"
		var pole_mat: StandardMaterial3D = wood
		for z in [-2.55, 2.55]:
			_box(Vector3(0.08, 3.3, 0.08), Vector3(0, -0.25, z), pole_mat, tent)


func _build_horse() -> void:
	_horse = Node3D.new()
	_horse.name = "RoadHorse"
	add_child(_horse)
	var scene: PackedScene = load(LogansLakeChamber.HORSE_MODEL) if ResourceLoader.exists(LogansLakeChamber.HORSE_MODEL) else null
	var model: Node3D = scene.instantiate() as Node3D if scene != null else null
	if model != null:
		model.rotation.y = -PI * 0.5                  # the supplied horse faces +X; the actor faces local +Z (as at the lake)
		_horse.add_child(model)
		for node in model.find_children("*", "AnimationPlayer", true, false):
			_horse_anim = node as AnimationPlayer
			break
		if _horse_anim != null:
			for clip in _horse_anim.get_animation_list():
				_horse_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			HORSE_GAIT.install(_horse_anim)
	else:
		_box(Vector3(0.76, 0.82, 1.75), Vector3(0.0, 1.02, 0.0), _plain(Color(0.33, 0.2, 0.11)), _horse)
	Ep2HorseCoat.apply(_horse, Ep2HorseCoat.ridden)          # the stable's pick carries to the road
	Ep2HorseTack.put_on(_horse)


func _reins() -> Array:
	return [_horse, false] if _horse != null and _mounted and not _hitched else []


func _on_setup() -> void:
	print("[EP2] auction road started")
	Ep2HorseCoat.wear_his(_horse, armory)
	Ep2HeistFilm.start_fetch(self)                     # a no-op when Episode 2's entry already began it
	_mounted = bool(handoff.get("road_mounted", true))
	_player_pos = at(START_S)
	_apply_handoff_gaze(ROAD_YAW, 0.0, PI * 0.5)          # the lake's gaze carries through the hand-over: no camera reset
	if handoff.has("trail_from"):
		# off the lake trail at the fork: exactly where he steered onto the branch, looking where he looked (shared axes, no turn)
		_player_pos = _collide(from_trail(handoff["trail_from"]))
		_look_yaw = float(handoff.get("yaw", ROAD_YAW))
		_look_pitch = clampf(float(handoff.get("pitch", 0.0)), -0.5, 0.35)
	elif handoff.has("ridge_from") and handoff.has("road_mounted"):
		# from Logan's Lake: exactly where he crossed the line and exactly where he was looking (one world, no reset, no clamp)
		_player_pos = _collide(from_lake(handoff["ridge_from"]))
		_look_yaw = float(handoff.get("yaw", Ep2LakeLandform.ROAD_YAW)) + LAKE_YAW_DELTA
		_look_pitch = clampf(float(handoff.get("pitch", 0.0)), -0.5, 0.35)
	_set_ground(0)
	_hitched = false
	_dismount_t = -1.0
	if _elite != null and not _rejoined:
		_elite.free()
		_elite = null
		if Ep2SectionMusic.current_bed(self) == WoodsQuadChamber.MUSIC:
			AudioManager.fade_out_music(0.5)
	_chase_done = false
	_chase_t = -1.0
	_heist_song_on = false
	film_played = _rejoined
	_film_wait = 0.0
	_film_fade = 0.0
	if _film != null:
		draw_world(true)
		_film.queue_free()
		_film = null
	_light_s = -999.0
	if _house != null and _house.built and not _rejoined:
		_house.reset()
	if _wind == null:
		_wind = AudioStreamPlayer.new()
		_wind.bus = "SFX"
		var wind_path := "res://src/episode2/extras/audio/town/town_wind.ogg"
		if Ep2Extras.has(wind_path):
			var ws: AudioStream = (load(wind_path) as AudioStream).duplicate()
			if ws is AudioStreamOggVorbis:
				(ws as AudioStreamOggVorbis).loop = true
			_wind.stream = ws
		add_child(_wind)
	if _wind.stream != null and not _wind.playing:
		_wind.play()
	_claim_line = -1
	_claim_t = 0.0
	_claim_done = false
	gate_talk = GateTalk.APPROACH
	_gate_line = -1
	_gate_take_done = false
	_gate_prev_s = -INF
	_gate_walk = -1.0
	cart_move = CartMove.BLOCKING
	_cart_t = 0.0
	_cart_path = 0.0
	if _cart != null:
		_cart.reset_motion()
		_cart.set_parked(true)
		_place_cart()
	_down.clear()
	_spooked = false
	_bolt_t = -1.0
	_rise_t = -1.0
	_arrived = false
	Ep2Extras.start(self)
	_vm.set_world_shadows(false)
	_vm.set_own_light(WoodsQuadChamber.VM_KEY_ENERGY, _sun)
	_vm.match_scene(_env)
	if not _hud.search_requested.is_connected(start_rig):
		_hud.search_requested.connect(start_rig)
	_horse.visible = _mounted
	_foot_speed = walk_speed if walk_speed < MOUNTED_SPEED else _foot_speed
	walk_speed = MOUNTED_SPEED if _mounted else _foot_speed
	eye_height = MOUNTED_EYE if _mounted else FPS_EYE_HEIGHT
	_place_horse(_player_pos, ROAD_YAW)
	_ensure_cert()
	_look_left = 0.0
	release_look()
	_chat_t = 3.0
	for hand in _asks.values():
		(hand as Ep2AskHand).lower()
	_advance_to(Beat.QUIET)
	_rejoin_due = armory != null and armory.partners_joined
	_tick_rejoin()


## The rifle goes down while he talks papers at the wagon and while he holds his certificate up.
func _viewmodel_lowered() -> bool:
	return (cert != null and cert.is_out()) or (_claim_line >= 0 and not _claim_done) or Ep2CoatHandover.of(self).dressing()


func _ensure_hooves() -> void:
	if _hooves == null:
		_hooves = Ep2HoofSound.new()
		add_child(_hooves)


func _ensure_cert() -> void:
	if cert == null and _camera != null:
		cert = Ep2CertificateShow.new()
		_camera.add_child(cert)
	if cert != null:
		cert.put_away()
		cert.amount = 0.0
		cert.step(0.0)


func _on_door_asked(seconds: float) -> void:
	if cert != null:
		cert.show_for(seconds)
	if _house != null:
		_glance_at(_house.get("_doorman") as Node3D)


func _on_beat_entered(b: int) -> void:
	if _hud == null:
		return
	if b == Beat.AFTER and _chase_t >= 0.0:
		return                                        # already in the saddle after them
	match b:
		Beat.QUIET: _hud.objective = "Ride south-east to the auction grounds." if _mounted else "Walk south-east to the auction grounds."
		Beat.CLAIM: _hud.objective = "A claim wagon blocks the road. Show the clerk your papers."
		Beat.SPOOK: _hud.objective = "Ride on to the auction grounds."
		Beat.ARRIVE: _hud.objective = ARRIVE_LINE + (" Hitch the horse and head for the hall." if _mounted and not _hitched else " The hall's doors are open.")
		Beat.HALL: _hud.objective = "The Gold Rush Auction · find a place on the floor and watch the block."
		Beat.JACK: _hud.objective = "That's Jack Hammer, by the claim board."
		Beat.FLEE: _hud.objective = "Jack Hammer is running for the side door!"
		Beat.AFTER: _hud.objective = ("Jack Hammer's gang drove off in the royal carriages with the pot." if _house != null and _house.aftermath != null
			and _house.aftermath.staged else "Jack Hammer's crew drove off for the rail line with the pot." if _house != null and _house.heist != null
			else "Jack Hammer rode for the rail line.") + (" They're riding for the train - get to your horse at the rail and chase them!" if chase_open() else " Leave by the front doors when you're ready.")


func start_rig(_payment: String = "") -> bool:
	if not has_player_control():
		return false
	if _can_remount():
		_remount()
		return true
	if _house != null and _house.built and _house.use_loot(to_house(_player_pos)):
		return true                                     # a dropped piece of the pot: picked up, or handed back to Renegade
	if _can_reach_xaut():
		return _house.open_xaut()
	if _beat == Beat.CLAIM and _claim_line < 0 and _can_talk():
		_next_claim_line()
		return true
	return false


func _can_talk() -> bool:
	return not _claim_done and _player_pos.distance_to(at(CLAIM_S - 3.0)) < CLAIM_TALK_R and not _down.has("clerk")


func _can_reach_xaut() -> bool:
	return _house != null and _house.can_reach_xaut(to_house(_player_pos))


func _next_claim_line() -> void:
	_claim_line += 1
	if _claim_line >= CLAIM_LINES.size():
		_finish_claim()
		return
	var row: Array = CLAIM_LINES[_claim_line]
	_claim_t = _caption("%s: %s" % [row[0], row[1]], 4.2)
	var speaker: Ep2TownFolk = _clerk if row[0] == "CLAIM CLERK" else (_claimant if row[0] == "CERTIFICATE OFFICER" else null)
	var asks_here: bool = _claim_line == 0 or _claim_line == 2
	if speaker != null and not _down.has(speaker.name):
		speaker.play_clip("Idle" if asks_here else "Talk")   # the asker stands square with his hand out; the others talk with their hands
	match _claim_line:
		0:
			_ask(_clerk, _claim_t + 0.6)              # "Let's see the paper": the clerk's hand comes out, palm up
		1:
			if cert != null:
				cert.show_for(_claim_t + 3.0)         # he holds his licence up to them through his own line and the officer's look
		2:
			_ask(_claimant, _claim_t * 0.6)           # the officer reaches for it too while he reads the seal


## Hold `folk`'s open right hand out, palm up, for `seconds` (nothing when he is down or the rig has no arm).
func _ask(folk: Ep2TownFolk, seconds: float) -> void:
	if folk == null or _down.has(folk.name) or folk.dead:
		return
	var hand: Ep2AskHand = _asks.get(folk.name) as Ep2AskHand
	if hand == null:
		hand = Ep2AskHand.add_to(folk)
		if hand == null:
			return
		_asks[folk.name] = hand
	hand.ask(seconds)
	_glance_at(folk)


## Turn his view briefly to the man asking, so the open hand is seen; the mouse has the view back after ASK_LOOK_S.
func _glance_at(folk: Node3D) -> void:
	if folk == null:
		return
	look_toward(folk.global_position + Vector3(0, 1.25, 0), 3.0)
	_look_left = ASK_LOOK_S


func asking(folk_name: String) -> bool:
	var hand: Ep2AskHand = _asks.get(folk_name) as Ep2AskHand
	return hand != null and hand.is_asking()


## The certificate men between visitors: one turns to the other and talks with his hands, the other answers in a while.
func _tick_claim_pair(delta: float) -> void:
	if _clerk == null or _claimant == null or _claim_line >= 0 or _down.has(_clerk.name) or _down.has(_claimant.name):
		return
	var near: bool = _player_pos.distance_to(_clerk.position) < 12.0
	_chat_t -= delta
	if near:
		_chat_t = maxf(_chat_t, 1.5)
		return
	var pair: Array = [_clerk, _claimant]
	(pair[0] as Ep2TownFolk).face_point(_claimant.position)
	(pair[1] as Ep2TownFolk).face_point(_clerk.position)
	if _chat_t <= 0.0:
		var who: Ep2TownFolk = pair[_chat_who % 2]
		who.gesture("Talk")
		_chat_who += 1
		_chat_t = 4.0 + float(_chat_who % 3) * 1.3


func _finish_claim() -> void:
	_claim_done = true
	_claim_line = CLAIM_LINES.size()
	for folk in [_clerk, _claimant]:
		if folk != null and not _down.has(folk.name):
			folk.hold_clip("Idle")
	_advance_to(Beat.SPOOK)


func _tick(delta: float) -> void:
	_build_people()
	_tick_rejoin()
	_ensure_hooves()
	var ground_speed: float = Vector2(_player_pos.x - _hoof_prev.x, _player_pos.z - _hoof_prev.z).length() / maxf(delta, 0.0001)
	_hoof_prev = _player_pos
	_hooves.step(delta, ground_speed if (_mounted and not _hitched and ground_speed < 20.0) else 0.0)
	var s: float = story_s()
	_tick_song(s)
	_tick_guards(delta, s)
	if _vultures != null:
		_vultures.listener = _player_pos
	# CLAIM: the wagon holds the road until they have spoken (or nobody is left standing to speak)
	if _beat == Beat.QUIET and s > CLAIM_S - 40.0:
		_advance_to(Beat.CLAIM)
	if _claim_t > 0.0:
		_claim_t -= delta
		if _claim_t <= 0.0:
			_next_claim_line()
	if not _claim_done and _down.has("clerk"):                # nobody left to check papers: the road is his
		_finish_claim()
	_tick_cart(delta)
	_tick_claim_pair(delta)
	if shade_trees.is_empty():
		_build_shade_trees()
	if cert != null:
		cert.step(delta)
	if _look_left > 0.0:
		_look_left -= delta
		if _look_left <= 0.0:
			release_look()
	for folk in [_clerk, _claimant]:
		if folk != null and not _down.has(folk.name) and _player_pos.distance_to(folk.position) < 10.0:
			folk.face_point(_player_pos)
		if folk != null:
			folk.step(delta)
	# SPOOK: the birds lift off the carcass in a gust and the horse bolts
	if not _spooked and _claim_done and _player_pos.distance_to(_carcass.position) < SPOOK_R:
		_spook()
	if _rise_t >= 0.0:
		_rise_t += delta
		var k: float = clampf(_rise_t / 3.0, 0.0, 1.0)
		_vultures.position.y = _carcass.position.y - 22.0 * (1.0 - k * k * (3.0 - 2.0 * k))
		if k >= 1.0:
			_rise_t = -1.0
	if _bolt_t >= 0.0:
		_bolt_t += delta
		_player_pos = _collide(_player_pos + _forward * BOLT_SPEED * delta)
		_look_yaw = lerp_angle(_look_yaw, ROAD_YAW, clampf(delta * 2.0, 0.0, 1.0))
		eye_height = MOUNTED_EYE + 0.06 * sin(_bolt_t * 21.0)
		if _bolt_t >= BOLT_SECONDS:
			_bolt_t = -1.0
			eye_height = MOUNTED_EYE
	if _chase_t >= 0.0 and not _chase_done:
		_ride_after_gang(delta)
	_tick_horse(delta)
	# ARRIVE: the gate is only a sign now - the grounds and the hall go on in this same room
	if not _arrived and s >= ARRIVE_S:
		_arrived = true
		_advance_to(Beat.ARRIVE)
	if _mounted and not _hitched and s >= DISMOUNT_S and _chase_t < 0.0:
		_hitched = true                               # he gets down by the rail; the horse walks over and stands with the others
		_dismount_t = 0.0
		walk_speed = _foot_speed
		_caption("LIL BLUNT: Easy now. Wait here with the others.", 2.6)
	if _dismount_t >= 0.0:
		_dismount_t += delta
		eye_height = lerpf(MOUNTED_EYE, FPS_EYE_HEIGHT, smoothstep(0.0, 0.9, _dismount_t))
		if _dismount_t >= 0.9:
			_dismount_t = -1.0
	_tick_light(s)
	if _wind != null:
		_wind.volume_db = lerpf(-9.0, -38.0, smoothstep(150.0, 400.0, s))
	if _house != null:
		if not _house.built:
			_house.build_next()
		var fwd: Vector3 = -_camera.global_transform.basis.z if _camera != null else _forward
		_house.film_owed = film_owed()
		_tick_film(delta)
		if _film_fade <= 0.0:                          # the room holds while the black fades, so the picture comes back ON the film's last moment
			_house.tick(delta, to_house(_player_pos), Vector3(fwd.dot(_right), fwd.y, fwd.dot(_forward)))
		# the score stops with the band while the hall is robbed (U4) and comes back with the room after
		var robbed: bool = _house.aftermath != null and _house.aftermath.staged
		_tick_hall_score(_house.inside(to_house(_player_pos)) and not robbed and not (_house.heist != null and _house.phase in ["steal", "flee"]))
		if _house.phase == "left":
			return
		_tick_partners(delta)
		_tick_chase(delta)
		Ep2CoatHandover.of(self).step(delta, self)
	var prompt := ""
	var loot: String = _house.loot_prompt(to_house(_player_pos)) if _house != null and _house.built and has_player_control() else ""
	if loot != "":
		prompt = loot + " [E]"
	elif has_player_control() and _can_reach_xaut():
		prompt = "XAUT — Gold Mine protocol [E]"
	elif _can_remount():
		prompt = "Mount up [E]"
	elif _beat == Beat.CLAIM and _claim_line < 0 and _can_talk():
		prompt = "Show your papers [E]"
	if prompt != "" and not TouchUi.keys_shown():
		prompt = prompt.replace(" [E]", "")
	_hud.set_search_prompt(prompt)


func _spook() -> void:
	_spooked = true
	_vultures.visible = true
	_rise_t = 0.0
	_dust.restart()
	_dust.emitting = true
	_caption(SPOOK_LINE, 3.5)
	if _mounted:
		_bolt_t = 0.0
		var path := "res://src/episode2/extras/audio/town/horse_whinny.wav"
		if Ep2Extras.has(path):
			var player := AudioStreamPlayer3D.new()
			player.stream = load(path)
			player.bus = "SFX"
			_horse.add_child(player)
			player.play()
			player.finished.connect(player.queue_free)


## The horse's walk from `from` to its place at the rail: round the posts, carriages and tied horses, then straight in.
func hitch_way(from: Vector3) -> Array[Vector3]:
	var spot: Vector3 = Ep2AuctionHouse.HITCH + Vector3(1.3, 0, 0)
	var entry := Vector2(spot.x + HITCH_RUN_IN, spot.z)
	var l: Vector3 = to_house(from)
	var way: Array[Vector3] = []
	var solids: Array = _house.solids() if _house != null else []
	for p in Ep2HorseRoute.plan(Vector2(l.x, l.z), entry, solids, HITCH_GROUND):
		way.append(from_house(Vector3(p.x, 0.0, p.y)))
	way.append(from_house(spot))
	return way


## Every lamp post a ridden horse has to go round, road frame.
func post_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector3 in Ep2AuctionHouse.LAMP_POSTS:
		out.append(from_house(p))
	var s: float = LAMP_FROM_S
	while s <= ARRIVE_S - 8.0:
		for side in [-1.0, 1.0]:
			if not (absf(s - SPOOK_S) < 6.0 and side > 0.0):
				out.append(at(s, side * LAMP_D))
		s += LAMP_EVERY
	return out


## `p` moved out to a horse's length from any lamp post, so neither head nor flank passes through it.
func _posts_push(p: Vector3) -> Vector3:
	if _posts.is_empty():
		_posts = post_spots()
	for post in _posts:
		var off: Vector3 = _flat(p - post)
		if off.length() < HORSE_POST_PAD:
			var out: Vector3 = off.normalized() if off.length() > 0.01 else _right
			p += out * (HORSE_POST_PAD - off.length())
	return p


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _place_horse(p: Vector3, yaw: float) -> void:
	_horse.position = Vector3(p.x, 0.0, p.z)
	_horse.rotation = Vector3(0, yaw, 0)


func _tick_horse(delta: float) -> void:
	if _hitched and _horse != null:
		var spot: Vector3 = from_house(Ep2AuctionHouse.HITCH + Vector3(1.3, 0, 0))
		if _hitch_way.is_empty():
			_hitch_way = hitch_way(_horse.position)
		while _hitch_way.size() > 1 and _flat(_hitch_way[0] - _horse.position).length() < 0.15:
			_hitch_way.pop_front()
		var to_next: Vector3 = _flat(_hitch_way[0] - _horse.position)
		var walking: bool = _flat(spot - _horse.position).length() > 0.08
		if walking:
			_horse.position += to_next.normalized() * minf(to_next.length(), 2.2 * delta)
			_horse.rotation.y = lerp_angle(_horse.rotation.y, atan2(to_next.x, to_next.z), clampf(delta * 4.0, 0.0, 1.0))
		else:
			_horse.rotation.y = lerp_angle(_horse.rotation.y, ROAD_YAW - PI * 0.5, clampf(delta * 3.0, 0.0, 1.0))     # nose to the rail
		HORSE_GAIT.drive(_horse_anim, minf(2.2, _flat(spot - _horse.position).length() / maxf(delta, 0.0001)) if walking else 0.0)
		return
	_hitch_way.clear()
	if not _mounted or _horse == null:
		return
	var moved := Vector3(_player_pos.x - _horse.position.x, 0, _player_pos.z - _horse.position.z)
	var yaw: float = _horse.rotation.y
	if moved.length() > 0.002:
		yaw = lerp_angle(yaw, atan2(moved.x, moved.z), clampf(delta * 8.0, 0.0, 1.0))
	_place_horse(_player_pos, yaw)
	HORSE_GAIT.drive(_horse_anim, moved.length() / maxf(delta, 0.0001))


## Open ground either side of the road; the claim wagon holds the road until the talk is done.
func _collide(p: Vector3) -> Vector3:
	if chase_open():
		var l: Vector3 = to_house(p)
		if _house.aftermath.getaway.in_chase_lane(l):
			var c: Vector3 = _house.collide(Vector3(l.x, p.y, l.z), _vel_y <= 0.0 and p.y <= _ground_y + 0.001)
			if partners() != null and not _on_horseback():
				c = partners().keep_off(c)
			return from_house(Vector3(c.x, 0.0, c.z)) + Vector3(0, p.y, 0)
	if off_road(p) and (off_road(_player_pos) or Ep2Cemetery.in_way(to_house(p))):
		var l: Vector3 = Ep2Cemetery.walk(to_house(p), HORSE_ROUND if _on_horseback() else 0.35)
		return at(PORCH_S + l.z, l.x) + Vector3(0, p.y, 0)
	var s: float = clampf(p.dot(_forward), START_S - 2.0, PORCH_S + 38.0)
	var half: float = lerpf(NEAR_LAKE_HALF, CORRIDOR, smoothstep(START_S + 6.0, START_S + 40.0, s))   # the road's width at the lake end
	var d: float = clampf(p.dot(_right), -half, half)
	if not _claim_done and s > CLAIM_S - 4.0 and road_s(_player_pos) <= CLAIM_S - 4.0:
		s = CLAIM_S - 4.0                         # the wagon, the clerk and the claimant across the way: he has to stop and talk
	elif _cart != null:
		# F9 (common sense) + M6: the cart is a solid thing wherever it is - standing, driving off or parked; the horse goes round it, never
		# through it. Its footprint follows the cart's own pose (donkey to tailboard, wheel to wheel) plus half a horse.
		var q: Vector3 = cart_push(at(s, d), _cart_path, CART_HORSE_PAD)
		s = q.dot(_forward)
		d = q.dot(_right)
	var tp: Vector2 = _tree_push(s, d)
	s = tp.x
	d = tp.y
	if _mounted and not _hitched:
		var clear: Vector3 = _posts_push(at(s, d))
		s = clear.dot(_forward)
		d = clear.dot(_right)
	if _house != null and _house.built and s > PORCH_S - 45.0:
		var grounded: bool = _vel_y <= 0.0 and p.y <= _ground_y + 0.001
		var l: Vector3 = _house.collide(Vector3(d, p.y, s - PORCH_S), grounded)
		if partners() != null and not _on_horseback():
			l = partners().keep_off(l)
		s = PORCH_S + l.z
		d = l.x
	return at(s, d) + Vector3(0, p.y, 0)


func _update_vertical(delta: float) -> void:
	# Let gravity handle ledge exits. _set_ground is for moving floors that carry the player down.
	_ground_y = _house.stage_floor(to_house(_player_pos)) if _house != null and _house.built else 0.0
	super._update_vertical(delta)


func _caption(text: String, seconds: float) -> float:
	var id: String = Ep2Speech.line_id(text)
	var take: AudioStream = Ep2TownVoiceBank.stream(id) if id != "" else null
	if take != null:
		AudioManager.play_voice(id, take)
		seconds = take.get_length() + Ep2Speech.GAP
	else:
		push_warning("[EP2] spoken line with no take: " + text)
	if _hud != null:
		_hud.speech(text, seconds, take != null)
	if (_song_on and not _song_faded) or _hall_score_on or _heist_song_on or _chase_t >= 0.0:
		AudioManager.duck_for_speech(seconds)
	return seconds


## GM OG Smoke: on from the first frame on the road (the moment the extras have it), off at the porch, never twice.
func _tick_song(s: float) -> void:
	if _chase_t >= 0.0:
		return
	if Ep2DrawMusic.auction_ride:
		return                                      # the ride theme and the town rotation own the road
	if not _song_on and not _song_faded and Ep2Extras.has(ROAD_SONG):
		_song_on = true
		AudioManager.crossfade_music(ROAD_SONG, SONG_FADE_IN)
	elif _song_on and not _song_faded and s >= SONG_END_S:
		_song_faded = true
		AudioManager.fade_out_music(SONG_FADE_OUT)


## The hall score follows him through the doors. Without the file in the pack the hall keeps its night bed and nothing else changes.
func _tick_hall_score(in_hall: bool) -> void:
	if _heist_song_on or _chase_t >= 0.0:
		return
	if in_hall and not _hall_score_on and Ep2Extras.has(HALL_SCORE):
		_hall_score_on = true
		AudioManager.crossfade_music(HALL_SCORE, HALL_SCORE_IN)
	elif not in_hall and _hall_score_on:
		_hall_score_on = false
		AudioManager.fade_out_music(HALL_SCORE_OUT)


func hall_score_on() -> bool:
	return _hall_score_on


func heist_song_on() -> bool:
	return _heist_song_on


func _on_house_phase(phase: String) -> void:
	if _hud == null:
		return
	match phase:
		"calls": _advance_to(Beat.HALL)
		"jack": _advance_to(Beat.JACK)
		"robbed":
			_advance_to(Beat.FLEE)
			_hud.objective = "Hammer's gang shot up the hall and took the pot - they're running for the train in the royal carriages! Get to your horse!"
		"steal":
			_advance_to(Beat.FLEE)
			_hud.objective = "Jack Hammer and his crew are robbing the pot - the GOLD and the Bitcoin!"
		"flee":
			if _beat != Beat.FLEE:
				_advance_to(Beat.FLEE)
			if _house != null and _house.heist != null:
				_hud.objective = "They're out the side door with the pot - a surrey is waiting!"
		"after": _advance_to(Beat.AFTER)
		"left":
			_resolve({"end_session": true, "auction_arrived": true, "auction_seen": true, "jack_fled": true, "road_mounted": _mounted,
				"claim_talked": _claim_line >= CLAIM_LINES.size() and not _down.has("clerk"), "spooked": _spooked, "companion": ""})


## A round at a person drops him where he stands (COMMON-SENSE RULE); a round at the birds goes to the flock.
func _on_player_shot() -> void:
	if _camera == null:
		return
	var eye: Vector3 = _camera.global_position
	var dir: Vector3 = -_camera.global_transform.basis.z
	if _chase_t >= 0.0 and _elite != null:
		var from: Vector3 = _house.to_local(eye)
		if _elite.shot(from, _house.global_transform.basis.inverse() * dir, _vm.gun.hit_scale if _vm != null and _vm.gun != null else 1.0):
			if _hud != null:
				_hud.hit_marker(true)
			return
	if _house != null and _house.built and story_s() > ARRIVE_S - 10.0:
		if _house.shot(_house.to_local(eye), _house.global_transform.basis.inverse() * dir):
			if _hud != null:
				_hud.hit_marker(true)
			return
		_house.pressure()                          # a shot at the grounds: Jack does not wait for the next one
	for folk in [_clerk, _claimant] + guards:
		if folk == null or _down.has(folk.name):
			continue
		var centre: Vector3 = folk.global_position + Vector3(0, 1.0, 0)
		var t: float = (centre - eye).dot(dir)
		if t > 0.0 and t < 120.0 and (eye + dir * t).distance_to(centre) < 0.45:
			if guards.has(folk):
				_drop_guard(folk)
				if _hud != null:
					_hud.hit_marker(true)
				return
			_down[folk.name] = true
			_down["clerk" if folk == _clerk else "claimant"] = true
			folk.rotation.x = -PI * 0.5
			folk.position.y = 0.25
			Ep2BloodFx.pool(_visuals, _flat(folk.position) + _flat(folk.basis.y).normalized() * 0.85, 0.55)
			person_died.emit("road_" + folk.name, folk, false)
			if _hud != null:
				_hud.hit_marker(true)
			if _claim_line >= 0 and not _claim_done:
				_finish_claim()
			return
	if _vultures != null and _vultures.visible and _vultures.ray_distance(eye, dir) >= 0.0:
		_vultures.shoot(eye, dir, 2 if armory.equipped == Ep2ArmoryState.BUFF else 1)


func claim_done() -> bool: return _claim_done
func spooked() -> bool: return _spooked
func is_bolting() -> bool: return _bolt_t >= 0.0
func is_mounted() -> bool: return _mounted


func _on_horseback() -> bool:
	return _mounted and not _hitched


func _foot_surface() -> String:
	if _house == null or not _house.built:
		return "dirt"
	var p: Vector3 = to_house(_player_pos)
	return "wood" if _house.inside(p) or _house.stage_floor(p) > 0.03 else "dirt"


func is_hitched() -> bool: return _hitched
func house() -> Ep2AuctionHouse: return _house
