class_name WoodsQuadChamber
extends Ep2Interlude

enum Beat { SNEAK, REVEAL, MOUNT, RIDE, DROPOFF, DONE }

const BLOOD_FX = preload("res://src/episode2/fx/ep2_blood_fx.gd")
const MUSIC := "res://src/assets/music/ep2_deep_mining3_quad.ogg"
const TOWN_MUSIC := "res://src/episode2/extras/music/ep2_theme_town.mp3"
const QUAD_MUSIC_FADE := 5.0                       # the lift song -> Deep Mining 3 on mounting (equal power, Ep2SectionMusic)
const TOWN_MUSIC_FADE := 12.0                     # a long equal-power blend (AudioManager.crossfade_music), done before the stables
const TOWN_MUSIC_AFTER_TREES := 30.0              # metres past the last pines (FOREST_END_Z) before the town theme starts to come in
const QUAD_LOOP := "res://src/assets/sounds/ep2_quad_loop.mp3"

# --- layout (metres; flat ground, +z is "deeper into the wood") ---
const SPAWN := Vector3(0.0, 0.0, 2.0)
const BULL_START := Vector3(0.35, 0.0, 4.0)           # on the boards, inside the rails (he stood at x 1.6 - outside the right rail)
const EXIT_BRIDGE_RAIL_X := 1.12
const EXIT_BRIDGE_Z0 := 4.0
const EXIT_BRIDGE_END_Z := 16.0
const BRIDGE_RAIL_CLEAR := 0.32                      # Lil Blunt's body (0.3) + half the rail: how close he may come to the timber
const BULL_BRIDGE_LANE := 0.55                       # Inferno's centre stays this far from the middle on the boards (his bulk clears the rails)
## The trail Inferno leads along while they sneak: ~230 m through the near wood, past the scouts.
const SNEAK_TRAIL: Array = [Vector2(0.0, 4.0), Vector2(1.0, 17.0), Vector2(-2.5, 30.0), Vector2(-1.5, 45.0), Vector2(4.0, 62.0),
	Vector2(8.0, 80.0), Vector2(5.0, 98.0), Vector2(-3.0, 114.0), Vector2(-8.0, 130.0), Vector2(-6.0, 146.0), Vector2(0.0, 162.0),
	Vector2(4.0, 178.0), Vector2(2.0, 194.0), Vector2(-4.0, 206.0), Vector2(-7.0, 214.0)]
const QUAD_POS := Vector3(-11.5, 0.0, 219.0)        # hidden in the thicket beside the end of the trail
const QUAD_YAW := 0.0                              # nose toward +z
## The thicket round the hide, QUAD_POS-relative [x, z, height]: rooted firs on the sides nobody works or rides through.
const HIDE_FIRS: Array = [Vector3(-3.3, 0.9, 5.4), Vector3(-3.6, -1.6, 6.6), Vector3(-5.3, -0.2, 8.0), Vector3(-2.7, 3.7, 4.6),
	Vector3(-4.9, 2.6, 7.2), Vector3(-4.6, -4.3, 5.0), Vector3(-1.3, 6.0, 5.8), Vector3(8.7, -0.4, 5.2), Vector3(9.6, 4.6, 6.8)]
const HIDE_FERNS: Array = [Vector3(-2.3, -2.4, 1.0), Vector3(-2.2, 2.2, 1.2), Vector3(-1.9, 0.2, 0.9), Vector3(-3.4, -3.2, 1.3),
	Vector3(-0.9, 3.1, 1.1), Vector3(0.5, 3.9, 0.9), Vector3(7.6, 1.6, 1.1), Vector3(7.7, -2.6, 1.3), Vector3(-5.8, -2.4, 1.4),
	Vector3(-4.2, 4.6, 1.3), Vector3(7.4, 6.2, 1.2), Vector3(-1.9, -3.8, 0.8), Vector3(-6.4, 1.6, 1.2)]
const RIDE_TRAIL := Ep2SharedFacts.RIDE_TRAIL
const RIDE_SPEED := 12.5                            # the straights
const RIDE_BEND_SPEED := 7.5                        # Inferno brakes into the bends
const QUAD_MODEL := Ep2SharedFacts.QUAD_MODEL
const QUAD_WHEEL_R := Ep2SharedFacts.QUAD_WHEEL_R
const SEAT_TOP := 1.43                              # the rack deck (Lil Blunt kneels on it)
const SEAT_TOP_DRIVER := Ep2SharedFacts.SEAT_TOP_DRIVER
## Inferno rides SEATED (his Chair_Sit_Idle_M clip frozen at 4 s); Lil Blunt kneels on the rear of the seat / rack, eye just above
## Inferno's head, so he sees the road over him and the rack hoop is his rest (tools/ep2_shots/rider_probe.gd printed these numbers).
const BULL_SIT_CLIP := Ep2SharedFacts.BULL_SIT_CLIP
const BULL_SIT_AT := 4.0
const BULL_HIPS := Ep2SharedFacts.BULL_HIPS
const BULL_SEAT_F := Ep2SharedFacts.BULL_SEAT_F
const GRIP_F := 0.52
const GRIP_U := 1.74
const GRIP_X := 0.56
const BACK_F := -1.45                               # Lil Blunt's spot on the rear of the seat / rack
const BACK_SIDE := 0.30                             # ...a little to the right of the centreline: he looks past Inferno's shoulder, not into his back
const BACK_EYE := 1.95                              # elevated passenger stance clears Inferno's pack for shooting
const BULL_LEAN := 0.55                             # Inferno leans onto the grips (the seated clip alone sits him upright against a chair back)
const BULL_GRIPS_IK := false                      # Inferno's hands are NOT dragged to the grips: the skinned elbow cannot take the IK (tears / goes invisible)
const PICKET_ROAD_LEN := 775.0                    # the road pickets' `at` is a fraction of the WOODS road (the desert part has no bears)
const FOREST_END_Z := 960.0
const DESERT_FULL_Z := 1080.0                      # the light is fully gold-rush country from here (graded by road distance)
const WORLD_END_Z := 1760.0
const HEARING := 19.0                              # a RUNNING Lil Blunt is heard inside this radius (x the bear's ears)
const WALK_NOISE := 4.0                            # ...a walking one only this close
const SHOT_HEARING := 46.0                         # a Winchester shot carries far further than boots on gravel
const ENGINE_HEARING := 70.0                       # the quad's engine: every bear inside this turns to it ...
const ENGINE_ALARM := 40.0                         # ... and inside this (with a clear line) knows it is the enemy
const SEAT_SIDE := 0.55                            # the back seat is wide: he sits to the right of Inferno's axis and sees the road past his shoulder
const CART_MODEL := "res://src/episode2/assets/town/donkey_cart.glb"
const CART_S0 := 868.0                              # where the farmer's donkey cart stands on the road (arc length; the desert, past the last pines)
const CART_SPEED := 2.4                             # ... and how fast it plods toward town (m/s)
const CART_LATERAL := 3.1                           # it keeps to the right of the road; the quad passes on the left
const CART_SCALE := 3.8                             # original fused fallback only; new articulated parts are authored in metres
const BULL_AHEAD := ["vo_bull_ahead1", "vo_bull_ahead2", "vo_bull_ahead3"]      # Lil Blunt is scouting on ahead
const BULL_WAIT := ["vo_bull_wait1", "vo_bull_wait2"]                           # Lil Blunt lags: a look back, a word
const BULL_EASY := ["vo_bull_woods_sneak", "vo_bull_sneak2", "vo_bull_sneak3"]  # the rare murmur while they walk
const BULL_QUIET := ["vo_bull_woods_quiet", "vo_bull_quiet2"]                   # he ran, a bear heard
const BULL_SHOT := "vo_bull_woods_shot"                                         # Lil Blunt fired: a warning that names no gun
const BULL_SHOT_BY_GUN := {Ep2ArmoryState.WIN: "woods_bull_shot_winchester", Ep2ArmoryState.REM: "woods_bull_shot_remington"}
const BULL_COVER := ["vo_bull_cover1", "vo_bull_cover2", "vo_bull_cover3"]      # Lil Blunt is in trouble: Inferno fires
const HEALTH_MAX := 3                              # the story's 3-heart cap (no second health system)
const BEAR_ACTIVE_R := 180.0                       # bears further than this sleep in the engine (hidden, not processed). Past SHOT_REACH: a bear
var shot_line := Ep2ShotLine.new()
const SHOT_REACH := 170.0                          # a round's reach in the wood (and the HUD sight's)
const BEAR_CRY_R := 200.0                          # a wounded bear's cry carries past the rifle's reach: a hit is heard wherever it lands
const ARROW_SPEED := 40.0
const ARCHERS_AT_ONCE := 2                         # the active-attack budget: at most this many bows drawn on him at a time
const VM_KEY_ENERGY := Ep2SharedFacts.VM_KEY_ENERGY

const SCOUTS: Array = [
	{"name": "Twitch", "role": "brawler", "routine": "patrol", "pos": Vector2(33.0, 50.0),
		"route": [Vector2(33.0, 50.0), Vector2(34.0, 78.0), Vector2(30.0, 100.0)], "sight": 22.0, "fov": 120.0, "eyes": 1.0,
		"ears": 1.6, "react": 0.6, "walk": 1.25, "run": 4.4, "pause": 1.5, "hp": 2, "height": 2.0, "pitch": 1.15,
		"intro": "vo_bull_scout_twitch", "intro_at": 3},
	{"name": "Professor Barnaby", "role": "brawler", "routine": "read", "pos": Vector2(-16.0, 99.0), "face": -1.75,
		"sight": 18.0, "fov": 100.0, "eyes": 0.8, "ears": 0.9, "react": 1.6, "walk": 0.95, "run": 3.4, "hp": 2, "height": 2.3,
		"pitch": 0.9, "intro": "vo_bull_scout_barnaby", "intro_at": 5},
	{"name": "Old Moss", "role": "brawler", "routine": "sleep", "pos": Vector2(15.0, 131.0), "face": 1.2,
		"sight": 20.0, "fov": 110.0, "ears": 1.0, "react": 1.4, "walk": 0.9, "run": 3.2, "hp": 3, "height": 2.5, "pitch": 0.75,
		"intro": "vo_bull_scout_moss", "intro_at": 7},
	{"name": "Mumbles", "role": "brawler", "routine": "roam", "pos": Vector2(-31.0, 160.0), "roam_r": 7.0, "stomp": 0.4, "nose": 1.3,
		"sight": 20.0, "fov": 110.0, "ears": 1.0, "react": 1.0, "walk": 0.85, "run": 3.8, "hp": 2, "height": 2.2, "pitch": 0.85,
		"intro": "vo_bull_scout_mumbles", "intro_at": 9},
	{"name": "Hattie", "role": "archer", "routine": "watch", "pos": Vector2(26.0, 197.0), "face": 0.6, "sweep": 0.6,
		"sight": 34.0, "fov": 100.0, "eyes": 1.4, "ears": 1.1, "react": 0.8, "hp": 1, "arrows": 8, "range": 40.0, "reload": 2.0,
		"height": 2.05, "pitch": 1.1, "intro": "vo_bull_scout_hattie", "intro_at": 11},
	{"name": "Sniffer", "role": "brawler", "routine": "patrol", "pos": Vector2(-31.0, 204.0),
		"route": [Vector2(-31.0, 204.0), Vector2(-35.0, 234.0)], "sight": 20.0, "fov": 110.0, "ears": 1.3, "nose": 1.8, "react": 0.9,
		"walk": 1.0, "run": 4.0, "pause": 3.0, "hp": 2, "height": 2.15, "pitch": 1.0},
]
## THE ROAD PICKETS: `at` = fraction of the ride, `lat` = metres right (+) / left (-) of the road. They wake to the engine.
const ROAD_BEARS: Array = [
	{"name": "Brutus", "role": "brawler", "routine": "road", "at": 0.12, "lat": 7.0, "sight": 26.0, "react": 0.7, "run": 4.6, "hp": 2, "height": 2.4, "pitch": 0.8},
	{"name": "Pip", "role": "archer", "routine": "watch", "at": 0.15, "lat": -16.0, "sweep": 0.5, "sight": 32.0, "eyes": 1.2, "react": 0.9, "hp": 1, "arrows": 6, "range": 38.0, "reload": 2.4, "height": 1.95, "pitch": 1.2},
	{"name": "Fletch", "role": "archer", "routine": "watch", "at": 0.27, "lat": 17.0, "sweep": 0.4, "sight": 34.0, "react": 0.6, "hp": 1, "arrows": 8, "range": 40.0, "reload": 1.7, "height": 2.0, "pitch": 1.1},
	{"name": "Big Tess", "role": "archer", "routine": "road", "at": 0.30, "lat": -19.0, "sight": 34.0, "react": 1.1, "hp": 2, "arrows": 6, "range": 42.0, "reload": 2.8, "height": 2.45, "pitch": 0.85},
	{"name": "Rumble", "role": "brawler", "routine": "sleep", "at": 0.42, "lat": 10.0, "react": 1.2, "run": 4.2, "hp": 2, "height": 2.3, "pitch": 0.8},
	{"name": "Grizz", "role": "brawler", "routine": "read", "at": 0.44, "lat": 12.5, "react": 1.4, "run": 4.4, "hp": 3, "height": 2.4, "pitch": 0.7},
	{"name": "Sarge", "role": "archer", "routine": "watch", "at": 0.56, "lat": -15.0, "sweep": 0.5, "sight": 34.0, "react": 0.7, "hp": 2, "arrows": 8, "range": 40.0, "reload": 2.1, "height": 2.3, "pitch": 0.9},
	{"name": "Biscuit", "role": "brawler", "routine": "roam", "at": 0.58, "lat": 9.0, "roam_r": 5.0, "react": 0.9, "run": 4.8, "hp": 1, "height": 1.9, "pitch": 1.25},
	{"name": "Quill", "role": "archer", "routine": "watch", "at": 0.70, "lat": 16.0, "sweep": 0.6, "sight": 34.0, "react": 0.8, "hp": 1, "arrows": 6, "range": 40.0, "reload": 2.2, "height": 2.0, "pitch": 1.15},
	{"name": "Thorn", "role": "archer", "routine": "watch", "at": 0.72, "lat": -17.0, "sweep": 0.6, "sight": 34.0, "react": 0.8, "hp": 1, "arrows": 6, "range": 40.0, "reload": 2.2, "height": 2.05, "pitch": 1.05},
	{"name": "Moose", "role": "brawler", "routine": "road", "at": 0.74, "lat": 6.5, "react": 0.8, "run": 4.4, "hp": 3, "height": 2.65, "pitch": 0.65},
	{"name": "Gnasher", "role": "brawler", "routine": "road", "at": 0.85, "lat": -6.5, "react": 0.6, "run": 4.8, "hp": 2, "height": 2.3, "pitch": 0.85},
	{"name": "Wren", "role": "archer", "routine": "watch", "at": 0.87, "lat": 19.0, "sweep": 0.5, "sight": 36.0, "react": 0.7, "hp": 1, "arrows": 8, "range": 42.0, "reload": 1.9, "height": 1.95, "pitch": 1.2},
	# Three canopy set-pieces between ground pickets; append to preserve existing corpse IDs.
	{"name": "Bough", "role": "brawler", "routine": "tree_jump", "at": 0.22, "lat": -4.0, "hp": 1, "height": 2.2},
	{"name": "Needle", "role": "brawler", "routine": "tree_jump", "at": 0.50, "lat": 4.0, "hp": 1, "height": 2.2},
	{"name": "Canopy", "role": "brawler", "routine": "tree_jump", "at": 0.79, "lat": -4.0, "hp": 1, "height": 2.2},
]
const TREE_JUMPERS_AT_ONCE := 1
const TREE_WARNING_TIME := 1.2
const TREE_FLIGHT_TIME := 1.15

const FOREST_KIT := "res://src/episode2/assets/woods/forest_kit.glb"
const BARK_TEX := "res://src/episode2/assets/woods/tex_woods_bark.jpg"
const BARK_NORMAL := "res://src/episode2/assets/woods/tex_woods_bark_n.png"     # derived from the bark still (tools: see skill ep2-set-piece-forge)
const FLOOR_TEX := "res://src/episode2/assets/woods/tex_woods_floor.jpg"
const BRANCH_TEX := "res://src/episode2/assets/woods/tex_woods_branch.png"
const FERN_TEX := "res://src/episode2/assets/woods/tex_woods_fern.png"
const ROCK_MODEL := "res://src/episode2/assets/woods/woods_rock.glb"
const BEAR_ARCHER_MODEL := "res://src/episode2/assets/mine_bear_archer.glb"
const EXIT_KIT_MODEL := "res://src/episode2/assets/mine_lift/mine_lift_kit.glb"
const EXIT_PLANK_TEX := "res://src/episode2/assets/mine_lift/tex_lift_planks.jpg"
const EXIT_IRON_TEX := "res://src/episode2/assets/mine_lift/tex_lift_rust_iron.jpg"
const FOLIAGE_SHADER := "res://src/episode2/art/ep2_foliage_wind.gdshader"
const GIANT_SPACING := 10.5
const CHUNK_Z := 60.0
const FOREST_Z0 := -16.0
## The rock hill the adit is cut into (see _build_mine_hut): nothing is planted inside it.
const HILL_HALF_X := 9.2
const HILL_FACE_Z := 2.6
## The quad road ribbon is 4.6 m wide, the sneak trail 2.2 m; a rock or snag keeps this much more off either.
const ROAD_HALF := 2.3
const TRAIL_HALF := 1.1
const OBSTACLE_ROAD_CLEAR := 0.6
## Rocks and fallen snags, solid for Lil Blunt (built with the forest chunks).
var _obstacles := Ep2GroundObstacles.new()
var _sneak_pts := PackedVector3Array()
var _road_corridor: Dictionary = {}                  # Ep2GroundObstacles.corridor() of the quad road / the sneak trail
var _trail_corridor: Dictionary = {}
const FOREST_HALF_W := 70.0                          # the wood runs this far either side of the trail / road
const TREE_CELL := 8.0                               # spatial grid for trunk collision, sight lines and bullets

var _kit_meshes: Dictionary = {}                     # piece name -> Mesh (Trunk, Crown, Fern, Snag)
var _bark_mat: StandardMaterial3D = null
var _crown_mat: ShaderMaterial = null
var _fern_mat: ShaderMaterial = null
var _rock_mesh: Mesh = null
var _wildlife: Ep2Wildlife = null
var _people: Ep2TownPeople = null                   # the townsfolk: already living in their town while the quad rolls in
var _protected_trace := Ep2TownLaw.new()
var _stable_yard: Ep2StableYard = null
var _stable_prompt_shown: bool = false
signal stable_voice_requested(line_id: String, voice_id: String)
signal stable_captioned(who: String, text: String)
## The cliff or the wolves ended the attempt on foot: he starts again at the bottom of the mine elevator.
signal lift_restart_requested
var rim: Ep2WoodsRim = null
var wolves: Ep2WolfPack = null
var wolf_wood: Ep2WolfWood = null
const BODY_R_WALL := 0.4                             # his eye never gets inside the headhouse stone
const WOLF_AUDIO := "res://src/episode2/extras/audio/wolves/%s.wav"
const CLIFF_YELL_Y := -2.0
const BULL_RESUME := Ep2SharedFacts.BULL_RESUME
var story_open: bool = false                        # the walk is under way: coming back up the elevator goes on with it
var _restart_at_lift: bool = false
var _falling: bool = false
var _exit_kit: Node3D = null                          # the mine-lift walkway kit, for the mine exit + bridge
var light_grade: String = "golden"
var _ground_mat: StandardMaterial3D = null
var _leaf_mats: Array = []
var _trees: Array = []                              # [Vector2 position, radius, height] for trunk collision
var _tree_grid: Dictionary = {}                     # Vector2i cell -> Array of the same entries
var _clearings: Array = []                          # [Vector2 a, Vector2 b, radius]: bears' beats (no trunk grows there)
var _quad: Node3D = null
var _quad_wheels: Array = []
var _quad_modelled: bool = false
var _quad_light: SpotLight3D = null
var _hide: Ep2QuadCamouflage = null
var _reveal_t: float = -1.0                         # seconds since his fist began to pull the net (-1: it still lies on the quad)
var _riding: bool = false
## M1 (FIX THE SHIT 7): how Inferno sits the quad on this ride - ALERT (the fold, low behind the bars) while bears hold the road,
## CRUISE (sat up) once it is clear (`_road_clear_for_cruise`). One way: a quad that has left the last picket does not get caught.
var quad_posture: int = Ep2TownQuad.QuadPosture.ALERT
## The ride past which Inferno has called the road clear (the same mark as his "clear" line); live alert road bears within
## CRUISE_BEAR_M still keep him down.
const CRUISE_BEAR_M := 45.0
var _ride_pts: PackedVector3Array = PackedVector3Array()
var _ride_len: PackedFloat32Array = PackedFloat32Array()
var _ride_s: float = 0.0
var _ride_total: float = 0.0
var _ride_speed: float = 0.0
var _ride_done: bool = false
var _town_music_started: bool = false
var _quad_yaw: float = 0.0
var _engine: AudioStreamPlayer = null
var _sneak_i: int = 0
var _bull_waiting: bool = false
var _bull_chat_cd: float = 14.0                      # seconds before Inferno may say another unprompted line (long + random: no nagging)
var _bull_wait_t: float = 0.0                        # how long he has stood looking back this time
var _bull_wait_lock: float = 0.0                     # after a wait he strolls on for a while before he will wait again
var _bull_pace: float = 0.0
var _line_idx: Dictionary = {}                       # pool key -> next line (rotates, never the same one twice running)
var _sneak_arc: PackedFloat32Array = PackedFloat32Array()
var _cart: Node3D = null
var _cart_external: bool = false
var _cart_s: float = CART_S0
var _cart_warned: bool = false
var _cart_state: int = 0                             # 0 ahead, 1 approached (slowing), 2 greeted, 3 passed
var _bull_ride_cd: float = 0.0
var _bull_ride_shots: int = 0
var _warn_cd: float = 0.0
var _stay_cd: float = 0.0
var _bark_cd: float = 0.0
var _noise_hits: int = 0
var _quad_yaw_prev: float = 0.0
var _desert_k: float = -1.0                          # 0 woods light .. 1 gold-rush desert light (by the quad's z)
var _town_col: Dictionary = {}                        # Ep2GoldTown walls / props for walking in the street
var _rideoff: Dictionary = {}                         # Bull riding away down the street after the drop-off
var _dropoff_done: bool = false

# --- the living wood -----------------------------------------------------------------------------------------------
var _bears_root: Node3D = null
var _bears: Array = []                              # Ep2BearBrain (every bear: scouts, road pickets, camp)
var _specs: Array = []                              # resolved spawn specs (positions, faces, group)
var _spawned: int = 0
var _sense_acc: float = 0.0
var _engine_acc: float = 0.0
var _step_acc: float = 0.0
const RUSTLE_WALK_M := 6.0                          # a walk through the ferns is heard this far (x the bear's ears)...
const RUSTLE_RUN_M := 17.0                          # ...a run through them this far
const RUSTLE_FERN_R := 0.5                          # the dense core of a fern card at scale 1 (forest_kit Fern: 1.4 x 1.2 m)
## The breeze in the wood (the way the air moves): his scent drifts this way to any bear downwind (Ep2BearBrain.smell).
const WIND_DIR := Vector3(-0.6, 0.0, 0.8)
var _fern_cells: Dictionary = {}                    # Vector2i (4 m cells) -> Array of [x, z, radius, multimesh, index]
var _rustle_cd: float = 0.0
var _in_fern: bool = false
var _rustles: int = 0
var _last_rustle_m: float = 0.0                     # how far the last rustle carried (tests read it)
var _fern_shakes: Array = []                        # [multimesh, index, base transform, t, strength]
var _intro_done: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _health: int = HEALTH_MAX
var _invuln: float = 0.0
var _failing: bool = false
var _fail_t: float = 0.0
var _retry_line_pending: bool = false
var _attempt: int = 0
var _ammo_snapshot: Array = []
var _armory_snapshot: Dictionary = {}
var _player_vel: Vector3 = Vector3.ZERO
var _prev_player: Vector3 = Vector3.ZERO
var _player_arrows: Array = []
var _arrows: Array = []                             # Dictionary per arrow in flight / stuck
var _arrows_loosed: int = 0
var _arrow_hits: int = 0
var _kills: int = 0
var _alerts: int = 0
var _bull_alarm: bool = false
var _bull_calm_t: float = 0.0
var _bull_fire_cd: float = 0.0
var _bull_shots: int = 0
var _bull_kills: int = 0                      # bears that Inferno dropped
var _flashes: Array = []                            # [Node3D, seconds left]
var _glide: Dictionary = {}                          # the player's eye moving onto / off the quad
var _bull_swing: Dictionary = {}                     # Inferno swinging onto / off the saddle
var _road_lines: Dictionary = {}
var _sounds: Dictionary = {}
## Tests only: a run through the whole chamber that must not end on the way (the fight itself is tested separately).
var debug_invulnerable: bool = false


func _init() -> void:
	title_card = "THE BEAR WOODS"
	music_path = ""                                  # the lift's song carries on until the quad starts (Deep Mining 3 begins at MOUNT)
	walk_speed = 2.3                                 # a sneak: walking IS the stealth
	viewmodel_exposure = 0.82                        # open daylight: the rifle's metal would read cream
	camera_min = Vector3(-200.0, 0.4, -30.0)
	camera_max = Vector3(200.0, 60.0, 1120.0)


func _chamber_id() -> String:
	return "woods_quad"


func _beat_label(b: int) -> String:
	return Beat.keys()[clampi(b, 0, Beat.size() - 1)]


# --- the set ----------------------------------------------------------------------------------------------------------

func _build_room() -> void:
	for step in _build_steps():
		(step as Callable).call()


func _gun_in_the_sun() -> bool:
	return true

## The wood in slices (each a few ms), so it can be built behind the mine lift while the cage is still rising (no blackout at
## the surface): the road first (the wood keeps clear of it), then 60 m slices of forest, the set pieces, and the bears a few at a time.
func _build_steps() -> Array:
	var steps: Array = [_step_light_mats, _load_forest_kit, _step_ground, _build_ride_path, _resolve_specs, _build_trails]
	for i in _forest_chunk_count():
		steps.append(Callable(self, "_build_forest_chunk").bind(i))
	steps.append(_build_forest_wings)
	for i in Ep2WolfWood.slices():
		steps.append(Callable(self, "_grow_wolf_wood").bind(i))
	steps.append_array([_build_sun_shafts, _build_mine_hut, _build_rim, _build_quad, _build_cover, _build_desert, _build_lake_glimpse])
	if not world_backdrop:
		_town_col = {}
		steps.append_array(Ep2GoldTown.build_steps(_visuals, true, true, _town_col))
		steps.append_array([_build_town_set, _build_town_space, _begin_crowd])
		for index in Ep2TownPeople.ROSTER.size():
			steps.append(_add_town_person.bind(index))
		steps.append_array([_finish_crowd, _build_cart])
	var n: int = SCOUTS.size() + ROAD_BEARS.size()
	for k in n:
		steps.append(Callable(self, "_spawn_batch").bind(k, 1))
	steps.append(_step_bull)
	steps.append(func(): await Ep2Slice.warm(Ep2Raven.MODEL))
	steps.append(_build_wildlife)
	steps.append(_prepare_engine)
	# StableYard.step runs even at the mine exit. Build its distant garden one plant
	# per budgeted step here so the first footsteps never load the grove and trees.
	if not world_backdrop:
		for i in Ep2BudPatch.PLANTS.size():
			steps.append(_prepare_stable_plant)
	return steps


## The first views of the wood (the adit mouth, both sides, up into the canopy, down the trail, the first scout) for the GPU warm-up.
func _warm_views() -> Array:
	var eye: Vector3 = SPAWN + Vector3(0.0, 1.55, 0.0)
	var to_scout: Vector3 = Vector3(33.0, 1.2, 55.0) - (eye + Vector3(0.0, 0.0, 14.0))
	return [{"eye": eye, "yaw": 0.0, "pitch": -0.04}, {"eye": eye, "yaw": 0.8, "pitch": -0.05}, {"eye": eye, "yaw": -0.8, "pitch": -0.05},
		{"eye": eye, "yaw": 0.0, "pitch": 0.5}, {"eye": eye + Vector3(0.0, 0.0, 14.0), "yaw": 0.0, "pitch": -0.1},
		{"eye": eye + Vector3(0.0, 0.0, 14.0), "yaw": atan2(to_scout.x, to_scout.z), "pitch": -0.05}]


## Build just the mine-facing landscape using exactly the gameplay builders.
## Used by the lift so its window is the place the player walks into.
func build_surface_vista() -> Node3D:
	Ep2Slice.hold()
	grow_surface_vista()
	Ep2Slice.release()
	return _visuals


## `build_surface_vista`, pausing between its parts; the finished landscape is `_visuals`.
func grow_surface_vista() -> void:
	_visuals = Node3D.new()
	_env_node = WorldEnvironment.new()
	add_child(_env_node)
	_sun = DirectionalLight3D.new()
	add_child(_sun)
	_step_light_mats()
	await Ep2Slice.warm(FOREST_KIT)
	_load_forest_kit()
	if Ep2Slice.due(): await Ep2Slice.next()
	_step_ground(4.0)  # The surface floor begins outside the mine mouth, never across the lift shaft.
	_build_ride_path()
	_resolve_specs()
	_build_trails()
	_visuals.get_node("LiftPad").free()  # This gameplay spawn pad would overlap the cage in the preview.
	for i in 3:
		if Ep2Slice.due(): await Ep2Slice.next()
		_build_forest_chunk(i)
	for i in 8:                               # as far down the trail as the mine mouth shows
		if Ep2Slice.due(): await Ep2Slice.next()
		_grow_wolf_wood(i)
	if Ep2Slice.due(): await Ep2Slice.next()
	_build_exit_bridge()
	if _exit_kit != null:
		_exit_kit.free()
		_exit_kit = null


func _step_bull() -> void:
	await Ep2Slice.warm(SmeltingFacilityChamber.BULL_RIG_MODEL)
	if _bull == null:      # Inferno is built (and his shaders warmed) in the background too, not at the cut
		_bull = _build_bull(BULL_START, 0.0)


func _step_light_mats() -> void:
	_apply_light()
	_leaf_mats = [_plain(Color(0.13, 0.31, 0.12), 0.95), _plain(Color(0.19, 0.39, 0.14), 0.95), _plain(Color(0.10, 0.25, 0.10), 0.95),
		_plain(Color(0.27, 0.42, 0.12), 0.95)]


func _step_ground(z_start: float = Ep2WoodsRim.FLOOR_Z) -> void:
	# the forest floor: moss, needles and twigs (Muapi seamless still), world-tiled every 3.5 m - now under a 1 km wood
	_ground_mat = _tex(FLOOR_TEX, Color(0.82, 0.84, 0.76), 0.28) if ResourceLoader.exists(FLOOR_TEX) else _tex(GRAVEL_TEX, Color(0.38, 0.42, 0.25), 0.35)
	_ground_mat.uv1_world_triplanar = true
	_ground_mat.roughness = 0.95
	var z1: float = FOREST_END_Z + 30.0
	var floor_mesh := _box(Vector3(440.0, 0.5, z1 - z_start), Vector3(0.0, -0.25, (z1 + z_start) * 0.5), _ground_mat)
	floor_mesh.name = "ForestFloor"
	# the desert floor from the last pines to beyond the town (a hair lower: the forest floor wins where they overlap)
	var dg := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400.0, WORLD_END_Z - FOREST_END_Z + 520.0)
	dg.mesh = pm
	dg.material_override = Ep2GoldTown.desert_ground_mat()
	dg.position = Vector3(0.0, -0.012, (FOREST_END_Z - 80.0 + WORLD_END_Z + 440.0) * 0.5)
	dg.name = "DesertFloor"
	_visuals.add_child(dg)


func _apply_light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.56, 0.68, 0.80)
	psm.sky_horizon_color = Color(0.62, 0.68, 0.60)
	psm.sky_energy_multiplier = 1.6
	psm.ground_horizon_color = Color(0.34, 0.38, 0.30)
	psm.ground_bottom_color = Color(0.14, 0.16, 0.12)
	psm.sun_angle_max = 18.0
	sky.sky_material = psm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.54, 0.57, 0.50)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.56, 0.58, 0.54)
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.25
	env.fog_density = 0.0095                     # a touch denser than the 300 m wood: the far slices fade before they are culled
	env.fog_sky_affect = 0.25
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.92
	env.adjustment_contrast = 1.18
	_env_node.environment = env
	_sun.rotation_degrees = Vector3(-58.0, -25.0, 0.0)
	_sun.light_color = Color(1.0, 0.90, 0.74)
	_sun.light_energy = 1.7
	if light_grade == "golden":
		psm.sky_top_color = Color(0.46, 0.52, 0.62)
		psm.sky_horizon_color = Color(0.92, 0.80, 0.62)
		psm.ground_horizon_color = Color(0.40, 0.32, 0.22)
		env.fog_light_color = Color(0.60, 0.58, 0.48)
		env.fog_sun_scatter = 0.35
		env.ambient_light_color = Color(0.50, 0.52, 0.46)
		env.ambient_light_energy = 0.55
		env.adjustment_saturation = 1.0
		env.adjustment_contrast = 1.22
		_sun.rotation_degrees = Vector3(-14.0, 160.0, 0.0)          # low, from ahead of the player's walk (+z): backlight
		_sun.light_color = Color(1.0, 0.82, 0.62)
		_sun.light_energy = 2.0
	Ep2SunShadows.open_air(_sun, Ep2SunShadows.RANGE, Ep2SunShadows.WOODS_SHADE)
	Ep2SunShadows.two_zones(_sun)


func _build_trails() -> void:
	var dirt: StandardMaterial3D = _tex(FLOOR_TEX, Color(0.58, 0.46, 0.36), 0.45) if ResourceLoader.exists(FLOOR_TEX) else _tex(GRAVEL_TEX, Color(0.34, 0.27, 0.20), 0.5)
	dirt.uv1_world_triplanar = true
	var trail_mi := _ribbon(_smooth(SNEAK_TRAIL, 1.5), 2.2, dirt, 0.021)
	trail_mi.name = "SneakTrail"
	var road_mi := Ep2LakeRoad.ribbon(_visuals, _ride_pts, 4.6, Ep2LakeRoad.dirt_road_material(), 0.02)
	road_mi.name = "LoggingRoad"
	var spawn_pad := _box(Vector3(6.0, 0.04, 6.0), Vector3(0.0, 0.02, 2.0), dirt)
	spawn_pad.name = "LiftPad"


## Catmull-Rom through `pts` (Vector2 x,z), resampled every ~`step` metres.
func _smooth(pts: Array, step: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n: int = pts.size()
	for i in n - 1:
		var p0: Vector2 = pts[maxi(i - 1, 0)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(i + 2, n - 1)]
		var steps: int = maxi(4, int(p1.distance_to(p2) / step))
		for k in steps:
			var t: float = float(k) / float(steps)
			var t2: float = t * t
			var t3: float = t2 * t
			var q: Vector2 = 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			out.append(Vector3(q.x, 0.0, q.y))
	var last: Vector2 = pts[n - 1]
	out.append(Vector3(last.x, 0.0, last.y))
	return out


## A flat strip `width` wide along `pts`, `y` above the ground: one ArrayMesh, world-triplanar material.
func _ribbon(pts: PackedVector3Array, width: float, mat: Material, y: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = pts.size()
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for i in n:
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[mini(i + 1, n - 1)]
		var t: Vector3 = b - a
		t.y = 0.0
		t = t.normalized() if t.length() > 0.001 else Vector3.FORWARD
		var side := Vector3(t.z, 0.0, -t.x) * (width * 0.5)
		left.append(pts[i] - side + Vector3(0.0, y, 0.0))
		right.append(pts[i] + side + Vector3(0.0, y, 0.0))
	for i in n - 1:
		for v in [left[i], right[i], left[i + 1], right[i], right[i + 1], left[i + 1]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visuals.add_child(mi)
	return mi


func _distance_to_trails(p: Vector2) -> float:
	return _dist_segs(p, _segs_near(-1e9, 1e9, 0.0))


## The trail / road segments whose z-range comes within `margin` of [z0, z1] (a forest slice only tests its own few).
func _segs_near(z0: float, z1: float, margin: float) -> Array:
	var out: Array = []
	for tr in [SNEAK_TRAIL, RIDE_TRAIL]:
		for i in range(tr.size() - 1):
			var a: Vector2 = tr[i]
			var b: Vector2 = tr[i + 1]
			if maxf(a.y, b.y) >= z0 - margin and minf(a.y, b.y) <= z1 + margin:
				out.append([a, b])
	return out


func _dist_segs(p: Vector2, segs: Array) -> float:
	var best: float = 1e9
	for sg in segs:
		var a: Vector2 = sg[0]
		var ab: Vector2 = (sg[1] as Vector2) - a
		var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t))
	return best


## The kit pieces as meshes, and the shared materials: world-triplanar bark (a 40 m trunk never stretches its bark), and the
## wind shader on the alpha-cut fir branch and fern cards.
func _load_forest_kit() -> void:
	if ResourceLoader.exists(FOREST_KIT):
		var root: Node = (load(FOREST_KIT) as PackedScene).instantiate()
		for piece in ["Trunk", "Crown", "Fern", "Snag"]:
			var mi: MeshInstance3D = root.find_child(piece, true, false) as MeshInstance3D
			if mi != null and mi.mesh != null:
				_kit_meshes[piece] = mi.mesh
		root.free()
	if ResourceLoader.exists(ROCK_MODEL):
		var rroot: Node = (load(ROCK_MODEL) as PackedScene).instantiate()
		for n in rroot.find_children("*", "MeshInstance3D", true, false):
			if (n as MeshInstance3D).mesh != null:
				_rock_mesh = (n as MeshInstance3D).mesh
				break
		rroot.free()
	_bark_mat = StandardMaterial3D.new()
	_bark_mat.albedo_color = Color(0.78, 0.66, 0.60)
	_bark_mat.roughness = 0.95
	if ResourceLoader.exists(BARK_TEX):
		_bark_mat.albedo_texture = load(BARK_TEX)
		_bark_mat.uv1_triplanar = true
		_bark_mat.uv1_world_triplanar = true
		_bark_mat.uv1_scale = Vector3(0.42, 0.36, 0.42)
	if ResourceLoader.exists(BARK_NORMAL):
		_bark_mat.normal_enabled = true
		_bark_mat.normal_texture = load(BARK_NORMAL)
		_bark_mat.normal_scale = 1.4
	_crown_mat = _foliage_mat(BRANCH_TEX, Color(1.05, 1.15, 0.98), 0.55, 1.0, 40.0, 0.05)
	_fern_mat = _foliage_mat(FERN_TEX, Color(0.85, 0.95, 0.80), 0.06, 1.6, 1.0, 0.015)


func _foliage_mat(tex: String, tint: Color, sway: float, speed: float, bend_h: float, flutter: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(FOLIAGE_SHADER)
	if ResourceLoader.exists(tex):
		m.set_shader_parameter("albedo_tex", load(tex))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("bend_height", bend_h)
	m.set_shader_parameter("flutter", flutter)
	return m


## True when nothing may grow at p: the trails (with a margin), the spy sight-line, the bear camp, the quad's hiding place, the lift
## mouth, and (for trunks) the bears' beats - a bear on his patrol never walks through a tree.
func _forest_blocked(p: Vector2, margin: float, trees: bool = true, segs: Array = []) -> bool:
	var sg: Array = segs if not segs.is_empty() else _segs_near(p.y, p.y, margin + 40.0)
	if _dist_segs(p, sg) < margin:
		return true
	if p.distance_to(Vector2(QUAD_POS.x, QUAD_POS.z)) < 6.0 or p.y > FOREST_END_Z:
		return true
	if absf(p.x) < HILL_HALF_X + 0.8 and p.y < HILL_FACE_Z and (trees or p.y > -12.8):      # no trunk stands before the painted walls
		return true
	if trees:
		if absf(p.x) < 7.0 and p.y < 8.0 and p.y > -14.0:
			return true
		for c in _clearings:
			var a: Vector2 = c[0]
			var ab: Vector2 = (c[1] as Vector2) - a
			var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
			if p.distance_to(a + ab * t) < float(c[2]):
				return true
	return false


func _hash01(x: float, z: float, k: float) -> float:
	var h: float = sin(x * 12.9898 * k + z * 78.233) * 43758.5453
	return h - floor(h)


func _forest_chunk_count() -> int:
	return int(ceil((FOREST_END_Z + 10.0 - FOREST_Z0) / CHUNK_Z))


## The x-span of slice [z0, z1): FOREST_HALF_W either side of every trail / road point near it (the camp too at the far end).
func _chunk_x_span(z0: float, z1: float) -> Vector2:
	var lo: float = 1e9
	var hi: float = -1e9
	for tr in [SNEAK_TRAIL, RIDE_TRAIL]:
		for pt in tr:
			var v: Vector2 = pt
			if v.y >= z0 - 45.0 and v.y <= z1 + 45.0:
				lo = minf(lo, v.x)
				hi = maxf(hi, v.x)
	if lo > hi:
		lo = 0.0
		hi = 0.0
	return Vector2(lo - FOREST_HALF_W, hi + FOREST_HALF_W)


func _build_forest_chunk(ci: int) -> void:
	if not _kit_meshes.has("Trunk") or not _kit_meshes.has("Crown"):
		if ci == 0:
			_build_forest_primitive()
		return
	var z0: float = FOREST_Z0 + float(ci) * CHUNK_Z
	var z1: float = z0 + CHUNK_Z
	var span: Vector2 = _chunk_x_span(z0, z1)
	var segs: Array = _segs_near(z0, z1, 40.0)
	var xf_trunk: Array = []
	var xf_crown: Array = []
	var xf_fern: Array = []
	var xf_snag: Array = []
	var rocks: Array = []
	# 1) the giants, on a jittered grid
	var gx: float = -72.0 + ceil((span.x + 72.0) / GIANT_SPACING) * GIANT_SPACING
	while gx <= span.y:
		var gz: float = -16.0 + ceil((z0 + 16.0) / GIANT_SPACING) * GIANT_SPACING
		while gz < z1:
			var r1: float = _hash01(gx, gz, 1.0)
			var r2: float = _hash01(gz, gx, 2.7)
			var p := Vector2(gx + (r1 - 0.5) * 7.0, gz + (r2 - 0.5) * 7.0)
			var rad: float = 0.7 + 0.7 * r2
			if not _forest_blocked(p, 3.4 + rad * 1.4, true, segs):
				var h: float = 34.0 + 14.0 * r1
				var yaw: float = r1 * TAU
				xf_trunk.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(rad, h, rad)), Vector3(p.x, -0.15, p.y)))
				var cs: float = h / 40.0
				xf_crown.append(Transform3D(Basis(Vector3.UP, yaw + 1.3) * Basis.from_scale(Vector3.ONE * cs), Vector3(p.x, 0.0, p.y)))
				_add_tree(p, rad * 1.25 + 0.25, h)
			gz += GIANT_SPACING
		gx += GIANT_SPACING
	# 2) young firs in the gaps (6-14 m: their crowns come down to eye level and give the mid-ground its green)
	gx = -66.0 + ceil((span.x + 66.0) / 7.0) * 7.0
	while gx <= span.y:
		var gz2: float = -10.0 + ceil((z0 + 10.0) / 7.0) * 7.0
		while gz2 < z1:
			var q1: float = _hash01(gx, gz2, 3.3)
			var q2: float = _hash01(gz2, gx, 5.1)
			var p2 := Vector2(gx + (q1 - 0.5) * 9.0, gz2 + (q2 - 0.5) * 9.0)
			if q1 < 0.30 and not _forest_blocked(p2, 7.0, true, segs):
				var h2: float = 6.0 + 8.0 * q2
				var pair: Array = _young_fir(p2, h2, q2 * TAU)
				xf_trunk.append(pair[0])
				xf_crown.append(pair[1])
				_add_tree(p2, 0.45, h2)
			gz2 += 7.0
		gx += 7.0
	# 3) the fern understorey and the forest-floor clutter (snags, rocks) - thick along the trail, thinning into the deep wood
	var fx: float = -60.0 + ceil((span.x + 60.0) / 2.6) * 2.6
	while fx <= span.y:
		var fz: float = -12.0 + ceil((z0 + 12.0) / 2.6) * 2.6
		while fz < z1:
			var f1: float = _hash01(fx, fz, 7.7)
			var f2: float = _hash01(fz, fx, 9.1)
			var p3 := Vector2(fx + (f1 - 0.5) * 3.2, fz + (f2 - 0.5) * 3.2)
			var near_trail: float = _dist_segs(p3, segs)
			if near_trail < 58.0:
				var keep: float = (0.72 + 0.25 * clampf((near_trail - 2.0) / 6.0, 0.0, 1.0)) * (1.0 if near_trail < 30.0 else 0.5)
				if near_trail > 1.5 and f1 < keep and not _forest_blocked(p3, 1.5, false, segs) and p3.distance_to(Vector2(SPAWN.x, SPAWN.z)) > 2.5:
					var s: float = 0.7 + 0.9 * f2
					xf_fern.append(Transform3D(Basis(Vector3.UP, f1 * TAU) * Basis.from_scale(Vector3(s, s * (0.8 + 0.4 * f1), s)), Vector3(p3.x, -0.05, p3.y)))
				if f2 > 0.985 and near_trail > 4.0 and not _forest_blocked(p3, 4.0, true, segs):
					var snag := Transform3D(Basis(Vector3.UP, f1 * TAU) * Basis.from_scale(Vector3(0.8 + f1, 0.9 + 0.4 * f2, 0.9 + 0.4 * f2)), Vector3(p3.x, -0.12, p3.y))
					if _place_obstacle(snag, true):
						xf_snag.append(snag)
				elif f2 < 0.03 and near_trail > 2.4 and not _forest_blocked(p3, 2.4, true, segs):
					var rock := Transform3D(Basis(Vector3.UP, f1 * TAU) * Basis.from_scale(Vector3.ONE * (0.5 + 1.2 * f1)), Vector3(p3.x, -0.1, p3.y))
					if _place_obstacle(rock, false):
						rocks.append(rock)
			fz += 2.6
		fx += 2.6
	var mm_t := _multi(_kit_meshes["Trunk"], xf_trunk, _bark_mat, 240.0)
	var mm_c := _multi(_kit_meshes["Crown"], xf_crown, _crown_mat, 240.0)
	if _kit_meshes.has("Fern"):
		var mm_f := _multi(_kit_meshes["Fern"], xf_fern, _fern_mat, 120.0)
		if mm_f != null:
			mm_f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mm_f.name = "ForestFerns_%d" % ci
			_register_ferns(mm_f, xf_fern)
	if _kit_meshes.has("Snag"):
		_multi(_kit_meshes["Snag"], xf_snag, _bark_mat, 130.0)
	_scatter_rocks(rocks)
	if mm_t != null:
		mm_t.name = "ForestTrunks_%d" % ci
	if mm_c != null:
		mm_c.name = "ForestCrowns_%d" % ci


func _place_obstacle(xf: Transform3D, is_log: bool) -> bool:
	var o := Vector2(xf.origin.x, xf.origin.z)
	var top: float = xf.origin.y + (1.0 if is_log else 1.2) * xf.basis.get_scale().y
	var r: float = (0.55 * xf.basis.get_scale().z) if is_log else (0.9 * xf.basis.get_scale().x)
	var a := o
	var b := o
	if is_log:
		var axis: Vector3 = xf.basis.x * 3.0                   # basis.x carries the scale: the half length
		a = o - Vector2(axis.x, axis.z)
		b = o + Vector2(axis.x, axis.z)
	if Ep2GroundObstacles.crosses(a, b, r, _road_corridor, ROAD_HALF + OBSTACLE_ROAD_CLEAR):
		return false
	if Ep2GroundObstacles.crosses(a, b, r, _trail_corridor, TRAIL_HALF + OBSTACLE_ROAD_CLEAR):
		return false
	if is_log:
		_obstacles.add_log(a, b, r, top)
		# G10 shot truth: the snag stops a round as it stops him (a capsule-like ellipsoid along the log)
		var mid := Vector3((a.x + b.x) * 0.5, top * 0.5, (a.y + b.y) * 0.5)
		var along: Vector2 = b - a
		var yaw: float = atan2(along.x, along.y)
		shot_line.add_ellipsoid(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(r, maxf(top * 0.5, 0.2), along.length() * 0.5 + r)), mid), 1.0, "Snag")
	else:
		_obstacles.add_rock(o, r, top)
		shot_line.add_ellipsoid(Transform3D(Basis.from_scale(Vector3(r, maxf(top, 0.2), r)), Vector3(o.x, 0.0, o.y)), 1.0, "Rock")
	return true


## One trunk for collision, sight lines and bullets (and its grid cell).
func _add_tree(p: Vector2, r: float, h: float) -> void:
	var e: Array = [p, r, h]
	_trees.append(e)
	var c := Vector2i(int(floor(p.x / TREE_CELL)), int(floor(p.y / TREE_CELL)))
	if not _tree_grid.has(c):
		_tree_grid[c] = []
	(_tree_grid[c] as Array).append(e)


## Trunks in the cells around p (radius in cells).
func _trees_near(p: Vector2, cells: int = 1) -> Array:
	var out: Array = []
	var c := Vector2i(int(floor(p.x / TREE_CELL)), int(floor(p.y / TREE_CELL)))
	for dx in range(-cells, cells + 1):
		for dz in range(-cells, cells + 1):
			var k := Vector2i(c.x + dx, c.y + dz)
			if _tree_grid.has(k):
				out.append_array(_tree_grid[k])
	return out


## Is the straight line a -> b (ground plane) through a trunk? Sight lines (a bear seeing Lil Blunt) and arrows use it.
func _los_blocked(a: Vector2, b: Vector2) -> bool:
	var d: float = a.distance_to(b)
	if d < 0.5:
		return false
	var seen: Dictionary = {}
	var n: int = int(ceil(d / (TREE_CELL * 0.5)))
	for i in n + 1:
		var q: Vector2 = a.lerp(b, float(i) / float(maxi(n, 1)))
		var c := Vector2i(int(floor(q.x / TREE_CELL)), int(floor(q.y / TREE_CELL)))
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var k := Vector2i(c.x + dx, c.y + dz)
				if seen.has(k) or not _tree_grid.has(k):
					continue
				seen[k] = true
				for e in _tree_grid[k]:
					var tp: Vector2 = e[0]
					var r: float = float(e[1]) * 0.75
					if tp.distance_to(a) < r + 0.3 or tp.distance_to(b) < r + 0.3:
						continue
					var ab: Vector2 = b - a
					var t: float = clampf((tp - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
					if tp.distance_to(a + ab * t) < r:
						return true
	return false


## Mossy boulders: the Tripo rock when it is in the pack, else a squashed low sphere in the floor material.
func _scatter_rocks(xforms: Array) -> void:
	if xforms.is_empty():
		return
	if _rock_mesh != null:
		var mm := _multi(_rock_mesh, xforms, null, 130.0)
		if mm != null:
			mm.material_override = null
		return
	var sm := SphereMesh.new()
	sm.radius = 0.8
	sm.height = 0.9
	sm.radial_segments = 9
	sm.rings = 5
	var rock_mat: StandardMaterial3D = _tex(FLOOR_TEX, Color(0.62, 0.66, 0.55), 0.6)
	_multi(sm, xforms, rock_mat, 130.0)


## Light through the canopy: tall additive shafts, leaning with the sun, faded at both ends (the target's god rays), along the trail
## and the first stretch of the road. Unshaded, no depth write - in the Compatibility renderer there is no volumetric fog for this.
func _build_sun_shafts() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0))
	grad.set_color(1, Color(1, 1, 1, 0))
	grad.add_point(0.35, Color(1, 1, 1, 1))
	grad.add_point(0.7, Color(1, 1, 1, 0.6))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	gt.width = 8
	gt.height = 128
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = gt
	m.albedo_color = Color(1.0, 0.93, 0.78, 0.045)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	var qm := QuadMesh.new()
	qm.size = Vector2(2.6, 30.0)
	var xfs: Array = []
	var i: int = 0
	for tr in [_smooth(SNEAK_TRAIL, 4.5), _ride_pts]:
		var pts: PackedVector3Array = tr
		var stride: int = 1 if pts == _ride_pts else 1
		var acc: float = 0.0
		for k in range(1, pts.size(), stride):
			acc += pts[k].distance_to(pts[k - 1])
			if acc < 4.5:
				continue
			acc = 0.0
			i += 1
			var r: float = _hash01(float(i), pts[k].z, 4.4)
			var p := Vector2(pts[k].x + (r - 0.5) * 34.0, pts[k].z + r * 6.0)
			if p.y < FOREST_END_Z - 40.0:
				xfs.append(Transform3D(Basis.from_scale(Vector3(0.6 + 1.4 * r, 1.0, 1.0)), Vector3(p.x, 13.0, p.y)))
	var mm := _multi(qm, xfs, m, 0.0)
	if mm != null:
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mm.name = "SunShafts"


func _build_forest_primitive() -> void:
	var bark: StandardMaterial3D = _plain(Color(0.26, 0.18, 0.12), 0.95)
	var xf_trunk: Array = []
	var xf_low: Array = []
	var gx: float = -70.0
	while gx <= 70.0:
		var gz: float = -14.0
		while gz <= 236.0:
			var r1: float = _hash01(gx, gz, 1.0)
			var r2: float = _hash01(gz, gx, 2.7)
			var p := Vector2(gx + (r1 - 0.5) * 6.0, gz + (r2 - 0.5) * 6.0)
			if not _forest_blocked(p, 4.2):
				var h: float = 8.0 + 6.0 * r1
				var rad: float = 0.34 + 0.2 * r2
				xf_trunk.append(Transform3D(Basis.from_scale(Vector3(rad, h, rad)), Vector3(p.x, h * 0.5, p.y)))
				var cr: float = 2.6 + 1.4 * r2
				xf_low.append(Transform3D(Basis.from_scale(Vector3(cr, 6.0, cr)), Vector3(p.x, h * 0.62 + 1.8, p.y)))
				_add_tree(p, rad + 0.25, h)
			gz += 7.5
		gx += 7.5
	_multi(_cyl_mesh(1.0, 1.0, 1.0, 6), xf_trunk, bark, 0.0)
	_multi(_cyl_mesh(0.0, 1.0, 1.0, 8), xf_low, _leaf_mats[0], 0.0)


func _cyl_mesh(rt: float, rb: float, h: float, sides: int) -> CylinderMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = sides
	return cm


## One MultiMesh layer; `draw_dist` > 0 culls the whole slice beyond that distance (the fog has swallowed it by then).
func _multi(mesh: Mesh, xforms: Array, mat: Material, draw_dist: float = 0.0) -> MultiMeshInstance3D:
	if xforms.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	if draw_dist > 0.0:
		mmi.visibility_range_end = draw_dist
		mmi.visibility_range_end_margin = 12.0
	_visuals.add_child(mmi)
	var piece: Variant = _kit_meshes.find_key(mesh)
	if piece != null:
		_plantings[mmi] = [piece, _placed(xforms)]
	return mmi


var _plantings: Dictionary = {}                      # forest MultiMeshInstance3D -> [kit piece, its placements as a MultiMesh buffer]

## MultiMesh.buffer layout: three rows of basis and origin per tree.
static func _placed(xforms: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(xforms.size() * 12)
	var i: int = 0
	for x in xforms:
		var t: Transform3D = x
		for r in 3:
			out[i] = t.basis.x[r]
			out[i + 1] = t.basis.y[r]
			out[i + 2] = t.basis.z[r]
			out[i + 3] = t.origin[r]
			i += 4
	return out


static func _plant(mm: MultiMesh, mesh: Mesh, placed: PackedFloat32Array) -> void:
	mm.instance_count = 0
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = placed.size() / 12
	mm.buffer = placed


## The same trees in a MultiMesh of their own, for a room that shows this wood from outside.
func own_planting(mmi: MultiMeshInstance3D) -> MultiMesh:
	if not _plantings.has(mmi):
		return mmi.multimesh
	var mm := MultiMesh.new()
	_plant(mm, mmi.multimesh.mesh, _plantings[mmi][1])
	return mm


## Every tree and fern sent to the graphics card again from the placements kept here, with meshes read fresh from the pack, and shown.
## Called each time he comes back into the wood. Returns how many pieces were switched off or empty.
func renew_forest() -> int:
	if _plantings.is_empty() or not ResourceLoader.exists(FOREST_KIT):
		return 0
	var kit: Node = (ResourceLoader.load(FOREST_KIT, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
	for piece in _kit_meshes.keys():
		var src := kit.find_child(str(piece), true, false) as MeshInstance3D
		if src != null:
			_kit_meshes[piece] = src.mesh
	kit.free()
	var lost: int = 0
	for key in _plantings.keys():
		if not is_instance_valid(key):
			_plantings.erase(key)
			continue
		var mmi: MultiMeshInstance3D = key
		var row: Array = _plantings[key]
		var count: int = (row[1] as PackedFloat32Array).size() / 12
		if not mmi.visible or mmi.layers != 1 or mmi.multimesh.instance_count != count:
			lost += 1
		_plant(mmi.multimesh, _kit_meshes[row[0]], row[1])
		mmi.visible = true
		mmi.layers = 1
	if lost > 0:
		print("[FOREST] %d of %d pieces were missing on the way back in" % [lost, _plantings.size()])
	return lost


const WING_WEST := -300.0
const WING_EAST := 330.0
const WING_STEP := 8.0
const WING_ROWS := [-8.0, -19.0, -31.0]
const WING_SLICE := 90.0
const WING_DRAW := 260.0                              # seen from inside the wood; from the other rooms they always draw

## The wood's southern edge carried on to both sides, three trees deep: from the town and all along the lake trail the forest stands on the
## northern horizon. Named "Forest..." so Ep2WoodsHorizon shows it in the other rooms.
func _build_forest_wings() -> void:
	if not _kit_meshes.has("Trunk") or not _kit_meshes.has("Crown"):
		return
	var inner: Vector2 = _chunk_x_span(FOREST_END_Z - CHUNK_Z, FOREST_END_Z)
	var mesas: Array = Ep2GoldTown.mesa_transforms(_rock_mesh.get_aabb()) if _rock_mesh != null else []
	var slices: Dictionary = {}
	var x: float = WING_WEST
	while x <= WING_EAST:
		for row in WING_ROWS:
			var r1: float = _hash01(x, row, 1.7)
			var r2: float = _hash01(row, x, 3.1)
			var p := Vector2(x + (r1 - 0.5) * 7.0, FOREST_END_Z + float(row) + (r2 - 0.5) * 8.0)
			if (p.x > inner.x - 3.0 and p.x < inner.y + 3.0) or _in_mesa(p, mesas):
				continue
			var rad: float = 0.6 + 0.6 * r2
			var h: float = 26.0 + 20.0 * r1
			var k: int = floori((p.x - WING_WEST) / WING_SLICE)
			if not slices.has(k):
				slices[k] = [[], []]
			slices[k][0].append(Transform3D(Basis(Vector3.UP, r1 * TAU) * Basis.from_scale(Vector3(rad, h, rad)), Vector3(p.x, -0.15, p.y)))
			slices[k][1].append(Transform3D(Basis(Vector3.UP, r2 * TAU) * Basis.from_scale(Vector3.ONE * (h / 40.0)), Vector3(p.x, 0.0, p.y)))
			_add_tree(p, rad * 1.25 + 0.25, h)
		x += WING_STEP
	for k in slices:
		for layer in [["Trunk", _bark_mat, "ForestWingTrunks_%d"], ["Crown", _crown_mat, "ForestWingCrowns_%d"]]:
			var mmi: MultiMeshInstance3D = _multi(_kit_meshes[layer[0]], slices[k][0 if layer[0] == "Trunk" else 1], layer[1], WING_DRAW)
			mmi.name = str(layer[2]) % k
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _in_mesa(p: Vector2, mesas: Array) -> bool:
	for m in mesas:
		var local: Vector3 = (m as Transform3D).affine_inverse() * Vector3(p.x, 0.0, p.y)
		if Vector2(local.x, local.z).length() < 1.15:
			return true
	return false


## The mine's surface mouth behind the spawn: a rocky mound with a plank door - the lift they just came up.
func _build_mine_hut() -> void:
	var rock: StandardMaterial3D = _tex(ROCK_TEX, Color(0.40, 0.36, 0.31), 0.22)
	var timber: StandardMaterial3D = _tex(TIMBER_TEX, Color(0.56, 0.42, 0.30), 0.6)
	_box(Vector3(14.0, 7.0, 6.0), Vector3(0.0, 3.5, -9.0), rock)
	for sx in [-1.0, 1.0]:
		_box(Vector3(6.0, 5.4, 7.6), Vector3(sx * 5.1, 2.7, -1.9), rock)          # the hillside either side of the adit
	_box(Vector3(4.6, 3.0, 8.6), Vector3(0.0, 4.9, -1.7), rock)                    # over the adit roof
	if _kit_part("Deck2m") == null:
		_box(Vector3(3.4, 3.6, 0.5), Vector3(0.0, 1.8, -5.9), timber)
		_lantern(Vector3(-2.6, 3.0, -5.3), 2.6, 9.0)
		return
	# the adit: plank floor, timber-lined walls, sets of posts + cap beams every 2 m, the last set framing the mouth
	for i in 4:
		var z: float = -4.0 + float(i) * 2.0
		_kit_part("Deck2m", Vector3(0.0, 0.06, z + 1.0), Vector3.ZERO, Vector3(1.4, 1.0, 1.0))
		for sx in [-1.0, 1.0]:
			_box(Vector3(0.12, 3.3, 2.0), Vector3(sx * 1.78, 1.65, z + 1.0), timber)       # wall planking
			_kit_part("Beam4m", Vector3(sx * 1.62, 1.6, z + 2.0), Vector3(0.0, 0.0, PI * 0.5), Vector3(0.8, 1.15, 1.15))
		_kit_part("Beam4m", Vector3(0.0, 3.28, z + 2.0), Vector3.ZERO, Vector3(0.9, 1.2, 1.2))
	_box(Vector3(3.7, 0.14, 8.0), Vector3(0.0, 3.5, -1.0), timber)                     # lagging over the sets
	# the portal braces (the diagonal knee braces of the reference)
	for sx in [-1.0, 1.0]:
		_kit_part("Beam4m", Vector3(sx * 1.18, 2.95, 4.0), Vector3(0.0, 0.0, sx * 0.78), Vector3(0.24, 0.8, 0.8))
	_lantern(Vector3(-1.45, 2.5, 0.5), 2.2, 8.0)
	_build_exit_bridge()
	# the adit walls are solid (trunk-style collision circles along both sides)
	for zi in 11:
		for sx in [-1.0, 1.0]:
			_add_tree(Vector2(sx * 2.25, -4.0 + float(zi) * 0.8), 0.55, 3.5)


## The wolves' ground either side of the wood, a slice at a time.
func _grow_wolf_wood(i: int) -> void:
	if wolf_wood == null:
		wolf_wood = Ep2WolfWood.new()
		wolf_wood.setup(self)
		_visuals.add_child(wolf_wood)
	wolf_wood.grow(i)


func _build_rim() -> void:
	rim = Ep2WoodsRim.new()
	_visuals.add_child(rim)
	await rim.build(self)
	if Ep2Slice.due(): await Ep2Slice.next()
	wolves = Ep2WolfPack.new()
	_visuals.add_child(wolves)
	wolves.setup(self)


func _build_exit_bridge() -> void:
	# Same exterior lantern on both sides of the mapped doorway.
	_lantern(Vector3(-1.42, 1.45, 7.0), 1.6, 6.0)
	# the plank bridge out into the wood: 2 m sections with posts, a timber hand rail and a sagging rope rail each side
	for i in 6:
		var z2: float = 5.0 + float(i) * 2.0
		_kit_part("Deck2m", Vector3(0.0, 0.07, z2), Vector3.ZERO, Vector3(0.95, 1.0, 1.0))
		for sx in [-1.0, 1.0]:
			_kit_part("Post", Vector3(sx * 1.12, 0.0, z2 - 1.0))
			_kit_part("Rail2m", Vector3(sx * 1.12, 0.0, z2 - 1.0))
			_kit_part("Chain2m", Vector3(sx * 1.12, -0.42, z2 - 1.0))
	for sx in [-1.0, 1.0]:
		_kit_part("Post", Vector3(sx * 1.12, 0.0, 16.0))


## One piece of the mine-lift walkway kit, with the lift's own triplanar plank / timber / rusted-iron materials (local scale).
func _kit_part(piece: String, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> Node3D:
	if _exit_kit == null:
		if not ResourceLoader.exists(EXIT_KIT_MODEL):
			return null
		_exit_kit = (load(EXIT_KIT_MODEL) as PackedScene).instantiate() as Node3D
		var mats: Dictionary = {
			"Planks": _kit_tex(EXIT_PLANK_TEX, Color(0.90, 0.84, 0.76), 0.77),
			"Timber": _kit_tex(EXIT_PLANK_TEX, Color(0.60, 0.48, 0.38), 1.4),
			"RustIron": _kit_tex(EXIT_IRON_TEX, Color(0.95, 0.85, 0.80), 2.2),
		}
		(mats["RustIron"] as StandardMaterial3D).metallic = 0.35
		for mi in _exit_kit.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for si in m.mesh.get_surface_count():
				var src: Material = m.mesh.surface_get_material(si)
				var key: String = String(src.resource_name) if src != null else ""
				if mats.has(key):
					m.mesh.surface_set_material(si, mats[key])
	if pos == Vector3.ZERO and rot == Vector3.ZERO and scl == Vector3.ONE:
		return _exit_kit                                    # probe call: "is the kit there?"
	var src_node: Node3D = _exit_kit.find_child(piece, true, false) as Node3D
	if src_node == null:
		return null
	var n: Node3D = src_node.duplicate() as Node3D
	n.transform = Transform3D(Basis.from_euler(rot) * Basis.from_scale(scl), pos)      # LOCAL scale (skill ep2-set-piece-forge)
	_visuals.add_child(n)
	return n


func _kit_tex(path: String, tint: Color, uv_scale: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = _tex(path, tint, uv_scale)
	m.roughness = 0.86
	return m


# --- Inferno's quad, and the leaves that hide it ---------------------------------------------------------------------------

func _build_quad() -> void:
	_quad = Node3D.new()
	_quad.name = "FlameQuad"
	_quad.position = QUAD_POS
	_quad.rotation.y = QUAD_YAW
	_quad_yaw = QUAD_YAW
	_visuals.add_child(_quad)
	await Ep2Slice.warm(QUAD_MODEL)
	var model: Node3D = null
	if ResourceLoader.exists(QUAD_MODEL):
		model = (load(QUAD_MODEL) as PackedScene).instantiate() as Node3D
	if model != null:
		model.name = "QuadModel"
		_quad.add_child(model)
		Ep2TownQuad.GUN_MOUNT.fit(_quad)
		_quad_modelled = true
		for wn in model.find_children("Wheel_*", "Node3D", true, false):
			if String(wn.name).count("_") == 1:                     # Wheel_FL ... Wheel_RR, not their rims / nuts
				_quad_wheels.append(wn)
		_quad_light = SpotLight3D.new()
		_quad_light.light_color = Color(1.0, 0.92, 0.75)
		_quad_light.light_energy = 0.0
		_quad_light.spot_range = 28.0
		_quad_light.spot_angle = 30.0
		_quad_light.position = Vector3(0.0, 1.15, 1.62)
		_quad_light.rotation = Vector3(0.0, PI, 0.0)
		_quad.add_child(_quad_light)
		return
	_build_box_quad()


## Fallback when the model is missing from the build: the original boxes (candy red, flame tongues, chrome, headlight).
func _build_box_quad() -> void:
	var paint: StandardMaterial3D = _plain(Color(0.45, 0.04, 0.03), 0.25, 0.35)       # deep candy red
	var black: StandardMaterial3D = _plain(Color(0.05, 0.05, 0.06), 0.6, 0.2)
	var chrome: StandardMaterial3D = _plain(Color(0.72, 0.70, 0.66), 0.3, 0.6)
	var rubber: StandardMaterial3D = _plain(Color(0.05, 0.05, 0.055), 0.9)
	var flame_a: StandardMaterial3D = _glow(Color(1.0, 0.42, 0.04), 1.0)
	var flame_b: StandardMaterial3D = _glow(Color(1.0, 0.78, 0.12), 1.2)
	var flame_c: StandardMaterial3D = _glow(Color(1.0, 0.95, 0.55), 1.4)
	var s: float = 1.7                                # big enough to carry a 2.9 m bull
	_box(Vector3(1.0, 0.45, 2.0) * s, Vector3(0.0, 0.85 * s, 0.0), paint, _quad)                    # body
	_box(Vector3(0.9, 0.3, 0.9) * s, Vector3(0.0, 1.12 * s, 0.55 * s), paint, _quad)                 # tank / nose cover
	_box(Vector3(0.8, 0.14, 1.0) * s, Vector3(0.0, 1.17 * s, -0.5 * s), black, _quad)                # seat
	_box(Vector3(0.7, 0.1, 0.55) * s, Vector3(0.0, 1.14 * s, -1.0 * s), black, _quad)                # rear seat / rack
	_box(Vector3(1.7, 0.07, 0.07) * s, Vector3(0.0, 1.5 * s, 0.35 * s), chrome, _quad)               # handlebars
	_cyl(0.04 * s, 0.04 * s, 0.5 * s, Vector3(0.0, 1.27 * s, 0.35 * s), chrome, _quad, 8)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var w := _cyl(0.4 * s, 0.4 * s, 0.34 * s, Vector3(0.74 * s * sx, 0.4 * s, 0.72 * s * sz), rubber, _quad, 14)
			w.rotation = Vector3(0.0, 0.0, PI * 0.5)
			_quad_wheels.append(w)
			_cyl(0.2 * s, 0.2 * s, 0.36 * s, Vector3(0.74 * s * sx, 0.4 * s, 0.72 * s * sz), chrome, _quad, 10).rotation = Vector3(0.0, 0.0, PI * 0.5)   # rims
			_box(Vector3(0.42, 0.06, 0.95) * s, Vector3(0.74 * s * sx, 0.78 * s, 0.72 * s * sz), paint, _quad)   # fenders
		# THE FLAME DESIGN: layered tongues licking back from the nose along both flanks and over the front fenders
		for k in 7:
			var fl: float = 0.78 - 0.085 * float(k)                          # tongue length, long at the nose
			var tongue := _box(Vector3(0.05, 0.1 + 0.02 * float(k % 3), fl) * s, Vector3(0.515 * s * sx, (0.74 + 0.065 * float(k % 4)) * s, (0.78 - 0.33 * float(k)) * s), [flame_a, flame_b, flame_c][k % 3], _quad)
			tongue.rotation.x = -0.06 * float(k)
		_box(Vector3(0.04, 0.16, 0.8) * s, Vector3(0.45 * s * sx, 1.05 * s, 0.7 * s), flame_a, _quad)                # tank flame
		_box(Vector3(0.05, 0.08, 0.5) * s, Vector3(0.46 * s * sx, 1.12 * s, 0.75 * s), flame_c, _quad)
	var hl := _sphere(0.13 * s, Vector3(0.0, 1.02 * s, 1.02 * s), _glow(Color(1.0, 0.95, 0.75), 3.0), _quad, 0.8)
	hl.name = "Headlight"
	_quad_light = SpotLight3D.new()
	_quad_light.light_color = Color(1.0, 0.92, 0.75)
	_quad_light.light_energy = 0.0
	_quad_light.spot_range = 28.0
	_quad_light.spot_angle = 30.0
	_quad_light.position = Vector3(0.0, 1.1 * s, 1.1 * s)
	_quad_light.rotation = Vector3(0.0, PI, 0.0)
	_quad.add_child(_quad_light)


## The hide (net, boughs, two leaning firs) and the thicket it stands in: rooted young firs behind it, ferns round its foot.
func _build_cover() -> void:
	if not _kit_meshes.has("Trunk") or not _kit_meshes.has("Crown"):
		return
	_hide = Ep2QuadCamouflage.new()
	_hide.name = "QuadHide"
	_visuals.add_child(_hide)
	_hide.position = QUAD_POS
	_hide.rotation.y = QUAD_YAW
	_hide.build(_kit_meshes, _bark_mat, _crown_mat)
	var trunks: Array = []
	var crowns: Array = []
	for f in HIDE_FIRS:
		var at: Vector3 = QUAD_POS + Vector3(f.x, 0.0, f.y)
		var pair: Array = _young_fir(Vector2(at.x, at.z), f.z, _hash01(at.x, at.z, 5.1) * TAU)
		trunks.append(pair[0])
		crowns.append(pair[1])
		_add_tree(Vector2(at.x, at.z), 0.45, f.z)
	_multi(_kit_meshes["Trunk"], trunks, _bark_mat, 240.0).name = "HideFirTrunks"
	_multi(_kit_meshes["Crown"], crowns, _crown_mat, 240.0).name = "HideFirCrowns"
	if not _kit_meshes.has("Fern"):
		return
	var ferns: Array = []
	for f in HIDE_FERNS:
		ferns.append(Transform3D(Basis(Vector3.UP, f.x * 2.7 + f.y) * Basis.from_scale(Vector3(f.z, f.z * 0.9, f.z)),
			QUAD_POS + Vector3(f.x, -0.05, f.y)))
	var mmi := _multi(_kit_meshes["Fern"], ferns, _fern_mat, 120.0)
	mmi.name = "HideFerns"
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_register_ferns(mmi, ferns)


## A rooted young fir `h` metres tall at `p`: [trunk, crown] transforms, the branches starting about a metre up.
static func _young_fir(p: Vector2, h: float, yaw: float) -> Array:
	var rad: float = 0.10 + 0.012 * h
	var cs: float = h / 40.0 * 1.55
	return [Transform3D(Basis.from_scale(Vector3(rad, h * 0.97, rad)), Vector3(p.x, 0.0, p.y)),
		Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * cs), Vector3(p.x, h - 40.5 * cs, p.y))]


func is_quad_modelled() -> bool: return _quad_modelled
func get_quad_wheel_count() -> int: return _quad_wheels.size()
func get_quad_node() -> Node3D:
	return _quad


## The hide over the quad (null when the forest kit is missing).
func get_hide() -> Ep2QuadCamouflage:
	return _hide


func is_quad_hidden() -> bool:
	return _hide != null and _reveal_t < 0.0


# --- the living bears -----------------------------------------------------------------------------------------------------

## The quad's road as a curve: Catmull-Rom through RIDE_TRAIL, resampled every ~1.5 m (built first: the wood keeps clear of it,
## and the road pickets stand along it).
func _build_ride_path() -> void:
	_ride_pts = _smooth(RIDE_TRAIL, 1.5)
	_sneak_pts = _smooth(SNEAK_TRAIL, 1.5)
	_road_corridor = Ep2GroundObstacles.corridor(_ride_pts)
	_trail_corridor = Ep2GroundObstacles.corridor(_sneak_pts)
	_ride_len = PackedFloat32Array()
	var acc: float = 0.0
	_ride_len.append(0.0)
	for i in range(1, _ride_pts.size()):
		acc += _ride_pts[i].distance_to(_ride_pts[i - 1])
		_ride_len.append(acc)
	_ride_total = acc


func _ride_sample(s: float) -> Array:
	s = clampf(s, 0.0, _ride_total)
	var i: int = 1
	while i < _ride_len.size() - 1 and _ride_len[i] < s:
		i += 1
	var a: Vector3 = _ride_pts[i - 1]
	var b: Vector3 = _ride_pts[i]
	var seg: float = maxf(_ride_len[i] - _ride_len[i - 1], 0.001)
	var t: float = clampf((s - _ride_len[i - 1]) / seg, 0.0, 1.0)
	return [a.lerp(b, t), atan2(b.x - a.x, b.z - a.z)]


## Every bear's spawn record: position, facing, group - and the clearing his beat needs (so no trunk stands in his way).
func _resolve_specs() -> void:
	_specs.clear()
	_clearings.clear()
	for sc in SCOUTS:
		var d: Dictionary = (sc as Dictionary).duplicate(true)
		d["group"] = "scout"
		_specs.append(d)
	for rb in ROAD_BEARS:
		var d2: Dictionary = (rb as Dictionary).duplicate(true)
		var smp: Array = _ride_sample(float(d2["at"]) * PICKET_ROAD_LEN)
		var at: Vector3 = smp[0]
		var yaw: float = float(smp[1])
		var right := Vector3(-cos(yaw), 0.0, sin(yaw))         # the rider's right (heading yaw: forward = (sin, 0, cos))
		var p: Vector3 = at + right * float(d2["lat"])
		d2["pos"] = Vector2(p.x, p.z)
		if not d2.has("face"):
			# sentries watch the road coming toward them (a little up-road); readers / sleepers face away into the trees
			var up_road: Array = _ride_sample(float(d2["at"]) * PICKET_ROAD_LEN - 25.0)
			var look: Vector3 = up_road[0]
			var face: float = atan2(look.x - p.x, look.z - p.z)
			if str(d2["routine"]) in ["read", "sleep"]:
				face += PI * 0.6
			d2["face"] = face
		d2["group"] = "road"
		_specs.append(d2)
	for d4 in _specs:
		var sp: Dictionary = d4
		var home: Vector2 = sp["pos"]
		var route: Array = sp.get("route", [])
		if route.size() >= 2:
			for i in route.size():
				_clearings.append([route[i], route[(i + 1) % route.size()], 3.2])
		else:
			_clearings.append([home, home, 3.5 + float(sp.get("roam_r", 0.0)) * (1.0 if str(sp["routine"]) == "roam" else 0.0)])


## Spawn `count` bears starting at batch `k` (the background build makes a few per frame).
func _spawn_batch(k: int, count: int) -> void:
	if _specs.is_empty():
		_resolve_specs()
	for clip in [Ep2BearKit.RIG, Ep2BearKit.WALK_CLIP, Ep2BearKit.RUN_CLIP, Ep2BearKit.SIT_CLIPS, Ep2BearKit.COMBAT_CLIPS, Ep2BearKit.RIVER_CLIPS]:
		await Ep2Slice.warm(clip)
	for i in range(k * count, mini((k + 1) * count, _specs.size())):
		if i >= _spawned:
			_spawn_bear(_specs[i], i)
			_spawned = i + 1


## A large branch projects from an existing giant toward the road, keeping the silhouette outside foliage/trunk.
func _tree_perch(near: Vector2) -> Vector3:
	var tree: Array = []
	var best: float = 18.0
	for t in _trees_near(near, 4):
		var d: float = (t[0] as Vector2).distance_to(near)
		if float(t[2]) >= 20.0 and d < best and (t[0] as Vector2).y < FOREST_END_Z - 40.0:
			best = d
			tree = t
	# Primitive-forest fallback still supplies a real trunk and branch, never a floating bear.
	if tree.is_empty():
		tree = [near + Vector2(4.0, 0.0), 0.8, 30.0]
		_add_tree(tree[0], tree[1], tree[2])
		var trunk := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.45
		cylinder.bottom_radius = 0.8
		cylinder.height = 30.0
		trunk.mesh = cylinder
		trunk.material_override = _bark_mat
		_visuals.add_child(trunk)
		trunk.position = Vector3(tree[0].x, 15.0, tree[0].y)
	var base := Vector3(tree[0].x, clampf(float(tree[2]) * 0.19, 5.0, 8.0), tree[0].y)
	var toward := Vector3(near.x, base.y, near.y) - base
	if toward.length() < 0.1:
		toward = Vector3.LEFT
	var perch := Vector3(near.x, base.y, near.y) # branch tip at the road opening, against sky rather than dense needles
	var limb := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.30
	mesh.bottom_radius = 0.48
	mesh.height = base.distance_to(perch) + 1.6
	limb.mesh = mesh
	limb.material_override = _bark_mat
	_visuals.add_child(limb)
	limb.position = (base + perch) * 0.5 - Vector3.UP * 0.35
	limb.quaternion = Quaternion(Vector3.UP, (perch - base).normalized())
	return perch


func _spawn_bear(spec: Dictionary, idx: int) -> Ep2BearBrain:
	if _bears_root == null:
		_bears_root = Node3D.new()
		_bears_root.name = "Bears"
		_visuals.add_child(_bears_root)
	var home: Vector2 = spec["pos"]
	var h: float = float(spec.get("height", 2.2))
	var spawn := Vector3(home.x, 0.0, home.y)
	if str(spec.get("routine", "")) == "tree_jump":
		# Resolve once after forest construction; retries reuse the same branch and transform.
		if not spec.has("perch"):
			spec["perch"] = _tree_perch(home)
		spawn = spec["perch"]
	var a: Ep2Actor = Ep2BearKit.make_bear(_bears_root, spawn, h)
	a.name = "Bear_" + str(spec["name"]).replace(" ", "")
	if spec.has("face"):
		a.facing = float(spec["face"])
		a.rotation.y = a.facing
	if str(spec.get("role", "brawler")) == "archer":
		Ep2BearKit.add_bow(a)
	var brain := Ep2BearBrain.new(a, (spec as Dictionary).duplicate(true), 1886 + idx * 31 + _attempt * 7)
	brain.set_meta("group", str(spec["group"]))
	brain.set_meta("corpse_id", "woods:%d" % idx)
	if armory.corpses.has("woods:%d" % idx):
		brain.aware = Ep2BearBrain.Aware.DEAD
		brain.hp = 0
		a.position.y = 0.0
		brain.arrows = int(armory.corpses["woods:%d" % idx]["arrows"])
		a.stop()
		Ep2BearKit.lie_dead(a)
	brain.roared.connect(_on_bear_roared)
	brain.arrow_loosed.connect(_on_arrow_loosed)
	brain.swiped.connect(_on_bear_swiped)
	brain.swing_started.connect(_on_bear_swing)
	brain.died.connect(_on_bear_died)
	brain.spotted.connect(_on_bear_spotted)
	_bears.append(brain)
	return brain


## The bears of one group ("scout", "road", "camp").
func get_bears(group: String = "") -> Array:
	if group == "":
		return _bears.duplicate()
	return _bears.filter(func(b: Ep2BearBrain) -> bool: return str(b.get_meta("group", "")) == group)


func get_bear(bear_name: String) -> Ep2BearBrain:
	for b in _bears:
		if (b as Ep2BearBrain).display_name() == bear_name:
			return b
	return null


func get_scouts() -> Array:
	return get_bears("scout")


# --- the story --------------------------------------------------------------------------------------------------------

func _on_setup() -> void:
	_armory_snapshot = armory.snapshot()  # before the first player event can spend a round or claim loot
	_checkpoint_take(MineLiftChamber.MUSIC)  # the purse, tallies and the wood's song (the lift's) as they are at the mine exit
	_ammo_snapshot = [armory.active_gun().rounds, armory.active_gun().reserve]
	_beat = Beat.SNEAK
	_player_pos = handoff.get("surface_player", SPAWN)
	_prev_player = _player_pos
	_ground_y = 0.0
	_apply_handoff_gaze(0.0, -0.04)           # first person, eyes level (keeps the gaze he had at the previous chamber's exit)
	if handoff.has("surface_player"):
		_look_yaw = float(handoff.get("yaw", 0.0))
		_look_pitch = float(handoff.get("pitch", -0.04))
	_player_yaw = _look_yaw
	_rng.seed = 1886
	if _bull == null:
		_bull = _build_bull(BULL_START, 0.0)
	if handoff.has("surface_bull"):
		_bull.position = handoff["surface_bull"]
		_bull.facing = float(handoff.get("surface_bull_facing", 0.0))
		_bull.rotation.y = _bull.facing
	_prepare_engine()
	_build_wildlife()
	_wildlife.start_ambience()
	if _hud:
		_hud.show_health = true
	if _vm != null:
		# the held Winchester reads the same daylight-bright in every direction (the low sun behind him turned it dark navy):
		# no tree-shadow patches on it, and its own key light fills what the sun leaves out (see Ep2Viewmodel.set_own_light)
		_vm.set_world_shadows(false)
		_vm.set_own_light(VM_KEY_ENERGY, _sun)
	_on_beat_entered(Beat.SNEAK)
	if handoff.has("surface_bull"):
		# Begin at the next trail point, never turn back to the standalone entrance.
		var progress: float = _trail_s(Vector2(_bull.position.x, _bull.position.z))
		while _sneak_i < SNEAK_TRAIL.size() - 1 and _trail_s(SNEAK_TRAIL[_sneak_i]) <= progress + 0.1:
			_sneak_i += 1
		var next: Vector2 = _bridge_lane(Vector2(_bull.position.x, _bull.position.z), SNEAK_TRAIL[_sneak_i])
		_bull_walk_pace(Vector3(next.x, 0.0, next.y), 1.9)
		if handoff.has("surface_bull_motion"):
			_bull.take_motion(handoff["surface_bull_motion"])      # as the lift last drew him; his walk eases in from there


var world_backdrop: bool = false


func world_backdrop_ready() -> void:
	_running = true
	_resolved = false
	_world_revisit = true
	_beat = Beat.DROPOFF
	_player_pos = SPAWN
	_prev_player = SPAWN
	_armory_snapshot = armory.snapshot()
	_ammo_snapshot = [armory.active_gun().rounds, armory.active_gun().reserve]
	_build_wildlife()


## Build the birds and ambience during prebuild, not on the doorway's activation frame.
func _prepare_engine() -> void:
	if _engine == null:
		_engine = _loop_player(QUAD_LOOP, -7.0)


func _prepare_stable_plant() -> void:
	if _stable_yard != null:
		for row in Ep2BudPatch.PLANTS:
			await Ep2Slice.warm(str(row["path"]))
		_stable_yard.prepare_patch_step()


## The first trunk on the ground line from `a` to `b`, as Vector3(x, z, radius); ZERO when a bird can fly it.
func _trunk_in_way(a: Vector2, b: Vector2) -> Vector3:
	var ab: Vector2 = b - a
	var best: float = INF
	var out := Vector3.ZERO
	for e in _trees_near(a.lerp(b, 0.5)):
		var at: Vector2 = e[0]
		var t: float = clampf((at - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		if t > 0.0 and t < best and at.distance_to(a + ab * t) < float(e[1]) + 0.75:
			best = t
			out = Vector3(at.x, at.y, float(e[1]))
	return out


func _build_wildlife() -> void:
	if _wildlife != null:
		return
	_wildlife = Ep2Wildlife.new()
	_wildlife.name = "Wildlife"
	_visuals.add_child(_wildlife)
	_wildlife.trunk_in_way = _trunk_in_way
	_wildlife.setup(get_camera(), SPAWN, Vector2(45.0, 45.0), 34.0, false)


func _on_beat_entered(b: int) -> void:
	match b:
		Beat.SNEAK:
			_sneak_i = 0
			if _hud:
				_hud.objective = "Stay close to Inferno. Walk soft - the bears' scouts hear a runner."
			if _retry_line_pending or not handoff.has("surface_player"):
				_begin_carry_line("vo_bull_retry" if _retry_line_pending else "vo_bull_woods_sneak")
			_retry_line_pending = false
			_bull_chat_cd = _rng.randf_range(22.0, 34.0)
		Beat.REVEAL:
			prebuild_requested.emit("gold_town")
			_bull.stop()
			if _hud:
				_hud.objective = ""
			_watch_from_beside()
			_start_show(_uncover_steps(), true)
			look_toward(QUAD_POS + Vector3(0.6, 1.2, 0.0), 2.2)
		Beat.MOUNT:
			_start_show([
				{"do": "call", "fn": _approach_quad},
				{"do": "until", "pred": func() -> bool: return not is_gliding() and not _bull.is_walking() and _hold <= 0.0,
					"timeout": 10.0},
				{"do": "call", "fn": func() -> void: _begin_carry_line("vo_bull_quad_mount")},
				{"do": "call", "fn": _mount},
				{"do": "until", "pred": func() -> bool: return not is_gliding() and _bull_swing.is_empty(), "timeout": 10.0}], true)
		Beat.RIDE:
			_begin_ride()
		Beat.DROPOFF:
			_begin_dropoff()


func _show_finished() -> void:
	match _beat:
		Beat.REVEAL:
			_advance_to(Beat.MOUNT)
		Beat.MOUNT:
			_advance_to(Beat.RIDE)
		Beat.DROPOFF:
			_dropoff_done = true
			if _hud:
				_hud.objective = "Go to the CERTIFICATES office. Ask about a Miner's License."


## Where he stands (QUAD_POS-relative) to take each leaning fir, then the net's edge; he backs off along NET_BACK with it.
const FIR_STANDS: Array = [Vector3(1.75, 0.0, 0.52), Vector3(1.74, 0.0, -0.75)]
const NET_STAND := Vector3(1.48, 0.0, -1.08)
const NET_BACK := Vector3(0.90, 0.0, -0.436)
const NET_CONTACT_M := 0.09
const FIR_SWING_S := 0.75
## The way round the dropped net to his side of the quad.
const MOUNT_WAY := Vector3(5.2, 0.0, 1.0)
const MOUNT_SIDE := Vector3(1.4, 0.0, 0.0)
## Where Lil Blunt steps to while Inferno works: behind the quad's corner, with a clear view past him.
const WATCH_SPOT := Vector3(0.3, 0.0, -5.6)
enum Hand { FREE, FIR_REACH, FIR_SWING, NET_REACH, NET_PULL }
var _hand: int = Hand.FREE
var _hand_t: float = 0.0
var _fir_i: int = 0
var _fir_from: Vector3 = Vector3.ZERO
var _net_wrist: Vector3 = Vector3.INF


func _uncover_steps() -> Array:
	var steps: Array = [{"do": "call", "fn": func() -> void: _begin_carry_line("vo_bull_quad_reveal")}]
	if _hide != null:
		for i in _hide.fir_count():
			steps.append_array([
				{"do": "walk", "to": QUAD_POS + (FIR_STANDS[i] as Vector3), "speed": 2.2},
				{"do": "face", "at": QUAD_POS + _hide.fir_grip(i)},
				{"do": "call", "fn": _begin_hand.bind(Hand.FIR_REACH, i)},
				{"do": "reach", "side": "Left", "at": QUAD_POS + _hide.fir_grip(i), "ramp": 0.4, "hold": 0.05, "lean": 0.45},
				{"do": "until", "pred": func() -> bool: return net_contact_error() <= NET_CONTACT_M, "timeout": 1.0},
				{"do": "call", "fn": _begin_hand.bind(Hand.FIR_SWING, i)},
				{"do": "until", "pred": func() -> bool: return _hand == Hand.FREE, "timeout": 2.0},
				{"do": "release", "side": "Left", "ramp": 0.35, "t": 0.2}])
		steps.append_array([
			{"do": "walk", "to": QUAD_POS + NET_STAND, "speed": 2.2},
			{"do": "face", "at": QUAD_POS + NET_STAND - NET_BACK * 3.0},
			{"do": "call", "fn": _begin_hand.bind(Hand.NET_REACH, 0)},
			{"do": "reach", "side": "Left", "at": QUAD_POS + _hide.grip_at(0.0), "ramp": 0.45, "hold": 0.1, "lean": 0.5},
			{"do": "until", "pred": func() -> bool: return net_contact_error() <= NET_CONTACT_M, "timeout": 1.2},
			{"do": "call", "fn": _reveal_quad},
			{"do": "until", "pred": func() -> bool: return _hand == Hand.FREE, "timeout": 6.0},
			{"do": "release", "side": "Left", "ramp": 0.45, "t": 0.5}])
	steps.append_array([
		{"do": "until", "pred": func() -> bool: return _hold <= 0.0},
		{"do": "call", "fn": func() -> void: _begin_carry_line("vo_lb_quad_ok")}])
	return steps


func _begin_hand(what: int, fir: int) -> void:
	_hand = what
	_hand_t = 0.0
	_fir_i = fir
	_net_wrist = Vector3.INF
	if what == Hand.FIR_SWING:
		_fir_from = Ep2BullHero.final_grip_world(_bull)
		_hide.take_fir(fir)
		_sfx3d("ep2_leaves_pull", _fir_from, -6.0)
		_bull.face_point(QUAD_POS + (Ep2QuadCamouflage.FIRS[fir][2] as Vector3) + Vector3(1.0, 0.0, 0.0))


## Where his fist belongs now (world): on the leaning stem, swinging it out to his side, or on the net's edge as it comes.
func _net_point() -> Vector3:
	if _hide == null:
		return QUAD_POS
	match _hand:
		Hand.FIR_REACH:
			return QUAD_POS + _hide.fir_grip(_fir_i)
		Hand.FIR_SWING:
			var body := Basis(Vector3.UP, _bull.facing)
			var out: Vector3 = _bull.global_position + body * Vector3(0.62, 0.0, 0.80) + Vector3.UP * 1.95
			var k: float = smoothstep(0.0, 1.0, _hand_t / FIR_SWING_S)
			return _fir_from.lerp(out, k)
		Hand.NET_REACH, Hand.NET_PULL:
			return QUAD_POS + _hide.grip_at(maxf(_reveal_t, 0.0))
	return Ep2BullHero.final_grip_world(_bull)


func _net_wrist_target() -> Vector3:
	return Ep2BullHero.wrist_for_fist_at(_bull, _net_point()) if _bull != null else _net_point()


## His fist to what it holds (final drawn pose, metres): a piece may only move on contact.
func net_contact_error() -> float:
	return Ep2BullHero.final_grip_world(_bull).distance_to(_net_point()) if _bull != null else INF


func _tick_net_hand() -> void:
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero") as Ep2BullHero if _bull else null
	if hero != null and hero.hip != null:
		hero.hip.rifle_up = 0.6 * _bull.reach_weight("Left") if _beat == Beat.REVEAL else 0.0
	if _beat != Beat.REVEAL or _bull == null or _hand == Hand.FREE or _bull.reach_weight("Left") <= 0.05:
		_net_wrist = Vector3.INF
		return
	_net_wrist = _net_wrist.lerp(_net_wrist_target(), 0.6 if _hand == Hand.NET_PULL else 0.35) if _net_wrist.is_finite() else _net_wrist_target()
	_bull.retarget_reach("Left", _net_wrist)


func _reveal_quad() -> void:
	_reveal_t = 0.0
	_begin_hand(Hand.NET_PULL, 0)
	_sfx("ep2_leaves_pull")
	_noise(QUAD_POS, 10.0, "leaves")


## Lil Blunt steps up to where he can see the work, unless the quad or Inferno's ground lies between.
func _watch_from_beside() -> void:
	var to: Vector3 = QUAD_POS + WATCH_SPOT
	if _player_pos.z > QUAD_POS.z - 3.5 or _player_pos.distance_to(to) < 0.8:
		return
	_glide_to(to, FPS_EYE_HEIGHT, _player_pos.distance_to(to) / 2.4)


func _approach_quad() -> void:
	# Close the actual distance on foot before climbing; no long camera flight through the bike.
	var passenger := QUAD_POS + Vector3(-1.4, 0.0, -1.9)
	_glide_to(passenger, FPS_EYE_HEIGHT, maxf(0.6, _player_pos.distance_to(passenger) / 3.2))
	_bull.walk_to(QUAD_POS + MOUNT_SIDE, 3.0, PackedVector2Array([Vector2(QUAD_POS.x + MOUNT_WAY.x, QUAD_POS.z + MOUNT_WAY.z)]))


func _mount() -> void:
	Ep2SectionMusic.enter(self, MUSIC, QUAD_MUSIC_FADE)       # the lift's song blends into Deep Mining 3 as the engine starts: no cut
	_sfx("ep2_quad_start")
	if _quad_light:
		_quad_light.light_energy = 6.0
	_bull_swing_on()
	_glide_to(_seat_position(), BACK_EYE, 1.0, 0.35)
	# while he climbs on his eye turns to the road ahead (a passenger looks where the quad will go)
	var f := Vector3(sin(_quad_yaw), 0.0, cos(_quad_yaw))
	look_toward(_seat_position() + f * 25.0 + Vector3(0.0, BACK_EYE, 0.0), 3.2)
	_noise(QUAD_POS, ENGINE_HEARING, "engine")          # the engine starts: the near wood hears it (Sniffer comes running)


func _fade(goal: float, seconds: float) -> void:
	if _hud:
		_hud.fade_to(goal, seconds)


func _begin_ride() -> void:
	release_look()
	release_camera()
	_riding = true
	_ride_done = false
	_town_music_started = false
	cam_distance = 7.5
	cam_height = 2.4
	_bull.stop()
	quad_posture = Ep2TownQuad.QuadPosture.ALERT      # M1: every (re)start of the ride begins in the bears' road
	if _bull.current_clip() != BULL_SIT_CLIP:
		_bull_mount()
	_bull_swing = {}
	_glide = {}
	if _ride_pts.is_empty():
		_build_ride_path()
	_quad_yaw_prev = _quad_yaw
	_ride_s = 0.0
	_ride_speed = 0.0
	_road_lines.clear()
	if _engine:
		_engine.volume_db = -7.0
		_engine.play()
	_seat_riders()
	if _hud:
		_hud.objective = "Hold on and shoot back - bears on the road."
	_start_show([FacilityShow._say("vo_bull_road_start", 0.2), FacilityShow._say("vo_lb_road_go", 0.2)])
	prebuild_requested.emit("gold_town")          # the town builds behind the ride (one invisible cut at the drop-off)


## Where Lil Blunt kneels on the rack, for the quad's current pose.
func _seat_position() -> Vector3:
	var f := Vector3(sin(_quad_yaw), 0.0, cos(_quad_yaw))
	var r := Vector3(-f.z, 0.0, f.x)                 # the rider's right
	var base: Vector3 = _quad.position
	if _quad_modelled:
		return base + f * BACK_F + r * BACK_SIDE + Vector3(0.0, SEAT_TOP, 0.0)
	return base - f * 2.1 + r * SEAT_SIDE + Vector3(0.0, 1.1, 0.0)


## Inferno's actor origin when he sits on the saddle.
func _bull_seat_position() -> Vector3:
	var f := Vector3(sin(_quad_yaw), 0.0, cos(_quad_yaw))
	var base: Vector3 = _quad.position
	if _quad_modelled:
		var hips_at: Vector3 = base + f * BULL_SEAT_F + Vector3(0.0, SEAT_TOP_DRIVER + 0.10, 0.0)
		return hips_at - Basis(Vector3.UP, _quad_yaw) * BULL_HIPS
	return base + f * 0.55 + Vector3(0.0, 0.62, 0.0)


func _seat_riders() -> void:
	var f := Vector3(sin(_quad_yaw), 0.0, cos(_quad_yaw))
	var r := Vector3(-f.z, 0.0, f.x)
	var base: Vector3 = _quad.position
	_bull.position = _bull_seat_position()
	_bull.clear_face_goal()
	_bull.facing = _quad_yaw
	_bull.rotation.y = _quad_yaw
	if _quad_modelled:
		if BULL_GRIPS_IK:
			_bull.reach("Left", base + f * GRIP_F - r * GRIP_X + Vector3(0.0, GRIP_U, 0.0), 0.5, BULL_LEAN)
			_bull.reach("Right", base + f * GRIP_F + r * GRIP_X + Vector3(0.0, GRIP_U, 0.0), 0.5, BULL_LEAN)
		Ep2TownQuad.hands_on_bars(_bull, _quad)
		eye_height = BACK_EYE
	_player_pos = _seat_position()
	_player_yaw = _quad_yaw
	_ground_y = _player_pos.y
	_vel_y = 0.0


## Inferno sits on the quad (the seated clip, frozen).
func _bull_mount() -> void:
	if not _quad_modelled or _bull == null:
		return
	_bull.add_all_clips(SmeltingFacilityChamber.BULL_SIT_CLIPS)
	if _bull.anim != null and _bull.anim.has_animation(BULL_SIT_CLIP):
		_bull.play(BULL_SIT_CLIP, 0.0, 0.0)
		_bull.anim.seek(Ep2TownQuad.sit_at(quad_posture), true)       # M1: the fold while bears hold the road
	Ep2TownQuad.hands_on_bars(_bull, _quad)
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero") as Ep2BullHero
	if hero != null:
		hero.ride_stow_from_hands()
		hero.at_ease = true


## ...and gets off (standing idle, hands free) at the ridge.
func _bull_dismount() -> void:
	if _bull == null:
		return
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero") as Ep2BullHero
	if hero != null:
		hero.ride_hand_over()
	_bull.release("Left", 0.2)
	_bull.release("Right", 0.2)
	Ep2TownQuad.hands_on_bars(_bull, null, 0.0)
	if _bull.anim != null:
		_bull.anim.speed_scale = 1.0
	_bull.play(BULL_IDLE, 1.0, 0.25)


## He swings a leg over: from where he stands beside the quad up onto the saddle in one arc, sitting down on the way.
func _bull_swing_on() -> void:
	_bull.stop()
	_bull.clear_face_goal()
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero") as Ep2BullHero
	if hero != null:
		hero.at_ease = false                     # both hands on the rifle before he sits down with it
	_bull_swing = {"from": _bull.position, "to": _bull_seat_position(), "t": 0.0, "dur": 0.85, "yaw0": _bull.facing, "yaw1": _quad_yaw,
		"on": true, "switched": false, "arc": 0.45}


## ...and off again at the ridge: down beside the front wheel, standing, then up to the ferns.
func _bull_swing_off(walk_to_p: Vector3) -> void:
	var f := Vector3(sin(_quad_yaw), 0.0, cos(_quad_yaw))
	var r := Vector3(-f.z, 0.0, f.x)
	var down: Vector3 = _quad.position - r * 1.5 + f * 0.3
	down.y = 0.0
	_bull_swing = {"from": _bull.position, "to": down, "t": 0.0, "dur": 0.7, "yaw0": _bull.facing, "yaw1": _quad_yaw - 0.6,
		"on": false, "switched": false, "arc": 0.25, "then": walk_to_p}


func _tick_bull_swing(delta: float) -> void:
	if _bull_swing.is_empty() or _bull == null:
		return
	var t: float = float(_bull_swing["t"]) + delta
	_bull_swing["t"] = t
	var k: float = clampf(t / float(_bull_swing["dur"]), 0.0, 1.0)
	var e: float = k * k * (3.0 - 2.0 * k)
	var from: Vector3 = _bull_swing["from"]
	var to: Vector3 = _bull_swing["to"]
	_bull.position = from.lerp(to, e) + Vector3(0.0, float(_bull_swing["arc"]) * sin(PI * e), 0.0)
	_bull.facing = lerp_angle(float(_bull_swing["yaw0"]), float(_bull_swing["yaw1"]), e)
	_bull.rotation.y = _bull.facing
	if not bool(_bull_swing["switched"]):
		if bool(_bull_swing["on"]) and k >= 0.55:
			_bull_swing["switched"] = true
			_bull_mount()
		elif not bool(_bull_swing["on"]) and k >= 0.3:
			_bull_swing["switched"] = true
			_bull_dismount()
	if k >= 1.0:
		var then: Variant = _bull_swing.get("then", null)
		_bull_swing = {}
		if then is Vector3:
			_bull.walk_to(then, 1.4)


## The player's eye moves (no cut, no blink) from where he is to `to` with eye height `eye1`: onto the quad, off it at the ridge.
func _glide_to(to: Vector3, eye1: float, dur: float, arc: float = 0.0) -> void:
	_glide = {"from": _player_pos, "to": to, "eye0": eye_height, "eye1": eye1, "t": 0.0, "dur": maxf(dur, 0.05), "arc": arc}


func _tick_glide(delta: float) -> void:
	if _glide.is_empty():
		return
	var t: float = float(_glide["t"]) + delta
	_glide["t"] = t
	var k: float = clampf(t / float(_glide["dur"]), 0.0, 1.0)
	var e: float = k * k * (3.0 - 2.0 * k)
	var from: Vector3 = _glide["from"]
	var to: Vector3 = _glide["to"]
	_player_pos = from.lerp(to, e) + Vector3(0.0, float(_glide["arc"]) * sin(PI * e), 0.0)
	eye_height = lerpf(float(_glide["eye0"]), float(_glide["eye1"]), e)
	_ground_y = _player_pos.y
	_vel_y = 0.0
	if k >= 1.0:
		_glide = {}


func is_gliding() -> bool:
	return not _glide.is_empty()


# --- per-frame --------------------------------------------------------------------------------------------------------

func _tick(delta: float) -> void:
	if _protected_trace.retaliation.active:
		_protected_trace.retaliation.step(delta)
		return
	_warn_cd = maxf(0.0, _warn_cd - delta)
	_stay_cd = maxf(0.0, _stay_cd - delta)
	_bark_cd = maxf(0.0, _bark_cd - delta)
	_invuln = maxf(0.0, _invuln - delta)
	if _ammo_snapshot.is_empty() and _vm != null:
		_ammo_snapshot = [_vm.gun.rounds, _vm.gun.reserve]
		_armory_snapshot = armory.snapshot()
	_player_vel = (_player_pos - _prev_player) / maxf(delta, 0.0001)
	_prev_player = _player_pos
	_tick_flashes(delta)
	if _hud != null:
		if not _hud.search_requested.is_connected(_search_nearby):
			_hud.search_requested.connect(_search_nearby)
		var dude_prompt: bool = _stable_interaction_allowed() and _stable_yard != null and _stable_yard.can_talk(_player_pos)
		if dude_prompt:
			_hud.set_search_prompt("Talk to Dude [E]" if TouchUi.keys_shown() else "Talk to Dude")
		else:
			var body: Ep2BearBrain = _nearby_corpse()
			_hud.set_search_prompt("Search %s [E]" % body.display_name() if body != null else "")
		_stable_prompt_shown = dude_prompt
	if _failing:
		if wolves != null:
			wolves.tick(delta)                     # the pack does not freeze over him while the screen goes down
		_tick_fail(delta)
		return
	_tick_glide(delta)
	_tick_bull_swing(delta)
	_tick_cover(delta)
	_tick_bears(delta)
	if rim != null:
		rim.tick(delta)
		wolves.tick(delta)
	_tick_bull_rounds(delta)
	_tick_arrows(delta)
	_tick_player_arrows(delta)
	_tick_footsteps(delta)
	_tick_rustle(delta)
	_tick_riders(delta)
	_tick_town_people(delta)
	if _wildlife != null:
		_wildlife._centre = Vector3(_player_pos.x, 0.0, _player_pos.z)      # the birds keep to the stretch of wood he is in
		_wildlife.step(delta)
	if _world_revisit: return
	match _beat:
		Beat.SNEAK:
			_tick_bull_defence(delta)
			_tick_sneak(delta)
		Beat.RIDE:
			_tick_bull_ride_cover(delta)
			_tick_ride(delta)
		Beat.DROPOFF:
			_tick_dropoff(delta)


func _tick_sneak(delta: float) -> void:
	_bull_chat_cd = maxf(0.0, _bull_chat_cd - delta)
	_bull_wait_lock = maxf(0.0, _bull_wait_lock - delta)
	if _bull_alarm or not _bull_swing.is_empty():
		return
	var trail: Array = SNEAK_TRAIL
	var target2: Vector2 = trail[_sneak_i]
	var bull2 := Vector2(_bull.position.x, _bull.position.z)
	var walk2: Vector2 = _bridge_lane(bull2, target2)         # the trail point itself, or the end of the boards first
	var bt := Vector3(walk2.x, 0.0, walk2.y)
	var gap: float = _trail_s(Vector2(_player_pos.x, _player_pos.z)) - _trail_s(bull2)      # > 0: Lil Blunt is AHEAD of him on the trail
	var dist_player: float = Vector2(_bull.position.x - _player_pos.x, _bull.position.z - _player_pos.z).length()
	var at_end: bool = _sneak_i >= trail.size() - 1 and bull2.distance_to(Vector2((trail[trail.size() - 1] as Vector2).x, (trail[trail.size() - 1] as Vector2).y)) < 1.6
	var want_pace: float = 1.9
	if _show_active:
		pass
	elif at_end:
		# at the thicket he does wait for him - the reveal is theirs together
		if dist_player > 8.0:
			if _bull.is_walking():
				_bull.stop()
			_bull.face_point(_player_pos)
			_bull_chat(BULL_WAIT, 12.0, 20.0)
		else:
			_bull_wait_t = 0.0
			_bull_waiting = false
			_advance_to(Beat.REVEAL)
			return
	elif gap > 3.5 and dist_player > 4.0:
		# he is out in front: Inferno lets him scout, says so once in a while, and keeps his own pace
		_bull_wait_t = 0.0
		_bull_waiting = false
		if gap > 6.0:
			_bull_chat(BULL_AHEAD, 18.0, 34.0)
		want_pace = 2.3
		_bull_walk_pace(bt, want_pace)
	elif dist_player > 8.0 and gap < -2.0:
		if _bull_wait_lock <= 0.0:
			# a look back and a short wait ...
			_bull_wait_t += delta
			_bull_waiting = true
			if _bull.is_walking():
				_bull.stop()
			_bull.face_point(_player_pos)
			if _bull_wait_t > 0.8:
				_bull_chat(BULL_WAIT, 22.0, 38.0)
			if _bull_wait_t > 3.8:
				# ... then he gets on with it: he is a grown man, he strolls on and Lil Blunt catches up
				_bull_wait_lock = 16.0
				_bull_wait_t = 0.0
				_bull_waiting = false
		else:
			_bull_walk_pace(bt, 1.25)
	else:
		_bull_wait_t = 0.0
		_bull_waiting = false
		_bull_walk_pace(bt, want_pace)
		_bull_chat(BULL_EASY, 40.0, 75.0)
	if bull2.distance_to(target2) < 0.35:
		_sneak_i += 1
		_intro_scout_at(_sneak_i)
		if _sneak_i >= trail.size():
			_sneak_i = trail.size() - 1
			if dist_player < 8.0:
				_advance_to(Beat.REVEAL)
			return


## Walk toward `bt` at `pace` (re-issued when the pace changes, so a stroll turns into a stride and back without a stop).
func _bull_walk_pace(bt: Vector3, pace: float) -> void:
	if not _bull.is_walking() or absf(_bull_pace - pace) > 0.05:
		_bull_pace = pace
		_bull.walk_to(bt, pace)


## One unprompted line from `pool`, rotating (never the same line twice running), then silence for a random `cd_min`..`cd_max` seconds.
func _bull_chat(pool: Array, cd_min: float, cd_max: float) -> bool:
	if _bull_chat_cd > 0.0 or _hold > 0.0 or _show_active:
		return false
	var key: String = str(pool[0])
	var i: int = int(_line_idx.get(key, _rng.randi() % pool.size()))
	_line_idx[key] = (i + 1) % pool.size()
	_bull_chat_cd = _rng.randf_range(cd_min, cd_max)
	_begin_carry_line(str(pool[i % pool.size()]))
	return true


## Arc length along the sneak trail of the point nearest `p` (how far along the trail someone is, whatever side of it he wandered to).
func _trail_s(p: Vector2) -> float:
	var tr: Array = SNEAK_TRAIL
	if _sneak_arc.is_empty():
		_sneak_arc.append(0.0)
		for i in range(1, tr.size()):
			_sneak_arc.append(_sneak_arc[i - 1] + (tr[i] as Vector2).distance_to(tr[i - 1] as Vector2))
	var best_d: float = 1e9
	var best_s: float = 0.0
	for i in range(tr.size() - 1):
		var a: Vector2 = tr[i]
		var ab: Vector2 = (tr[i + 1] as Vector2) - a
		var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var d: float = p.distance_to(a + ab * t)
		if d < best_d:
			best_d = d
			best_s = _sneak_arc[i] + ab.length() * t
	return best_s


## Inferno names the scout they are passing (a quiet aside, only if that bear is alive and has not noticed them).
func _intro_scout_at(i: int) -> void:
	for b in _bears:
		var br: Ep2BearBrain = b
		if int(br.p.get("intro_at", -1)) != i or _intro_done.has(br.display_name()):
			continue
		_intro_done[br.display_name()] = true
		if br.is_unaware() and _hold <= 0.0:
			_begin_carry_line(str(br.p["intro"]))


## The bears live: dormant far away (hidden, not processed), awake near Lil Blunt - routine, senses (sight 5x a second with the trees
## in the way, hearing from the world's noise events), combat. Their snores and page turns are 3D sounds.
func _tick_bears(delta: float) -> void:
	_sense_acc += delta
	var sense: bool = _sense_acc >= 0.2
	if sense:
		_sense_acc = 0.0
	var pl: Vector3 = _player_pos
	var exposure: float = _exposure()
	_assign_attack_budget()
	for b in _bears:
		var br: Ep2BearBrain = b
		var a: Ep2Actor = br.actor
		if a == null or not is_instance_valid(a):
			continue
		var d: float = Vector2(a.position.x - pl.x, a.position.z - pl.z).length()
		var on: bool = d < BEAR_ACTIVE_R
		if on != a.visible:
			a.visible = on
			a.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		if not on:
			continue
		br.lead = Vector3(_player_vel.x, 0.0, _player_vel.z) * 0.7 if _riding else Vector3.ZERO
		if sense and not br.is_dead():
			var blocked: bool = d > 3.0 and _los_blocked(Vector2(a.position.x, a.position.z), Vector2(pl.x, pl.z))
			br.has_los = not blocked
			br.look(pl, exposure, blocked, 0.2)
			if not _riding:
				br.smell(pl, WIND_DIR.normalized(), 0.2)
		br.step(delta, pl)
		if not br.is_dead() and a.is_walking():
			_push_out_of_trees(a)
		_bear_ambience(br, d)


## How visible Lil Blunt is right now (sight meter rate): still / walking / running, on a roaring quad, belly-down on the ridge.
func _exposure() -> float:
	if _riding:
		return 1.0
	if _moving:
		return 1.0 if _run_input else 0.55
	return 0.3


## The active-attack budget: only the nearest few archers may draw on him at once (contract: no overlapping attack spam).
func _assign_attack_budget() -> void:
	var archers: Array = []
	for b in _bears:
		var br: Ep2BearBrain = b
		if br.role() == "archer" and br.is_alert():
			archers.append(br)
	archers.sort_custom(func(x: Ep2BearBrain, y: Ep2BearBrain) -> bool:
		return x.actor.position.distance_squared_to(_player_pos) < y.actor.position.distance_squared_to(_player_pos))
	for i in archers.size():
		(archers[i] as Ep2BearBrain).may_attack = i < ARCHERS_AT_ONCE


func _bear_ambience(br: Ep2BearBrain, d: float) -> void:
	var a: Ep2Actor = br.actor
	var st: String = Ep2BearKit.pose_name(a)
	var snore: AudioStreamPlayer3D = a.get_meta("snore") if a.has_meta("snore") else null
	if st == "sleep" and d < 40.0:
		if snore == null:
			var s: AudioStream = _sound("ep2_bear_snore")
			if s != null:
				snore = AudioStreamPlayer3D.new()
				snore.name = "Snore"
				if s is AudioStreamMP3:
					(s as AudioStreamMP3).loop = true
				snore.stream = s
				snore.bus = "SFX"
				snore.volume_db = -4.0
				snore.unit_size = 5.0
				snore.max_distance = 40.0
				snore.pitch_scale = float(br.p.get("pitch", 1.0))
				a.add_child(snore)
				snore.position = Vector3(0.0, 0.6, 0.0)
				a.set_meta("snore", snore)
		if snore != null and not snore.playing:
			snore.play()
	elif snore != null and snore.playing:
		snore.stop()
	if st == "sit_read" and d < 25.0:
		var page: int = int(float(a.get_meta("pose_t", 0.0)) / 7.0)
		if page != int(a.get_meta("page", 0)):
			a.set_meta("page", page)
			_sfx3d("ep2_page_flip", a.global_position + Vector3(0.0, 1.0, 0.0), -8.0, 1.0, 25.0)


## A bear on the move slides round a trunk instead of walking through it.
func _push_out_of_trees(a: Ep2Actor) -> void:
	var q := Vector2(a.position.x, a.position.z)
	for t in _trees_near(q, 1):
		var tp: Vector2 = t[0]
		var r: float = float(t[1]) + 0.45
		var dv: Vector2 = q - tp
		if dv.length() < r:
			q = tp + (dv.normalized() if dv.length_squared() > 1e-6 else Vector2(1.0, 0.0)) * r
	# a bear (or Inferno) walks round a rock or a fallen snag rather than through it; knee-high stones he steps over
	var held: Vector3 = _obstacles.resolve(Vector3(a.position.x, 0.0, a.position.z) + Vector3(0.0, 0.2, 0.0), Vector3(q.x, 0.2, q.y))
	a.position.x = held.x
	a.position.z = held.z


## Footsteps are world noise: a walker is heard only right beside a bear, a runner across a clearing.
func _tick_footsteps(delta: float) -> void:
	if _riding or not _moving or not has_player_control():
		_step_acc = 0.0
		return
	_step_acc += delta
	var every: float = 0.32 if _run_input else 0.55
	if _step_acc >= every:
		_step_acc = 0.0
		_noise(_player_pos, HEARING if _run_input else WALK_NOISE, "run" if _run_input else "step")


func _register_ferns(mmi: MultiMeshInstance3D, xforms: Array) -> void:
	for i in xforms.size():
		var xf: Transform3D = xforms[i]
		var k := Vector2i(floori(xf.origin.x / 4.0), floori(xf.origin.z / 4.0))
		if not _fern_cells.has(k):
			_fern_cells[k] = []
		(_fern_cells[k] as Array).append([xf.origin.x, xf.origin.z, RUSTLE_FERN_R * xf.basis.get_scale().x, mmi.multimesh, i, xf])


## The fern he is pushing through right now, or [] (his body is ~0.25 m wide).
func fern_at(p: Vector3) -> Array:
	var c := Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for f in _fern_cells.get(Vector2i(c.x + dx, c.y + dz), []):
				if Vector2(p.x - float(f[0]), p.z - float(f[1])).length() < float(f[2]) + 0.2:
					return f
	return []


## How hard he is going through the undergrowth, 0..1: creeping (aiming) ~0, the sneak's walk ~0.3, a run 1.
func rustle_intensity() -> float:
	if not _moving:
		return 0.0
	return clampf(inverse_lerp(walk_speed * 0.5, RUN_SPEED, _current_speed()), 0.0, 1.0)


func _tick_rustle(delta: float) -> void:
	_rustle_cd = maxf(0.0, _rustle_cd - delta)
	_tick_fern_shakes(delta)
	if _riding or not _moving or not has_player_control() or not _glide.is_empty() or _player_pos.y > 0.5:
		_in_fern = false
		return
	var fern: Array = fern_at(_player_pos)
	if fern.is_empty():
		_in_fern = false
		return
	if _in_fern and _rustle_cd > 0.0:
		return
	_in_fern = true
	var k: float = rustle_intensity()
	_rustle_cd = lerpf(0.65, 0.3, k)
	_rustles += 1
	_sfx3d("ep2_fern_rustle_0%d" % (1 + _rustles % 2), _player_pos + Vector3(0.0, 0.4, 0.0), lerpf(-20.0, -3.0, k),
		0.92 + 0.16 * _rng_unit(), lerpf(14.0, 30.0, k))
	_shake_fern(fern, 0.35 + 0.65 * k)
	# loudness carries with the square of the pace: a careful walk stays near RUSTLE_WALK_M, a run reaches RUSTLE_RUN_M
	_last_rustle_m = lerpf(RUSTLE_WALK_M, RUSTLE_RUN_M, k * k)
	_noise(_player_pos, _last_rustle_m, "rustle")


func rustle_count() -> int:
	return _rustles


func _rng_unit() -> float:
	return fposmod(sin(float(_rustles) * 12.9898) * 43758.5453, 1.0)


func _shake_fern(fern: Array, strength: float) -> void:
	var mm: MultiMesh = fern[3]
	var i: int = fern[4]
	for sh in _fern_shakes:
		if sh[0] == mm and int(sh[1]) == i:
			sh[3] = 0.0
			sh[4] = maxf(float(sh[4]), strength)
			return
	if _fern_shakes.size() >= 8:
		var old: Array = _fern_shakes.pop_front()
		(old[0] as MultiMesh).set_instance_transform(int(old[1]), old[2])
	_fern_shakes.append([mm, i, fern[5], 0.0, strength])          # its placed transform (never read back from the GPU)


func _tick_fern_shakes(delta: float) -> void:
	for n in range(_fern_shakes.size() - 1, -1, -1):
		var sh: Array = _fern_shakes[n]
		sh[3] = float(sh[3]) + delta
		var t: float = sh[3]
		var base: Transform3D = sh[2]
		if t >= 0.9:
			(sh[0] as MultiMesh).set_instance_transform(int(sh[1]), base)
			_fern_shakes.remove_at(n)
			continue
		var a: float = 0.22 * float(sh[4]) * exp(-4.0 * t) * sin(t * 26.0)
		var b2 := Basis(Vector3(1.0, 0.0, 0.3).normalized(), a) * base.basis
		(sh[0] as MultiMesh).set_instance_transform(int(sh[1]), Transform3D(b2, base.origin))


## A sound at `at` carrying `radius` metres. Returns how many bears it newly put on guard. In the stealth beats that is a NOISE HIT
## (Inferno shushes / hisses); on the road it is just the fight.
func _noise(at: Vector3, radius: float, kind: String) -> int:
	var n: int = 0
	for b in _bears:
		var br: Ep2BearBrain = b
		if br.is_dead() or not br.actor.visible:
			continue
		var was: int = br.aware
		br.hear(at, radius, kind)
		if (was == Ep2BearBrain.Aware.UNAWARE or was == Ep2BearBrain.Aware.SEARCH) and br.aware != was:
			n += 1
			_sfx3d("ep2_bear_growl_%d" % (1 + (br.actor.get_instance_id() % 3)), br.actor.global_position + Vector3(0.0, 1.6, 0.0),
				-2.0, float(br.p.get("pitch", 1.0)), 45.0)
	if n > 0 and kind not in ["engine", "leaves", "bull_shot"] and (_beat == Beat.SNEAK or _beat == Beat.REVEAL):
		_noise_hits += 1
		if _warn_cd <= 0.0:
			_warn_cd = 14.0
			var shot: bool = kind == "shot"
			if _hud:
				_hud.toast("A SHOT CARRIES!" if shot else "SHH! WALK SOFT", 2.0)
			# a hiss is urgent: it cuts whatever he was saying
			var qi: int = int(_line_idx.get("quiet", 0))
			_line_idx["quiet"] = qi + 1
			_bull_chat_cd = maxf(_bull_chat_cd, 12.0)
			_begin_carry_line(_bull_shot_line() if shot else str(BULL_QUIET[qi % BULL_QUIET.size()]))
	return n


## Inferno's warning after a shot, naming the gun in Lil Blunt's hands. A gun he has no recorded name for, or a clip that has not
## streamed in yet, gets the warning that names none.
func _bull_shot_line() -> String:
	var id: String = str(BULL_SHOT_BY_GUN.get(armory.equipped, ""))
	return id if id != "" and Ep2TownVoiceBank.stream(id) != null else BULL_SHOT


## Inferno defends him: a bear that has seen them and comes on, he levels his rifle and fires (no arm IK - the rifle pivots in his
## fist, his arm stays as sculpted). His shots are world noise too. When the threat is gone he takes up the trail again.
func _tick_bull_defence(delta: float) -> void:
	if _bull == null:
		return
	_bull_fire_cd = maxf(0.0, _bull_fire_cd - delta)
	var threat: Ep2BearBrain = null
	var best: float = 40.0
	var near_player: bool = false
	for b in _bears:
		var br: Ep2BearBrain = b
		if not br.is_alert() or br.is_dead():
			continue
		var d: float = br.actor.position.distance_to(_bull.position)
		var dp: float = br.actor.position.distance_to(_player_pos)
		var pressing: bool = dp < BEAR_PRESSING_R
		near_player = near_player or pressing
		var score: float = d - (14.0 if pressing else 0.0)
		if score < best and d < 40.0 and not _los_blocked(Vector2(_bull.position.x, _bull.position.z), Vector2(br.actor.position.x, br.actor.position.z)):
			best = score
			threat = br
	var struggling: bool = _health < HEALTH_MAX or near_player
	if threat == null:
		if near_player and _health < HEALTH_MAX:
			# no clear line from where he stands: he steps toward Lil Blunt to get one
			var toward: Vector3 = (_player_pos - _bull.position)
			toward.y = 0.0
			if toward.length() > 5.0:
				_bull.walk_to(_bull.position + toward.normalized() * minf(toward.length() - 3.5, 6.0), 3.4)
		if _bull_alarm:
			_bull_calm_t += delta
			if _bull_calm_t > 2.5:
				_bull_alarm = false
				_bull_waiting = false
		return
	_bull_calm_t = 0.0
	if not _bull_alarm:
		_bull_alarm = true
		_bull.stop()
		_bull_fire_cd = 0.5 if struggling else 0.9
		if _bark_cd <= 0.0:
			_bark_cd = 8.0
			if _health <= 1:
				var ci0: int = int(_line_idx.get("cover", 0))
				_line_idx["cover"] = ci0 + 1
				_begin_carry_line(str(BULL_COVER[ci0 % BULL_COVER.size()]))      # Lil Blunt is on his last heart: not "he's seen us", "I've got you"
			else:
				_begin_carry_line("vo_bull_spotted")
	elif struggling and _health <= 1 and _bark_cd <= 0.0 and _hold <= 0.0:
		_bark_cd = 10.0
		var ci: int = int(_line_idx.get("cover", 0))
		_line_idx["cover"] = ci + 1
		_begin_carry_line(str(BULL_COVER[ci % BULL_COVER.size()]))
	if _bull.is_walking():
		_bull.stop()                                   # he plants his feet to shoot
	_bull.face_point(threat.actor.position)
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero")
	if hero:
		hero.aim_at(_bear_chest(threat))
	if _bull_fire_cd <= 0.0 and _bull_fire_at(threat, 0.72 if struggling else 0.55):
		_bull_fire_cd = (1.0 + _rng.randf() * 0.4) if struggling else (1.6 + _rng.randf() * 0.6)


const RIDE_STEADY_RANGE := 11.0            # a bear further than this, on a straight, gets a steadier shot
const RIDE_HANDS_OFF_EASE := 0.2           # the quad's speed target drops by a fifth while his left hand is off its bar
var _ride_bear: Ep2BearBrain = null
var _ride_chance: float = 0.5


func _tick_bull_ride_cover(delta: float) -> void:
	_bull_ride_cd = maxf(0.0, _bull_ride_cd - delta)
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero") as Ep2BullHero if _bull != null else null
	if hero != null and hero.ride_busy():
		if _ride_bear != null and not _ride_bear.is_dead():
			hero.ride_target = _bear_chest(_ride_bear)
			if hero.ride_shot_waiting() and _bull_fire_at(_ride_bear, _ride_chance):
				hero.take_ride_shot()
		return
	if _bull_ride_cd > 0.0 or _bull == null or _player_pos.z > FOREST_END_Z:
		return
	var best: Ep2BearBrain = null
	var best_d: float = 1e9
	var hurt: bool = _health < HEALTH_MAX
	for b in _bears:
		var br: Ep2BearBrain = b
		if br.is_dead() or not br.is_alert() or not br.actor.visible:
			continue
		var d: float = br.actor.position.distance_to(_player_pos)
		var reach: float = 26.0 if hurt else 11.0
		if br.role() == "archer" and not hurt:
			continue                                                       # an archer at range is for Lil Blunt to answer unless he is hurt
		if d < reach and d < best_d:
			best_d = d
			best = br
	if best == null:
		return
	var aim_at: Vector3 = _bear_chest(best)
	var hip: Ep2BullHipFire = Ep2BullHipFire.of(_bull)
	if hero != null and hip != null and hip.gun_valid and hip.bars >= 0.999:
		var to: Vector3 = aim_at - hip.gun_rest * Ep2BullHipFire.FORE_GRIP
		var yaw: float = Vector3(sin(_quad_yaw), 0.0, cos(_quad_yaw)).signed_angle_to(Vector3(to.x, 0.0, to.z).normalized(), Vector3.UP)
		var straight: bool = absf(angle_difference(float(_ride_sample(_ride_s)[1]), float(_ride_sample(_ride_s + 14.0)[1]))) < 0.15
		if yaw < Ep2BullHipFire.RIDE_YAW_MIN or yaw > Ep2BullHipFire.RIDE_YAW_MAX:
			_bull_ride_cd = 0.3                                            # the mount does not swing that far: look again in a moment
			return
		if not hero.ride_shoot(aim_at):
			return
		_ride_bear = best
		_ride_chance = 0.8 if best_d > RIDE_STEADY_RANGE and straight else (0.6 if hurt else 0.45)
	else:
		return                                                             # no rifle on the mount yet: nothing to shoot with
	_bull_ride_cd = (1.7 if hurt else 2.6) + _rng.randf() * 0.7
	_bull_ride_shots += 1
	if _health <= 1 and _bark_cd <= 0.0 and _hold <= 0.0:
		_bark_cd = 12.0
		var ci: int = int(_line_idx.get("cover", 0))
		_line_idx["cover"] = ci + 1
		_begin_carry_line(str(BULL_COVER[ci % BULL_COVER.size()]))


const BULL_KILL_SEEN_R := 45.0              # m: Lil Blunt can make out a bear that Inferno drops
const BULL_KILL_SEEN_ARC := 0.62            # rad either side of where he looks
const BEAR_PRESSING_R := 13.0
const FIR_SKIRT := 0.30                     # a young fir's boughs at eye level reach this share of its height
const BULL_TRACER_S := 0.16


## Lil Blunt can see for himself what happens to this bear: he is looking at it with no trunk between, or it is almost on him.
func _bear_in_his_sight(br: Ep2BearBrain) -> bool:
	var to: Vector3 = br.actor.position - _player_pos
	to.y = 0.0
	var d: float = to.length()
	if d < BEAR_PRESSING_R:
		return true
	var from := Vector2(_player_pos.x, _player_pos.z)
	var at := Vector2(br.actor.position.x, br.actor.position.z)
	return d < BULL_KILL_SEEN_R and absf(angle_difference(_look_yaw, atan2(to.x, to.z))) < BULL_KILL_SEEN_ARC \
		and not _los_blocked(from, at) and not _boughs_between(from, at)


## A young fir's boughs hang across the line at eye level.
func _boughs_between(a: Vector2, b: Vector2) -> bool:
	for tree in _trees:
		if float(tree[1]) < 0.5 and Geometry2D.get_closest_point_to_segment(tree[0], a, b).distance_to(tree[0]) < float(tree[2]) * FIR_SKIRT:
			return true
	return false


func _bear_chest(br: Ep2BearBrain) -> Vector3:
	return br.actor.global_position + Vector3(0.0, br.actor.height_m * 0.6, 0.0)


const BULL_ROUND_S := 0.10                 # s between the bang and the blow: the shot is seen before the bear is hurt
var _bull_rounds: Array = []               # Inferno's rounds on their way: [bear, seconds left, the wound from its chest]


## Inferno's round, the only way he hurts a bear: his gun goes off (or nothing happens and this is false), and the round lands a moment
## later. It only ever kills a bear in Lil Blunt's sight.
func _bull_fire_at(br: Ep2BearBrain, hit_chance: float = 0.55) -> bool:
	var target: Vector3 = _bear_chest(br)
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero")
	if hero == null or not hero.gun_on(target):
		return false
	_bull_shots += 1
	var muzzle: Vector3 = hero.fire_at(target)
	Ep2MuzzleBlast.fire(_visuals, muzzle, hero.barrel_axis())
	_bull_bang(muzzle)
	if _rng.randf() < hit_chance and (br.hp > 1 or _bear_in_his_sight(br)):
		var outward: Vector3 = _bull.global_position - target
		outward.y = 0.0
		if outward.length_squared() < 0.0001:
			outward = Vector3.FORWARD
		var wound: Vector3 = outward.normalized() * (0.52 * br.actor.height_m / 2.2)
		_tracer(muzzle, target + wound)
		_bull_rounds.append([br, BULL_ROUND_S, wound])
	else:
		var line: Vector3 = (target - muzzle).normalized()
		var wide: Vector3 = line.cross(Vector3.UP).normalized() * (1.0 if _bull_shots % 2 == 0 else -1.0)
		var past: Vector3 = target + wide * 0.9 + line * 9.0
		past.y = 0.02
		_tracer(muzzle, past)
		_mark_floor(muzzle, (past - muzzle).normalized(), SHOT_REACH, "round")
	_noise(_bull.position, SHOT_HEARING, "bull_shot")
	return true


func _tick_bull_rounds(delta: float) -> void:
	for i in range(_bull_rounds.size() - 1, -1, -1):
		var shot: Array = _bull_rounds[i]
		shot[1] = float(shot[1]) - delta
		if float(shot[1]) > 0.0:
			continue
		_bull_rounds.remove_at(i)
		var br: Ep2BearBrain = shot[0]
		if br.is_dead():
			continue
		var wound: Vector3 = shot[2]
		var at: Vector3 = _bear_chest(br) + wound
		_bear_blood(br, at, -wound.normalized())
		_sfx3d("ep2_bear_hit", at, 0.0, float(br.p.get("pitch", 1.0)), BEAR_CRY_R)
		if br.take_hit(_bull.position, "bull"):
			_claim_kill(br)


const BULL_BANG_DB := 4.0                  # as loud as Lil Blunt's own rifle
const BULL_BANG_NEAR := 24.0               # m within which it loses nothing


## The bang of his rifle: as loud as Lil Blunt's own anywhere near him, still a gunshot across the wood, and from Inferno's side. One plain
## player per ear, because the browser starts a 3D player at no volume and sets it a frame later: on a slow frame the crack is lost.
func _bull_bang(at: Vector3) -> void:
	var eye: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var to: Vector3 = at - eye.global_position if eye != null else Vector3.ZERO
	var side: float = to.normalized().dot(eye.global_transform.basis.x) if eye != null else 0.0      # -1 at his left ear, 1 at his right
	var far: float = minf(1.0, BULL_BANG_NEAR / maxf(to.length(), 0.01))
	for ear in [["left", side], ["right", -side]]:
		var st: AudioStream = _sound("ep2_inferno_shot_%s" % ear[0])
		if st == null:
			continue
		var p := AudioStreamPlayer.new()
		p.name = "BullBang_%s" % ear[0]
		p.stream = st
		p.bus = "SFX"
		p.volume_db = BULL_BANG_DB + linear_to_db(far * (1.0 - 0.7 * maxf(float(ear[1]), 0.0)))
		_visuals.add_child(p, true)
		p.play()
		p.finished.connect(p.queue_free)


## Inferno's kill is named as his.
func _claim_kill(br: Ep2BearBrain) -> void:
	_bull_kills += 1
	if _hud != null:
		_hud.toast("INFERNO SHOT %s" % str(br.p.get("name", "THE BEAR")).to_upper(), 2.6)


## The bright line of a round through the air, for a blink.
func _tracer(from: Vector3, to: Vector3) -> void:
	var long: float = from.distance_to(to)
	if long < 0.5:
		return
	var rod := CylinderMesh.new()
	rod.top_radius = 0.018
	rod.bottom_radius = 0.018
	rod.height = long
	rod.radial_segments = 5
	rod.rings = 1
	var n := MeshInstance3D.new()
	n.name = "Tracer"
	n.mesh = rod
	n.material_override = _glow(Color(1.0, 0.86, 0.55), 5.0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visuals.add_child(n, true)
	var up: Vector3 = (to - from) / long
	var side: Vector3 = up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
	n.global_transform = Transform3D(Basis(side, up, side.cross(up)), (from + to) * 0.5)
	_flashes.append([n, BULL_TRACER_S])


## The blow lands on the bear: blood and the wound where it struck him, and his body gives way along it.
func _bear_blood(br: Ep2BearBrain, at: Vector3, shot_dir: Vector3, kind: String = "round") -> void:
	if br == null or br.actor == null or _visuals == null:
		return
	var d: Vector3 = shot_dir.normalized() if shot_dir.length_squared() > 0.000001 else Vector3.FORWARD
	var size: float = clampf(br.actor.height_m / 1.8, 0.9, 1.6)
	BLOOD_FX.wound(attempt_fx_root(), br.actor, at, d, size, kind)
	br.struck(d, kind)


func _tick_flashes(delta: float) -> void:
	for i in range(_flashes.size() - 1, -1, -1):
		var f: Array = _flashes[i]
		f[1] = float(f[1]) - delta
		if float(f[1]) <= 0.0:
			if is_instance_valid(f[0]):
				(f[0] as Node).queue_free()
			_flashes.remove_at(i)


func _tick_cover(delta: float) -> void:
	if _hide == null:
		return
	_hand_t += delta
	if _hand == Hand.FIR_SWING:
		_hide.carry_fir(_fir_i, Ep2BullHero.final_grip_world(_bull) - QUAD_POS, _hand_t / FIR_SWING_S)
		if _hand_t >= FIR_SWING_S:
			_hide.toss_fir(_fir_i)
			_hand = Hand.FREE
	_hide.tick(delta)
	if _reveal_t >= 0.0 and not _hide.net_done():
		_reveal_t += delta
		var held: bool = _hand == Hand.NET_PULL
		if held:
			var moved: Vector3 = _hide.grip_at(_reveal_t) - _hide.grip_at(0.0)
			_bull.back_to(QUAD_POS + NET_STAND + Vector3(moved.x, 0.0, moved.z))
			if _reveal_t >= _hide.bake.let_go:
				_hand = Hand.FREE
		var pull: Vector3 = Ep2BullHero.final_grip_world(_bull) - QUAD_POS - _hide.grip_at(_reveal_t) if held else Vector3.ZERO
		_hide.grip_pull = pull.limit_length(0.35) if held else _hide.grip_pull * exp(-8.0 * delta)
		_hide.set_net_time(_reveal_t)
	_tick_net_hand()


func _tick_ride(delta: float) -> void:
	if _ride_done:
		return
	var remaining: float = _ride_total - _ride_s
	# Inferno brakes into the bends and opens up on the straights; he eases to a stop behind the ridge
	var h0: float = float(_ride_sample(_ride_s)[1])
	var h1: float = float(_ride_sample(_ride_s + 14.0)[1])
	var bend: float = clampf(absf(angle_difference(h0, h1)) / 0.55, 0.0, 1.0)
	var target_speed: float = lerpf(RIDE_SPEED, RIDE_BEND_SPEED, bend)
	target_speed = minf(target_speed, _tick_cart(delta))
	var bull_hip: Ep2BullHipFire = Ep2BullHipFire.of(_bull) if _bull != null else null
	if bull_hip != null:
		target_speed *= 1.0 - RIDE_HANDS_OFF_EASE * clampf(bull_hip.ride_left, 0.0, 1.0)      # both hands on the rifle: he eases off
	if remaining < 60.0:
		target_speed = minf(target_speed, 3.0 + 6.0 * remaining / 60.0)        # rolling into town at a walking pace
	if remaining < 16.0:
		target_speed = maxf(1.5, target_speed * remaining / 16.0)
	_ride_speed = move_toward(_ride_speed, target_speed, 4.5 * delta)
	if quad_posture == Ep2TownQuad.QuadPosture.ALERT and _road_clear_for_cruise():
		quad_posture = Ep2TownQuad.QuadPosture.CRUISE
	Ep2TownQuad.settle_posture(_bull, quad_posture, delta)
	_ride_s = minf(_ride_s + _ride_speed * delta, _ride_total)
	var smp: Array = _ride_sample(_ride_s)
	var pos: Vector3 = smp[0]
	_quad_yaw = lerp_angle(_quad_yaw, float(smp[1]), clampf(8.0 * delta, 0.0, 1.0))
	var bob: float = 0.05 * sin(_anim_t * 17.0) * clampf(_ride_speed / RIDE_SPEED, 0.0, 1.0)
	_quad.position = pos + Vector3(0.0, bob, 0.0)
	_quad.rotation = Vector3(0.02 * sin(_anim_t * 9.0), _quad_yaw, 0.03 * sin(_anim_t * 7.0))
	for w in _quad_wheels:
		(w as Node3D).rotation.x += _ride_speed * delta / (QUAD_WHEEL_R if _quad_modelled else 0.68)
	_seat_riders()
	# a passenger's view rides the quad: when it turns, the view turns with it (and the mouse still looks around freely)
	_look_yaw += angle_difference(_quad_yaw_prev, _quad_yaw)
	_quad_yaw_prev = _quad_yaw
	if _engine:
		_engine.pitch_scale = 0.85 + 0.35 * clampf(_ride_speed / RIDE_SPEED, 0.0, 1.0)
	# out of the pines the light warms into gold-rush country (graded by distance, never a cut)
	_grade_desert(_quad.position.z)
	if not _town_music_started and _quad.position.z >= FOREST_END_Z + TOWN_MUSIC_AFTER_TREES:
		_town_music_started = true
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("crossfade_music"):
			am.crossfade_music(TOWN_MUSIC, TOWN_MUSIC_FADE)
	# the engine is the loudest thing in the wood: bears near the road turn to it, the close ones know it is the enemy
	_engine_acc += delta
	if _engine_acc >= 0.25:
		_engine_acc = 0.0
		_engine_noise()
	_tick_tree_waves()
	_road_barks()
	if _ride_s >= _ride_total - 0.01:
		_ride_done = true
		_advance_to(Beat.DROPOFF)


## Rail distance AND physical proximity gate three sparse waves. Only a spoken warning arms a leap.
func _tick_tree_waves() -> void:
	if not _riding or _quad.position.z >= FOREST_END_Z:
		return
	var active: int = 0
	for b in _bears:
		if not b.is_dead() and b.tree_phase in ["warning", "air"]:
			active += 1
	if active >= TREE_JUMPERS_AT_ONCE or _hold > 0.0:
		return
	for b in _bears:
		var br: Ep2BearBrain = b
		if br.routine() != "tree_jump" or br.is_dead() or br.tree_phase != "perch":
			continue
		var section: float = float(br.p["at"]) * PICKET_ROAD_LEN
		if _ride_s < section - 34.0 or _ride_s > section + 12.0:
			continue
		if br.actor.position.distance_to(_quad.position) > 45.0:
			continue
		# Reuse Inferno's recorded trees/shoot warning through the scout speech path.
		_begin_carry_line("vo_bull_road_bows")
		_road_lines["bows"] = _elapsed
		var landing: Vector3 = _ride_sample(_ride_s + _ride_speed * (TREE_WARNING_TIME + TREE_FLIGHT_TIME))[0]
		if landing.z >= FOREST_END_Z:
			continue
		br.warn_tree_jump(landing, TREE_WARNING_TIME, TREE_FLIGHT_TIME)
		_sfx3d("ep2_bear_growl_1", br.actor.global_position, 0.0, 1.0, 65.0)
		return


func _engine_noise() -> void:
	var q2 := Vector2(_quad.position.x, _quad.position.z)
	for b in _bears:
		var br: Ep2BearBrain = b
		if br.is_dead() or br.is_alert() or not br.actor.visible:
			continue
		var bp := Vector2(br.actor.position.x, br.actor.position.z)
		var d: float = bp.distance_to(q2)
		if d < ENGINE_ALARM and not _los_blocked(bp, q2):
			br.alarm(_quad.position)
		elif d < ENGINE_HEARING:
			br.hear(_quad.position, ENGINE_HEARING, "engine")


## Inferno calls the road: bows in the trees, a charger, the last picket behind them.
func _road_barks() -> void:
	if _hold > 0.0:
		return
	var archer_drawing: bool = false
	var charger: bool = false
	for b in _bears:
		var br: Ep2BearBrain = b
		if not br.is_alert() or br.is_dead() or str(br.get_meta("group", "")) != "road":
			continue
		var d: float = br.actor.position.distance_to(_player_pos)
		if br.role() == "archer" and d < 42.0 and Ep2BearKit.pose_name(br.actor) == "aim":
			archer_drawing = true
		elif br.role() == "brawler" and d < 30.0:
			charger = true
	if archer_drawing and float(_road_lines.get("bows", -100.0)) < _elapsed - 16.0:
		_road_lines["bows"] = _elapsed
		_begin_carry_line("vo_bull_road_bows")
	elif charger and float(_road_lines.get("charge", -100.0)) < _elapsed - 16.0:
		_road_lines["charge"] = _elapsed
		_begin_carry_line("vo_bull_road_charge")
	elif not _road_lines.has("clear") and _ride_s > (0.87 * PICKET_ROAD_LEN + 70.0):
		_road_lines["clear"] = _elapsed
		_begin_carry_line("vo_bull_road_clear")


## M1: the road is clear enough for Inferno to sit up - past the mark where he calls it clear, no live alert road bear near the quad.
func _road_clear_for_cruise() -> bool:
	if _ride_s <= 0.87 * PICKET_ROAD_LEN + 70.0:
		return false
	for b in _bears:
		var br: Ep2BearBrain = b
		if br.is_dead() or not br.is_alert() or str(br.get_meta("group", "")) != "road":
			continue
		if br.actor.position.distance_to(_quad.position) < CRUISE_BEAR_M:
			return false
	return true


func get_noise_hits() -> int:
	return _noise_hits


func is_riding() -> bool:
	return _riding


func get_ride_progress() -> float:
	return _ride_s / maxf(_ride_total, 0.001)


func get_ride_length() -> float:
	return _ride_total


func get_live_bear_count() -> int:
	return _bears.filter(func(b: Ep2BearBrain) -> bool: return not b.is_dead()).size()


func get_kills() -> int: return _kills
func get_alert_count() -> int: return _alerts
func get_arrows_loosed() -> int: return _arrows_loosed
func get_arrow_hits() -> int: return _arrow_hits
func get_bull_shots() -> int: return _bull_shots
func get_bull_ride_shots() -> int: return _bull_ride_shots
func get_attempt() -> int: return _attempt
func is_failing() -> bool: return _failing


## While riding the player does not steer: the quad is on rails and the mouse only looks around.
func _move_player(delta: float) -> void:
	if _riding or not _glide.is_empty():
		_moving = false
		return
	super._move_player(delta)


func _update_vertical(delta: float) -> void:
	if _riding or not _glide.is_empty():
		return
	if _player_pos.z < FOREST_END_Z + 30.0:
		_ground_y = -200.0 if Ep2WoodsRim.over_edge(_player_pos) else _obstacles.ground_at(_player_pos)     # on a rock or a log he jumped onto; the forest floor (0) everywhere else
	super._update_vertical(delta)
	if _ground_y < -100.0:
		_tick_cliff_fall(delta)


## Off the cliff: he drops clear of the face, yells, and the attempt ends before the valley floor.
func _tick_cliff_fall(delta: float) -> void:
	_player_pos.z = minf(_player_pos.z - 1.6 * delta, Ep2WoodsRim.resolve(_player_pos).z)
	if _player_pos.y < CLIFF_YELL_Y and not _falling:
		_falling = true
		_sfx3d("fall_yell", _player_pos + Vector3(0.0, 1.4, 0.0), 4.0, 1.0, 60.0)
	if _player_pos.y < Ep2WoodsRim.LETHAL_Y and not _failing:
		_restart_at_lift = true
		_fail("cliff")


func _can_jump() -> bool:
	return not _riding and _glide.is_empty()


func _on_foot() -> bool:
	return not _riding and _glide.is_empty()


func _foot_surface() -> String:
	if _player_pos.z < EXIT_BRIDGE_END_Z:
		return "wood"
	if _player_pos.z < FOREST_END_Z:
		return "leaf"
	return "wood" if Ep2GoldTown.ground_y(_player_pos) > 0.03 else "dirt"


func _is_calm() -> bool:
	for b: Ep2BearBrain in _bears:
		if b.is_alert():
			return false
	return wolves == null or not wolves.is_hunting()


func _can_be_shoved() -> bool:
	return not _riding and _glide.is_empty()


func has_player_control() -> bool:
	return _running and not _resolved and not _show_blocks_control and _beat != Beat.DONE and not _failing and not _falling and not armory_open()


## The woods have no spyglass any more (the ride ends in town): the rifle never drops to low ready here.
func _viewmodel_lowered() -> bool:
	return false


# --- the fight -----------------------------------------------------------------------------------------------------------

## THE RIFLE IS IN HIS HANDS, so a shot is a fact of the wood (skill ep2-interlude-chain): the round flies down his aim (with the
## Winchester's spread) and hits the first bear on the line unless a trunk is in the way; and the bang is heard far and wide.
func _on_player_shot() -> void:
	if armory.equipped == Ep2ArmoryState.BOW:
		var eye: Vector3 = _player_pos + Vector3(0.0, eye_height, 0.0)
		var origin: Vector3 = _vm.rifle.get_node("Nock").global_position
		var line: Vector3 = _fire_dir()
		var arrow: Node3D = Ep2BowView.player_arrow()
		_visuals.add_child(arrow)
		arrow.global_position = origin
		_player_arrows.append({"node": arrow, "pos": origin, "v": Ep2Bow.launch(origin, eye + line * _arrow_range(eye, line)), "t": 0.0})
		_noise(_player_pos, 14.0, "bow")
		return
	var eye: Vector3 = _player_pos + Vector3(0.0, eye_height, 0.0)
	var dir: Vector3 = _fire_dir()
	var hit_info: Dictionary = _bear_hit_on_ray(eye, dir, 170.0, true)
	_protected_trace._people = _people
	var cast_hit: Dictionary = _protected_trace.trace(eye, dir)
	var cast_t: float = float(cast_hit.get("t", INF))
	var bear_t: float = eye.distance_to(hit_info.get("point", eye + dir * 171.0))
	if str(cast_hit.get("id", "")) in preload("res://src/episode2/actors/ep2_protected_retaliation.gd").ENABLED and cast_t < bear_t and not _ray_tree_blocked(eye, dir, cast_t, 0.0, 0.0):
		if _protected_trace.retaliation.begin(self, str(cast_hit.id), cast_hit.folk): return
	# the farmer's donkey on the line takes the round: it startles and shies, the farmer protests (never killed - it carries his trip)
	if _cart is Ep2RoadCart and is_instance_valid(_cart) and _cart.is_inside_tree():
		var cart: Ep2RoadCart = _cart as Ep2RoadCart
		var donkey_t: float = cart.ray_distance(eye, dir)
		if donkey_t >= 0.0 and donkey_t < bear_t and not _ray_tree_blocked(eye, dir, donkey_t, 0.0, 0.0):
			cart.startle()
			if _hud:
				_hud.hit_marker(false)
			const DONKEY_CRY := "res://src/episode2/extras/audio/town/horse_whinny.wav"   # streamed; pitched down as the startled bray
			if not _sounds.has("donkey_cry") and Ep2Extras.has(DONKEY_CRY):
				_sounds["donkey_cry"] = load(DONKEY_CRY)
			if _sounds.get("donkey_cry") != null:            # not yet streamed: silent this time, retried next shot
				_sfx3d("donkey_cry", eye + dir * donkey_t, -2.0, 0.78, 50.0)
			_noise(_player_pos, SHOT_HEARING, "shot")
			return
	if _wildlife != null:
		var bird_t: float = _wildlife.ray_distance(eye, dir)
		if bird_t >= 0.0 and bird_t < bear_t and not _ray_tree_blocked(eye, dir, bird_t, 0.0, 0.0):
			_wildlife.shoot(eye, dir)
			if _hud:
				_hud.hit_marker(true)
			_noise(_player_pos, SHOT_HEARING, "shot")
			return
		_wildlife.scare(eye + dir * 20.0)
	if wolves != null and wolves.shoot(eye, dir, 170.0, bear_t):
		_noise(_player_pos, SHOT_HEARING, "shot")
		return
	var hit: Ep2BearBrain = hit_info.get("bear", null) as Ep2BearBrain
	if hit != null:
		var was_alive: bool = not hit.is_dead()
		var wound: Vector3 = hit_info["point"]
		_bear_blood(hit, wound, dir, _blow_kind())
		var killed: bool = hit.take_hit(eye, "player")
		if was_alive:
			_bear_hit_tally(killed)
		if _hud:
			_hud.hit_marker(killed)
		_sfx3d("ep2_bear_hit", hit.actor.global_position + Vector3(0.0, 1.4, 0.0), 0.0, float(hit.p.get("pitch", 1.0)), BEAR_CRY_R)
	else:
		_mark_floor(eye, dir, 170.0)                 # no bear on the line: the forest floor takes the round
	_noise(_player_pos, SHOT_HEARING, "shot")


## The forest floor (y = 0) where the line meets it, unless a trunk takes the round first.
func _mark_floor(eye: Vector3, dir: Vector3, reach: float, kind: String = "") -> void:
	var p: Variant = IMPACTS.ground_point(eye, dir, 0.0, reach)
	if _mark_trunk(eye, dir, reach if p == null else eye.distance_to(p), kind):
		return
	if p != null and not _ray_tree_blocked(eye, dir, eye.distance_to(p), 0.0, 0.0):
		_impact_ground(eye, dir, reach, "dirt")


## The first trunk, log or rock on the line within `reach` takes the blow where it meets it. False when nothing stood there.
func _mark_trunk(eye: Vector3, dir: Vector3, reach: float, kind: String = "") -> bool:
	var best: Dictionary = {}
	for mmi in _plantings:
		if not is_instance_valid(mmi) or str(_plantings[mmi][0]) != "Trunk":
			continue
		var node: MultiMeshInstance3D = mmi
		var hit: Dictionary = TRUNKS.on_line(node.multimesh.mesh, _plantings[mmi][1], node.global_transform, eye, dir, float(best.get("t", reach)))
		if not hit.is_empty():
			best = hit
	var solid: float = shot_line.first_solid(eye, dir, float(best.get("t", reach)))
	if solid < INF:
		var at: Vector3 = eye + dir * solid
		if shot_line.first_label(eye, dir, reach) == "Snag":
			_chip_timber({"point": at, "normal": -dir}, dir, kind)
		else:
			IMPACTS.hit(attempt_fx_root(), at, -dir, "stone", 1.7 if kind == "axe" or _melee else 1.0)
		return true
	if best.is_empty():
		return false
	_chip_timber(best, dir, kind)
	return true


## A landed pickaxe swing: the bear in front of him within the pick's reach takes it like a round (the same wound, blood, tally and brain reaction),
## but it is quiet: only what is close hears it.
func _on_pickaxe_hit() -> void:
	var eye: Vector3 = _player_pos + Vector3(0.0, eye_height, 0.0)
	var cp: float = cos(_look_pitch)
	var dir := Vector3(sin(_look_yaw) * cp, sin(_look_pitch), cos(_look_yaw) * cp)
	var hit_info: Dictionary = {}
	for off in Ep2Viewmodel.melee_fan():
		var probe: Vector3 = Vector3(sin(_look_yaw + off.x) * cos(_look_pitch + off.y), sin(_look_pitch + off.y), cos(_look_yaw + off.x) * cos(_look_pitch + off.y))
		hit_info = _bear_hit_on_ray(eye, probe, shot_reach(170.0), true)
		if hit_info.get("bear", null) != null:
			dir = probe
			break
		if wolves != null and wolves.shoot(eye, probe, shot_reach(170.0), INF):
			_noise(_player_pos, 8.0, "bow")
			return
	var hit: Ep2BearBrain = hit_info.get("bear", null) as Ep2BearBrain
	if hit == null:
		_mark_floor(eye, dir, shot_reach(170.0))     # a swing at the ground gouges it
		return
	var was_alive: bool = not hit.is_dead()
	_bear_blood(hit, hit_info["point"], _swing_force(dir), "axe")
	var killed: bool = hit.take_pick_hit(eye, "player")
	if was_alive:
		_bear_hit_tally(killed)
	if _hud:
		_hud.hit_marker(killed)
	_sfx3d("ep2_bear_hit", hit.actor.global_position + Vector3(0.0, 1.4, 0.0), 0.0, float(hit.p.get("pitch", 1.0)), BEAR_CRY_R)
	_noise(_player_pos, 8.0, "bow")


## How far down his aim the arrow has to meet it: the nearest living bear or wolf within a stride of the line, else the bow's sighted range.
func _arrow_range(eye: Vector3, line: Vector3) -> float:
	var marks: Array[Vector3] = []
	for br: Ep2BearBrain in _bears:
		if not br.is_dead() and br.actor.visible:
			marks.append(br.actor.position + Vector3(0.0, 1.0, 0.0))
	if wolves != null:
		for w: Ep2Wolf in wolves.living():
			if w.mode != Ep2Wolf.Mode.HIDDEN:
				marks.append(w.position + Vector3(0.0, 0.5, 0.0))
	var best: float = INF
	for at: Vector3 in marks:
		var along: float = (at - eye).dot(line)
		if along > 2.0 and (at - eye - line * along).length() < 1.6:
			best = minf(best, along)
	return best if best < INF else Ep2Bow.ZERO


## The camera's aim with the Winchester's current spread (a gaussian cone: wide from the hip, tight down the sights).
func _fire_dir() -> Vector3:
	var sigma: float = _vm.gun.spread_deg(_moving, false) if _vm != null else 0.0
	var yaw: float = _look_yaw + (deg_to_rad(_rng.randfn(0.0, sigma)) if sigma > 0.0 else 0.0)
	var pitch: float = _look_pitch + (deg_to_rad(_rng.randfn(0.0, sigma)) if sigma > 0.0 else 0.0)
	var cp: float = cos(pitch)
	return Vector3(sin(yaw) * cp, sin(pitch), cos(yaw) * cp)


## The nearest living bear the ray passes through (his body as one or two capsules for the pose he is in), unless a trunk is first.
func _bear_on_ray(eye: Vector3, dir: Vector3, max_distance: float = 170.0) -> Ep2BearBrain:
	var hit: Dictionary = _bear_hit_on_ray(eye, dir, max_distance)
	return hit.get("bear", null) as Ep2BearBrain


## The same ray test, with the near-side capsule contact and its outward normal for the wound.
func aim_on_target(eye: Vector3, dir: Vector3) -> bool:
	return _bear_hit_on_ray(eye, dir, 170.0, false).get("bear", null) != null or (wolves != null and wolves.wolf_on_ray(eye, dir, 170.0))


func _bear_hit_on_ray(eye: Vector3, dir: Vector3, max_distance: float = 170.0, include_dead: bool = false) -> Dictionary:
	var best: Ep2BearBrain = null
	var best_t: float = 1e9
	var best_shape: Array = []
	for b in _bears:
		var br: Ep2BearBrain = b
		if (br.is_dead() and not include_dead) or not br.actor.visible:
			continue
		var to: Vector3 = br.actor.position - eye
		var tc: float = to.dot(dir)
		if tc < -2.0 or tc > max_distance + 2.0:
			continue
		for sh in _bear_shapes(br):
			var t: float = _ray_capsule(eye, dir, sh[0], sh[1], float(sh[2]))
			if t >= 0.0 and t <= max_distance and t < best_t:
				best_t = t
				best = br
				best_shape = sh
	if best == null:
		return {}
	if _ray_tree_blocked(eye, dir, best_t, 0.0, 0.0) or shot_line.blocked(eye, dir, best_t):
		return {}
	var raw: Vector3 = eye + dir * best_t
	var a: Vector3 = best_shape[0]
	var b: Vector3 = best_shape[1]
	var ab: Vector3 = b - a
	var along: float = clampf((raw - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	var axis: Vector3 = a + ab * along
	var radius: float = float(best_shape[2])
	var gap: float = raw.distance_to(axis)
	var entry: float = sqrt(maxf(radius * radius - gap * gap, 0.0))
	var point: Vector3 = raw - dir * entry
	var normal: Vector3 = point - axis
	if normal.length_squared() < 0.000001:
		normal = -dir
	return {"bear": best, "point": point, "normal": normal.normalized()}


## Where a bear's body is for a bullet: [a, b, radius] capsules (standing, seated on his stump, or lying down).
func _bear_shapes(br: Ep2BearBrain) -> Array:
	var a: Ep2Actor = br.actor
	var k: float = a.height_m / 2.2
	var up := Vector3.UP
	var fwd := Vector3(sin(a.facing), 0.0, cos(a.facing))
	var p: Vector3 = a.position
	match Ep2BearKit.pose_name(a):
		"dead":
			var head: Vector3 = Ep2BearKit.head_lies(a)
			return [[p - head * 0.2 + up * 0.32 * k, p + head * 1.55 * k + up * 0.32 * k, 0.5 * k]]
		"sleep", "wake":
			return [[p + fwd * 0.2 + up * 0.32 * k, p - fwd * 1.55 * k + up * 0.32 * k, 0.5 * k]]
		"sit_read":
			return [[p + up * 0.45 * k, p + up * 1.25 * k, 0.55 * k]]
	return [[p + up * 0.45 * k, p + up * 1.85 * k, 0.52 * k]]


## Ray (origin o, unit dir d) against a capsule a-b of radius r: the ray parameter of the hit, or -1.
static func _ray_capsule(o: Vector3, d: Vector3, a: Vector3, b: Vector3, r: float) -> float:
	var ab: Vector3 = b - a
	var ao: Vector3 = o - a
	var abd: float = ab.dot(d)
	var aba: float = ab.dot(ab)
	var denom: float = aba - abd * abd
	var t: float
	var s: float
	if absf(denom) < 1e-6:
		s = 0.0
		t = (a - o).dot(d)
	else:
		t = (ab.dot(ao) * abd - aba * d.dot(ao)) / denom
		s = (ab.dot(ao) + t * abd) / aba
	s = clampf(s, 0.0, 1.0)
	var on_seg: Vector3 = a + ab * s
	t = maxf((on_seg - o).dot(d), 0.0)
	if (o + d * t).distance_to(on_seg) <= r:
		return t
	return -1.0


## Does a trunk stop the round before `t_max`? (Horizontal ray vs trunk circles, along the grid.)
func _ray_tree_blocked(eye: Vector3, dir: Vector3, t_max: float, near_clearance: float = 0.4, far_clearance: float = 0.3) -> bool:
	var d2 := Vector2(dir.x, dir.z)
	var l: float = d2.length()
	if l < 1e-4:
		return false
	var e2 := Vector2(eye.x, eye.z)
	var seen: Dictionary = {}
	var t: float = 0.0
	while t <= t_max + TREE_CELL:
		var q: Vector2 = e2 + d2 * t
		var c := Vector2i(int(floor(q.x / TREE_CELL)), int(floor(q.y / TREE_CELL)))
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var k := Vector2i(c.x + dx, c.y + dz)
				if seen.has(k) or not _tree_grid.has(k):
					continue
				seen[k] = true
				for e in _tree_grid[k]:
					var tp: Vector2 = e[0]
					var r: float = float(e[1]) * 0.8
					# solve |e2 + d2*s - tp| = r for the ray parameter s (3D parameter: d2 already carries the horizontal share)
					var f: Vector2 = e2 - tp
					var aa: float = d2.dot(d2)
					var bb: float = 2.0 * f.dot(d2)
					var cc: float = f.dot(f) - r * r
					var disc: float = bb * bb - 4.0 * aa * cc
					if disc < 0.0:
						continue
					var s: float = (-bb - sqrt(disc)) / (2.0 * aa)
					if s >= near_clearance and s <= t_max - far_clearance and eye.y + dir.y * s < float(e[2]):
						return true
		t += TREE_CELL * 0.5 / l
	return false


func _on_bear_roared(br: Ep2BearBrain, at: Vector3) -> void:
	_sfx3d("ep2_bear_roar", at + Vector3(0.0, 1.8, 0.0), 2.0, float(br.p.get("pitch", 1.0)), 90.0)
	for b in _bears:
		var o: Ep2BearBrain = b
		if o != br and not o.is_dead() and o.actor.visible:
			o.ally_roar(at)


func _on_bear_spotted(br: Ep2BearBrain) -> void:
	_alerts += 1
	if (_beat == Beat.SNEAK or _beat == Beat.REVEAL) and str(br.get_meta("group", "")) != "road" and _bark_cd <= 0.0 and _hold <= 0.0:
		_bark_cd = 8.0
		_begin_carry_line("vo_bull_spotted")


func _on_bear_swing(br: Ep2BearBrain) -> void:
	_sfx3d("ep2_bear_attack_%d" % (1 + (br.actor.get_instance_id() % 3)), br.actor.global_position + Vector3(0.0, 1.6, 0.0), 0.0,
		float(br.p.get("pitch", 1.0)), 50.0)


func _on_bear_swiped(br: Ep2BearBrain) -> void:
	var d: float = Vector2(br.actor.position.x - _player_pos.x, br.actor.position.z - _player_pos.z).length()
	if d < 2.9:
		_hurt("claw", br.actor.global_position + Vector3(0.0, 1.2, 0.0))


func _on_bear_died(br: Ep2BearBrain) -> void:
	armory.record_corpse(str(br.get_meta("corpse_id", "")), br.arrows, br.actor.has_meta("bow"))
	_kills += 1
	_sfx3d("ep2_bear_death_%d" % (1 + _kills % 3), br.actor.global_position + Vector3(0.0, 1.2, 0.0), 0.0, float(br.p.get("pitch", 1.0)), 70.0)
	var snore: AudioStreamPlayer3D = br.actor.get_meta("snore") if br.actor.has_meta("snore") else null
	if snore != null:
		snore.stop()
	var body_scale: float = clampf(br.actor.height_m / 2.2, 0.85, 1.25)
	var pool_at: Vector3 = br.actor.position + Ep2BearKit.head_lies(br.actor) * (0.45 * body_scale)
	pool_at.y = 0.0
	BLOOD_FX.pool(attempt_fx_root(), pool_at, 0.9 * body_scale)   # a retry clears it with the attempt
	# The Tabs ledger credits only bears Lil Blunt personally shot. Its kind is
	# the spawn record's explicit kind when present, otherwise its combat role.
	var player_kill: bool = str(br.get_meta("killed_by", "")) == "player"
	if player_kill:
		var kind: String = str(br.p.get("kind", "")).strip_edges()
		if kind == "":
			kind = str(br.p.get("role", "bear")).strip_edges()
		if kind == "":
			kind = "bear"
		GameManager.tally_bear(kind)
		_pay_combat_kill(true, br.actor.global_position + Vector3.UP * body_scale)


## An archer let fly: a real arrow, aimed where Lil Blunt will be when it arrives (the quad moves), that hits or whistles past.
func _on_arrow_loosed(br: Ep2BearBrain, from: Vector3, _to: Vector3) -> void:
	_arrows_loosed += 1
	_sfx3d("ep2_bow_loose", from, 0.0, 1.0, 60.0)
	var chest: Vector3 = _player_pos + Vector3(0.0, maxf(eye_height - 0.3, 0.6), 0.0)
	var d: float = from.distance_to(chest)
	var flight: float = d / ARROW_SPEED
	var lead: Vector3 = chest + _player_vel * flight
	var p_hit: float = clampf(0.30 - d * 0.0045, 0.10, 0.28)
	if not _riding and _moving and _run_input:
		p_hit *= 0.5                                     # a sprinting target is hard to lead
	var hit: bool = _rng.randf() < p_hit
	var aim: Vector3 = lead
	if not hit:
		var to_t: Vector3 = (lead - from).normalized()
		var side := Vector3(-to_t.z, 0.0, to_t.x)
		aim = lead + side * (1.0 if _rng.randf() < 0.5 else -1.0) * (1.1 + 1.6 * _rng.randf()) + Vector3(0.0, _rng.randf() * 0.9 - 0.3, 0.0)
	var g: float = 3.4
	var v: Vector3 = (aim - from) / maxf(flight, 0.05) + Vector3(0.0, 0.5 * g * flight, 0.0)
	var node := _arrow_mesh()
	_visuals.add_child(node)
	node.global_position = from
	_arrows.append({"node": node, "pos": from, "v": v, "g": g, "t": 0.0, "flight": flight, "hit": hit, "stuck": false,
		"life": 0.0, "whizz": false, "from": br})


## Swept flight hits the first bear or trunk once; it never spends ammunition a second time.
func _tick_player_arrows(delta: float) -> void:
	for i in range(_player_arrows.size() - 1, -1, -1):
		var item: Dictionary = _player_arrows[i]
		var before: Vector3 = item["pos"]
		var velocity: Vector3 = item["v"]
		var travel: Vector3 = velocity * delta + Vector3.DOWN * 0.5 * Ep2Bow.GRAVITY * delta * delta
		velocity.y -= Ep2Bow.GRAVITY * delta
		var hit_info: Dictionary = _bear_hit_on_ray(before, travel.normalized(), travel.length())
		var hit: Ep2BearBrain = hit_info.get("bear", null) as Ep2BearBrain
		var wolf_hit: bool = hit == null and wolves != null and wolves.shoot(before, travel.normalized(), travel.length(), INF)
		var stopped: bool = hit != null or wolf_hit or _ray_tree_blocked(before, travel.normalized(), travel.length(), 0.0, 0.0)
		if hit != null:
			var was_alive: bool = not hit.is_dead()
			var wound: Vector3 = hit_info["point"]
			_bear_blood(hit, wound, travel.normalized(), "arrow")
			var killed: bool = hit.take_hit(before, "player")
			if was_alive:
				_bear_hit_tally(killed)
			if _hud != null:
				_hud.hit_marker(killed)
		item["t"] = float(item["t"]) + delta
		item["pos"] = before + travel
		item["v"] = velocity
		var node: Node3D = item["node"]
		node.global_position = item["pos"]
		node.basis = Basis.looking_at(-velocity.normalized(), Vector3.UP)
		if stopped or float(item["t"]) > 4.0 or node.position.y < _ground_y:
			if stopped:
				_sfx3d("ep2_arrow_thunk", node.global_position, -3.0, 1.0, 40.0)        # the arrow's own impact sound (a hit or a trunk)
			node.queue_free()
			_player_arrows.remove_at(i)


func _arrow_mesh() -> Node3D:
	return Ep2BowView.arrow()


func _tick_arrows(delta: float) -> void:
	var chest: Vector3 = _player_pos + Vector3(0.0, maxf(eye_height - 0.3, 0.6), 0.0)
	for i in range(_arrows.size() - 1, -1, -1):
		var ar: Dictionary = _arrows[i]
		var node: Node3D = ar["node"]
		if not is_instance_valid(node):
			_arrows.remove_at(i)
			continue
		ar["life"] = float(ar["life"]) + delta
		if bool(ar["stuck"]):
			if float(ar["life"]) > 40.0 or _arrows.size() > 40:
				node.queue_free()
				_arrows.remove_at(i)
			continue
		var t0: float = float(ar["t"])
		var t1: float = t0 + delta
		ar["t"] = t1
		var v: Vector3 = ar["v"]
		var p: Vector3 = ar["pos"]
		v.y -= float(ar["g"]) * delta
		p += v * delta
		ar["v"] = v
		ar["pos"] = p
		node.global_position = p
		if v.length() > 0.1:
			node.look_at(p + v, Vector3.UP, true)
		if not bool(ar["whizz"]) and p.distance_to(chest) < 4.0:
			ar["whizz"] = true
			_sfx3d("ep2_runner_arrow_flyby_0%d" % (1 + i % 2), p, 2.0, 1.0, 20.0)
		var flight: float = float(ar["flight"])
		if bool(ar["hit"]) and t0 < flight and t1 >= flight:
			if p.distance_to(chest) < 1.1:
				_arrow_hits += 1
				_hurt("arrow", p - v.normalized() * 10.0)    # back along its flight: the direction cue points at the archer
				node.queue_free()
				_arrows.remove_at(i)
				continue
			ar["hit"] = false                       # he moved: it flies on past
		if p.y <= 0.05 or t1 > 4.0:
			ar["stuck"] = true                       # into the ground, where it stays
			ar["life"] = 0.0
			p.y = maxf(p.y, 0.05)
			node.global_position = p
			if p.distance_to(chest) < 12.0:
				_sfx3d("ep2_arrow_thunk", p, -4.0, 1.0, 25.0)


## One heart less (claw or arrow), with a moment of grace; the last one ends the attempt.
func _hurt(cause: String, from: Vector3 = Vector3.INF) -> void:
	if _invuln > 0.0 or _failing or debug_invulnerable or _resolved:
		return
	_health -= 1
	_invuln = 1.3
	react_to_hit(cause, from)                # view kick, weapon jolt, direction cue, his grunt (an SFX: never cuts Inferno's line)
	_sfx("damage")
	if _health <= 0 and _auto_bud_revive():
		_health = HEALTH_MAX
		_heart_worn = 0.0
		_invuln = 2.0
		if _hud:
			_hud.health = _health
	elif _health <= 0:
		_fail(cause)
	elif _riding and float(_road_lines.get("hurt", -100.0)) < _elapsed - 20.0:
		_road_lines["hurt"] = _elapsed
		_begin_carry_line("vo_bull_road_hurt")


## A wolf's jaws met him. If it is his last heart, he starts again at the elevator's bottom.
func wolf_bite(from: Vector3) -> void:
	_restart_at_lift = _health <= 1
	_hurt("bite", from)
	_restart_at_lift = _failing


func get_health() -> int:
	return _health


func _shows_health() -> bool:
	return true


## One of Dude's Chill Buds restores all three hearts, never above the story's
## three-heart cap. The base spends the item only after this returns true.
func _heal_full() -> bool:
	if _health <= 0 or _health >= HEALTH_MAX or _failing:
		return false
	_health = HEALTH_MAX
	_heart_worn = 0.0
	if _hud != null:
		_hud.health = _health
		_hud.health_max = HEALTH_MAX
		_hud.show_health = true
	return true


## Out of hearts: the attempt ends (input, damage and the bears stop), the screen goes down, and the wood is restored at the mine exit.
func _fail(cause: String) -> void:
	if _failing:
		return
	_failing = true
	_fail_t = 0.0
	if _vm != null:
		_vm.set_aim(false)
	_fade(1.0, 0.55)
	if _hud:
		_hud.toast(str({"claw": "MAULED!", "bite": "THE WOLVES GOT YOU!", "cliff": "OVER THE EDGE!"}.get(cause, "STRUCK BY AN ARROW!")), 1.8)


func _tick_fail(delta: float) -> void:
	_fail_t += delta
	if _fail_t >= 0.9:
		if _restart_at_lift:
			_retry_from_lift()
		else:
			_retry_from_surface()


## The cliff and the wolves cost him the whole way back: the elevator's bottom when a lift can be reached, else the mine exit.
func _retry_from_lift() -> void:
	_restart_at_lift = false
	var by_session: bool = not lift_restart_requested.get_connections().is_empty() and not _mounted_transport
	if _world_revisit:
		_retry_light()
	else:
		story_open = by_session
		_retry_from_surface()
	if by_session:
		lift_restart_requested.emit()


## A visit after the story: he is whole again at the mine exit; what he did in the wood stays done.
func _retry_light() -> void:
	_attempt += 1
	clear_attempt_fx()
	hit_reaction.reset()
	wolves.reset()
	_falling = false
	_failing = false
	_player_pos = SPAWN + Vector3(0.0, 0.0, 5.0)
	_prev_player = _player_pos
	_player_vel = Vector3.ZERO
	_ground_y = 0.0
	_vel_y = 0.0
	_health = HEALTH_MAX
	_heart_worn = 0.0
	_invuln = 1.5
	_fade(0.0, 0.8)
	if _hud:
		_hud.toast("BACK AT THE MINE EXIT", 2.0)


## Up the elevator again after a restart: Inferno is waiting on the boards and the walk goes on from him.
func resume_story() -> void:
	story_open = false
	_bull.show()
	_bull.position = BULL_RESUME
	_bull.facing = 0.0
	_bull.rotation.y = 0.0
	_prev_player = _player_pos
	_invuln = 1.5
	_retry_line_pending = true
	_advance_to(Beat.SNEAK)
	while _sneak_i < SNEAK_TRAIL.size() - 1 and _trail_s(SNEAK_TRAIL[_sneak_i]) <= _trail_s(Vector2(BULL_RESUME.x, BULL_RESUME.z)) + 0.1:
		_sneak_i += 1


## CHECKPOINT hideout_surface_exit (design/ep2/LIVING_WOODS_CONTRACT.md): everything of this attempt rolls back together - bears
## (alive, in their routines), arrows, the quad under its leaves, Inferno at the bridge, hearts, ammunition - and play resumes at
## the mine exit with one line from Inferno. Nothing before the checkpoint (the lesson, the lava, the lift) is replayed.
func _retry_from_surface() -> void:
	_checkpoint_restore()
	if not _armory_snapshot.is_empty():
		armory.restore_keep_hands(_armory_snapshot)     # H6: his rounds come back, the gun in his hands stays his
	_attempt += 1
	for ar in _arrows:
		if is_instance_valid(ar["node"]):
			(ar["node"] as Node).queue_free()
	_arrows.clear()
	for item in _player_arrows:
		(item["node"] as Node3D).queue_free()
	_player_arrows.clear()
	for f in _flashes:
		if is_instance_valid(f[0]):
			(f[0] as Node).queue_free()
	_flashes.clear()
	if _bears_root != null and is_instance_valid(_bears_root):
		_bears_root.queue_free()
	_bears_root = null
	_bears.clear()
	_spawned = 0
	_intro_done.clear()
	for i in _specs.size():
		_spawn_bear(_specs[i], i)
	_spawned = _specs.size()
	# the quad back under its leaves
	_quad.position = QUAD_POS
	_quad.rotation = Vector3(0.0, QUAD_YAW, 0.0)
	_quad_yaw = QUAD_YAW
	_reveal_t = -1.0
	_hand = Hand.FREE
	if _hide != null:
		_hide.reset()
	_riding = false
	_ride_done = false
	_ride_s = 0.0
	_ride_speed = 0.0
	if _engine:
		_engine.stop()
	if _quad_light:
		_quad_light.light_energy = 0.0
	# Inferno at the bridge, standing
	_bull_swing = {}
	_glide = {}
	_bull.stop()
	_bull.release("Left", 0.05)
	_bull.release("Right", 0.05)
	_bull.position = BULL_START
	_bull.facing = 0.0
	_bull.rotation.y = 0.0
	_bull_dismount()
	_bull_alarm = false
	_bull_waiting = false
	_bull_rounds = []
	# Lil Blunt at the mine mouth, whole again, with the rounds he had there
	_player_pos = SPAWN
	_prev_player = SPAWN
	_player_vel = Vector3.ZERO
	_player_yaw = 0.0
	_look_yaw = 0.0
	_look_pitch = -0.04
	eye_height = FPS_EYE_HEIGHT
	_ground_y = 0.0
	_vel_y = 0.0
	_health = HEALTH_MAX
	_heart_worn = 0.0
	_invuln = 1.5
	if _armory_snapshot.is_empty() and _vm != null and _ammo_snapshot.size() == 2:
		_vm.gun.rounds = int(_ammo_snapshot[0])
		_vm.gun.reserve = int(_ammo_snapshot[1])
	_scope_k = 0.0
	_rideoff = {}
	_dropoff_done = false
	_cart_s = CART_S0
	_cart_state = 0
	_cart_warned = false
	_bull_chat_cd = 20.0
	_bull_wait_t = 0.0
	_bull_wait_lock = 0.0
	_bull_ride_cd = 0.0
	if _cart != null and not _cart_external:
		(_cart as Ep2RoadCart).reset_motion()
		_place_cart(0.0)
	_road_lines.clear()
	_show_active = false
	_show_blocks_control = false
	if _show != null:
		_show.running = false
	release_look()
	_failing = false
	_falling = false
	if wolves != null:
		wolves.reset()
	_retry_line_pending = not story_open             # coming back by the elevator he hears it at the top (resume_story)
	if story_open:
		_beat = Beat.SNEAK
	else:
		_advance_to(Beat.SNEAK)
	_fade(0.0, 0.8)
	if _hud and not story_open:
		_hud.toast("BACK AT THE MINE EXIT", 2.0)


## Trunks are solid; the wood is the limit of the world until the drop-off; in the town street the buildings are.
func _collide(p: Vector3) -> Vector3:
	var q := p
	if _beat == Beat.DROPOFF:
		var c: Vector2 = Ep2GoldTown.collide(Vector2(q.x, q.z), 0.3, _town_col.get("walls", []), _town_col.get("props", []))
		q.x = clampf(c.x, -30.0, 30.0)
		q.z = clampf(c.y, Ep2GoldTown.TOWN_Z - 30.0, Ep2GoldTown.TOWN_Z + 90.0)
		return q
	# A player already out on the desert road (including a handed-off ranch
	# approach) uses the real town/yard walls and props rather than being pulled
	# back into the near wood. The ordinary sneak keeps its original boundary.
	if _player_pos.z > FOREST_END_Z:
		var ranch: Vector2 = Ep2GoldTown.collide(Vector2(q.x, q.z), 0.3, _town_col.get("walls", []), _town_col.get("props", []))
		return Vector3(clampf(ranch.x, -40.0, 40.0), p.y, clampf(ranch.y, -5.0 if _world_revisit else FOREST_END_Z, 1760.0 if _world_revisit else Ep2GoldTown.TOWN_Z - 30.0))
	q.x = clampf(q.x, -110.0, 110.0)
	q.z = clampf(q.z, -80.0, 1760.0 if _world_revisit else QUAD_POS.z + 40.0)
	if _player_pos.y < -0.4:
		return Ep2WoodsRim.resolve(Vector3(q.x, _player_pos.y, q.z))
	if _mounted_transport:
		q.z = maxf(q.z, Ep2WoodsRim.edge_z(q.x) + 2.5)      # a horse does not walk off a cliff
	q = Ep2WoodsRim.resolve(Vector3(q.x, 0.0, q.z), BODY_R_WALL)
	for t in _trees_near(Vector2(q.x, q.z), 1):
		var tp: Vector2 = t[0]
		var d := Vector2(q.x - tp.x, q.z - tp.y)
		var r: float = float(t[1])
		if d.length() < r:
			var out: Vector2 = (d.normalized() if d.length_squared() > 1e-6 else Vector2(1.0, 0.0)) * r
			q.x = tp.x + out.x
			q.z = tp.y + out.y
	q = _obstacles.resolve(_player_pos, q)          # rocks and fallen snags: solid below their top, walkable on it
	return _bridge_rails(_player_pos, q)


## The exit bridge's rails are walls: along the boards Lil Blunt stays on whichever side of each rail he is on - the boards or the
## floor beside them - and never passes through the timber. (Not trunk circles: the bears' sight test ignores height, and a railing
## must not hide him from them.)
func _bridge_rails(from: Vector3, to: Vector3) -> Vector3:
	var q := to
	if q.z < EXIT_BRIDGE_Z0 - BRIDGE_RAIL_CLEAR or q.z > EXIT_BRIDGE_END_Z + BRIDGE_RAIL_CLEAR:
		return q
	for sx in [-1.0, 1.0]:
		var rx: float = sx * EXIT_BRIDGE_RAIL_X
		var side: float = signf(from.x - rx)
		if side == 0.0:
			side = -sx                                       # exactly on the line: he belongs on the boards
		if side * (q.x - rx) < BRIDGE_RAIL_CLEAR:
			q.x = rx + side * BRIDGE_RAIL_CLEAR
	return q


## Inferno keeps between the exit bridge's rails until he steps off its end: while he is on the boards and his next trail point lies
## past the end, he walks to the end of the boards inside his lane first (the trail's first leg ran along the right rail).
static func _bridge_lane(from: Vector2, to: Vector2) -> Vector2:
	if from.y < EXIT_BRIDGE_Z0 - 0.6 or from.y > EXIT_BRIDGE_END_Z + 0.5 or to.y <= EXIT_BRIDGE_END_Z + 0.5:
		return to
	if absf(from.x) > EXIT_BRIDGE_RAIL_X:
		return to                                            # beside the boards, not on them: his route is his own
	return Vector2(clampf(to.x, -BULL_BRIDGE_LANE, BULL_BRIDGE_LANE), EXIT_BRIDGE_END_Z + 0.9)


func _build_cart() -> void:
	var holder := Ep2RoadCart.new()
	_visuals.add_child(holder)
	await holder.build(CART_MODEL, CART_SCALE)
	_cart = holder
	line_spoken.connect(func(id: String):
		if id == "vo_cart_man" and is_instance_valid(holder):
			holder.greet())
	_place_cart(0.0)


## The road is flat here. Keep the articulated roots on it; only limbs move.
func _place_cart(_t: float) -> void:
	if _cart == null:
		return
	var smp: Array = _ride_sample(_cart_s)
	var yaw: float = float(smp[1])
	var right := Vector3(-cos(yaw), 0.0, sin(yaw))
	var pos: Vector3 = (smp[0] as Vector3) + right * CART_LATERAL
	pos.y = 0.0
	_cart.position = pos
	_cart.rotation = Vector3(0.0, yaw, 0.0)


## The cart plods on; the quad eases down behind it (so it does not spook the donkey), draws level, Inferno greets the farmer, Lil Blunt answers,
## and they open up again past him. Returns the speed this allows the quad.
func _tick_cart(delta: float) -> float:
	if _cart_external: return 99.0
	if _cart == null:
		return 99.0
	var before: float=minf(_cart_s,_ride_total)
	_cart_s = minf(_cart_s + CART_SPEED * delta,_ride_total)
	_place_cart(_elapsed)
	(_cart as Ep2RoadCart).set_parked(_cart_s>=_ride_total)
	(_cart as Ep2RoadCart).advance_motion(delta, _cart_s-before)
	if _cart_state >= 3:
		return 99.0
	var gap: float = _cart_s - _ride_s                  # > 0: the cart is still ahead of them on the road
	var allow: float = 99.0
	if gap < 70.0 and gap > -10.0:
		allow = maxf(CART_SPEED + 2.7, CART_SPEED + 2.7 + (gap - 8.0) * 0.16)     # eases from the straight-road speed down to a stroll past him
		if _cart_state == 0:
			_cart_state = 1
		if not _cart_warned and gap > 16.0 and _hold <= 0.0 and not _show_active:
			_cart_warned = true
			_begin_carry_line("vo_bull_cart1")
	if _cart_state == 1 and gap < 13.0:
		_cart_state = 2
		_start_show([FacilityShow._say("vo_bull_cart2", 0.15), FacilityShow._say("vo_cart_man", 0.15), FacilityShow._say("vo_lb_cart", 0.1)])
	if gap < -24.0:
		_cart_state = 3                                  # behind them now: the road opens up again
	return allow


func get_cart_state() -> int: return _cart_state
func get_cart_node() -> Node3D: return _cart

## Give up the farmer: free a cart standing on this road, only drop the reference to one the town holds.
func release_farmer() -> void:
	if is_instance_valid(_cart) and not _cart_external:
		_cart.queue_free()
	_cart = null
	_cart_external = true


func _build_lake_glimpse() -> void:
	Ep2LakeGlimpse.build(_visuals)


var _grazing_cows: Ep2UfoAbduction = null


func _build_grazing_cows() -> void:
	_grazing_cows = Ep2UfoAbduction.new()
	_grazing_cows.preview = true
	_visuals.add_child(_grazing_cows)
	await _grazing_cows.build()
	if _town_col.get("props") is Array:
		var props: Array = _town_col["props"]
		props.append_array(Ep2UfoAbduction.pasture_solids())
		if _grazing_cows.cow != null:
			var solid: Array = [Vector2(Ep2UfoAbduction.COW_AT.x, Ep2UfoAbduction.COW_AT.z), Ep2UfoAbduction.COW_SOLID_R]
			props.append(solid)
			_grazing_cows.finished.connect(func() -> void: props.erase(solid))


## The town and Fort Knox (Ep2GoldTown - the SAME build the town chamber makes, at the same coordinates).
func _build_town() -> void:
	_town_col = Ep2GoldTown.build(_visuals, true)
	_build_town_set()
	_build_town_space()
	_build_town_crowd()


func _build_town_set() -> void:
	var town: GDScript = load("res://src/episode2/chamber/gold_town.gd")      # by path: naming its class would load the town with the wood
	town.build_license_wall(_visuals)
	if Ep2Slice.due(): await Ep2Slice.next()
	await Ep2Slice.warm(town.SHERIFF_MODEL)
	await Ep2Slice.warm(Ep2Extras.MINISTER if Ep2Extras.has(Ep2Extras.MINISTER) else town.MINISTER_MODEL)
	town.build_office_stand_ins(_visuals)
	if Ep2Slice.due(): await Ep2Slice.next()
	_stable_yard = _visuals.find_child("StableYard", true, false) as Ep2StableYard
	_wire_stable_yard()
	if Ep2Slice.due(): await Ep2Slice.next()
	await _build_grazing_cows()
	if Ep2Slice.due(): await Ep2Slice.next()
	await _protected_trace._build_building_tests()
	for row in [["dude", "Dude"], ["stable_assistant", "StableAssistant"], ["sheriff", "OfficeSheriff"], ["minister", "OfficeMikeDean"]]:
		var actor: Ep2TownFolk = _visuals.find_child(row[1], true, false) as Ep2TownFolk
		if actor != null: _protected_trace._add_cast(row[0], actor, "story", actor.height_m)


func _build_town_space() -> void:
	_people = Ep2TownPeople.new()
	await _people.configure_space(_town_col)


func _begin_crowd() -> void:
	_people.begin_build(_visuals)


func _add_town_person(index: int) -> void:
	await _people.add_roster(_visuals, index, index + 1)


func _finish_crowd() -> void:
	_people.finish_build()
	_people.player_clearance = 1.6


func _build_town_crowd() -> void:
	_people.build(_visuals)
	_people.player_clearance = 1.6                    # the quad is wider than a man on foot


func _wire_stable_yard() -> void:
	if _stable_yard == null: return
	_stable_yard.voice_line_requested.connect(func(id: String, voice: String) -> void:
		stable_voice_requested.emit(id, voice))
	_stable_yard.conversation_line.connect(_on_stable_line)
	_stable_yard.horse_bought.connect(_on_stable_horse_bought)


func _on_stable_line(who: String, text: String, id: String, _voice: String) -> void:
	var seconds: float = Ep2Speech.pace(id, text)
	if _hud != null:
		_hud.speech("%s: %s" % [who, text], seconds, Ep2Speech.hide_caption(id))
	if id != "":
		line_spoken.emit(id)
		if Ep2TownVoiceBank.LINES.has(id):
			var recording: AudioStream = Ep2TownVoiceBank.stream(id)
			if recording != null:
				var am: Node = get_node_or_null("/root/AudioManager")
				if am != null: am.play_voice(id, recording)
	stable_captioned.emit(who, text)


func _on_stable_horse_bought(_paid: int, _credit: int) -> void:
	if _hud != null:
		_hud.objective = "Take your horse to Logan's Lake first so she can drink and cool down. It's on the map."


## Gold-rush country between the last pines and the town (Ep2GoldTown.build_desert - the same scrub, rocks and mesas the town chamber
## builds, so the drop-off cut is invisible), then the distant riders.
func _build_desert() -> void:
	Ep2GoldTown.build_desert(_visuals, RIDE_TRAIL, FOREST_END_Z, WORLD_END_Z, _kit_meshes.get("Fern", null), _rock_mesh, _dry_scrub_mat(), _desert_rock_mat())
	if Ep2Slice.due(): await Ep2Slice.next()
	_build_riders()


func _dry_scrub_mat() -> ShaderMaterial:
	return Ep2GoldTown.scrub_mat()


func _desert_rock_mat() -> StandardMaterial3D:
	return Ep2GoldTown.desert_rock_mat()


var _riders: Array = []                               # [Node3D, Vector3 a, Vector3 b, float t, float period]


## One or two distant riders on the hills: they ride slowly to and fro far off the road and never come near (spec beat 1).
func _build_riders() -> void:
	const RIDER := "res://src/episode2/assets/town/distant_rider.glb"
	if not ResourceLoader.exists(RIDER):
		return
	for spec in [[Vector3(-120.0, 0.0, 1120.0), Vector3(-160.0, 0.0, 1240.0), 70.0], [Vector3(150.0, 0.0, 1290.0), Vector3(110.0, 0.0, 1380.0), 90.0]]:
		var r: Node3D = (load(RIDER) as PackedScene).instantiate() as Node3D
		r.name = "DistantRider"
		_visuals.add_child(r)
		r.position = spec[0]
		_riders.append([r, spec[0], spec[1], 0.0, float(spec[2])])


func _tick_riders(delta: float) -> void:
	for rd in _riders:
		rd[3] = float(rd[3]) + delta
		var k: float = 0.5 - 0.5 * cos(TAU * float(rd[3]) / float(rd[4]))
		var a: Vector3 = rd[1]
		var b: Vector3 = rd[2]
		var n: Node3D = rd[0]
		var prev: Vector3 = n.position
		n.position = a.lerp(b, k)
		var mv: Vector3 = n.position - prev
		if mv.length() > 1e-4:
			n.rotation.y = atan2(mv.x, mv.z)


## The woods' golden hour warms into gold-rush desert light over the road between the last pines and DESERT_FULL_Z.
func _grade_desert(z: float) -> void:
	if light_grade != "golden" or _env_node == null or _env_node.environment == null:
		return
	var k: float = clampf((z - (FOREST_END_Z - 120.0)) / (DESERT_FULL_Z - (FOREST_END_Z - 120.0)), 0.0, 1.0)
	if absf(k - _desert_k) < 0.01:
		return
	_desert_k = k
	Ep2GoldTown.apply_desert_grade(_env_node.environment, _sun, k)


func _begin_dropoff() -> void:
	_riding = false
	_grade_desert(Ep2GoldTown.TOWN_Z)
	if _hud:
		_hud.objective = ""
	var r := Vector3(-cos(_quad_yaw), 0.0, sin(_quad_yaw)) * -1.0
	var off: Vector3 = _quad.position + r * 2.2 + Vector3(sin(_quad_yaw), 0.0, cos(_quad_yaw)) * -0.8
	off.y = 0.0
	_start_show([
		FacilityShow._say("vo_bull_drop1", 0.25),
		{"do": "call", "fn": func() -> void: _glide_to(off, FPS_EYE_HEIGHT, 1.0, 0.15)},
		{"do": "wait", "t": 1.05},
		{"do": "call", "fn": func() -> void: look_toward(_bull.position + Vector3(0.0, 2.2, 0.0), 3.0)},
		FacilityShow._say("vo_bull_drop2", 0.2),
		FacilityShow._say("vo_lb_drop", 0.2),
		{"do": "call", "fn": _bull_ride_off},
		{"do": "wait", "t": 1.2},
		{"do": "call", "fn": release_look}], true)


## Bull opens the throttle and rides away up the street, round the church and off - the engine fading with the distance.
func _bull_ride_off() -> void:
	var start: Vector3 = _quad.position
	_rideoff = {"pts": [start] + Ep2TownBridge.ROAD_OUT, "s": 0.0, "v": 0.0}
	_quad_road.reset()
	_sfx("ep2_quad_start")


var _quad_road := preload("res://src/episode2/actors/ep2_quad_road.gd").new()
var _town_life: Ep2TownLife = null


## The town's horses in Inferno's road out: the metres he may roll; he waits for one, then goes round it.
func _rideoff_past_horses(delta: float) -> float:
	if not is_instance_valid(_town_life):
		_town_life = _visuals.find_child("TownLife", true, false) as Ep2TownLife
		if _town_life == null:
			return INF
		_town_life.quad_fn = func() -> Array: return [_quad.position, _quad_yaw] if _quad != null and _quad.visible else []
	var ground: Array = []
	var fits := func(at: Vector3, yaw: float) -> bool:
		if ground.is_empty():
			var people: Array = [_player_pos]
			if _people != null:
				people.append_array(_people.people.map(func(q: Ep2TownPeople.Person) -> Vector3: return q.folk.position))
			ground.append(_quad_road.open_ground(_quad.position, _town_col.get("walls", []), _town_col.get("props", []), people, Ep2GoldTown.kit_v2))
		return (ground[0] as Callable).call(at, yaw)
	var room: float = _quad_road.look(delta, _rideoff["pts"], float(_rideoff["s"]), _quad_yaw, _town_life.horse_bodies(), fits)
	if not _quad_road.bent.is_empty():
		_rideoff["pts"] = _quad_road.bent["pts"]
		_rideoff["s"] = _quad_road.bent["s"]
	return room


func _tick_dropoff(delta: float) -> void:
	if not _rideoff.is_empty():
		var room: float = _rideoff_past_horses(delta)
		var pts: Array = _rideoff["pts"]
		_rideoff["v"] = _quad_road.pace(float(_rideoff["v"]), 11.0, 4.0, room, delta)
		var rolled: float = minf(float(_rideoff["v"]) * delta, room)
		_rideoff["s"] = float(_rideoff["s"]) + rolled
		var s: float = float(_rideoff["s"])
		var i: int = 0
		var acc: float = 0.0
		while i < pts.size() - 1 and acc + (pts[i + 1] as Vector3).distance_to(pts[i]) < s:
			acc += (pts[i + 1] as Vector3).distance_to(pts[i])
			i += 1
		if i < pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var t: float = clampf((s - acc) / maxf(a.distance_to(b), 0.01), 0.0, 1.0)
			_quad.position = a.lerp(b, t)
			if rolled > 0.0:
				_quad_yaw = lerp_angle(_quad_yaw, atan2(b.x - a.x, b.z - a.z), clampf(5.0 * delta, 0.0, 1.0))
			var rise: float = -atan2(b.y - a.y, Vector2(b.x - a.x, b.z - a.z).length())       # nose up on the bridge's ramps
			_quad.rotation = Vector3(rise, _quad_yaw, 0.0)
			for w in _quad_wheels:
				(w as Node3D).rotation.x += float(_rideoff["v"]) * delta / (QUAD_WHEEL_R if _quad_modelled else 0.68)
			_bull.position = _bull_seat_position()
			_bull.facing = _quad_yaw
			_bull.rotation.y = _quad_yaw
		var far: float = _quad.position.distance_to(_player_pos)
		if _engine:
			_engine.pitch_scale = 0.9 + 0.3 * clampf(float(_rideoff["v"]) / 11.0, 0.0, 1.0)
			_engine.volume_db = -7.0 - 26.0 * clampf(far / 120.0, 0.0, 1.0)
		if far > 110.0 or i >= pts.size() - 1:
			if _quad.visible:
				_quad.visible = false
				_bull.visible = false
				if _engine:
					_engine.stop()
	if _dropoff_done and (_quad == null or not _quad.visible or heading_for_office()) and _handoff_ok() and not _resolved:
		_resolve({"next_chamber": "gold_town"})


func get_handoff() -> Dictionary:
	var h: Dictionary = super.get_handoff()
	h["pos"] = _player_pos
	var ride: Dictionary = bull_rideoff_handoff()
	if not ride.is_empty():
		h["bull_rideoff"] = ride
	if _people != null:
		h["town_people"] = _people.snapshot()
	if _stable_yard != null:
		h["stable_yard"] = _stable_yard.snapshot()
	return h


func _wants_handoff() -> bool:
	return _beat == Beat.DROPOFF and _dropoff_done and (is_bull_gone() or heading_for_office())


## R3: how far out from the Certificates door (office frame, z = 0 the door plane, + toward the street) the room hands over to the
## town, so the town room - which owns the Sheriff's doorway greeting - is live before he reaches the doorway (GoldTownChamber
## OFFICE_LOOK_Z, 1.2 m), never after.
const OFFICE_HANDOFF_Z := 5.0
const OFFICE_HANDOFF_HALF := 4.5


## R3: true once he is walking up to the Certificates office's door (within OFFICE_HANDOFF_Z of it, in front of it).
func heading_for_office() -> bool:
	var office: Vector3 = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Certificates")).affine_inverse() * _player_pos
	return office.z < OFFICE_HANDOFF_Z and absf(office.x) < OFFICE_HANDOFF_HALF


## R3: Bull's ride-off still under way at the cut - the road left from where the quad is, its yaw and speed - for the town room to
## carry on (empty once he is out of sight).
func bull_rideoff_handoff() -> Dictionary:
	if _rideoff.is_empty() or _quad == null or not _quad.visible:
		return {}
	var pts: Array = _rideoff["pts"]
	var s: float = float(_rideoff["s"])
	var i: int = 0
	var acc: float = 0.0
	while i < pts.size() - 1 and acc + (pts[i + 1] as Vector3).distance_to(pts[i]) < s:
		acc += (pts[i + 1] as Vector3).distance_to(pts[i])
		i += 1
	var rest: Array = [_quad.position]
	for k in range(i + 1, pts.size()):
		rest.append(pts[k])
	if rest.size() < 2:
		return {}
	return {"pts": rest, "yaw": _quad_yaw, "v": float(_rideoff["v"])}


## The town lives its own day from the moment the town is in sight: people go about their errands, and step aside to
## the verge when the noisy quad (with Lil Blunt on it, or Bull riding off) comes down the street.
func _tick_town_people(delta: float) -> void:
	if _stable_yard != null:
		_stable_yard.step(delta, _player_pos)
	if _people == null or _player_pos.z < Ep2GoldTown.TOWN_Z - 450.0:
		return
	_people.player_clearance = 1.6 if _riding else 0.68
	_people.step(delta, _player_pos)
	# the same swinging saloon doors as the town chamber's copy: pushed by Lil Blunt and anyone of the town going through
	var bodies: Array = [_player_pos]
	for q in _people.people:
		bodies.append(q.folk.position)
	Ep2GoldTown.step_doors(_town_col, delta, bodies)
	if _quad != null and _quad.visible:
		var v: float = 4.0 if _riding else float(_rideoff.get("v", 0.0))
		if v > 0.5:
			_people.make_way(_quad.position, Vector2(sin(_quad_yaw), cos(_quad_yaw)))


func is_bull_gone() -> bool:
	return _quad != null and not _quad.visible


# --- sound -----------------------------------------------------------------------------------------------------------------

## A committed sound by id (src/assets/sounds/<id>.ogg|.mp3|.wav, or the Episode 2 audio folder), cached.
func _sound(id: String) -> AudioStream:
	if _sounds.has(id):
		return _sounds[id]
	var st: AudioStream = null
	for p in ["res://src/assets/sounds/%s.ogg", "res://src/assets/sounds/%s.mp3", "res://src/assets/sounds/%s.wav",
			"res://src/episode2/assets/audio/%s.wav", "res://src/episode2/assets/audio/%s.mp3", "res://src/episode2/assets/audio/%s.ogg"]:
		var path: String = (p as String) % id
		if ResourceLoader.exists(path):
			st = load(path)
			break
	if st == null and Ep2Extras.has(WOLF_AUDIO % id):
		st = load(WOLF_AUDIO % id)
	if st == null and Ep2WolfPack.SOUNDS.has(id):
		return null                                   # streamed pack still on its way: asked again next time
	_sounds[id] = st
	return st


## A one-shot positional sound in the wood (growls, roars, bowstrings, arrows, Inferno's rifle).
func _sfx3d(id: String, at: Vector3, db: float = 0.0, pitch: float = 1.0, max_d: float = 60.0) -> void:
	var st: AudioStream = _sound(id)
	if st == null or _visuals == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = st
	p.bus = "SFX"
	p.volume_db = db
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.max_distance = max_d
	p.unit_size = 8.0
	_visuals.add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)


## Bodies stay until this encounter is disposed or retried. Search is a once-only resource transaction.
func _nearby_corpse() -> Ep2BearBrain:
	if not has_player_control() or _riding or not _glide.is_empty():
		return null
	var nearest: Ep2BearBrain = null
	var best: float = 2.8
	var eye := Vector2(_player_pos.x, _player_pos.z)
	var forward := Vector2(sin(_look_yaw), cos(_look_yaw))
	for bear in _bears:
		var br: Ep2BearBrain = bear
		var id: String = str(br.get_meta("corpse_id", ""))
		if not br.is_dead() or not armory.corpses.has(id) or bool(armory.corpses[id]["searched"]):
			continue
		var pos := Vector2(br.actor.position.x, br.actor.position.z)
		var offset: Vector2 = pos - eye
		var distance: float = offset.length()
		if distance < best and (distance < 0.5 or offset.normalized().dot(forward) > 0.5) and not _los_blocked(eye, pos):
			nearest = br
			best = distance
	return nearest


func _search_nearby() -> void:
	start_rig()


func _stable_interaction_allowed() -> bool:
	return has_player_control() and not _riding and _glide.is_empty() and not _failing


func start_rig(_mode: String = "eth") -> bool:
	if _stable_yard != null and _stable_interaction_allowed() and _stable_yard.try_talk(_player_pos):
		return true
	var body: Ep2BearBrain = _nearby_corpse()
	if body == null:
		return false
	var count: int = armory.claim_corpse(str(body.get_meta("corpse_id")))
	if count < 0:
		return false
	if _hud != null:
		_hud.toast("Recovered bear bow · %d arrows" % count if bool(armory.corpses[str(body.get_meta("corpse_id"))].get("bow", false)) else "Recovered %d bear arrows" % count if count > 0 else "No arrows recovered", 1.8)
	return true


func retry_protected_npc() -> void:
	if not _protected_trace.retaliation.active: return
	_protected_trace.retaliation.reset()
	# Use this chamber's established surface-elevator attempt checkpoint, which
	# also restores health and clears passenger/quad camera state.
	_retry_from_surface()
	_running = true
	_resolved = false
	remove_meta("protected_npc_defeat")
	_hud.fade_to(0.0, 0.3)
	_update_camera(0.0)
	_sync_visuals()
