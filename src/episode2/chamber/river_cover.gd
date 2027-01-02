class_name RiverCoverChamber
extends Ep2Interlude
enum Beat { APPROACH, OVERLOOK, RUN, DOCK, DONE, BLOCKED }

const LAKE_OFFSET := Vector3(-21.0, 0.5, -240.0)     # a point of the lake room + this = the same point here
const RIDGE_SHADOW_DISTANCE := 160.0                 # m: how far the ridge's sun draws shadows (its long cliff views)
const RIDGE_SHADOW_EASE_S := 6.0                     # s: after the lake hands over, its 90 m shadows ease out to the ridge's
const LAKE_CLIP_Z := 188.0                           # the lake's far hills stop here (lake axes): the run's river valley begins past them
const RIVER_POINTS: Array = [Vector2(0, -94), Vector2(2, -70), Vector2(5, -50), Vector2(6, -30), Vector2(0, 0), Vector2(-4, 40), Vector2(-13, 80),
	Vector2(-10, 100), Vector2(4, 124), Vector2(5, 150), Vector2(-2, 180), Vector2(-6, 205), Vector2(-8, 236), Vector2(-6, 262),
	Vector2(-14, 300), Vector2(-38, 340), Vector2(-84, 372), Vector2(-150, 392), Vector2(-240, 400)]
const RIVER_HALF := 7.0
const LAUNCH_POINT := Vector2(0, 0)          # gate 1: the launch pool, under the first overlook
const EDDY_1 := Vector2(-11, 96)             # waits here for the move to the bend ledge
const BEND_POINT := Vector2(4, 124)          # gate 2: the bend and its rapids
const EDDY_2 := Vector2(-4, 196)             # waits here for the move to the dock ledge
const DOCK_APPROACH := Vector2(-8, 236)      # gate 3
const DOCK_POINT := Vector2(-6, 262)         # the lower dock, under the crane
const GATE_NAMES := ["LAUNCH POOL", "THE BEND", "DOCK APPROACH"]
## The ridge path (x, y, z): out of Logan's overlook (the first point IS that path, moved by LAKE_OFFSET) it climbs to the high ground on the
## west bank, then drops twice to a new ledge (the relocates).
const RIDGE_POINTS: Array = [Vector3(-29, 6.5, -179), Vector3(-30, 8.5, -140), Vector3(-32, 17, -90), Vector3(-34, 22, -60), Vector3(-35, 22, -26),
	Vector3(-35, 22, -8), Vector3(-34, 22, 4), Vector3(-35, 22, 40), Vector3(-37, 21.5, 80),
	Vector3(-36, 21, 96), Vector3(-32, 15, 112), Vector3(-30, 15, 124), Vector3(-31, 15, 160), Vector3(-30, 14.5, 196), Vector3(-27, 13, 212),
	Vector3(-24, 8, 228), Vector3(-22, 8, 241)]                 # ends at the last overlook: the dock below stays in clear view
const RIDGE_HALF := 3.0
## Walking home after the dock: this close to the ridge's first point (Logan's path) he is back on the lake's own ground.
const HOME_S := 1.5
const RIDGE_RUT_OFFS: Array = [-1.3, -0.8, 0.0, 0.8, 1.3]
const RIDGE_RUT_SHADE: Array = [1.0, 1.0, 0.72, 0.9, 0.72, 1.0, 1.0]
const RIDGE_STEP := 2.0                      # the ridge skin's cross-sections along the path (m)
const CLIFF_ROWS := 6                        # the cliff's ledges from the lip to the bank
const MARKER := Vector3(-35, 22, -8)         # the DAY-88 cairn and post: crossing it arms the run
## The three overlooks stand on the cliff lip (the river side of the path), so the eye clears the edge and sees the water below.
const OVERLOOKS: Array = [Vector3(-31.4, 22, 4), Vector3(-27.4, 15, 124), Vector3(-19.6, 8, 238)]
const OVERLOOK_R := 4.5
const SPAWN := Vector3(-29, 6.5, -179)
## Pacing: the crate's drift (m/s) per gate while bears are on it / once its wave is down; the rapids are the slowest and most exposed.
const DRIFT := [[1.1, 2.4], [0.7, 1.8], [0.9, 2.0]]
const WAVES := [4, 7, 10]                    # swimmers per gate
const RIVER_BEARS_MOST := 9                   # a gate's next swimmer waits in the wood while this many of its bears are out
const DIRECTOR_GAP := 1.0
const DIRECTOR_FLOOR := 2
const DIRECTOR_MAX := 3                       # never more than this many of the director's on the river at once
const DIRECTOR_AHEAD := 60.0                  # m ahead of the crate a director's bear comes off the bank: it has to swim in
const OBSTACLES: Array = [["rock", 50.0, 6], ["jam", 107.0, 8], ["rock", 166.0, 6], ["rock", 221.0, 6]]
const GATE_AT: Array = [Vector2(0, 0), Vector2(-11, 96), Vector2(-4, 196)]     # where the crate starts each gate (LAUNCH_POINT, EDDY_1, EDDY_2)
const CRATE_HALF_LEN := 1.0                   # from the crate's middle to its bow, along the current
const ROCK_SIZE := Vector3(5.8, 3.4, 3.6)     # the breakable boulder: across, high (bed to top), along the river
const JAM_HALF := Vector3(8.0, 0.75, 1.3)     # the jam's hit volume: across (bank to bank), high, along the river
const PINNED_SWAY := 0.22                     # rad: how far the pinned crate swings round in the current
const ARCHERS := [1, 2, 3]                   # bow bears on the far bank per gate: they have the reach to hit the ridge
const RAFT_CREWS := [[2, 1], [2, 1, 2], [2, 2, 1, 1]]   # the first two of a gate hook the crate; the rest hang back and shoot
## What each man of those crews does: "gunman" fires from his feet and from one knee and ducks between shots, "rifle" keeps a long gun
## shouldered, "prone" snipes from his belly, "kneel" snipes from one knee.
const RAFT_ROLES := [[["gunman", "prone"], ["rifle"]], [["rifle", "prone"], ["rifle"], ["gunman", "prone"]],
	[["gunman", "prone"], ["gunman", "kneel"], ["rifle"], ["kneel"]]]
const RAFT_SHOOTERS := [2, 2, 3]            # raft men who may draw at once whatever the ridge is doing
const SNIPER_TELL := 1.9                    # a raft sniper's long, steady aim (his glint)
const SNIPER_RELOAD := 4.6
const SNIPER_HIT_CHANCE := 0.38
const SNIPER_RANGE := 130.0
## The ridge posts whose man lies on his belly with a Sharps instead of standing.
const PRONE_POSTS := [2, 4, 9, 11]
const RAFT_RANK := 7.5                        # m the second rank keeps behind the first
const RAFT_MEN := 2                          # the most men one raft carries
const RIFLEMAN_MODEL := "res://src/episode2/extras/river_assets/hammer_rifleman.glb"
const RIFLE_MUZZLE := Vector3(-0.194, 0.836, 0.422)
const HAMMER_LOOKS: Array = [
	{"body": "rifle", "height": 1.86, "build": 1.00, "tint": Color(1.0, 1.0, 1.0)},
	{"body": "pistol", "coat": 0, "height": 1.78, "build": 1.10, "tint": Color(0.80, 0.84, 0.92)},
	{"body": "rifle", "height": 1.79, "build": 1.12, "tint": Color(0.86, 0.80, 0.70)},
	{"body": "pistol", "coat": 1, "height": 1.88, "build": 0.93, "tint": Color(1.0, 0.90, 0.78)},
	{"body": "rifle", "height": 1.92, "build": 0.95, "tint": Color(0.74, 0.80, 0.76)},
	{"body": "pistol", "coat": 2, "height": 1.82, "build": 1.04, "tint": Color(0.92, 0.82, 0.86)},
	{"body": "rifle", "height": 1.83, "build": 1.06, "tint": Color(0.95, 0.86, 0.80)},
	{"body": "rifle", "height": 1.76, "build": 1.16, "tint": Color(0.80, 0.76, 0.72)},
	{"body": "pistol", "coat": 1, "height": 1.75, "build": 1.13, "tint": Color(0.86, 0.80, 0.74)},
	{"body": "rifle", "height": 1.89, "build": 1.10, "tint": Color(0.70, 0.72, 0.78)},
	{"body": "pistol", "coat": 2, "height": 1.90, "build": 0.96, "tint": Color(0.84, 0.88, 0.80)},
	{"body": "pistol", "coat": 0, "height": 1.84, "build": 1.00, "tint": Color(0.90, 0.86, 0.80)},
	{"body": "pistol", "coat": 1, "height": 1.80, "build": 1.06, "tint": Color(0.82, 0.80, 0.86)},
	{"body": "pistol", "coat": 2, "height": 1.77, "build": 1.09, "tint": Color(0.94, 0.88, 0.78)},
]
const ARCHER_DRAW := Ep2BearKit.LOOSE_AT     # the visible draw is the warning: step aside and the arrow misses
const ARCHER_POST := 7.9                     # m from the river's centre line: he shoots from in front of the brush, in plain view
const ARCHER_SHIFT := Vector2(7.0, 12.0)     # m along the bank he runs between two shots
const ARCHER_RELOAD := 4.6
const ARROW_HIT_CHANCE := 0.3
const ARROW_SPEED := 34.0
const ARROW_HIT_RADIUS := 1.0                # the arrow goes where he stood when it was loosed
const MAN_TELL := 1.1                        # a raft man's raised revolver and glint
const MAN_RELOAD := 3.4
const PISTOL_RELOAD := 2.3
const PISTOL_HIT_CHANCE := 0.12
const PISTOL_TELL := 0.8
const MAN_HIT_CHANCE := 0.2                  # a revolver from a moving raft at this range
const MAN_RANGE := 90.0
const SHOOTERS_AT_ONCE := 1                  # one gun on him at a time: he can answer it, and killing the shooters is what stops them
## G10: guns allowed on him at once, by gate (index 0 = before the run, then gates 0, 1, 2). Gate 1 matches F10's single gun.
const SHOOTERS_BY_GATE: Array = [1, 2, 3, 4]
const RAFT_SPEED := 2.6
const RAFT_HP := 6
const RAFT_BOX := AABB(Vector3(-1.25, -0.2, -2.2), Vector3(2.5, 0.42, 4.4))   # the five lashed logs, raft frame
const WATER_Y := 0.32                        # the water's surface over the river line (the RiverWater ribbon's lift)
const RIVER_AUDIO := "res://src/episode2/extras/audio/river/"   # tools/ep2_audio/synth_river_hits.py (streamed)
const RAFT_DRAIN := 0.45                     # a raft's hook on the crate counts this many bears aboard while his men live
const ROPE := preload("res://src/episode2/actors/ep2_river_rope.gd")
const GUNMAN := preload("res://src/episode2/actors/ep2_gunman_pose.gd")
const STANCE := preload("res://src/episode2/actors/ep2_rifle_stance.gd")
const BOARD_TIME := 18.0                     # bear-seconds from mid-river to the trees: one bear 18 s, three together 6 s
const HAUL_CREW := 3.0                       # more hands than this get in each other's way
const HAUL_M := 15.0                         # from mid-river to the tree line on the far bank
const HAUL_LAND := 0.7                       # over the ground they drag it slower
const HAUL_BACK := 0.9                       # bear-seconds a second the current gives back while nobody has hold of it
const BANK_Y := 0.25
const ROPE_REACH := 105.0                    # from a barrack to the crate
const ROPE_NEEDED := 0.10                    # share of the haul from which the rope is offered
const ROPE_HOLD := 0.35                      # share of their pull left while his line is on it
const HEAVE_PULL := 2.0                      # bear-seconds one heave takes back
const THROW_ASSIST_DEG := 11.0                # looking this close to the Shipment, the hook finds it; wider, it goes where he looked
const HIP_ASSIST_DEG := 1.3                  # from the hip a man this close to the reticle is hit where the reticle is
const BEAR_HEIGHT := 2.2
const SWIM_SPEED := 1.6
const LURK_SPEED := 2.6                      # through the wood towards the water, the trees shaking over him
const LURK_WAIT := Vector2(0.45, 1.0)        # s he holds in the brush at the wood's edge before he breaks out of it
const CHARGE_SPEED := 4.9
const FLANK_AT := 13.0                       # m along the river to the Shipment beyond which he runs the bank before he goes in
const FLANK_MAX := 14.0
const LEAP_S := 0.85
const LEAP_IN := 4.6                         # m inside the water's edge a leaping bear comes down
const SWIM_Y := -0.95
const BOARD_Y := -0.75
const WOOD_EDGE := 13.3                      # m from the river's centre line: the last cover, behind the brush
const RIDGE_BEAR_SPEED := 3.2
const RIDGE_BEAR_AGGRO := 28.0               # the ledge bear holds its ground until he comes down within this range
const LOOK_DOT := 0.93                       # how squarely he must look at the launch pool
const LOOK_HOLD := 0.5
const UTAH_HEIGHT := 1.85
const FLAG_SIZE := Vector2(1.8, 1.2)         # F10: the GM logo flag on the Shipment, big enough to read through the Sharps scope
const DOCK_DECK := Vector3(-13, 1.2, 262)
const UTAH_LINE := "river_utah_dock"
const RICH_LINE := "I'll take it from here, Lil Blunt. Fine shooting up there."
const RICH_START := Vector3(-9.0, 0.0, -0.6)
const RICH_WATCH := Vector3(-0.75, 0.0, 1.05)    # F10: beside Utah at the crane, the two of them waiting together (was across the deck)
const RICH_DOOR := Vector3(-9.9, 0.0, 2.92)     # where the Shipment is set down: on the line from the pad through the middle of the doorway
const RICH_SPEED := 1.25
const RICH_LIFT_S := 1.3
const RICH_CARRY_UP := 0.25                  # the crate's base over the floor while carried: the bars at a hanging hand's height
const RICH_COLLECT_MAX := 46.0               # the dock beat never waits longer than this for the two of them
const HOOK_TIP := Vector3(8.4, 5.78, 0.0)     # the boom's end (the sheave): where the hook comes down over the water
const HOOK_REST_Y := 3.35                    # the hook's height over the deck at rest
const HOOK_PAD := Vector3(4.35, 0.10, 0.0)   # the landing pad under the boom
const HOOK_SPEED := 1.65                      # m/s down, up and along the boom
const HOOK_LIFT := 1.6                       # how high over the deck the crate is lifted before it comes in
const HOOK_CONTACT := 0.04                   # the hook is ON the ring within this
const CARRY_SPEED := 0.95                    # m/s, two men with a crate between them
const HAND_CONTACT := 0.07                   # a hand is ON its handle within this
const UTAH_CRANE_SPEED := 1.25
const UTAH_CRANE := Vector3(0.5, 0.0, 1.8)   # where he stands to work the crane
const STAND_OFF := {-1.0: 0.42, 1.0: 0.50}    # a carrier's centre from his end of the crate (Rich's back to it, Utah's knees clear of it)
const GRIP_OUT := {-1.0: 0.32, 1.0: 0.30}     # his hands from that end, along the bars
const GRIP_ACROSS := 0.30                    # each bar from the middle: he stands between the two, one in each hand
const BAR_OUT := 0.46                        # how far the bars stand out of the crate's end
const BAR_UP := 0.68                         # the bars over the crate's base
const HANG := {"rich": 0.93, "utah": 0.92}    # a man's palm over the floor, standing with his arms down
const STOOP_S := 1.0                         # bending to the bars, and straightening from them
const STOOP_MAX := 0.36                      # m the hips go down at most
const PALM_CONTACT := 0.02
const LINE_GAP := 0.45                       # between Rich's line and Utah's
var _river_pts := PackedVector3Array()
var _river_arc := PackedFloat32Array()
var _river_total: float = 0.0
var _ridge_arc := PackedFloat32Array()
var _crate: Node3D
var _crate_s: float = 0.0
var _crate_board: float = 0.0
var _launched: bool = false
var _launch_delay: float = 0.0
var _look_t: float = 0.0
var _gate: int = -1                          # 0..2 once the run is live
var _gates_passed: int = 0
var _wave_spawned: bool = false
var _wave_left: int = 0
var _quiet_t: float = 0.0                    # H12: seconds with nothing after him or the Shipment
var _director_n: int = 0                     # H12: how many the director has sent this run
## H12: per second of the run, how many live threats were on him or the Shipment (the gate's time-series).
var threat_log: PackedInt32Array = PackedInt32Array()
var _threat_log_t: float = 0.0
var _spawn_queue: Array = []
var _spawn_t: float = 0.0
var _bears: Array = []                       # dictionaries: actor, state, hp, side, lateral, board, swipe_t, ridge
var _bears_root: Node3D
var _ridge_scrapes: Array = [false, false]
var _health: int = 3
var _invuln: float = 0.0
var _shot_mercy: float = 0.0                  # after a round lands, the next ones crack past him until this runs out
var _losses: int = 0
var _downs: int = 0
var _gate_ammo: Dictionary = {}
var _gate_marks: Dictionary = {}              # gate -> what he had when it first opened (rounds, crate scratches, purse, music)
var _falling_back: bool = false               # the Shipment was lost: the one time the gate index may go down
var _gate_cleared: bool = false               # this gate's wave is down: the crate's place in the eddy is banked, a fall never undoes it
var _tip_warned: bool = false
var _utah: Ep2TownFolk
var _utah_t: float = -1.0
var _rich: Ep2TownFolk
var _fight: Ep2DockFight = null
var _says: Ep2RiverSays = null
var _rich_state: String = ""        # "" -> arrive -> watch (<-> fight) -> to_crate -> lift -> carry -> set -> talk -> gone
var _crate_carried: bool = false
var _crane_rope: Node3D = null
var _crane_hook: Node3D = null
var _crane_trolley: Node3D
var _hoist_dwell: float = 0.0
var _hoist: String = ""                       # "" -> lower -> lift -> traverse -> set -> done
var _hook_at: Vector3 = Vector3.ZERO           # the hook's ring, world
var _ring_off: Vector3 = Vector3.ZERO          # lifting eye in the shipment frame
var _crate_half: Vector3 = Vector3(0.5, 0.4, 0.4)
var _set_at: float = -1.0                      # dock time the crate was set on the pad
var _utah_state: String = ""                   # "" -> arrive -> crane (<-> fight) -> to_crate -> grip -> carry -> set -> talk -> return -> door
var _carry_c: Vector3 = Vector3.ZERO           # the two-man carry: the crate's centre on the deck (world)
var _carry_dir: Vector3 = Vector3.FORWARD
var _carry_lift: float = 0.0
var _wear: Ep2ShipmentWear
var _gate_wear: Dictionary = {}               # the crate's scratches as the gate opened (a retry puts them back)
var _stoop: Dictionary = {}                   # "rich"/"utah" -> Ep2LoadStoop
var _bend: Dictionary = {"rich": 0.0, "utah": 0.0}
var _set_down: float = 0.0                    # 0 carried .. 1 on the warehouse floor
var _way: Dictionary = {}                     # "rich"/"utah" -> the points left on his way round to his end
var _ik_carry: Dictionary = {}                 # "rich"/"utah" -> Ep2ArmIK (Rich's right hand, Utah's left)
## Evidence (tests): the hook's distance from the ring when it took hold, any crate move before a contact, the worst hand shortfall carried
var hook_contact_d: float = INF
var crate_moved_early: bool = false
var carry_worst_hand: float = 0.0
var hands_on_at_lift: float = INF
var carry_frames: int = 0
var carry_walk_frames: int = 0               # frames both men were in their walk clip while the crate moved
var both_on_dock: bool = false               # Rich and Utah were both on the deck when the crate was set
var _carry_yaw_hoist: float = 0.0
var _carry_distance: float = 0.0
var _grips: Array = []                         # per end (0 Rich's front, 1 Utah's back): {"Right": crate-local, "Left": crate-local}
var _palm_local: Dictionary = {}               # "<who>:<side>" -> the palm's centre in that hand bone's frame
var palm_worst: float = 0.0                    # evidence (tests): the worst palm-to-bar gap carried, metres
var palm_on_at_lift: float = INF
var line_after_carry: bool = false             # (F10, superseded by G4) Rich spoke only after the crate went in
var _voice_t: float = -1.0
var voice_contact_at: float = -1.0              # evidence: the dock clock when both men's palms were on the bars
var voice_rich_at: float = -1.0                 # ...when Rich's first word began
var voice_utah_at: float = -1.0                 # ...when Utah's began
var lines_while_carrying: int = 0               # evidence: lines begun while the crate was still in their hands
var _line_t: float = 0.0                              # when Rich's line began (after the let-go and the turn)
var _talk_t: float = -1.0
var _lines_said: int = 0
var _dock_t: float = -1.0
var _dock_view: bool = false
var _blocked_reason: String = ""
var _water_loop: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()
var _obstacles: Array = []
var attack_log: PackedInt32Array = PackedInt32Array()
var _attacks_now: int = 0
var gate_log: Array = []
var _pinned_on: int = -1
var _bump: float = 0.0
var debug_no_ranged: bool = false
var _rafts: Array = []                       # dictionaries: node, s, lateral, men (Array), hooked
var _raiders: Array = []                     # Hammer's men: folk, raft, state, tell, cool, aim, hp, gun, glint (+ fall once overboard)
var _ray_t: float = INF                      # distance along the last _raider_on_ray / _bear_on_ray / _raft_on_ray hit
var _arrows: Array = []                      # node, from, to, t, flight
var _valley: MeshInstance3D
var _lake_root: Node3D
var _lake_visuals: Node3D                       # the lake standing behind the ridge (adopted on the first climb, lent on a revisit)
var _lent_from: Node3D
var _lent_horse: Node3D
var _ridge_sections: Array = []              # [centre, mitred offset toward the river, arc] along the ridge skin
var _rock_mesh: Mesh                         # the Tripo sandstone (Ep2Extras.RIVER_ROCK), loaded once
var _rock_mat: StandardMaterial3D

func _init() -> void:
	_says = Ep2RiverSays.new()
	_says.room = self
	title_card = "DAY-88 RIVER"
	viewmodel_exposure = 0.85
	camera_min = Vector3(-300, -5, -420)
	camera_max = Vector3(260, 150, 460)

func _chamber_id() -> String: return "river_cover"
func _beat_label(b: int) -> String: return Beat.keys()[clampi(b, 0, Beat.size() - 1)]
func _gun_in_the_sun() -> bool:
	return true

## Each step stays short (ep2-no-blackouts: a step over ~100 ms is a visible hitch in the room he is walking through), so the ridge's
## overlooks and dressing are steps of their own.
func _build_steps() -> Array: return [_light, _build_land, _build_river, _build_ridge, _build_overlooks, _dress_ridge, _build_far_wood, _build_near_wood, _build_marker, _build_dock, _build_dock_ride,
	_step_utah, _step_rich, Ep2HammerLoadout.warm_sharps, Ep2HammerLoadout.warm_winchester, Ep2HammerLoadout.warm_rifleman_cut, Ep2LilBluntArms.warm_bare_fist.bind(true), Ep2LilBluntArms.warm_bare_fist.bind(false), _prepare_archer, _prepare_bow, _prepare_raft_crew,
	Ep2HammerLoadout.warm_bend.bind(10), Ep2HammerLoadout.warm_bend.bind(20), Ep2HammerLoadout.warm_bend.bind(30), Ep2HammerLoadout.warm_bend.bind(40),
	_make_rope, _man_the_ridge, _man_the_wood]     # G10: the ridge Sharps paid off-frame

# --- the set ------------------------------------------------------------------------------------------------------------------

func _light() -> void:
	var env := Environment.new()
	_env_node.environment = env
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.30, 0.46, 0.62)
	sky_mat.sky_horizon_color = Color(0.74, 0.76, 0.72)
	sky_mat.ground_horizon_color = Color(0.45, 0.42, 0.33)
	sky_mat.ground_bottom_color = Color(0.14, 0.12, 0.09)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.60, 0.56)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	Ep2SharedFacts.hold_light_path(env)
	env.fog_enabled = true
	env.fog_light_color = Color(0.70, 0.70, 0.64)
	env.fog_density = 0.0012
	_sun.rotation_degrees = Vector3(-38, 52, 0)
	_sun.light_color = Color(1.0, 0.90, 0.74)
	_sun.light_energy = 1.3
	Ep2SunShadows.open_air(_sun, RIDGE_SHADOW_DISTANCE)

func _mat(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

## A photo-scanned set (Ep2Pbr) in `color`, or the flat colour while the streamed pack is not mounted.
func _pbr(set_id: String, color: Color, tile_m: float, roughness: float = 0.9) -> StandardMaterial3D:
	var m: StandardMaterial3D = Ep2Pbr.make(set_id, color, tile_m) if Ep2Pbr.available() else null
	return m if m != null else _mat(color, roughness)

## The Tripo sandstone (one 1 m piece, shared by the overlooks, the cliff, the banks, the rapids and the cairn). False before the pack mounts.
func _rock_ready() -> bool:
	if _rock_mesh != null:
		return true
	if not Ep2Extras.has(Ep2Extras.RIVER_ROCK):
		return false
	var scene: Node3D = (load(Ep2Extras.RIVER_ROCK) as PackedScene).instantiate()
	var mi: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	_rock_mesh = mi.mesh
	var src: Material = mi.get_active_material(0)
	_rock_mat = (src as StandardMaterial3D).duplicate() if src is StandardMaterial3D else _mat(Color(0.6, 0.45, 0.3))
	_rock_mat.vertex_color_use_as_albedo = true         # each placement's own tone (a MultiMesh instance colour)
	scene.free()
	return true

## One sandstone at `at` (its base; sink it yourself), `size` metres. Nothing before the pack mounts.
func _rock(parent: Node3D, at: Vector3, size: Vector3, yaw: float, label: String, tone: Color = Color.WHITE) -> MeshInstance3D:
	if not _rock_ready():
		return null
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = _rock_mesh
	var m: StandardMaterial3D = _rock_mat.duplicate()
	m.vertex_color_use_as_albedo = false
	m.albedo_color = m.albedo_color * tone
	mi.material_override = m
	mi.position = at
	mi.rotation.y = yaw
	mi.scale = size
	parent.add_child(mi)
	_solid_rock(Ep2ShotLine.relative(mi, self), label)
	return mi

## G10 shot truth: a sandstone stops a round - the ellipsoid inside its mesh's box (a rounded rock does not fill its corners).
func _solid_rock(xf: Transform3D, label: String) -> void:
	var box: AABB = _rock_mesh.get_aabb()
	shot_line.add_ellipsoid(xf * Transform3D(Basis.from_scale(box.size * 0.5 * 0.9), box.get_center()), 1.0, label)

## Many sandstones in one draw: [position (base), size, yaw] each, a gentle tone spread so no two read alike.
func _rocks(parent: Node3D, placements: Array, label: String) -> void:
	if placements.is_empty() or not _rock_ready():
		return
	var xfs: Array = []
	var tones: Array = []
	for i in placements.size():
		var p: Array = placements[i]
		xfs.append(Transform3D(Basis(Vector3.UP, float(p[2])).scaled(p[1]), p[0]))
		var k: float = 0.82 + 0.18 * float((i * 7) % 5) / 4.0
		tones.append(Color(k, k * (0.97 + 0.03 * float(i % 3)), k * 0.96))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _rock_mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, tones[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = mm
	node.material_override = _rock_mat
	parent.add_child(node)
	var frame: Transform3D = Ep2ShotLine.relative(node, self)
	for i in xfs.size():
		_solid_rock(frame * (xfs[i] as Transform3D), "%s%d" % [label, i])

## Ground everywhere (the banks), a long reach of the river valley.
func _build_land() -> void:
	var plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2400, 2400)
	plane.mesh = pm
	var floor_mat := _mat(Color(0.40, 0.66, 0.28))         # the green the lake's floor has: this is the same country, not the desert
	floor_mat.metallic_specular = 0.06                     # grass does not glare toward the sun (lake_ground.gdshader)
	if ResourceLoader.exists(Ep2LakeLandscape.FLOOR):
		floor_mat.albedo_texture = load(Ep2LakeLandscape.FLOOR)
		floor_mat.uv1_scale = Vector3(480.0, 480.0, 1.0)
	plane.material_override = floor_mat
	plane.position = Vector3(20, 0.25, 120)
	plane.name = "Valley"
	_visuals.add_child(plane)
	_valley = plane
	# a treeline behind the ridge; both banks have their own dense wood (_build_far_wood, _build_near_wood)
	var at: Array = []
	for i in 34:
		var z: float = -30.0 + i * 9.0
		if i % 2 == 0:
			at.append(Vector3(-58.0 - float(i % 5) * 4.0, 0.25, z + 3.0))
	_build_treeline(at)
	_build_railway()

## The wood the bears come out of: the far bank, then the strip between the ridge's foot and the water.
var _wood: Ep2RiverWood

func _build_far_wood() -> void:
	_wood = Ep2RiverWood.new()
	_visuals.add_child(_wood)
	_wood.setup(river_point, river_right, _river_total, ridge_nearest)
	await _wood.grow(-1.0)

func _build_near_wood() -> void:
	await _wood.grow(1.0)

## The lake's own firs, once the streamed kit is here; cones hold their places until then.
func _build_treeline(at: Array) -> void:
	if Ep2Extras.has(Ep2LakeLandscape.KIT):
		var kit: Node3D = (load(Ep2LakeLandscape.KIT) as PackedScene).instantiate() as Node3D
		var landscape := Ep2LakeLandscape.new()
		var placements: Array = []
		for i in at.size():
			placements.append(Transform3D(Basis(Vector3.UP, float(i) * 2.4).scaled(Vector3.ONE * (0.7 + 0.35 * float(i % 3))), at[i]))
		for piece in ["Wood", "Needles"]:
			var template: MeshInstance3D = kit.find_child("FirA_" + piece, true, false) as MeshInstance3D
			landscape._instances(_visuals, template.mesh, placements, landscape._bark() if piece == "Wood" else landscape._foliage(Ep2LakeLandscape.BRANCH, 12.0, 0.1), "RidgeFir_" + piece)
		kit.free()
		return
	var trunk_mat := _mat(Color(0.30, 0.20, 0.12))
	var leaf_mat := _mat(Color(0.16, 0.30, 0.17))
	for i in at.size():
		_pine(at[i], 7.0 + float(i % 4), trunk_mat, leaf_mat)

func _pine(at: Vector3, h: float, trunk_mat: Material, leaf_mat: Material) -> void:
	var t := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.18
	tm.bottom_radius = 0.28
	tm.height = h * 0.35
	t.mesh = tm
	t.material_override = trunk_mat
	t.position = at + Vector3(0, h * 0.175, 0)
	_visuals.add_child(t)
	var c := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = h * 0.22
	cm.height = h * 0.8
	c.mesh = cm
	c.material_override = leaf_mat
	c.position = at + Vector3(0, h * 0.6, 0)
	_visuals.add_child(c)

func _build_railway() -> void:
	var rail: Array = [Vector2(36, 300), Vector2(-4, 372), Vector2(-64, 414), Vector2(-150, 436), Vector2(-260, 444)]
	var pts: PackedVector3Array = Ep2LakeRoad.smooth(rail, 3.0)
	var bed := Ep2LakeRoad.ribbon(_visuals, pts, 5.0, _mat(Color(0.36, 0.33, 0.27)), 0.34)
	bed.name = "FarRailwayBed"
	var iron := _mat(Color(0.20, 0.17, 0.15), 0.5)
	for side in [-0.8, 0.8]:
		Ep2LakeRoad.ribbon(_visuals, _offset_line(pts, side), 0.14, iron, 0.46).name = "FarRail"
	var tie := _mat(Color(0.26, 0.17, 0.10))
	for i in range(0, pts.size() - 1, 2):
		var t: Vector3 = pts[i + 1] - pts[i]
		var box := _box(Vector3(2.5, 0.1, 0.32), pts[i] + Vector3(0, 0.40, 0), tie)
		box.rotation.y = atan2(t.x, t.z)
	for i in range(0, pts.size(), 9):                       # telegraph poles: they read as a railway at any distance
		_box(Vector3(0.16, 5.0, 0.16), pts[i] + Vector3(4.0, 2.6, 0), tie)
		_box(Vector3(1.3, 0.1, 0.1), pts[i] + Vector3(4.0, 4.8, 0), tie)

func _offset_line(pts: PackedVector3Array, side: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		out.append(pts[i] + Vector3(d.z, 0, -d.x) * side)
	return out

## The river: a riverbed ribbon, the water over it, white water at the bend.
func _build_river() -> void:
	_river_pts = Ep2LakeRoad.smooth(RIVER_POINTS, 1.0)
	_river_arc.resize(_river_pts.size())
	_river_total = 0.0
	for i in _river_pts.size():
		if i > 0:
			_river_total += _river_pts[i - 1].distance_to(_river_pts[i])
		_river_arc[i] = _river_total
	var bed_mat: StandardMaterial3D = _mat(Color(0.16, 0.17, 0.11))
	var stones: StandardMaterial3D = Ep2Pbr.natural("riverbed_stones", 2.6, 0.75)        # the stony bed through the water
	if stones != null:
		bed_mat = stones
	var bed := Ep2LakeRoad.ribbon(_visuals, _river_pts, RIVER_HALF * 2.0 + 6.0, bed_mat, 0.27)
	bed.name = "RiverBed"
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.13, 0.29, 0.33, 0.88)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.roughness = 0.08
	water_mat.metallic = 0.25
	var water := Ep2LakeRoad.ribbon(_visuals, _river_pts, RIVER_HALF * 2.0, water_mat, 0.32)
	water.name = "RiverWater"
	if Ep2Slice.due(): await Ep2Slice.next()
	await _build_banks()
	if Ep2Slice.due(): await Ep2Slice.next()
	var foam := _mat(Color(0.86, 0.90, 0.88), 0.5)
	var rapids: Array = []
	for i in 14:
		var s: float = river_s_of(BEND_POINT) - 14.0 + i * 2.6
		var p: Vector3 = river_point(s) + river_right(s) * (float((i * 7) % 11) - 5.0)
		if i % 2 == 1 and _rock_ready():                     # the bend's boulders: real stone breaking the water, foam on the rest
			var k: float = 0.9 + 0.25 * float(i % 3)
			rapids.append([p + Vector3(0, 0.32 - 0.4 * k, 0), Vector3(k * 1.3, k, k * 1.1), float(i) * 2.1])
			continue
		var rock := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.6 + 0.25 * float(i % 3)
		sm.height = sm.radius * 1.1
		rock.mesh = sm
		rock.material_override = foam if i % 2 == 0 else _mat(Color(0.36, 0.34, 0.31))
		rock.position = p + Vector3(0, 0.25, 0)
		if i % 2 == 0 and _rock_ready():                     # white water breaking round the boulders: low, soft, half seen through
			var spray := _mat(Color(0.92, 0.95, 0.94, 0.55), 0.6)
			spray.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			rock.material_override = spray
			rock.scale = Vector3(0.9, 0.3, 0.6)
			rock.position.y = 0.3
		rock.name = "Rapids%d" % i
		_visuals.add_child(rock)
	_rocks(_visuals, rapids, "RapidsRocks")
	_river_rocks.append_array(_rock_bodies(rapids))
	_build_obstacles()                                     # J10: the boulders and the log jam the crate fetches up against

var _river_rocks: Array = []                 # [Vector2, radius]: stones a bear goes round, on the banks and in the rapids

## The stones of a placement list big enough to be in a bear's way.
func _rock_bodies(placements: Array) -> Array:
	var out: Array = []
	for r in placements:
		var size: Vector3 = r[1]
		if size.y >= 0.5:
			out.append([Vector2((r[0] as Vector3).x, (r[0] as Vector3).z), maxf(size.x, size.z) * 0.42])
	return out

## The banks, as the sniper sees them along the three gates: a dark wet line where the water meets the ground, a dry stony bank above
## it, both falling away under the valley grass so there is no edge. Only past the lake's own ground (that part is the lake's outflow).
func _build_banks() -> void:
	var wet: StandardMaterial3D = Ep2Pbr.natural("bank_wet", 2.4, 0.9)
	var dry: StandardMaterial3D = Ep2Pbr.natural("bank_dry", 4.2, 0.55)
	if wet == null or dry == null:
		return
	var noise := FastNoiseLite.new()
	noise.seed = 188
	noise.frequency = 0.06
	# [offset from the water's centre line, height]: under the water's edge, the wet line, the dry bank, down under the grass
	var profile: Array = [[RIVER_HALF - 1.0, 0.2], [RIVER_HALF + 0.9, 0.4], [RIVER_HALF + 2.6, 0.5], [RIVER_HALF + 5.0, 0.62],
		[RIVER_HALF + 10.0, 0.42], [RIVER_HALF + 14.0, 0.12]]
	var start_z: float = LAKE_OFFSET.z + LAKE_CLIP_Z + 4.0
	for side in [-1.0, 1.0]:
		if Ep2Slice.due(): await Ep2Slice.next()
		var sts: Array = [SurfaceTool.new(), SurfaceTool.new()]
		for st in sts:
			(st as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
		var prev: Array = []
		for i in _river_pts.size():
			var p: Vector3 = _river_pts[i]
			if p.z < start_z:
				continue
			var tangent: Vector3 = _river_pts[mini(i + 1, _river_pts.size() - 1)] - _river_pts[maxi(i - 1, 0)]
			tangent.y = 0.0
			tangent = tangent.normalized()
			var out: Vector3 = Vector3(tangent.z, 0, -tangent.x) * side
			var n: float = noise.get_noise_2d(float(i), side * 50.0)
			var row: Array = []
			for k in profile.size():
				var pr: Array = profile[k]
				var off: float = float(pr[0]) + (0.0 if k < 2 else n * (1.0 + float(k)))     # the wet line follows the water; the rest wanders
				row.append(p + out * off + Vector3(0, float(pr[1]) + (0.0 if k < 2 else 0.08 * n), 0))
			if not prev.is_empty():
				for k in profile.size() - 1:
					var a: Vector3 = prev[k]
					var b: Vector3 = prev[k + 1]
					var c: Vector3 = row[k + 1]
					var d: Vector3 = row[k]
					if side > 0.0:
						_quad(sts[0 if k < 2 else 1], a, b, c, d, Color.WHITE)
					else:
						_quad(sts[0 if k < 2 else 1], b, a, d, c, Color.WHITE)
			prev = row
		var mesh := ArrayMesh.new()
		for st in sts:
			if Ep2Slice.due(): await Ep2Slice.next()
			(st as SurfaceTool).index()
			(st as SurfaceTool).generate_normals()
			(st as SurfaceTool).commit(mesh)
		var node := MeshInstance3D.new()
		node.name = "Bank%s" % ("East" if side > 0.0 else "West")
		node.mesh = mesh
		node.set_surface_override_material(0, wet)
		node.set_surface_override_material(1, dry)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visuals.add_child(node)
	if Ep2Slice.due(): await Ep2Slice.next()
	# stones along the wet line of the three gate stretches - what the scope rests on while the crate drifts by
	var scatter: Array = []
	for g in [LAUNCH_POINT, BEND_POINT, DOCK_APPROACH]:
		var s0: float = river_s_of(g)
		for i in 12:
			var s: float = s0 - 22.0 + float(i) * 4.0 + float((i * 3) % 5)
			var side: float = -1.0 if i % 2 == 0 else 1.0
			var k: float = 0.55 + 0.9 * float((i * 7) % 6) / 5.0
			var at: Vector3 = river_point(s) + river_right(s) * side * (RIVER_HALF + 0.6 + 1.4 * float(i % 3))
			at.y = 0.36 - 0.4 * k
			if _flat(at).distance_to(_flat(DOCK_DECK)) < 11.0:
				continue                                         # the dock's pilings stand there
			scatter.append([at, Vector3(k * 1.2, k, k), float(i) * 2.3 + float(s0)])
	_rocks(_visuals, scatter, "BankRocks")
	_river_rocks.append_array(_rock_bodies(scatter))

func _build_ridge() -> void:
	_ridge_arc.resize(RIDGE_POINTS.size())
	var total: float = 0.0
	for i in RIDGE_POINTS.size():
		if i > 0:
			total += _flat(RIDGE_POINTS[i - 1]).distance_to(_flat(RIDGE_POINTS[i]))
		_ridge_arc[i] = total
	_ridge_sections = _ridge_cross_sections()
	var noise := FastNoiseLite.new()
	noise.seed = 88
	noise.frequency = 0.045
	# the profile across the ridge, from the back heel to the cliff foot: [offset toward the river, height (-1 = the path's), surface]
	var surfaces: Array = [SurfaceTool.new(), SurfaceTool.new(), SurfaceTool.new()]      # trail, grass, cliff
	var cols: Array = [Color(0.34, 0.37, 0.24), Color(0.30, 0.42, 0.20), Color(0.30, 0.28, 0.25)]   # the plain set's colours
	for st in surfaces:
		(st as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	for sec in _ridge_sections:
		if Ep2Slice.due(): await Ep2Slice.next()
		var c: Vector3 = sec[0]
		var r: Vector3 = sec[1]
		var s_m: float = sec[2]
		var n: float = noise.get_noise_1d(s_m)
		var n2: float = noise.get_noise_1d(s_m + 400.0)
		var row: Array = []
		row.append(_ridge_v(c, r, -(RIDGE_HALF + 17.0 + 4.0 * n2), 0.3))                      # the back heel, on the valley floor
		row.append(_ridge_v(c, r, -(RIDGE_HALF + 3.0 + 0.8 * n), c.y))                          # the shoulder
		row.append(_ridge_v(c, r, -(RIDGE_HALF + 0.55 + 0.45 * n2), c.y))                       # the trail's back edge, never ruler-straight
		for off in RIDGE_RUT_OFFS:                                                              # F8: the cart ruts and the trampled centre
			row.append(_ridge_v(c, r, float(off), c.y))
		row.append(_ridge_v(c, r, RIDGE_HALF + 0.35, c.y))                                      # the lip, where the overlooks stand
		for j in range(1, CLIFF_ROWS + 1):                                                      # the cliff in ledges down to the bank
			var t: float = float(j) / float(CLIFF_ROWS)
			var bulge: float = noise.get_noise_2d(s_m, float(j) * 37.0) * 1.6 * sin(PI * t)
			var ledge: float = 0.35 if j % 2 == 0 else -0.25                                    # strata: a steeper band, then a shelf
			row.append(_ridge_v(c, r, RIDGE_HALF + 0.35 + 9.0 * pow(t, 0.85) + bulge + ledge * t, lerpf(c.y, 0.3, t)))
		row.append(_ridge_v(c, r, RIDGE_HALF + 0.35 + 12.0, -0.8))                              # tucked under the bank
		rows.append(row)
	_ridge_rows = rows
	_ridge_cells.clear()
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for k in a.size() - 1:
			var lip_k: int = 3 + RIDGE_RUT_OFFS.size()                      # the lip's column: the road is every quad from the back edge to it
			var surf: int = 1 if k < 2 else (0 if k < lip_k else 2)
			if surf == 0:                                                   # the road: per-vertex shade (the ruts), the shared road material
				var s0: float = RIDGE_RUT_SHADE[k - 2]
				var s1: float = RIDGE_RUT_SHADE[k - 1]
				var c0 := Color(s0, s0, s0)
				var c1 := Color(s1, s1, s1)
				for pair in [[a[k + 1], c1], [a[k], c0], [b[k], c0], [a[k + 1], c1], [b[k], c0], [b[k + 1], c1]]:
					(surfaces[0] as SurfaceTool).set_color(pair[1])
					(surfaces[0] as SurfaceTool).add_vertex(pair[0])
			else:
				_quad(surfaces[surf], a[k + 1], a[k], b[k], b[k + 1], cols[surf])
	var mesh := ArrayMesh.new()
	for st in surfaces:
		if Ep2Slice.due(): await Ep2Slice.next()
		(st as SurfaceTool).index()
		if Ep2Slice.due(): await Ep2Slice.next()
		(st as SurfaceTool).generate_normals()
		(st as SurfaceTool).commit(mesh)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.name = "Ridge"
	_visuals.add_child(node)
	var mats: Array = [Ep2LakeShorePath.road_material(Vector3.ZERO, false), _ridge_grass(), Ep2Pbr.natural("cliff_layered", 7.0, 1.3)]
	node.set_surface_override_material(0, mats[0])
	for i in range(1, 3):
		var m: StandardMaterial3D = mats[i]
		if m == null:
			m = _plain_ridge_mat()
		else:
			m = m.duplicate()
			m.uv1_world_triplanar = true                   # the strata lie level across the whole ridge, whatever the segment
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.metallic_specular = 0.08
		node.set_surface_override_material(i, m)

var _ridge_rows: Array = []
var _ridge_cells: Dictionary = {}
const RIDGE_CELL := 4.0
func ground_at(p: Vector3) -> float:
	if _ridge_rows.size() < 2:
		return NAN
	if _ridge_cells.is_empty():
		for i in _ridge_rows.size() - 1:
			var a: Array = _ridge_rows[i]
			var b: Array = _ridge_rows[i + 1]
			for k in a.size() - 1:
				for tri in [[a[k + 1], a[k], b[k]], [a[k + 1], b[k], b[k + 1]]]:
					var lo := Vector2(minf(tri[0].x, minf(tri[1].x, tri[2].x)), minf(tri[0].z, minf(tri[1].z, tri[2].z)))
					var hi := Vector2(maxf(tri[0].x, maxf(tri[1].x, tri[2].x)), maxf(tri[0].z, maxf(tri[1].z, tri[2].z)))
					for cx in range(floori(lo.x / RIDGE_CELL), floori(hi.x / RIDGE_CELL) + 1):
						for cz in range(floori(lo.y / RIDGE_CELL), floori(hi.y / RIDGE_CELL) + 1):
							var key := Vector2i(cx, cz)
							if not _ridge_cells.has(key):
								_ridge_cells[key] = []
							(_ridge_cells[key] as Array).append(tri)
	var best: float = NAN
	for tri in _ridge_cells.get(Vector2i(floori(p.x / RIDGE_CELL), floori(p.z / RIDGE_CELL)), []):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(p.x, 500.0, p.z), Vector3.DOWN, tri[0], tri[1], tri[2])
		if hit != null and (is_nan(best) or (hit as Vector3).y > best):
			best = (hit as Vector3).y
	return best

## The scanned grass-and-rock ground in the lake's green (left in its own colour it reads as straw on a big sunlit slope).
func _ridge_grass() -> StandardMaterial3D:
	return Ep2Pbr.make("slope_grass", Color(0.33, 0.42, 0.21), 5.0) if Ep2Pbr.available() else null

## The plain set (the streamed pack not mounted yet): the lake's own ground over the vertex colours, as before.
func _plain_ridge_mat() -> StandardMaterial3D:
	var m := _mat(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic_specular = 0.06
	if ResourceLoader.exists(Ep2LakeLandscape.FLOOR):
		m.albedo_texture = load(Ep2LakeLandscape.FLOOR)      # the same ground as the lake's, seen from the same height
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.24, 0.24, 0.24)
		m.albedo_color = Color(1.9, 1.9, 1.9)
	return m

## [centre, mitred offset toward the river, arc length] every RIDGE_STEP along the path, then the ridge's end: a slope down to the bank,
## so nothing stands between the last overlook and Utah's dock.
func _ridge_cross_sections() -> Array:
	var normals: Array = []
	for i in RIDGE_POINTS.size() - 1:
		var d2: Vector2 = (_flat(RIDGE_POINTS[i + 1]) - _flat(RIDGE_POINTS[i])).normalized()
		normals.append(Vector3(d2.y, 0, -d2.x))         # the path runs down +z with the river to its east (his left): this points at the water
	var mitre: Array = []
	for i in RIDGE_POINTS.size():
		var na: Vector3 = normals[maxi(i - 1, 0)]
		var nb: Vector3 = normals[mini(i, normals.size() - 1)]
		var avg: Vector3 = (na + nb).normalized()
		mitre.append(avg / maxf(avg.dot(nb), 0.6))
	var out: Array = []
	for i in RIDGE_POINTS.size() - 1:
		var a: Vector3 = RIDGE_POINTS[i]
		var b: Vector3 = RIDGE_POINTS[i + 1]
		var steps: int = maxi(1, ceili(_flat(a).distance_to(_flat(b)) / RIDGE_STEP))
		for k in steps:
			var t: float = float(k) / float(steps)
			out.append([a.lerp(b, t), (mitre[i] as Vector3).lerp(mitre[i + 1], t), lerpf(_ridge_arc[i], _ridge_arc[i + 1], t)])
	var last: Vector3 = RIDGE_POINTS[-1]
	out.append([last, mitre[-1], _ridge_arc[-1]])
	var d_end: Vector2 = (_flat(last) - _flat(RIDGE_POINTS[-2])).normalized()
	var end: Vector3 = last + Vector3(d_end.x, 0, d_end.y) * 12.0
	end.y = 0.3
	out.append([end, mitre[-1], _ridge_arc[-1] + 12.0])
	return out

func _ridge_v(c: Vector3, r: Vector3, off: float, y: float) -> Vector3:
	var v: Vector3 = c + r * off
	v.y = y
	return v

## Each overlook: a timber stand on the lip, a sandbag flank on the upstream side (never in the view down), a sandstone landmark on the
## back shoulder and a stake behind him. The plain set keeps the flat rock and the stake.
func _build_overlooks() -> void:
	var root := Node3D.new()
	root.name = "Overlooks"
	_visuals.add_child(root)
	var deck: StandardMaterial3D = _pbr("planks_weathered", Color(0.40, 0.31, 0.22), 1.3)
	for i in OVERLOOKS.size():
		var o: Vector3 = OVERLOOKS[i]
		var near: Array = ridge_nearest(o)
		var c: Vector3 = near[0]
		var back: Vector3 = near[2]                         # away from the river
		var fwd := Vector3(back.z, 0, -back.x)              # downstream along the path
		var yaw: float = atan2(fwd.x, fwd.z)
		_build_barrack(i, c, fwd, -back, root)               # always: cover must not wait for the PBR textures or the stream
		if not Ep2Pbr.available():
			_box(Vector3(2.6, 0.22, 2.6), o + Vector3(-0.2, 0.07, 0), _mat(Color(0.27, 0.26, 0.24)), root)          # the flat rock he stands on
			_box(Vector3(0.12, 1.3, 0.12), o + Vector3(-1.0, 0.65, -1.5), _mat(Color(0.42, 0.28, 0.16)), root)    # behind him, out of the view
			continue
		var stand := _box(Vector3(2.7, 0.12, 2.7), o + Vector3(0, 0.05, 0) + back * 0.2, deck, root)
		stand.rotation.y = yaw
		stand.name = "OverlookStand%d" % i
		for side in [-1.0, 1.0]:                             # the stand's two bearers, so it sits on something
			var bearer := _box(Vector3(0.2, 0.2, 2.9), o + back * 0.2 + fwd * side * 1.15 + Vector3(0, -0.06, 0), _pbr("wood_dark", Color(0.30, 0.22, 0.15), 0.9), root)
			bearer.rotation.y = yaw + PI * 0.5
		_box(Vector3(0.12, 1.3, 0.12), o + back * 1.4 - fwd * 1.5 + Vector3(0, 0.65, 0), _pbr("wood_dark", Color(0.42, 0.28, 0.16), 0.9), root)
		_rock(root, c + back * (RIDGE_HALF + 2.2) - fwd * 0.6 + Vector3(0, -0.55, 0), Vector3(2.4, 1.7, 2.1), yaw + 0.7 * float(i), "OverlookRock%d" % i)

const BARRACK_X := 1.9                       # half the wall's length along the path
const BARRACK_FRONT := Vector2(3.05, 3.35)   # the front wall's z span (just past the path's edge: he stands right against it)
const BARRACK_WING := Vector2(1.55, 3.45)    # the wings' z span (the path keeps 4.5 m clear behind them)
const BARRACK_WING_T := 0.32                 # wing thickness (x)
const BARRACK_H := 0.95
											 # (eye 0.82) the bags are over his head. A taller front would hide the water from him too.
const BARRACK_WING_H := 1.4                  # the wings shoulder high: they do not face the river
const BARRACK_ROOF := 2.45
const DOCK_WING_H := 0.4                     # the last barrack's wing toward the dock: he looks over it at Rich and Utah

const DOCK_BAGS_X := 0.35                    # past this along its front wall the last barrack is two bags high, for the same view
const DOCK_BAGS_H := 0.62

## How high barrack `i`'s wing stands on `side` (+1 downstream).
static func wing_h(i: int, side: float) -> float:
	return DOCK_WING_H if i == OVERLOOKS.size() - 1 and side > 0.0 else BARRACK_WING_H
var _barracks: Array = []                    # [centre, fwd, river] per overlook
var _rope_coils: Array = []                  # the coil hanging in each barrack
var blocked_shots: int = 0                   # evidence: hits the wall took for him

func _build_barrack(i: int, c: Vector3, fwd: Vector3, river: Vector3, root: Node3D) -> void:
	_barracks.append([c, fwd, river])
	var bag := _mat(Color(0.60, 0.51, 0.36), 0.98)                    # burlap: plain, matte (no plank or rope grain on a sack)
	var bag_dark := _mat(Color(0.49, 0.41, 0.29), 0.98)
	var timber := _pbr("wood_dark", Color(0.36, 0.25, 0.15), 0.9)
	var plank := _pbr("planks_weathered", Color(0.42, 0.31, 0.20), 1.2)
	var yaw: float = atan2(fwd.x, fwd.z)
	var along: float = atan2(-fwd.z, fwd.x)                # a box's own x runs along the path, as its collision box does
	var holder := Node3D.new()
	holder.name = "Barrack%d" % i
	root.add_child(holder)
	var L := func(x: float, y: float, z: float) -> Vector3: return c + fwd * x + river * z + Vector3(0, y, 0)
	var put := func(size: Vector3, at: Vector3, mat: Material, name: String) -> MeshInstance3D:
		var m := _box(size, at, mat, holder)
		m.rotation.y = along
		m.name = name
		return m
	var zf: float = (BARRACK_FRONT.x + BARRACK_FRONT.y) * 0.5
	var tf: float = BARRACK_FRONT.y - BARRACK_FRONT.x
	put.call(Vector3(BARRACK_X * 2.0 + 0.3, 0.26, tf), L.call(0.0, 0.13, zf), timber, "Sill")
	# three courses of filled sacks (rounded, lying along the wall), each offset half a sack (bond), squashed under the next, alternating shade
	var bag_len := 0.62
	var sack := CapsuleMesh.new()
	sack.radius = 0.15
	sack.height = bag_len
	sack.radial_segments = 12
	sack.rings = 3
	for row in 3:
		var y: float = 0.26 + 0.125 + float(row) * 0.23
		var n: int = int((BARRACK_X * 2.0) / bag_len) + 1
		for k in n:
			var x: float = -BARRACK_X + bag_len * (float(k) + (0.5 if row % 2 == 0 else 0.0))
			if x > BARRACK_X or (row == 2 and i == OVERLOOKS.size() - 1 and x > DOCK_BAGS_X):
				continue
			var b := MeshInstance3D.new()
			b.name = "Bag%d_%d" % [row, k]
			b.mesh = sack
			b.material_override = bag if (k + row) % 2 == 0 else bag_dark
			holder.add_child(b)
			b.position = L.call(x, y, zf)
			# capsule axis (its y) laid along the path, flattened to a filled sack's 0.22 m
			b.basis = Basis(Vector3.UP, yaw) * Basis(Vector3(1, 0, 0), PI * 0.5) * Basis().scaled(Vector3(1.0, 1.0, 0.74))   # its z ends up vertical
			b.rotate_object_local(Vector3.UP, 0.05 * float((k * 7 + row * 3) % 3 - 1))
	for side in [-1.0, 1.0]:
		var zw: float = (BARRACK_WING.x + BARRACK_WING.y) * 0.5
		var lw: float = BARRACK_WING.y - BARRACK_WING.x
		var hw: float = wing_h(i, side)
		put.call(Vector3(BARRACK_WING_T, hw, lw), L.call(side * (BARRACK_X + BARRACK_WING_T * 0.5), hw * 0.5, zw), bag_dark, "Wing%d" % int(side))
		for zp in [BARRACK_WING.x + 0.1, BARRACK_FRONT.y - (0.1 if hw >= BARRACK_WING_H else 0.72)]:      # its post set in, out of that view
			put.call(Vector3(0.16, BARRACK_ROOF + 0.1, 0.16), L.call(side * (BARRACK_X + 0.1), (BARRACK_ROOF + 0.1) * 0.5, zp), timber, "Post")
	var roof: MeshInstance3D = put.call(Vector3(BARRACK_X * 2.0 + 0.7, 0.08, BARRACK_WING.y - BARRACK_WING.x + 0.6), L.call(0.0, BARRACK_ROOF + 0.12, (BARRACK_WING.x + BARRACK_WING.y) * 0.5), plank, "Roof")
	roof.rotation = Vector3(0.0, along, 0.0)
	# the rope: coiled on a peg on the inner face of the downstream wing, or of the other one where that is too low
	var peg: float = 1.0 if wing_h(i, 1.0) >= BARRACK_WING_H else -1.0
	var coil: Node3D = ROPE.make_coil()
	holder.add_child(coil)
	coil.position = L.call(peg * (BARRACK_X - 0.02), 1.22, 2.35)
	coil.rotation.y = atan2(-fwd.x * peg, -fwd.z * peg)
	_rope_coils.append(coil)
	# where to stand: a yellow chalk frame on the boards inside
	var chalk := StandardMaterial3D.new()
	chalk.albedo_color = Color(1.0, 0.84, 0.2)
	chalk.emission_enabled = true
	chalk.emission = Color(1.0, 0.78, 0.15)
	chalk.emission_energy_multiplier = 0.35
	var zi: Vector2 = Vector2(BARRACK_WING.x + 0.25, BARRACK_FRONT.x - 0.12)
	for e in [[0.0, zi.x, BARRACK_X * 1.6, 0.06], [0.0, zi.y, BARRACK_X * 1.6, 0.06]]:
		put.call(Vector3(e[2], 0.02, e[3]), L.call(e[0], 0.13, e[1]), chalk, "CoverMark")
	for side in [-1.0, 1.0]:
		put.call(Vector3(0.06, 0.02, zi.y - zi.x), L.call(side * BARRACK_X * 0.8, 0.13, (zi.x + zi.y) * 0.5), chalk, "CoverMark")

## A point in barrack `b`'s local frame (x along the path, y up, z toward the river from the path's centre).
func _barrack_local(b: Array, p: Vector3) -> Vector3:
	var d: Vector3 = p - (b[0] as Vector3)
	return Vector3(d.dot(b[1]), d.y, d.dot(b[2]))

## Inside the stand area of a barrack (behind its wall, between its wings): the only place cover works.
func in_barrack() -> bool:
	for b in _barracks:
		var l: Vector3 = _barrack_local(b, _player_pos)
		if absf(l.x) < BARRACK_X and l.z > BARRACK_WING.x and absf(l.y) < 1.6:
			return true
	return false

## True when the straight line from `from` to `to` passes through a barrack's front wall or a wing (below its top).
func _wall_blocks(from: Vector3, to: Vector3) -> bool:
	for i in _barracks.size():
		var b: Array = _barracks[i]
		var a: Vector3 = _barrack_local(b, from)
		var e: Vector3 = _barrack_local(b, to)
		var far_end: float = BARRACK_X + BARRACK_WING_T
		var low_from: float = DOCK_BAGS_X + 0.3 if i == OVERLOOKS.size() - 1 else far_end
		var thick: float = BARRACK_FRONT.y - BARRACK_FRONT.x
		var boxes: Array = [AABB(Vector3(-far_end, -0.2, BARRACK_FRONT.x), Vector3(low_from + far_end, BARRACK_H + 0.2, thick)),
			AABB(Vector3(low_from, -0.2, BARRACK_FRONT.x), Vector3(far_end - low_from, DOCK_BAGS_H + 0.2, thick)),
			AABB(Vector3(-BARRACK_X - BARRACK_WING_T, -0.2, BARRACK_WING.x), Vector3(BARRACK_WING_T, BARRACK_WING_H + 0.2, BARRACK_WING.y - BARRACK_WING.x)),
			AABB(Vector3(BARRACK_X, -0.2, BARRACK_WING.x), Vector3(BARRACK_WING_T, wing_h(i, 1.0) + 0.2, BARRACK_WING.y - BARRACK_WING.x))]
		for box in boxes:
			if (box as AABB).intersects_segment(a, e):
				return true
	return false

## His wings are solid: a body inside one is pushed out the short way (along the path, or back toward its centre).
func _barrack_push(p: Vector3) -> Vector3:
	for b in _barracks:
		var l: Vector3 = _barrack_local(b, p)
		if absf(l.y) > 2.0 or l.z < BARRACK_WING.x - 0.25:
			continue
		for side in [-1.0, 1.0]:
			var x0: float = side * (BARRACK_X + BARRACK_WING_T * 0.5)
			var half: float = BARRACK_WING_T * 0.5 + 0.25          # his body's radius
			if absf(l.x - x0) < half:
				var out_x: float = x0 + signf(l.x - x0 if absf(l.x - x0) > 0.001 else -side) * half
				var out_z: float = BARRACK_WING.x - 0.25
				if absf(out_x - l.x) <= absf(l.z - out_z):
					l.x = out_x
				else:
					l.z = out_z
				return (b[0] as Vector3) + (b[1] as Vector3) * l.x + (b[2] as Vector3) * l.z + Vector3(0, l.y, 0)
	return p

## The ridge reads as a built way, not scaffolding: a post-and-rope rail along the drop, trail stakes on the back of the path, a plank
## step-down at each ledge and a crate of rounds on every overlook.
func _dress_ridge() -> void:
	var root := Node3D.new()
	root.name = "RidgeDressing"
	_visuals.add_child(root)
	var post := _pbr("wood_dark", Color(0.36, 0.24, 0.13), 0.8)
	var rope := _pbr("rope", Color(0.34, 0.27, 0.17), 0.18, 0.95)
	var plank := _pbr("planks_weathered", Color(0.44, 0.31, 0.18), 1.2)
	for i in RIDGE_POINTS.size() - 1:
		var a: Vector3 = RIDGE_POINTS[i]
		var b: Vector3 = RIDGE_POINTS[i + 1]
		var d2: Vector2 = (_flat(b) - _flat(a)).normalized()
		var to_river := Vector3(d2.y, 0, -d2.x)
		var length: float = _flat(a).distance_to(_flat(b))
		var last := Vector3.ZERO
		for k in int(length / 8.0) + 1:
			var at: Vector3 = a.lerp(b, float(k) * 8.0 / maxf(length, 1.0)) + to_river * (RIDGE_HALF + 0.2)
			if _near_overlook(at):
				last = Vector3.ZERO                         # the overlooks stay open to the view
				continue
			_box(Vector3(0.14, 1.15, 0.14), at + Vector3(0, 0.58, 0), post, root)
			if last != Vector3.ZERO:
				var span: Vector3 = at - last
				var r := _box(Vector3(0.028, 0.028, span.length()), last + span * 0.5 + Vector3(0, 1.02, 0), rope, root)
				r.look_at_from_position(r.position, at + Vector3(0, 1.02, 0), Vector3.UP)
			last = at
		if is_plank_leg(i):              # a drop to the next ledge: planks laid across the slope
			for k in 8:
				var at: Vector3 = a.lerp(b, (float(k) + 0.5) / 8.0)
				var step := _box(Vector3(RIDGE_HALF * 1.7, 0.1, 0.55), at + Vector3(0, 0.05, 0), plank, root)
				step.rotation.y = atan2(d2.x, d2.y)
	for i in OVERLOOKS.size():
		var box := _box(Vector3(0.9, 0.55, 0.6), OVERLOOKS[i] + Vector3(-3.0, 0.28, 1.6), plank, root)
		box.name = "AmmoBox%d" % i
	Ep2Signpost.standard(root, "RIDGE TRAIL  >", (RIDGE_POINTS[1] as Vector3) + Vector3(-3.2, 0.0, 0.0), PI, 1.9, post, 1.8, 0.5, 2.1,
		Color(0.97, 0.86, 0.60))
	# sandstone shoulders breaking the lower cliff, set into the face (half buried) and never under an overlook's view down
	var cliff: Array = []
	for i in range(3, _ridge_sections.size() - 2, 7):
		var sec: Array = _ridge_sections[i]
		var c: Vector3 = sec[0]
		if c.y < 6.0 or _near_overlook(c):
			continue
		var t: float = 0.55 + 0.3 * float(i % 3) / 2.0
		var size: float = 2.6 + 1.6 * float((i * 5) % 4) / 3.0
		var at: Vector3 = _ridge_v(c, sec[1], RIDGE_HALF + 0.35 + 9.0 * pow(t, 0.85) - 0.9 - 0.35 * size, lerpf(c.y, 0.3, t) - 0.45 * size)
		cliff.append([at, Vector3(size * 1.1, size * 0.9, size), float(i) * 1.7])
	_rocks(root, cliff, "CliffRocks")

func _near_overlook(p: Vector3) -> bool:
	for o in OVERLOOKS:
		if _flat(p).distance_to(_flat(o)) < 7.0:
			return true
	return false

func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_color(col)
		st.add_vertex(v)

## The DAY-88 marker: a cairn of river stones, a painted post and its plank - Western readable, not a billboard.
func _build_marker() -> void:
	var root := Node3D.new()
	root.name = "Day88Marker"
	root.position = MARKER + Vector3(-2.2, 0, 0)                # on the back of the path: it never blocks the view down
	_visuals.add_child(root)
	var stone := _mat(Color(0.62, 0.58, 0.52))
	if _rock_ready():                                       # river sandstone stacked into a cairn, the top one painted
		var base: float = -0.08
		for i in 4:
			var k: float = 1.0 - float(i) * 0.2
			_rock(root, Vector3(0.04 * float(i % 2), base, 0), Vector3(1.2 * k, 0.75 * k, 1.1 * k),
				float(i) * 1.3, "CairnStone%d" % i, Color(0.95, 0.40, 0.30) if i == 3 else Color(1.0, 0.95, 0.9))
			base += 0.75 * k * 0.82                             # each stone sits into the one below: none rests on air
	for i in (0 if _rock_ready() else 5):
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.55 - i * 0.08
		sm.height = sm.radius * 1.2
		s.mesh = sm
		s.material_override = stone
		s.position = Vector3(0.05 * float(i % 2), 0.3 + i * 0.42, 0)
		root.add_child(s)
	var red := _mat(Color(0.62, 0.16, 0.10))
	var band := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.34
	bm.height = 0.36
	band.mesh = bm
	band.material_override = red                          # the painted top stone
	band.position = Vector3(0, 2.25, 0)
	if not _rock_ready():
		root.add_child(band)
	else:
		band.free()
	var wood := _pbr("wood_dark", Color(0.45, 0.30, 0.17), 0.8)
	_box(Vector3(0.16, 2.6, 0.16), Vector3(-1.1, 1.3, 0), wood, root)
	var plank := Node3D.new()                               # the plank across the post, its words painted on both faces (Ep2Signpost)
	plank.name = "Day88Plank"
	plank.position = Vector3(-1.1, 0.0, 0.0)
	plank.rotation.y = PI * 0.5
	root.add_child(plank)
	Ep2Signpost.board(plank, Vector3(1.9, 0.8, 0.2), Vector3(0.0, 2.2, 0.0), wood, "DAY 88\nRIVER RUN", Color(0.97, 0.86, 0.60))

const WAREHOUSE_AT := Vector3(-10.8, -0.05, 2.3)     # from DOCK_DECK: its ramp meets the deck, its doorway frames Utah's start
var _ride: Ep2DockRide = null

func _build_dock_ride() -> void:
	_ride = Ep2DockRide.new()
	_visuals.add_child(_ride)
	_ride.build(self)

## The ridge's earth under `p`.
func floor_at(p: Vector3) -> float:
	return (ridge_nearest(p)[0] as Vector3).y

const LAKE_RUN := 33.0                      # m from the ridge's first point down to where he stops beside Logan

## Metres he still has to ride to Logan's shore.
func board_to_go(p: Vector3) -> float:
	return ridge_s(p) + LAKE_RUN

## Ridge leg `i` drops to the next ledge and wears planks across its slope.
static func is_plank_leg(i: int) -> bool:
	return (RIDGE_POINTS[i] as Vector3).y - (RIDGE_POINTS[i + 1] as Vector3).y > 3.0

## On the planks laid across one of the big drops, or a board's length off their ends.
func plank_steps_at(p: Vector3) -> bool:
	var s: float = ridge_s(p)
	for i in RIDGE_POINTS.size() - 1:
		if is_plank_leg(i) and s > _ridge_arc[i] - 1.2 and s < _ridge_arc[i + 1] + 1.2:
			return true
	return false

func _current_speed() -> float:
	return maxf(_ride.ride.v, 0.6) * hit_reaction.speed_scale() if _ride != null and _ride.riding() else super._current_speed()

func _on_foot() -> bool:
	return not (_ride != null and _ride.riding())

func _build_dock() -> void:
	if not Ep2Pbr.available():
		_build_dock_plain()
		return
	var root := Node3D.new()
	root.name = "LowerDock"
	_visuals.add_child(root)
	var dry := [_pbr("planks_weathered", Color(0.47, 0.38, 0.28), 1.6), _pbr("planks_weathered", Color(0.42, 0.33, 0.24), 1.45),
		_pbr("planks_weathered", Color(0.50, 0.41, 0.31), 1.75)]
	var wet := _pbr("planks_weathered", Color(0.30, 0.25, 0.19), 1.6)          # the boards the river splashes, darker toward the water
	var timber := _pbr("wood_dark", Color(0.34, 0.25, 0.17), 1.0)
	var iron := Ep2Pbr.make("iron_painted", Color(0.20, 0.18, 0.17), 0.5, 0.3)
	var rope_mat := _pbr("rope", Color(0.64, 0.54, 0.38), 0.2)
	var stain := Ep2Pbr.natural("bank_wet", 0.9, 0.8)
	# the deck: boards across its width on three stringers, gaps between them
	var x: float = -6.0
	var b: int = 0
	while x < 6.0:
		var mat: Material = wet if x > 3.6 else dry[(b * 7) % 3]
		var board := _box(Vector3(0.28, 0.08, 7.0), DOCK_DECK + Vector3(x + 0.14, -0.04, 0.03 * float(b % 3 - 1)), mat, root)
		board.rotation.y = PI if b % 2 == 0 else 0.0
		board.rotation.x = 0.004 * float(b % 3 - 1)                             # boards are never quite level
		x += 0.31
		b += 1
	for z in [-3.0, 0.0, 3.0]:
		_box(Vector3(12.2, 0.22, 0.22), DOCK_DECK + Vector3(0, -0.19, z), timber, root)
	# the piles, a waterline stain, cross bracing; the outer pair rise above the deck as mooring posts
	for px in [-5.5, -1.5, 2.5, 5.5]:
		for pz in [-3.3, 3.3]:
			var top: float = 0.45 if px > 5.0 else -0.08       # under the boards, or a mooring post above the deck
			var h: float = 2.4 + top
			_cyl(0.17, 0.19, h, DOCK_DECK + Vector3(px, -2.4 + h * 0.5, pz), timber, root, 10)
			if stain != null:
				_cyl(0.198, 0.205, 0.8, DOCK_DECK + Vector3(px, -0.95, pz), stain, root, 10)
		var brace := _box(Vector3(0.09, 0.16, 6.75), DOCK_DECK + Vector3(px, -0.75, 0), timber, root)
		brace.rotation.x = atan2(1.1, 6.6)
	# iron cleats with rope, a coil on the deck, crates by the warehouse (clear of Utah's walk)
	for c in [Vector3(5.75, 0, -2.6), Vector3(5.75, 0, 2.6), Vector3(1.0, 0, -3.35)]:
		_box(Vector3(0.12, 0.06, 0.22), DOCK_DECK + c + Vector3(0, 0.03, 0), iron, root)
		var horn := _box(Vector3(0.07, 0.06, 0.44), DOCK_DECK + c + Vector3(0, 0.1, 0), iron, root)
		horn.name = "Cleat"
	var coil := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.1
	tm.outer_radius = 0.3
	coil.mesh = tm
	coil.material_override = rope_mat
	coil.position = DOCK_DECK + Vector3(4.9, 0.05, -2.55)
	coil.scale = Vector3(1, 0.55, 1)
	root.add_child(coil)
	var coil2 := coil.duplicate() as MeshInstance3D
	coil2.position.y += 0.1
	coil2.scale = Vector3(0.82, 0.55, 0.82)
	root.add_child(coil2)
	for c in [[Vector3(-3.6, 0.36, -2.4), 0.72, 0.2], [Vector3(-2.75, 0.31, -2.65), 0.62, -0.3], [Vector3(-3.5, 1.02, -2.45), 0.6, 0.5]]:
		var crate := _box(Vector3.ONE * float(c[1]), DOCK_DECK + (c[0] as Vector3), _pbr("planks_raw", Color(0.52, 0.40, 0.27), 0.9), root)
		crate.rotation.y = float(c[2])
	# the landing pad under the boom: heavy timbers with iron corners, where the crane sets his crate down and Utah takes it
	for k in 5:
		_box(Vector3(2.2, 0.1, 0.36), DOCK_DECK + Vector3(4.8, 0.05, -0.8 + 0.4 * float(k)), timber, root)
	for cx in [3.75, 5.85]:
		for cz in [-0.98, 0.98]:
			_box(Vector3(0.16, 0.115, 0.16), DOCK_DECK + Vector3(cx, 0.06, cz), iron, root)
	# the crane: timber legs and braces, iron straps at the joints, a sheave at the boom's end and a hook on the rope
	for z in [-2.2, 2.2]:
		_box(Vector3(0.3, 6.0, 0.3), DOCK_DECK + Vector3(3.5, 3.0, z), timber, root)
		var from: Vector3 = DOCK_DECK + Vector3(3.5, 3.7, z)                    # a brace from each leg up to the boom
		var to: Vector3 = DOCK_DECK + Vector3(5.7, 5.9, 0)
		var strut := _box(Vector3(0.16, 0.16, from.distance_to(to)), from.lerp(to, 0.5), timber, root)
		strut.look_at_from_position(strut.position, to, Vector3.UP)
		for y in [5.75, 1.0]:
			_box(Vector3(0.36, 0.12, 0.36), DOCK_DECK + Vector3(3.5, y, z), iron, root)
		var foot := _box(Vector3(0.9, 0.18, 0.5), DOCK_DECK + Vector3(3.5, 0.09, z), timber, root)
		foot.name = "CraneFoot"
	_box(Vector3(0.3, 0.3, 4.7), DOCK_DECK + Vector3(3.5, 6.0, 0), timber, root)
	_box(Vector3(5.5, 0.28, 0.28), DOCK_DECK + Vector3(6.0, 6.0, 0), timber, root)
	_box(Vector3(0.4, 0.34, 0.4), DOCK_DECK + Vector3(3.5, 6.0, 0), iron, root)
	var sheave := _cyl(0.24, 0.24, 0.1, DOCK_DECK + Vector3(8.4, 5.78, 0), iron, root, 16)
	sheave.rotation.x = PI * 0.5
	_box(Vector3(0.06, 0.4, 0.24), DOCK_DECK + Vector3(8.4, 5.95, 0), iron, root)
	var rope := _box(Vector3(0.05, 4.0, 0.05), DOCK_DECK + Vector3(8.4, 4.0, 0), rope_mat, root)
	rope.name = "CraneRope"
	_crane_rope = rope
	_build_crane_hook(root, iron)
	# the receiving warehouse on its stone footing, its doors to the deck; the dock's sign on its gable over the doors
	var sign_at: Vector3 = DOCK_DECK + Vector3(-6.4, 2.6, 0)
	var sign_board: Material = timber
	if Ep2Extras.has(Ep2Extras.RIVER_WAREHOUSE):
		await Ep2Slice.warm(Ep2Extras.RIVER_WAREHOUSE)
		var house: Node3D = (load(Ep2Extras.RIVER_WAREHOUSE) as PackedScene).instantiate()
		house.name = "ReceivingWarehouse"
		house.position = DOCK_DECK + WAREHOUSE_AT
		root.add_child(house)
		_box(Vector3(7.3, 1.6, 5.8), DOCK_DECK + WAREHOUSE_AT + Vector3(-0.08, -0.82, 0.28), _pbr("stone_rustic", Color(0.46, 0.40, 0.33), 1.5), root)
		sign_at = DOCK_DECK + WAREHOUSE_AT + Vector3(3.62, 3.75, 0.3)
		sign_board = _pbr("planks_raw", Color(0.40, 0.30, 0.21), 0.8)
	else:
		_build_open_shed(root, dry[0], timber)
		sign_at = DOCK_DECK + Vector3(-6.42, 2.65, RICH_DOOR.z)
	_wall_sign(root, "DAY-88 DOCK", sign_at + Vector3(-0.06, 0, 0), Vector2(2.5, 0.62), sign_board)

func _wall_sign(root: Node3D, words: String, at: Vector3, size: Vector2, wood: Material) -> void:
	var holder := Node3D.new()
	holder.name = "WallSign_" + words.replace(" ", "_")
	holder.position = at
	holder.rotation.y = PI * 0.5                            # the board's +Z face looks down +X, out over the dock
	root.add_child(holder)
	Ep2Signpost.board(holder, Vector3(size.x, size.y, 0.08), Vector3.ZERO, wood, words, Color(0.97, 0.86, 0.60), false)

## The plain dock (the streamed pack not mounted): deck, piles, a shed, and the A-frame crane that lifts the crate out.
func _build_dock_plain() -> void:
	var root := Node3D.new()
	root.name = "LowerDock"
	_visuals.add_child(root)
	var wood := _mat(Color(0.42, 0.29, 0.17))
	var dark := _mat(Color(0.27, 0.18, 0.11))
	_box(Vector3(12, 0.3, 7), DOCK_DECK + Vector3(0, -0.15, 0), wood, root)
	for x in [-5.5, -1.5, 2.5, 5.5]:
		for z in [-3.0, 3.0]:
			_box(Vector3(0.35, 2.4, 0.35), DOCK_DECK + Vector3(x, -1.2, z), dark, root)
	_build_open_shed(root, wood, dark)
	# the crane: two legs, a beam and a boom out over the water, a rope down to the hook
	_box(Vector3(0.3, 6.0, 0.3), DOCK_DECK + Vector3(3.5, 3.0, -2.2), dark, root)
	_box(Vector3(0.3, 6.0, 0.3), DOCK_DECK + Vector3(3.5, 3.0, 2.2), dark, root)
	_box(Vector3(0.3, 0.3, 4.7), DOCK_DECK + Vector3(3.5, 6.0, 0), dark, root)
	_box(Vector3(5.5, 0.28, 0.28), DOCK_DECK + Vector3(6.0, 6.0, 0), dark, root)
	var rope := _box(Vector3(0.05, 4.0, 0.05), DOCK_DECK + Vector3(8.4, 4.0, 0), _mat(Color(0.72, 0.62, 0.42)), root)
	rope.name = "CraneRope"
	_crane_rope = rope
	_build_crane_hook(root, dark)
	_box(Vector3(2.2, HOOK_PAD.y, 2.0), DOCK_DECK + Vector3(HOOK_PAD.x, HOOK_PAD.y / 2.0, 0), dark, root)
	_wall_sign(root, "DAY-88 DOCK", DOCK_DECK + Vector3(-6.42, 2.65, RICH_DOOR.z), Vector2(2.6, 0.6), wood)

func _build_open_shed(root: Node3D, boards: Material, frame: Material) -> void:
	var at: Vector3 = DOCK_DECK + Vector3(-9.0, 0.0, RICH_DOOR.z)
	_box(Vector3(6.0, 0.22, 4.4), at + Vector3(0.50, -0.11, 0), boards, root)
	_box(Vector3(5.4, 0.25, 4.6), at + Vector3(0, 3.30, 0), frame, root)
	_box(Vector3(0.2, 3.2, 4.2), at + Vector3(-2.50, 1.60, 0), boards, root)
	_box(Vector3(0.22, 0.95, 4.2), at + Vector3(2.45, 2.725, 0), boards, root)
	for side in [-1.0, 1.0]:
		_box(Vector3(5.0, 3.2, 0.16), at + Vector3(0, 1.60, side * 2.0), boards, root)
		_box(Vector3(0.22, 2.25, 0.52), at + Vector3(2.45, 1.125, side * 1.84), boards, root)

func _build_crane_hook(root: Node3D, metal: Material) -> void:
	_crane_hook = Node3D.new()
	_crane_hook.name = "CraneHook"
	root.add_child(_crane_hook)
	# An open hook, with its bottom at the contact point and its eye at the cable end.
	for i in 8:
		var a: float = lerpf(-0.34, 4.10, float(i) / 8.0)
		var b: float = lerpf(-0.34, 4.10, float(i + 1) / 8.0)
		var start := Vector3(0, 0.105 + 0.105 * cos(a), 0.105 * sin(a))
		var end := Vector3(0, 0.105 + 0.105 * cos(b), 0.105 * sin(b))
		var link := _cyl(0.027, 0.027, start.distance_to(end) + 0.032, start.lerp(end, 0.5), metal, _crane_hook, 8)
		link.basis = Basis(Quaternion(Vector3.UP, (end - start).normalized()))
	_crane_trolley = _box(Vector3(0.38, 0.32, 0.39), DOCK_DECK + HOOK_TIP, metal, root)
	_crane_trolley.name = "CraneTrolley"
	_hook_at = DOCK_DECK + Vector3(HOOK_TIP.x, HOOK_REST_Y, HOOK_TIP.z)
	_sync_crane()

## The lake's crate is reused on a continuous handoff. A section restore uses the same mesh.
func _build_crate(staged: Node3D = null) -> void:
	if _crate != null or not armory.river_gear or not armory.day88_outflow_started:
		return
	_crate = staged if staged != null else Ep2ShipmentCrate.model(1.5)
	_crate.name = "Shipment"
	if staged != null:
		_crate.reparent(_visuals, false)
	else:
		_visuals.add_child(_crate)
	_fit_crate()
	_wear = Ep2ShipmentWear.fit(_crate, FLAG_SIZE)
	_crate_s = river_s_of(LAUNCH_POINT)
	_place_crate(0.0)

## Utah, at the lower dock only (never at Logan's Lake). Hidden until the dock approach is clear. Rich is built beside him (_build_rich).
func _step_utah() -> void:
	await Ep2Slice.warm(Ep2Extras.UTAH)
	await _build_utah()

func _step_rich() -> void:
	await Ep2Slice.warm(Ep2Extras.RICH)
	await _build_rich()

func _build_utah(allow_streamed: bool = true) -> void:
	_utah = Ep2TownFolk.new()
	_utah.name = "Utah"
	_utah.looping_clips.assign(["Idle", "Walk", "Talk"])
	_visuals.add_child(_utah)
	var path: String = Ep2Extras.UTAH if allow_streamed and Ep2Extras.has(Ep2Extras.UTAH) else GoldTownChamber.UTAH_MODEL
	_utah.setup(path, UTAH_HEIGHT, Color(0.28, 0.33, 0.34))
	_utah.clip_blend = 0.45
	_utah.walk_clip_speed = 1.4
	if path == Ep2Extras.UTAH:
		await Ep2DockGait.install(_utah, 0.5)
	_utah.max_turn_deg_s = 240.0
	_utah.use_height = true
	_utah.ground_fn = _dock_floor
	_utah.place(_on_dock(Vector3(-9, 0, 3.2)))
	_utah.visible = false
	if path == Ep2Extras.UTAH:
		await _arm_on_dock(_utah, "utah")

func _build_rich(allow_streamed: bool = true) -> void:
	_rich = Ep2TownFolk.new()
	_rich.name = "Rich"
	_rich.looping_clips.assign(["Idle", "Walk", "Talk"])
	_visuals.add_child(_rich)
	var has_v2: bool = allow_streamed and Ep2Extras.has(Ep2Extras.RICH)
	_rich.setup(Ep2Extras.RICH if has_v2 else GoldTownChamber.RICH_MODEL, GoldTownChamber.RICH2_HEIGHT if has_v2 else GoldTownChamber.RICH_HEIGHT, Color(0.30, 0.20, 0.13))
	_rich.clip_blend = 0.45
	_rich.walk_clip_speed = 1.4
	if has_v2:
		await Ep2DockGait.install(_rich)
	_rich.max_turn_deg_s = 240.0
	_rich.use_height = true
	_rich.ground_fn = _dock_floor
	_rich.place(_on_dock(RICH_START))
	_rich.visible = false
	if has_v2:
		await _arm_on_dock(_rich, "rich")

## A freshly built man gets his own long gun on his back; the arm reaches and the stoop of the man he replaces are forgotten.
func _arm_on_dock(folk: Ep2TownFolk, who: String) -> void:
	for side in ["Right", "Left"]:
		_ik_carry.erase(who + side)
		_palm_local.erase(who + ":" + side)
	_stoop.erase(who)
	if _fight == null:
		_fight = Ep2DockFight.new()
		_fight.room = self
		add_child(_fight)
	await _fight.arm(folk, who)

## A cold Continue can prebuild the dock before the extras pack mounts.
## Refresh only hidden fallback actors; never replace anyone once they have walked out.
func _refresh_hidden_dock_cast() -> void:
	if is_instance_valid(_rich) and not _rich.visible and _rich.model != null \
			and _rich.model.scene_file_path != Ep2Extras.RICH and Ep2Extras.has(Ep2Extras.RICH):
		_visuals.remove_child(_rich)
		_rich.queue_free()
		_build_rich()
	if is_instance_valid(_utah) and not _utah.visible and _utah.model != null \
			and _utah.model.scene_file_path != Ep2Extras.UTAH and Ep2Extras.has(Ep2Extras.UTAH):
		_visuals.remove_child(_utah)
		_utah.queue_free()
		_build_utah()

## Gate 3 begins: Rich comes out of the warehouse to watch the last stretch.
func _rich_to_dock() -> void:
	if _rich == null or _rich_state != "":
		return
	_refresh_hidden_dock_cast()
	_rich.visible = true
	_rich_state = "arrive"
	_rich.play_clip(_rich.walk_clip)
	_utah_out()                                       # F10: the two of them come out together

## Utah walks out with Rich (once): to the crane, where they wait side by side.
func _utah_out() -> void:
	if _utah == null or _utah.visible:
		return
	_utah.visible = true
	_utah_t = 0.0
	_utah_state = "arrive"
	_utah.play_clip(_utah.walk_clip)

func _tick_rich(delta: float) -> void:
	if _rich == null or _rich_state == "":
		return
	match _rich_state:
		"arrive":
			if _folk_walk(_rich, DOCK_DECK + RICH_WATCH):
				_rich_state = "watch"
		"watch":
			if _fight != null and _fight.wants("rich"):
				_rich_state = "fight"
				_fight.start("rich")
				return
			_rich.face_point(_shipment_at())                # F10: watching the Shipment come, not the ridge
			if _beat == Beat.DOCK and _hoist in ["set", "done"]:
				_rich_state = "to_crate"
				_way["rich"] = [_carry_spot(-1.0) + _carry_dir * 0.9, _carry_spot(-1.0)]
		"fight":
			if _fight.step_man("rich", delta):
				_rich_state = "watch"
			return
		"to_crate":
			if _folk_route(_rich, "rich") and _hoist == "done":
				_rich_state = "lift"
				_rich.face_point(_rich.position + _carry_dir)
		"lift", "carry", "set":
			if _utah_state in ["grip", "carry", "set"]:
				_tick_carry(delta)
				return
		"talk":
			_tick_lines(delta)
		"sell":
			if (_way["rich"] as Array).is_empty() or _folk_route(_rich, "rich"):
				_way["rich"] = []
				_rich.face_point(_player_pos)
	Ep2DockGait.step_round(_rich)
	_rich.step(delta)

func _kept_by() -> Vector3:
	return _rich.global_position if _rich != null and _rich_state == "talk" else super()

func _rich_says() -> void:
	if _hud == null:
		return
	var id: String = Ep2TownVoiceBank.id_for("rich", RICH_LINE)
	_listen_until = _elapsed + Ep2Speech.pace(id, RICH_LINE)
	_hud.speech("RICH: " + RICH_LINE, 3.4, Ep2Speech.voiced(id))
	if id != "":
		_speak(id)

## Where the Shipment is right now (on the water, on the hook, on the pad): what Rich and Utah watch.
func _shipment_at() -> Vector3:
	if _crate != null and _crate.is_inside_tree() and _crate.visible:
		return _crate.global_position
	return DOCK_DECK + HOOK_TIP

func is_rich_collecting() -> bool: return _rich_state in ["to_crate", "lift", "carry", "set"]
func rich_state() -> String: return _rich_state
func crate_collected() -> bool: return _rich_state in ["gone", "sell", "tie"]
func get_rich() -> Ep2TownFolk: return _rich

func lend_lake(lake: Node3D) -> void:
	var visuals: Node3D = lake.get("_visuals")
	if visuals == null or _lake_root == null:
		return
	if is_instance_valid(_lake_visuals) and _lake_visuals != visuals:
		_lake_visuals.queue_free()                          # the first climb's copy (and its horse) is stale now
	visuals.reparent(_lake_root, false)
	visuals.position = Vector3.ZERO
	_ahead_road(visuals, false)
	drop_lake_preview(visuals)
	_lake_visuals = visuals
	_lent_from = lake
	var horse: Node3D = lake.get("_horse")
	if horse != null and horse.get_parent() == lake:
		horse.reparent(visuals, false)
		_lent_horse = horse

## The lake's shore road as seen on past the overlook (Ep2LakeShorePath "ShoreTrailAhead") lies on the lake's own hills: behind the
## ridge it would run under the ridge's road, so it is hidden while the lake stands here and shown again when it goes home.
func _ahead_road(visuals: Node, on: bool) -> void:
	var ahead: Node3D = visuals.find_child("ShoreTrailAhead", false, false) as Node3D
	if ahead != null:
		ahead.visible = on

func return_lake() -> void:
	if not is_instance_valid(_lent_from):
		return
	if is_instance_valid(_lent_horse):
		_lent_horse.reparent(_lent_from, false)
	if is_instance_valid(_lake_visuals):
		_lake_visuals.reparent(_lent_from, false)
		_lake_visuals.position = Vector3.ZERO
		_ahead_road(_lake_visuals, true)
	_lake_visuals = null
	_lent_from = null
	_lent_horse = null

func prepare_lake_preview(visuals: Node3D) -> void:
	var ground: MeshInstance3D = visuals.get_node_or_null("ShoreAndMountain") as MeshInstance3D
	if ground != null and ground.material_override is ShaderMaterial:
		(ground.material_override as ShaderMaterial).set_shader_parameter("clip_z", LAKE_CLIP_Z)
	_ahead_road(visuals, false)
	if visuals.has_meta("ridge_cut"):
		return
	visuals.set_meta("ridge_cut", true)
	_trim_lake_flora(visuals)
	_close_lake_hills(visuals)

## The lake's copy of this room (LogansLakeChamber.preview_ridge, "RidgeAhead") goes the frame the lake's visuals come here: this room's
## own visuals stand where the copy stood, so nothing on screen changes.
func drop_lake_preview(visuals: Node3D) -> void:
	var copy: Node = visuals.get_node_or_null("RidgeAhead")
	if copy != null:
		visuals.remove_child(copy)
		copy.free()

## The held gun's own key light and no world shadows on it, as at the lake, on the trail and on the auction road.
func _gun_light() -> void:
	if _vm == null:
		return
	_vm.set_world_shadows(false)
	_vm.set_own_light(WoodsQuadChamber.VM_KEY_ENERGY, _sun)
	_vm.match_scene(_env_node.environment)

## The climb's objective, the same words on both sides of the lake -> ridge swap (it changed ON the swap frame: one more tell of the seam).
const CLIMB_OBJECTIVE := "Climb to the ridge: follow the river to the DAY-88 marker."

func adopt_lake(lake: Ep2Interlude) -> void:
	var visuals: Node3D = lake.get("_visuals")
	if visuals == null or _lake_root != null:
		return
	_lake_root = Node3D.new()
	_lake_root.name = "LakeBehind"
	_lake_root.position = LAKE_OFFSET
	_visuals.add_child(_lake_root)
	if _crate == null and armory.river_gear and armory.day88_outflow_started:
		_build_crate(lake.take_staged_shipment())
	visuals.reparent(_lake_root, false)
	visuals.position = Vector3.ZERO
	_ahead_road(visuals, false)
	_lake_visuals = visuals
	var horse: Node3D = lake.get("_horse")
	if horse != null:
		horse.reparent(visuals, false)                      # the horse he left at the water stays at the water
	_env_node.environment = (lake.get("_env_node") as WorldEnvironment).environment
	var sun: DirectionalLight3D = lake.get("_sun")
	_sun.basis = sun.basis
	_sun.light_color = sun.light_color
	_sun.light_energy = sun.light_energy
	_sun.shadow_enabled = sun.shadow_enabled
	_sun.directional_shadow_max_distance = sun.directional_shadow_max_distance
	_sun.directional_shadow_mode = sun.directional_shadow_mode
	_sun.directional_shadow_split_1 = sun.directional_shadow_split_1
	_sun.directional_shadow_split_2 = sun.directional_shadow_split_2
	_sun.directional_shadow_split_3 = sun.directional_shadow_split_3
	_sun.directional_shadow_blend_splits = sun.directional_shadow_blend_splits
	_sun.directional_shadow_pancake_size = sun.directional_shadow_pancake_size
	_sun.directional_shadow_fade_start = sun.directional_shadow_fade_start
	_sun.shadow_bias = sun.shadow_bias
	_sun.shadow_normal_bias = sun.shadow_normal_bias
	_sun.shadow_blur = sun.shadow_blur
	if not is_equal_approx(sun.directional_shadow_max_distance, RIDGE_SHADOW_DISTANCE):
		var tw: Tween = create_tween()
		tw.tween_property(_sun, "directional_shadow_max_distance", RIDGE_SHADOW_DISTANCE, RIDGE_SHADOW_EASE_S).set_trans(Tween.TRANS_SINE)
	# the valley's floor starts where the lake's hills stop (done already while he was at the lake: prepare_lake_preview), and the
	# lake's copy of this room goes: the real one stands exactly where the copy stood
	prepare_lake_preview(visuals)
	drop_lake_preview(visuals)
	_gun_light()
	var box: Control = lake.get("_dialogue_panel")
	var left: float = float(lake.get("_talk_t"))
	if box != null and box.visible and left > 0.0 and _hud_layer != null:
		box.reparent(_hud_layer, false)
		get_tree().create_timer(left, false).timeout.connect(box.queue_free)
		lake.set("_dialogue_panel", null)
		lake.call("_build_dialogue")                        # the lake keeps a box of its own for a later visit
	if _valley != null:
		_valley.position.z = LAKE_OFFSET.z + LAKE_CLIP_Z + 1200.0 - 2.0

func _trim_lake_flora(visuals: Node3D) -> void:
	for node in visuals.find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = (node as MultiMeshInstance3D).multimesh
		if mm == null:
			continue
		for i in mm.instance_count:
			var xf: Transform3D = mm.get_instance_transform(i)
			if xf.origin.z > LAKE_CLIP_Z:
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), xf.origin))

## The cut face where the lake's terrain stops, as a slope of the same ground down to the valley floor.
func _close_lake_hills(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col := Color(0.20, 0.30, 0.13)
	for ix in 150:
		var x0: float = -130.0 + ix * 2.0
		var x1: float = x0 + 2.0
		var a := Vector3(x0, Ep2LakeLandform.terrain_height(x0, LAKE_CLIP_Z), LAKE_CLIP_Z)
		var b := Vector3(x1, Ep2LakeLandform.terrain_height(x1, LAKE_CLIP_Z), LAKE_CLIP_Z)
		var a2 := Vector3(x0, -0.5, LAKE_CLIP_Z + maxf(a.y, 0.0) * 1.6)
		var b2 := Vector3(x1, -0.5, LAKE_CLIP_Z + maxf(b.y, 0.0) * 1.6)
		_quad(st, a, b, b2, a2, col)
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = "LakeHillsEnd"
	mesh.mesh = st.commit()
	var m := _mat(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic_specular = 0.06
	var grass: StandardMaterial3D = Ep2Pbr.make("slope_grass", Color(0.24, 0.32, 0.15), 5.0) if Ep2Pbr.available() else null   # the ridge's grass, shaded: it faces the sun
	if grass != null:
		m = grass.duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = m
	parent.add_child(mesh)

# --- geometry helpers --------------------------------------------------------------------------------------------------------

func river_point(s: float) -> Vector3:
	if _river_pts.is_empty():
		return Vector3.ZERO
	var d: float = clampf(s, 0.0, _river_total)
	var i: int = 1
	while i < _river_arc.size() - 1 and _river_arc[i] < d:
		i += 1
	var seg: float = maxf(_river_arc[i] - _river_arc[i - 1], 0.0001)
	return _river_pts[i - 1].lerp(_river_pts[i], clampf((d - _river_arc[i - 1]) / seg, 0.0, 1.0))

func river_dir(s: float) -> Vector3:
	var d: Vector3 = river_point(s + 1.0) - river_point(s - 1.0)
	return d.normalized() if d.length_squared() > 0.0001 else Vector3(0, 0, 1)

func river_right(s: float) -> Vector3:
	var d: Vector3 = river_dir(s)
	return Vector3(-d.z, 0, d.x)

func river_s_of(p: Vector2) -> float:
	var best: float = INF
	var at: float = 0.0
	for i in _river_pts.size():
		var d: float = Vector2(_river_pts[i].x, _river_pts[i].z).distance_squared_to(p)
		if d < best:
			best = d
			at = _river_arc[i]
	return at

func _river_x(z: float) -> float:
	for i in RIVER_POINTS.size() - 1:
		var a: Vector2 = RIVER_POINTS[i]
		var b: Vector2 = RIVER_POINTS[i + 1]
		if z <= b.y:
			return lerpf(a.x, b.x, clampf((z - a.y) / maxf(b.y - a.y, 0.001), 0.0, 1.0))
	return (RIVER_POINTS[-1] as Vector2).x

## The nearest point on the ridge path to `p` (x/z): [point on the centre line with its height, arc length, unit right].
func ridge_nearest(p: Vector3) -> Array:
	var best_d: float = INF
	var best: Array = [RIDGE_POINTS[0], 0.0, Vector3.RIGHT]
	for i in RIDGE_POINTS.size() - 1:
		var a: Vector3 = RIDGE_POINTS[i]
		var b: Vector3 = RIDGE_POINTS[i + 1]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var t: float = clampf(Vector2(p.x - a.x, p.z - a.z).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var q: Vector3 = a.lerp(b, t)
		var d: float = Vector2(p.x - q.x, p.z - q.z).length_squared()
		if d < best_d:
			best_d = d
			var dir := ab.normalized()
			best = [q, lerpf(_ridge_arc[i], _ridge_arc[i + 1], t), Vector3(-dir.y, 0, dir.x)]
	return best

static func road_under(p: Vector3) -> Vector3:
	var best_d: float = INF
	var best_y: float = float((RIDGE_POINTS[0] as Vector3).y)
	for i in RIDGE_POINTS.size() - 1:
		var a: Vector3 = RIDGE_POINTS[i]
		var b: Vector3 = RIDGE_POINTS[i + 1]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var t: float = clampf(Vector2(p.x - a.x, p.z - a.z).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var q: Vector3 = a.lerp(b, t)
		var d: float = Vector2(p.x - q.x, p.z - q.z).length_squared()
		if d < best_d:
			best_d = d
			best_y = q.y
	var a0: Vector3 = RIDGE_POINTS[0]
	var b0: Vector3 = RIDGE_POINTS[1]
	var along: float = Vector2(p.x - a0.x, p.z - a0.z).dot(Vector2(b0.x - a0.x, b0.z - a0.z).normalized())
	return Vector3(best_y, sqrt(best_d), along)

func ridge_s(p: Vector3) -> float:
	return float(ridge_nearest(p)[1])

## How far along the ridge he has come, 0..1 (the region map's marker).
func ridge_progress() -> float:
	return ridge_s(_player_pos) / maxf(_ridge_arc[_ridge_arc.size() - 1], 1.0) if not _ridge_arc.is_empty() else 0.0

## The ridge keeps him on its path: within RIDGE_HALF of the centre line, standing on its height.
func _collide(p: Vector3) -> Vector3:
	var out: Vector3 = _on_ridge(p)
	for w in _watchers:                                   # Hammer's men are solid: he goes round one, never through him
		if str(w["state"]) == "dead" or not is_instance_valid(w["folk"]):
			continue
		var off: Vector2 = _flat(out) - _flat((w["folk"] as Node3D).position)
		if off.length() < MAN_BODY_R:
			var push: Vector2 = (off.normalized() if off.length() > 0.01 else Vector2(-1.0, 0.0)) * (MAN_BODY_R - off.length())
			out = _on_ridge(out + Vector3(push.x, 0.0, push.y))
	return out

const MAN_BODY_R := 0.75

func _on_ridge(p: Vector3) -> Vector3:
	var near: Array = ridge_nearest(p)
	var c: Vector3 = near[0]
	var right: Vector3 = near[2]
	var off: float = clampf((p - c).dot(right), -RIDGE_HALF, RIDGE_HALF)
	var out: Vector3 = c + right * off
	out.y = p.y
	return _barrack_push(out) if not _barracks.is_empty() else out

# --- setup ---------------------------------------------------------------------------------------------------------------------

func _on_setup() -> void:
	_rng.seed = 88
	_says = Ep2RiverSays.new()
	_says.room = self
	Ep2DrawMusic.keep_lake(self)
	# he is still mid-stride on Logan's path: same point, same way he was looking, the same river on his left
	_player_pos = (handoff["ridge_from"] as Vector3) + LAKE_OFFSET if handoff.has("ridge_from") else SPAWN
	_player_pos = _collide(_player_pos)
	_ground_y = (ridge_nearest(_player_pos)[0] as Vector3).y
	# the eye starts where the lake left it (the trail's few cm of rise, or a horse's height) and settles while he walks: no pop
	var from_eye: float = float(handoff.get("eye", FPS_EYE_HEIGHT)) + ((handoff["ridge_from"] as Vector3).y + LAKE_OFFSET.y - _ground_y if handoff.has("ridge_from") else 0.0)
	eye_height = clampf(from_eye, FPS_EYE_HEIGHT - 0.8, FPS_EYE_HEIGHT + 0.8)
	_player_pos.y = _ground_y
	_apply_handoff_gaze(0.0, -0.02, PI)                   # yaw 0 = +z = up the ridge; both rooms share the convention, so the view is unbroken
	_health = 3
	_heart_worn = 0.0
	if _ride != null:
		_ride.reset()
	_gun_light()
	if _hud != null:
		_hud.show_health = true
	_blocked_reason = ""
	if not armory.river_gear:
		_blocked_reason = "shipment"
	elif not armory.day88_outflow_started:
		_blocked_reason = "staging"
	elif not armory.sniper_owned:
		_blocked_reason = "sniper"
	elif not handoff.has("ridge_from") and Ep2Extras.state() != "loading":
		_build_crate()
	_build_cover_touch()
	_man_the_ridge()
	_man_the_wood()
	_advance_to(Beat.APPROACH)
	if Ep2Extras.has("res://src/episode2/extras/audio/lake/water.ogg"):
		_water_loop = _loop_player("res://src/episode2/extras/audio/lake/water.ogg", -14.0)
		_water_loop.play()

func _on_beat_entered(b: int) -> void:
	if _hud == null:
		return
	match b:
		Beat.APPROACH:
			_hud.objective = CLIMB_OBJECTIVE
		Beat.OVERLOOK:
			_hud.objective = "Hold the overlook and look down at the launch pool."
		Beat.BLOCKED:
			if _blocked_reason == "shipment":
				_hud.objective = "Buy the Day-88 Shipment at Rich & Utah's counter."
			elif _blocked_reason == "staging":
				_hud.objective = "Stage the Day-88 Shipment at Logan's Lake first."
			else:
				_hud.objective = "The day-88 run needs the Sharps buffalo gun from Rich & Utah's counter."
		Beat.DOCK:
			_hud.objective = "DAY-88 RUN · Watch for Rich & Utah at the lower dock."

func _shows_health() -> bool:
	return true

func get_health() -> int:
	return _health

func _heal_full() -> bool:
	if _health >= 3:
		return false
	_health = 3
	_heart_worn = 0.0
	return true

# --- the run -------------------------------------------------------------------------------------------------------------------

func _tick(delta: float) -> void:
	# A restored ridge may open while the hero crate is still streaming.
	if _blocked_reason.is_empty() and _crate == null and Ep2Extras.state() != "loading":
		_build_crate()
		if _crate != null:
			_refresh_hidden_dock_cast()
	# H13: a ridge that opened before the streamed rifleman mounted gets its watchers the moment he does (never a ridge without them)
	if not _watchers_spawned and _visuals != null and Ep2HammerLoadout.rifle_available():
		_man_the_ridge()
		_man_the_wood()
	_invuln = maxf(0.0, _invuln - delta)
	_shot_mercy = maxf(0.0, _shot_mercy - delta)
	eye_height = move_toward(eye_height, FPS_EYE_HEIGHT, delta * 0.8)
	if _ride != null and _ride.riding():
		_set_ground(floor_at(_player_pos))              # her wheels keep to the slope
	else:
		_ground_y = floor_at(_player_pos)
	match _beat:
		Beat.APPROACH:
			if ridge_s(_player_pos) >= ridge_s(MARKER):
				if _blocked_reason != "":
					_advance_to(Beat.BLOCKED)
				else:
					_advance_to(Beat.OVERLOOK)
		Beat.OVERLOOK:
			_tick_activation(delta)
		Beat.RUN:
			_tick_run(delta)
		Beat.DOCK:
			_tick_dock(delta)
		Beat.DONE:
			if not _world_revisit and ridge_s(_player_pos) <= HOME_S and not _resolved and has_player_control() and _handoff_ok():
				if _ride != null:
					_ride.ride.hush()
				_resolve({"next_chamber": "logans_lake", "after_day88": true, "river_complete": true, "gates": _gates_passed, "losses": _losses,
					"downs": _downs, "companion": ""})
	if _fight != null:
		_fight.tick(delta)
	if _beat != Beat.DOCK:
		_tick_utah(delta)                             # out with Rich since the last gate began (_tick_dock ticks him on the dock beat)
	_tick_rich(delta)
	if _ride != null:
		if _world_revisit and _ride.riding():
			_ride.leave()                            # he rode her on to the lake
		_ride.tick(delta)
	if _dock_view:
		_tick_dock_view()
	if _crate != null:
		_place_crate(delta)
		_wear.shelter = smoothstep(-3.0, -7.0, _crate.position.x - DOCK_DECK.x)          # the warehouse front breaks the wind
		_wear.step(delta)
	_says.tick(delta)
	_tick_cover(delta)
	_step_bears(delta)
	if _wood != null:
		_wood.tick(delta)
	_step_rafts(delta)
	_step_bleeders(delta)
	_step_watchers(delta)
	_step_arrows(delta)
	_step_obstacles(delta)

## Option A: on the first overlook, looking squarely at the launch pool for half a second, the current takes the crate.
func _tick_activation(delta: float) -> void:
	if _crate == null:
		return
	var o: Vector3 = OVERLOOKS[0]
	var pool: Vector3 = river_point(river_s_of(LAUNCH_POINT))
	var eye: Vector3 = _player_pos + Vector3(0, eye_height, 0)
	var looking: bool = _look_dir().dot((pool - eye).normalized()) >= LOOK_DOT
	if _flat(_player_pos).distance_to(_flat(o)) <= OVERLOOK_R and looking:
		_look_t += delta
		if _look_t >= LOOK_HOLD:
			_launch()
	else:
		_look_t = 0.0

func _look_dir() -> Vector3:
	var cp: float = cos(_look_pitch)
	return Vector3(sin(_look_yaw) * cp, sin(_look_pitch), cos(_look_yaw) * cp)

func _launch() -> void:
	if _launched or _crate == null or not armory.river_gear or not armory.day88_outflow_started:
		return
	_launched = true
	_set_tabs_live(true)                                # the Tabs shipment tile pulses while the run is on
	if _hud != null:
		_hud.toast("DAY-88 RUN LIVE", 2.4)
	_advance_to(Beat.RUN)
	_begin_gate(0)

func _begin_gate(g: int) -> void:
	_says.gate_began(g)
	assert(g >= _gate or _falling_back, "day-88 gates go back only when the Shipment is lost")
	_gate = g
	_gate_cleared = false
	_tip_warned = false
	_gates_passed = maxi(_gates_passed, g + 1)
	_wave_spawned = false
	gate_log.append([g, _crate_s, _player_pos])          # J10: what started it - the crate's place on the river, wherever he stood
	if g == 2:
		_rich_to_dock()                                   # Rich comes down to the dock for the last gate
	_wave_left = WAVES[g]
	_spawn_queue.clear()
	for i in WAVES[g]:
		_spawn_queue.append(i)
	_spawn_t = 1.2
	_spawn_far_bank_and_rafts(g)
	_resupply(g)
	_gate_ammo = armory.snapshot()
	_gate_wear = _wear.snapshot() if _wear != null else {}
	_checkpoint_take()                       # each gate is a checkpoint: purse, tallies and the bed as the gate opens
	if not _falling_back:
		_gate_marks[g] = {"ammo": _gate_ammo, "wear": _gate_wear, "ledger": _cp_ledger, "music": _cp_music}
	_launch_delay = 1.0
	if _hud != null:
		_hud.objective = "DAY-88 RUN · GATE %d/3 · %s · cover the shipment from the ridge." % [g + 1, GATE_NAMES[g]]
		_hud.toast("GATE %d/3 · %s" % [g + 1, GATE_NAMES[g]], 2.0)

func _hold_s() -> float:
	var dock: float = river_s_of(DOCK_POINT)
	for o in _obstacles:
		if not bool(o["broken"]) and float(o["stop_s"]) >= _crate_s - 0.05:
			return minf(float(o["stop_s"]), dock)
	return dock

## The river s where gate `g` begins: the crate reaching it brings that gate's wave (J10).
func _gate_start_s(g: int) -> float:
	return river_s_of(GATE_AT[clampi(g, 0, GATE_AT.size() - 1)])

func _tick_run(delta: float) -> void:
	_launch_delay = maxf(0.0, _launch_delay - delta)
	_tick_director(delta)
	# the gate's wave comes off the banks a few seconds apart, ahead of the crate
	if not _spawn_queue.is_empty():
		_spawn_t -= delta
		if _spawn_t <= 0.0 and _river_bears_alive() < RIVER_BEARS_MOST:
			_spawn_river_bear(int(_spawn_queue.pop_front()))
			_spawn_t = 3.0
	var cleared: bool = _spawn_queue.is_empty() and _river_bears_alive() == 0 and _raiders_alive() == 0
	var aboard: int = _bears_aboard()
	var drain: float = _hooked_rafts() * RAFT_DRAIN
	# the crate drifts unless a bear has hold of it
	if _launch_delay <= 0.0 and aboard == 0 and drain == 0.0 and not crate_ashore():
		var v: float = float(DRIFT[_gate][1] if cleared else DRIFT[_gate][0])
		_crate_s = minf(_crate_s + v * delta, _hold_s())
	_tick_haul(delta, float(aboard) + (0.0 if crate_ashore() else drain))
	if _crate_board >= BOARD_TIME:
		_package_lost()
		return
	# a ground scrape on the way down to the next ledge, once the gate is clear
	if cleared:
		_gate_cleared = true
	if cleared and _gate < 2 and not _ridge_scrapes[_gate]:
		_ridge_scrapes[_gate] = true
		_spawn_ridge_bear(_gate)
	_tick_pinned(delta)
	# J10: the Shipment is the one clock. Its reaching the next stretch of river brings that gate's wave, whether he has kept up or not;
	# the dock beat begins when it is at the dock with the last gate's wave down (Utah does not come out for the crane under fire).
	if _gate < 2 and _crate_s >= _gate_start_s(_gate + 1) - 0.05:
		_begin_gate(_gate + 1)
	elif _gate == 2 and cleared and not crate_ashore() and _crate_s >= river_s_of(DOCK_POINT) - 0.05:
		_advance_to(Beat.DOCK)
		_dock_t = 0.0
		_utah_arrives()

# --- the haul and the rope -----------------------------------------------------------------------------------------------------

var _rope: Node3D = null
var _rope_barrack: int = -1
var _haul_say: float = 0.0
var rope_saves: int = 0

## Metres the Shipment has been hauled from mid-river toward the far bank.
func haul_m() -> float:
	return HAUL_M * clampf(_crate_board / BOARD_TIME, 0.0, 1.0)

func crate_ashore() -> bool:
	return haul_m() > RIVER_HALF

## Whoever has hold of the Shipment drags it to the far bank and on to the trees. Let go in the water, the current brings it back; on
## the bank it lies where they left it until Lil Blunt ropes it in.
func _tick_haul(delta: float, pull: float) -> void:
	_haul_say = maxf(0.0, _haul_say - delta)
	if pull > 0.0:
		var rate: float = minf(pull, HAUL_CREW) * (HAUL_LAND if crate_ashore() else 1.0) * (ROPE_HOLD if rope_fast() else 1.0)
		_crate_board = minf(BOARD_TIME, _crate_board + rate * delta)
		if _crate_board >= BOARD_TIME * 0.3 and not _tip_warned:
			_tip_warned = true
			if _hud != null:
				_hud.toast("THEY'RE HAULING THE SHIPMENT OFF THE RIVER · SHOOT THEM OR ROPE IT", 3.0)
	elif not crate_ashore():
		_crate_board = maxf(0.0, _crate_board - delta * HAUL_BACK)
	elif _haul_say <= 0.0 and not rope_fast() and _hud != null:
		_haul_say = 7.0
		_hud.toast("THE SHIPMENT IS ON THE BANK · THROW THE ROPE FROM A BARRACK", 2.6)
	if _crate_board < BOARD_TIME * 0.1:
		_tip_warned = false
	_tick_rope(delta)

func rope_fast() -> bool:
	return _rope != null and _rope.is_fast()

func rope_out() -> bool:
	return _rope != null and _rope.is_out()

## The barrack he is standing in, or -1.
func barrack_index() -> int:
	for i in _barracks.size():
		var l: Vector3 = _barrack_local(_barracks[i], _player_pos)
		if absf(l.x) < BARRACK_X and l.z > BARRACK_WING.x and absf(l.y) < 1.6:
			return i
	return -1

func can_throw_rope() -> bool:
	return _beat == Beat.RUN and has_player_control() and not rope_out() and _crate != null and barrack_index() >= 0 \
		and _crate_board >= BOARD_TIME * ROPE_NEEDED and _player_pos.distance_to(_crate.position) <= ROPE_REACH

func _crate_ring() -> Vector3:
	return _crate.position + Vector3(0.0, _crate_half.y * 2.0 + 0.05, 0.0)

func _rope_anchor() -> Vector3:
	var b: Array = _barracks[_rope_barrack]
	return (b[0] as Vector3) + (b[1] as Vector3) * (BARRACK_X - 0.1) + (b[2] as Vector3) * 3.2 + Vector3(0.0, 1.15, 0.0)

## The interact verb in a barrack, and his trigger while the rope is in his hands: takes the rope off its peg, throws the hook where he
## looks, then each press is one pull on the line.
func use_rope() -> bool:
	if rope_fast():
		if not _rope_hands.can_pull() or barrack_index() != _rope_barrack:
			return false
		_rope_hands.pull()
		_heave_left += HEAVE_PULL
		_rope.heave()
		_sfx("ep2_bow_creak")
		return true
	if rope_out():
		if _rope.state != ROPE.State.IN_HAND or not _rope_hands.is_up() or _rope_hands.phase != Ep2RopeHands.Phase.SWING:
			return false
		_rope_hands.cast()
		return true
	if not can_throw_rope():
		return false
	if _rope == null:
		_make_rope()
	_set_cover(false)
	set_aim(false)
	_rope_barrack = barrack_index()
	_heave_left = 0.0
	(_rope_coils[_rope_barrack] as Node3D).hide()
	_rope.take_in_hand()
	_rope_hands.take_up()
	_tick_rope(0.0)
	if _hud != null and TouchUi.keys_shown():
		_hud.toast("LOOK AT THE SHIPMENT AND THROW · AIM DRAWS YOUR GUN", 2.4)
	return true

var _rope_hands: Ep2RopeHands = null
var _heave_left: float = 0.0                  # bear-seconds of the pull in his hands still to reach the crate

## No gun comes up while the board's rope is in his hands.
func select_weapon(id: String) -> bool:
	return false if _ride != null and _ride.hauling() else super.select_weapon(id)

func _make_rope() -> void:
	if _rope != null:
		return
	_rope = ROPE.new()
	_rope.name = "RiverRope"
	_visuals.add_child(_rope)
	_rope.caught.connect(_on_rope_caught)
	_rope.missed.connect(_on_rope_missed)
	_rope_hands = Ep2RopeHands.new()
	_visuals.add_child(_rope_hands)
	_rope_hands.build(ROPE.make_hand_coil(), _env_node.environment)
	_rope_hands.released.connect(_on_hook_released)

func holding_rope() -> bool:
	return _rope_hands != null and _rope_hands.busy()

## His gun is down out of the frame while his hands are on the rope, and comes back up as they come off it.
func _viewmodel_lowered() -> bool:
	return holding_rope() or super._viewmodel_lowered()

func _tick_viewmodel(delta: float) -> void:
	if _vm != null:
		_vm.put_away = holding_rope()
	super._tick_viewmodel(delta)

func _on_hook_released() -> void:
	var eye: Vector3 = _player_pos + Vector3(0.0, eye_height, 0.0)
	var ring: Vector3 = _crate_ring()
	var on: bool = rad_to_deg(_look_dir().angle_to(ring - eye)) <= THROW_ASSIST_DEG
	_rope.throw_at(_rope_hands.hook_in_hand(), ring if on else _rope_lands(eye, _look_dir()), not on)
	_sfx("throw")

## Where a hook thrown along `dir` comes down: on the water or the bank below, no farther than the rope reaches.
func _rope_lands(eye: Vector3, dir: Vector3) -> Vector3:
	var reach: float = ROPE_REACH * 0.8
	if dir.y < -0.02:
		reach = minf(reach, (WATER_Y - eye.y) / dir.y)
	var p: Vector3 = eye + dir * reach
	p.y = maxf(_bank_y(p), WATER_Y - 0.1)
	return p

func _on_rope_missed() -> void:
	_rope_hands.reel()
	var at: Vector3 = _rope.hook_at
	if absf(at.y - WATER_Y) < 0.3:
		_splash(at, 0.5)
	if _hud != null:
		_hud.toast("MISSED · LOOK AT THE SHIPMENT AND THROW AGAIN", 1.8)

func _on_rope_caught() -> void:
	IMPACTS.hit(attempt_fx_root(), _crate_ring(), Vector3.UP, "wood", 1.6)
	_sfx("ep2_bow_loose")
	_rope_hands.hold()
	if _hud != null:
		_hud.toast("HOOKED · HEAVE [E]" if TouchUi.keys_shown() else "HOOKED · HEAVE", 1.8)

func _rope_done(text: String) -> void:
	if _rope == null or not _rope.is_out():
		return
	_rope.coil_up()
	_rope_hands.let_go()
	if _rope_barrack >= 0:
		(_rope_coils[_rope_barrack] as Node3D).show()
	_rope_barrack = -1
	if text != "" and _hud != null:
		_hud.toast(text, 2.0)

func _tick_rope(delta: float) -> void:
	if _rope_hands == null:
		return
	var eye: Vector3 = _player_pos + Vector3(0.0, eye_height, 0.0)
	if rope_out():
		if barrack_index() != _rope_barrack or not has_player_control():
			_rope_done("YOU LET GO OF THE ROPE")
		elif _crate_board <= 0.0 and _rope.state != ROPE.State.FLYING:
			if rope_fast():
				rope_saves += 1
			_rope_done("THE SHIPMENT IS BACK ON THE WATER")
	if not rope_out():
		_rope_hands.step(delta, eye, _look_yaw, _look_pitch, eye + _look_dir() * 6.0)
		return
	var far: Vector3 = _crate_ring() if rope_fast() else (_rope.hook_at if _rope.state != ROPE.State.IN_HAND else eye + _look_dir() * 6.0)
	_rope_hands.step(delta, eye, _look_yaw, _look_pitch, far)
	var pulled: float = minf(_heave_left, delta * HEAVE_PULL / (Ep2RopeHands.STROKE_S * Ep2RopeHands.PULL_SHARE))
	_heave_left -= pulled
	_crate_board = maxf(0.0, _crate_board - pulled)            # the crate comes with his hands, not in a jump
	var in_hand: bool = _rope.state == ROPE.State.IN_HAND
	_rope.step(delta, _rope_hands.fists()[1] if in_hand else _rope_hands.front_fist(), _rope_hands.hook_in_hand() if in_hand else _crate_ring(), eye,
		_rope_hands.fists()[0] if in_hand else _rope_hands.back_fist(), _rope_anchor())
	if _rope.is_reeled_in():
		_rope.take_in_hand()
		_rope_hands.take_up()

## The gate's far-bank archers and Hammer's rafts turn up with it; the swimmers still come a few seconds apart.
# The first bear loads the shared rig and merges its animation libraries.
# Do this during the ridge build, before the player starts tracking the crate.
var _ready_archer: Ep2Actor

func _prepare_archer() -> void:
	for path in [Ep2BearKit.RIG, Ep2BearKit.SIT_CLIPS, Ep2BearKit.COMBAT_CLIPS, Ep2BearKit.RIVER_CLIPS]:
		await Ep2Slice.warm(path)
	_ensure_bears_root()
	_ready_archer = Ep2BearKit.make_bear(_bears_root, Vector3.ZERO, BEAR_HEIGHT)
	_ready_archer.hide()
	_ready_archer.process_mode = Node.PROCESS_MODE_DISABLED

# Keep the pistol crew's scene resident alongside the rifleman until launch.
var _raft_cowboy: PackedScene
var _raft_gunman: PackedScene

func _prepare_raft_crew() -> void:
	await Ep2Slice.warm(GoldTownChamber.COWBOY_MODEL)
	await Ep2Slice.warm(RAFT_GUNMAN)
	_raft_cowboy = load(GoldTownChamber.COWBOY_MODEL) as PackedScene
	if Ep2Extras.has(RAFT_GUNMAN):
		_raft_gunman = load(RAFT_GUNMAN) as PackedScene
		var probe := Ep2TownFolk.new()
		add_child(probe)
		if probe.setup(RAFT_GUNMAN, 1.8):
			STANCE.install(probe, GUNMAN.install(probe, true))   # solves the crew's clips once, here
			for c in Ep2HammerLoadout.OUTLAW_COATS.size():
				Ep2HammerLoadout.wear_coat(probe, c)
		probe.free()
	_borchardt().free()

func _prepare_bow() -> void:
	Ep2BearKit.add_bow(_ready_archer)

func _spawn_far_bank_and_rafts(g: int) -> void:
	_ensure_bears_root()
	var start: float = _crate_s
	for i in int(ARCHERS[g]):
		var ready: Ep2Actor = _ready_archer if is_instance_valid(_ready_archer) else null
		_ready_archer = null
		var b: Dictionary = _bear_from_wood("ArcherBear%d_%d" % [g, i], -1.0, start + 26.0 + 22.0 * float(i), true, ready)
		b["swipe_t"] = 1.0 + 1.5 * float(i)
	for i in (RAFT_CREWS[g] as Array).size():
		_spawn_raft(g, i, start)

## Hammer's men come down the river behind the crate on a raft to hook it and drain it, and they fire at the ridge as they come.
func _spawn_raft(g: int, i: int, start: float) -> void:
	var root := Node3D.new()
	root.name = "HammerRaft%d_%d" % [g, i]
	_visuals.add_child(root)
	var timber := _mat(Color(0.33, 0.22, 0.12))
	var logs: Array = []
	for k in 5:
		var log := _box(Vector3(0.42, 0.36, 4.4), Vector3(-1.0 + float(k) * 0.5, 0.0, 0.0), timber, root)
		log.name = "Log%d" % k
		logs.append(log)
	var raft: Dictionary = {"node": root, "s": maxf(start - 34.0 - 16.0 * float(i), 0.0), "back": i / 2, "lateral": 2.8 if i % 2 == 0 else -2.8, "men": [], "hooked": false,
		"health": Ep2CreatureHealth.attach(root, RAFT_HP), "logs": logs, "broken": false, "jolt": 0.0, "list": 0.0, "draft": 0.0, "hits": 0,
		"break_t": 0.0}
	var crew: int = int(RAFT_CREWS[g][i])
	raft["crew"] = crew
	for k in crew:
		var role: String = RAFT_ROLES[g][i][k]
		var rifle: bool = role == "rifle"
		var look: Dictionary = _next_hammer_look("rifle" if rifle else "pistol")
		var height: float = float(look["height"])
		var folk := Ep2TownFolk.new()
		root.add_child(folk)
		var rig: Dictionary = {}
		if not rifle and Ep2Extras.has(RAFT_GUNMAN) and folk.setup(RAFT_GUNMAN, height, Color(0.22, 0.16, 0.11), false):
			rig = GUNMAN.install(folk, true)
			STANCE.install(folk, rig)
		var sniper: bool = role in ["prone", "kneel"] and not rig.is_empty()
		if rig.is_empty():
			folk.setup(RIFLEMAN_MODEL if rifle else GoldTownChamber.COWBOY_MODEL, height, Color(0.22, 0.16, 0.11), false)
			folk.set_pose("idle")
		folk.position = Vector3(0.0, 0.18, 0.0) if crew == 1 else Vector3(0.0 if role == "prone" else -0.55 + 1.1 * float(k), 0.18, -0.9 + 1.8 * float(k))
		_dress_hammer_man(folk, look)
		folk.set_meta("hammer_body", look["body"])
		var gun: Node3D = null
		if not rig.is_empty():
			folk.clip_blend = 0.16
			if sniper:
				gun = Ep2HammerLoadout.long_gun_in_hand(Ep2ArmoryState.BUFF)
				STANCE.hold(folk, rig, gun)
			else:
				gun = _borchardt()
				STANCE.hold(folk, rig, gun, STANCE.PISTOL_PALM)
			folk.hold_clip(STANCE.clip_for(role.capitalize(), 0.0) if sniper else STANCE.PISTOL_DUCK)
		elif not rifle:
			var band := _box(Vector3(0.38, 0.05, 0.36), Vector3(0.0, 1.71, 0.0), _mat(Color(0.24, 0.035, 0.025)), folk)   # Hammer's red hatband, as on the trail
			band.name = "HammerBand"
		var glint := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.06
		ball.height = 0.12
		glint.mesh = ball
		var glow := _mat(Color(1.0, 0.91, 0.60))
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.91, 0.60)
		glow.emission_energy_multiplier = 5.0
		glint.material_override = glow
		glint.position = RIFLE_MUZZLE * height if rifle else GoldTownChamber.COWBOY_HAND_DRAW * height + Vector3(0, 0, 0.23)
		glint.visible = false
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if gun != null:
			glint.position = Vector3(0.0, STANCE.UNDER_BORE if sniper else 0.0, float(gun.get_meta("muzzle", PISTOL_MUZZLE_Z)))
			gun.add_child(glint)
		else:
			folk.add_child(glint)
			if rifle:
				var tip: Vector3 = Ep2HammerLoadout.arm_long_gun(folk, Ep2ArmoryState.WIN)
				if tip != Vector3.INF:
					glint.position = tip
		var man: Dictionary = {"folk": folk, "raft": raft, "held": gun, "rigged": not rig.is_empty(), "state": "ride", "tell": 0.0, "cool": 1.6 + 1.3 * float(k) + float(i), "aim": Vector3.ZERO, "hp": 1, "glint": glint, "gun": "rifle" if rifle else ("sniper" if sniper else "pistol"),
			"role": role, "stance": "Prone" if role == "prone" and sniper else ("Kneel" if not rifle and not rig.is_empty() else "Stand")}
		if role == "prone" and sniper:
			_lay_bedroll(root, folk.position)
		(raft["men"] as Array).append(man)
		_raiders.append(man)
	_rafts.append(raft)

## Two tied bedrolls on the logs at the ridge-side edge (-x: the river runs +z with the ridge on its -x bank): what a man on his belly rests his barrel over.
func _lay_bedroll(raft: Node3D, at: Vector3) -> void:
	for k in 2:
		var roll := MeshInstance3D.new()
		roll.name = "Bedroll%d" % k
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.11
		mesh.bottom_radius = 0.11
		mesh.height = 0.62
		mesh.radial_segments = 12
		mesh.rings = 1
		roll.mesh = mesh
		roll.material_override = _mat(Color(0.42, 0.34, 0.24) if k == 0 else Color(0.30, 0.27, 0.22))
		roll.position = Vector3(-1.08, 0.27, at.z - 0.34 + 0.66 * float(k))
		roll.rotation.x = PI * 0.5
		raft.add_child(roll)

const RAFT_GUNMAN := Ep2HammerLoadout.OUTLAW_MODEL
const PISTOL_MUZZLE_Z := 0.23

## A Borchardt C93, its muzzle along +z and its grip at the origin.
func _borchardt() -> Node3D:
	var root := Node3D.new()
	root.name = "RaftBorchardt"
	if Ep2Extras.has(Ep2Extras.BORCHARDT_GUN):
		var real: Node3D = (load(Ep2Extras.BORCHARDT_GUN) as PackedScene).instantiate() as Node3D
		real.position = -GoldTownChamber.OPP_GUN_GRIP
		root.add_child(real)
	else:
		_box(Vector3(0.03, 0.03, 0.22), Vector3(0.0, 0.0, 0.10), _mat(Color(0.20, 0.20, 0.22)), root)
	return root

func _crew_total(g: int) -> int:
	var n: int = 0
	for c in RAFT_CREWS[g]:
		n += int(c)
	return n

var _hammer_used: Array = []
func _next_hammer_look(body: String) -> Dictionary:
	for again in 2:
		for i in HAMMER_LOOKS.size():
			if i in _hammer_used or str(HAMMER_LOOKS[i]["body"]) != body:
				continue
			_hammer_used.append(i)
			return HAMMER_LOOKS[i]
		_hammer_used = _hammer_used.filter(func(i: int) -> bool: return str(HAMMER_LOOKS[i]["body"]) != body)
	return HAMMER_LOOKS[0]

const WATCH_POSTS: Array = [Vector3(-36.0, 21.7, 60.0), Vector3(-31.0, 15.0, 168.0), Vector3(-29.0, 14.0, 203.0),
	Vector3(-34.0, 22.0, -60.0), Vector3(-35.0, 22.0, 15.0), Vector3(-32.0, 17.0, 110.0),
	Vector3(-34.0, 22.0, -26.0), Vector3(-35.0, 22.0, 37.0), Vector3(-33.0, 20.0, 85.0),
	Vector3(-32.4, 18.0, -84.0), Vector3(-35.5, 22.0, 49.0), Vector3(-33.0, 18.6, 98.0), Vector3(-30.0, 15.0, 144.0), Vector3(-29.5, 14.0, 186.0)]
## A Winchester man on the ridge (G10): no scope, so he only engages inside WIN_SPOT, holds a short aim, works the lever quickly and is
## the more dangerous one close in. The Sharps men keep the F10 long-gun numbers below (WATCH_*).
const WIN_SPOT := 110.0
const WIN_TELL := 0.7
const WIN_RELOAD := 1.8
const WIN_HIT_CLOSE := 0.35
const WIN_HIT_FAR := 0.05
const WIN_CLOSE_M := 15.0
const WATCH_RANGE := 34.0                    # inside this: the close-range hit chance (WATCH_HIT_CHANCE)
const WATCH_TELL := 1.0
const WATCH_RELOAD := 3.8
const WATCH_HIT_CHANCE := 0.3
const WATCH_SPOT := 160.0
const WATCH_HIT_FAR := 0.08
const WATCH_TELL_PER_M := 0.008              # +0.8 s of aim at 100 m
const WATCH_RELOAD_FAR := 1.6                # extra seconds between rounds at the far end
const PISTOL_SHOT := "res://src/assets/sounds/ep2_revolver_blast_%d.wav"
const WATCH_SHOT := "res://src/assets/sounds/ep2_winchester_shot_%d.wav"
const WATCH_GAP := 3.2
const SHOT_MERCY := 4.5                      # s between rounds that land: many guns, never three hits in a breath
var _watch_gap: float = 0.0
var _watchers: Array = []
var _watchers_spawned: bool = false
const WOOD_POSTS: Array = [-22.0, 26.0, 66.0, 112.0, 146.0, 186.0, 224.0]     # z along the river
const WOOD_HIDE_OFF := 12.7                   # m from the river's centre line: behind the brush, in front of the first trunks
const WOOD_OPEN_OFF := 8.7                    # out of the brush, on the open bank
const WOOD_STEP := 2.3                        # m/s between the two
const WOOD_OUT_LEAD := 0.4                    # s of reload left when he comes back out
const WOOD_BACK_S := 1.9                      # the least he stays in the brush after a shot
const SIGHT_EVERY := 0.25
const POINT_BLANK := 14.0                     # inside this a man fires as soon as his own rifle is ready, whoever else is aiming
var _wood_men: Array = []
var _wood_manned: bool = false
var _drops_root: Node3D = null

## Hammer's men take their posts on the ridge while the room is built, so they already stand there when it comes into view from the lake.
func _man_the_ridge() -> void:
	if _watchers_spawned or not Ep2HammerLoadout.rifle_available() or _visuals == null:
		return
	_watchers_spawned = true
	var root := Node3D.new()
	root.name = "RidgeWatchers"
	_visuals.add_child(root)
	_drops_root = Node3D.new()
	_drops_root.name = "RidgeDrops"
	_visuals.add_child(_drops_root)
	for i in WATCH_POSTS.size():
		if Ep2Slice.due(): await Ep2Slice.next()
		var id: String = "ridge:%d" % i
		if armory.corpses.has(id):
			continue                                      # killed on an earlier visit
		var near: Array = ridge_nearest(WATCH_POSTS[i])
		var river: Vector3 = -(near[2] as Vector3)
		if i in PRONE_POSTS:
			var prone: Dictionary = _prone_gunman(root, i, id, (near[0] as Vector3) + river * 1.4, river)
			if not prone.is_empty():
				_watchers.append(prone)
				continue
		_watchers.append(_post_gunman(root, "Watcher%d" % i, id, Ep2HammerLoadout.gun_for(Ep2HammerLoadout.RIDGE, i), i,
			(near[0] as Vector3) + river * 1.9, river, ground_at))      # J9: shot, he lies on the ridge skin under him

## Winchester men in the far bank's wood, each behind the brush at a point along the river (WOOD_POSTS). They step out of it to fire at
## Lil Blunt on the ridge and go back in to work the lever.
func _man_the_wood() -> void:
	if _wood_manned or not Ep2HammerLoadout.rifle_available() or _visuals == null or _wood == null:
		return
	_wood_manned = true
	var root := Node3D.new()
	root.name = "WoodMen"
	_visuals.add_child(root)
	for i in WOOD_POSTS.size():
		if Ep2Slice.due(): await Ep2Slice.next()
		var id: String = "wood:%d" % i
		if armory.corpses.has(id):
			continue
		var s: float = river_s_of(Vector2(0.0, float(WOOD_POSTS[i])))
		var hide: Vector3 = _on_far_bank(s, WOOD_HIDE_OFF)
		var m: Dictionary = _post_gunman(root, "WoodMan%d" % i, id, Ep2ArmoryState.WIN, i + 1, hide, river_right(s), _wood_ground)
		m["wood"] = true
		m["hide"] = hide
		m["open"] = _on_far_bank(s, WOOD_OPEN_OFF)
		_wood_men.append(m)

func _on_far_bank(s: float, off: float) -> Vector3:
	var p: Vector3 = _off_river(s, -1.0, off)
	p.y = _bank_y(p)
	return p

func _wood_ground(p: Vector3) -> float:
	return _bank_y(p)

## A Sharps man on his belly at his post: the rigged outlaw with the rifle in his own hands.
func _prone_gunman(root: Node3D, i: int, id: String, at: Vector3, river: Vector3) -> Dictionary:
	var look: Dictionary = HAMMER_LOOKS[[1, 3, 5, 10][PRONE_POSTS.find(i) % 4]]
	var folk := Ep2TownFolk.new()
	folk.name = "Watcher%d" % i
	root.add_child(folk)
	var rig: Dictionary = {}
	if Ep2Extras.has(RAFT_GUNMAN) and folk.setup(RAFT_GUNMAN, float(look["height"]), Color(0.22, 0.16, 0.11), false):
		rig = GUNMAN.install(folk, true)
	if not STANCE.install(folk, rig):
		folk.free()
		return {}
	folk.use_height = true
	folk.corpse_ground_fn = ground_at
	folk.place(at)
	_dress_hammer_man(folk, look)
	folk.clip_blend = 0.2
	var gun: Node3D = Ep2HammerLoadout.long_gun_in_hand(Ep2ArmoryState.BUFF)
	STANCE.hold(folk, rig, gun)
	folk.hold_clip(STANCE.clip_for("Prone", 0.0))
	folk.face_yaw(atan2(river.x, river.z))
	folk.rotation.y = folk.facing
	var glint: MeshInstance3D = _aim_glint()
	glint.position = Vector3(0.0, STANCE.UNDER_BORE, float(gun.get_meta("muzzle")))
	gun.add_child(glint)
	return {"folk": folk, "id": id, "gun": Ep2ArmoryState.BUFF, "state": "watch", "tell": 0.0, "cool": 0.8 + 0.6 * float(i), "glint": glint,
		"aim": Vector3.ZERO, "height": float(look["height"]), "river": river, "muzzle": Vector3.ZERO, "sees": false, "look_t": 0.02 * float(i),
		"held": gun, "stance": "Prone"}

func _post_gunman(root: Node3D, label: String, id: String, gun: String, i: int, at: Vector3, river: Vector3, corpse_ground: Callable) -> Dictionary:
	var look: Dictionary = HAMMER_LOOKS[[0, 2, 4][i % 3]]
	var height: float = float(look["height"])
	var folk := Ep2TownFolk.new()
	folk.name = label
	root.add_child(folk)
	folk.setup(Ep2HammerLoadout.RIFLEMAN_MODEL, height, Color(0.22, 0.16, 0.11), false)
	folk.use_height = true
	folk.corpse_ground_fn = corpse_ground
	folk.place(at)
	folk.set_pose("idle")
	_dress_hammer_man(folk, look)
	folk.face_yaw(atan2(river.x, river.z))
	folk.rotation.y = folk.facing
	var glint: MeshInstance3D = _aim_glint()
	glint.position = Ep2HammerLoadout.muzzle_local(height)
	# G10 + H13: a Sharps man holds the Sharps, a Winchester man the real 1886 (the baked stick read as a pistol at 20 m)
	var muzzle: Vector3 = Ep2HammerLoadout.arm_long_gun(folk, gun)
	if muzzle != Vector3.INF:
		glint.position = muzzle
	folk.add_child(glint)
	return {"folk": folk, "id": id, "gun": gun, "state": "watch", "tell": 0.0, "cool": 0.8 + 0.6 * float(i), "glint": glint,
		"aim": Vector3.ZERO, "height": height, "river": river, "muzzle": Vector3.ZERO, "sees": false, "look_t": 0.02 * float(i)}

## The spark on a barrel's end while a man aims.
func _aim_glint() -> MeshInstance3D:
	var glint := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.06
	ball.height = 0.12
	glint.mesh = ball
	var glow := _mat(Color(1.0, 0.91, 0.60))
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.91, 0.60)
	glow.emission_energy_multiplier = 5.0
	glint.material_override = glow
	glint.visible = false
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glint

## Every man of Hammer's on foot: on the ridge and in the wood across the river.
func _gunmen() -> Array:
	return _watchers + _wood_men

func get_wood_men() -> Array: return _wood_men

## Nothing solid stands between his eyes and Lil Blunt's chest. Asked a few times a second for each man.
func _has_line_on_him(w: Dictionary, delta: float) -> bool:
	w["look_t"] = float(w.get("look_t", 0.0)) - delta
	if float(w["look_t"]) <= 0.0:
		w["look_t"] = SIGHT_EVERY
		var from: Vector3 = (w["folk"] as Node3D).global_position + Vector3(0.0, 0.45 if w.has("held") else float(w["height"]) * 0.9, 0.0)
		var to: Vector3 = _player_pos + Vector3(0.0, eye_height - 0.3, 0.0) - from
		w["sees"] = shot_line.first_solid(from, to.normalized(), to.length()) == INF
	return bool(w["sees"])

func _step_watchers(delta: float) -> void:
	_watch_gap = maxf(0.0, _watch_gap - delta)
	var next_up: Dictionary = {}
	for w in _gunmen():
		if str(w["state"]) in ["watch", "cool"] and bool(w.get("near", false)) and float(w["cool"]) <= 0.0:
			w["wait"] = float(w.get("wait", 0.0)) + delta
			if next_up.is_empty() or float(w["wait"]) > float(next_up["wait"]):
				next_up = w
		else:
			w["wait"] = 0.0
	for w in _gunmen():
		var folk: Ep2TownFolk = w["folk"]
		if not is_instance_valid(folk):
			continue
		folk.step(delta)
		if str(w["state"]) == "dead":
			continue
		if w.has("shove"):
			_step_shove(w, folk, delta)
		var at: Vector3 = folk.global_position if folk.is_inside_tree() else folk.position
		var d: float = at.distance_to(_player_pos)
		var gun: String = str(w.get("gun", Ep2ArmoryState.BUFF))
		var near: bool = d <= watcher_spot(gun) and _beat != Beat.DONE and not debug_no_ranged and _has_line_on_him(w, delta)
		w["near"] = near
		if not near:
			if str(w["state"]) == "tell":
				_watcher_pose(w, false)
				(w["glint"] as Node3D).visible = false
			w["state"] = "watch"
			if w.has("wood"):
				_go_to_post(w, folk, w["hide"])
				if folk.is_walking():
					continue
			var river: Vector3 = w["river"]
			var look_at: Vector3 = (_crate.global_position if _crate != null and _crate.is_inside_tree() else at + river) - at
			folk.face_yaw(atan2(look_at.x, look_at.z))           # watching the Shipment on the water
			continue
		if w.has("wood"):
			var out: bool = str(w["state"]) == "tell" or (float(w["cool"]) <= WOOD_OUT_LEAD and not w.has("back_t"))
			if w.has("back_t"):
				w["back_t"] = float(w["back_t"]) - delta
				if float(w["back_t"]) <= 0.0: w.erase("back_t")
			_go_to_post(w, folk, w["open"] if out else w["hide"])
			if folk.is_walking():
				w["cool"] = maxf(0.0, float(w["cool"]) - delta)
				continue
		folk.face_yaw(atan2(_player_pos.x - at.x, _player_pos.z - at.z) + (Ep2HammerLoadout.aim_yaw_offset() if str(w["state"]) == "tell" and not w.has("held") else 0.0))
		match str(w["state"]):
			"watch", "cool":
				w["cool"] = float(w["cool"]) - delta
				if float(w["cool"]) <= 0.0 and (d <= POINT_BLANK or (_watch_gap <= 0.0 and (next_up.is_empty() or w == next_up) \
						and _shooters_drawing() < shooters_at_once(_gate))):     # the pressure rises by gate
					w["state"] = "tell"
					w["wait"] = 0.0
					next_up = {}
					w["tell"] = 0.0
					w["aim"] = _player_pos
					_watcher_pose(w, true)
					var glint: Node3D = w["glint"]
					glint.visible = true
					_glint_to_muzzle(w)
					glint.scale = Vector3.ONE * glint_size(d, 6.0)
			"tell":
				w["tell"] = float(w["tell"]) + delta
				if w.has("held"): _watcher_pose(w, true)
				_glint_to_muzzle(w)
				(w["glint"] as Node3D).scale = Vector3.ONE * glint_size(d, 6.0)
				if float(w["tell"]) >= watcher_tell(d, gun):
					var held: Vector3 = _raider_muzzle(w) if w.has("held") else Ep2HammerLoadout.held_muzzle(folk)
					w["muzzle"] = held if held != Vector3.INF else (folk.global_transform if folk.is_inside_tree() else folk.transform) * Ep2HammerLoadout.muzzle_local(float(w["height"]))
					w["state"] = "cool"
					w["cool"] = WIN_RELOAD if gun == Ep2ArmoryState.WIN else WATCH_RELOAD + WATCH_RELOAD_FAR * clampf((d - WATCH_RANGE) / (WATCH_SPOT - WATCH_RANGE), 0.0, 1.0)
					_watcher_pose(w, false)
					folk.kick()
					if w.has("wood"): w["back_t"] = WOOD_BACK_S
					(w["glint"] as Node3D).visible = false
					w["shots"] = int(w.get("shots", 0)) + 1
					w["shot_d"] = d
					_note_attack()
					_watch_gap = WATCH_GAP / float(shooters_at_once(_gate))
					var on_him: bool = _flat(_player_pos).distance_to(_flat(w["aim"])) <= 1.1 and _rng.randf() < watcher_hit_chance(d, gun)
					var health_was: float = _health - _heart_worn
					if on_him:
						_hurt_player(w["muzzle"], "bullet")
					w["last_hit"] = _health - _heart_worn < health_was
					w["expected_hits"] = float(w.get("expected_hits", 0.0)) + watcher_hit_chance(d, gun)
					_watcher_shot_fx(w, not (w["last_hit"] as bool))
	_tick_ridge_drops()

## A standing man brings his rifle up or down; a man on his belly keeps it on Lil Blunt, raised to him.
func _watcher_pose(w: Dictionary, up: bool) -> void:
	var folk: Ep2TownFolk = w["folk"]
	if not w.has("held"):
		folk.set_pose("draw" if up else "idle")
		return
	var from: Vector3 = (folk.global_position if folk.is_inside_tree() else folk.position) + Vector3(0.0, float(CHEST["Prone"]), 0.0)
	var to: Vector3 = _player_pos + Vector3(0.0, eye_height - 0.35, 0.0) - from
	folk.hold_clip(STANCE.clip_for("Prone", atan2(to.y, Vector2(to.x, to.z).length()) if up else 0.0))

## Between the brush and the open bank on his own feet, the brush moving as he goes through it.
func _go_to_post(w: Dictionary, folk: Ep2TownFolk, to: Vector3) -> void:
	if _flat(folk.position).distance_to(_flat(to)) < 0.25:
		return
	if not folk.is_walking() or _flat(w.get("goal", Vector3.INF)).distance_to(_flat(to)) > 0.1:
		w["goal"] = to
		folk.set_pose("idle")
		folk.walk_to(to, WOOD_STEP)
	_wood.stir(folk.get_instance_id(), folk.position, 0.55)

## A blow he lived through drives him back a step along the path, his gun knocked off its aim.
func _step_shove(w: Dictionary, folk: Ep2TownFolk, delta: float) -> void:
	var left: Vector3 = w["shove"]
	var move: Vector3 = left * minf(1.0, delta * 9.0)
	w["shove"] = left - move
	var to: Vector3 = _on_ridge(folk.position + move)
	to.y = (ridge_nearest(to)[0] as Vector3).y
	folk.place(to)
	if (w["shove"] as Vector3).length() < 0.03:
		w.erase("shove")

## The chance one of his rounds finds Lil Blunt at `d` metres (he must also still be where it was aimed, and in the open).
static func watcher_hit_chance(d: float, gun: String = Ep2ArmoryState.BUFF) -> float:
	if gun == Ep2ArmoryState.WIN:
		return 0.0 if d > WIN_SPOT else lerpf(WIN_HIT_CLOSE, WIN_HIT_FAR, clampf((d - WIN_CLOSE_M) / (WIN_SPOT - WIN_CLOSE_M), 0.0, 1.0))
	return lerpf(WATCH_HIT_CHANCE, WATCH_HIT_FAR, clampf((d - WATCH_RANGE) / (WATCH_SPOT - WATCH_RANGE), 0.0, 1.0))

## How long he holds the aim (the glint) before the round goes, at `d` metres.
static func watcher_tell(d: float, gun: String = Ep2ArmoryState.BUFF) -> float:
	if gun == Ep2ArmoryState.WIN:
		return WIN_TELL
	return WATCH_TELL + WATCH_TELL_PER_M * maxf(0.0, d - WATCH_RANGE)

## How far out a watcher with `gun` engages Lil Blunt.
static func watcher_spot(gun: String) -> float:
	return WIN_SPOT if gun == Ep2ArmoryState.WIN else WATCH_SPOT

static func shooters_at_once(gate: int) -> int:
	return SHOOTERS_BY_GATE[clampi(gate, -1, SHOOTERS_BY_GATE.size() - 2) + 1]

## The aiming glint's size at `d` metres: a spark on the barrel up close, the same pin of light from 5 m out, up to `most` far off.
static func glint_size(d: float, most: float) -> float:
	return clampf(d / 25.0, 0.2, most)

## How much of the full muzzle smoke a man `d` metres away makes: a wisp at pickaxe range, all of it from 25 m out.
static func smoke_share(d: float) -> float:
	return clampf(d / 25.0, 0.06, 1.0)

## Where the shot came from, made obvious: the crack is heard from his muzzle (3D, carries 400 m), a flash and a smoke puff hang at
## the muzzle, and a round that missed kicks up dust beside Lil Blunt (between him and the shooter's line, never on him).
func _watcher_shot_fx(w: Dictionary, missed: bool) -> void:
	var muzzle: Vector3 = w["muzzle"]
	var sound := AudioStreamPlayer3D.new()
	sound.name = "WatcherShot"
	var path: String = (PISTOL_SHOT if str(w.get("gun", "")) == "pistol" else WATCH_SHOT) % (1 + int(w.get("shots", 1)) % 3)
	if ResourceLoader.exists(path):
		sound.stream = load(path)
	sound.bus = "SFX"
	sound.unit_size = 30.0
	sound.max_distance = 400.0
	sound.volume_db = 2.0
	if str(w.get("gun", "")) in [Ep2ArmoryState.BUFF, "sniper"]:
		sound.pitch_scale = 0.78                     # the Sharps' heavier .45-70 boom (it shares the lever rifle's recordings)
		sound.volume_db = 4.0
	_fx_at(sound, muzzle, 3.0)
	if sound.is_inside_tree() and sound.stream != null:
		sound.play()
	var smoke: CPUParticles3D = _shot_puff(Color(0.86, 0.84, 0.80, 0.55), 0.35 + 0.004 * float(w.get("shot_d", 0.0)))
	var share: float = smoke_share(float(w.get("shot_d", 0.0)))
	(smoke.mesh as QuadMesh).size *= share              # particle billboards are drawn at the quad's own size, whatever the particle's scale
	smoke.initial_velocity_min *= share
	smoke.initial_velocity_max *= share
	smoke.gravity *= share
	if share < 1.0:
		smoke.preprocess = 0.05                         # a puff's first step is drawn black, which shows up close: it starts one step in
	smoke.name = "WatcherMuzzleSmoke"
	_fx_at(smoke, muzzle, 2.5)
	var flash := OmniLight3D.new()
	flash.name = "WatcherMuzzleFlash"
	flash.light_color = Color(1.0, 0.82, 0.5)
	flash.light_energy = 6.0
	flash.omni_range = 4.0
	_fx_at(flash, muzzle, 0.09)
	w["fx_muzzle"] = muzzle
	w["fx_dust"] = Vector3.INF
	if missed:
		var to2: Vector2 = _flat(_player_pos) - _flat(muzzle)
		var to_him := Vector3(to2.x, 0.0, to2.y)
		var side: Vector3 = Vector3(-to_him.z, 0, to_him.x).normalized() * (0.7 + 0.8 * _rng.randf()) * (1.0 if _rng.randf() < 0.5 else -1.0)
		var at: Vector3 = Vector3(_player_pos.x, _ground_y + 0.05, _player_pos.z) + side - to_him.normalized() * 0.6
		var dust: CPUParticles3D = _shot_puff(Color(0.66, 0.55, 0.40, 0.8), 0.5)
		dust.name = "WatcherDust"
		_fx_at(dust, at, 2.0)
		w["fx_dust"] = at

func _shot_puff(color: Color, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 14
	p.lifetime = 1.4
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, 0.3, 0)
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 32
	tex.height = 32
	m.albedo_texture = tex
	q.material = m
	p.mesh = q
	p.color = color
	p.emitting = true
	return p

## Puts a one-off effect at a world point under the room and frees it after `life` seconds (kept for tests when out of the tree).
func _fx_at(n: Node3D, at: Vector3, life: float) -> void:
	var root: Node3D = _visuals if _visuals != null else self
	root.add_child(n)
	if not n.is_inside_tree():
		n.position = at
		return
	n.global_position = at
	get_tree().create_timer(life).timeout.connect(n.queue_free)

func _watcher_on_ray(eye: Vector3, dir: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_t: float = 260.0
	for w in _gunmen():
		if str(w["state"]) == "dead" or not is_instance_valid(w["folk"]):
			continue
		var at: Vector3 = (w["folk"] as Node3D).global_position
		var body: Array = stance_capsule(w["folk"], "Prone") if w.has("held") else [at + Vector3(0, 0.3, 0), at + Vector3(0, float(w["height"]) - 0.15, 0), 0.42]
		var t: float = WoodsQuadChamber._ray_capsule(eye, dir, body[0], body[1], float(body[2]))
		if t >= 0.0 and t < best_t:
			best_t = t
			best = w
	_ray_t = best_t if not best.is_empty() else INF
	return best

## The man on this ridge a round from the lake finds first (`eye` in this room's axes): {"man", "t"}, or empty when rock or ground is in
## the way. `lake_ground` is the lake's own ground height, which this room does not hold.
func man_seen_from_lake(eye: Vector3, dir: Vector3, lake_ground: Callable) -> Dictionary:
	var man: Dictionary = _watcher_on_ray(eye, dir)
	if man.is_empty():
		return {}
	var t: float = _ray_t
	if shot_line.first_solid(eye, dir, t) < t:
		return {}
	for i in range(2, int(t)):
		var p: Vector3 = eye + dir * float(i)
		var here: float = ground_at(p)
		if p.y < float(lake_ground.call(p)) or (not is_nan(here) and p.y < here):
			return {}
	return {"man": man, "t": t}

## The kill is recorded in the armory he carries: this room may still hold the copy it was built with.
func take_round_from_lake(man: Dictionary, carried: Ep2ArmoryState, at: Vector3, dir: Vector3) -> void:
	Ep2BloodFx.wound(attempt_fx_root(), man["folk"], at, dir, 1.6, _blow_kind())
	var own: Ep2ArmoryState = armory
	armory = carried
	damage_watcher(man)
	armory = own

## One round drops a watcher: he falls back from the lip, his rifle leaves his hands and lies on the path with his rounds.
func damage_watcher(w: Dictionary, player_caused: bool = false) -> void:
	if str(w["state"]) == "dead":
		return
	w["state"] = "dead"
	var folk: Ep2TownFolk = w["folk"]
	if player_caused:
		_pay_combat_kill(false, folk.global_position + Vector3.UP)
	(w["glint"] as Node3D).visible = false
	if w.has("held"):
		folk.fall_prone(STANCE.SLUMP)
	else:
		folk.set_pose("idle")
		folk.fall_dead()
	var rifle: Node3D = Ep2HammerLoadout.split_rifle(folk)
	var river: Vector3 = w["river"]
	var at: Vector3 = (folk.global_position if folk.is_inside_tree() else folk.position) - river * 1.0
	at.y = _bank_y(at) if w.has("wood") else (ridge_nearest(at)[0] as Vector3).y
	if _drops_root != null:
		var local: Vector3 = _drops_root.to_local(at) if _drops_root.is_inside_tree() else at
		Ep2WeaponDrop.place(_drops_root, armory, str(w["id"]), str(w["gun"]), Ep2HammerLoadout.rounds_for(str(w["gun"])), local, folk.facing, rifle)

func get_watchers() -> Array: return _watchers

## Walking over a dead watcher's rifle takes it (the trail's rule): HUD "+6 Winchester 1886 rounds" or the gun itself.
func _tick_ridge_drops() -> void:
	if _drops_root == null or not has_player_control():
		return
	var drop: Ep2WeaponDrop = Ep2WeaponDrop.nearest(_drops_root, _player_pos - _drops_root.global_position if _drops_root.is_inside_tree() else _player_pos,
		Ep2WeaponDrop.WALK_OVER)
	if drop == null:
		return
	var got: Dictionary = drop.take(armory)
	if not got.is_empty() and _hud != null:
		_hud.toast(Ep2WeaponDrop.taken_text(got), 1.8)

## Build and cloth tint on his own copies of the materials (the shared GLB is never recoloured for the town).
func _dress_hammer_man(folk: Ep2TownFolk, look: Dictionary) -> void:
	if folk.model == null:
		return
	var b: float = float(look["build"])
	folk.model.scale = Vector3(folk.model.scale.x * b, folk.model.scale.y, folk.model.scale.z * b)
	if Ep2HammerLoadout.wear_coat(folk, int(look.get("coat", 0))):
		return
	var tint: Color = look["tint"]
	for mi in folk.model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as StandardMaterial3D
			if m != null:
				var own := m.duplicate() as StandardMaterial3D
				own.albedo_color = own.albedo_color * tint
				(mi as MeshInstance3D).set_surface_override_material(i, own)

## Every gate starts with what it takes to finish it: Utah left rounds at the overlook. The Armory's stock stays his; this only tops up what
## the wave needs, so a long run can never strand him on the ridge with an empty gun.
func _resupply(g: int) -> void:
	if not armory.sniper_owned:
		return
	var need: int = int(WAVES[g]) + int(ARCHERS[g]) + _crew_total(g) + 4
	need += 20                                         # H12: the director's bears between the waves
	var sharps: Ep2Winchester = armory.firearm(Ep2ArmoryState.BUFF)
	var left: bool = false
	if sharps.reserve + sharps.rounds < need:
		sharps.reserve = need - sharps.rounds
		armory.sniper_rounds = maxi(armory.sniper_rounds, need)
		left = true
	# H6 + H12: he may hold any gun here (nothing changes it for him): the rounds Utah leaves are for what is in his hands too
	var held: Ep2Winchester = armory.active_gun()
	if held != null and held != sharps and armory.equipped != Ep2ArmoryState.BUFF and held.reserve + held.rounds < need * 2:
		held.reserve = need * 2 - held.rounds
		left = true
	if left and _hud != null:
		_hud.toast("UTAH LEFT ROUNDS AT THE OVERLOOK", 2.2)

func _raiders_alive() -> int:
	var n: int = 0
	for m in _raiders:
		if str(m["state"]) != "dead":
			n += 1
	return n

func _hooked_rafts() -> int:
	var n: int = 0
	for r in _rafts:
		if bool(r["hooked"]) and _raft_has_men(r):
			n += 1
	return n

func _raft_has_men(raft: Dictionary) -> bool:
	for m in raft["men"]:
		if str(m["state"]) != "dead":
			return true
	return false

func _river_bears_alive() -> int:
	var n: int = 0
	for b in _bears:
		if not bool(b["ridge"]) and not bool(b.get("harass", false)) and str(b["state"]) != "dead":
			n += 1
	return n

func _is_calm() -> bool:
	return live_threats() == 0


## H12: everything that is after him or the Shipment right now: live bears (river, bank, archers, ridge), Hammer's men on the water,
## and the ridge watchers who have him in reach.
func live_threats() -> int:
	var n: int = 0
	for b in _bears:
		if not str(b["state"]) in ["dead", "leave"] and is_instance_valid(b["actor"]):
			n += 1
	n += _raiders_alive()
	for w in _watchers:
		if str(w["state"]) != "dead" and bool(w.get("near", false)):
			n += 1
	return n

func _director_alive() -> int:
	var n: int = 0
	for b in _bears:
		if bool(b.get("harass", false)) and str(b["state"]) != "dead":
			n += 1
	return n

## H12: keep the pressure on between and within the gates (see DIRECTOR_GAP).
func _tick_director(delta: float) -> void:
	# the director's dead go once nobody can see them (sunk, or lying a while well away from him): a run sends ~100, and every body in
	# the list is stepped every frame
	for i in range(_bears.size() - 1, -1, -1):
		var b: Dictionary = _bears[i]
		if not bool(b.get("harass", false)) or str(b["state"]) != "dead":
			continue
		var a: Ep2Actor = b["actor"]
		if not is_instance_valid(a) or not a.visible or (float(b["dead_t"]) > 8.0 and _flat(a.global_position).distance_to(_flat(_player_pos)) > 45.0):
			if is_instance_valid(a):
				a.queue_free()
			_bears.remove_at(i)
	var live: int = live_threats()
	_threat_log_t += delta
	if _threat_log_t >= 1.0:
		_threat_log_t -= 1.0
		threat_log.append(live)
		attack_log.append(_attacks_now + _shipment_attackers())     # J10: what was actually going at him or the Shipment this second
		_attacks_now = 0
	if live >= DIRECTOR_FLOOR:
		_quiet_t = 0.0
		return
	_quiet_t += delta
	if _quiet_t < DIRECTOR_GAP:
		return
	_quiet_t = 0.0
	for k in DIRECTOR_FLOOR - live:                     # back up to the floor in one go
		if _director_alive() >= DIRECTOR_MAX:
			return
		_director_send()

func _director_send() -> void:
	_director_n += 1
	_ensure_bears_root()
	if _director_n % 3 == 0:
		# an archer on the far bank, level with where he is looking down at the crate
		var a: Dictionary = _bear_from_wood("DirectorArcher%d" % _director_n, -1.0, _crate_s + 30.0, true)
		a["harass"] = true
	else:
		# a bear off the bank for the crate, a little ahead of it, the side alternating
		var side: float = -1.0 if _director_n % 2 == 0 else 1.0
		var b: Dictionary = _bear_from_wood("DirectorBear%d" % _director_n, side, _crate_s + DIRECTOR_AHEAD + 6.0 * float(_director_n % 3), false)
		b["harass"] = true

func _bears_aboard() -> int:
	var n: int = 0
	for b in _bears:
		if str(b["state"]) == "board":
			n += 1
	return n

## The crate on the water: bobbing, turning with the current, heeling over as bears haul on it.
func _place_crate(_delta: float) -> void:
	if _crate_carried or _hoist != "":
		return                                           # the crane has it, then Rich and Utah (_tick_hoist / _tick_carry)
	var p: Vector3 = river_point(_crate_s)
	var d: Vector3 = river_dir(_crate_s)
	var side: float = haul_m()
	var land: float = smoothstep(RIVER_HALF - 1.4, RIVER_HALF + 0.4, side)
	var afloat: float = 1.0 - land
	_crate.position = p - river_right(_crate_s) * side + Vector3(0, lerpf(0.18 + 0.06 * sin(_anim_t * 2.1), BANK_Y, land), 0)
	# it lists toward the hands on it, and noses up as it comes over the bank's edge
	var heel: float = deg_to_rad(13.0) * smoothstep(0.0, 2.0, side) * afloat + deg_to_rad(16.0) * 4.0 * land * afloat
	# J10: hung up on a block it swings round in the current and knocks against it (the jolt as it fetches up), riding a little high
	var sway: float = PINNED_SWAY * sin(_anim_t * 0.8) if _pinned_on >= 0 else 0.0
	_crate.position.y += 0.05 * _bump
	_crate.rotation = Vector3((0.03 * sin(_anim_t * 1.7) - 0.12 * _bump) * afloat, atan2(d.x, d.z) + sway * afloat, 0.04 * sin(_anim_t * 1.3) * afloat + heel)

func _build_obstacles() -> void:
	_obstacles.clear()
	var root := Node3D.new()
	root.name = "RiverBlocks"
	_visuals.add_child(root)
	for i in OBSTACLES.size():
		var spec: Array = OBSTACLES[i]
		var z: float = float(spec[1])
		var s: float = river_s_of(Vector2(_river_x(z), z))
		var at: Vector3 = river_point(s)
		var d: Vector3 = river_dir(s)
		var node := Node3D.new()
		node.name = ("Boulder%d" if str(spec[0]) == "rock" else "LogJam%d") % i
		root.add_child(node)
		node.position = Vector3(at.x, 0.0, at.z)
		node.rotation.y = atan2(d.x, d.z)                 # local +z runs down the river, +x across it
		var o: Dictionary = {"kind": str(spec[0]), "s": s, "hp": int(spec[2]), "max_hp": int(spec[2]), "root": node, "parts": [],
			"cracks": [], "broken": false, "break_t": -1.0, "hits": 0, "index": i}
		var depth: float = ROCK_SIZE.z * 0.5 if o["kind"] == "rock" else JAM_HALF.z
		o["stop_s"] = s - depth - CRATE_HALF_LEN - 0.25
		if o["kind"] == "rock":
			_build_boulder(o)
		else:
			_build_jam(o)
		# the water piles up against it: a white pillow across the channel on its upstream face
		var foam := MeshInstance3D.new()
		foam.name = "PiledWater"
		var fm := SphereMesh.new()
		fm.radius = 1.0
		fm.height = 2.0
		foam.mesh = fm
		var fmat := _mat(Color(0.92, 0.95, 0.94, 0.6), 0.5)
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		foam.material_override = fmat
		foam.scale = Vector3(RIVER_HALF - 0.4, 0.09, 1.1)
		foam.position = Vector3(0, WATER_Y + 0.02, -depth - 0.4)
		foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(foam)
		o["foam"] = foam
		for p in o["parts"]:
			(p as Array).append((p[0] as Node3D).transform)        # [node, rest transform]
		_obstacles.append(o)

func _stone_mesh_instance(parent: Node3D, size: Vector3, pos: Vector3, yaw: float, label: String, tone: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	if _rock_ready():
		mi.mesh = _rock_mesh
		var box: AABB = _rock_mesh.get_aabb()
		var m: StandardMaterial3D = _rock_mat.duplicate()
		m.vertex_color_use_as_albedo = false
		m.albedo_color = m.albedo_color * Color(tone, tone * 0.98, tone * 0.95)
		mi.material_override = m
		mi.scale = Vector3(size.x / maxf(box.size.x, 0.01), size.y / maxf(box.size.y, 0.01), size.z / maxf(box.size.z, 0.01))
		mi.position = pos - Vector3(box.get_center().x * mi.scale.x, box.position.y * mi.scale.y, box.get_center().z * mi.scale.z)
	else:
		var sm := SphereMesh.new()                         # before the pack mounts: a plain stone of the same size
		sm.radius = 0.5
		sm.height = 1.0
		mi.mesh = sm
		mi.material_override = _mat(Color(0.55, 0.45, 0.34) * tone)
		mi.scale = size
		mi.position = pos + Vector3(0, size.y * 0.5, 0)
	mi.rotation.y = yaw
	parent.add_child(mi)
	return mi

## A boulder in mid-channel, its base on the bed, standing well out of the water; a fixed rock either side closes the gap the crate
## would need (they stop rounds like every other river rock).
func _build_boulder(o: Dictionary) -> void:
	var node: Node3D = o["root"]
	var bed: float = -0.75
	var core := _stone_mesh_instance(node, ROCK_SIZE, Vector3(0, bed, 0), 0.35 * float(o["index"]), "Core", 0.92)
	o["parts"].append([core])
	o["half"] = Vector3(ROCK_SIZE.x * 0.5, ROCK_SIZE.y * 0.5, ROCK_SIZE.z * 0.5) * 0.92
	o["center"] = Vector3(0, bed + ROCK_SIZE.y * 0.5, 0)
	for side in [-1.0, 1.0]:
		var flank_size := Vector3(3.0, 2.3, 2.8)
		var x: float = side * (ROCK_SIZE.x * 0.5 + 0.35 + flank_size.x * 0.5)
		var flank := _stone_mesh_instance(node, flank_size, Vector3(x, bed + 0.05, 0.2 * side), 1.3 + side, "Flank", 0.86)
		if _rock_ready():
			_solid_rock(Ep2ShotLine.relative(flank, self), "%s_flank" % node.name)
	# the crack lines each stage opens (dark, thin; hidden until a stage shows them)
	var crack_mat := _mat(Color(0.12, 0.10, 0.08))
	var lines: Array = [[Vector3(0.05, 1.3, -ROCK_SIZE.z * 0.47), Vector3(0.14, 2.0, 0.1), 0.25], [Vector3(-0.9, 1.8, -ROCK_SIZE.z * 0.45), Vector3(0.12, 1.5, 0.1), -0.6],
		[Vector3(1.0, 1.4, -ROCK_SIZE.z * 0.46), Vector3(0.12, 1.7, 0.1), 0.75], [Vector3(-0.1, ROCK_SIZE.y - 0.15, 0.0), Vector3(0.16, 0.12, ROCK_SIZE.z * 0.85), 0.1]]
	for k in lines.size():
		var l: Array = lines[k]
		var c := _box(l[1], (l[0] as Vector3) + Vector3(0, bed, 0), crack_mat, node)
		c.rotation.z = float(l[2])
		c.name = "Crack%d" % k
		c.visible = false
		o["cracks"].append(c)

## The log jam: timbers wedged bank to bank across the bend's head, two layers deep, a couple of snags angled into them.
func _build_jam(o: Dictionary) -> void:
	var node: Node3D = o["root"]
	var wood := _mat(Color(0.34, 0.25, 0.16))
	var bark := _mat(Color(0.24, 0.18, 0.12))
	var logs: Array = [[0.0, 0.05, -0.5, 16.5, 0.34, 0.04], [0.3, 0.12, 0.45, 15.8, 0.31, -0.06], [-0.4, 0.62, -0.05, 14.6, 0.29, 0.09],
		[0.8, 0.66, 0.6, 12.0, 0.27, -0.12], [-3.6, 0.55, -0.9, 7.5, 0.24, 0.55], [3.9, 0.5, 0.8, 6.8, 0.22, -0.6]]
	for k in logs.size():
		var l: Array = logs[k]
		var mi := MeshInstance3D.new()
		mi.name = "Timber%d" % k
		var cyl := CylinderMesh.new()
		cyl.top_radius = float(l[4])
		cyl.bottom_radius = float(l[4]) * 1.08
		cyl.height = float(l[3])
		cyl.radial_segments = 10
		mi.mesh = cyl
		mi.material_override = wood if k % 2 == 0 else bark
		mi.position = Vector3(float(l[0]), WATER_Y + float(l[1]) - 0.1, float(l[2]))
		mi.rotation = Vector3(0, float(l[5]), PI * 0.5)    # lying across the river
		node.add_child(mi)
		o["parts"].append([mi])
	o["half"] = JAM_HALF
	o["center"] = Vector3(0, WATER_Y + 0.35, 0)

## The block that holds the crate right now (its index), or -1.
func pinned_obstacle() -> int:
	for o in _obstacles:
		if not bool(o["broken"]) and _crate_s >= float(o["stop_s"]) - 0.06 and _crate_s <= float(o["s"]):
			return int(o["index"])
	return -1

func get_obstacles() -> Array:
	return _obstacles

## Hung up on a block: a jolt when it fetches up, the objective says why it stopped (the existing style), and the broken ones drift.
func _tick_pinned(delta: float) -> void:
	var now: int = pinned_obstacle()
	if now != _pinned_on:
		if now >= 0:
			_bump = 1.0
			if _hud != null:
				var what: String = "A BOULDER" if str((_obstacles[now] as Dictionary)["kind"]) == "rock" else "A LOG JAM"
				_hud.toast("THE SHIPMENT IS HUNG UP ON %s" % what, 2.4)
				_hud.objective = "DAY-88 RUN · GATE %d/3 · the Shipment is hung up: shoot %s apart." % [_gate + 1, "the boulder" if what == "A BOULDER" else "the jam"]
		elif _hud != null and _launched:
			_hud.objective = "DAY-88 RUN · GATE %d/3 · %s · cover the shipment from the ridge." % [_gate + 1, GATE_NAMES[_gate]]
		_pinned_on = now
	_bump = maxf(0.0, _bump - delta * 1.6)

func _step_obstacles(delta: float) -> void:
	for o in _obstacles:
		if not bool(o["broken"]):
			continue
		o["break_t"] = float(o["break_t"]) + delta
		var bt: float = float(o["break_t"])
		var parts: Array = o["parts"]
		if str(o["kind"]) == "rock":
			for k in parts.size():
				var n: Node3D = parts[k][0]
				if n.name.begins_with("Rubble"):
					n.position.y = move_toward(n.position.y, float(n.get_meta("rest_y", -1.2)), delta * 1.1)
					n.position.x += float(n.get_meta("slide", 0.0)) * delta * maxf(0.0, 1.0 - bt / 2.0)
					n.rotation.x += float(n.get_meta("roll", 0.0)) * delta * maxf(0.0, 1.0 - bt / 1.6)
		else:
			# the current swings each loose timber round to run with it and carries it off, awash, until it is gone downstream
			for k in parts.size():
				var n2: Node3D = parts[k][0]
				var lag: float = 0.25 * float(k)
				if bt < lag:
					continue
				n2.rotation.y = lerp_angle(n2.rotation.y, PI * 0.5 + 0.2 * float(k % 3 - 1), delta * 0.9)
				n2.position.z += (1.6 + 0.2 * float(k % 2)) * delta
				n2.position.x *= 1.0 - 0.25 * delta
				n2.position.y = move_toward(n2.position.y, WATER_Y - 0.12, delta * 0.2)
				n2.visible = bt < 26.0

## A round into a block: true when that broke it. `dmg` is 2 for the Sharps. Public so the gate can drive it.
func damage_obstacle(o: Dictionary, dmg: int, at: Vector3 = Vector3.INF) -> bool:
	if bool(o["broken"]):
		return false
	o["hp"] = int(o["hp"]) - dmg
	o["hits"] = int(o["hits"]) + 1
	var node: Node3D = o["root"]
	var xf: Transform3D = node.global_transform if node.is_inside_tree() else node.transform
	if at == Vector3.INF:
		at = xf * (o["center"] as Vector3)
	if str(o["kind"]) == "rock":
		IMPACTS.hit(attempt_fx_root(), at, (at - xf.origin).normalized(), "stone", 1.3)
		_rock_dust(at, 0.8)
		_river_sound("rock_hit", at)
		var chip := _box(Vector3(0.42, 0.32, 0.08), xf.affine_inverse() * at, _mat(Color(0.88, 0.78, 0.62)), node)   # fresh pale stone
		chip.name = "Chip%d" % int(o["hits"])
	else:
		_splinters(at, 1.2)
		_river_sound("raft_hit", at)
		var scar := _box(Vector3(0.16, 0.16, 0.06), xf.affine_inverse() * at, _mat(Color(0.74, 0.62, 0.44)), node)
		scar.name = "Scar%d" % int(o["hits"])
	_obstacle_stage(o)
	if int(o["hp"]) <= 0:
		_break_obstacle(o)
		return true
	return false

## What the block shows for the hits it has had: the boulder's cracks open in two stages and it settles; a timber of the jam gives.
func _obstacle_stage(o: Dictionary) -> void:
	var frac: float = float(o["hp"]) / float(o["max_hp"])
	var parts: Array = o["parts"]
	if str(o["kind"]) == "rock":
		var cracks: Array = o["cracks"]
		for k in cracks.size():
			(cracks[k] as Node3D).visible = (k < 2 and frac <= 0.67) or frac <= 0.34
		var core: Node3D = parts[0][0]
		var rest: Transform3D = parts[0][1]
		core.transform = rest
		if frac <= 0.34:
			core.rotation.z += 0.07                       # split through: it settles over
			core.position.y -= 0.12
	else:
		if frac <= 0.5 and parts.size() > 2:
			var top: Node3D = parts[2][0]               # the top timber is knocked askew
			top.transform = (parts[2][1] as Transform3D)
			top.rotation.y += 0.28
			top.position.y -= 0.18

func _break_obstacle(o: Dictionary) -> void:
	o["broken"] = true
	o["break_t"] = 0.0
	var node: Node3D = o["root"]
	var xf: Transform3D = node.global_transform if node.is_inside_tree() else node.transform
	var at: Vector3 = xf * (o["center"] as Vector3)
	(o["foam"] as Node3D).visible = false
	_splash(at + Vector3(0, -0.5, 0), 2.2)
	if str(o["kind"]) == "rock":
		_rock_dust(at, 2.4)
		_river_sound("rock_break", at)
		var core: Node3D = o["parts"][0][0]
		core.visible = false
		for c in o["cracks"]:
			(c as Node3D).visible = false
		for ch in node.get_children():
			if ch.name.begins_with("Chip"):
				ch.visible = false
		# the halves and the rubble roll off it and settle low on the bed, to either side of the channel
		var pieces: Array = [[Vector3(-1.4, 0.0, 0.0), Vector3(2.6, 2.0, 2.8), -1.6], [Vector3(1.3, 0.0, 0.2), Vector3(2.4, 1.9, 2.6), 1.5],
			[Vector3(0.0, 0.3, -0.6), Vector3(1.1, 0.8, 0.9), 0.4], [Vector3(-0.4, 0.4, 0.7), Vector3(0.9, 0.7, 0.8), -0.8], [Vector3(0.5, 0.5, -0.2), Vector3(0.8, 0.6, 0.7), 0.9]]
		for k in pieces.size():
			var pc: Array = pieces[k]
			var r := _stone_mesh_instance(node, pc[1], (pc[0] as Vector3) + Vector3(0, -0.75, 0), float(k) * 1.7, "Rubble%d" % k, 0.9)
			r.set_meta("rest_y", r.position.y - 0.9 - 0.2 * float(k % 2))   # the halves end low on the bed, their backs still awash
			r.set_meta("slide", float(pc[2]))
			r.set_meta("roll", 0.6 * float(pc[2]))
			o["parts"].append([r, r.transform])
		if _hud != null:
			_hud.toast("THE BOULDER SPLITS · THE SHIPMENT IS MOVING", 2.2)
	else:
		_splinters(at, 2.6)
		_river_sound("raft_break", at)
		if _hud != null:
			_hud.toast("THE JAM BREAKS · THE CURRENT TAKES THE TIMBER", 2.2)

## A retry replays its gate: every block at or past `s` stands again as it was built (`_retry_gate`).
func _restore_obstacles_after(s: float) -> void:
	for o in _obstacles:
		if float(o["s"]) < s:
			continue
		o["hp"] = int(o["max_hp"])
		o["broken"] = false
		o["break_t"] = -1.0
		o["hits"] = 0
		(o["foam"] as Node3D).visible = true
		var node: Node3D = o["root"]
		var keep: Array = []
		for p in o["parts"]:
			var n: Node3D = p[0]
			if n.name.begins_with("Rubble"):
				n.queue_free()
				continue
			n.transform = p[1]
			n.visible = true
			keep.append(p)
		o["parts"] = keep
		for c in o["cracks"]:
			(c as Node3D).visible = false
		for ch in node.get_children():
			if ch.name.begins_with("Chip") or ch.name.begins_with("Scar"):
				ch.queue_free()

## The nearest standing block on the line (ellipsoid boulder, box jam), with its distance in `_ray_t`, or {}.
func _obstacle_on_ray(eye: Vector3, dir: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_t: float = 260.0
	for o in _obstacles:
		if bool(o["broken"]):
			continue
		var node: Node3D = o["root"]
		var xf: Transform3D = (node.global_transform if node.is_inside_tree() else node.transform) * Transform3D(Basis.from_scale(o["half"]), o["center"])
		var inv: Transform3D = xf.affine_inverse()
		var lo: Vector3 = inv * eye
		var ld: Vector3 = inv.basis * dir                   # not normalised: t stays in world metres
		var t: float = -1.0
		if str(o["kind"]) == "rock":
			var a: float = ld.dot(ld)
			var b: float = 2.0 * lo.dot(ld)
			var c: float = lo.dot(lo) - 1.0
			var disc: float = b * b - 4.0 * a * c
			if disc >= 0.0:
				var t0: float = (-b - sqrt(disc)) / (2.0 * a)
				t = t0 if t0 >= 0.0 else ((-b + sqrt(disc)) / (2.0 * a) if c < 0.0 else -1.0)
		else:
			t = _ray_box(lo, ld, AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2)))
		if t >= 0.0 and t < best_t:
			best_t = t
			best = o
	_ray_t = best_t if not best.is_empty() else INF
	return best

## Stone dust and chips off a struck boulder. World space; frees itself.
func _rock_dust(at: Vector3, size: float) -> void:
	var p := CPUParticles3D.new()
	p.name = "RockDust"
	p.one_shot = true
	p.emitting = false
	p.amount = int(14 * size)
	p.lifetime = 0.9
	p.explosiveness = 0.95
	p.direction = Vector3(0, 1, 0)
	p.spread = 60.0
	p.initial_velocity_min = 1.4 * size
	p.initial_velocity_max = 3.0 * size
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	var chip := BoxMesh.new()
	chip.size = Vector3(0.07, 0.05, 0.06)
	p.mesh = chip
	p.material_override = _mat(Color(0.78, 0.66, 0.50))
	_visuals.add_child(p)
	p.position = at
	p.emitting = true
	if is_inside_tree():
		get_tree().create_timer(1.8).timeout.connect(p.queue_free)

## J10: one attack on him or the Shipment happened this second (an arrow or a round loosed at him, a swipe).
func _note_attack() -> void:
	_attacks_now += 1

## Bears on or swimming at the crate and rafts hooked to it: attacks under way on the Shipment this second.
func _shipment_attackers() -> int:
	var n: int = _hooked_rafts()
	for b in _bears:
		if str(b["state"]) in ["swim", "board"]:
			n += 1
	return n

# --- bears ---------------------------------------------------------------------------------------------------------------------

func _ensure_bears_root() -> void:
	if _bears_root == null:
		_bears_root = Node3D.new()
		_bears_root.name = "Bears"
		_visuals.add_child(_bears_root)

## A bear for the river. He starts under the trees of `side`'s bank (the far one where the near bank is too narrow to hide him) by river
## `s`, never past the block the Shipment will fetch up against, and works his way out from there (_step_bank / _step_archer).
func _bear_from_wood(label: String, side: float, s: float, archer: bool, ready: Ep2Actor = null) -> Dictionary:
	_ensure_bears_root()
	var last: float = minf(_hold_s() - 3.0, _river_total - 12.0) if not archer else _river_total - 12.0
	if s > last:
		s = last - fmod(s, 11.0)
	if not _wood.can_hide(side, s):
		side = -1.0
	var eye: Vector3 = _player_pos + Vector3(0, eye_height, 0)
	var at: Vector3 = _wood.hide_spot(s, side, eye)
	if side > 0.0 and _wood.cover_at(eye, at) < 1:         # he can look straight down into the near trees here: the far bank hides him
		side = -1.0
		at = _wood.hide_spot(s, side, eye)
	for i in 4:
		if not _bears.any(func(o: Dictionary) -> bool: return str(o["state"]) != "dead" and is_instance_valid(o["actor"]) and _flat((o["actor"] as Node3D).position).distance_to(_flat(at)) < 2.2):
			break
		s -= 5.0
		at = _wood.hide_spot(s, side, eye)
	at.y = _bank_y(at)
	var a: Ep2Actor = ready
	if a != null:
		a.position = at
		a.process_mode = Node.PROCESS_MODE_INHERIT
		a.show()
	else:
		a = Ep2BearKit.make_bear(_bears_root, at, BEAR_HEIGHT)
	a.name = label
	var in_way: Vector3 = river_right(s) * -side
	a.facing = atan2(in_way.x, in_way.z)
	a.rotation.y = a.facing
	if archer and not a.has_meta("bow"):
		Ep2BearKit.add_bow(a)
	a.obstacles = _wood.trunks_near(at, 24.0)
	for r in _river_rocks:
		if (r[0] as Vector2).distance_to(_flat(at)) < 34.0:
			a.obstacles.append(r)
	var b: Dictionary = {"actor": a, "state": "archer" if archer else "bank", "go": "lurk", "hp": 1 if archer else 2, "side": side, "s": s, "swipe_t": 0.0,
		"ridge": false, "dead_t": 0.0, "draw": -1.0, "wait": _rng.randf_range(LURK_WAIT.x, LURK_WAIT.y), "rustle": 0.0,
		"from": at, "cover": _wood.cover_at(eye, at)}
	_bears.append(b)
	Ep2BearKit.pose(a, "walk")
	return b

## A river bear: down through the wood to a bank downstream of the crate, into the water and at it.
func _spawn_river_bear(i: int) -> void:
	_bear_from_wood("RiverBear%d_%d" % [_gate, i], -1.0 if i % 2 == 0 else 1.0, _crate_s + 22.0 + 7.0 * float(i), false)

## A ridge bear for the path down to the next ledge (the short scrape on foot): he scrambles up the ridge's back slope onto it.
func _spawn_ridge_bear(g: int) -> void:
	_ensure_bears_root()
	var near: Array = ridge_nearest((OVERLOOKS[g + 1] as Vector3) + Vector3(0, 0, -10.0))
	var post: Vector3 = near[0]
	var at: Vector3 = post
	for d in [16.0, 13.0, 10.0, 8.0, 6.5]:
		var p: Vector3 = post + (near[2] as Vector3) * d
		var y: float = ground_at(p)
		if not is_nan(y):
			at = Vector3(p.x, y, p.z)
			break
	var a: Ep2Actor = Ep2BearKit.make_bear(_bears_root, at, BEAR_HEIGHT)
	a.name = "RidgeBear%d" % g
	_bears.append({"actor": a, "state": "ridge", "go": "scramble", "hp": 2, "side": 0.0, "s": 0.0, "swipe_t": 0.0, "ridge": true, "dead_t": 0.0, "draw": -1.0, "post": post})
	Ep2BearKit.pose(a, "run")

## The ground on either bank, by how far it is from the river's centre line (the banks' own profile over the valley floor).
func _bank_y(p: Vector3) -> float:
	var c: Vector3 = river_point(river_s_of(_flat(p)))
	var d: float = _flat(p).distance_to(_flat(c))
	const PROFILE: Array = [[6.0, 0.2], [7.9, 0.4], [9.6, 0.5], [12.0, 0.62], [17.0, 0.42], [21.0, 0.12]]
	var y: float = 0.2 if d < 6.0 else 0.12
	for i in PROFILE.size() - 1:
		if d >= float(PROFILE[i][0]) and d < float(PROFILE[i + 1][0]):
			y = remap(d, float(PROFILE[i][0]), float(PROFILE[i + 1][0]), float(PROFILE[i][1]), float(PROFILE[i + 1][1]))
	return maxf(y, 0.25)

## Send him to `target` at `speed` on his own feet, round what is in the way. True once he is there (or can get no nearer).
func _go(b: Dictionary, a: Ep2Actor, target: Vector3, speed: float) -> bool:
	var g: Vector2 = _flat(target)
	if _flat(a.position).distance_to(g) <= 0.4:
		a.stop()
		b.erase("goal")
		return true
	if not b.has("goal") or (b["goal"] as Vector2).distance_to(g) > 0.7 or not is_equal_approx(float(b.get("pace", 0.0)), speed):
		b["goal"] = g
		b["pace"] = speed
		a.walk_to(target, speed)
	elif not a.is_walking():
		b.erase("goal")
		return true
	return false

func _off_river(s: float, side: float, off: float) -> Vector3:
	return river_point(s) + river_right(s) * side * off

## The trees and brush over him move while he is in them: how far off he is heard and seen before he is.
func _stir_wood(b: Dictionary, a: Ep2Actor, strength: float, delta: float) -> void:
	_wood.stir(a.get_instance_id(), a.position, strength)
	b["rustle"] = float(b["rustle"]) - delta
	if float(b["rustle"]) <= 0.0:
		b["rustle"] = 2.1
		_river_sound("brush_rustle", a.position)
		_wood.flush_birds(a.position, river_right(float(b["s"])) * float(b["side"]))

func _step_bears(delta: float) -> void:
	for b in _bears:
		var a: Ep2Actor = b["actor"]
		if not is_instance_valid(a):
			continue
		if not b.has("go"):
			b["go"] = {"bank": "charge", "archer": "stand", "ridge": "hold"}.get(str(b["state"]), "")
		if _beat in [Beat.DOCK, Beat.DONE]:
			_give_up(b, a)
		a.bodies.clear()
		if str(b["state"]) in ["bank", "archer", "swim", "leave"]:
			for o in _bears:
				if o != b and str(o["state"]) != "dead" and is_instance_valid(o["actor"]) and _flat((o["actor"] as Node3D).position).distance_to(_flat(a.position)) < 5.0:
					a.bodies.append([_flat((o["actor"] as Node3D).position), (o["actor"] as Ep2Actor).body_radius])
		a.step(delta)
		Ep2BearKit.tick_pose(a, delta)
		if float(b.get("flinch", 0.0)) > 0.0 and str(b["state"]) != "dead":
			b["flinch"] = float(b["flinch"]) - delta          # the wound holds him: no stride, no swipe, no draw while he takes it
			if float(b["flinch"]) <= 0.0:
				Ep2BearKit.pose(a, str(b.get("flinch_pose", "idle")))
				b.erase("flinch_pose")
			continue
		b["dip"] = maxf(0.0, float(b.get("dip", 0.0)) - delta * 1.6)
		match str(b["state"]):
			"archer":
				_step_archer(b, a, delta)
			"bank":
				_step_bank(b, a, delta)
			"swim":
				_step_swim(b, a, delta)
			"board":
				_step_board(b, a, delta)
			"leave":
				_step_leave(b, a, delta)
			"ridge":
				_step_ridge_bear(b, a, delta)
			"dead":
				b["dead_t"] = float(b["dead_t"]) + delta
				if b.has("wake"):
					var w: MeshInstance3D = b["wake"]
					w.transparency = move_toward(w.transparency, 1.0, delta * 0.5)
				if b.has("fall_v"):
					b["fall_v"] = float(b["fall_v"]) - 9.8 * delta      # shot out of the air: he drops in
					a.position.y += float(b["fall_v"]) * delta
					if a.position.y <= -0.6:
						b.erase("fall_v")
						_hit_water(a.position)
				elif bool(b.get("wet", false)) or a.position.y < 0.0:
					a.position.y -= delta * 0.4          # a river bear sinks out of the way
					a.position += river_dir(float(b["s"])) * 0.7 * delta
					if float(b["dead_t"]) > 4.0:
						a.visible = false
	for i in range(_bears.size() - 1, -1, -1):
		if str(_bears[i]["state"]) == "gone":
			(_bears[i]["actor"] as Node).queue_free()
			_bears.remove_at(i)

## Where a bear's feet are at `p`: on the river bed in midstream, on the grass past the bank.
func _bear_ground(p: Vector3) -> float:
	var s: float = river_s_of(_flat(p))
	var off: float = absf((p - river_point(s)).dot(river_right(s)))
	return lerpf(-0.95, BANK_Y, smoothstep(RIVER_HALF - 1.4, RIVER_HALF + 0.4, off))

func _hit_water(p: Vector3) -> void:
	var at := Vector3(p.x, WATER_Y, p.z)
	_plunge(at)
	_river_sound("body_splash", at)

var _foam_mat: StandardMaterial3D

## White water lying on the river: a soft disc `size` metres across, laid at `at`.
func _foam(at: Vector3, size: Vector2, alpha: float) -> MeshInstance3D:
	if _foam_mat == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.42, 0.72, 1.0])
		fade.colors = PackedColorArray([Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)])
		var tex := GradientTexture2D.new()
		tex.gradient = fade
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		_foam_mat = _mat(Color(0.90, 0.95, 0.95), 0.6)
		_foam_mat.albedo_texture = tex
		_foam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mi := MeshInstance3D.new()
	mi.name = "Foam"
	var q := PlaneMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = _foam_mat
	mi.transparency = 1.0 - alpha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visuals.add_child(mi)
	mi.position = Vector3(at.x, WATER_Y + 0.02, at.z)
	return mi

## A bear going in: a crown of water thrown up round him and a ring of foam that spreads and dies.
func _plunge(at: Vector3) -> void:
	_splash(at, 1.9)
	if not is_inside_tree():
		return
	var ring: MeshInstance3D = _foam(at, Vector2(2.4, 2.4), 0.95)
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(2.4, 1.0, 2.4), 1.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ring, "transparency", 1.0, 1.5)
	tw.chain().tween_callback(ring.queue_free)
	var crown := CPUParticles3D.new()
	crown.name = "Plunge"
	crown.one_shot = true
	crown.amount = 34
	crown.lifetime = 1.1
	crown.explosiveness = 0.94
	crown.direction = Vector3.UP
	crown.spread = 32.0
	crown.initial_velocity_min = 3.0
	crown.initial_velocity_max = 7.0
	crown.gravity = Vector3(0, -9.8, 0)
	crown.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	crown.emission_sphere_radius = 0.6
	crown.scale_amount_min = 0.5
	crown.scale_amount_max = 1.6
	var blob := SphereMesh.new()
	blob.radius = 0.10
	blob.height = 0.26
	blob.radial_segments = 6
	blob.rings = 3
	crown.mesh = blob
	var m := _mat(Color(0.93, 0.97, 0.98, 0.7), 0.3)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crown.material_override = m
	_visuals.add_child(crown)
	crown.position = at
	crown.emitting = true
	get_tree().create_timer(1.6).timeout.connect(crown.queue_free)

## The white water a swimming bear pushes along with him.
func _tick_wake(b: Dictionary, a: Ep2Actor) -> void:
	if not b.has("wake"):
		b["wake"] = _foam(a.position, Vector2(1.9, 2.9), 0.7)
		a.tree_exiting.connect((b["wake"] as Node).queue_free)
	var w: MeshInstance3D = b["wake"]
	var f := Vector3(sin(a.facing), 0.0, cos(a.facing))
	w.position = Vector3(a.position.x, WATER_Y + 0.02, a.position.z) + f * 0.35
	w.rotation.y = a.facing
	var beat: float = 1.0 + 0.08 * sin(_anim_t * 5.5 + a.position.x)
	w.scale = Vector3(beat, 1.0, beat)

## On land: through the wood with the trees shaking over him, a held breath in the brush at its edge, then out of it with a roar - along
## the bank first if the Shipment is far off - and off the bank into the water.
func _step_bank(b: Dictionary, a: Ep2Actor, delta: float) -> void:
	var s: float = float(b["s"])
	var side: float = float(b["side"])
	if str(b["go"]) != "leap":
		a.position.y = _bank_y(a.position)
	match str(b["go"]):
		"lurk":
			_stir_wood(b, a, 0.75, delta)
			Ep2BearKit.pose(a, "walk")
			if _go(b, a, _off_river(s, side, WOOD_EDGE), LURK_SPEED):
				b["go"] = "wait"
				a.face_point(_crate.position if _crate != null else river_point(s))
				Ep2BearKit.pose(a, "idle")
		"wait":
			_wood.stir(a.get_instance_id(), a.position + river_right(s) * -side * 1.6, 1.0)
			b["wait"] = float(b["wait"]) - delta
			if float(b["wait"]) <= 0.0:
				b["go"] = "charge"
				_sfx("ep2_bear_attack_%d" % _rng.randi_range(1, 3))
				Ep2BearKit.pose(a, "run")
		"charge":
			_wood.stir(a.get_instance_id(), a.position, 1.0)
			if crate_ashore() and side < 0.0:                # it is on his own bank: straight at it
				b["state"] = "swim"
				b["go"] = ""
				b["dry"] = true
				return
			if _go(b, a, _off_river(s, side, RIVER_HALF + 1.5), CHARGE_SPEED):
				var ahead: float = _crate_s - s
				if absf(ahead) > FLANK_AT and s + signf(ahead) * 6.0 < _hold_s():
					b["go"] = "flank"
					b["s"] = s + signf(ahead) * minf(absf(ahead) - 8.0, FLANK_MAX)
				else:
					b["go"] = "leap"
			elif not b.has("out") and _flat(a.position).distance_to(_flat(river_point(s))) < 11.2:
				b["out"] = true
				_wood.burst(a.position)
		"flank":
			# along the water's edge in short legs, so he follows the river's bend
			var here: float = river_s_of(_flat(a.position))
			var to_s: float = move_toward(here, s, 4.0)
			if _go(b, a, _off_river(to_s, side, RIVER_HALF + 1.3), CHARGE_SPEED) and absf(here - s) < 2.5:
				b["go"] = "leap"
		"leap":
			if not b.has("leap_t"):
				b["leap_t"] = 0.0
				a.stop()
				b["leap_from"] = a.position
				var ls: float = river_s_of(_flat(a.position))
				b["s"] = ls
				var land: Vector3 = _off_river(ls + clampf(_crate_s - ls, -1.8, 1.8), side, RIVER_HALF - LEAP_IN)
				b["leap_to"] = Vector3(land.x, -1.5, land.z)
				a.face_yaw(atan2(land.x - a.position.x, land.z - a.position.z))
				Ep2BearKit.pose(a, "dive")
			b["leap_t"] = float(b["leap_t"]) + delta
			var k: float = clampf(float(b["leap_t"]) / LEAP_S, 0.0, 1.0)
			var was_y: float = a.position.y
			a.position = (b["leap_from"] as Vector3).lerp(b["leap_to"], k) + Vector3(0, 5.2 * k * (1.0 - k), 0)
			b["leap_v"] = (a.position.y - was_y) / maxf(delta, 0.0001)
			if k >= 1.0:
				_hit_water(a.position)
				b["state"] = "swim"
				b["go"] = ""
				Ep2BearKit.set_swimming(a, true, SWIM_SPEED)
				Ep2BearKit.pose(a, "swim")

## Where the bears take hold of the crate: two to a side.
const HOLDS: Array = [Vector2(1.0, -0.55), Vector2(1.0, 0.55), Vector2(-1.0, -0.55), Vector2(-1.0, 0.55)]

func _hold_at(b: Dictionary) -> Vector3:
	if not b.has("hold"):
		var best: int = -1
		for i in HOLDS.size():
			var spot: Vector2 = HOLDS[i]
			if _bears.any(func(o: Dictionary) -> bool: return str(o["state"]) in ["swim", "board"] and int(o.get("hold", -1)) == i):
				continue
			if best < 0 or (spot.x == float(b["side"]) and (HOLDS[best] as Vector2).x != float(b["side"])):
				best = i
		b["hold"] = best if best >= 0 else _rng.randi_range(0, HOLDS.size() - 1)
	var h: Vector2 = HOLDS[int(b["hold"])]
	return _crate.position + river_right(_crate_s) * h.x * 1.2 + river_dir(_crate_s) * h.y

## A bear's paws land on the Shipment at one of the HOLDS: it is marked there, and its flag is a little worse for it.
func note_grab(hold: Vector2) -> void:
	if _wear == null:
		return
	var from_middle: Vector3 = river_right(_crate_s) * hold.x + river_dir(_crate_s) * hold.y
	_wear.grab(Basis(Vector3.UP, _crate.rotation.y).inverse() * from_middle)

func shipment_wear() -> Ep2ShipmentWear: return _wear

## Swimming in the river, on his own feet on the bank: which of the two he is, changed as he crosses the water's edge.
func _wade(b: Dictionary, a: Ep2Actor) -> bool:
	var dry: bool = _bear_ground(a.position) > -0.2
	if dry != bool(b.get("dry", false)):
		b["dry"] = dry
		b.erase("goal")
		Ep2BearKit.set_swimming(a, not dry, SWIM_SPEED)
	if b.has("wake"):
		(b["wake"] as MeshInstance3D).visible = not dry
	if not dry:
		_tick_wake(b, a)
	return dry

## To the Shipment wherever it is: through the water, or up the bank after it.
func _step_swim(b: Dictionary, a: Ep2Actor, delta: float) -> void:
	var dry: bool = _wade(b, a)
	a.position.y = move_toward(a.position.y, _bank_y(a.position) if dry else SWIM_Y - 0.45 * float(b["dip"]), delta * 2.4)
	b["s"] = river_s_of(_flat(a.position))
	if _crate == null:
		return
	var hold: Vector3 = _hold_at(b)
	if _flat(a.position).distance_to(_flat(hold)) <= 0.9 or _flat(a.position).distance_to(_flat(_crate.position)) <= 1.6:
		b["state"] = "board"
		note_grab(HOLDS[int(b["hold"])])
		a.stop()
		b.erase("goal")
		return
	Ep2BearKit.pose(a, "run" if dry else "swim")
	_go(b, a, hold, CHARGE_SPEED if dry else SWIM_SPEED)

## With hold of the Shipment: hauling at it in the water, then walking it over the bank to the trees.
func _step_board(b: Dictionary, a: Ep2Actor, delta: float) -> void:
	if _crate == null:
		return
	var dry: bool = _wade(b, a)
	var hold: Vector3 = _hold_at(b)
	var goal := Vector3(hold.x, _bank_y(hold) if dry else BOARD_Y - 0.4 * float(b["dip"]), hold.z)
	a.position = a.position.move_toward(goal, delta * (1.2 + 2.5 * a.position.distance_to(goal)))
	b["s"] = river_s_of(_flat(a.position))
	var way: Vector3 = -river_right(_crate_s) if dry else _crate.position - a.position
	a.face_yaw(atan2(way.x, way.z))
	Ep2BearKit.pose(a, "walk" if dry else "haul")
	if dry and _wood != null:
		_wood.stir(a.get_instance_id(), a.position, 0.8)

## The Shipment is at Rich and Utah's dock: a river bear lets go of it and makes for the wood. One in the air comes down first.
func _give_up(b: Dictionary, a: Ep2Actor) -> void:
	if not str(b["state"]) in ["bank", "archer", "swim", "board"] or b.has("leap_t") and str(b["state"]) == "bank":
		return
	if str(b["state"]) in ["bank", "archer"]:
		b["dry"] = true
	b["bow"] = str(b["state"]) == "archer"
	b["state"] = "leave"
	b["go"] = ""
	b["draw"] = -1.0
	for k in ["hold", "goal", "after"]:
		b.erase(k)
	a.stop()

## Out of the river and off the bank into the trees. He is gone from the world only once they stand between him and every eye.
func _step_leave(b: Dictionary, a: Ep2Actor, delta: float) -> void:
	var dry: bool = _wade(b, a)
	a.position.y = move_toward(a.position.y, _bank_y(a.position) if dry else SWIM_Y - 0.45 * float(b["dip"]), delta * 2.4)
	b["s"] = river_s_of(_flat(a.position))
	if dry:
		_wood.stir(a.get_instance_id(), a.position, 0.9)
	if not b.has("away"):
		_pick_way_out(b, a, dry)
	if not _go(b, a, b["away"], CHARGE_SPEED if dry else SWIM_SPEED):
		Ep2BearKit.pose(a, "run" if dry else "swim")
	elif _flat(a.position).distance_to(_flat(b["away"])) > 1.5:
		b.erase("away")                                      # something stood in his way: another way in
	else:
		Ep2BearKit.pose(a, "idle")
		if _out_of_sight(a.position):
			b["state"] = "gone"

## Where he goes: the wood behind him if he is still on the ridge's bank and it hides him, else the far wood.
func _pick_way_out(b: Dictionary, a: Ep2Actor, dry: bool) -> void:
	var tries: int = int(b.get("tries", 0))
	b["tries"] = tries + 1
	var s: float = clampf(float(b["s"]) - 6.0 * float(tries % 5), 8.0, _river_total - 12.0)
	var eye: Vector3 = _player_pos + Vector3(0, eye_height, 0)
	var side: float = -1.0
	if dry and (a.position - river_point(float(b["s"]))).dot(river_right(float(b["s"]))) > 0.0 and _wood.can_hide(1.0, s) \
			and _wood.cover_at(eye, _wood.hide_spot(s, 1.0, eye)) >= 1:
		side = 1.0
	b["away"] = _wood.hide_spot(s, side, eye)
	a.obstacles = _wood.trunks_near(b["away"], 24.0)
	for r in _river_rocks:
		if (r[0] as Vector2).distance_to(_flat(b["away"])) < 34.0:
			a.obstacles.append(r)

func _out_of_sight(p: Vector3) -> bool:
	if _wood.cover_at(_player_pos + Vector3(0, eye_height, 0), p) < 1:
		return false
	var cam: Camera3D = get_camera()
	return cam == null or not cam.is_inside_tree() or _wood.cover_at(_visuals.to_local(cam.global_position), p) >= 1

## The ledge bear: up the back slope onto the path, stamping across his way down, then at him.
func _step_ridge_bear(b: Dictionary, a: Ep2Actor, delta: float) -> void:
	var g: float = ground_at(a.position)
	var to_player: float = _flat(a.position).distance_to(_flat(_player_pos))
	if str(b["go"]) == "scramble":
		if not is_nan(g):
			a.position.y = g
		if _go(b, a, b["post"], RIDGE_BEAR_SPEED):
			b["go"] = "hold"
			_sfx("ep2_bear_roar")
		return
	if to_player > RIDGE_BEAR_AGGRO:
		a.face_point(_player_pos)
		b["swipe_t"] = float(b["swipe_t"]) - delta         # he stamps, looks, stamps again
		if float(b["swipe_t"]) <= 0.0:
			var stamp: bool = Ep2BearKit.pose_name(a) != "stomp"
			Ep2BearKit.pose(a, "stomp" if stamp else "idle")
			b["swipe_t"] = Ep2BearKit.clip_len(a, Ep2BearKit.STOMP) if stamp else 1.3
	elif to_player > 2.2 and float(b.get("swing", -1.0)) < 0.0:
		var step: Vector3 = (_flat3(_player_pos) - _flat3(a.position)).normalized() * RIDGE_BEAR_SPEED * delta
		var moved: Vector3 = _collide(a.position + step)
		moved.y = (ridge_nearest(moved)[0] as Vector3).y
		a.position = moved
		a.face_yaw(atan2(step.x, step.z))
		Ep2BearKit.pose(a, "run")
		b["swipe_t"] = 0.0
	else:
		_swing(b, a, delta)

## One claw swing, over and over: the paw lands SWIPE_IMPACT into the clip, and only if he is still in reach of it.
func _swing(b: Dictionary, a: Ep2Actor, delta: float) -> void:
	var t: float = float(b.get("swing", -1.0))
	a.face_point(_player_pos)
	if t < 0.0:
		b["swipe_t"] = float(b["swipe_t"]) - delta
		if float(b["swipe_t"]) > 0.0:
			return
		b["swing"] = 0.0
		Ep2BearKit.pose(a, "idle")
		Ep2BearKit.pose(a, "swipe")
		return
	b["swing"] = t + delta
	if t < Ep2BearKit.SWIPE_IMPACT and t + delta >= Ep2BearKit.SWIPE_IMPACT:
		_note_attack()
		if _flat(a.position).distance_to(_flat(_player_pos)) <= 2.8:
			_hurt_player(a.position + Vector3(0, 1.2, 0), "claw")
	if t + delta >= Ep2BearKit.clip_len(a, Ep2BearKit.SWIPE):
		b["swing"] = -1.0
		b["swipe_t"] = 0.35
		Ep2BearKit.pose(a, "idle")

## A bow bear: out of the wood to a post in front of the brush, side-on to him, a draw in plain view (the warning), a loose at where he
## stands; then he runs down the bank with the Shipment and does it again. Step aside and it misses.
func _step_archer(b: Dictionary, a: Ep2Actor, delta: float) -> void:
	var s: float = float(b["s"])
	var side: float = float(b["side"])
	a.position.y = _bank_y(a.position)
	b["swipe_t"] = float(b["swipe_t"]) - delta
	match str(b["go"]):
		"lurk":
			_stir_wood(b, a, 0.75, delta)
			Ep2BearKit.pose(a, "walk")
			if _go(b, a, _off_river(s, side, WOOD_EDGE), LURK_SPEED):
				b["go"] = "shift"
		"shift":
			if _flat(a.position).distance_to(_flat(river_point(river_s_of(_flat(a.position))))) > 9.4:
				_wood.stir(a.get_instance_id(), a.position, 0.9)
			Ep2BearKit.pose(a, "run")
			var here: float = river_s_of(_flat(a.position))
			var to_s: float = move_toward(here, s, 4.0)
			if _go(b, a, _off_river(to_s, side, ARCHER_POST), CHARGE_SPEED * 0.8) and absf(here - s) < 2.5:
				b["go"] = "stand"
				Ep2BearKit.pose(a, "idle")
		"stand":
			var to: Vector3 = _player_pos + Vector3(0, eye_height, 0) - (a.position + Vector3(0, 1.4, 0))
			var square: float = atan2(to.x, to.z) - PI * 0.5            # the bow comes up off his left side
			a.face_yaw(square)
			a.set_meta("aim_pitch", atan2(to.y, Vector2(to.x, to.z).length()))
			if float(b.get("after", 0.0)) > 0.0:
				b["after"] = float(b["after"]) - delta                      # the follow-through, then away
				if float(b["after"]) <= 0.0:
					_shift_archer(b)
				return
			if _beat != Beat.RUN or debug_no_ranged:
				return
			if float(b["draw"]) >= 0.0:
				b["draw"] = float(b["draw"]) + delta
				if float(b["draw"]) >= ARCHER_DRAW:
					b["draw"] = -1.0
					b["swipe_t"] = ARCHER_RELOAD
					b["after"] = Ep2BearKit.SHOT_END
					_loose_arrow(a)
					Ep2BearKit.pose(a, "shot")
				return
			if float(b["swipe_t"]) <= 0.0 and absf(angle_difference(a.facing, square)) < 0.25 and _shooters_drawing() < shooters_at_once(_gate):
				b["draw"] = 0.0
				Ep2BearKit.pose(a, "aim")
				_river_sound_at("res://src/assets/sounds/ep2_bow_creak.mp3", a.position)

## His next post: a run along the bank, towards where the Shipment is going.
func _shift_archer(b: Dictionary) -> void:
	var s: float = float(b["s"])
	var want: float = _crate_s + 14.0 - s
	var dir: float = signf(want) if absf(want) > 9.0 else (-1.0 if _rng.randf() < 0.5 else 1.0)
	b["s"] = clampf(s + dir * _rng.randf_range(ARCHER_SHIFT.x, ARCHER_SHIFT.y), 8.0, _river_total - 12.0)
	b["go"] = "shift"
	b["draw"] = -1.0

## A round that cracks past a bow bear moves him: he drops the draw and runs for another post.
func _spook_archers(eye: Vector3, dir: Vector3) -> void:
	for b in _bears:
		if str(b["state"]) != "archer" or str(b["go"]) != "stand" or not is_instance_valid(b["actor"]):
			continue
		var to: Vector3 = (b["actor"] as Node3D).position + Vector3(0, 1.2, 0) - eye
		if to.dot(dir) > 0.0 and to.cross(dir).length() < 2.6:
			b["after"] = 0.0
			b["swipe_t"] = maxf(float(b["swipe_t"]), 1.2)
			_shift_archer(b)

func _shooters_drawing() -> int:
	var n: int = 0
	for b in _bears:
		if str(b["state"]) == "archer" and float(b["draw"]) >= 0.0:
			n += 1
	for m in _raiders:
		if str(m["state"]) == "tell":
			n += 1
	for w in _gunmen():
		if str(w["state"]) == "tell":
			n += 1
	return n

const ARROW_STUCK_S := 9.0                   # a miss stands where it hit this long

func _loose_arrow(a: Ep2Actor) -> void:
	var from: Vector3 = Ep2BearKit.arrow_origin(a)
	var true_shot: bool = _rng.randf() < ARROW_HIT_CHANCE
	var to: Vector3 = _player_pos + Vector3(0, eye_height - 0.4, 0)
	if not true_shot:
		# a miss goes past his shoulder and into the path behind him, where he can see how close it was
		var past: Vector3 = _flat3(to - from).normalized()
		var wide := Vector3(past.z, 0, -past.x) * (0.8 + 0.7 * _rng.randf()) * (-1.0 if _rng.randf() < 0.5 else 1.0)
		to = _player_pos + wide + past * 1.2
		var g: float = ground_at(to)
		to.y = (g if not is_nan(g) else _player_pos.y) + 0.12
	var node: Node3D = Ep2BowView.arrow()
	node.name = "BearArrow"
	_visuals.add_child(node)
	node.position = from
	_arrows.append({"node": node, "from": from, "to": to, "at": _player_pos, "t": 0.0, "flight": from.distance_to(to) / ARROW_SPEED, "true": true_shot})
	_note_attack()
	_sfx("ep2_bow_loose")

func _step_arrows(delta: float) -> void:
	for i in range(_arrows.size() - 1, -1, -1):
		var ar: Dictionary = _arrows[i]
		ar["t"] = float(ar["t"]) + delta
		var k: float = clampf(float(ar["t"]) / maxf(float(ar["flight"]), 0.05), 0.0, 1.0)
		var node: Node3D = ar["node"]
		var at: Vector3 = (ar["from"] as Vector3).lerp(ar["to"], k) + Vector3(0, 5.0 * k * (1.0 - k), 0)
		if at.distance_squared_to(node.position) > 0.0001:
			node.look_at_from_position(node.position, at, Vector3.UP, true)      # the arrow model points down +Z
		node.position = at
		if k >= 1.0:
			_arrows.remove_at(i)
			if bool(ar["true"]) and _flat(_player_pos).distance_to(_flat(ar["at"])) <= ARROW_HIT_RADIUS:
				_hurt_player(ar["from"], "arrow")
				node.queue_free()
			elif bool(ar["true"]) or not is_inside_tree():
				node.queue_free()
			else:
				IMPACTS.hit(attempt_fx_root(), at, Vector3.UP, "dirt", 0.6)
				get_tree().create_timer(ARROW_STUCK_S).timeout.connect(node.queue_free)

func _step_rafts(delta: float) -> void:
	for r in _rafts:
		var node: Node3D = r["node"]
		if not is_instance_valid(node):
			continue
		var alive: bool = _raft_has_men(r) and not bool(r["broken"])
		var goal: float = _crate_s - 3.2 - RAFT_RANK * float(r["back"])
		if not alive:
			r["hooked"] = false
			r["s"] = float(r["s"]) + 1.4 * delta             # an empty raft just goes on with the current
		elif float(r["s"]) < goal:
			r["s"] = minf(float(r["s"]) + RAFT_SPEED * delta, goal)
			r["hooked"] = false
		else:
			r["s"] = goal
			if not bool(r["hooked"]) and _crate != null and int(r["back"]) == 0:
				r["hooked"] = true
				if _hud != null:
					_hud.toast("HAMMER'S RAFT IS ON THE SHIPMENT", 2.2)
		var s: float = float(r["s"])
		r["jolt"] = maxf(0.0, float(r["jolt"]) - delta * 4.0)
		if bool(r["broken"]):
			_drift_wreck(r, delta)
		var sit: float = 0.40 + 0.04 * sin(_anim_t * 1.6 + s) - float(r["draft"]) - 0.05 * float(r["jolt"])
		node.position = river_point(s) + river_right(s) * float(r["lateral"]) + Vector3(0, sit, 0)
		var d: Vector3 = river_dir(s)
		node.rotation = Vector3(0.05 * float(r["jolt"]) * sin(_anim_t * 31.0), atan2(d.x, d.z), float(r["list"]) + 0.06 * float(r["jolt"]))
	for m in _raiders:
		_step_raider(m, delta)

## Hammer's man on a raft: he brings his gun up at Lil Blunt on the ridge with a glint at the muzzle, then fires at where he stood.
## He only hits if Lil Blunt stayed put, so moving is always an answer.
func _step_raider(m: Dictionary, delta: float) -> void:
	var folk: Ep2TownFolk = m["folk"]
	if not is_instance_valid(folk):
		return
	if m.has("fall"):
		_step_overboard(m, folk, delta)
		return
	if str(m["state"]) == "dead":
		return
	folk.step(delta)
	var rifle: bool = str(m["gun"]) == "rifle"
	var at: Vector3 = folk.global_position if folk.is_inside_tree() else folk.position
	var sniper: bool = str(m["gun"]) == "sniper"
	var reach: float = SNIPER_RANGE if sniper else MAN_RANGE
	var gun_up: bool = str(m["state"]) == "tell" or (_beat == Beat.RUN and not debug_no_ranged and at.distance_to(_player_pos) <= reach)
	var bearing: float = atan2(_player_pos.x - at.x, _player_pos.z - at.z) - ((m["raft"] as Dictionary)["node"] as Node3D).rotation.y
	folk.face_yaw(bearing + (Ep2HammerLoadout.aim_yaw_offset() if rifle and gun_up else 0.0))
	if _beat != Beat.RUN or debug_no_ranged:
		return
	match str(m["state"]):
		"ride":
			m["cool"] = float(m["cool"]) - delta
			_between_shots(m, gun_up)
			if float(m["cool"]) <= 0.0 and at.distance_to(_player_pos) <= reach and (_shooters_drawing() < shooters_at_once(_gate) or _raft_men_drawing() < RAFT_SHOOTERS[maxi(_gate, 0)]):
				m["state"] = "tell"
				m["tell"] = 0.0
				m["aim"] = _player_pos
				_raider_aim(m, true)
				(m["glint"] as Node3D).scale = Vector3.ONE * glint_size(at.distance_to(_player_pos), 1.0)
				(m["glint"] as Node3D).visible = true
		"tell":
			m["tell"] = float(m["tell"]) + delta
			_raider_aim(m, true)
			(m["glint"] as Node3D).scale = Vector3.ONE * glint_size(at.distance_to(_player_pos), 1.0)
			if float(m["tell"]) >= (SNIPER_TELL if sniper else (MAN_TELL if rifle else PISTOL_TELL)):
				m["state"] = "ride"
				m["cool"] = SNIPER_RELOAD if sniper else (MAN_RELOAD if rifle else PISTOL_RELOAD)
				m["muzzle"] = _raider_muzzle(m)
				m["shots"] = int(m.get("shots", 0)) + 1
				m["shot_d"] = at.distance_to(_player_pos)
				m["shot_pitch"] = float(m.get("pitch", 0.0))
				folk.kick()
				(m["glint"] as Node3D).visible = false
				_note_attack()
				var health_was: float = _health - _heart_worn
				if _flat(_player_pos).distance_to(_flat(m["aim"])) <= 1.1 and _rng.randf() < (SNIPER_HIT_CHANCE if sniper else (MAN_HIT_CHANCE if rifle else PISTOL_HIT_CHANCE)):
					_hurt_player(m["muzzle"], "bullet")
				_watcher_shot_fx(m, is_equal_approx(_health - _heart_worn, health_was))
				m["lower"] = 0.35                           # the gun stays up a beat after the shot
	if m.has("lower"):
		m["lower"] = float(m["lower"]) - delta
		if float(m["lower"]) <= 0.0:
			m.erase("lower")
			if str(m["state"]) != "tell" and not gun_up:
				_raider_aim(m, false)

## What a raft man does while he is not aiming a shot: a long gun follows Lil Blunt, a gunman gets down behind his knee and comes up on
## his feet or his knee by turns. A sniper too close under the ridge to raise his barrel from his belly gets up on one knee.
func _between_shots(m: Dictionary, gun_up: bool) -> void:
	if not bool(m.get("rigged", false)):
		if gun_up != (str((m["folk"] as Ep2TownFolk).pose_name) == "draw") or gun_up:
			_raider_aim(m, gun_up)
		return
	if str(m["gun"]) == "sniper":
		_raider_aim(m, true)
		if str(m["role"]) == "prone":
			var steep: bool = float(m["pitch"]) > deg_to_rad(PRONE_PITCH_MAX if str(m["stance"]) == "Prone" else PRONE_PITCH_MAX - 5.0)
			m["stance"] = "Kneel" if steep else "Prone"
		return
	if m.has("lower"):
		return
	m["stance"] = "Kneel" if int(m.get("shots", 0)) % 2 == 1 else "Stand"
	(m["folk"] as Ep2TownFolk).pose_name = "idle"
	(m["folk"] as Ep2TownFolk).hold_clip(STANCE.PISTOL_DUCK)

const PRONE_PITCH_MAX := 42.0               # degrees: past this his chest cannot come off the logs far enough
const CHEST: Dictionary = {"Stand": 1.35, "Kneel": 0.95, "Prone": 0.32}

func _raft_men_drawing() -> int:
	return _raiders.filter(func(m: Dictionary) -> bool: return str(m["state"]) == "tell").size()

## His gun up along the real line to Lil Blunt's chest, or down.
func _raider_aim(m: Dictionary, up: bool) -> void:
	var folk: Ep2TownFolk = m["folk"]
	var chest: Vector3 = folk.global_position + Vector3(0.0, float(CHEST[m.get("stance", "Stand")]), 0.0) if folk.is_inside_tree() else folk.position
	var to: Vector3 = _player_pos + Vector3(0.0, eye_height - 0.35, 0.0) - chest
	m["pitch"] = atan2(to.y, Vector2(to.x, to.z).length()) if up else 0.0
	if bool(m.get("rigged", false)):
		folk.pose_name = "draw" if up else "idle"
		if str(m["gun"]) == "sniper":
			folk.hold_clip(STANCE.clip_for(str(m["stance"]), float(m["pitch"])))
		elif not up:
			folk.hold_clip(STANCE.PISTOL_DUCK)
		else:
			folk.hold_clip(STANCE.pistol_aim(str(m["stance"]), float(m["pitch"])))
		return
	folk.set_pose("draw" if up else "idle")
	if up:
		Ep2HammerLoadout.aim_up(folk, float(m["pitch"]))
		_glint_to_muzzle(m)

## The aiming glint sits on the real end of the barrel in his hands.
func _glint_to_muzzle(m: Dictionary) -> void:
	if m.get("held", null) != null:
		return                                            # it rides on the gun itself
	var glint: Node3D = m["glint"]
	var tip: Vector3 = Ep2HammerLoadout.held_muzzle(m["folk"])
	if tip != Vector3.INF and glint.is_inside_tree():
		glint.global_position = tip

func _raider_muzzle(m: Dictionary) -> Vector3:
	var held: Node3D = m.get("held", null)
	if is_instance_valid(held) and held.is_inside_tree():
		return held.to_global(Vector3(0.0, STANCE.UNDER_BORE if held.has_meta("muzzle") else 0.0, float(held.get_meta("muzzle", PISTOL_MUZZLE_Z))))
	var tip: Vector3 = Ep2HammerLoadout.held_muzzle(m["folk"])
	return tip if tip != Vector3.INF else (m["glint"] as Node3D).global_position

func _flat3(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

## A bear's body for a bullet: one capsule along him (he is upright on the bank, chest-deep swimming).
const FLINCH_S := 0.5
## G10 shot truth: every sandstone of the river valley and the ridge (Ep2ShotLine), filled as the rocks are placed.
var shot_line := Ep2ShotLine.new()                         # a wounded bear's hit flinch (G8)

func _bear_capsule(a: Ep2Actor) -> Array:
	var k: float = a.height_m / 2.2
	if Ep2BearKit.pose_name(a) in ["swim", "dive"] and a.skeleton != null:
		# stretched out along the water: from his hips to his head
		var f := Vector3(sin(a.facing), 0.0, cos(a.facing))
		var ends: Array = []
		for bone in ["Hips", "Head"]:
			ends.append((a.skeleton.global_transform * a.skeleton.get_bone_global_pose(a.skeleton.find_bone(bone))).origin if a.is_inside_tree() \
				else a.position + Vector3(0, 1.2 * k, 0) + f * (0.6 if bone == "Head" else 0.0))
		return [ends[0], ends[1], 0.55 * k]
	return [a.position + Vector3(0, 0.45 * k, 0), a.position + Vector3(0, 1.85 * k, 0), 0.62 * k]

func _bear_on_ray(eye: Vector3, dir: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_t: float = 260.0
	for b in _bears:
		if str(b["state"]) == "dead":
			continue
		var a: Ep2Actor = b["actor"]
		if not is_instance_valid(a) or not a.visible:
			continue
		var cap: Array = _bear_capsule(a)
		var t: float = WoodsQuadChamber._ray_capsule(eye, dir, cap[0], cap[1], float(cap[2]))
		if t >= 0.0 and t < best_t:
			best_t = t
			best = b
	_ray_t = best_t if not best.is_empty() else INF
	return best

func _raider_on_ray(eye: Vector3, dir: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_t: float = 260.0
	for m in _raiders:
		if str(m["state"]) == "dead" or not is_instance_valid(m["folk"]):
			continue
		var body: Array = stance_capsule(m["folk"], str(m.get("stance", "Stand")))
		var t: float = WoodsQuadChamber._ray_capsule(eye, dir, body[0], body[1], float(body[2]))
		if t >= 0.0 and t < best_t:
			best_t = t
			best = m
	_ray_t = best_t if not best.is_empty() else INF
	return best

## A man's body for a bullet in the stance he is in: [one end, other end, radius] in the world.
static func stance_capsule(folk: Node3D, stance: String) -> Array:
	var b: Array = STANCE.BODY[stance]
	var along: Vector3 = folk.global_basis.z.normalized()
	return [folk.global_position + along * float(b[0]) + Vector3(0, float(b[2]), 0), folk.global_position + along * float(b[1]) + Vector3(0, float(b[3]), 0), float(b[4])]

## The raft a bullet meets first (its lashed logs as one box in the raft's frame), or {}. Sets _ray_t; a broken raft is driftwood.
func _raft_on_ray(eye: Vector3, dir: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_t: float = 260.0
	for r in _rafts:
		var node: Node3D = r["node"]
		if bool(r["broken"]) or not is_instance_valid(node):
			continue
		var inv: Transform3D = (node.global_transform if node.is_inside_tree() else node.transform).affine_inverse()
		var t: float = _ray_box(inv * eye, (inv.basis * dir).normalized(), RAFT_BOX)
		if t >= 0.0 and t < best_t:
			best_t = t
			best = r
	_ray_t = best_t if not best.is_empty() else INF
	return best

## Slab test: the distance along a unit ray to where it enters `box`, or -1.
static func _ray_box(o: Vector3, d: Vector3, box: AABB) -> float:
	var t0: float = 0.0
	var t1: float = INF
	for ax in 3:
		var lo: float = box.position[ax]
		var hi: float = box.end[ax]
		if absf(d[ax]) < 1e-8:
			if o[ax] < lo or o[ax] > hi:
				return -1.0
			continue
		var a: float = (lo - o[ax]) / d[ax]
		var b: float = (hi - o[ax]) / d[ax]
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
		if t0 > t1:
			return -1.0
	return t0

func aim_on_target(eye: Vector3, dir: Vector3) -> bool:
	return not _bear_on_ray(eye, dir).is_empty() or not _raider_on_ray(eye, dir).is_empty() or not _raft_on_ray(eye, dir).is_empty() \
		or not _obstacle_on_ray(eye, dir).is_empty() or not _watcher_on_ray(eye, dir).is_empty()

## From the hip: the look line itself when something hostile is on it, else the line to the nearest man or bear within HIP_ASSIST_DEG
## of it, else ZERO (nothing there: the gun's own spread applies).
func _hip_line(eye: Vector3, look: Vector3) -> Vector3:
	if aim_on_target(eye, look):
		return look
	var best := Vector3.ZERO
	var closest: float = cos(deg_to_rad(HIP_ASSIST_DEG))
	var marks: Array = []
	for w in _gunmen():
		if str(w["state"]) != "dead" and is_instance_valid(w["folk"]):
			marks.append((w["folk"] as Node3D).global_position + Vector3(0, float(w["height"]) * 0.62, 0))
	for m in _raiders:
		if str(m["state"]) != "dead" and is_instance_valid(m["folk"]):
			marks.append((m["folk"] as Node3D).global_position + Vector3(0, 1.1, 0))
	for b in _bears:
		if str(b["state"]) != "dead" and is_instance_valid(b["actor"]):
			var cap: Array = _bear_capsule(b["actor"])
			marks.append(((cap[0] as Vector3) + (cap[1] as Vector3)) * 0.5)
	for mark in marks:
		var to: Vector3 = ((mark as Vector3) - eye).normalized()
		if to.dot(look) > closest and eye.distance_to(mark) < 260.0:
			closest = to.dot(look)
			best = to
	return best

## The line one round takes right now: the reticle's direction with the held gun's aim error (spread) applied.
func shot_dir() -> Vector3:
	var dir: Vector3 = _look_dir()
	if _vm != null and _vm.gun != null:
		var sigma: float = _vm.gun.spread_deg(_moving, false)
		var true_line: Vector3 = _hip_line(_player_pos + Vector3(0, eye_height, 0), dir)
		if true_line != Vector3.ZERO:
			return true_line
		if sigma > 0.0:
			var yaw: float = _look_yaw + deg_to_rad(_rng.randfn(0.0, sigma))
			var pitch: float = _look_pitch + deg_to_rad(_rng.randfn(0.0, sigma))
			dir = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	return dir

func _on_player_shot() -> void:
	var eye: Vector3 = _player_pos + Vector3(0, eye_height, 0)
	var dir: Vector3 = shot_dir()
	# J10: a standing boulder or the jam takes the round when it is the first thing on the line (it covers what is behind it)
	var block: Dictionary = _obstacle_on_ray(eye, dir)
	if not block.is_empty():
		var block_t: float = _ray_t
		var first: float = shot_line.first_solid(eye, dir, 260.0)
		_raider_on_ray(eye, dir)
		first = minf(first, _ray_t)
		_raft_on_ray(eye, dir)
		first = minf(first, _ray_t)
		_bear_on_ray(eye, dir)
		first = minf(first, _ray_t)
		_watcher_on_ray(eye, dir)
		first = minf(first, _ray_t)
		if block_t <= first:
			var broke: bool = damage_obstacle(block, 2 if armory.equipped == Ep2ArmoryState.BUFF else 1, eye + dir * block_t)
			if _hud != null:
				_hud.hit_marker(broke)
			return
	# G10: a rock on the line takes the round; nothing behind it is hit (a man, a raft, a bear behind a boulder is covered)
	var solid_t: float = shot_line.first_solid(eye, dir, 260.0)
	if solid_t < INF:
		var m0: Dictionary = _raider_on_ray(eye, dir)
		var m0_t: float = _ray_t
		var r0: Dictionary = _raft_on_ray(eye, dir)
		var r0_t: float = _ray_t
		var b0: Dictionary = _bear_on_ray(eye, dir)
		var b0_t: float = _ray_t
		var w0: Dictionary = _watcher_on_ray(eye, dir)
		var w0_t: float = _ray_t
		var nearest: float = INF
		for pair in [[m0, m0_t], [r0, r0_t], [b0, b0_t], [w0, w0_t]]:
			if not (pair[0] as Dictionary).is_empty():
				nearest = minf(nearest, float(pair[1]))
		if nearest > solid_t:
			IMPACTS.hit(attempt_fx_root(), eye + dir * solid_t, -dir, "stone", 1.0)
			return
	# the nearest thing on the line takes the bullet: a man, his raft (a man standing behind his raft's logs is covered by them), a bear
	var man: Dictionary = _raider_on_ray(eye, dir)
	var man_t: float = _ray_t
	var raft: Dictionary = _raft_on_ray(eye, dir)
	var raft_t: float = _ray_t
	var hit: Dictionary = _bear_on_ray(eye, dir)
	var bear_t: float = _ray_t
	var watcher: Dictionary = _watcher_on_ray(eye, dir)
	if not watcher.is_empty() and _ray_t <= minf(man_t, minf(raft_t, bear_t)):
		_bleed(eye + dir * _ray_t, dir, watcher["folk"])
		damage_watcher(watcher, true)
		if _hud != null:
			_hud.hit_marker(true)
		return
	# the Sharps drops a bear in one; the lighter guns take two (and a raft's logs count the Sharps double the same way)
	var dmg: int = 2 if armory.equipped == Ep2ArmoryState.BUFF else 1
	if not man.is_empty() and man_t <= raft_t and man_t <= bear_t:
		_bleed(eye + dir * man_t, dir, man["folk"])
		damage_raider(man, true)
		if _hud != null:
			_hud.hit_marker(true)
		return
	if not raft.is_empty() and raft_t <= bear_t:
		var broke: bool = damage_raft(raft, dmg, eye + dir * raft_t, true)
		if _hud != null:
			_hud.hit_marker(broke)
		return
	if hit.is_empty():
		_mark_miss(eye, dir, 260.0)
		_spook_archers(eye, dir)
		return
	var was_alive: bool = str(hit["state"]) != "dead"
	var bear_kind: String = "archer" if str(hit["state"]) == "archer" or bool(hit.get("bow", false)) else ("ridge" if bool(hit["ridge"]) else "river")
	hit["blow"] = dir
	_bleed(eye + dir * bear_t, dir, hit["actor"], 2.2)
	var killed: bool = damage_bear(hit, dmg)
	if was_alive:
		_bear_hit_tally(killed)
		if killed:
			GameManager.tally_bear(bear_kind)
			_pay_combat_kill(true, eye + dir * bear_t)
	if _hud != null:
		_hud.hit_marker(killed)

## A landed pickaxe swing: the nearest man or bear in front of him within the pick's reach takes it, unless rock stands between.
## A man goes down on the second, a bear on the fourth; every blow that does not kill knocks him off his aim.
func _on_pickaxe_hit() -> void:
	var eye: Vector3 = _player_pos + Vector3(0.0, eye_height, 0.0)
	var reach: float = shot_reach(260.0)
	for off in Ep2Viewmodel.melee_fan():
		var yaw: float = _look_yaw + off.x
		var pitch: float = _look_pitch + off.y
		var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		var solid: float = shot_line.first_solid(eye, dir, reach)
		var man: Dictionary = _watcher_on_ray(eye, dir)
		var man_t: float = _ray_t
		var bear: Dictionary = _bear_on_ray(eye, dir)
		var bear_t: float = _ray_t
		if minf(man_t, bear_t) > minf(reach, solid):
			continue
		if man_t <= bear_t:
			_pick_man(man, eye + dir * man_t, dir)
		else:
			_pick_bear(bear, eye + dir * bear_t, dir)
		return
	var ahead: Vector3 = _look_dir()
	var rock: float = shot_line.first_solid(eye, ahead, reach)
	var fir: Dictionary = _wood.bark_on_line(eye, ahead, minf(reach, rock)) if _wood != null else {}
	if not fir.is_empty():
		_chip_timber(fir, ahead)
	elif rock < INF:
		IMPACTS.hit(attempt_fx_root(), eye + ahead * rock, -ahead, "stone", 1.7)
	else:
		_impact_ground(eye, ahead, reach, "dirt", _ground_y)

## A round that found nobody: the first fir trunk, or the ground he stands on, takes it.
func _mark_miss(eye: Vector3, dir: Vector3, reach: float) -> void:
	var fir: Dictionary = _wood.bark_on_line(eye, dir, reach) if _wood != null else {}
	if not fir.is_empty():
		_chip_timber(fir, dir)
		return
	# along the line to where it goes under the land
	var t: float = 1.0
	while t < minf(reach, 90.0):
		var p: Vector3 = eye + dir * t
		var ground: float = ground_at(p)
		if not is_nan(ground) and p.y < ground and p.y > ground - 1.2 and ground > WATER_Y + 0.1:
			IMPACTS.hit(attempt_fx_root(), Vector3(p.x, ground, p.z), Vector3.UP, "dirt", 1.0)
			return
		t += 0.5

func _pick_man(w: Dictionary, at: Vector3, dir: Vector3) -> void:
	var folk: Ep2TownFolk = w["folk"]
	_bleed(at, dir, folk)
	w["pick_hits"] = int(w.get("pick_hits", 0)) + 1
	var down: bool = int(w["pick_hits"]) >= Ep2ArmoryState.PICK_HITS_PERSON
	if down:
		damage_watcher(w, true)
	else:
		w["state"] = "cool"
		w["tell"] = 0.0
		w["cool"] = PICK_STAGGER_S
		w["shove"] = Vector3(dir.x, 0.0, dir.z).normalized() * PICK_SHOVE_M
		(w["glint"] as Node3D).visible = false
		folk.set_pose("idle")
		folk.reel()
	if _hud != null:
		_hud.hit_marker(down)

func _pick_bear(b: Dictionary, at: Vector3, dir: Vector3) -> void:
	var a: Ep2Actor = b["actor"]
	b["blow"] = _swing_force(dir)
	_bleed(at, dir, a, 2.2)
	b["pick_hits"] = int(b.get("pick_hits", 0)) + 1
	var half: int = maxi(1, ceili(float(Ep2ArmoryState.PICK_HITS_BEAR) / 2.0))        # a full-strength bear here has two wounds in him
	var killed: bool = false
	if int(b["pick_hits"]) % half == 0:
		killed = damage_bear(b, 1)
		_bear_hit_tally(killed)
		if killed:
			GameManager.tally_bear("ridge" if bool(b["ridge"]) else "river")
			_pay_combat_kill(true, at)
	else:
		a.stop()
		b.erase("goal")
		if not b.has("flinch_pose"):
			b["flinch_pose"] = Ep2BearKit.pose_name(a)
		b["flinch"] = FLINCH_S
		Ep2BearKit.pose(a, "hit")
		_sfx("ep2_bear_hit")
	if _hud != null:
		_hud.hit_marker(killed)

const PICK_STAGGER_S := 1.1
const PICK_SHOVE_M := 0.8

## A round or the pick lands on a body: blood and the wound where it struck, and he gives way along the blow.
func _bleed(at: Vector3, dir: Vector3, body: Node3D, size: float = 1.6) -> void:
	Ep2BloodFx.wound(attempt_fx_root(), body, at, _swing_force(dir) if _melee else dir, size, _blow_kind())

## Bodies losing blood into the river: [body, blooms left, seconds to the next, size].
var _bleeders: Array = []

func _bleed_in_water(body: Node3D, blooms: int, size: float) -> void:
	_bleeders.append([body, blooms, 0.0, size])

func _step_bleeders(delta: float) -> void:
	for i in range(_bleeders.size() - 1, -1, -1):
		var e: Array = _bleeders[i]
		if not is_instance_valid(e[0]) or int(e[1]) <= 0:
			_bleeders.remove_at(i)
			continue
		e[2] = float(e[2]) - delta
		if float(e[2]) > 0.0:
			continue
		e[2] = BLEED_EVERY
		e[1] = int(e[1]) - 1
		var at: Vector3 = (e[0] as Node3D).global_position if (e[0] as Node3D).is_inside_tree() else (e[0] as Node3D).position
		var s: float = river_s_of(_flat(at))
		at.y = river_point(s).y + WATER_Y
		Ep2BloodFx.water_bloom(_visuals, at, float(e[3]), river_dir(s) * BLEED_DRIFT)
		e[3] = float(e[3]) * 0.86

const BLEED_EVERY := 1.1
const BLEED_DRIFT := 0.8                      # m/s: the cloud goes with the current, slower than the raft

## Wound a bear; true when that killed him. Public so the headless gate can drive the waves without aiming.
func damage_bear(b: Dictionary, dmg: int) -> bool:
	if str(b["state"]) == "dead":
		return false
	var wet: bool = (str(b["state"]) in ["swim", "board", "leave"] and not bool(b.get("dry", false))) or str(b.get("go", "")) == "leap"
	b["hp"] = int(b["hp"]) - dmg
	if int(b["hp"]) > 0:
		var wa: Ep2Actor = b["actor"]
		if wet:
			b["dip"] = 1.0                                   # in the water a round puts him under for a moment; in the air he comes down with it
			b["wounds"] = int(b.get("wounds", 0)) + 1
			_splash(Vector3(wa.position.x, WATER_Y, wa.position.z), 0.7)
			_bleed_in_water(wa, 2, 1.1)
			_sfx("ep2_bear_hit")
			return false
		wa.stop()
		b.erase("goal")
		if not b.has("flinch_pose"):
			b["flinch_pose"] = Ep2BearKit.pose_name(wa)
		b["flinch"] = FLINCH_S
		b["wounds"] = int(b.get("wounds", 0)) + 1
		Ep2BearKit.pose(wa, "hit")
		_sfx("ep2_bear_hit")
		return false
	b["wet"] = wet
	if str(b.get("go", "")) == "leap":
		b["fall_v"] = float(b.get("leap_v", 0.0))
	b["state"] = "dead"
	var a: Ep2Actor = b["actor"]
	a.stop()
	if not wet and b.has("blow"):
		Ep2BearKit.fall_by(a, b["blow"])
	Ep2BearKit.pose(a, "dead")
	# J9: a bear shot on the ridge skin lies on it (never on the height he stood at above a ledge), and bleeds where he lies (a river
	# bear sinks: no pool on the water)
	var g: float = ground_at(a.position) if a.position.y >= 0.0 else NAN
	if not is_nan(g):
		a.position.y = g
	if a.position.y >= -0.05 and not wet:
		var under: Vector3 = a.global_position if a.is_inside_tree() else a.position
		Ep2BloodFx.pool(a, under, 0.85, 2.5)
	if wet:
		_bleed_in_water(a, 5, 2.0)
	_sfx("ep2_bear_death_%d" % (1 + _rng.randi() % 2))
	return true

## One of Hammer's men goes down (any gun): he goes over the side into the river and the raft carries on without him - no more shots,
## no more hold on the crate. Public so the headless gate can drive the rafts without aiming.
func damage_raider(m: Dictionary, player_caused: bool = false, kick: float = 1.0) -> void:
	if str(m["state"]) == "dead":
		return
	m["state"] = "dead"
	(m["glint"] as Node3D).visible = false
	_bloody_raft(m)
	_overboard(m, kick)
	if player_caused:
		var folk: Ep2TownFolk = m["folk"]
		var at: Vector3 = folk.global_position + Vector3.UP if is_instance_valid(folk) else _player_pos
		_pay_combat_kill(false, at)

## Where he stood, his blood stays on the logs and goes on down the river with them.
func _bloody_raft(m: Dictionary) -> void:
	var raft: Dictionary = m["raft"]
	var folk: Node3D = m["folk"]
	if bool(raft["broken"]) or not is_instance_valid(folk) or folk.get_parent() != raft["node"]:
		return
	var node: Node3D = raft["node"]
	var on_logs := Vector3(clampf(folk.position.x, -0.7, 0.7), 0.19, folk.position.z)
	Ep2BloodFx.pool(node, node.global_transform * on_logs if node.is_inside_tree() else on_logs, 0.55, 2.0)

## A man off his raft: out of the raft's frame and into the world where he stood, then over the nearer side edge (pitched by `kick`:
## shot, or thrown when the raft breaks up), into the water, carried off by the current and under. He lies as the dead lie.
func _overboard(m: Dictionary, kick: float) -> void:
	var folk: Ep2TownFolk = m["folk"]
	if not is_instance_valid(folk) or m.has("fall"):
		return
	var raft: Dictionary = m["raft"]
	var node: Node3D = raft["node"]
	var raft_xf: Transform3D = node.transform                         # the raft and the river are both in _visuals' frame
	var world_xf: Transform3D = raft_xf * folk.transform
	var side: float = signf(folk.position.x) if absf(folk.position.x) > 0.05 else (1.0 if float(raft["lateral"]) > 0.0 else -1.0)
	var out: Vector3 = raft_xf.basis * Vector3(side, 0.0, 0.0)
	out.y = 0.0
	out = out.normalized() if out.length() > 0.01 else Vector3.RIGHT
	node.remove_child(folk)
	_visuals.add_child(folk)
	folk.transform = world_xf
	if str(m.get("stance", "Stand")) == "Prone":
		folk.rotation = Vector3(0.0, folk.rotation.y, 0.0)          # shot on his belly: he slumps and slides off as he lies
		folk.facing = folk.rotation.y
		folk.fall_prone(STANCE.SLUMP)
	else:
		folk.rotation = Vector3(0.0, atan2(-out.x, -out.z), 0.0)   # he goes over backwards, falling away from the logs
		folk.facing = folk.rotation.y
		if bool(m.get("rigged", false)): folk.hold_clip("Idle")
		folk.fall_dead()
	var current: Vector3 = river_dir(float(raft["s"])) * (RAFT_SPEED if _raft_has_men(raft) else 1.4)
	m["fall"] = {"p": world_xf.origin, "v": out * (1.6 + 0.8 * kick) + Vector3(0.0, 1.5 + 0.6 * kick, 0.0) + current * 0.6,
		"wet": false, "t": 0.0}

func _step_overboard(m: Dictionary, folk: Ep2TownFolk, delta: float) -> void:
	var f: Dictionary = m["fall"]
	f["t"] = float(f["t"]) + delta
	var p: Vector3 = f["p"]
	var s: float = river_s_of(Vector2(p.x, p.z))
	var surface: float = river_point(s).y + WATER_Y
	if not bool(f["wet"]):
		var v: Vector3 = f["v"]
		v.y -= 9.8 * delta
		p += v * delta
		f["v"] = v
		if p.y <= surface - 0.12:
			f["wet"] = true
			f["t"] = 0.0
			p.y = surface - 0.12
			_splash(p, 1.0)
			_bleed_in_water(folk, 5, 1.4)
			_river_sound("body_splash", p)
	else:
		# in the river now: the current takes him downstream, he goes under, and he is gone
		p += river_dir(s) * 1.5 * delta
		p.y = move_toward(p.y, surface - 1.8, delta * (0.12 if float(f["t"]) < 2.5 else 0.5))
		if float(f["t"]) > 7.0:
			folk.visible = false
	f["p"] = p
	folk.step(delta)                          # the dead fall (his body laid over), then put back where the water has him
	folk.position = p

## True once a man is off his raft and in the water (the gate's evidence for "he falls off").
func raider_overboard(m: Dictionary) -> bool:
	return m.has("fall") and bool((m["fall"] as Dictionary)["wet"])

## A bullet into a raft's logs: splinters and a pale scar where it struck, the raft jolts; at half it lists and rides low with an end
## log working loose; at none it breaks up (_break_raft). True when that hit broke it. Public so the gate can drive it without aiming.
func damage_raft(r: Dictionary, dmg: int, at: Vector3, player_caused: bool = false) -> bool:
	var health: Ep2CreatureHealth = r["health"]
	if bool(r["broken"]) or health == null or not health.is_alive():
		return false
	var node: Node3D = r["node"]
	var broke: bool = health.take_hit(dmg, at)
	r["hits"] = int(r["hits"]) + 1
	r["jolt"] = 1.0
	_splinters(at, 1.0)
	_river_sound("raft_hit", at)
	if is_instance_valid(node):
		# fresh pale wood where it struck, on the log it struck (so it goes with that log if the raft comes apart)
		var inv: Transform3D = (node.global_transform if node.is_inside_tree() else node.transform).affine_inverse()
		var local: Vector3 = inv * at
		var log: Node3D = (r["logs"] as Array)[clampi(int(round((local.x + 1.0) / 0.5)), 0, (r["logs"] as Array).size() - 1)]
		var on_log: Vector3 = log.transform.affine_inverse() * local
		on_log = Vector3(clampf(on_log.x, -0.2, 0.2), minf(on_log.y, 0.17), clampf(on_log.z, -2.1, 2.1))
		var scar := _box(Vector3(0.12, 0.05, 0.16), on_log, _mat(Color(0.74, 0.62, 0.44)), log)
		scar.name = "BulletScar%d" % int(r["hits"])
	if not broke and health.hp * 2 <= health.max_hp and float(r["draft"]) <= 0.0:
		r["draft"] = 0.12
		r["list"] = 0.07 * (1.0 if float(r["lateral"]) > 0.0 else -1.0)
		var loose: Node3D = (r["logs"] as Array)[4]
		loose.position += Vector3(0.14, -0.06, 0.25)
		loose.rotation.y = 0.09
	if broke:
		_break_raft(r, player_caused)
	return broke

## The lashings give: the hook comes off the crate, whoever is still aboard goes into the river, and the logs drift apart with the
## current and settle low in the water.
func _break_raft(r: Dictionary, player_caused: bool = false) -> void:
	r["broken"] = true
	r["hooked"] = false
	r["break_t"] = 0.0
	var node: Node3D = r["node"]
	var at: Vector3 = node.global_position if is_instance_valid(node) and node.is_inside_tree() else (node.position if is_instance_valid(node) else Vector3.ZERO)
	_splinters(at + Vector3(0, 0.3, 0), 2.2)
	_splash(at, 1.6)
	_river_sound("raft_break", at)
	if _hud != null:
		_hud.toast("HAMMER'S RAFT BREAKS UP", 2.0)
	for m in r["men"]:
		damage_raider(m, player_caused, 0.6)

func _drift_wreck(r: Dictionary, delta: float) -> void:
	r["break_t"] = float(r["break_t"]) + delta
	# loose logs float awash (wood floats) and drift; only long after, well downstream, do they go under and are gone
	var bt: float = float(r["break_t"])
	r["draft"] = move_toward(float(r["draft"]), 0.16 if bt < 10.0 else 1.0, delta * (0.25 if bt < 10.0 else 0.18))
	var logs: Array = r["logs"]
	for k in logs.size():
		var log: Node3D = logs[k]
		var spread: float = float(k) - 2.0
		log.position.x += spread * 0.16 * delta * maxf(0.0, 1.0 - float(r["break_t"]) / 6.0)
		log.position.z += sin(float(k) * 2.3) * 0.12 * delta
		log.rotation.y += (0.05 + 0.03 * float(k % 2)) * spread * delta * 0.4
		log.rotation.z = 0.15 * sin(_anim_t * 0.9 + float(k))
	if bt > 16.0 and is_instance_valid(r["node"]):
		(r["node"] as Node3D).visible = false

## One-shot chips of wood off a struck log (or a burst of them as a raft comes apart). World space; frees itself.
func _splinters(at: Vector3, size: float) -> void:
	var p := CPUParticles3D.new()
	p.name = "Splinters"
	p.one_shot = true
	p.emitting = false
	p.amount = int(10 * size)
	p.lifetime = 0.7
	p.explosiveness = 0.95
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 1.8 * size
	p.initial_velocity_max = 3.6 * size
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var chip := BoxMesh.new()
	chip.size = Vector3(0.05, 0.02, 0.09)
	p.mesh = chip
	p.material_override = _mat(Color(0.62, 0.48, 0.30))
	_visuals.add_child(p)
	p.position = at
	p.emitting = true
	if is_inside_tree():
		get_tree().create_timer(1.6).timeout.connect(p.queue_free)

## White water where a body or a broken raft hits the river.
func _splash(at: Vector3, size: float) -> void:
	var p := CPUParticles3D.new()
	p.name = "Splash"
	p.one_shot = true
	p.emitting = false
	p.amount = int(18 * size)
	p.lifetime = 0.9
	p.explosiveness = 0.9
	p.direction = Vector3(0, 1, 0)
	p.spread = 35.0
	p.initial_velocity_min = 1.6 * size
	p.initial_velocity_max = 3.4 * size
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var drop := SphereMesh.new()
	drop.radius = 0.028
	drop.height = 0.056
	drop.radial_segments = 6
	drop.rings = 3
	p.mesh = drop
	p.amount = int(28 * size)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.0
	var mat := _mat(Color(0.86, 0.92, 0.94, 0.45), 0.2)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.material_override = mat
	_visuals.add_child(p)
	p.position = at
	p.emitting = true
	if is_inside_tree():
		get_tree().create_timer(1.8).timeout.connect(p.queue_free)

## A river one-shot (tools/ep2_audio/synth_river_hits.py, streamed) heard from where it happened; silent before the pack mounts.
func _river_sound(name: String, at: Vector3) -> void:
	_river_sound_at(RIVER_AUDIO + name + ".wav", at)

func _river_sound_at(path: String, at: Vector3) -> void:
	if not ResourceLoader.exists(path):
		return
	var a := AudioStreamPlayer3D.new()
	a.name = "RiverSfx"
	a.stream = load(path) as AudioStream
	a.bus = "SFX"
	a.unit_size = 18.0
	a.max_distance = 240.0
	_visuals.add_child(a)
	a.position = at
	if a.is_inside_tree():
		a.play()
		a.finished.connect(a.queue_free)
	else:
		a.queue_free()

func _hurt_player(from: Vector3 = Vector3.INF, cause: String = "bullet") -> void:
	if _resolved:
		return
	if _in_cover:
		if cause != "claw":
			react_near_miss(from)               # in cover: the round smacks the rock beside him (damage rules unchanged)
		return
	if _invuln > 0.0:
		return
	if cause != "claw" and from.is_finite() and _wall_blocks(from, _player_pos + Vector3(0, eye_height, 0)):
		blocked_shots += 1                      # the bags took it: he is behind the wall
		react_near_miss(from)
		return
	if cause != "claw" and _shot_mercy > 0.0:
		react_near_miss(from)
		return
	_stop_dock_view()
	_health = maxi(0, _health - (_bullet_hearts() if cause == "bullet" else 1))
	_invuln = 1.0
	if cause != "claw":
		_shot_mercy = SHOT_MERCY
	react_to_hit(cause, from)
	_sfx("damage")
	if _health <= 0 and _auto_bud_revive():
		_health = 3
		_heart_worn = 0.0
		_invuln = 2.0
	elif _health <= 0:
		_downed()

func react_to_hit(cause: String, from: Vector3 = Vector3.INF) -> void:
	super.react_to_hit(cause, from)
	_says.hurt()

func _kill_line(bear: bool) -> String:
	return _says.kill_line(bear)

## A kill is always paid; he keeps his remark to himself while Rich or Utah is talking.
func _pay_combat_kill(bear: bool, at: Vector3, btc: float = -1.0, remark: bool = true) -> void:
	super._pay_combat_kill(bear, at, btc, remark and not _says.story_talking())

# --- failure: back to the current gate -----------------------------------------------------------------------------------------

## The barrack he is put back at when the Shipment is lost in gate `g`: the one before it, or the first.
static func barrack_before(g: int) -> int:
	return maxi(g - 1, 0)

## Where the crate waits for him at that barrack: abreast of the overlook or just past it, so he never stands downstream of it.
func fallback_crate_s(g: int) -> float:
	var o: Vector3 = OVERLOOKS[g]
	return maxf(_gate_start_s(g), river_s_of(Vector2(_river_x(o.z + CRATE_PAST_BARRACK), o.z + CRATE_PAST_BARRACK)))

const CRATE_PAST_BARRACK := 4.0
const BARRACK_NAMES := ["FIRST", "SECOND", "THIRD"]

func _package_lost() -> void:
	_log_rewind("hauled off board=%.2f aboard=%d rafts=%d" % [_crate_board, _bears_aboard(), _hooked_rafts()])
	_losses += 1
	var back: int = barrack_before(_gate)
	if _hud != null:
		_hud.toast("THEY TOOK THE SHIPMENT · BACK TO THE %s BARRACK" % BARRACK_NAMES[back], 3.0)
	_falling_back = true
	if _gate_marks.has(back):
		var mark: Dictionary = _gate_marks[back]
		_gate_ammo = mark["ammo"]
		_gate_wear = mark["wear"]
		_cp_ledger = mark["ledger"]
		_cp_music = mark["music"]
	for g in range(back, _ridge_scrapes.size()):
		_ridge_scrapes[g] = false                      # the ledge bears past that barrack come again too
	_gate = back
	_retry_gate(fallback_crate_s(back))
	_falling_back = false

func _downed() -> void:
	_log_rewind("downed")
	_downs += 1
	if _gate < 0:
		_restart_climb()
		return
	if _gate_cleared:
		_recover_in_eddy()
		return
	if _hud != null:
		_hud.toast("DOWNED · BACK TO THE %s OVERLOOK" % GATE_NAMES[_gate], 2.6)
	_retry_gate()

## Shot down before the run is live: he starts the climb again, patched up. The men he dropped stay down.
func _restart_climb() -> void:
	if _hud != null:
		_hud.toast("DOWNED · BACK TO THE FOOT OF THE RIDGE", 2.6)
	_health = 3
	_heart_worn = 0.0
	_invuln = 2.5
	_player_pos = SPAWN
	_ground_y = (ridge_nearest(_player_pos)[0] as Vector3).y
	_player_pos.y = _ground_y
	if _beat == Beat.OVERLOOK:
		_advance_to(Beat.APPROACH)
	_ready_guns()

func _log_rewind(reason: String) -> void:
	if OS.is_debug_build():
		print("[day88] rewind gate=%d crate_s=%.1f cleared=%s reason=%s" % [_gate, _crate_s, _gate_cleared, reason])

func _recover_in_eddy() -> void:
	if _hud != null:
		_hud.toast("DOWNED · BACK TO THE %s OVERLOOK" % GATE_NAMES[_gate], 2.6)
	_health = 3
	_heart_worn = 0.0
	_invuln = 1.5
	var o: Vector3 = OVERLOOKS[_gate]
	_player_pos = Vector3(o.x, o.y, o.z)
	_ground_y = o.y
	_ready_guns()

## After any restore the guns are fireable: no half-finished reload or breech cycle carried over.
func _ready_guns() -> void:
	_set_cover(false)
	for id in Ep2ArmoryState.IDS:
		var gun: Ep2Winchester = armory.firearm(id)
		gun.cancel_reload()
		gun._cycle = 0.0

## The one retry rule: the current gate again - the crate back where the gate began, its wave again, him on its overlook with full
## hearts and the ammunition he had then. The Shipment stays his; nothing is bought again.
func _retry_gate(crate_from: float = -1.0) -> void:
	_checkpoint_restore()
	for b in _bears:
		var a: Ep2Actor = b["actor"]
		if is_instance_valid(a):
			a.queue_free()
	_bears.clear()
	for r in _rafts:
		if is_instance_valid(r["node"]):
			(r["node"] as Node).queue_free()
	_rafts.clear()
	for m in _raiders:
		if is_instance_valid(m["folk"]) and m.has("fall"):
			(m["folk"] as Node).queue_free()      # the men the river took: out of the world, not left floating into the retry
	_raiders.clear()
	for ar in _arrows:
		if is_instance_valid(ar["node"]):
			(ar["node"] as Node).queue_free()
	_arrows.clear()
	_crate_s = crate_from if crate_from >= 0.0 else _gate_start_s(_gate)
	_rope_done("")
	if _fight != null:
		_fight.reset_attempt()
	_says.reset_attempt()
	_restore_obstacles_after(_crate_s)              # J10: a retry replays the gate: the blocks below where it began stand again
	_crate_board = 0.0
	if _wear != null and not _gate_wear.is_empty():
		_wear.restore(_gate_wear)
	_health = 3
	_heart_worn = 0.0
	_invuln = 1.5
	if not _gate_ammo.is_empty():
		armory.restore_keep_hands(_gate_ammo, armory.owns(Ep2ArmoryState.REM))   # H6: the gate's rounds come back, his hands stay his
	_ready_guns()
	var o: Vector3 = OVERLOOKS[_gate]
	_player_pos = Vector3(o.x, o.y, o.z)
	_ground_y = o.y
	if _gate < 2:
		_ridge_scrapes[_gate] = false                  # the ledge bear on the way down comes again with the gate
	_begin_gate(_gate)

# --- the dock --------------------------------------------------------------------------------------------------------------------

func _utah_arrives() -> void:
	if _utah == null:
		return
	if _utah.visible:
		return                                         # already out with Rich since the last gate began (F10)
	_utah_out()

func _tick_dock(delta: float) -> void:
	_tick_utah(delta)
	if _hoist == "":
		_tick_haul(delta, 0.0)                         # nobody has hold of it now: the current brings it back under the boom
	# the crate rides the last stretch to the crane, under the boom's end, and waits there for the hook
	var dock_s: float = river_s_of(DOCK_POINT)
	if _crate_s < dock_s:
		var distance: float = dock_s - _crate_s
		_crate_s = move_toward(_crate_s, dock_s, delta * lerpf(0.65, 2.0, smoothstep(0.0, 4.0, distance)))
		return
	if _dock_t < 0.0:
		_dock_t = 0.0
	if _crate != null and _hoist == "" and _crate_board <= 0.0 and (_utah == null or _utah_state == "crane") and (_fight == null or _fight.clear()):
		_begin_hoist()
	_dock_t += delta
	_tick_hoist(delta)
	var since: float = (_dock_t - _set_at) if _set_at >= 0.0 else -1.0
	var rich_done: bool = _rich == null or _rich_state == "" or (_rich_state == "gone" and _utah_state == "door") or since > _line_len() + 0.8 + RICH_COLLECT_MAX
	if since >= _line_len() + 0.8 and rich_done:
		_set_tabs_live(false)
		if _rich_state == "gone" and _lines_said < 2:
			_hand_off_line()                              # (only if the after-carry lines never ran)
		_advance_to(Beat.DONE)
		_says.shipment_in()
		prebuild_requested.emit("logans_lake")          # built off screen during the walk: the lake's first frame never waits on a build
		if _hud != null:
			_hud.objective = "Rich has a board to sell you from the dock below. Or walk back up the ridge to Logan's Lake: your horse is at the water."

## The Shipment's ironwork: the lifting eye the hook takes, and two carrying bars out of each end. Rich's end is +z, Utah's -z.
func _fit_crate() -> void:
	var piece := _crate.get_child(0) as Node3D
	var box: AABB = piece.transform * Ep2ArmoryShop._bounds(piece)
	_crate_half = box.size * 0.5
	var mid: Vector3 = box.get_center()
	_ring_off = Vector3(mid.x, box.end.y + 0.115, mid.z)
	var metal: Material = _mat(Color(0.36, 0.24, 0.11), 0.48)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.050
	ring.outer_radius = 0.095
	var ring_node := MeshInstance3D.new()
	ring_node.name = "LiftingEye"
	ring_node.mesh = ring
	ring_node.material_override = metal
	ring_node.rotation.x = PI * 0.5
	ring_node.position = _ring_off - Vector3(0, 0.035, 0)
	_crate.add_child(ring_node)
	_grips.clear()
	for along in [1.0, -1.0]:
		var end := Vector3(mid.x, box.position.y + BAR_UP, mid.z + along * _crate_half.z)
		_box(Vector3(GRIP_ACROSS * 2.0 + 0.16, 0.10, 0.035), end + Vector3(0, 0, 0.005 * along), metal, _crate).name = "BarPlate%d" % _grips.size()
		for across in [-1.0, 1.0]:
			var root: Vector3 = end + Vector3(across * GRIP_ACROSS, 0, 0)
			var bar := _cyl(0.021, 0.021, BAR_OUT + 0.08, root + Vector3(0, 0, along * (BAR_OUT - 0.08) * 0.5), metal, _crate, 10)
			bar.rotation.x = PI * 0.5
			bar.name = "CarryBar%d" % _crate.get_child_count()
			var stop := _cyl(0.034, 0.034, 0.03, root + Vector3(0, 0, along * BAR_OUT), metal, _crate, 10)
			stop.rotation.x = PI * 0.5
		# both men face the door (+z), so each one's right hand is on -x
		var hold: Vector3 = end + Vector3(0, 0, along * float(GRIP_OUT[-along]))
		_grips.append({"Right": hold - Vector3(GRIP_ACROSS, 0, 0), "Left": hold + Vector3(GRIP_ACROSS, 0, 0)})

# --- the crane: the hook takes hold before anything moves ------------------------------------------------------------------------

func _begin_hoist() -> void:
	_rope_done("")
	_place_crate(0.0)                                  # where the river has it now (under the boom), before the crane owns it
	_crate.rotation = Vector3(0.0, _crate.rotation.y, 0.0)
	_carry_c = DOCK_DECK + HOOK_PAD
	_carry_dir = _flat3(DOCK_DECK + RICH_DOOR - _carry_c).normalized()
	_carry_yaw_hoist = atan2(_carry_dir.x, _carry_dir.z)          # its long side along the way to the door, front end first
	_hook_at = DOCK_DECK + Vector3(HOOK_TIP.x, HOOK_REST_Y, HOOK_TIP.z)
	_hoist = "lower"
	# The cover posts obscure the dock from the last lookout. Keep the player on the ridge and offer a clear view of the handoff.
	if _player_pos.distance_to(OVERLOOKS[2]) < 15.0 and _move_input.is_zero_approx() and _vm.gun.ads < 0.1:
		_dock_view = true
	_hud.objective = "Rich & Utah's dock · Utah is hooking the Day-88 Shipment."

func _tick_dock_view() -> void:
	if not _move_input.is_zero_approx() or _beat != Beat.DOCK or _rich_state == "gone":
		_stop_dock_view()
		return
	var at: Vector3 = _crate.position
	var eye: Vector3 = DOCK_DECK + Vector3(11.5, 3.05, 7.6)
	if _hoist == "done":
		# beside them on the deck, then standing off the open door as they go in
		eye = (at + Vector3(4.4, 2.55, 6.3)).lerp(DOCK_DECK + Vector3(-2.6, 2.2, 3.7), smoothstep(-2.0, -7.5, at.x - DOCK_DECK.x))
	var view: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = view.x / maxf(1.0, view.y)
	var fov: float = maxf(50.0, rad_to_deg(2.0 * atan(tan(PI / 6.0) / maxf(0.4, aspect))))
	set_camera_shot(eye, at + Vector3(0, 0.7, 0), fov, not _cam_goal_active)

func _stop_dock_view() -> void:
	if _dock_view:
		_dock_view = false
		release_camera()

func look(relative: Vector2) -> void:
	if relative.length_squared() > 4.0:
		_stop_dock_view()
	super.look(relative)

func set_aim(on: bool) -> void:
	if on:
		_stop_dock_view()
		if _ride != null and _ride.hauling():
			_ride.let_go("SHE'S MADE FAST · GUN UP")
		if rope_out():
			_rope_done("ROPE DOWN · GUN UP")
	super.set_aim(on)

func _tick_hoist(delta: float) -> void:
	if _hoist == "" or _crate == null:
		return
	if _hoist == "done":
		_hook_at.y = move_toward(_hook_at.y, DOCK_DECK.y + HOOK_REST_Y, HOOK_SPEED * delta)
		_sync_crane()
		return
	var ring: Vector3 = _crate.transform * _ring_off
	var pad_ring: Vector3 = _carry_c + Basis(Vector3.UP, _carry_yaw_hoist) * _ring_off
	var lift_y: float = pad_ring.y + HOOK_LIFT
	match _hoist:
		"lower":
			var over := Vector3(ring.x, _hook_at.y, ring.z)
			_hook_at = _hook_at.move_toward(over if _hook_at.distance_to(over) > 0.002 else ring, HOOK_SPEED * delta)
			if _hook_at.is_equal_approx(ring):
				hook_contact_d = _hook_at.distance_to(ring)
				_hoist = "latch"
				_hoist_dwell = 0.26
		"latch":
			_hoist_dwell -= delta
			if _hoist_dwell <= 0.0:
				_hoist = "lift"
		"lift":
			_hook_at.y = move_toward(_hook_at.y, lift_y, HOOK_SPEED * delta)
			if is_equal_approx(_hook_at.y, lift_y):
				_hoist = "traverse"
		"traverse":
			var over := Vector3(pad_ring.x, lift_y, pad_ring.z)
			_hook_at = _hook_at.move_toward(over, HOOK_SPEED * delta)
			_crate.rotation.y = lerp_angle(_crate.rotation.y, _carry_yaw_hoist, minf(1.0, delta * 2.0))
			if _hook_at.is_equal_approx(over):
				_hoist = "set"
		"set":
			_hook_at = _hook_at.move_toward(pad_ring, HOOK_SPEED * 0.54 * delta)
			_crate.rotation.y = lerp_angle(_crate.rotation.y, _carry_yaw_hoist, minf(1.0, delta * 4.0))
			if _hook_at.is_equal_approx(pad_ring):
				_crate.rotation.y = _carry_yaw_hoist
				_hoist = "done"
				_set_at = _dock_t
				both_on_dock = _rich != null and _rich.visible and _utah != null and _utah.visible
				_hud.objective = "Rich and Utah are taking the shipment into the warehouse."
	if _hoist in ["lift", "traverse", "set", "done"]:
		_crate.position = _hook_at - _crate.basis * _ring_off
	else:
		crate_moved_early = crate_moved_early or not (_crate.transform * _ring_off).is_equal_approx(ring)
	_sync_crane()

func _sync_crane() -> void:
	if _crane_hook != null:
		_crane_hook.position = _hook_at
	if _crane_rope != null:
		var top_y: float = DOCK_DECK.y + HOOK_TIP.y
		var len: float = maxf(0.05, top_y - _hook_at.y - 0.21)
		_crane_rope.position = Vector3(_hook_at.x, top_y - len * 0.5, _hook_at.z)
		_crane_rope.scale = Vector3(1.0, len / 4.0, 1.0)
	if _crane_trolley != null:
		_crane_trolley.position.x = _hook_at.x

func hoist_state() -> String: return _hoist

# --- Utah: out of the warehouse, to the crane, then to his end of the crate ------------------------------------------------------

func _tick_utah(delta: float) -> void:
	if _utah == null or not _utah.visible:
		return
	if _utah_state == "":
		_utah_state = "arrive"
	match _utah_state:
		"arrive":
			if _folk_walk(_utah, DOCK_DECK + UTAH_CRANE, UTAH_CRANE_SPEED):
				_utah_state = "crane"
				_utah.play_clip("Idle")
		"fight":
			if _fight.step_man("utah", delta):
				_utah_state = "crane"
			return
		"crane":
			if _fight != null and _fight.wants("utah"):
				_utah_state = "fight"
				_fight.start("utah")
				return
			_utah.face_point(_shipment_at())                # F10: he faces the Shipment as it comes and as he hooks it
			if _hoist == "done":
				_utah_state = "to_crate"
				# round the near side of the crate, past the ends of its bars, and in between them from behind
				var behind: Vector3 = _carry_spot(1.0) - _carry_dir * 0.36
				_way["utah"] = [_on_dock(Vector3(2.7, 0, 1.45)), _on_dock(Vector3(5.2, 0, 1.45)), _on_dock(Vector3(behind.x - DOCK_DECK.x, 0, 0.75)), behind, _carry_spot(1.0)]
		"to_crate":
			if _folk_route(_utah, "utah"):
				_utah_state = "grip"
				_utah.face_point(_utah.position + _carry_dir)
				_utah.play_clip("Idle")
		"grip", "carry", "set":
			if _rich_state in ["lift", "carry", "set"]:
				return                                  # _tick_carry steps both men on the same tick
		"talk":
			pass                                        # _tick_lines turns him; he stands and speaks
		"return":
			if not _utah.is_walking():
				_utah_state = "door"
				_utah.face_point(OVERLOOKS[2])
	Ep2DockGait.step_round(_utah)
	_utah.step(delta)

## Walk `folk` toward `target` on the deck (his own walk clip, at walking pace): true when he is there.
func _folk_walk(folk: Ep2TownFolk, target: Vector3, speed: float = RICH_SPEED) -> bool:
	var flat := Vector3(target.x - folk.position.x, 0.0, target.z - folk.position.z)
	if flat.length() < 0.07:
		folk.place(target)
		return true
	# his own locomotion (Ep2TownFolk.step: the feet go where the body faces, the walk clip at the matching speed), never a slide
	folk.walk_to(target, speed)
	return false

## Along the points of `who`'s way, the last one exactly: true when he stands on it.
func _folk_route(folk: Ep2TownFolk, who: String) -> bool:
	var way: Array = _way[who]
	while way.size() > 1 and _flat(folk.position).distance_to(_flat(way[0])) < 0.28:
		way.pop_front()
	return _folk_walk(folk, way[0]) and way.size() == 1

## The boards under a point of the dock (world y): the deck, the landing pad, the warehouse's ramp and floor.
func _dock_floor(p: Vector3) -> float:
	var x: float = p.x - DOCK_DECK.x
	var pad: float = HOOK_PAD.y * smoothstep(3.45, 3.72, x) if absf(p.z - DOCK_DECK.z) < 1.0 else 0.0
	var ramp: float = 0.0
	if x < -5.7:
		ramp = lerpf(0.0, 0.16, smoothstep(-5.7, -6.0, x)) + 0.10 * smoothstep(-6.0, -7.2, x) - 0.13 * smoothstep(-7.3, -8.2, x)
	return DOCK_DECK.y + maxf(pad, ramp)

func _on_dock(local: Vector3) -> Vector3:
	var p: Vector3 = DOCK_DECK + local
	return Vector3(p.x, _dock_floor(p), p.z)

## Where each man stands to carry: Rich (-1) between the front bars, Utah (+1) between the back ones, both facing the door.
func _carry_spot(side: float) -> Vector3:
	var at: Vector3 = _carry_c - _carry_dir * side * (_crate_half.z + float(STAND_OFF[side]))
	at.y = _dock_floor(at)
	return at

## The crate between the two men, `up` over the floor each of them stands on: it tips as one steps up before the other.
func _carried_at(up: float) -> Transform3D:
	var front: Vector3 = _carry_spot(-1.0)
	var back: Vector3 = _carry_spot(1.0)
	var along: Vector3 = (front - back).normalized()
	var across: Vector3 = Vector3.UP.cross(along).normalized()
	return Transform3D(Basis(across, along.cross(across), along), back.lerp(front, _flat(_carry_c).distance_to(_flat(back)) / _flat(front).distance_to(_flat(back))) + Vector3.UP * up)

func _stoop_of(folk: Ep2TownFolk, who: String) -> Ep2LoadStoop:
	if not _stoop.has(who):
		var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(folk.model) if folk.model != null else null
		if sk == null:
			return null
		var bend := Ep2LoadStoop.new()
		bend.name = "LoadStoop"
		sk.add_child(bend)
		_stoop[who] = bend
	return _stoop[who]

## Each man bends as low as his bars are, and straightens as they come up: `want` 1 bent to them, 0 upright.
func _tick_stoop(want: float, delta: float) -> void:
	for man in [[_rich, "rich", -1.0], [_utah, "utah", 1.0]]:
		var who: String = man[1]
		var folk: Ep2TownFolk = man[0]
		var bend: Ep2LoadStoop = _stoop_of(folk, who)
		if bend == null:
			continue
		_bend[who] = move_toward(float(_bend[who]), want, delta / STOOP_S)
		var bars: float = (_grip(float(man[2]), "Right").y + _grip(float(man[2]), "Left").y) * 0.5 - folk.floor_y()
		bend.drop = clampf(float(HANG[who]) - bars, 0.0, STOOP_MAX) * smoothstep(0.0, 1.0, float(_bend[who]))
		bend.forward = folk.global_basis.z
		bend.grip = smoothstep(0.55, 1.0, float(_bend[who]))

## One hand's grip on its carrier's bar (world).
func _grip(side: float, hand: String) -> Vector3:
	return _crate.to_global((_grips[0 if side < 0.0 else 1] as Dictionary)[hand])

func _palm_of(folk: Ep2TownFolk, who: String, hand: String) -> Vector3:
	var key: String = who + ":" + hand
	if _palm_local.has(key):
		return _palm_local[key]
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(folk.model) if folk != null and folk.model != null else null
	var c := Vector3.ZERO
	if sk != null:
		var b: int = Ep2SpatialFit.hand_bone(sk, hand)
		if b >= 0:
			var pts: PackedVector3Array = Ep2SpatialFit.bone_local_points(folk.model, sk.get_bone_name(b))
			for q in pts: c += q
			c = c / maxf(1.0, float(pts.size()))
	_palm_local[key] = c
	return c

## The palm's centre now, as drawn (world).
func palm_world(folk: Ep2TownFolk, who: String, hand: String) -> Vector3:
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(folk.model) if folk != null and folk.model != null else null
	if sk == null:
		return Vector3.INF
	var b: int = Ep2SpatialFit.hand_bone(sk, hand)
	return sk.global_transform * sk.get_bone_global_pose(b) * _palm_of(folk, who, hand) if b >= 0 else Vector3.INF

func _carry_ik(folk: Ep2TownFolk, key: String, hand_side: String) -> Ep2ArmIK:
	if _ik_carry.has(key):
		return _ik_carry[key]
	if folk == null or folk.model == null:
		return null
	var found: Array = folk.model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return null
	var sk: Skeleton3D = found[0]
	var SOLVE = preload("res://src/episode2/actors/ep2_ranch_pose.gd")
	var ik := Ep2ArmIK.new()
	ik.name = "CrateReach" + hand_side
	ik.side = hand_side
	var names := PackedStringArray()
	for part in [hand_side + "Arm", hand_side + "ForeArm", hand_side + "Hand", "Hips"]:
		var b: int = SOLVE._find(sk, part)
		if b < 0:
			ik.free()
			return null
		names.append(sk.get_bone_name(b))
	ik.bone_names = names
	ik.influence = 0.0
	ik.reach_weight = 0.0
	ik.coherent = true                                # F4's pattern: the reach target blends in, never a bone slerp (no hand sweeps)
	sk.add_child(ik)
	_ik_carry[key] = ik
	return ik

func _tick_carry(delta: float) -> void:
	if _crate == null or _rich == null or _utah == null:
		return
	_tick_voice(delta)
	_tick_stoop(1.0, delta)
	if _rich_state == "carry":
		_tick_carry_walk(delta)
	elif _rich_state == "set":
		_tick_set_down(delta)
		if _rich_state != "set":
			return
	var hands: Array = []                             # [ik, folk, who, hand, end side]
	for man in [[_rich, "rich", -1.0], [_utah, "utah", 1.0]]:
		for hand in ["Right", "Left"]:
			var ik: Ep2ArmIK = _carry_ik(man[0], str(man[1]) + hand, hand)
			if ik != null:
				ik.palm_local = _palm_of(man[0], str(man[1]), hand)
				hands.append([ik, man[0], man[1], hand, man[2]])
	if _rich_state == "lift":
		var worst: float = 0.0
		var palm: float = 0.0
		var reached: bool = true
		for hd in hands:
			var ik: Ep2ArmIK = hd[0]
			worst = maxf(worst, ik.shortfall)              # as solved, from the shoulders the stoop lowered
			palm = maxf(palm, palm_world(hd[1], hd[2], hd[3]).distance_to(_grip(float(hd[4]), hd[3])))
			reached = reached and ik.reach_weight >= 0.99
		var on: bool = reached and worst <= HAND_CONTACT
		if on and _carry_lift == 0.0:
			palm_on_at_lift = palm
			hands_on_at_lift = worst
			_start_voice()                            # G4: they hold it, they speak
		if on or _carry_lift > 0.0:
			_carry_lift = minf(1.0, _carry_lift + delta / RICH_LIFT_S)
			_crate_carried = true
			var pad := Transform3D(Basis(Vector3.UP, _carry_yaw_hoist), _carry_c)
			_crate.transform = pad.interpolate_with(_carried_at(RICH_CARRY_UP), smoothstep(0.0, 1.0, _carry_lift))
		if _carry_lift >= 1.0:
			_rich_state = "carry"
			_utah_state = "carry"
			for man in [_rich, _utah]:
				Ep2DockGait.use(man, "LoadWalk")
		for man in [_rich, _utah]:
			Ep2DockGait.step_round(man)
			man.step(delta)
	for hd in hands:
		var ik: Ep2ArmIK = hd[0]
		_ease_reach(ik, 1.0 if _facing_off(hd[1], (hd[1] as Node3D).global_position + _carry_dir) < 8.0 or ik.reaching else 0.0, delta)
		ik.influence = 1.0 if ik.reaching else 0.0
		ik.target_world = _grip(float(hd[4]), hd[3])
		ik.pole_out = 0.15 if float(hd[4]) < 0.0 else 0.55       # the front man reaches behind him: elbows in, not winged out
		ik.pole_down = 0.8
	if _rich_state == "carry":
		var gap: float = 0.0
		for hd in hands:
			gap = maxf(gap, palm_world(hd[1], hd[2], hd[3]).distance_to(_grip(float(hd[4]), hd[3])))
		palm_worst = maxf(palm_worst, gap)
		var reach: float = 0.0
		for hd in hands:
			reach = maxf(reach, (hd[0] as Ep2ArmIK).shortfall)
		carry_worst_hand = maxf(carry_worst_hand, reach)

func _tick_carry_walk(delta: float) -> void:
	var door: Vector3 = DOCK_DECK + RICH_DOOR
	var remaining: float = _flat(door - _carry_c).length()
	var pace: float = CARRY_SPEED * lerpf(0.55, 1.0, smoothstep(0.0, 0.8, minf(_carry_distance, remaining)))
	var distance: float = minf(remaining, pace * delta)
	_carry_c += _carry_dir * distance
	_carry_distance += distance
	_crate.transform = _carried_at(RICH_CARRY_UP + 0.012 * sin(_carry_distance * 13.5) * smoothstep(0.0, 0.6, minf(_carry_distance, remaining)))
	# Both walkers on the same line at the same pace: Rich ahead of the front bar, Utah behind the back one.
	for pair in [[_rich, -1.0], [_utah, 1.0]]:
		var man: Ep2TownFolk = pair[0]
		var target: Vector3 = _carry_spot(float(pair[1])) + _carry_dir * (remaining - distance + 0.14)
		target.y = _dock_floor(target)
		man.walk_to(target, pace)
		man.step(delta)
	carry_frames += 1
	if _rich.is_walking() and _utah.is_walking():
		carry_walk_frames += 1
	if remaining <= distance + 0.0001:
		for man in [_rich, _utah]:
			man.stop()
			man.place(Vector3(man.position.x, man.floor_y(), man.position.z))
			man.play_clip("Idle")
		_rich_state = "set"
		_utah_state = "set"

## Inside: they bend at the knees again and the Shipment goes down on the warehouse floor, where it stays.
func _tick_set_down(delta: float) -> void:
	_set_down = minf(1.0, _set_down + delta / RICH_LIFT_S)
	_crate.transform = _carried_at(lerpf(RICH_CARRY_UP, 0.0, smoothstep(0.0, 1.0, _set_down)))
	for man in [_rich, _utah]:
		man.step(delta)
	if _set_down >= 1.0:
		_rich_state = "talk"
		_utah_state = "talk"
		_talk_t = 0.0                                 # the lines already run from the moment they took hold
		for man in [_rich, _utah]:
			Ep2DockGait.use(man, "DockWalk")

## After the carry: both turn to Lil Blunt; Rich speaks, then Utah; then Rich goes in and Utah steps back out on the deck.
func _tick_lines(delta: float) -> void:
	if _talk_t < 0.0:
		return
	_talk_t += delta
	if _voice_t < 0.0:
		_start_voice()                                # (a carry that never logged contact still gets its lines)
	_tick_voice(delta)
	# let go of the bars FIRST, then turn: turning with the hands still on a bar behind him wound the arm round (F10 dock gate)
	var let_go: bool = _release_carry(delta)
	_tick_stoop(0.0, delta)
	if not let_go or float(_bend["rich"]) > 0.0 or float(_bend["utah"]) > 0.0:
		return
	var to_him: Vector3 = _player_pos
	_rich.face_point(to_him)
	_utah.face_point(to_him)
	var turned: bool = _facing_off(_rich, to_him) < 12.0 and _facing_off(_utah, to_him) < 12.0
	if _lines_said == 2 and _voice_t >= _rich_len() + LINE_GAP + _line_len() and (turned or _talk_t >= 3.0):
		_rich_state = "gone"
		_utah.play_clip("Idle")
		_utah_state = "return"
		_utah.walk_path([_on_dock(Vector3(-7.4, 0, 2.5)), _on_dock(Vector3(-5.4, 0, 1.6))], RICH_SPEED)
		_talk_t = -1.0

const RELEASE_SLIDE_S := 0.7
func _release_carry(delta: float) -> bool:
	var done: bool = true
	for key in _ik_carry:
		var ik: Ep2ArmIK = _ik_carry[key]
		if ik == null or not is_instance_valid(ik):
			continue
		var who: String = "rich" if str(key).begins_with("rich") else "utah"
		var hand: String = "Right" if str(key).ends_with("Right") else "Left"
		var rel: float = move_toward(float(ik.get_meta("release", 0.0)), 1.0, delta / RELEASE_SLIDE_S)
		ik.set_meta("release", rel)
		if ik.has_clip_hand and ik.reaching:
			var clip_palm: Vector3 = ik.clip_hand_world * ik.palm_local
			ik.target_world = _grip(-1.0 if who == "rich" else 1.0, hand).lerp(clip_palm, smoothstep(0.0, 1.0, rel))
		if rel >= 1.0:
			_ease_reach(ik, 0.0, delta)
		done = done and not ik.reaching
	return done

const REACH_EASE_S := 1.3
func _ease_reach(ik: Ep2ArmIK, to: float, delta: float) -> void:
	var lin: float = move_toward(float(ik.get_meta("reach_lin", 0.0)), to, delta / REACH_EASE_S)
	ik.set_meta("reach_lin", lin)
	ik.reach_weight = smoothstep(0.0, 1.0, lin)
	ik.reaching = ik.reach_weight > 0.001

## Degrees between where a man faces and the point (flat).
func _facing_off(folk: Ep2TownFolk, at: Vector3) -> float:
	var f: Vector3 = folk.global_basis.z
	var to: Vector3 = at - folk.global_position
	if Vector2(to.x, to.z).length() < 0.2:
		return 0.0
	return absf(rad_to_deg(Vector2(f.x, f.z).angle_to(Vector2(to.x, to.z))))

## G4: the lines start the frame both men hold the Shipment (voice_contact_at); Rich first, Utah LINE_GAP after Rich's line ends.
func _start_voice() -> void:
	if _voice_t >= 0.0 or _lines_said > 0:
		return
	_voice_t = 0.0
	voice_contact_at = _dock_t
	voice_rich_at = _dock_t
	_rich_says()
	_lines_said = 1
	if _rich_state in ["lift", "carry"]:
		lines_while_carrying += 1

func _tick_voice(delta: float) -> void:
	if _voice_t < 0.0:
		return
	_voice_t += delta
	if _lines_said == 1 and _voice_t >= _rich_len() + LINE_GAP:
		_hand_off_line(_rich_state == "talk")         # no Talk clip on a man carrying a crate: his arms stay on the bar
		voice_utah_at = _dock_t
		_lines_said = 2
		if _rich_state in ["lift", "carry"]:
			lines_while_carrying += 1

func _rich_len() -> float:
	return maxf(2.4, Ep2TownVoiceBank.seconds(RICH_LINE) + 0.3) if Ep2TownVoiceBank.LINES.has(RICH_LINE) else 3.4

func _hand_off_line(talk_clip: bool = true) -> void:
	var text: String = "Got her! Day-eighty-eight's in, Lil Blunt. Clean shooting up there."
	if _hud != null:
		var id: String = Ep2TownVoiceBank.id_for("utah", text)
		_hud.speech("UTAH: " + text, _line_len(), Ep2Speech.voiced(id))
		if id != "":
			_speak(id)
	if _utah != null and talk_clip:
		_utah.play_clip("Talk")

func _line_len() -> float:
	return maxf(2.5, Ep2TownVoiceBank.seconds(UTAH_LINE) + 0.4) if Ep2TownVoiceBank.LINES.has(UTAH_LINE) else 3.0

func _set_tabs_live(on: bool) -> void:
	var panel: Variant = _hud.get("_panel") if _hud != null else null
	if panel is Ep2WeaponSelector:
		(panel as Ep2WeaponSelector).shipment_live = on

## E at the marker when the run cannot start: the slice ends here and says what to bring (no free crate is ever spawned).
func start_rig(_payment: String = "") -> bool:
	if _beat == Beat.BLOCKED and _blocked_reason != "staging" and _flat(_player_pos).distance_to(_flat(MARKER)) < 8.0:
		_resolve({"end_session": true, "river_blocked": _blocked_reason, "companion": ""})
		return true
	if _ride != null and _ride.interact():
		return true
	return use_rope()

# --- read-outs (tests, the HUD, capture tools) --------------------------------------------------------------------------------

func is_launched() -> bool: return _launched
func get_gate() -> int: return _gate
func gates_passed() -> int: return _gates_passed
func crate_s() -> float: return _crate_s
func get_crate() -> Node3D: return _crate
func get_losses() -> int: return _losses
func get_downs() -> int: return _downs
func get_bears() -> Array: return _bears
func get_raiders() -> Array: return _raiders
func get_rafts() -> Array: return _rafts
func get_arrows() -> Array: return _arrows
func utah_visible() -> bool: return _utah != null and _utah.visible
func blocked_reason() -> String: return _blocked_reason
func board_progress() -> float: return _crate_board / BOARD_TIME

const COVER_EYE := 0.82                      # eye below the sandbag berm's crest
const COVER_EYE_RATE := 4.5                  # m/s the eye drops/rises
var _in_cover: bool = false
var _cover_rising: bool = false
var _cover_button: VirtualButton
var _rope_button: VirtualButton

# One ridge-only thumb verb, using the standard virtual control and the SAME C/Ctrl cover toggle.
# Above the look pad (60), hidden immediately on pause/transition and when away from sandbags.
func _build_cover_touch() -> void:
	if _cover_button != null: return
	var layer := CanvasLayer.new()
	layer.name = "RidgeCoverTouch"
	layer.layer = 61
	add_child(layer)
	_cover_button = VirtualButton.new()
	_cover_button.name = "Cover"
	_cover_button.anchor_corner = VirtualControl.ScreenAnchor.TOP_CENTER
	_cover_button.offset_dp = Vector2(0, 100)
	_cover_button.radius_dp = 28
	_cover_button.hit_pad_dp = 8
	_cover_button.glyph = VirtualButton.Glyph.COVER
	_cover_button.role = &"grab"
	_cover_button.hide()
	layer.add_child(_cover_button)
	_cover_button.activated.connect(toggle_cover)
	_rope_button = VirtualButton.new()
	_rope_button.name = "Rope"
	_rope_button.anchor_corner = VirtualControl.ScreenAnchor.TOP_CENTER
	_rope_button.offset_dp = Vector2(84, 100)
	_rope_button.radius_dp = 28
	_rope_button.hit_pad_dp = 8
	_rope_button.glyph = VirtualButton.Glyph.GRAB
	_rope_button.role = &"grab"
	_rope_button.hide()
	layer.add_child(_rope_button)
	_rope_button.activated.connect(use_rope)
	StateMachine.state_changed.connect(_on_cover_state_changed)

func _on_cover_state_changed(_from: String, _to: String) -> void:
	_sync_cover_touch()

func _sync_cover_touch() -> void:
	if _cover_button == null: return
	_cover_button.visible = not TouchUi.keys_shown() and StateMachine.is_playing() and has_player_control() and at_barrack()
	if _cover_button.visible:
		_cover_button.apply_layout(TouchUi.metrics(), 1.0)
		_cover_button.set_cue(_in_cover)
	_rope_button.visible = _cover_button.visible and (rope_out() or can_throw_rope())
	if _rope_button.visible:
		_rope_button.apply_layout(TouchUi.metrics(), 1.0)
		_rope_button.set_cue(rope_out())

func in_cover() -> bool:
	return _in_cover

## True when he stands on one of the overlooks (the only places with a barrack to get behind).
func at_barrack() -> bool:
	if not _barracks.is_empty():
		return in_barrack()
	for o in OVERLOOKS:
		if _flat(_player_pos).distance_to(_flat(o)) <= OVERLOOK_R and absf(_player_pos.y - o.y) < 1.5:
			return true
	return false

## Ep2SessionRoot's C / Ctrl. Returns the new cover state.
func toggle_cover() -> bool:
	if not _in_cover and (not has_player_control() or not at_barrack() or (_ride != null and _ride.riding())):
		return false
	_set_cover(not _in_cover)
	return _in_cover

func take_cover() -> void:
	if has_player_control() and at_barrack() and not (_ride != null and _ride.riding()):
		_set_cover(true)

func leave_cover() -> void:
	_set_cover(false)

func _set_cover(on: bool) -> void:
	if on == _in_cover:
		return
	_in_cover = on
	AudioManager.sfx_at(&"cover_enter" if on else &"cover_exit", _player_pos + Vector3(0, 0.6, 0), self)   # P3-D
	if _hud != null:
		_hud.toast(("IN COVER · R TO RELOAD · C TO AIM OVER THE BAGS" if TouchUi.keys_shown() else "IN COVER") if on else "UP OVER THE BAGS", 1.4)

## R in cover: the reload is heard close, under the sandbags (P3-D).
func reload() -> bool:
	if holding_rope():
		return false
	var ok: bool = super.reload()
	if ok and _in_cover:
		AudioManager.sfx_at(&"rifle_reload_close", _player_pos + Vector3(0, 0.5, 0), self)
	return ok

## A click while ducked stands him up instead of firing into the sandbags.
func shoot() -> bool:
	_stop_dock_view()
	if _ride != null and _ride.hauling():
		return _ride.heave()
	if holding_rope():
		return use_rope() if rope_out() else false           # his trigger hand is on the rope: the same press throws and pulls
	if _in_cover:
		_set_cover(false)
		return false
	return super.shoot()

func _tick_cover(delta: float) -> void:
	_sync_cover_touch()
	_sync_cover_prompt()
	if _in_cover and not at_barrack():
		_set_cover(false)
	if _in_cover:
		eye_height = move_toward(eye_height, COVER_EYE, COVER_EYE_RATE * delta)
		_cover_rising = true
	elif _cover_rising:                          # pop up briskly; any other eye change keeps the room's own slow return
		eye_height = move_toward(eye_height, FPS_EYE_HEIGHT, COVER_EYE_RATE * delta)
		_cover_rising = eye_height < FPS_EYE_HEIGHT

var _cover_prompt_on: bool = false

## TAKE COVER [C] while he stands inside a barrack (the phone lights its COVER button instead); UP [C] while ducked.
func _sync_cover_prompt() -> void:
	if _hud == null:
		return
	var text: String = ""
	if has_player_control() and at_barrack() and TouchUi.keys_shown():
		text = "UP OVER THE BAGS [C]" if _in_cover else "TAKE COVER [C]"
		if rope_fast():
			text = "HEAVE [E]"
		elif rope_out():
			text = "THROW [E]"
		elif can_throw_rope():
			text = "TAKE THE ROPE [E]"
	if _ride != null and _ride.prompt() != "":
		text = _ride.prompt()
	if text != "" or _cover_prompt_on:
		_hud.set_search_prompt(text)
	_cover_prompt_on = text != ""

func get_handoff() -> Dictionary:
	var result: Dictionary = super.get_handoff()
	if _beat == Beat.DONE:
		result["after_day88"] = true
		# the lake goes on from exactly here: the same point on Logan's path, the same way he is looking (both rooms share the yaw)
		result["lake_player"] = Vector3(_player_pos.x - LAKE_OFFSET.x, _player_pos.y - LAKE_OFFSET.y, _player_pos.z - LAKE_OFFSET.z)
		result["lake_yaw"] = _look_yaw
		result["lake_pitch"] = _look_pitch
		if _ride != null and _ride.riding():
			result["board_ride"] = _ride.ride.carry(LAKE_OFFSET)
	return result
