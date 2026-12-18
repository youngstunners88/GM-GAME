class_name AuctionRoadChamber
extends Ep2Interlude
## THE ROAD TO THE AUCTION (founder brief PROMPT_LAKE_HORSE_REPAIR_AUCTION_ROAD_2026-11-08).
## After day-88 and Logan's Lake: one short diagonal ride (south-east) off the lake trail's fork to the auction grounds (New Fixes C7). Not an open-world leg and not a
## combat arena, and NO Hammersmen on it - they already rode the lake trail and the river; Jack Hammer's first distant sighting belongs to
## the auction (its own lock, not this room).
##   QUIET  lake -> open ground: day-88 can breathe.
##   CLAIM  (protocol pressure) a broken-down claim wagon across the road: a clerk checks his papers, a claimant warns that "the big ones are
##          already taking numbers at the auction". Talk, not a firefight; the wagon is pushed aside once they have spoken.
##   SPOOK  (environment / animal pressure) vultures lift off a bison carcass in a dust gust; the horse bolts for a few seconds (reuses
##          Ep2TrailVultures, the wildlife pass's shootable flock - no new creature system).
##   ARRIVE the auction grounds' fence and sign. The grounds and the AUCTION HOUSE are in THIS room (Ep2AuctionHouse, brief
##          PROMPT_AUCTION_HOUSE_RENEGADE_JACK_HAMMER_2026-11-08): no door trigger, no swap, no teleport. He hitches the horse at the rail.
##   HALL   inside: Renegade calls the week's Gold Rush lot from the block, the floor answers, women serve the room.
##   JACK   Jack Hammer by the claim board: recognised, a word, Renegade calls him out.  FLEE  he runs out the side door (never killed here).
##   AFTER  the auction carries on; walking back out the front doors ends the slice.
## One atmosphere: the light moves from the lake's day to the auction's dusk along the road, the wind gives way to the hall by distance,
## and the lake builds this room behind itself (prebuild) so the hand-over keeps his gaze in one frame.
## A shot person falls and stays down (COMMON-SENSE RULE); the road stays open either way.

enum Beat { QUIET, CLAIM, SPOOK, ARRIVE, HALL, JACK, FLEE, AFTER }
const ROAD_YAW := PI * 0.25                        # bearing 135 deg (south-east): off the lake trail at its fork (Ep2LakeRoad.FORK_YAW)
const ROAD_HALF := 3.0
const CORRIDOR := 24.0                             # how far either side of the road he may roam (open ground, not a canyon)
const START_S := -4.0
const ROAD_FROM_S := -12.0                         # the drawn road: from just behind the fork (the trail's lane covers the join) ...
const ROAD_TO_S := ARRIVE_S + 40.0                 # ... to the grounds' own yard past the gate
const CLAIM_S := 130.0                             # the claim wagon across the road
const CLAIM_TALK_R := 9.0
const ROAD_DUST_TINT := Vector3(0.58, 0.40, 0.25)    # the road to the gate: packed earth, darker and browner than the desert (F9)
const ROAD_RUT_DARK := 0.24
const WAGON_D := 0.4                               # the claim cart's origin off the road's line (it stands broadside, nose to the left)
## FIX THE SHIT 7 M6 (founder 2026-12-18, "the character ... moves properly not just gliding and he mustnt move through the other man who
## is standing"): the claim cart is the articulated road cart (walking donkey, rolling wheels, seated driver) and, the papers done, it
## DRIVES off: a beat, then forward along its own heading on a planned arc (turning away from Lil Blunt, up the road) and parks on the
## verge. Never a sideways slide, never through the certificate officer (who now stands clear behind its tailboard).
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
const SPOOK_S := 235.0                             # the carcass beside the road
const SPOOK_R := 28.0
## GM OG SMOKE rides with him on the road to the auction (founder 2026-11-15: "the song that should be playing on the way to the auction once Lil Blunt is
## on the road ... should be GM OG Smoke"). Streamed (ep2_extras.pck): the founder's "GM OG Smoke (Remastered x3)", Ogg q1, ~104 s, looped by the manager.
## It starts once, crossfades in over whatever the lake left playing, ducks under every spoken line, and fades out at the porch where the hall's own sound takes over.
const ROAD_SONG := "res://src/episode2/extras/music/ep2_gm_og_smoke.ogg"
## The hall's own score (2026-11-17): an old-time instrumental, on while he is inside the hall, faded out when he leaves by the porch.
const HALL_SCORE := "res://src/episode2/extras/music/ep2_auction_hall.ogg"
const HALL_SCORE_IN := 3.0
const HALL_SCORE_OUT := 2.5
const SONG_FADE_IN := 2.5
const SONG_FADE_OUT := 2.4
const SONG_END_S := 365.0                          # = PORCH_S - 30: the hall's lamps and voices begin to take over here
const ARRIVE_S := 345.0                            # the auction grounds' gate
const PORCH_S := 395.0                             # the auction house's porch edge (Ep2AuctionHouse's origin)
const DISMOUNT_S := PORCH_S - 26.0                 # level with the hitching rail: he gets down and walks the last stretch
const MOUNTED_SPEED := 7.0                         # the ridden pace of the session's other horse legs (world_routes)
const MOUNTED_EYE := 2.18
const BOLT_SPEED := 11.5
const BOLT_SECONDS := 3.6
const HORSE_CLIP_SPEED := 1.9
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

## ONE WORLD WITH THE LAKE (founder 2026-11-22: "I dont understand why we are teleporting to the fucking auction road when we already had a
## job that fixed this!!!!"). Before, riding past the signpost swapped Logan's green shore for a 900 m desert plane with a flat dark "lake"
## behind him, dropped him at this room's own start point and clamped his gaze. Now the road leaves the lake through a flat cut in the lake's
## own terrain (Ep2LakeLandform.ROAD_FROM / ROAD_YAW), the lake's real visuals stand behind him here (adopt_lake, as the ridge does),
## the lake shows this road ahead (LogansLakeChamber.preview_road), and his position and gaze map exactly across the line, both ways.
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


## THE FORK (New Fixes C7, founder 2026-12-02: the region map draws this road branching off the lake trail a third of the way from Dude's,
## south-east to the grounds; it used to leave Logan's Lake due west). The road's s = 0 is the trail's fork point and its yaw IS the
## branch's (Ep2LakeRoad.FORK_YAW == ROAD_YAW), so the trail room and this one share axes: trail -> road is a translation only, and his gaze
## carries across unchanged. TRAIL_BACK_S: walking back past here hands him to the trail (world_routes).
const TRAIL_BACK_S := START_S - 1.5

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
var _cart_t: float = 0.0
var _cart_path: float = 0.0                        # metres driven along the planned path
var _clerk: Ep2TownFolk
var _claimant: Ep2TownFolk
var _down: Dictionary = {}                        # "clerk"/"claimant" -> true once shot
var _claim_line: int = -1
var _claim_t: float = 0.0
## New Fixes C8 (founder 2026-12-02: "gate men at the arch ... golden Tommy guns", voices o3VpiaQ9JcGIFpOrkHHf and YXpFCvM1S3JbWEJhoskW):
## two armed guards at the AUCTION GROUNDS arch, each holding the armory's golden Thompson at low ready with BOTH hands on it (the band's
## arm IK, extras/auction/band_play.gd kind "tommy": right hand on the pistol grip, left on the fore grip). As he rides up they speak -
## recorded takes, heard not subtitled. Shot, a guard falls and his gun drops in the dirt. [node name, model, lateral m]
##
## Founder 2026-12-16 ("New Gangsters Replacement"): the gate men are HAMMER'S MEN IN DISGUISE, posing as the auction's guards. His three
## supplied models (rigged by tools/ep2_blender/build_tommy_gangsters.py, 0 credits) replace them, golden Thompson fused into the hands:
## the two bow-tie men keep the arch (and Chris's and Wyatt's voices), the man in the golden hat stands at the hall's door. A fused gun
## rides the chest bone with both arms, so there is no separate gun or arm IK; shot, he falls with it.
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
## M8 (FIX THE SHIT 7, founder 2026-12-18: "The voices of these characters is too soft as the music is overpowering and i want for the
## player not to be able to proceed until they're done talking to Lil Blunt"). Measured cause: the guards hailed him from GATE_TALK_S,
## ~30 m out, as he rode on at mounted speed; Ep2Speech.play_3d only ducks the music within 12 m, so the road song never dipped, and the
## 3D voice (unit_size 9) fell away as he rode past. Nothing held him. Now ONE state, owned by this room (kept with the room on a
## revisit, like _claim_done):
##   APPROACH  -> HALTED    he reaches GATE_HALT_S (4.5 m short of the guards); the horse eases down over the last GATE_SLOW_M
##   HALTED    -> TALKING   the first line starts (music ducked to the voice level, voice near-field)
##   TALKING   -> TALKING   the next line once the current take has FINISHED (its signal) + Ep2Speech.GAP
##   TALKING   -> RELEASED  after the last take finished, or at once when no guard is left standing
##   RELEASED  (terminal)   he rides on; never re-halted. A run that starts past the arch is RELEASED without the talk.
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
## New Fixes C12: the theft as a film (Ep2HeistFilm). While it plays the hall runs on behind it and holds once Hammer's lead man is at the
## side door; when it ends (or is skipped) play resumes on the film's last frame: that door, that moment, from that spot.
var _film: Ep2VideoFilm = null
var film_played: bool = false
var _film_at_door: bool = false
var _film_crew: Array = []
const FILM_FADE := 0.8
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
var _hooves: Ep2HoofSound = null                # K7: hoof sounds under the ridden horse
var _hoof_prev: Vector3 = Vector3.ZERO
var _dismount_t: float = -1.0
var _song_on: bool = false                       # GM OG Smoke has been started (once per ride, never restarted)
var _song_faded: bool = false
var _hall_score_on: bool = false
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _light_s: float = -999.0
var _wind: AudioStreamPlayer


func _init() -> void:
	title_card = "THE ROAD TO THE AUCTION"
	viewmodel_exposure = 0.82
	camera_min = Vector3(-400, -3, -400)
	camera_max = Vector3(400, 120, 400)


func _chamber_id() -> String: return "auction_road"
func _beat_label(b: int) -> String: return Beat.keys()[clampi(b, 0, Beat.size() - 1)]
## J11: the house takes one call per slice (shell, furniture, then its people one small job a frame), so it gets BUILD_CALLS steps.
func _build_steps() -> Array:
	var steps: Array = [_light, _ground, _road_props, _far_markers, _build_wagon, _build_spook, _build_gate, _build_horse]
	for i in Ep2AuctionHouse.BUILD_CALLS:
		steps.append(_build_house)
	return steps


## The auction house in three slices (shell, furniture, people); if the streamed pack is not mounted yet, _tick finishes it later.
func _build_house() -> void:
	if _house == null:
		_house = Ep2AuctionHouse.new()
		_house.name = "AuctionHouse"
		_visuals.add_child(_house)
		_house.position = at(PORCH_S)
		_house.rotation.y = ROAD_YAW
		_house.phase_changed.connect(_on_house_phase)
		_house.say = func(text: String, secs: float) -> void: _caption(text, secs)
	_house.build_next()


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
	_sun.shadow_enabled = true
	_light_s = -999.0
	_tick_light(START_S)


## ONE ATMOSPHERE: at the fork the light is the trail's own (adopt_trail reads it there, so the hand-over frame matches - F9: the road used to
## start in Logan's Lake's pale noon from the dead lake route, a jump from the trail's golden afternoon to a washed-out yellow plain);
## toward the grounds it sinks to the auction's warm dusk, and the hall's lamps and glowing windows take over. Re-lit every 1.5 m of road.
## Stand-alone (warps, tests: no trail adopted) it starts from the lake's light, as before.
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
		"sun": Color(1.0, 0.88, 0.70), "sun_e": 1.25}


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
	var dusk_q: Quaternion = Basis.from_euler(Vector3(deg_to_rad(-7.0), deg_to_rad(-20.0), 0)).get_rotation_quaternion()
	_sun.basis = Basis((from.sun_q as Quaternion).slerp(dusk_q, k))
	_sun.light_color = (from.sun as Color).lerp(DUSK_SUN, k)
	_sun.light_energy = lerpf(float(from.sun_e), 0.62, k)
	_sun.directional_shadow_max_distance = 90.0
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
	# F9 (2026-12-09, "the road to the auction ground is a complete fuck up"): the road was a hard-edged 6 m gravel plank laid on the
	# desert, and for its first 150 m it lay over the trail's own soft dirt branch (Ep2LakeRoad AuctionFork) - two roads, pale shoulders,
	# then a pasted strip to the gate. It is now ONE road: the branch's own dirt track (the same ribbon, material and width as every trail
	# in the game: worn shoulders, ruts, alpha edges), from behind the fork to the gate. Where this room's road is in the world the
	# trail's drawn branch is put away (adopt_trail; LakeTrailChamber.preview_road), so the two never lie on top of each other.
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
	# J15 (founder 2026-12-14, "Why is everyone duplicated here!!!!"): the trail carries a frozen copy of THIS road ahead of the fork
	# (LakeTrailChamber.preview_road: the hall, the auctioneer, Jack Hammer, every bidder). Lent here it stood on top of the real hall, so
	# every person was drawn twice. adopt_lake always hid the lake's copy; the trail's (and the lake's inside it, J13) go too.
	_hide_copies_of_me(visuals)
	_take_trail_light(trail)
	for n in ["Desert", "LakeBehind", "DesertBeyond"]:
		var node: Node3D = _visuals.get_node_or_null(n) as Node3D
		if node != null: node.visible = false


## Every copy of this road inside visuals lent to it (the trail's RoadAhead, the lake's inside that): hidden while lent, shown on return.
var _hidden_copies: Array = []
func _hide_copies_of_me(visuals: Node) -> void:
	for ahead in visuals.find_children("RoadAhead", "Node3D", true, false):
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
		Ep2LakeRoad.show_branch(_lake_visuals, _lake_visuals.get_node_or_null("RoadAhead") == null)   # back on the trail the copy of this road stands for it (lake_trail preview_road)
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


## SEEN FROM FAR OFF (New Fixes C7, founder 2026-11-29: "The auction shouldn't all of a sudden appear"): what marks the grounds from the
## fork, 400 m back - two cook-fire smoke columns rising behind the hall, four tall pennant poles at the grounds' corners in the GM gold and
## red, and two lamp posts with glowing globes at the gate for the dusk. All shader-driven (TIME), no particles and no lights, so they keep
## moving in the trail's copy of this road (LakeTrailChamber.preview_road, processing off) and cost the web build next to nothing.
const FAR_SMOKE := [Vector3(-19.0, 0.0, 18.0), Vector3(17.0, 0.0, 27.0)]
const FAR_FLAGS := [Vector3(-14.0, 0.0, -7.0), Vector3(14.0, 0.0, -7.0), Vector3(-14.0, 0.0, 35.0), Vector3(14.0, 0.0, 35.0)]
const FAR_LAMPS := [Vector3(-4.6, 0.0, -50.0), Vector3(4.6, 0.0, -50.0)]

func _far_markers() -> void:
	var root := Node3D.new()
	root.name = "FarMarkers"
	_visuals.add_child(root)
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
		col.position = from_house(p)
		root.add_child(col)
		var col2: MeshInstance3D = col.duplicate() as MeshInstance3D
		col2.name = "FarSmokeCross%d" % si
		var m2: ShaderMaterial = m.duplicate() as ShaderMaterial
		m2.set_shader_parameter("turn", 1.0)
		col2.material_override = m2
		root.add_child(col2)
		var fire := MeshInstance3D.new()                 # the fire under it: a low glowing heap of embers
		var fm := SphereMesh.new()
		fm.radius = 0.9
		fm.height = 0.7
		fire.mesh = fm
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(0.25, 0.08, 0.02)
		fmat.emission_enabled = true
		fmat.emission = Color(1.0, 0.45, 0.12)
		fmat.emission_energy_multiplier = 2.2
		fire.material_override = fmat
		fire.position = from_house(p) + Vector3(0.0, 0.15, 0.0)
		root.add_child(fire)
	var flag_sh := Shader.new()
	flag_sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec4 color : source_color = vec4(0.85, 0.62, 0.12, 1.0);
void vertex() { VERTEX.z += sin(VERTEX.x * 2.6 - TIME * 4.0) * 0.18 * VERTEX.x; }
void fragment() { ALBEDO = color.rgb; ROUGHNESS = 0.8; }"""
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.32, 0.22, 0.13)
	for i in FAR_FLAGS.size():
		var base: Vector3 = from_house(FAR_FLAGS[i])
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
		var base: Vector3 = from_house(FAR_LAMPS[li])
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


## Scrub, rocks and a few marker posts: enough to read speed on the open ground.
func _road_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 881
	var rock: StandardMaterial3D = Ep2Pbr.make("stone_rustic", Color(0.47, 0.38, 0.30), 1.6) if Ep2Pbr.available() else _plain(Color(0.47, 0.38, 0.30), 0.95)
	var scrub: StandardMaterial3D = _plain(Color(0.42, 0.44, 0.26), 0.95)
	for i in 90:
		var s: float = rng.randf_range(-20.0, ARRIVE_S + 60.0)
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var d: float = side * rng.randf_range(ROAD_HALF + 2.0, 70.0)
		if absf(s - SPOOK_S) < 8.0 and absf(d - 9.0) < 6.0:
			continue                              # keep the carcass clear
		var p: Vector3 = at(s, d)
		# C7: near the fork the road's first metres lie across the lake trail - nothing stands on or beside the trail. Every random draw is
		# still made, in the same order, so every other prop along the road stays exactly where it was.
		var on_trail: bool = Ep2LakeRoad.trail_dist(to_trail(p)) < 8.0
		if rng.randf() < 0.45:
			var size: float = rng.randf_range(0.4, 1.8)
			var rot: float = rng.randf() * TAU
			if not on_trail:
				_box(Vector3(size * 1.3, size * 0.7, size), p + Vector3(0, size * 0.3, 0), rock, _visuals).rotation.y = rot
		else:
			var r: float = rng.randf_range(0.35, 0.8)
			if not on_trail:
				_sphere(r, p + Vector3(0, 0.3, 0), scrub, _visuals, 0.6)
	var post: StandardMaterial3D = _plain(Color(0.34, 0.23, 0.13), 0.9)
	for s in [30.0, 90.0, 180.0, 290.0]:
		_box(Vector3(0.12, 1.2, 0.12), at(s, ROAD_HALF + 0.8) + Vector3(0, 0.6, 0), post, _visuals)


func _build_wagon() -> void:
	_cart = Ep2RoadCart.new()
	_visuals.add_child(_cart)
	_cart.build(WoodsQuadChamber.CART_MODEL, WoodsQuadChamber.CART_SCALE)
	_cart.name = "ClaimWagon"
	_wagon = _cart
	_cart.set_parked(true)
	_place_cart()
	# L7 kept the board on the cart's side (he accepted the place); M6 (2026-12-18, "make this clearer"): a two-line placard, CLAIM OFFICE
	# huge, cream on dark, standing on each side rail facing out (read coming and going), each lit by its own hanging lantern at dusk.
	for side in CLAIM_PANELS:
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
	if guards.is_empty() and Ep2Extras.has(Ep2AuctionHouse.PEOPLE + str(GATE_GUARDS[0][1]) + ".glb"):
		_build_guards()
	var clerk_model: String = clerk_model_path()
	if _clerk == null and Ep2Extras.has(clerk_model):
		_clerk = _person("ClaimClerk", clerk_model, at(CLAIM_S - 2.6, -2.2))
	if _claimant == null and Ep2Extras.has(officer_model_path()):
		# founder 2026-11-23: the certificate officer on the left of the wagon is his "Certificate man 2", not the bald worker; he stands
		_claimant = _person("CertificateOfficer", officer_model_path(), at(CLAIM_S + 0.5, OFFICER_D))
		_claimant.hold_clip("Idle")


## A shot guard falls (the town's fall: flat on his back). An older guard carrying a separate Thompson lets go of it in the dirt beside him;
## Hammer's men (2026-12-16) have it fused into their hands and go down with it.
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


func _build_guards() -> void:
	var spots: Array = []
	for row in GATE_GUARDS:
		spots.append([str(row[0]), str(row[1]), at(GATE_GUARD_S, float(row[2])), at(GATE_TALK_S)])
	spots.append([str(DOOR_GUARD[0]), str(DOOR_GUARD[1]), from_house(DOOR_GUARD[2]), from_house(Vector3(0, 0, -20))])
	for sp in spots:
		var path: String = Ep2AuctionHouse.PEOPLE + str(sp[1]) + ".glb"
		if not Ep2Extras.has(path):
			continue
		var g: Ep2TownFolk = _person(str(sp[0]), path, sp[2])
		g.face_point(sp[3])
		g.rotation.y = g.facing
		g.turn_rate = 2.5                              # a guard's turn, not a whip
		g.set_meta("hammer_man", true)                 # one of Hammer's crew in disguise (the heist and the tests read it)
		guards.append(g)


## C12: when Hammer's crew takes the pot, the film takes the screen (if it has arrived); see Ep2HeistFilm.
func _tick_film(delta: float) -> void:
	_film_fade = maxf(0.0, _film_fade - delta)
	if _film == null and not film_played and _house.heist != null and _house.phase == "steal":
		film_played = true
		var fp: String = Ep2HeistFilm.path()
		if fp == "":
			return                                     # not here (yet): the theft plays in the engine as it always has
		var f := Ep2VideoFilm.new()
		f.name = "HeistFilm"
		if not f.prepare_file(fp, Ep2HeistFilm.SECONDS):
			f.free()
			return
		add_child(f)
		f.finished.connect(_on_heist_film_done)
		f.start()
		_film = f
		_film_at_door = false
		_film_crew = _house.find_children("HammerCrew*", "", false, false)
		_player_pos = from_house(Ep2HeistFilm.HANDOFF_EYE)   # he is where the last frame stands (the floor answers him there)
	elif _film != null and not _film_at_door and _crew_at_door():
		_film_at_door = true


func _crew_at_door() -> bool:
	for c in _film_crew:
		if is_instance_valid(c) and (c as Node3D).position.x < Ep2HeistFilm.DOOR_X:
			return true
	return false


## The film is over (or skipped) and black is on screen: bring the room to the door if the film was quicker, put him on the last
## frame's spot and gaze, and let the black go. From here the in-engine getaway runs: the surrey, the crew, the loot - and the chase.
func _on_heist_film_done() -> void:
	var guard: int = 0
	var fwd := Vector3(0, 0, 1)
	while not _crew_at_door() and guard < 1500:
		_house.tick(1.0 / 30.0, Ep2HeistFilm.HANDOFF_EYE, fwd)
		guard += 1
	var e: Vector3 = from_house(Ep2HeistFilm.HANDOFF_EYE)
	var t: Vector3 = from_house(Ep2HeistFilm.HANDOFF_AT)
	_player_pos = e
	_look_yaw = atan2(t.x - e.x, t.z - e.z)
	_look_pitch = atan2(Ep2HeistFilm.HANDOFF_AT.y - 1.6, Vector2(t.x - e.x, t.z - e.z).length())
	_film_at_door = false
	_film_fade = FILM_FADE
	if _film != null:
		_film.release(FILM_FADE)
	_film = null
	print("[EP2] heist film done, resumed at the side door (%d catch-up ticks)" % guard)


func has_player_control() -> bool:
	return super() and _film == null


## The guards hail him at the arch (once), each line his own recorded take, said by the man whose voice it is. M8: he is held at the
## arch until the last take has finished (GateTalk above).
func _tick_guards(delta: float, s: float) -> void:
	for g in guards:
		var gf: Ep2TownFolk = g
		if not _down.has(gf.name) and _player_pos.distance_to(gf.position) < 30.0:
			gf.face_point(_player_pos)
		gf.step(delta)
	var prev: float = _gate_prev_s
	_gate_prev_s = s
	if gate_talk == GateTalk.RELEASED:
		return
	if guards.is_empty():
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


## The certificate officer beside the wagon (founder ruling 2026-11-23): his second certificate man once his GLB is in the pack.
static func officer_model_path() -> String:
	return Ep2Extras.CHECKER_B if ResourceLoader.exists(Ep2Extras.CHECKER_B) else CLAIMANT_MODEL


## The claim clerk: the founder's new checker (2026-11-16) once his GLB is in the pack, the old clerk until then.
static func clerk_model_path() -> String:
	return Ep2Extras.CHECKER_A if ResourceLoader.exists(Ep2Extras.CHECKER_A) else CLERK_MODEL


func _person(label: String, path: String, p: Vector3) -> Ep2TownFolk:
	var folk := Ep2TownFolk.new()
	folk.name = label
	folk.looping_clips.assign(["Idle", "Talk", "Greet", "Rest", "Alert"])
	_visuals.add_child(folk)
	folk.setup(path, PERSON_HEIGHT, Color(0.35, 0.3, 0.25))
	# L9 (FIX THE SHIT 6, founder 2026-12-17: "Why's he standing in the floor"): this set `position` only, so the figure's floor stayed the
	# road's 0 and its sole-grounding pulled the door guard's boots 12 cm under the porch boards (y 0.12). It stands on the height it is
	# given, as the hall's own doorman does (Ep2AuctionHouse._person: use_height + place).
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
	else:
		_box(Vector3(0.76, 0.82, 1.75), Vector3(0.0, 1.02, 0.0), _plain(Color(0.33, 0.2, 0.11)), _horse)
	Ep2HorseCoat.apply(_horse, Ep2HorseCoat.ridden)          # the stable's pick carries to the road


func _on_setup() -> void:
	print("[EP2] auction road started")
	Ep2HeistFilm.start_fetch()                         # C12: the theft film downloads in the background while he rides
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
	_light_s = -999.0
	if _house != null and _house.built:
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
	if not _hud.search_requested.is_connected(start_rig):
		_hud.search_requested.connect(start_rig)
	_horse.visible = _mounted
	_foot_speed = walk_speed if walk_speed < MOUNTED_SPEED else _foot_speed
	walk_speed = MOUNTED_SPEED if _mounted else _foot_speed
	eye_height = MOUNTED_EYE if _mounted else FPS_EYE_HEIGHT
	_place_horse(_player_pos, ROAD_YAW)
	_advance_to(Beat.QUIET)


func _on_beat_entered(b: int) -> void:
	match b:
		Beat.QUIET: _hud.objective = "Ride south-east to the auction grounds." if _mounted else "Walk south-east to the auction grounds."
		Beat.CLAIM: _hud.objective = "A claim wagon blocks the road. Show the clerk your papers."
		Beat.SPOOK: _hud.objective = "Ride on to the auction grounds."
		Beat.ARRIVE: _hud.objective = ARRIVE_LINE + (" Hitch the horse and head for the hall." if _mounted and not _hitched else " The hall's doors are open.")
		Beat.HALL: _hud.objective = "The Gold Rush Auction · find a place on the floor and watch the block."
		Beat.JACK: _hud.objective = "That's Jack Hammer, by the claim board."
		Beat.FLEE: _hud.objective = "Jack Hammer is running for the side door!"
		Beat.AFTER: _hud.objective = ("Jack Hammer's crew drove off for the rail line with the pot." if _house != null and _house.heist != null
			else "Jack Hammer rode for the rail line.") + " Leave by the front doors when you're ready."


func start_rig(_payment: String = "") -> bool:
	if not has_player_control():
		return false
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
	if speaker != null and not _down.has(speaker.name):
		speaker.play_clip("Talk")


func _finish_claim() -> void:
	_claim_done = true
	_claim_line = CLAIM_LINES.size()
	for folk in [_clerk, _claimant]:
		if folk != null and not _down.has(folk.name):
			folk.hold_clip("Idle")
	_advance_to(Beat.SPOOK)


func _tick(delta: float) -> void:
	_build_people()
	# K7 (founder 2026-12-15): hoof falls under the horse, by its real ground speed (walk / trot / gallop)
	if _hooves == null:
		_hooves = Ep2HoofSound.new()
		add_child(_hooves)
	var ground_speed: float = Vector2(_player_pos.x - _hoof_prev.x, _player_pos.z - _hoof_prev.z).length() / maxf(delta, 0.0001)
	_hoof_prev = _player_pos
	_hooves.step(delta, ground_speed if (_mounted and not _hitched and ground_speed < 20.0) else 0.0)
	var s: float = road_s(_player_pos)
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
	_tick_horse(delta)
	# ARRIVE: the gate is only a sign now - the grounds and the hall go on in this same room
	if not _arrived and s >= ARRIVE_S:
		_arrived = true
		_advance_to(Beat.ARRIVE)
	if _mounted and not _hitched and s >= DISMOUNT_S:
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
		Ep2HeistFilm.poll()
		_tick_film(delta)
		if not ((_film != null and _film_at_door) or _film_fade > 0.0):   # the film holds the room at the door until its last frame is back
			_house.tick(delta, to_house(_player_pos), Vector3(fwd.dot(_right), fwd.y, fwd.dot(_forward)))
		# the score stops with the band while the hall is robbed (U4) and comes back with the room after
		_tick_hall_score(_house.inside(to_house(_player_pos)) and not (_house.heist != null and _house.phase in ["steal", "flee"]))
		if _house.phase == "left":
			return
	var prompt := ""
	var loot: String = _house.loot_prompt(to_house(_player_pos)) if _house != null and _house.built and has_player_control() else ""
	if loot != "":
		prompt = loot + " [E]"
	elif has_player_control() and _can_reach_xaut():
		prompt = "XAUT — Gold Mine protocol [E]"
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
		var path := "res://src/episode2/extras/audio/town/horse_whinny.ogg"
		if Ep2Extras.has(path):
			var player := AudioStreamPlayer3D.new()
			player.stream = load(path)
			player.bus = "SFX"
			_horse.add_child(player)
			player.play()
			player.finished.connect(player.queue_free)


func _place_horse(p: Vector3, yaw: float) -> void:
	_horse.position = Vector3(p.x, 0.0, p.z)
	_horse.rotation = Vector3(0, yaw, 0)


func _tick_horse(delta: float) -> void:
	if _hitched and _horse != null:
		var spot: Vector3 = from_house(Ep2AuctionHouse.HITCH + Vector3(1.3, 0, 0))
		var to_spot := Vector3(spot.x - _horse.position.x, 0, spot.z - _horse.position.z)
		var walking: bool = to_spot.length() > 0.08
		if walking:
			_horse.position += to_spot.normalized() * minf(to_spot.length(), 2.2 * delta)
			_horse.rotation.y = lerp_angle(_horse.rotation.y, atan2(to_spot.x, to_spot.z), clampf(delta * 4.0, 0.0, 1.0))
		else:
			_horse.rotation.y = lerp_angle(_horse.rotation.y, ROAD_YAW - PI * 0.5, clampf(delta * 3.0, 0.0, 1.0))     # nose to the rail
		var hc: String = "horse_walk" if walking else "horse_stand"
		if _horse_anim != null and _horse_anim.has_animation(hc) and _horse_anim.current_animation != hc:
			_horse_anim.play(hc, 0.3)
			_horse_anim.speed_scale = 1.0
		return
	if not _mounted or _horse == null:
		return
	var moved := Vector3(_player_pos.x - _horse.position.x, 0, _player_pos.z - _horse.position.z)
	var yaw: float = _horse.rotation.y
	if moved.length() > 0.002:
		yaw = lerp_angle(yaw, atan2(moved.x, moved.z), clampf(delta * 8.0, 0.0, 1.0))
	_place_horse(_player_pos, yaw)
	if _horse_anim == null:
		return
	var speed: float = moved.length() / maxf(delta, 0.0001)
	var clip: String = "horse_walk" if speed > 0.05 else "horse_stand"
	if _horse_anim.has_animation(clip) and (_horse_anim.current_animation != clip or not _horse_anim.is_playing()):
		_horse_anim.play(clip, 0.25)
	_horse_anim.speed_scale = clampf(speed / HORSE_CLIP_SPEED, 0.4, 5.5) if clip == "horse_walk" else 1.0


## Open ground either side of the road; the claim wagon holds the road until the talk is done.
func _collide(p: Vector3) -> Vector3:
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
	if _house != null and _house.built and s > PORCH_S - 45.0:
		var grounded: bool = _vel_y <= 0.0 and p.y <= _ground_y + 0.001
		var l: Vector3 = _house.collide(Vector3(d, p.y, s - PORCH_S), grounded)
		s = PORCH_S + l.z
		d = l.x
	return at(s, d) + Vector3(0, p.y, 0)


func _update_vertical(delta: float) -> void:
	# Let gravity handle ledge exits. _set_ground is for moving floors that carry the player down.
	_ground_y = _house.stage_floor(to_house(_player_pos)) if _house != null and _house.built else 0.0
	super._update_vertical(delta)


## A spoken line on the road or in the hall ("WHO: words"). FIX THE SHIT F2 (founder 2026-12-06: "The Clerk needs to actually speak!!!"):
## this used to pass `false` to speech() for every line, so the Clerk, the officer and Lil Blunt here were always text and never a voice.
## Now the line plays its recorded take in the speaker's locked voice and holds for the take; nothing is drawn. Returns the hold.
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
	if (_song_on and not _song_faded) or _hall_score_on:
		AudioManager.duck_for_speech(seconds)
	return seconds


## GM OG Smoke: on from the first frame on the road (the moment the extras have it), off at the porch, never twice.
func _tick_song(s: float) -> void:
	if not _song_on and not _song_faded and Ep2Extras.has(ROAD_SONG):
		_song_on = true
		AudioManager.crossfade_music(ROAD_SONG, SONG_FADE_IN)
	elif _song_on and not _song_faded and s >= SONG_END_S:
		_song_faded = true
		AudioManager.fade_out_music(SONG_FADE_OUT)


## The hall score follows him through the doors. Without the file in the pack the hall keeps its night bed and nothing else changes.
func _tick_hall_score(in_hall: bool) -> void:
	if in_hall and not _hall_score_on and Ep2Extras.has(HALL_SCORE):
		_hall_score_on = true
		AudioManager.crossfade_music(HALL_SCORE, HALL_SCORE_IN)
	elif not in_hall and _hall_score_on:
		_hall_score_on = false
		AudioManager.fade_out_music(HALL_SCORE_OUT)


func hall_score_on() -> bool:
	return _hall_score_on


func _on_house_phase(phase: String) -> void:
	match phase:
		"calls": _advance_to(Beat.HALL)
		"jack": _advance_to(Beat.JACK)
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
	if _house != null and _house.built and road_s(_player_pos) > ARRIVE_S - 10.0:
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
func is_hitched() -> bool: return _hitched
func house() -> Ep2AuctionHouse: return _house
