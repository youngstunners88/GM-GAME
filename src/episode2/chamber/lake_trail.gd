class_name LakeTrailChamber
extends Ep2Interlude
enum Beat { RIDE, SHORE, DONE }

const HORSE_MODEL := "res://src/episode2/assets/town/horse.glb"
const COWBOY_MODEL := "res://src/episode2/assets/town/cowboy.glb"
const WATER_SHADER := "res://src/episode2/art/water_river.gdshader"
const BLOOD_FX := "res://src/episode2/fx/ep2_blood_fx.gd"

const CRUISE_SPEED := 5.5
const MIN_RIDE_SPEED := -7.0
const MAX_RIDE_SPEED := 7.0
const FOOT_SPEED := 2.9
const LANE_LIMIT := 2.2
const AMBUSH_SHOULDER := 13.4                 # ride out to the open ground alongside the visible rock cover
const AMBUSH_SHOULDER_BLEND := Vector2(14.0, 36.0)
const HORSE_ROCK_CLEARANCE := 0.65
var _ride_rock_solids: Array[Vector4] = []     # x, z, visual radius, route station
var _side_speed := 0.0
## A dead bandit's drop (Ep2WeaponDrop): his Borchardt + one magazine; the lane widens toward one lying within DROP_DETOUR m of trail.
const BANDIT_GUN := Ep2ArmoryState.BORCH
const HORSE_GAIT := preload("res://src/episode2/actors/ep2_horse_gait.gd")
const GUNMAN := preload("res://src/episode2/actors/ep2_gunman_pose.gd")
const BANDIT_ROUNDS := 8
const DROP_DETOUR := 7.0
const PASS_ALONG := 3.0                         # K7: abreast of a fallen man's gun (m along the trail) ...
const PASS_REACH := 13.0                        # ... and this far to the side: going past takes it (the ambushers lie 9-11 m off)
const TAKE_HORSE_REACH := 3.2                   # K7: on foot, this close to a dead rider's horse, it is his to mount
const TAKE_HORSE_SECONDS := 0.7
## Where a man falling backwards lets go of his gun (his standing frame: right hand, a metre behind his feet).
const HAND_FALLS_TO := Vector3(-0.45, 0.0, -1.0)
## The open ranch ground hands the horse to the trail once he is on the visible road (5.8 m wide: +-2.9, plus the horse) past 65 m...
const DEPART_CAPTURE_R := 3.6
const DEPART_EDGE_CAPTURE_R := 16.0
const LANE_SETTLE := 3.0                       # m/s: a hand-off from beside the road eases onto the trail lane, never a snap
const LANE_RATE := 3.2
const LANE_RATE_MOUNTED := 4.6                  # K7: a horse sidesteps quicker than a man on foot
const REVERSE_LOOK := 0.5                       # K7: only a clear look back down the trail (> 120 deg) turns the ride round
const RIDE_ACCEL := 4.2                         # K7: a horse gathers pace (m/s^2), never the 0.2 s snap of a man ...
const RIDE_BRAKE := 8.0                         # ... and answers the reins quicker when checked or turned
const LOOK_LIMIT := PI # Full azimuth; never clamp a combat camera.
const MOUNTED_EYE := 2.18
const SADDLE_HEIGHT := 1.28
const HEALTH_MAX := 3
const HORSE_HP_MAX := 3
const SHOT_RANGE := 54.0
const AMBUSH_AHEAD := 48.0
const AMBUSH_BEHIND := 14.0
const RIDER_START_S := 215.0
const RIDER_END_S := 294.0
const RIDER_SPECS: Array = [
	{"start": 200.0, "end": 262.0, "side": -1.55, "lag": 13.0, "ambush": 0},
	{"start": 318.0, "end": 400.0, "side": 1.55, "lag": 9.0, "ambush": 1},
	{"start": 340.0, "end": 466.0, "side": -1.55, "lag": 14.0, "ambush": 1},
	{"start": RIDER_START_S, "end": RIDER_END_S, "side": 1.55, "lag": 8.5, "ambush": 0},
]
const UNHORSE_SECONDS := 1.4
const SHORE_RUN := 7.0
const DISMOUNT_SIDE := 1.3                     # the lake room expects the horse 1.3 m to his left (LogansLakeChamber._on_setup)
## Water clarity by metres from Logan: dusty far out, clear inside CLEAR_NEAR (the whole lake room), so the hand-over draws it the same.
const CLEAR_NEAR := 40.0
const CLEAR_FAR := 240.0
const LAKE_REVEAL_DISTANCE := 130.0

## Catmull-Rom control points (x, z). The sampled route is about 560 m long.
const TRAIL_POINTS: Array = Ep2LakeRoad.POINTS
var _road_survey: Node3D
## Six men at each of two ambushes. `lat` is lateral metres from the trail; negative and positive sides alternate.
## G10 shot truth: the ambush rocks and ledges a round cannot pass (Ep2ShotLine), filled as the cover is built.
var shot_line := Ep2ShotLine.new()
const BANDIT_SPECS: Array = [
	{"s":220.0,"lat":9.0,"ambush":0},{"s":234.0,"lat":-10.0,"ambush":0},
	{"s":248.0,"lat":11.0,"ambush":0},{"s":381.0,"lat":-9.0,"ambush":1},
	{"s":448.0,"lat":10.0,"ambush":1},{"s":461.0,"lat":-11.0,"ambush":1},
	{"s": 140.0, "lat": -8.5, "ambush": 0}, {"s": 151.0, "lat": 9.5, "ambush": 0},
	{"s": 162.0, "lat": -11.0, "ambush": 0},
	# (C7: s 176 lat 9 -> 13: his cover stood in the auction fork's mouth; same s, same timing)
	{"s": 176.0, "lat": 13.0, "ambush": 0}, {"s": 192.0, "lat": -8.0, "ambush": 0}, {"s": 315.0, "lat": 10.5, "ambush": 1},
	{"s": 327.0, "lat": -9.0, "ambush": 1},
	{"s": 352.0, "lat": -9.0, "ambush": 1}, {"s": 368.0, "lat": 11.0, "ambush": 1},
	{"s": 405.0, "lat": -10.0, "ambush": 1}, {"s": 421.0, "lat": 9.0, "ambush": 1}, {"s": 339.0, "lat": 12.0, "ambush": 1},
]
const BARK_MUSIC_DB := -9.0
const BANDIT_BARKS: Array = ["jh_bandit_1", "jh_bandit_2", "jh_bandit_3"]
const RUSH_SPEED := 4.6
const RUSH_AIM_SPEED := 2.6                  # he keeps coming, slower, while his gun is up
const RUSH_STANDOFF := 6.0
const RUSH_AGAIN := 4.0                      # further than this past his standoff, he comes on again
const RUSH_TRAIL_EDGE := 2.8                 # he runs at Lil Blunt's side of the trail, never under his horse
const RUSH_FIRE_AFTER := 0.55
const RIFLE_RANGE := 78.0                    # the 1886 men fight from their rocks, from further out than a Borchardt reaches
const RIFLE_AHEAD := 70.0
const AIMS_AT_ONCE := 3                      # guns up on him at once, along the whole trail ...
const POINT_BLANK := 13.0                    # ... but a man this close never waits his turn
const GIVE_UP_RANGE := 40.0                  # a man he has ridden past fights on until he is this far away
const RIDER_ACCEL := 5.5
const RIDER_MAX := 11.5
const LOOSE_BRAKE := 1.9                     # m/s^2: a riderless horse runs itself out
const LOOSE_LANE := 5.2                      # and drifts off the trail to this far from its middle
const HOLDOUT_HIDE := 0.78                   # crouch depth: the head stays below the 1.1 m rock crest
const RIDER_MODELS: Array = [Ep2HammerLoadout.OUTLAW_MODEL, "res://src/episode2/extras/people/townsman_rancher.glb", "res://src/episode2/assets/town/stable_assistant.glb"]
const RIDER_SEAT := preload("res://src/episode2/actors/ep2_rider_seat.gd")
const RIDER_HIP_LIFT := 0.3                  # his hip joints above the saddle point: the horse's back is at 1.49 m
const LB_LINES: Dictionary = {
	"trail_lb_start": "Logan's Lake first. Dude's horse needs water in this heat.",
	"trail_lb_ambush": "Hammer's men on the ridge! Keep moving.",
	"trail_lb_unhorse": "She's down! Easy, girl... I'll finish this on foot.",
	"trail_lb_take_horse": "One of Hammer's horses, huh? Finders keepers, Jack. Come on, girl, you ride with the chill side now.",
	"trail_lb_take_horse_hurt": "Hammer's horse, my ride. Thanks, Jack! Sorry about the bullet, girl. Let's get you to Logan.",
	"trail_lb_lake": "Logan's Lake. Easy, girl - drink up. Then I'll go find Logan.",
	"trail_lb_lake_foot": "Logan's Lake. Made it here on foot. Now I go see Logan.",
	"trail_lb_lake_hurt": "Logan's Lake. Easy, girl, you're hurt. Let's go find Logan.",
}
const BANDIT_TINTS: Array = [Color(0.34, 0.055, 0.035), Color(0.08, 0.13, 0.24), Color(0.38, 0.25, 0.07)]

var _route_pts: PackedVector3Array = PackedVector3Array()
var _route_arc: PackedFloat32Array = PackedFloat32Array()
var _route_total: float = 0.0
var _route_s: float = 0.0
var _speed: float = 0.0
var _town_walls: Array = []
var _town_props: Array = []
var _departure_yard: Ep2StableYard = null
var _return_crowd: Ep2TownPeople = null
var _in_departure_area: bool = true
var _lane: float = 0.0
var _ride_dir: float = 1.0                      # K7: latched riding direction along the trail (+1 to the lake)
var _taking_horse: int = -1                     # K7: index of the dead rider whose horse he is mounting, else -1
var _take_t: float = 0.0
var _take_from: Vector2 = Vector2.ZERO          # (route s, lane) where he stood
var _take_to: Vector2 = Vector2.ZERO            # (route s, lane) at the horse
var _fallen_horses: Array = []                  # Dude's horse (and any other he rode) lying where it went down
var _hooves: Ep2HoofSound = null                # K7: hoof falls under him, walk / trot / gallop by pace
## THE FORK TO THE AUCTION (New Fixes C7): once the auction road is open (the lake has sent him on to it - world_routes sets this), the
## lane on the branch's side widens to the branch at Ep2LakeRoad.FORK_S; steering out onto it (FORK_TAKE) takes him onto the road.
const FORK_REACH := 7.0
const FORK_LANE := 6.5
const FORK_TAKE := 4.2
const FORK_STEER_REACH := 12.0        # metres along the trail within which steering to the branch's side means taking it
const FORK_LOOK_REACH := 20.0         # ...and riding forward while looking down it
const FORK_LOOK_CONE := 0.6           # radians either side of the branch
const FORK_TELL := 45.0
const LAKE_ASK_PAST := 90.0
var auction_fork_open: bool = false
var river_done: bool = false          # the river battle is behind him: this trail leads to the auction
var _fork_prebuild_asked: bool = false
## The auction grounds and the men who bar the road, until the road room itself is in the world. `_on_branch`: he has turned off to them.
var early: Ep2AuctionEarly = null
var _on_branch: bool = false
## True once the auction road itself is built. Unset (a room run alone), the ordinary hand-over check answers.
var road_ready: Callable = Callable()
var _bar_told: bool = false
var _branch_half: float = Ep2AuctionEarly.LANE_HALF
var _objective_before: String = ""
const BRANCH_OFF := 3.2                    # back within this of the trail's centre, he is on the trail again (FORK_TAKE takes him off it)
## C7 + H8: built at its lake end for a run loaded at the lake. The lake he walked out of is still in the world (parked), so riding back
## down to the shore goes back into THAT lake (world_routes) - the shore run's story resolve built a NEW first-visit lake over it.
var _lake_in_world: bool = false
var _travel_yaw: float = 0.0
var _previous_travel_yaw: float = 0.0
var _mounted: bool = true
var _ending: bool = false
var _end_t: float = 0.0
var _trail_time: float = 0.0

var _horse: Node3D = null
var _horse_anim: AnimationPlayer = null
var _horse_clip: String = ""
var _horse_hp: int = HORSE_HP_MAX
var _horse_left: bool = false
var _unhorse_active: bool = false
var _unhorse_t: float = 0.0
var _unhorse_events: int = 0
var _unhorse_roll: float = 0.0

var _bandits_root: Node3D = null
## Drops keep their own root: a retry rebuilds the bandits, never the guns lying there.
var _drops_root: Node3D = null
var _bandits: Array = []
var _bandits_down: int = 0
var _first_ambush_said: bool = false
const STAMPEDE_S := 165.0
const BISON_BTC := 2.0
const STAMPEDE_MUSIC_DB := -8.0
var _stampede: Ep2Stampede = null
var _carrion: Ep2CarrionVultures = null
var _vultures: Ep2TrailVultures = null
var _bandit_voice: AudioStreamPlayer3D
var _flashes: Array = []
var _blood_marks: Array = []
var _sand_material: ShaderMaterial
var _ecotone_material: ShaderMaterial
var _desert_env: Environment
var _lake_reference: Node3D
var _lake_preview: Node3D
var _preview_copied: Dictionary = {}
var _preview_nodes: Array = []
var _rng := RandomNumberGenerator.new()
var _health: int = HEALTH_MAX
var _invuln: float = 0.0
var _failing: bool = false
var _fail_t: float = 0.0
var _attempt: int = 0
var _armory_snapshot: Dictionary = {}
## Tests only: a full-travel run that must not be ended by the fight. Combat and damage are tested separately.
var debug_invulnerable: bool = false
var _lake_music: bool = false                          # the lake bed has been asked for (once)
var _trail_music: bool = false                         # the ride song has been asked for (once)

func _init() -> void:
	title_card = "THE RIDE TO LOGAN'S LAKE"
	music_path = ""
	walk_speed = FOOT_SPEED
	viewmodel_exposure = 0.8
	camera_min = Vector3(-180.0, 0.3, -650.0)
	camera_max = Vector3(650.0, 60.0, 680.0)
	_rng.seed = 1886

func _chamber_id() -> String:
	return "lake_trail"

func _beat_label(b: int) -> String:
	return Beat.keys()[clampi(b, 0, Beat.size() - 1)]

# --- set -------------------------------------------------------------------------------------------------------------

# Only the live town handoff supplies the street, yard and crowd. A direct
# start on the trail still needs its own complete departure area.
var reuse_departure_town := false

func _gun_in_the_sun() -> bool:
	return true

func _build_steps() -> Array:
	var steps := [_step_light, _step_path, _step_ground, _step_trail, _step_grass,
		_build_lake_signpost, _build_camp_board, _step_lake, _step_horse, _step_reins]
	if not reuse_departure_town:
		steps.append_array([_step_departure_yard, _step_desert, _step_departure_space, _step_departure_crowd])
	early = Ep2AuctionEarly.new()
	steps.append(func() -> void:
		_visuals.add_child(early)
		_road_drawn_ahead())
	steps.append_array(early.steps())
	steps.append(_step_bandits)
	for i in BANDIT_SPECS.size():
		steps.append(_spawn_foot_bandit.bind(i))
	for spec in RIDER_SPECS:
		steps.append(_spawn_rider.bind(spec))
	steps.append_array([_warm_vultures, _build_vultures, _step_warm_music])
	return steps

func _step_warm_music() -> void:
	Ep2DrawMusic.warm_trail()

func _warm_views() -> Array:
	var first: Array = _route_sample(0.0)
	var ambush: Array = _route_sample(105.0)
	var shore: Array = _route_sample(maxi(0, int(_route_total) - 35))
	return [
		{"eye": (first[0] as Vector3) + Vector3(0.0, MOUNTED_EYE, 0.0), "yaw": float(first[1]), "pitch": -0.08},
		{"eye": (first[0] as Vector3) + Vector3(0.0, MOUNTED_EYE, 0.0), "yaw": float(first[1]) + 0.8, "pitch": -0.1},
		{"eye": (ambush[0] as Vector3) + Vector3(0.0, MOUNTED_EYE, 0.0), "yaw": float(ambush[1]), "pitch": -0.04},
		{"eye": (shore[0] as Vector3) + Vector3(0.0, MOUNTED_EYE, 0.0), "yaw": float(shore[1]), "pitch": -0.03},
	]

func _step_light() -> void:
	var env := Environment.new()
	_env_node.environment = env
	Ep2GoldTown.apply_desert_grade(env, _sun, 1.0)
	_desert_env=env.duplicate(true)
	Ep2SunShadows.two_zones(_sun)

func _step_path() -> void:
	_route_pts = _smooth(TRAIL_POINTS, 1.5)
	_route_arc = PackedFloat32Array()
	_route_arc.append(0.0)
	var total: float = 0.0
	for i in range(1, _route_pts.size()):
		total += _route_pts[i].distance_to(_route_pts[i - 1])
		_route_arc.append(total)
	_route_total = total

func _step_departure_yard() -> void:
	# Town, ranch, river, train and landmark placements share the town's actual survey.
	# Only the origin changes: the saddle is (0,0,0). The town remains behind us.
	var parent := Node3D.new()
	parent.name = "DepartureTown"
	_visuals.add_child(parent)
	parent.position = -GoldTownChamber.DEPART_HORSE
	var survey: Dictionary = {}
	for step in Ep2GoldTown.build_steps(parent, true, false, survey):
		await step.call()
		if Ep2Slice.due(): await Ep2Slice.next()
	_town_walls = survey.get("walls", [])
	_town_props = survey.get("props", [])
	_departure_yard = parent.find_child("StableYard", true, false) as Ep2StableYard
	# The purchased horse is beneath the camera, never duplicated in the paddock. This step usually runs while he is still in town (the
	# trail is prebuilt from GEARED on), before the hand-off says which horse: _on_setup marks the right one again (G7).
	_mark_ridden_in_copy(int(handoff.get("horse_index", Ep2StableYard.RAIL)))
	_departure_survey = survey
	_departure_parent = parent

## The copy of Dude's yard: the horse he rode off on (index) is the one under him, where it stood - hidden in the paddock, its solid gone.
## A horse hidden by an earlier (prebuild-time) guess comes back.
var _ridden_solid: Array = []
func _mark_ridden_in_copy(index: int) -> void:
	if _departure_yard == null or _departure_yard.horses.size() <= 1:
		return
	var prev: Node3D = _departure_yard.rail_horse()
	if prev != null and prev != _departure_yard.horses[clampi(index, 0, _departure_yard.horses.size() - 1)]:
		prev.show()
		if not _ridden_solid.is_empty():
			_departure_yard._solids.append(_ridden_solid)
			_town_props.append(_ridden_solid[1])
			_ridden_solid = []
	_departure_yard.mark_ridden(index)
	var h: Node3D = _departure_yard.rail_horse()
	if h == null:
		return
	h.hide()
	for entry in _departure_yard._solids.duplicate():
		if entry[0] == h:
			_town_props.erase(entry[1])
			_departure_yard._solids.erase(entry)
			_ridden_solid = entry

func _ride_handoff_horse() -> void:
	Ep2HorseCoat.wear_his(_horse, armory)
	if handoff.has("horse_index"):
		_mark_ridden_in_copy(int(handoff["horse_index"]))

var _departure_survey: Dictionary = {}
var _departure_parent: Node3D = null
func _step_departure_space() -> void:
	_return_crowd = Ep2TownPeople.new()
	await _return_crowd.configure_space(_departure_survey)

func _step_departure_crowd() -> void:
	if _return_crowd != null and _departure_parent != null:
		_return_crowd.begin_build(_departure_parent)
		await _return_crowd.add_roster(_departure_parent, 0, Ep2TownPeople.ROSTER.size())
		_return_crowd.finish_build()

const FLOOR_SIZE := Vector2(1600.0, 1700.0)
const FLOOR_CENTER := Vector3(90.0, -0.012, 40.0)
const TOWN_FLOOR := "DesertFloor"
var _hidden_town_floor: Node3D

func _step_ground() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "TrailDesertFloor"
	var plane := PlaneMesh.new()
	plane.size = FLOOR_SIZE
	ground.mesh = plane
	_sand_material=ShaderMaterial.new()
	_sand_material.shader=load("res://src/episode2/art/trail_sand.gdshader")
	_sand_material.set_shader_parameter("sand",load("res://src/episode2/assets/town/tex_desert.jpg"))
	if Ep2Pbr.available():
		_sand_material.set_shader_parameter("relief",Ep2Pbr._load("bank_dry","normal"))
		_sand_material.set_shader_parameter("has_relief",true)
	_sand_material.set_shader_parameter("lake_inverse",lake_transform().affine_inverse())
	if ResourceLoader.exists(Ep2LakeLandscape.FLOOR):
		_sand_material.set_shader_parameter("forest",load(Ep2LakeLandscape.FLOOR))
		_sand_material.set_shader_parameter("has_forest",true)
		var start: Vector3 = lake_transform().affine_inverse() * _route_pts[0]
		_sand_material.set_shader_parameter("approach_dir",(Vector2(start.x, start.z) - Vector2(Ep2LakeLandform.CENTER_X, 20.0)).normalized())
	ground.material_override = _sand_material
	ground.position = FLOOR_CENTER
	_sand_material.set_shader_parameter("node_to_trail", Projection(ground.transform))   # L5: the lake test in the trail's own frame
	_visuals.add_child(ground)

func _step_trail() -> void:
	_road_survey=Node3D.new()
	await Ep2LakeRoad.build_sliced(_visuals,Vector3.ZERO,_road_survey)

func _step_grass() -> void:
	var ecotone := ShaderMaterial.new()
	_ecotone_material=ecotone
	ecotone.shader=load("res://src/episode2/art/trail_ecotone.gdshader")
	ecotone.set_shader_parameter("lake_inverse",lake_transform().affine_inverse())
	ecotone.set_shader_parameter("sand",load("res://src/episode2/assets/town/tex_desert.jpg"))
	ecotone.set_shader_parameter("forest",load(Ep2LakeLandscape.FLOOR))
	var field: MeshInstance3D = await Ep2LakeRoad.band(_visuals,_route_pts,190.0,ecotone,0.006)
	field.name="GradualGrassApproach"
	ecotone.set_shader_parameter("node_to_trail",Projection(field.transform))          # L5: the lake test in the trail's own frame

# Each two-sided TextMesh is generated synchronously. Budget the two boards separately.
var _lake_signpost: Node3D
const SIGNPOST_BEFORE_END := 175.0
func _build_lake_signpost() -> void:
	var sample: Array = _route_sample(_route_total - SIGNPOST_BEFORE_END)
	var yaw: float = float(sample[1])
	var right := Vector3(-cos(yaw), 0.0, sin(yaw))
	var root := Node3D.new()
	_lake_signpost = root
	root.name = "LogansLakeSignpost"
	_visuals.add_child(root)
	root.position = (sample[0] as Vector3) - right * 3.4
	root.rotation.y = yaw + PI            # the board faces the oncoming rider
	var wood: Material = _plain(Color(0.42, 0.27, 0.14), 0.9)
	_box(Vector3(0.16, 2.9, 0.16), Vector3(0, 1.15, -0.13), wood, root)
	Ep2Signpost.board(root, Vector3(2.5, 0.62, 0.1), Vector3(0, 2.05, 0), wood, "LOGAN'S LAKE", Color(0.97, 0.84, 0.56))   # root +Z faces the rider

func _build_camp_board() -> void:
	var wood: Material = _plain(Color(0.42, 0.27, 0.14), 0.9)
	Ep2Signpost.board(_lake_signpost, Vector3(1.9, 0.42, 0.1), Vector3(0.18, 1.42, 0), wood, "LOGAN'S CAMP AHEAD", Color(0.97, 0.84, 0.56))

## The town's own desert (rocks, scrub, mesas) in the town's frame, under the copy of the town: the live town brings its own.
func _step_desert() -> void:
	GoldTownChamber.build_town_desert(_departure_parent)

func _on_a_bandit(at: Vector3) -> bool:
	for spec in BANDIT_SPECS:
		var sample: Array = _route_sample(float(spec["s"]))
		var yaw: float = float(sample[1])
		var spot: Vector3 = (sample[0] as Vector3) + Vector3(-cos(yaw), 0.0, sin(yaw)) * float(spec["lat"])
		if Vector2(at.x - spot.x, at.z - spot.z).length() < 5.0:
			return true
	return false

func _step_lake() -> void:
	# Use the lake's authored firs on the approach, rather than primitive tree stand-ins.
	if not Ep2Extras.has(Ep2LakeLandscape.KIT): return
	await Ep2Slice.warm(Ep2LakeLandscape.KIT)
	var kit: Node3D=(load(Ep2LakeLandscape.KIT) as PackedScene).instantiate()
	var landscape:=Ep2LakeLandscape.new()
	var placements: Array=[]
	for i in 100:
		var progress: float=float(i)/99.0
		var sample: Array=_route_sample(180.0+(1.0-pow(1.0-progress,0.65))*(_route_total-180.0))
		if (sample[0] as Vector3).distance_to(_route_pts[-1]) < LAKE_REVEAL_DISTANCE:continue
		var yaw: float=float(sample[1])
		var side:=Vector3(-cos(yaw),0,sin(yaw))
		var at: Vector3=(sample[0] as Vector3)+side*(11.0+float((i*7)%15))*(1.0 if i%2==0 else -1.0)
		for _try in 4:
			if not _on_a_bandit(at): break
			at+=side*(3.0 if i%2==0 else -3.0)                # a man's rock stands clear of the branches
		if Ep2LakeRoad.branch_dist(at)<8.0:continue      # C7: no tree stands on the auction fork's road
		var local: Vector3=lake_transform().affine_inverse()*at
		if local.x>=-130 and local.x<=170 and local.z>=-100 and local.z<=210:
			at.y=Ep2LakeLandform.terrain_height(local.x,local.z)
		placements.append(Transform3D(Basis(Vector3.UP,float(i)*2.4).scaled(Vector3.ONE*(0.55+progress*.55)),at))
	for piece in ["Wood","Needles"]:
		if Ep2Slice.due(): await Ep2Slice.next()
		var template: MeshInstance3D=kit.find_child("FirA_"+piece,true,false)
		_firs.append(landscape._instances(_visuals,template.mesh,placements,landscape._bark() if piece=="Wood" else landscape._foliage(Ep2LakeLandscape.BRANCH,12.0,.1),"ApproachFir_"+piece))
	_fir_places = placements
	kit.free()

var _firs: Array = []                          # the approach firs' wood and needles, one instance per place
var _fir_places: Array = []
var _fir_wrecks: Array = []                    # [{node, axis, angle, goal, v, broke}]

## The trees the herd can run into, in its own order: (x, z, trunk radius).
func _herd_trees() -> Array:
	var out: Array = []
	for t in _fir_places:
		var at: Transform3D = t
		out.append(Vector3(at.origin.x, at.origin.z, 0.26 * at.basis.get_scale().y))
	return out

## A buffalo hit this tree: a glancing blow leaves it leaning, a square one snaps the trunk and it goes down the way the herd runs.
func _on_tree_struck(index: int, along: Vector3, broke: bool) -> void:
	var place: Transform3D = _fir_places[index]
	var wreck: Dictionary = {}
	for w in _fir_wrecks:
		if int(w["index"]) == index:
			wreck = w
	if wreck.is_empty():
		var tree := Node3D.new()
		tree.name = "StruckFir%d" % index
		_visuals.add_child(tree)
		tree.position = place.origin
		for mmi in _firs:
			var src: MultiMeshInstance3D = mmi
			src.multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), place.origin - Vector3(0, 4, 0)))
			var part := MeshInstance3D.new()
			part.mesh = src.multimesh.mesh
			part.material_override = src.material_override
			part.basis = place.basis
			tree.add_child(part)
		wreck = {"index": index, "node": tree, "angle": 0.0, "v": 0.0, "broke": false, "stump": null}
		_fir_wrecks.append(wreck)
	wreck["axis"] = Vector3.UP.cross(along).normalized()
	wreck["goal"] = 0.16 if not broke else 1.50
	if broke and not bool(wreck["broke"]):
		wreck["broke"] = true
		var size: float = place.basis.get_scale().y
		var stump := MeshInstance3D.new()
		stump.name = "Stump"
		var trunk := CylinderMesh.new()
		trunk.bottom_radius = 0.24 * size
		trunk.top_radius = 0.17 * size
		trunk.height = 0.75
		trunk.radial_segments = 9
		stump.mesh = trunk
		stump.material_override = (_firs[0] as MultiMeshInstance3D).material_override
		_visuals.add_child(stump)
		stump.position = place.origin + Vector3(0.0, 0.34, 0.0)
		wreck["stump"] = stump
	for k in (5 if broke else 2):
		IMPACTS.hit(attempt_fx_root(), _visuals.to_global(place.origin + Vector3(0, 0.5 + 0.35 * float(k), 0)), -along, "wood", 2.4)

func _tick_fir_wrecks(delta: float) -> void:
	for w in _fir_wrecks:
		var goal: float = float(w["goal"])
		var angle: float = float(w["angle"])
		if angle >= goal:
			continue
		var v: float = float(w["v"]) + delta * ((1.1 + 5.2 * sin(angle)) if bool(w["broke"]) else 3.0)
		angle = minf(goal, angle + v * delta)
		if angle >= goal and bool(w["broke"]) and v > 0.5:
			_flat_dust((w["node"] as Node3D).position + (w["axis"] as Vector3).cross(Vector3.UP) * 3.0)
			v = 0.0
		w["v"] = v
		w["angle"] = angle
		var node: Node3D = w["node"]
		node.basis = Basis(w["axis"], angle)
		node.position.y = (_fir_places[int(w["index"])] as Transform3D).origin.y + (0.45 * sin(angle) if bool(w["broke"]) else 0.0)

func _restore_firs() -> void:
	for w in _fir_wrecks:
		(w["node"] as Node3D).queue_free()
		if w["stump"] != null:
			(w["stump"] as Node3D).queue_free()
		for mmi in _firs:
			(mmi as MultiMeshInstance3D).multimesh.set_instance_transform(int(w["index"]), _fir_places[int(w["index"])])
	_fir_wrecks.clear()

func _smooth(points: Array, spacing: float) -> PackedVector3Array:
	return Ep2LakeRoad.smooth(points,spacing)

func _ribbon(points: PackedVector3Array, width: float, mat: Material, y: float) -> MeshInstance3D:
	return Ep2LakeRoad.ribbon(_visuals,points,width,mat,y)

func _route_sample(distance: float) -> Array:
	if _route_pts.is_empty():
		return [Vector3.ZERO, 0.0]
	var s: float = clampf(distance, 0.0, _route_total)
	var i: int = 1
	while i < _route_arc.size() - 1 and _route_arc[i] < s:
		i += 1
	var a: Vector3 = _route_pts[i - 1]
	var b: Vector3 = _route_pts[i]
	var segment: float = maxf(_route_arc[i] - _route_arc[i - 1], 0.001)
	var t: float = clampf((s - _route_arc[i - 1]) / segment, 0.0, 1.0)
	return [a.lerp(b, t), atan2(b.x - a.x, b.z - a.z)]

# --- the horse -------------------------------------------------------------------------------------------------------

func _step_horse() -> void:
	await Ep2Slice.warm(HORSE_MODEL)
	_horse = _horse_instance(_visuals)
	_horse.name = "DudesHorse"
	if Ep2Slice.due(): await Ep2Slice.next()
	Ep2HorseCoat.ridden = str(handoff.get("horse_coat", Ep2HorseCoat.ridden))     # the horse Lil Blunt picked at Dude's yard
	Ep2HorseCoat.apply(_horse, Ep2HorseCoat.ridden)
	_horse_anim = _find_horse_anim(_horse)
	_set_horse_clip("horse_stand", 1.0)
	await Ep2HorseWound.cut_ahead(_horse)
	if Ep2Slice.due(): await Ep2Slice.next()
	Ep2HorseWound.of(_horse)                    # built with the room, not at the first shot

func _horse_instance(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var model: Node3D = null
	if ResourceLoader.exists(HORSE_MODEL):
		model = (load(HORSE_MODEL) as PackedScene).instantiate() as Node3D
	if model != null:
		model.rotation.y = -PI * 0.5       # the supplied horse faces +X; every trail actor faces local +Z
		root.add_child(model)
		var anim: AnimationPlayer = _find_horse_anim(root)
		if anim != null:
			for clip in anim.get_animation_list():
				anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			HORSE_GAIT.install(anim)
	else:
		var coat: StandardMaterial3D = _plain(Color(0.30, 0.16, 0.075), 0.92)
		var dark: StandardMaterial3D = _plain(Color(0.09, 0.055, 0.03), 0.95)
		_box(Vector3(0.76, 0.82, 1.75), Vector3(0.0, 1.02, 0.0), coat, root)
		var neck := _box(Vector3(0.43, 0.92, 0.48), Vector3(0.0, 1.48, 0.70), coat, root)
		neck.rotation.x = -0.38
		_box(Vector3(0.40, 0.42, 0.70), Vector3(0.0, 1.82, 1.08), coat, root)
		_box(Vector3(0.10, 0.48, 1.05), Vector3(0.0, 1.47, 0.43), dark, root)
		for sx in [-0.26, 0.26]:
			for sz in [-0.58, 0.58]:
				_cyl(0.075, 0.095, 0.92, Vector3(sx, 0.46, sz), coat, root, 7)
	return root

func _find_horse_anim(root: Node) -> AnimationPlayer:
	for node in root.find_children("*", "AnimationPlayer", true, false):
		return node as AnimationPlayer
	return null

func _set_horse_clip(clip: String, speed_scale: float) -> void:
	_horse_clip = clip
	if _horse_anim == null:
		return
	if _horse_anim.current_animation != clip or not _horse_anim.is_playing():
		if _horse_anim.has_animation(clip):
			_horse_anim.play(clip, 0.18)
	_horse_anim.speed_scale = speed_scale

## Moves its legs for a horse travelling at `speed` m/s (stand, walk, long walk, trot or gallop).
func _pace_horse(speed: float, blend: float = 0.28) -> void:
	if _horse_anim == null:
		_horse_clip = "horse_walk" if speed > HORSE_GAIT.MOVING else "horse_stand"
		return
	HORSE_GAIT.drive(_horse_anim, speed, blend)
	_horse_clip = _horse_anim.current_animation.trim_prefix("gait/")

## The reins are his while he sits in the saddle; thrown, down or walking they lie on the horse.
func _reins() -> Array:
	return [_horse, false] if _horse != null and _mounted and not _horse_left and not _unhorse_active and not _failing and _taking_horse < 0 else []

func _step_reins() -> void:
	Ep2HorseTack.put_on(_horse)
	_build_rein_hand()
	Ep2OneHand.warm(_vm)

func _update_horse(_delta: float) -> void:
	if _horse == null:
		return
	if not _horse_left and (_mounted or _unhorse_active):
		var under: Vector3 = _player_pos - (_shore_side * _shore_dismount if _ending else Vector3.ZERO)
		_horse.position.x = under.x
		_horse.position.z = under.z
		var riding_yaw: float = _travel_yaw + (PI if _speed < -0.05 else 0.0)
		if absf(_side_speed) > 0.05:
			riding_yaw = _travel_yaw + atan2(-_side_speed, _speed)
		_horse.rotation.y = rotate_toward(_horse.rotation.y, riding_yaw, HORSE_TURN_RATE * _delta) if absf(_side_speed) > 0.05 else riding_yaw
	if _unhorse_active:
		return
	if _horse_left:
		_set_horse_clip("horse_stand", 1.0)
	elif _ending and _mounted:
		_pace_horse(_speed)      # walking on to the water as he slides off
	elif _mounted:
		_pace_horse(Vector2(_speed, _side_speed).length())
	else:
		_set_horse_clip("horse_stand", 1.0)

# --- bandits and their cover -----------------------------------------------------------------------------------------

func _step_bandits() -> void:
	_ride_rock_solids.clear()
	_build_ambush_cover()
	_begin_bandits()

func _build_ambush_cover() -> void:
	var rock: StandardMaterial3D = _tex(ROCK_TEX, Color(0.43, 0.35, 0.27), 0.32)
	for i in BANDIT_SPECS.size():
		var spec: Dictionary = BANDIT_SPECS[i]
		var sample: Array = _route_sample(float(spec["s"]))
		var yaw: float = float(sample[1])
		var right := Vector3(-cos(yaw), 0.0, sin(yaw))
		var home: Vector3 = (sample[0] as Vector3) + right * float(spec["lat"])
		var toward: Vector3 = (sample[0] as Vector3) - home
		toward.y = 0.0
		toward = toward.normalized()
		var cover := _sphere(1.0, home + toward * 1.15 + Vector3(0.0, 0.42, 0.0), rock, _visuals, 0.68)
		cover.scale = Vector3(1.65 + float(i % 2) * 0.35, 1.0, 0.8)
		cover.rotation.y = atan2(toward.x, toward.z) + (float(i % 3) - 1.0) * 0.18
		cover.name = "AmbushRock%d" % i
		_ride_rock_solids.append(Vector4(cover.position.x, cover.position.z, maxf(cover.scale.x, cover.scale.z), float(spec["s"])))
		shot_line.add_sphere_mesh(cover, self)              # G10: the rock he hides behind stops a round
		if i % 3 == 2:
			# One man in each group watches from a low ridge rather than from the same rock silhouette.
			var ridge := _sphere(2.6, home + Vector3(0.0, -0.12, 0.0), rock, _visuals, 0.24)
			ridge.scale = Vector3(1.25, 1.0, 1.1)
			ridge.name = "AmbushLedge%d" % i
			_ride_rock_solids.append(Vector4(ridge.position.x, ridge.position.z, 2.6 * maxf(ridge.scale.x, ridge.scale.z), float(spec["s"])))
			shot_line.add_sphere_mesh(ridge, self)

func _spawn_bandits() -> void:
	_begin_bandits()
	for i in BANDIT_SPECS.size():
		_spawn_foot_bandit(i)
	for spec in RIDER_SPECS:
		_spawn_rider(spec)

func _begin_bandits() -> void:
	_bandits.clear()
	_bandits_root = Node3D.new()
	_bandits_root.name = "TrailBandits"
	_visuals.add_child(_bandits_root)

## The Borchardt men run at him; the 1886 men stay behind their rocks and shoot from there.
static func is_rusher(i: int) -> bool:
	return Ep2HammerLoadout.gun_for(Ep2HammerLoadout.LAKE_TRAIL, i) == Ep2ArmoryState.BORCH

func _spawn_foot_bandit(i: int) -> void:
	await Ep2Slice.warm(str(RIDER_MODELS[0]))
	var spec: Dictionary = BANDIT_SPECS[i]
	var sample: Array = _route_sample(float(spec["s"]))
	var yaw: float = float(sample[1])
	var right := Vector3(-cos(yaw), 0.0, sin(yaw))
	var home: Vector3 = (sample[0] as Vector3) + right * float(spec["lat"])
	home.y = 0.42 if i % 3 == 2 else 0.0
	var root := Node3D.new()
	root.name = "Ambusher%d" % i
	_bandits_root.add_child(root)
	root.position = home + Vector3(0.0, -HOLDOUT_HIDE, 0.0)
	var height: float = 1.74 + float(i % 3) * 0.055
	# P3-C: the zone's loadout table says which men carry the 1886 (two-handed Hammer riflemen) and which the Borchardt
	var gun_id: String = Ep2HammerLoadout.gun_for(Ep2HammerLoadout.LAKE_TRAIL, i)
	var role: String = "rush" if is_rusher(i) else "hold"
	if gun_id == Ep2ArmoryState.WIN and not Ep2HammerLoadout.rifle_available():
		gun_id = BANDIT_GUN
	var parts: Dictionary = await _make_bandit(root, height, BANDIT_TINTS[i % BANDIT_TINTS.size()], gun_id, i)
	var folk: Ep2TownFolk = parts["folk"]
	folk.face_yaw(atan2((sample[0] as Vector3).x - home.x, (sample[0] as Vector3).z - home.z))
	_bandits.append({"root": root, "home": home, "s": float(spec["s"]), "ambush": int(spec["ambush"]),
		"state": "cover", "cool": 0.25 + float(i % 3) * 0.42, "tell": 0.0, "tell_need": 1.0,
		"last_tell": 0.0, "shots": 0, "rider": false, "released": true, "chase_s": 0.0,
		"horse_anim": null, "height": height, "folk": folk, "gun": parts["gun"], "glint": parts["glint"],
		"accents": parts["accents"], "rigged": bool(parts.get("rigged", false)), "role": role, "exposed": false, "rush_t": 0.0, "gun_id": gun_id})

func _make_bandit(root: Node3D, height: float, tint: Color, gun_id: String = BANDIT_GUN, coat: int = 0) -> Dictionary:
	if gun_id == Ep2ArmoryState.WIN:
		return _make_rifleman(root, height, tint)
	var charger: Dictionary = await _make_charger(root, height, tint, coat)
	if not charger.is_empty():
		return charger
	var folk := Ep2TownFolk.new()
	root.add_child(folk)
	folk.setup(COWBOY_MODEL, height, Color(0.22, 0.16, 0.11), false)
	folk.set_pose("idle")
	var accent_mat: StandardMaterial3D = _plain(tint, 0.9)
	var accents: Array = []
	accents.append(_box(Vector3(0.30, 0.13, 0.045), Vector3(0.0, height * 0.76, 0.13), accent_mat, folk))
	accents.append(_box(Vector3(0.38, 0.05, 0.36), Vector3(0.0, height * 0.94, 0.0), accent_mat, folk))
	var gun := Node3D.new()
	gun.name = "BanditRevolver"
	folk.add_child(gun)
	_arm_bandit(gun)
	gun.position = GoldTownChamber.COWBOY_HAND_DRAW * height
	gun.visible = false
	var glint := _sphere(0.055, Vector3(0.0, 0.0, 0.23), _glow(Color(1.0, 0.91, 0.60), 5.0), gun)
	glint.name = "TelegraphGlint"
	glint.visible = false
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return {"folk": folk, "gun": gun, "glint": glint, "accents": accents}

## A rigged Borchardt man: he runs on real legs with the gun in his hand. {} when no rigged townsman is in the build.
func _make_charger(root: Node3D, height: float, tint: Color, coat: int = 0) -> Dictionary:
	var path: String = Ep2HammerLoadout.pistol_model()
	if path == "":
		return {}
	var folk := Ep2TownFolk.new()
	root.add_child(folk)
	var stands: bool = folk.setup(path, height)
	if Ep2Slice.due(): await Ep2Slice.next()
	var rig: Dictionary = GUNMAN.install(folk, false, 1) if stands else {}
	while rig.has("more"):
		if Ep2Slice.due(): await Ep2Slice.next()
		rig = GUNMAN.install(folk, false, 1)
	if rig.is_empty():
		folk.free()
		return {}
	if Ep2Slice.due(): await Ep2Slice.next()
	folk.walk_clip = GUNMAN.RUN
	folk.walk_clip_speed = GUNMAN.RUN_SPEED
	folk.clip_blend = 0.14
	folk.procedural_bob = false
	if not Ep2HammerLoadout.wear_coat(folk, coat):
		_tint_folk(folk, tint, 0.34)
	var gun := Node3D.new()
	gun.name = "BanditRevolver"
	_arm_bandit(gun)
	if Ep2Slice.due(): await Ep2Slice.next()
	GUNMAN.hold_gun(folk, rig, gun)
	folk.hold_clip("Idle")
	return {"folk": folk, "gun": gun, "glint": _gun_glint(gun), "accents": [], "rigged": true}

func _gun_glint(gun: Node3D) -> MeshInstance3D:
	var glint := _sphere(0.055, Vector3(0.0, 0.0, 0.23), _glow(Color(1.0, 0.91, 0.60), 5.0), gun)
	glint.name = "TelegraphGlint"
	glint.visible = false
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glint

func _tint_folk(folk: Ep2TownFolk, tint: Color, amount: float) -> void:
	var shade: Color = Color(1, 1, 1).lerp(tint, amount)
	for mi in folk.model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for k in (mesh.get_surface_count() if mesh != null else 0):
			var m := mesh.surface_get_material(k) as StandardMaterial3D
			if m != null:
				var own := m.duplicate() as StandardMaterial3D
				own.albedo_color = own.albedo_color * shade
				(mi as MeshInstance3D).set_surface_override_material(k, own)

func _make_rifleman(root: Node3D, height: float, tint: Color) -> Dictionary:
	var folk := Ep2TownFolk.new()
	root.add_child(folk)
	folk.setup(Ep2HammerLoadout.RIFLEMAN_MODEL, height, Color(0.22, 0.16, 0.11), false)
	folk.set_pose("idle")
	if folk.model != null:
		_tint_folk(folk, tint, 0.18)
	var gun := Node3D.new()
	gun.name = "BanditRifle"
	folk.add_child(gun)
	gun.visible = false
	var glint := _sphere(0.055, Ep2HammerLoadout.muzzle_local(height), _glow(Color(1.0, 0.91, 0.60), 5.0), folk)
	glint.name = "TelegraphGlint"
	glint.visible = false
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return {"folk": folk, "gun": gun, "glint": glint, "accents": []}

func _arm_bandit(gun: Node3D) -> void:
	if Ep2Extras.has(Ep2Extras.BORCHARDT_GUN):
		var real: Node3D = (load(Ep2Extras.BORCHARDT_GUN) as PackedScene).instantiate() as Node3D
		real.name = "Borchardt"
		real.position = -GoldTownChamber.OPP_GUN_GRIP
		gun.add_child(real)
		return
	var steel: StandardMaterial3D = _plain(Color(0.20, 0.20, 0.22), 0.35, 0.8)
	var grip: StandardMaterial3D = _plain(Color(0.30, 0.18, 0.09), 0.75)
	Ep2KitProps.place(gun, "Kit_Revolver", Transform3D.IDENTITY, Transform3D.IDENTITY, func(h: Node3D) -> void:
		_box(Vector3(0.03, 0.03, 0.22), Vector3(0.0, 0.0, 0.10), steel, h)
		_box(Vector3(0.035, 0.11, 0.045), Vector3(0.0, -0.065, -0.035), grip, h))

func _spawn_rider(spec: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "ChasingRider" if is_equal_approx(float(spec["start"]), RIDER_START_S) else "HammerRider%d" % int(spec["start"])
	_bandits_root.add_child(root)
	root.visible = false
	var horse: Node3D = _horse_instance(root)
	horse.name = "BanditHorse"
	Ep2HorseTack.put_on(horse)
	if Ep2Slice.due(): await Ep2Slice.next()
	Ep2CreatureHealth.attach(horse, Ep2ArmoryState.HORSE_WOUNDS_MAX - 1)
	var anim: AnimationPlayer = _find_horse_anim(horse)
	var height: float = 1.86
	var parts: Dictionary = _make_rider(root, Color(0.24, 0.035, 0.025), RIDER_SPECS.find(spec))
	if parts.is_empty():
		parts = await _make_bandit(root, height, Color(0.24, 0.035, 0.025))
		parts["seat_y"] = SADDLE_HEIGHT
	var folk: Ep2TownFolk = parts["folk"]
	folk.position.y = float(parts["seat_y"])
	var saddle: Node = RIDER_SEAT.seat_on(folk, horse) if bool(parts.get("seated", false)) else null
	if bool(parts.get("seated", false)):
		height = 1.0          # seated: saddle to the crown of his hat is the target, not a standing man
	_bandits.append({"root": root, "home": Vector3.ZERO, "s": 0.0, "ambush": 2, "state": "cover",
		"cool": 0.5, "tell": 0.0, "tell_need": 1.0, "last_tell": 0.0, "shots": 0, "rider": true,
		"released": false, "chase_s": 0.0, "horse_anim": anim, "horse": horse, "height": height, "folk": folk,
		"gun": parts["gun"], "glint": parts["glint"], "accents": parts["accents"], "role": "ride",
		"exposed": true, "rush_t": 0.0, "seat_y": float(parts["seat_y"]), "seated": bool(parts.get("seated", false)), "spec": spec,
		"rigged": bool(parts.get("rigged", false)), "hips": parts.get("hips", Vector3(0.0, 0.95, 0.0)), "pace": 0.0, "lane": float(spec["side"]), "saddle": saddle})

## A rigged rider in the RanchRide pose with his hips on the saddle, or {} when no rigged townsman is in the build.
func _make_rider(root: Node3D, tint: Color, coat: int = 0) -> Dictionary:
	var path: String = ""
	for candidate in RIDER_MODELS:
		if (str(candidate).begins_with(Ep2Extras.PEOPLE_DIR) and Ep2Extras.has(str(candidate))) or (not str(candidate).begins_with(Ep2Extras.PEOPLE_DIR) and ResourceLoader.exists(str(candidate))):
			path = str(candidate)
			break
	if path == "":
		return {}
	var folk := Ep2TownFolk.new()
	folk.name = "SeatedRider"
	root.add_child(folk)
	if not folk.setup(path, 1.78) or not folk.has_clips():
		folk.queue_free()
		return {}
	var ap: AnimationPlayer = folk.anim_player()
	var skel: Skeleton3D = null
	for node in folk.model.find_children("*", "Skeleton3D", true, false):
		skel = node
		break
	if skel == null:
		folk.queue_free()
		return {}
	# axes and metres of the skeleton relative to the folk model (the stable yard's own recipe for Dude)
	var relative: Transform3D = _relative_to(skel, folk.model)
	var inverse: Basis = relative.basis.inverse()
	var unit: float = maxf(0.0001, folk.model.scale.y * relative.basis.get_scale().y)
	if not Ep2RanchPose.install_ride(ap, skel, (inverse * Vector3.BACK).normalized(), (inverse * Vector3.UP).normalized(), unit):
		folk.queue_free()
		return {}
	var rig: Dictionary = GUNMAN.install(folk)
	folk.clip_blend = 0.16
	folk.hold_clip(Ep2RanchPose.RIDE)
	ap.seek(0.0, true)
	var hips: int = -1
	for b in skel.get_bone_count():
		if skel.get_bone_name(b).to_lower().ends_with("hips"):
			hips = b
			break
	var hip_local: Vector3 = Vector3(0, 0.95, 0)
	if hips >= 0:
		hip_local = (folk.model.transform * relative) * skel.get_bone_global_pose(hips).origin
	var seat_y: float = SADDLE_HEIGHT + RIDER_HIP_LIFT - hip_local.y
	folk.position = Vector3(-hip_local.x, seat_y, -0.15 - hip_local.z)
	var accents: Array = []
	if not Ep2HammerLoadout.wear_coat(folk, coat):
		_tint_folk(folk, tint, 0.34)
		accents.append(_box(Vector3(0.30, 0.13, 0.045), hip_local + Vector3(0.0, 0.42, 0.13), _plain(tint, 0.9), folk))   # bandana
	var gun := Node3D.new()
	gun.name = "BanditRevolver"
	_arm_bandit(gun)
	if rig.is_empty():
		folk.add_child(gun)
		gun.position = hip_local + Vector3(0.24, 0.42, 0.38)
	else:
		GUNMAN.hold_gun(folk, rig, gun)
		folk.play_clip(Ep2RanchPose.RIDE)
	return {"folk": folk, "gun": gun, "glint": _gun_glint(gun), "accents": accents, "seat_y": seat_y, "seated": true,
		"rigged": not rig.is_empty(), "hips": hip_local}

func _relative_to(node: Node3D, top: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var c: Node = node
	while c != null and c != top:
		if c is Node3D:
			t = (c as Node3D).transform * t
		c = c.get_parent()
	return t

## The rest pose between shots: a seated rider goes back to his ride clip (the rig's "idle" would stand him up on the saddle).
func _bandit_rest(b: Dictionary) -> void:
	var folk: Ep2TownFolk = b["folk"]
	if bool(b.get("seated", false)):
		folk.pose_name = "idle"
		folk.hold_clip(Ep2RanchPose.RIDE)
	elif bool(b.get("rigged", false)):
		folk.pose_name = "idle"
		folk.walk_clip = GUNMAN.RUN
		folk.walk_clip_speed = GUNMAN.RUN_SPEED
		folk.hold_clip("Idle")
	else:
		folk.set_pose("idle")

## Gun up: standing, running or in the saddle.
func _bandit_aim(b: Dictionary) -> void:
	var folk: Ep2TownFolk = b["folk"]
	if not bool(b.get("rigged", false)):
		folk.set_pose("draw")
		return
	folk.pose_name = "draw"
	if bool(b.get("seated", false)):
		folk.hold_clip(GUNMAN.RIDE_AIM)
		return
	folk.walk_clip = GUNMAN.RUN_AIM
	folk.walk_clip_speed = GUNMAN.RUN_AIM_SPEED
	folk.hold_clip(GUNMAN.AIM)

func _bandit_range(b: Dictionary) -> float:
	return RIFLE_RANGE if str(b.get("gun_id", BANDIT_GUN)) == Ep2ArmoryState.WIN else SHOT_RANGE

func _tick_bandits(delta: float) -> void:
	var aiming: int = 0
	for b in _bandits:
		if str(b["state"]) == "telegraph":
			aiming += 1
	for i in _bandits.size():
		var b: Dictionary = _bandits[i]
		var root: Node3D = b["root"]
		var folk: Ep2TownFolk = b["folk"]
		var rider: bool = bool(b["rider"])
		if str(b["state"]) == "dead":
			if rider:
				_tick_loose_horse(b, delta)
				_tick_rider_fall(b, delta)
			else:
				folk.step(delta)
			continue
		var distance: float = _bandit_world_position(b).distance_to(_player_pos)
		var active: bool = false
		if rider:
			active = _tick_rider(b, delta)
		else:
			var spec_s: float = float(b["s"])
			if _route_s > spec_s + AMBUSH_BEHIND and distance > GIVE_UP_RANGE:
				_outrun_bandit(b)
			active = str(b["state"]) != "outrun" and _route_s > spec_s - (RIFLE_AHEAD if str(b["role"]) == "hold" else AMBUSH_AHEAD)
		if not active:
			if str(b["state"]) == "telegraph":
				_cancel_telegraph(b)
			_step_bandit(b, delta)
			continue
		var reach: float = _bandit_range(b)
		var may_aim: bool = aiming < AIMS_AT_ONCE or distance <= POINT_BLANK
		if str(b["role"]) == "rush" and str(b["state"]) in ["cover", "recover"] and distance <= reach \
				and (not bool(b["exposed"]) or distance > RUSH_STANDOFF + RUSH_AGAIN):
			_begin_rush(b)
		if str(b["state"]) == "rush":
			if _tick_rush(i, delta, may_aim):
				aiming += 1
			continue
		_bandit_face_player(b)
		if str(b["state"]) == "telegraph":
			b["tell"] = float(b["tell"]) + delta
			var tell: float = float(b["tell"])
			if not rider and not bool(b["exposed"]):
				var home: Vector3 = b["home"]
				root.position.y = home.y - HOLDOUT_HIDE * (1.0 - clampf(tell / 0.28, 0.0, 1.0))
			if bool(b.get("resume_approach", false)):
				_run_at_player(b, RUSH_AIM_SPEED)
			var glint: MeshInstance3D = b["glint"]
			glint.scale = Vector3.ONE * (1.0 + 0.35 * sin(tell * 25.0))
			if tell >= float(b["tell_need"]):
				if distance <= reach + 4.0:
					_fire_bandit(i)
				else:
					_cancel_telegraph(b)
				if bool(b.get("resume_approach", false)):
					b["resume_approach"] = false
					b["state"] = "rush"
		else:
			b["cool"] = maxf(0.0, float(b["cool"]) - delta)
			if float(b["cool"]) <= 0.0 and distance <= reach and may_aim:
				_begin_telegraph(i)
				aiming += 1
		_step_bandit(b, delta)

func _step_bandit(b: Dictionary, delta: float) -> void:
	var folk: Ep2TownFolk = b["folk"]
	folk.step(delta)
	if bool(b["rider"]):
		_seat_rider(b)

## A rusher leaves his rock: he stands, draws nothing yet, and runs at Lil Blunt.
func _begin_rush(b: Dictionary) -> void:
	b["state"] = "rush"
	if not bool(b["exposed"]):
		b["rush_t"] = 0.0
	b["exposed"] = true
	b["resume_approach"] = false
	(b["root"] as Node3D).position.y = (b["home"] as Vector3).y
	_bandit_rest(b)

## The approach can include a brief plant-and-fire beat rather than a silent
## sprint. It uses the same visible warning and shared scene budget as the holdouts.
func _tick_rush(index: int, delta: float, may_aim: bool) -> bool:
	var b: Dictionary = _bandits[index]
	var folk: Ep2TownFolk = b["folk"]
	b["rush_t"] = float(b["rush_t"]) + delta
	b["cool"] = maxf(0.0, float(b["cool"]) - delta)
	var aims: bool = may_aim and float(b["rush_t"]) >= RUSH_FIRE_AFTER and float(b["cool"]) <= 0.0
	if not _run_at_player(b, RUSH_SPEED):
		b["state"] = "cover"
		b["cool"] = minf(float(b["cool"]), 0.25)
		_bandit_face_player(b)
	elif aims:
		_begin_telegraph(index)
		b["resume_approach"] = true
	folk.step(delta)
	return aims and str(b["state"]) == "telegraph"

## One frame of his run at Lil Blunt's side of the trail, round the rocks in between. False once he is as close as he comes.
func _run_at_player(b: Dictionary, speed: float) -> bool:
	var folk: Ep2TownFolk = b["folk"]
	var at: Vector3 = _bandit_world_position(b)
	var yaw: float = float(_route_sample(_route_s)[1])
	var right := Vector3(-cos(yaw), 0.0, sin(yaw))
	var side: float = signf((at - _player_pos).dot(right))
	var goal: Vector3 = _player_pos + right * (RUSH_TRAIL_EDGE * (side if side != 0.0 else 1.0))
	var to: Vector3 = goal - at
	to.y = 0.0
	if Vector2(at.x - _player_pos.x, at.z - _player_pos.z).length() <= RUSH_STANDOFF or to.length() < 0.4:
		folk.stop()
		return false
	folk.walk_to(folk.position + _round_rocks(at, to.normalized()) * 2.0, speed)
	return true

func _round_rocks(at: Vector3, dir: Vector3) -> Vector3:
	for rock in _ride_rock_solids:
		var off := Vector3(at.x - rock.x, 0.0, at.z - rock.y)
		var clear: float = rock.z + 0.45
		if off.length() > clear or off.dot(dir) >= 0.0:
			continue
		var out: Vector3 = off.normalized() if off.length() > 0.01 else -dir
		var along := Vector3(-out.z, 0.0, out.x)
		if along.dot(dir) < 0.0:
			along = -along
		return (along + out * clampf((clear - off.length()) * 2.0, 0.0, 1.0)).normalized()
	return dir

func _tick_rider(b: Dictionary, delta: float) -> bool:
	var root: Node3D = b["root"]
	var spec: Dictionary = b.get("spec", {})
	var lag: float = float(spec.get("lag", 8.5))
	if not bool(b["released"]):
		if _route_s < float(spec.get("start", RIDER_START_S)):
			return false
		b["released"] = true
		b["chase_s"] = maxf(0.0, _route_s - lag - 11.5)
		b["pace"] = maxf(6.4, _speed)
		root.visible = true
	if _route_s >= float(spec.get("end", RIDER_END_S)):
		_outrun_bandit(b)
	var chasing: bool = str(b["state"]) != "outrun"
	# he rides for the gap he wants behind Lil Blunt: the horse gathers and checks its pace, it is never slid into place
	var want: float = clampf(_speed + (_route_s - lag - float(b["chase_s"])) * 0.9, 0.0, RIDER_MAX) if chasing else 0.0
	var spooked: float = float(b.get("spooked", 0.0))
	var side: float = float(spec.get("side", b["lane"]))
	if spooked > 0.0:
		b["spooked"] = spooked - delta
		want = RIDER_MAX
		b["lane"] = move_toward(float(b["lane"]), SPOOK_LANE * signf(side), 2.6 * delta)
	elif bool(b.get("lame", false)):
		want = minf(want, LAME_MPS)
		b["lane"] = move_toward(float(b["lane"]), side, 1.2 * delta)
	b["pace"] = move_toward(float(b["pace"]), want, RIDER_ACCEL * delta)
	_ride_on(b, delta)
	return chasing and spooked <= 0.0

## Moves a bandit's horse along the trail at its own pace, turning into the bends, its gait set by that pace.
func _ride_on(b: Dictionary, delta: float) -> void:
	var root: Node3D = b["root"]
	b["chase_s"] = clampf(float(b["chase_s"]) + float(b["pace"]) * delta, 0.0, _route_total)
	var sample: Array = _route_sample(float(b["chase_s"]))
	var yaw: float = float(sample[1])
	var right := Vector3(-cos(yaw), 0.0, sin(yaw))
	var drift: float = (float(b["lane"]) - float(b.get("lane_was", b["lane"]))) / maxf(delta, 0.0001)
	b["lane_was"] = b["lane"]
	root.position = (sample[0] as Vector3) + right * float(b["lane"])
	yaw -= atan2(drift, maxf(float(b["pace"]), 1.0))            # his nose points the way he is going, off the trail or back to it
	root.rotation.y = rotate_toward(root.rotation.y, yaw, HORSE_TURN_RATE * delta) if bool(b.get("ridden", false)) else yaw
	b["ridden"] = true
	b["home"] = root.position
	b["stride"] = HORSE_GAIT.drive(b["horse_anim"] as AnimationPlayer, float(b["pace"]))

## His hips stay on the saddle while he rises and rocks with the gallop.
func _seat_rider(b: Dictionary) -> void:
	var folk: Ep2TownFolk = b["folk"]
	if not bool(b.get("seated", false)):
		folk.position.y = float(b["seat_y"])
		return
	var move: Vector2 = HORSE_GAIT.seat(b["horse_anim"] as AnimationPlayer)
	b["lean"] = lerpf(float(b.get("lean", 0.0)), move.y, 0.25)
	var saddle: Variant = b.get("saddle")
	if is_instance_valid(saddle):
		saddle.run = move_toward(saddle.run, 1.0 if HORSE_GAIT.is_galloping(b["horse_anim"] as AnimationPlayer) else 0.0, 0.03)
		saddle.aiming = folk.pose_name == "draw"
	folk.rotation.x = 0.0 if is_instance_valid(saddle) else float(b["lean"])
	var hips: Vector3 = b["hips"]
	var on_saddle := Vector3(0.0, SADDLE_HEIGHT + RIDER_HIP_LIFT + move.x, -0.15)
	folk.position = on_saddle - folk.basis * hips

## The horse whose rider is down runs on, eases off the trail and stops.
func _tick_loose_horse(b: Dictionary, delta: float) -> void:
	var horse: Node3D = b.get("horse", null)
	if horse == null or bool(b.get("horse_down", false)) or not bool(b["released"]):
		return
	b["pace"] = move_toward(float(b["pace"]), 0.0, LOOSE_BRAKE * delta)
	if float(b["pace"]) > 0.0:
		b["lane"] = move_toward(float(b["lane"]), LOOSE_LANE * signf(float(b["lane"])), 1.6 * delta)
		_ride_on(b, delta)
	elif b["horse_anim"] != null:
		HORSE_GAIT.drive(b["horse_anim"] as AnimationPlayer, 0.0)

## Shot out of the saddle: he is carried on by the horse's speed, goes over backwards to its side, strikes the ground, rolls and lies.
func _begin_rider_fall(b: Dictionary, thrown: bool) -> void:
	var folk: Ep2TownFolk = b["folk"]
	if not bool(b.get("seated", false)) or folk.model == null:
		return
	if is_instance_valid(b.get("saddle")):
		b["saddle"].leave()
	var root: Node3D = b["root"]
	var ahead: Vector3 = root.basis.z.normalized()
	var out: Vector3 = root.basis.x.normalized() * (1.0 if folk.basis.x.dot(root.basis.x) * _fall_side(b) > 0.0 else -1.0)
	var hips: Vector3 = root.transform * (folk.transform * (b["hips"] as Vector3))
	folk.get_parent().remove_child(folk)
	_bandits_root.add_child(folk)
	folk.rotation = Vector3(0.0, root.rotation.y, 0.0)
	folk.facing = root.rotation.y
	folk.clip_blend = 0.32
	folk.play_clip("Idle")
	folk._lay_out()
	folk.facing = root.rotation.y
	b["fall"] = {"hips": hips, "v": ahead * float(b["pace"]) * (0.95 if thrown else 0.62) + out * 2.3 + Vector3.UP * (2.2 if thrown else 1.5),
		"tip": 0.0, "roll": 0.0, "spin": 0.0, "turn": signf(out.dot(root.basis.x)), "down": false, "done": false,
		"low": folk._lie_lift, "hip_h": (b["hips"] as Vector3).y}

## Away from the middle of the trail.
func _fall_side(b: Dictionary) -> float:
	return -1.0 if float(b["lane"]) > 0.0 else 1.0

func _tick_rider_fall(b: Dictionary, delta: float) -> void:
	var folk: Ep2TownFolk = b["folk"]
	if not b.has("fall"):
		folk.step(delta)
		folk.position.y = move_toward(folk.position.y, 0.0, delta * 2.6)
		return
	var f: Dictionary = b["fall"]
	if bool(f["done"]):
		folk.step(delta)
		return
	var v: Vector3 = f["v"]
	var hips: Vector3 = f["hips"]
	v.y -= 9.8 * delta
	hips += v * delta
	f["tip"] = minf(1.0, float(f["tip"]) + delta * 1.9)
	if hips.y <= float(f["low"]) + 0.02 and v.y < 0.0:
		if not bool(f["down"]):
			f["down"] = true
			f["spin"] = clampf(Vector2(v.x, v.z).length() * 1.5, 2.0, 9.0)
			_sfx_body_fall(hips)
			_flat_dust(hips)
			v.y = -v.y * 0.22
		else:
			v.y = 0.0
		hips.y = float(f["low"]) + 0.02
	if bool(f["down"]):
		var slide: float = maxf(0.0, 1.0 - 3.4 * delta)
		v.x *= slide
		v.z *= slide
		f["spin"] = float(f["spin"]) * slide
		f["roll"] = float(f["roll"]) + float(f["spin"]) * delta
		if float(f["spin"]) < 1.2:
			# the last of the roll puts him flat on his back
			var rest: float = roundf(float(f["roll"]) / TAU) * TAU
			f["roll"] = move_toward(float(f["roll"]), rest, 3.6 * delta)
			f["done"] = is_equal_approx(float(f["roll"]), rest) and float(f["tip"]) >= 1.0 and hips.y <= float(f["low"]) + 0.03
	f["v"] = v
	f["hips"] = hips
	var tip: float = float(f["tip"])
	var k: float = tip * tip * (3.0 - 2.0 * tip)
	var lay := Basis(Vector3.RIGHT, -PI * 0.5 * k)
	var roll := Basis((lay * Vector3.UP).normalized(), float(f["roll"]) * float(f["turn"]))
	var turned: Basis = roll * lay
	folk.model.quaternion = turned.get_rotation_quaternion()
	folk.model.position.y = 0.0
	folk.position = hips - folk.basis * (turned * Vector3(0.0, float(f["hip_h"]), 0.0))
	if bool(f["done"]):
		folk.place(Vector3(folk.position.x, 0.0, folk.position.z))
		folk._fall = 1.0
		folk.fall_dead()
		folk.step(0.0)

func _sfx_body_fall(at: Vector3) -> void:
	var path: String = Ep2Stampede.HIT_FALLBACK
	if not ResourceLoader.exists(path):
		return
	var thud := AudioStreamPlayer3D.new()
	thud.stream = load(path)
	thud.bus = "SFX"
	thud.unit_size = 14.0
	_visuals.add_child(thud)
	thud.position = at
	thud.finished.connect(thud.queue_free)
	if thud.is_inside_tree():
		thud.play()

func _flat_dust(at: Vector3) -> void:
	IMPACTS.hit(attempt_fx_root(), _visuals.global_transform * Vector3(at.x, 0.02, at.z) if _visuals.is_inside_tree() else at, Vector3.UP, "dirt", 2.6)

func _outrun_bandit(b: Dictionary) -> void:
	if str(b["state"]) in ["dead", "outrun"]:
		return
	_cancel_telegraph(b)
	b["state"] = "outrun"
	(b["folk"] as Ep2TownFolk).stop()
	if str(b["role"]) == "hold":
		(b["root"] as Node3D).position = b["home"]

## A man with real hands keeps his gun in them; the baked man only shows his in the draw pose.
func _show_gun(b: Dictionary, up: bool) -> void:
	(b["gun"] as Node3D).visible = up or bool(b.get("rigged", false))

func _begin_telegraph(index: int) -> void:
	var b: Dictionary = _bandits[index]
	b["state"] = "telegraph"
	b["tell"] = 0.0
	b["tell_need"] = _rng.randf_range(0.85, 1.2)
	_bandit_aim(b)
	_show_gun(b, true)
	var glint: MeshInstance3D = b["glint"]
	glint.visible = true
	glint.scale = Vector3.ONE
	_bandit_bark(index)

func _cancel_telegraph(b: Dictionary) -> void:
	if str(b["state"]) == "telegraph":
		b["state"] = "cover"
		b["cool"] = maxf(float(b["cool"]), 0.45)
	_show_gun(b, false)
	(b["glint"] as MeshInstance3D).visible = false
	_bandit_rest(b)
	if not bool(b["rider"]) and not bool(b["exposed"]):
		var root: Node3D = b["root"]
		var home: Vector3 = b["home"]
		root.position.y = home.y - HOLDOUT_HIDE

func _fire_bandit(index: int) -> void:
	var b: Dictionary = _bandits[index]
	var folk: Ep2TownFolk = b["folk"]
	b["last_tell"] = float(b["tell"])
	b["shots"] = int(b["shots"]) + 1
	b["state"] = "recover"
	b["cool"] = _rng.randf_range(1.35, 2.15)
	_show_gun(b, false)
	(b["glint"] as MeshInstance3D).visible = false
	_bandit_rest(b)
	folk.kick()
	var muzzle: Vector3 = _bandit_world_position(b) + Vector3(0.0, 1.25 + (SADDLE_HEIGHT if bool(b["rider"]) else 0.0), 0.0)
	var rifle: bool = str(b.get("gun_id", BANDIT_GUN)) == Ep2ArmoryState.WIN
	if rifle:
		# the flash leaves the rifle's muzzle in his aimed pose, not his chest (he is still in Draw at the moment of the shot)
		folk.set_pose("draw")
		muzzle = (folk.global_transform if folk.is_inside_tree() else folk.transform) * Ep2HammerLoadout.muzzle_local(float(b["height"]))
		b["muzzle"] = muzzle
		_bandit_rest(b)
	elif bool(b.get("rigged", false)) and (b["gun"] as Node3D).is_inside_tree():
		muzzle = _to_trail((b["gun"] as Node3D).to_global(Vector3(0.0, 0.0, 0.24)))
	_flash(muzzle)
	_sfx("ep2_winchester_shot_1" if rifle else "ep2_revolver_blast_1")
	if not bool(b["rider"]) and not bool(b["exposed"]):
		# a holdout ducks straight back behind his rock after the shot
		var root: Node3D = b["root"]
		var home: Vector3 = b["home"]
		root.position.y = home.y - HOLDOUT_HIDE
	var distance: float = muzzle.distance_to(_player_pos)
	# G10 both ways: a rock between his muzzle and Lil Blunt takes the round (his own rock, under the muzzle he rose over, never does)
	var chest: Vector3 = _player_pos + Vector3(0.0, (MOUNTED_EYE if _mounted else eye_height) - 0.35, 0.0)
	var los: Vector3 = chest - muzzle
	var cover_t: float = shot_line.first_solid(muzzle, los.normalized(), los.length())
	if cover_t < INF and cover_t > 2.0:
		IMPACTS.hit(attempt_fx_root(), muzzle + los.normalized() * cover_t, -los.normalized(), "stone", 1.0)
		if cover_t > los.length() - 4.0:
			react_near_miss(muzzle)              # the rock right beside him took it: he flinches
		return
	var hit_chance: float = clampf(0.46 - distance * 0.004 - clampf(_speed / MAX_RIDE_SPEED, 0.0, 1.0) * 0.08, 0.16, 0.36)
	if _rng.randf() >= hit_chance:
		return
	if _mounted and _rng.randf() < 0.55:
		_hurt_horse(muzzle)
	else:
		_hurt_player(muzzle, "bullet")

func _bandit_face_player(b: Dictionary) -> void:
	var folk: Ep2TownFolk = b["folk"]
	var at: Vector3 = _bandit_world_position(b)
	var bearing: float = atan2(_player_pos.x - at.x, _player_pos.z - at.z)
	if bool(b["rider"]):
		# he sits square on his horse and only turns a little in the saddle
		folk.face_yaw(clampf(wrapf(bearing - (b["root"] as Node3D).rotation.y, -PI, PI), -0.28, 0.28))
		return
	folk.face_yaw(bearing)

func _bandit_world_position(b: Dictionary) -> Vector3:
	var root: Node3D = b["root"]
	var at: Vector3 = root.global_position if root.is_inside_tree() else root.position
	if not bool(b["rider"]):
		# a rusher's body has run away from his rock: the folk's own ground offset under the (unrotated) ambush root
		var folk: Ep2TownFolk = b["folk"]
		at += Vector3(folk.position.x, 0.0, folk.position.z)
	return at

# --- setup and movement ----------------------------------------------------------------------------------------------

func _on_setup() -> void:
	# The ride song blends in over the town music with the manager's equal-power crossfade (never a cut): the mount frame starts one
	# 8 s blend and the per-frame request in _tick is latched off from here on.
	_trail_music = true
	_lake_music = false
	Ep2DrawMusic.begin_trail(self)
	# Straight from Dude's yard that horse is his, unless he already rides one he took from Hammer's men.
	if handoff.has("horse_coat") and not bool(handoff.get("lake_end", false)) and (armory.horse_from != Ep2ArmoryState.FROM_HAMMER or armory.horse_is_down()):
		armory.take_horse(str(handoff["horse_coat"]), Ep2ArmoryState.FROM_DUDE, armory.horse_wounds,
			armory.horse_dressed if str(handoff["horse_coat"]) == armory.horse_coat else 0, armory.horse_spots)
	_armory_snapshot = armory.snapshot()
	_checkpoint_take(Ep2DrawMusic.TRACK)     # the purse and tallies at the trail start, and the trail's own song
	_beat = Beat.RIDE
	_health = HEALTH_MAX
	_heart_worn = 0.0
	_horse_hp = HORSE_HP_MAX - armory.horse_wounds   # a horse shot earlier is still shot (a saved run, a later ride)
	_show_horse_blood()
	_mounted = bool(handoff.get("horse", true)) and _horse_hp > 0   # Dude's horse (the town hands it over)
	_ending = false
	_trail_time = 0.0
	_rng.seed = 1886
	if _bandits.is_empty():
		_spawn_bandits()
	eye_height = MOUNTED_EYE
	_ground_y = 0.0
	_ride_handoff_horse()
	_place_at_distance(0.0)
	if handoff.has("mount_at"):
		# G7: he swung up where that horse stood in Dude's yard, not at a rail: the ride starts there (the yard is the departure area)
		_player_pos = (handoff["mount_at"] as Vector3) - GoldTownChamber.DEPART_HORSE
		_player_pos.y = 0.0
		_in_departure_area = true
	var rail_yaw: float = mount_yaw()
	_travel_yaw = rail_yaw
	_previous_travel_yaw = rail_yaw
	_speed = 0.0
	_apply_handoff_gaze(_travel_yaw, -0.075, PI)
	_clamp_look()
	_player_yaw = _travel_yaw
	if _hud != null:
		_hud.objective = "Ride to Logan's Lake — or turn back to town. W/S ride, A/D steer; mouse looks freely." if TouchUi.keys_shown() else "Ride to Logan's Lake — or turn back to town."
		_hud.show_health = true
	if _vm != null:
		_vm.set_world_shadows(false)
		_vm.set_own_light(WoodsQuadChamber.VM_KEY_ENERGY, _sun)
		_vm.match_scene(_env_node.environment)
	var from_lake_end: bool = bool(handoff.get("lake_end", false))
	river_done = bool(handoff.get("after_day88", false)) or from_lake_end or armory.river_won
	auction_fork_open = river_done
	_lake_in_world = from_lake_end
	if not from_lake_end:
		if Ep2WorldFacts.allows("trail_lb_start", Ep2WorldFacts.now(armory, _mounted, _sun)):
			_say_trail_line("trail_lb_start")
		# The next room starts building now, not when the horse reaches the shore.
		prebuild_requested.emit("auction_road" if river_done else "logans_lake")
		if river_done:
			_first_ambush_said = true
			say_errand()
	if from_lake_end:
		set_return_mounted(bool(handoff.get("lake_riding", false)))
		if handoff.has("ridge_from"): place_from_lake(handoff.ridge_from)
		else: _place_at_distance(_route_total - 2.0)
		# J13: he is riding AWAY from the lake - the ride-in's "Bandits!" line and objective (route_s >= 94) belong to the ride in, not to
		# the first frame at the shore; the lake's own objective carries on unchanged across the line.
		_first_ambush_said = true
		say_errand(Ep2LakeRoad.AUCTION_OBJECTIVE)
		_look_yaw = wrapf(float(handoff.get("yaw", _travel_yaw)) + lake_transform().basis.get_euler().y, -PI, PI)

func has_player_control() -> bool:
	return _running and not _resolved and not _show_blocks_control and not _failing and not _unhorse_active and not armory_open() and _taking_horse < 0

## Back at Dude's on foot with a shot horse: he patches it up and it is under him again.
func _dude_treats_horse() -> void:
	if armory.horse_is_sound() or _departure_yard == null:
		return
	if _player_pos.distance_to(_departure_yard.dude_position()) > GoldTownChamber.DUDE_TREATS_WITHIN:
		return
	armory.treat_horse()
	set_return_mounted(true)
	if _hud != null:
		_hud.toast("DUDE PATCHES UP THE HORSE", 2.6)

func _move_player(delta: float) -> void:
	_side_speed = 0.0
	if _in_departure_area and not _ending and not _failing and not _unhorse_active:
		_dude_treats_horse()
		_move_departure_area(delta)
		return
	if _ending or _failing or _unhorse_active or _taking_horse >= 0:
		_moving = false
		return
	if _on_branch:
		_move_branch(delta)
		return
	var facing: float = cos(_look_yaw - _travel_yaw)
	if facing < -REVERSE_LOOK:
		_ride_dir = -1.0
	elif facing > REVERSE_LOOK:
		_ride_dir = 1.0
	var direction: float = _ride_dir
	var bounds: Array = _lane_bounds()
	var side_rate: float = LANE_RATE_MOUNTED if _mounted else LANE_RATE
	var onto_branch: bool = _wants_branch(direction)
	# Use the latched direction for lateral input as well. A glance just past
	# 90 degrees must not reverse left and right halfway through a turn.
	var steer: float = _fork_side() if onto_branch else _move_input.x * direction
	var old_lane: float = _lane
	var lane_wish: float = clampf(_lane + steer * side_rate * delta, float(bounds[0]), float(bounds[1]))
	if _lane < float(bounds[0]) or _lane > float(bounds[1]):
		lane_wish = move_toward(_lane, lane_wish, LANE_SETTLE * delta)
	var wanted: float = _move_input.y * direction * (_ride_top_speed() if _mounted else FOOT_SPEED)
	if onto_branch:                                  # he draws level with the branch, then takes it
		var top: float = _ride_top_speed() if _mounted else FOOT_SPEED
		wanted = clampf((Ep2LakeRoad.FORK_S - _route_s) * 1.4, -top, top)
	if _bolt_t > 0.0 and _mounted:                 # shot under him, it runs whatever he does with the reins
		_bolt_t -= delta
		wanted = _ride_top_speed() * (signf(_speed) if absf(_speed) > 0.1 else 1.0)
	var checking: bool = absf(wanted) < absf(_speed) or signf(wanted) != signf(_speed)
	_speed = move_toward(_speed, wanted, ((RIDE_BRAKE if checking else RIDE_ACCEL) if _mounted else 6.0) * delta)
	var station: float = clampf(_route_s + _speed * delta, 0.0, _route_total)
	if _ride_position_blocked(station, lane_wish):
		# Slide past the visible obstruction when one input axis is still free.
		if not _ride_position_blocked(station, old_lane):
			lane_wish = old_lane
		elif not _ride_position_blocked(_route_s, lane_wish):
			station = _route_s
		else:
			station = _route_s
			lane_wish = old_lane
	if station == _route_s and absf(_move_input.y) > 0.05 and not onto_branch:
		_speed = 0.0
	_lane = lane_wish
	_side_speed = (_lane - old_lane) / maxf(delta, 0.001)
	_moving = absf(_speed) > 0.05 or absf(_side_speed) > 0.05
	if _moving:
		_walk_phase += delta * Vector2(_speed, _side_speed).length() * 1.4
	_route_s = station
	_sync_route_pose(delta)
	if _route_s < 60.0:
		_in_departure_area = true
	elif is_instance_valid(early) and not auction_fork_open and _at_fork() and _lane * _fork_side() > FORK_TAKE:
		_turn_off_to_auction()

## He steers off the trail onto the auction road before it is open: the ride goes on down it, in this room, as far as the bar.
func _turn_off_to_auction() -> void:
	_on_branch = true
	_speed = absf(_speed)
	_branch_half = maxf(Ep2AuctionEarly.LANE_HALF, absf(Ep2AuctionEarly.on_road(_player_pos).y))
	_route_s = Ep2LakeRoad.FORK_S
	_lane = 0.0
	if _hud != null:
		_objective_before = _hud.objective
		_hud.objective = "The road to the auction grounds."

func _move_branch(delta: float) -> void:
	var barred: bool = is_instance_valid(early)
	if barred and early.turns_him():
		var lead: Array = early.lead_back(delta, _travel_yaw)
		_look_yaw = lerp_angle(_look_yaw, float(lead[0]), clampf(2.5 * delta, 0.0, 1.0))
		_travel_yaw = float(lead[0])
		_speed = move_toward(_speed, float(lead[1]), RIDE_ACCEL * delta)
	else:
		var wish: Vector3 = Vector3(sin(_look_yaw), 0, cos(_look_yaw)) * _move_input.y + Vector3(-cos(_look_yaw), 0, sin(_look_yaw)) * _move_input.x
		if barred and early.holds_him():
			wish = Vector3.ZERO
		var top: float = (_ride_top_speed() if _mounted else FOOT_SPEED) * minf(1.0, wish.length())
		_speed = move_toward(absf(_speed), top, (RIDE_BRAKE if top < _speed else RIDE_ACCEL) * delta)
		if wish.length() > 0.05:
			_travel_yaw = wrapf(rotate_toward(_travel_yaw, atan2(wish.x, wish.z), HORSE_TURN_RATE * delta), -PI, PI)
			_speed *= 0.4 + 0.6 * maxf(0.0, cos(angle_difference(_travel_yaw, atan2(wish.x, wish.z))))
	_previous_travel_yaw = _travel_yaw
	var at: Vector2 = Ep2AuctionEarly.on_road(_player_pos + Vector3(sin(_travel_yaw), 0, cos(_travel_yaw)) * _speed * delta)
	_branch_half = move_toward(_branch_half, Ep2AuctionEarly.LANE_HALF, 2.0 * delta)
	var held := Vector2(clampf(at.x, -6.0, Ep2AuctionEarly.STOP_S), clampf(at.y, -_branch_half, _branch_half))
	if at.x > held.x and not (barred and early.turns_him()):
		_speed = 0.0
		if auction_fork_open and not _bar_told and _hud != null:
			_bar_told = true
			_hud.toast("HOLD UP AT THE CLAIM CART", 2.6)
	_player_pos = Ep2AuctionEarly.to_trail(held)
	_player_yaw = _travel_yaw
	_moving = _speed > 0.05
	_walk_phase += delta * _speed * 1.4
	if absf(_route_s_lat(_player_pos).y) < BRANCH_OFF and absf(_route_s_lat(_player_pos).x - Ep2LakeRoad.FORK_S) < 25.0:
		_place_on_route(_player_pos, Ep2LakeRoad.FORK_S - 25.0, Ep2LakeRoad.FORK_S + 25.0)
		_speed *= signf(cos(_look_yaw - _travel_yaw))
		if _hud != null and _objective_before != "":
			_hud.objective = _objective_before

## How far down the auction road he is, or -1 on the trail.
func branch_s() -> float:
	return Ep2AuctionEarly.on_road(_player_pos).x if _on_branch else -1.0

## The horse's top speed: Shift gallops it.
func _ride_top_speed() -> float:
	return MAX_RIDE_SPEED * (HORSE_SPRINT if _run_input else 1.0)


func _move_departure_area(delta: float) -> void:
	# The ranch and town remain freely traversable in the saddle. Looking behind never
	# turns the horse unless the player actually asks it to move that way.
	var forward := Vector3(sin(_look_yaw),0,cos(_look_yaw))
	var right := Vector3(-cos(_look_yaw),0,sin(_look_yaw))
	var wish: Vector3 = forward * _move_input.y + right * _move_input.x
	var at_bound: bool = false
	var target_speed: float = (_ride_top_speed() if _mounted else FOOT_SPEED) * minf(1.0,wish.length())
	_speed = move_toward(absf(_speed),target_speed,6.0*delta)
	_moving = wish.length() > 0.05 and _speed > 0.05
	if _moving:
		var direction: Vector3 = wish.normalized()
		_travel_yaw = wrapf(_travel_yaw + clampf(angle_difference(_travel_yaw, atan2(direction.x,direction.z)), -HORSE_TURN_RATE * delta, HORSE_TURN_RATE * delta), -PI, PI)
		_previous_travel_yaw = _travel_yaw
		var heading := Vector3(sin(_travel_yaw),0,cos(_travel_yaw))
		var along: float = clampf(heading.dot(direction),0.0,1.0)
		var candidate: Vector3 = _player_pos + heading * _speed * (0.15 + 0.85 * along * along) * delta
		var town_pos: Vector3 = candidate + GoldTownChamber.DEPART_HORSE
		var corrected: Vector2 = Ep2GoldTown.collide(Vector2(town_pos.x,town_pos.z),0.65,_town_walls,_town_props)
		var free := Vector3(corrected.x-GoldTownChamber.DEPART_HORSE.x,0,corrected.y-GoldTownChamber.DEPART_HORSE.z)
		_player_pos = Vector3(clampf(free.x,-60.0,85.0),0,clampf(free.z,-80.0,265.0))
		at_bound = not free.is_equal_approx(_player_pos)
		_walk_phase += delta * _speed * 1.4
	var best: float = INF
	var nearest: int = 0
	for i in _route_pts.size():
		var d: float = _player_pos.distance_squared_to(_route_pts[i])
		if d < best:
			best = d
			nearest = i
	_route_s = _route_arc[nearest]
	if _route_s > 65.0 and (best < DEPART_CAPTURE_R * DEPART_CAPTURE_R or (at_bound and best < DEPART_EDGE_CAPTURE_R * DEPART_EDGE_CAPTURE_R)):
		_in_departure_area = false
		var sample: Array = _route_sample(_route_s)
		_travel_yaw = float(sample[1])
		_previous_travel_yaw = _travel_yaw
		# keep the true offset (eased onto the lane in _move_player), so the hand-off is never a sideways jump
		_lane = clampf((_player_pos-(sample[0] as Vector3)).dot(Vector3(-cos(_travel_yaw),0,sin(_travel_yaw))),-DEPART_EDGE_CAPTURE_R,DEPART_EDGE_CAPTURE_R)

## The heading (trail yaw: forward = (sin, 0, cos)) of the horse at Dude's rail when he mounts - its nose, not the road's direction.
const HORSE_TURN_RATE := 2.6
func mount_yaw() -> float:
	# Activation sets the heading just before adopt_departure supplies the live yard.
	var index := clampi(int(handoff.get("horse_index", Ep2StableYard.RAIL)), 0, Ep2StableYard.HORSES.size() - 1)
	var rail_local: float = float(Ep2StableYard.HORSES[index][1])
	if _departure_yard != null and is_instance_valid(_departure_yard.rail_horse()):
		rail_local = _departure_yard.rail_horse().rotation.y
	# the supplied horse's nose is its +X (Ep2StableYard.HORSE_FORWARD_YAW); the yard sits in the town unrotated, the trail is the
	# town shifted by DEPART_HORSE (a translation), so the yard's yaw is the trail's
	return wrapf(rail_local + Ep2StableYard.HORSE_FORWARD_YAW, -PI, PI)

func _sync_route_pose(delta: float) -> void:
	var sample: Array = _route_sample(_route_s)
	var wanted_yaw: float = float(sample[1])
	if delta > 0.0:
		_travel_yaw = lerp_angle(_travel_yaw, wanted_yaw, clampf(7.0 * delta, 0.0, 1.0))
	else:
		_travel_yaw = wanted_yaw
		_previous_travel_yaw = wanted_yaw
	_look_yaw += angle_difference(_previous_travel_yaw, _travel_yaw)
	_previous_travel_yaw = _travel_yaw
	_clamp_look()
	var right := Vector3(-cos(_travel_yaw), 0.0, sin(_travel_yaw))
	var centre: Vector3 = sample[0]
	_player_pos = centre + right * _lane

	_player_pos.y = 0.0
	_ground_y = 0.0
	_vel_y = 0.0
	_player_yaw = _travel_yaw

func _place_at_distance(distance: float) -> void:
	_on_branch = false
	_in_departure_area = distance < 60.0
	_route_s = clampf(distance, 0.0, _route_total)
	_sync_route_pose(0.0)

func place_from_lake(lake_pos: Vector3) -> void:
	_place_on_route(lake_transform() * lake_pos, _route_total - 40.0, _route_total)

## Lays a trail-frame point onto the route between s0 and s1: the nearest distance along it and his lane (unclamped to the lane, which
## _move_player eases him onto), so a hand-over puts him exactly where he stands (J13).
func _place_on_route(at: Vector3, s0: float, s1: float) -> void:
	var best_s: float = clampf(s1, 0.0, _route_total)
	var best_d: float = INF
	var probe_s: float = clampf(s0, 0.0, _route_total)
	while probe_s <= minf(s1, _route_total):
		var c: Vector3 = _route_sample(probe_s)[0]
		var d: float = Vector2(c.x - at.x, c.z - at.z).length()
		if d < best_d:
			best_d = d
			best_s = probe_s
		probe_s += 0.05
	_place_at_distance(best_s)
	var right := Vector3(-cos(_travel_yaw), 0.0, sin(_travel_yaw))
	# not clamped to the lane: he may leave the lake a few metres off the path's centre, and _move_player eases him onto it (LANE_SETTLE)
	_lane = clampf((at - (_route_sample(best_s)[0] as Vector3)).dot(right), -8.0, 8.0)
	_sync_route_pose(0.0)

func _update_vertical(_delta: float) -> void:
	# The route is a surveyed trail; riding and the post-stumble walk never fall through its ribbon.
	_ground_y = 0.0
	_player_pos.y = 0.0
	_vel_y = 0.0

func _can_jump() -> bool:
	return false

func _on_foot() -> bool:
	return not _mounted and not _unhorse_active

func look(relative: Vector2) -> void:
	super.look(relative)
	_clamp_look()

func _clamp_look() -> void:
	_look_yaw = wrapf(_look_yaw, -PI, PI)

func _fps_camera(_delta: float) -> void:
	var ads: float = _vm.gun.ads if _vm != null else 0.0
	var bob: float = 0.0
	if _mounted and not _unhorse_active:
		bob = sin(_anim_t * (7.0 + _speed * 0.65)) * 0.026 * clampf(absf(_speed) / CRUISE_SPEED, 0.0, 1.4)
	elif _moving:
		bob = sin(_walk_phase) * 0.035 * lerpf(1.0, 0.25, ads)
	_camera.position = Vector3(_player_pos.x, _player_pos.y + eye_height + bob, _player_pos.z)
	var kick: float = _vm.cam_kick if _vm != null else 0.0
	var pitch: float = clampf(_look_pitch + kick + hit_reaction.pitch, -1.4, 1.4)
	var cp: float = cos(pitch)
	var yaw: float = _look_yaw + hit_reaction.yaw
	var direction := Vector3(sin(yaw) * cp, sin(pitch), cos(yaw) * cp)
	_camera.look_at(_camera.position + direction, Vector3.UP)
	var roll: float = _unhorse_roll + hit_reaction.roll
	if _mounted and not _unhorse_active:
		roll += sin(_anim_t * 4.2) * 0.004
	if absf(roll) > 0.0001:
		_camera.rotate_object_local(Vector3(0.0, 0.0, 1.0), roll)
	var ads_k: float = ads * ads * (3.0 - 2.0 * ads)
	_camera.fov = Ep2ArmoryState.aimed_fov(armory, ads_k, FPS_FOV, FPS_ADS_FOV)

# --- per-frame story -------------------------------------------------------------------------------------------------

const LAKE_SONG_REARM := 15.0

## The rider comes back onto the trail with the right song already playing: it is not started again here.
func hold_music() -> void:
	_trail_music = true
	_lake_music = true

func _tick(delta: float) -> void:
	_tick_fork()
	if is_instance_valid(early):
		if auction_fork_open:
			early.open_road()
		early.step(delta, -1.0 if auction_fork_open else branch_s(), _player_pos, _hud)   # nobody is sent back once the auction is open
	_blend_lake_light()
	_clear_lake_water()
	if _route_s < _route_total - LAKE_REVEAL_DISTANCE - LAKE_SONG_REARM:
		_lake_music = false                          # riding in from out here, the lake's song starts again at the lake
	if _route_s >= _route_total-LAKE_REVEAL_DISTANCE:
		if not _lake_music:
			_lake_music = true
			Ep2DrawMusic.begin_lake(self)
	elif not _trail_music:
		_trail_music = true
		Ep2DrawMusic.begin_trail(self)
	_invuln = maxf(0.0, _invuln - delta)
	_tick_flashes(delta)
	var town_player: Vector3 = _player_pos + GoldTownChamber.DEPART_HORSE
	if _departure_yard != null:
		_departure_yard.step(delta, town_player)
	if _return_crowd != null and _in_departure_area:
		_return_crowd.step(delta, town_player)
	if _failing:
		_tick_fail(delta)
		return
	if _carrion != null:
		_carrion.step(delta, _player_pos)
	_tick_drops()
	_tick_spare_horse_prompt()
	_tick_take_horse(delta)
	if _hooves == null:
		_hooves = Ep2HoofSound.new()
		add_child(_hooves)
	_hooves.step(delta, absf(_speed) if (_mounted and not _unhorse_active and not _horse_left) else 0.0)
	if _vultures != null:
		_vultures.listener = _player_pos
	_trail_time += delta
	if _unhorse_active:
		_tick_unhorse(delta)
	else:
		if not _first_ambush_said and _route_s >= 94.0:
			_first_ambush_said = true
			_say_trail_line("trail_lb_ambush")
			if _hud != null:
				_hud.objective = "Bandits! Watch for the rise, the Draw pose and the gun glint. Shoot or outrun them."
		if not _ending:
			_tick_bandits(delta)
		if not _ending and (_route_s >= _route_total - 0.001 or (_route_s >= _route_total - SHORE_RUN and _speed > 0.05)):
			_begin_shore()
	if _ending:
		_tick_shore(delta)
	_tick_stampede(delta)                         # a herd under way never waits for the room's beats: unhorsed or at the shore, it runs on
	_update_horse(delta)

func _tick_stampede(delta: float) -> void:
	if _stampede == null:
		var herd_from: float = STAMPEDE_S
		var herd_to: float = RIDER_START_S - 20.0
		if GameManager.ep2_stampede_done or not _mounted or _ending or _unhorse_active:
			return
		if _route_s < herd_from or _route_s > herd_to:
			if _route_s > herd_from - HERD_READY_M and _route_s < herd_to + HERD_READY_M: _ready_herd()
			return
		_begin_stampede()
	_stampede.step(delta, _player_pos)
	_tick_fir_wrecks(delta)
	if _camera != null:
		var shake: float = _stampede.ground_shake()
		_camera.v_offset = sin(_trail_time * 41.0) * 0.016 * shake * shake     # the ground itself, felt through the saddle

## The herd is made hidden, one animal a frame, over the last stretch before it comes, from either end of the trail.
const HERD_READY_M := 40.0
var _herd_ready: Ep2Stampede = null
func _ready_herd() -> void:
	if _herd_ready == null:
		_herd_ready = Ep2Stampede.new()
		_herd_ready.name = "Stampede"
		_visuals.add_child(_herd_ready)
	_herd_ready.ready_one()


func _begin_stampede() -> void:
	if _herd_ready == null:
		_ready_herd()
	_stampede = _herd_ready
	_herd_ready = null
	var arrive: float = Ep2Stampede.TELEGRAPH + Ep2Stampede.START_DIST / Ep2Stampede.SPEED
	var ahead: float = clampf(_route_s + maxf(_speed, 2.5) * arrive, _route_s + 8.0, _route_total - 30.0)
	var sample: Array = _route_sample(ahead)
	var target: Vector3 = sample[0]
	var dir: Vector3 = Vector3(sin(float(sample[1])), 0.0, cos(float(sample[1])))
	_stampede.trees = _herd_trees()
	_stampede.tree_struck.connect(_on_tree_struck)
	_stampede.begin(target, dir, -1.0)          # out of the open desert (the pine line stands on the other side)
	_stampede.trampled.connect(_on_trampled)
	_stampede.bison_down.connect(func(at: Vector3) -> void:
		if _carrion != null:
			_carrion.add_body(at, 1.7))
	_stampede.finished.connect(func(_killed: int) -> void:
		GameManager.ep2_stampede_done = true
		AudioManager.duck_for_speech(0.6, STAMPEDE_MUSIC_DB))      # the herd is gone: bring the music back now, not on the clock
	AudioManager.duck_for_speech(Ep2Stampede.expected_seconds() + 2.0, STAMPEDE_MUSIC_DB)

func _on_trampled() -> void:
	if _invuln > 0.0 or _failing or _resolved:
		return
	_look_pitch = clampf(_look_pitch + 0.22, -1.2, 1.2)        # the jolt of the herd going through
	if _hud != null:
		_hud.toast("TRAMPLED!" if TouchUi.keys_shown() else "", 1.4)
	var horse_first: bool = _mounted and _horse_hp > 1
	_hurt_player(Vector3.INF, "blunt")
	if horse_first:
		_invuln = 0.0
		_hurt_horse(_player_pos - _stampede.heading * 6.0 + Vector3.UP if _stampede != null else Vector3.INF)

func _tick_unhorse(delta: float) -> void:
	_unhorse_t += delta
	var t: float = _unhorse_t
	if t < 0.55:
		var k: float = clampf(t / 0.55, 0.0, 1.0)
		eye_height = lerpf(MOUNTED_EYE, 0.88, k * k * (3.0 - 2.0 * k))
		_unhorse_roll = 0.58 * k
	else:
		var k2: float = clampf((t - 0.55) / (UNHORSE_SECONDS - 0.55), 0.0, 1.0)
		eye_height = lerpf(0.88, FPS_EYE_HEIGHT, k2)
		_unhorse_roll = 0.58 * (1.0 - k2)
	if _horse != null:
		var stumble: float = clampf(t / 0.8, 0.0, 1.0)
		_horse.rotation.x = -0.13 * sin(stumble * PI)
		_horse.rotation.z = LogansLakeChamber.DEAD_ROLL * stumble           # down flat, the same as a horse shot at the lake
		_horse.position.y = LogansLakeChamber.DEAD_LYING_Y * stumble
	if t >= UNHORSE_SECONDS:
		_unhorse_active = false
		_unhorse_roll = 0.0
		eye_height = FPS_EYE_HEIGHT
		_speed = 0.0
		_horse_left = true
		if _horse != null:
			var right := Vector3(-cos(_travel_yaw), 0.0, sin(_travel_yaw))
			_horse.position += right * 1.25
			_horse.rotation.x = 0.0
		if _hud != null:
			_hud.objective = "On foot to Logan's Lake. Hold W to follow the trail." if TouchUi.keys_shown() else "On foot to Logan's Lake. Follow the trail."

var _shore_from: float = 0.0
var _shore_v0: float = 0.0
var _shore_v1: float = 0.0
var _shore_time: float = 0.0
var _shore_lane: float = 0.0
var _shore_side: Vector3 = Vector3.ZERO
var _shore_dismount: float = 0.0

## Speed eases (constantly) to the lake room's walking pace by the water, the lane onto the road's end; a rider slides off on the move.
func _begin_shore() -> void:
	_ending = true
	_end_t = 0.0
	Ep2DrawMusic.begin_lake(self)
	_shore_from = _route_s
	_shore_v0 = maxf(_speed, 0.6)
	_shore_v1 = float(_lake_reference.walk_speed) if is_instance_valid(_lake_reference) else 3.4   # the lake room's own walking pace
	_shore_time = 2.0 * maxf(_route_total - _route_s, 0.001) / (_shore_v0 + _shore_v1)
	_shore_lane = _lane
	# a first arrival slides off on the move (the lake room starts him on foot); a ride back in from the trail stays in the saddle
	_shore_side = lake_transform().basis.x * DISMOUNT_SIDE if _mounted and not _world_revisit else Vector3.ZERO
	_shore_dismount = 0.0
	_advance_to(Beat.SHORE)
	_say_trail_line(arrival_line_id())
	# J13: the arrival text is for the FIRST ride in. Riding back into a lake already in the world (Logan out fishing after day-88), the
	# lake's own objective carries on across the line instead of "Logan waits at the shore".
	if _hud != null and not _lake_still_parked():
		_hud.objective = ("Logan's Lake. You made it on foot; Logan waits at the shore." if not _mounted else
			("Logan's Lake. The horse drinks; Logan waits at the shore." if armory.horse_is_sound() else "Logan's Lake. The horse is shot and will not drink; Logan waits at the shore."))

## K8: the arrival line that fits what he arrives on (on foot, a shot horse, a sound horse).
func arrival_line_id() -> String:
	if not _mounted or _horse_left or _horse_hp <= 0:
		return "trail_lb_lake_foot"
	return "trail_lb_lake" if armory.horse_is_sound() else "trail_lb_lake_hurt"

func _tick_shore(delta: float) -> void:
	_end_t += delta
	var t: float = minf(_end_t, _shore_time)
	var k: float = t / _shore_time
	var accel: float = (_shore_v1 - _shore_v0) / _shore_time
	_route_s = minf(_route_total, _shore_from + _shore_v0 * t + 0.5 * accel * t * t)
	_speed = _shore_v0 + accel * t
	_moving = true
	_walk_phase += delta * _speed * 1.4
	_lane = _shore_lane * (1.0 - k * k * (3.0 - 2.0 * k))
	_sync_route_pose(delta)
	_shore_dismount = smoothstep(0.15, 1.0, k) if _shore_side != Vector3.ZERO else 0.0
	_player_pos += _shore_side * _shore_dismount
	eye_height = lerpf(MOUNTED_EYE, FPS_EYE_HEIGHT, _shore_dismount) if _mounted else FPS_EYE_HEIGHT
	if _end_t < _shore_time or not _handoff_ok():
		return
	if _lake_in_world and _lake_still_parked():
		return                         # H8: the lake is still there - Ep2WorldRoutes.tick carries him back into it this frame
	_advance_to(Beat.DONE)
	_resolve({"next_chamber": "logans_lake", "arrived_mounted": _mounted and _horse_hp > 0,
		"trail_seconds": _trail_time, "bandits_down": _bandits_down, "companion": ""})

func _wants_handoff() -> bool:
	return _ending or held_at_the_bar()

## The auction is open and he has ridden as far as this room can take him: the road's build gets the whole frame.
func held_at_the_bar() -> bool:
	return _on_branch and auction_fork_open and branch_s() > Ep2AuctionEarly.STOP_S - 3.0

## He is on the open auction road while its own room is still building: he rides on, and the build does not rest.
func riding_to_auction() -> bool:
	return _on_branch and auction_fork_open

## The lake this trail was walked out of, still parked in the world (Ep2WorldRoutes keeps visited rooms; Ep2SessionRoot is our parent).
func _lake_still_parked() -> bool:
	var root: Node = get_parent()
	var routes: Variant = root.get("world_routes") if root != null else null
	return routes is Ep2WorldRoutes and (routes as Ep2WorldRoutes).rooms.has("logans_lake")

## How clear the lake's water reads from where he is: 0 dusty, 1 clear. By his distance to Logan only, so it can never step.
func water_clarity() -> float:
	var logan: Vector3 = lake_transform() * LogansLakeChamber.LOGAN_MARK
	return 1.0 - smoothstep(CLEAR_NEAR, CLEAR_FAR, Vector2(logan.x - _player_pos.x, logan.z - _player_pos.z).length())

## The previewed lake shares the lake room's own water material: one value, drawn the same on the horizon and at the shore.
func _clear_lake_water() -> void:
	if not is_instance_valid(_lake_reference): return
	var landscape: Variant = _lake_reference.get("_landscape")
	if landscape != null and landscape.water_material != null:
		landscape.water_material.set_shader_parameter("clarity", water_clarity())

# --- player fire, hits and blood --------------------------------------------------------------------------------------

func _on_player_shot() -> void:
	if _camera == null:
		return
	var eye: Vector3 = _camera.global_position
	var direction: Vector3 = -_camera.global_transform.basis.z
	if _carrion != null:
		_carrion.notify_shot(eye, direction)     # the near miss: they lift off whatever the round goes on to hit
	_hit_along(eye, direction)

## A landed pickaxe swing: the same line as a round, but only as far as the pick reaches, and no carrion scare from a shot that was never fired.
func _on_pickaxe_hit() -> void:
	if _camera == null:
		return
	var eye: Vector3 = _camera.global_position
	var basis: Basis = _camera.global_transform.basis
	for off in Ep2Viewmodel.melee_fan():
		var dir: Vector3 = (basis * Basis(Vector3.UP, off.x) * Basis(Vector3.RIGHT, off.y) * Vector3.FORWARD).normalized()
		if _melee_target_on(eye, dir):
			_hit_along(eye, dir)
			return
	_hit_along(eye, -basis.z)

## True when a living bandit or an animal stands on this line within the pick's reach.
func _melee_target_on(eye: Vector3, dir: Vector3) -> bool:
	var reach: float = shot_reach(181.0)
	for b in _bandits:
		if (b["root"] as Node3D).visible and str(b["state"]) != "dead":
			var t: float = _bandit_ray_hit(b, eye, dir)
			if t >= 0.0 and t <= reach:
				return true
	var creature: Dictionary = _creature_on_ray(eye, dir, false)
	return not creature.is_empty() and float(creature["t"]) <= reach

## Whatever stands first on the line within reach takes it (a round's 181 m, or the pick's length during a swing).
func _hit_along(eye: Vector3, direction: Vector3) -> void:
	var best: int = -1
	var best_t: float = shot_reach(181.0)
	var solid_t: float = shot_line.first_solid(eye, direction, best_t)
	if solid_t < INF:
		best_t = solid_t
	var bark: Dictionary = _fir_on_line(eye, direction, best_t)
	if not bark.is_empty():
		best_t = float(bark["t"])
	for i in _bandits.size():
		var b: Dictionary = _bandits[i]
		if not (b["root"] as Node3D).visible:
			continue
		var t: float = _bandit_ray_hit(b, eye, direction)
		if t >= 0.0 and t < best_t:
			best_t = t
			best = i
	# One round, one target: whatever stands first on the line takes it, man or animal.
	var creature: Dictionary = _creature_on_ray(eye, direction, not _melee)      # a swing from the saddle never lands on his own horse
	# a round aimed at the rider sits in the saddle with him: his horse's barrel only takes what passes below him
	if not creature.is_empty() and str(creature["kind"]) == "bandit_horse" and best >= 0 and (_bandits[best] as Dictionary).get("horse", null) == creature["node"]:
		creature = {}
	if not creature.is_empty() and float(creature["t"]) < best_t and float(creature["t"]) <= shot_reach(INF):
		_hit_creature(creature, eye, direction)
		return
	var man: Array = early.man_on_line(eye, direction, best_t) if is_instance_valid(early) and best < 0 else []
	if not man.is_empty():
		early.shoot(man[1])
		_blood(eye + direction * float(man[0]), direction, man[1])
		if _hud != null:
			_hud.hit_marker(true)
		return
	if best < 0:
		if not bark.is_empty():
			_chip_timber(bark, direction)
			return
		if solid_t < INF:
			IMPACTS.hit(attempt_fx_root(), eye + direction * solid_t, -direction, "stone", 1.7 if _melee else 1.0)   # the rock takes it
			return
		_impact_ground(eye, direction, shot_reach(181.0), "dirt")     # nobody on the line: the trail takes the round
		return
	if best >= 0:
		var hit_folk: Ep2TownFolk = (_bandits[best] as Dictionary)["folk"]
		if _melee:
			var bb: Dictionary = _bandits[best]
			bb["pick_hits"] = int(bb.get("pick_hits", 0)) + 1
			if int(bb["pick_hits"]) < Ep2ArmoryState.PICK_HITS_PERSON:
				_cancel_telegraph(bb)
				if _hud != null:
					_hud.hit_marker(false)
				_blood(eye + direction * best_t, direction, hit_folk)
				return
		_drop_bandit(best, true)
		if _hud != null:
			_hud.hit_marker(true)
		_blood(eye + direction * best_t, direction, hit_folk)

## The approach fir whose trunk stands first on the line ({} for none).
func _fir_on_line(eye: Vector3, dir: Vector3, reach: float) -> Dictionary:
	if _firs.is_empty() or not (_firs[0] as Node3D).is_inside_tree():
		return {}
	return TRUNKS.on_line((_firs[0] as MultiMeshInstance3D).multimesh.mesh, _fir_places, (_firs[0] as Node3D).global_transform, eye, dir, reach)

func aim_on_target(eye: Vector3, dir: Vector3) -> bool:
	# His own horse is under every downward look from the saddle: it can be shot, but it is never what the sight is calling out.
	if not _creature_on_ray(eye, dir, false).is_empty():
		return true
	var solid_t: float = shot_line.first_solid(eye, dir)
	for b in _bandits:
		if (b["root"] as Node3D).visible and str(b["state"]) != "dead":
			var t: float = _bandit_ray_hit(b, eye, dir)
			if t >= 0.0 and t < solid_t:
				return true
	return false

## The nearest animal on the ray: {"kind", "t", "node"}, or empty. Nothing is hurt here.
func _creature_on_ray(eye: Vector3, dir: Vector3, own_mount: bool) -> Dictionary:
	var best: Dictionary = {}
	# filled in place: a GDScript lambda captures its locals by value, so assigning `best` in here would be lost
	var offer := func(kind: String, t: float, node: Node3D) -> void:
		if t >= 0.0 and (best.is_empty() or t < float(best["t"])):
			best["kind"] = kind
			best["t"] = t
			best["node"] = node
	if _vultures != null:
		offer.call("vulture", _vultures.ray_distance(eye, dir), null)
	if _carrion != null:
		offer.call("carrion", _carrion.ray_distance(eye, dir), null)
	if _stampede != null:
		offer.call("bison", _stampede.ray_distance(eye, dir), null)
	if own_mount and _mounted and not _unhorse_active and _horse != null and _horse.visible:
		# the trail horse's root faces +Z, like every trail actor
		offer.call("mount", _horse_ray(_horse, _horse.global_transform.basis.z, eye, dir), _horse)
	for b in _bandits:
		var bandit_horse: Node3D = b.get("horse", null)
		if bandit_horse != null and (b["root"] as Node3D).visible:
			var bh := Ep2CreatureHealth.of(bandit_horse)
			if bh != null and bh.is_alive():
				offer.call("bandit_horse", _horse_ray(bandit_horse, bandit_horse.global_transform.basis.z, eye, dir), bandit_horse)
	if _in_departure_area and is_inside_tree():
		for node in get_tree().get_nodes_in_group(Ep2CreatureHealth.HORSE_GROUP):
			var horse: Node3D = node as Node3D
			if _visuals.is_ancestor_of(horse) and horse.is_visible_in_tree():
				var health := Ep2CreatureHealth.of(horse)
				if health != null and health.is_alive():
					offer.call("town_horse", _horse_ray(horse, horse.global_transform.basis.x, eye, dir), horse)
	return best

## The round lands on the animal `_creature_on_ray` found.
func _hit_creature(hit: Dictionary, eye: Vector3, dir: Vector3) -> void:
	var killed: bool = false
	var buffalo_gun: bool = armory.equipped == Ep2ArmoryState.BUFF
	match str(hit["kind"]):
		"vulture":
			var before: int = _vultures.alive_count()
			_vultures.shoot(eye, dir, 2 if buffalo_gun else 1)
			killed = _vultures.alive_count() < before
		"carrion":
			var before: int = _carrion.alive_count()
			_carrion.shoot(eye, dir, 2 if buffalo_gun else 1)
			killed = _carrion.alive_count() < before
		"bison":
			var before: int = _stampede.killed
			var beast: Node3D = _stampede.body_on_ray(eye, dir)
			_stampede.shoot(eye, dir, buffalo_gun)
			if beast != null:
				_blood(eye + dir * float(hit["t"]), dir, beast, 1.7)
			killed = _stampede.killed > before
			if killed:
				_pay_combat_kill(true, eye + dir * float(hit["t"]), BISON_BTC, false)
		"mount":
			_wound_mount(eye + dir * float(hit["t"]), dir)
			killed = _horse_hp <= 0
		"bandit_horse":
			var bandit_horse: Node3D = hit["node"]
			var at: Vector3 = eye + dir * float(hit["t"])
			killed = Ep2CreatureHealth.of(bandit_horse).take_hit(2 if buffalo_gun else 1, at)
			_blood(at, dir, bandit_horse, 1.5)
			if killed:
				_bandit_horse_down(bandit_horse, true)
			else:
				_bandit_horse_hurt(bandit_horse, at)
		"town_horse":
			var horse: Node3D = hit["node"]
			var point: Vector3 = eye + dir * float(hit["t"])
			killed = Ep2CreatureHealth.of(horse).take_hit(1, point)
			_blood(point, dir, horse, 1.5)
			if not killed:
				Ep2TownLaw.run_from_shot(horse, point, dir, Ep2CreatureHealth.of(horse).hp, _town_walls, _town_props, _return_crowd)
	if _hud != null:
		_hud.hit_marker(killed)

const PAIN := preload("res://src/episode2/actors/ep2_horse_pain.gd")
const SPOOK_S := 1.9                         # a horse shot under its rider runs off with him this long
const SPOOK_LANE := 5.0                      # to this far off the middle of the trail
const LAME_MPS := 5.6                        # and after that it cannot keep up

## Shot under an outlaw: it screams, bolts off the trail with him hanging on, then falls behind, lame. With nobody up it just runs.
func _bandit_horse_hurt(horse: Node3D, at: Vector3) -> void:
	PAIN.hurt(horse, at, 1)
	_scream(horse)
	for b in _bandits:
		if b.get("horse", null) != horse:
			continue
		b["spooked"] = SPOOK_S
		b["lame"] = true
		if str(b["state"]) == "dead":
			b["pace"] = maxf(float(b["pace"]), 8.0)
			return
		_cancel_telegraph(b)
		b["cool"] = maxf(float(b["cool"]), SPOOK_S + 0.6)

const BOLT_S := 1.1
var _bolt_t: float = 0.0                     # seconds the horse under him still runs from the last shot

func _scream(horse: Node3D) -> void:
	if not is_inside_tree() or not ResourceLoader.exists(Ep2TownLife.TOWN_SFX_ROOT + "horse_whinny.wav"):
		return
	var cry := AudioStreamPlayer3D.new()
	cry.stream = load(Ep2TownLife.TOWN_SFX_ROOT + "horse_whinny.wav")
	cry.bus = "SFX"
	cry.unit_size = 12.0
	cry.max_distance = 90.0
	cry.pitch_scale = 1.12
	horse.add_child(cry)
	cry.position.y = 1.6
	cry.finished.connect(cry.queue_free)
	cry.play()

## The chasing rider's horse is shot down: it goes over on its side where it fell and stays there, and he is thrown with it.
func _bandit_horse_down(horse: Node3D, player_caused: bool = false) -> void:
	for i in _bandits.size():
		var b: Dictionary = _bandits[i]
		if b.get("horse", null) != horse:
			continue
		var anim: AnimationPlayer = b["horse_anim"] as AnimationPlayer
		var pain: Node = PAIN.of(horse)
		if pain != null:
			pain.drop()
		if anim != null:
			anim.stop()
		Ep2CreatureHealth.topple(horse, horse.rotation.x, LogansLakeChamber.DEAD_ROLL, horse.position.y + LogansLakeChamber.DEAD_LYING_Y)
		b["horse_down"] = true
		_drop_bandit(i, player_caused)
		return

func _horse_ray(horse: Node3D, long_axis: Vector3, eye: Vector3, dir: Vector3) -> float:
	var centre: Vector3 = horse.global_position + Vector3(0.0, 1.05, 0.0)
	var axis: Vector3 = long_axis.normalized()
	return WoodsQuadChamber._ray_capsule(eye, dir, centre - axis * 0.92, centre + axis * 0.92, 0.61)

func _bandit_ray_hit(b: Dictionary, eye: Vector3, direction: Vector3) -> float:
	var base: Vector3 = _bandit_world_position(b)
	if bool(b["rider"]):
		base.y += SADDLE_HEIGHT
	var a: Vector3 = base + Vector3(0.0, 0.28, 0.0)
	var top: Vector3 = base + Vector3(0.0, float(b["height"]), 0.0)
	if str(b["state"]) == "dead":
		var folk: Ep2TownFolk = b["folk"]
		var pose: Transform3D = folk.global_transform * Transform3D(folk.model.basis.orthonormalized(),folk.model.position)
		a = pose * Vector3(0,0.25,0)
		top = pose * Vector3(0,float(b["height"])*0.85,0)
	var axis: Vector3 = top - a
	var d: Vector3 = direction.normalized()
	var w0: Vector3 = eye - a
	var aa: float = d.dot(d)
	var bb: float = d.dot(axis)
	var cc: float = axis.dot(axis)
	var dd: float = d.dot(w0)
	var ee: float = axis.dot(w0)
	var denominator: float = aa * cc - bb * bb
	var along_ray: float = 0.0
	var along_body: float = 0.0
	if denominator > 1e-6:
		along_ray = (bb * ee - cc * dd) / denominator
		along_body = clampf((aa * ee - bb * dd) / denominator, 0.0, 1.0)
	along_ray = maxf(along_ray, 0.0)
	var miss: float = (eye + d * along_ray).distance_to(a + axis * along_body)
	# buckshot (the coach gun) spreads: its pattern forgives a wider miss, but only at shotgun range
	var spread: float = _vm.gun.hit_scale if _vm != null and _vm.gun != null and along_ray <= 30.0 else 1.0
	return along_ray if miss <= 0.46 * spread and along_ray <= 180.0 else -1.0

func _drop_bandit(index: int, player_caused: bool = false) -> void:
	var b: Dictionary = _bandits[index]
	if str(b["state"]) == "dead":
		return
	_cancel_telegraph(b)
	b["state"] = "dead"
	var folk: Ep2TownFolk = b["folk"]
	folk.stop()
	if not bool(b.get("seated", false)):
		folk.fall_dead()
	if not bool(b["rider"]):
		# shot crouched, he still falls on the ground, not half under it
		(b["root"] as Node3D).position.y = (b["home"] as Vector3).y
	var body_at: Vector3 = _bandit_world_position(b)
	if _carrion != null:
		_carrion.add_body(Vector3(body_at.x, _player_pos.y, body_at.z))
	(b["glint"] as MeshInstance3D).visible = false
	_drop_gun(index, b, body_at)
	for accent in b["accents"]:
		(accent as Node3D).visible = false
	_bandits_down += 1
	if player_caused:
		_pay_combat_kill(false, body_at + Vector3.UP)
	if bool(b["rider"]):
		var mount: Node3D = b.get("horse", null)
		var shot_down: bool = mount != null and Ep2CreatureHealth.of(mount) != null and not Ep2CreatureHealth.of(mount).is_alive()
		_begin_rider_fall(b, shot_down)

## The gun he held and his rounds land by his hand (a rider's beside his horse).
func _drop_gun(index: int, b: Dictionary, body_at: Vector3) -> void:
	if _drops_root == null:
		_drops_root = Node3D.new()
		_drops_root.name = "TrailDrops"
		_visuals.add_child(_drops_root)
	var ground: float = 0.0 if bool(b["rider"]) else float((b["home"] as Vector3).y)
	var folk: Ep2TownFolk = b["folk"]
	# he falls backwards (fall_dead), away from his rock; a rider slides off beside his horse (_tick_bandits)
	var feet := Vector3(1.1, 0.0, folk.position.z) if bool(b["rider"]) else Vector3(folk.position.x, 0.0, folk.position.z)
	var hand: Vector3 = Basis(Vector3.UP, folk.facing) * HAND_FALLS_TO
	var at: Vector3 = body_at
	if folk.get_parent() is Node3D and folk.is_inside_tree():
		at = (folk.get_parent() as Node3D).global_transform * feet + (folk.get_parent() as Node3D).global_basis * hand
	if _drops_root.is_inside_tree():
		at = _drops_root.to_local(at)
	at.y = ground
	var gun_id: String = str(b.get("gun_id", BANDIT_GUN))
	var held: Node3D = b["gun"]
	if gun_id == Ep2ArmoryState.WIN:
		held = Ep2HammerLoadout.split_rifle(folk)        # his own rifle leaves his hands (the body keeps the empty grip)
	var drop := Ep2WeaponDrop.place(_drops_root, armory, "trail:%d" % index, gun_id, Ep2HammerLoadout.rounds_for(gun_id) if gun_id != BANDIT_GUN else BANDIT_ROUNDS,
		at, folk.facing, held)
	if drop != null:
		var where: Vector2 = _route_s_lat(at)
		drop.set_meta("s", where.x)
		drop.set_meta("lat", where.y)

## (arc length, signed lane offset) of a point beside the trail.
func _route_s_lat(p: Vector3) -> Vector2:
	var best: float = INF
	var s: float = 0.0
	for i in _route_pts.size():
		var d: float = Vector2(p.x - _route_pts[i].x, p.z - _route_pts[i].z).length_squared()
		if d < best:
			best = d
			s = _route_arc[i]
	var sample: Array = _route_sample(s)
	var yaw: float = float(sample[1])
	return Vector2(s, (p - (sample[0] as Vector3)).dot(Vector3(-cos(yaw), 0.0, sin(yaw))))

## The widened shoulder is walkable, but the actual visible rocks remain solid.
func _ride_position_blocked(station: float, lateral: float) -> bool:
	if absf(lateral) < 3.0:
		return false
	var sample: Array = _route_sample(station)
	var yaw: float = float(sample[1])
	var point: Vector3 = (sample[0] as Vector3) + Vector3(-cos(yaw), 0.0, sin(yaw)) * lateral
	for solid in _ride_rock_solids:
		if absf(station - solid.w) > 8.0:
			continue
		var buffer: float = solid.z + (HORSE_ROCK_CLEARANCE if _mounted else 0.3)
		if Vector2(point.x - solid.x, point.z - solid.y).length_squared() < buffer * buffer:
			return true
	return false

## [min, max] lane: widen near visible cover; preserve the separately marked road
## junction so taking a shoulder doesn't accidentally choose the auction road.
func _lane_bounds() -> Array:
	var bounds: Array = [-LANE_LIMIT, LANE_LIMIT]          # not a Vector2: 32-bit would round past LANE_LIMIT
	if _at_fork():
		if _fork_side() > 0.0:
			bounds[1] = FORK_LANE
		else:
			bounds[0] = -FORK_LANE
	else:
		var width: float = LANE_LIMIT
		for spec in BANDIT_SPECS:
			var gap: float = absf(_route_s - float(spec["s"]))
			var extra: float = 1.0 - smoothstep(AMBUSH_SHOULDER_BLEND.x, AMBUSH_SHOULDER_BLEND.y, gap)
			width = maxf(width, lerpf(LANE_LIMIT, AMBUSH_SHOULDER, extra))
		# Preserve the narrower approach at the junction even while its branch is locked.
		# When it opens, only the explicit branch lane above can carry the horse onto it.
		var junction_gap: float = absf(_route_s - Ep2LakeRoad.FORK_S)
		width = lerpf(LANE_LIMIT, width, smoothstep(17.0, 40.0, junction_gap))
		bounds = [-width, width]
	if _drops_root == null:
		return bounds
	for child in _drops_root.get_children():
		var drop: Ep2WeaponDrop = child as Ep2WeaponDrop
		if drop != null and drop.visible and absf(float(drop.get_meta("s", -1e9)) - _route_s) < DROP_DETOUR:
			var lat: float = float(drop.get_meta("lat", 0.0))
			bounds = [minf(float(bounds[0]), lat - 0.5), maxf(float(bounds[1]), lat + 0.5)]
	return bounds

## Ride-over takes a drop; in reach the prompt shows (a phone lights INTERACT).
func _tick_drops() -> void:
	if _hud != null and not _hud.search_requested.is_connected(start_rig):
		_hud.search_requested.connect(start_rig)
	var drop: Ep2WeaponDrop = Ep2WeaponDrop.nearest(_drops_root, _player_pos) if has_player_control() else null
	if drop != null and Vector2(drop.position.x - _player_pos.x, drop.position.z - _player_pos.z).length() <= Ep2WeaponDrop.WALK_OVER:
		_take_drop(drop)
		drop = Ep2WeaponDrop.nearest(_drops_root, _player_pos)
	if has_player_control() and _drops_root != null:
		for child in _drops_root.get_children():
			var d: Ep2WeaponDrop = child as Ep2WeaponDrop
			if d == null or not d.visible or not d.has_meta("s"):
				continue
			if absf(float(d.get_meta("s")) - _route_s) <= PASS_ALONG and absf(float(d.get_meta("lat", 0.0)) - _lane) <= PASS_REACH:
				_take_drop(d)
		drop = Ep2WeaponDrop.nearest(_drops_root, _player_pos)
	if _hud != null:
		var keys: String = " [%s]" % Ep2ArmoryState.key_label("interact") if TouchUi.keys_shown() else ""
		_hud.set_search_prompt(drop.prompt() + keys if drop != null else "")

func _take_drop(drop: Ep2WeaponDrop) -> bool:
	var got: Dictionary = drop.take(armory)
	if got.is_empty():
		return false
	if _hud != null:
		_hud.toast(Ep2WeaponDrop.taken_text(got), 1.8)
	return true

## The interact control: take the gun in reach.
func start_rig(_payment: String = "") -> bool:
	if not has_player_control():
		return false
	var spare: int = _spare_horse_in_reach()
	if spare >= 0:
		return _take_bandit_horse(spare)
	var drop: Ep2WeaponDrop = Ep2WeaponDrop.nearest(_drops_root, _player_pos)
	return drop != null and _take_drop(drop)

func _spare_horse_in_reach() -> int:
	if _mounted or _unhorse_active or _ending or _failing or _taking_horse >= 0:
		return -1
	var best: int = -1
	var best_d: float = TAKE_HORSE_REACH
	for i in _bandits.size():
		var b: Dictionary = _bandits[i]
		if not bool(b["rider"]) or str(b["state"]) != "dead":
			continue
		var horse: Node3D = b.get("horse", null)
		if horse == null or not is_instance_valid(horse) or not horse.is_visible_in_tree():
			continue
		var hp: Ep2CreatureHealth = Ep2CreatureHealth.of(horse)
		if hp != null and not hp.is_alive():
			continue
		var at: Vector3 = _to_trail(horse.global_position)
		var d: float = Vector2(at.x - _player_pos.x, at.z - _player_pos.z).length()
		if d < best_d:
			best_d = d
			best = i
	return best

func _to_trail(world: Vector3) -> Vector3:
	return _visuals.global_transform.affine_inverse() * world if _visuals != null and _visuals.is_inside_tree() else world

## Mount the dead rider's horse: he steps to its side and swings up (eye eases to the saddle), and it becomes his horse.
func _take_bandit_horse(index: int) -> bool:
	var b: Dictionary = _bandits[index]
	var horse: Node3D = b.get("horse", null)
	if horse == null:
		return false
	_taking_horse = index
	_take_t = 0.0
	var at: Vector3 = _to_trail(horse.global_position)
	var where: Vector2 = _route_s_lat(at)
	_take_from = Vector2(_route_s, _lane)
	_take_to = where
	_speed = 0.0
	_move_input = Vector2.ZERO
	# the horse is now his: it leaves the dead man's rig and joins the trail, where it stood
	var keep: Transform3D = horse.global_transform
	horse.get_parent().remove_child(horse)
	_visuals.add_child(horse)
	horse.global_transform = keep
	horse.name = "TakenHorse"
	b["horse"] = null
	if _horse != null and is_instance_valid(_horse):
		_horse.name = "FallenHorse"                 # Dude's horse stays down where it fell
		_fallen_horses.append(_horse)
	_horse = horse
	_horse_anim = b.get("horse_anim", null) as AnimationPlayer
	b["horse_anim"] = null
	if _hud != null:
		_hud.set_search_prompt("")
		_hud.toast("Hammer's horse. Yours now.", 1.8)
	return true

func _tick_take_horse(delta: float) -> void:
	if _taking_horse < 0:
		return
	_take_t += delta
	var k: float = clampf(_take_t / TAKE_HORSE_SECONDS, 0.0, 1.0)
	var e: float = k * k * (3.0 - 2.0 * k)
	_route_s = clampf(lerpf(_take_from.x, _take_to.x, e), 0.0, _route_total)
	_lane = lerpf(_take_from.y, _take_to.y, e)
	_sync_route_pose(delta)
	eye_height = lerpf(FPS_EYE_HEIGHT, MOUNTED_EYE, e)
	if k >= 1.0:
		_taking_horse = -1
		_mounted = true
		_horse_left = false
		var health: Ep2CreatureHealth = Ep2CreatureHealth.of(_horse)
		var wounds: int = health.max_hp - health.hp if health != null else 0
		armory.take_horse(Ep2HorseCoat.coat_of(_horse), Ep2ArmoryState.FROM_HAMMER, wounds, 0, _horse.get_meta("wound_spots", []))     # shot under the outlaw, it is still shot
		_horse_hp = HORSE_HP_MAX - armory.horse_wounds
		if not armory.horse_spots.is_empty():
			Ep2BloodFx.clear_marks(_horse)
		_show_horse_blood()
		eye_height = MOUNTED_EYE
		for line in Ep2WorldFacts.fitting(["trail_lb_take_horse", "trail_lb_take_horse_hurt"], Ep2WorldFacts.now(armory, true, _sun)):
			_say_trail_line(line)
		if _hud != null:
			_hud.objective = "Mounted again. Ride on to Logan's Lake."

## The spare-horse prompt (shown instead of a gun's while one is in reach).
func _tick_spare_horse_prompt() -> void:
	if _hud == null or _taking_horse >= 0:
		return
	if _spare_horse_in_reach() >= 0:
		var keys: String = " [%s]" % Ep2ArmoryState.key_label("interact") if TouchUi.keys_shown() else ""
		_hud.set_search_prompt("Mount the outlaw's horse" + keys)

## True while he is swinging up onto a taken horse (tests).
func is_taking_horse() -> bool:
	return _taking_horse >= 0

func _hurt_player(from: Vector3 = Vector3.INF, cause: String = "bullet") -> void:
	if _invuln > 0.0 or _failing or _resolved or debug_invulnerable:
		return
	_health = clampi(_health - (_bullet_hearts() if cause == "bullet" else 1), 0, HEALTH_MAX)
	_invuln = 1.15
	react_to_hit(cause, from)
	_sfx("damage")
	if _health <= 0 and _auto_bud_revive():
		_health = HEALTH_MAX
		_heart_worn = 0.0
		_invuln = 2.0
		if _hud != null:
			_hud.health = _health
	elif _health <= 0:
		_fail()

## `from`: where the round or the herd came from.
func _hurt_horse(from: Vector3 = Vector3.INF) -> void:
	if not _mounted or _horse_hp <= 0 or _invuln > 0.0 or _failing or _resolved or debug_invulnerable:
		return
	_invuln = 0.8
	if not from.is_finite() or _horse == null or not _horse.is_inside_tree():
		_wound_mount()
		return
	var at: Vector3 = _horse.to_global(Vector3(0.0, _rng.randf_range(0.95, 1.35), _rng.randf_range(-0.55, 0.50)))
	_wound_mount(at, at - (_visuals.to_global(from) if _visuals.is_inside_tree() else from))

## One wound to the horse under him, from any source, where the line through `at` along `dir` meets it. The third puts it down and leaves
## him on foot.
func _wound_mount(at: Vector3 = Vector3.INF, dir: Vector3 = Vector3.ZERO) -> void:
	if not _mounted or _horse_hp <= 0:
		return
	_horse_hp = maxi(0, _horse_hp - 1)
	var hit: Dictionary = Ep2BloodFx.wound(attempt_fx_root(), _horse, at, _swing_force(dir) if _melee else dir, 1.5, _blow_kind(), true, false) if at.is_finite() else {}
	armory.wound_horse(Ep2HorseWound.spot_of(hit))   # it stays shot beyond this ride: the lake, the road back, the save
	_show_horse_blood()
	if _horse != null and _horse.is_inside_tree():
		var near_side: float = 1.0 if armory.horse_wounds == 1 else -1.0
		if hit.is_empty():
			Ep2BloodFx.spurt(_horse, _horse.to_global(Vector3(0.10 * near_side, 1.62, 0.52)), _horse.global_basis * Vector3(near_side, 0.7, 0.2), 1.6)
		if _horse_hp > 0:
			PAIN.hurt(_horse, hit.get("point", _horse.to_global(Vector3(0.2 * near_side, 1.0, 0.5))), _horse_hp)
			_scream(_horse)
			_bolt_t = BOLT_S
	if _hud != null:
		_hud.toast("HORSE WOUNDED - %d/3" % _horse_hp, 1.8)
	if _horse_hp == 0:
		_unhorse()

## The horse under him wears its wounds where it was hit.
func _show_horse_blood() -> void:
	if _horse == null or armory == null: return
	var blood: Ep2HorseWound = Ep2HorseWound.of(_horse)
	if blood != null: blood.wear(armory.horse_wounds, armory.horse_dressed, armory.horse_spots)
	PAIN.lame(_horse, armory.horse_wounds)

func _unhorse() -> void:
	if _unhorse_active or not _mounted:
		return
	_mounted = false
	var pain: Node = PAIN.of(_horse)
	if pain != null:
		pain.drop()
	_unhorse_active = true
	_unhorse_t = 0.0
	_unhorse_roll = 0.0
	_unhorse_events += 1
	_speed = 0.0
	_move_input = Vector2.ZERO
	set_aim(false)
	_set_horse_clip("horse_stand", 1.0)
	_say_trail_line("trail_lb_unhorse")
	if _hud != null:
		_hud.objective = "UNHORSE - stay with the trail."

func get_health() -> int:
	return _health

func _shows_health() -> bool:
	return true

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

# --- failure and a fresh attempt --------------------------------------------------------------------------------------

func _fail() -> void:
	if _failing:
		return
	_failing = true
	_fail_t = 0.0
	_move_input = Vector2.ZERO
	set_aim(false)
	if _hud != null:
		_hud.fade_to(1.0, 0.55)
		_hud.toast("SHOT DOWN - BACK TO THE TRAIL START", 2.0)

func _tick_fail(delta: float) -> void:
	_fail_t += delta
	if _fail_t >= 0.9:
		_retry_trail()

func _retry_trail() -> void:
	_checkpoint_restore()
	if not _armory_snapshot.is_empty():
		armory.restore_keep_hands(_armory_snapshot)     # H6: his rounds come back, the gun in his hands stays his
	armory.treat_horse()                             # back at Dude's: he patches the horse up or swaps it, "fresh horse, fresh attempt"
	_attempt += 1
	for flash in _flashes:
		if is_instance_valid(flash[0]):
			(flash[0] as Node).queue_free()
	_flashes.clear()
	for effect in _blood_marks:
		if is_instance_valid(effect[0]):
			(effect[0] as Node).queue_free()
	_blood_marks.clear()
	if _bandits_root != null and is_instance_valid(_bandits_root):
		_bandits_root.queue_free()
	_bandits_root = null
	_bandits.clear()
	# a retry starts on the horse this attempt started on (the snapshot's); one he took during it goes with the failed attempt
	_taking_horse = -1
	if armory.horse_from == Ep2ArmoryState.FROM_HAMMER:
		_fallen_horses.clear()
	elif not _fallen_horses.is_empty():
		var own: Node3D = _fallen_horses[0]
		_fallen_horses.clear()
		if _horse != null and is_instance_valid(_horse) and _horse != own:
			_horse.queue_free()
		if is_instance_valid(own):
			_horse = own
			_horse.name = "DudesHorse"
			_horse.rotation = Vector3.ZERO
			_horse.position.y = 0.0
			_horse_anim = _find_horse_anim(_horse)
	if _carrion != null:
		_carrion.clear()
	if _vultures != null:
		_vultures.reset_flock()
	if _stampede != null and is_instance_valid(_stampede) and not _stampede.done:
		_stampede.queue_free()            # a failed attempt meets the herd again; a passed herd never returns
		_stampede = null
		_restore_firs()
	if _camera != null:
		_camera.v_offset = 0.0
	_rng.seed = 1886 + _attempt * 31
	_spawn_bandits()
	_health = HEALTH_MAX
	_heart_worn = 0.0
	_horse_hp = HORSE_HP_MAX
	Ep2HorseCoat.wear_his(_horse, armory)
	_mounted = true
	_horse_left = false
	_unhorse_active = false
	_unhorse_t = 0.0
	_unhorse_roll = 0.0
	_ending = false
	_end_t = 0.0
	_trail_time = 0.0
	_bandits_down = 0
	_first_ambush_said = river_done
	_invuln = 1.4
	_speed = CRUISE_SPEED
	_lane = 0.0
	_side_speed = 0.0
	_ride_dir = 1.0
	_failing = false
	_fail_t = 0.0
	eye_height = MOUNTED_EYE
	if _horse != null:
		_horse.visible = true
		_horse.rotation = Vector3.ZERO
		_horse.position = Vector3.ZERO
	_place_at_distance(0.0)
	_speed = 0.0
	_pace_horse(_speed)
	_look_pitch = -0.075
	_beat = Beat.RIDE
	beat_changed.emit(_beat)
	if _hud != null:
		_hud.objective = "Fresh horse, fresh attempt. Ride to Logan's Lake."
		_hud.fade_to(0.0, 0.8)
		_hud.toast("BACK AT THE TRAIL START", 2.0)
	say_errand()

# --- lines and restrained effects -------------------------------------------------------------------------------------

func _say_trail_line(id: String) -> void:
	var caption: String = ""
	if LB_LINES.has(id):
		caption = "LIL BLUNT: " + str(LB_LINES[id])
	else:
		var line: Dictionary = Ep2JackHammer.line(id)
		if not line.is_empty():
			caption = Ep2JackHammer.toast_text(line)
	if _hud != null and caption != "":
		_hud.speech(caption, Ep2Speech.pace(id, caption), Ep2Speech.voiced(id))
	line_spoken.emit(id)
	AudioManager.play_voice(id, Ep2TownVoiceBank.stream(id), true)      # the song settles under him, it never drops out

func _bandit_bark(index: int) -> void:
	var b: Dictionary = _bandits[index]
	# Hammer's men see what has happened: nobody calls to shoot a horse already shot, or to take him off a horse he has lost (skill ep2-npc-reality-awareness)
	var barks: Array = Ep2WorldFacts.fitting(BANDIT_BARKS, Ep2WorldFacts.now(armory, _mounted, _sun))
	if barks.is_empty():
		return
	var id: String = str(barks[(index + int(b["shots"])) % barks.size()])
	if _bandit_voice != null and _bandit_voice.playing: return
	var stream: AudioStream = Ep2TownVoiceBank.stream(id)
	if stream == null: return
	if _bandit_voice == null:
		_bandit_voice=AudioStreamPlayer3D.new()
		_bandit_voice.bus="SFX"
		_bandit_voice.unit_size=24.0
		_bandit_voice.volume_db=2.5
		_bandit_voice.max_distance=80.0
		add_child(_bandit_voice)
	_bandit_voice.stream=stream
	_bandit_voice.position=_bandit_world_position(b)+Vector3(0,1.5,0)
	_bandit_voice.play()
	Ep2Mouth.hear(_bandit_voice)
	AudioManager.duck_for_speech(stream.get_length(), BARK_MUSIC_DB, true)

func _flash(at: Vector3) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.78, 0.42)
	light.light_energy = 4.0
	light.omni_range = 5.0
	_visuals.add_child(light)
	light.global_position = at
	var flash := _sphere(0.10, at, _glow(Color(1.0, 0.82, 0.45), 5.0))
	_flashes.append([light, 0.07])
	_flashes.append([flash, 0.05])

func _tick_flashes(delta: float) -> void:
	for i in range(_flashes.size() - 1, -1, -1):
		_flashes[i][1] = float(_flashes[i][1]) - delta
		if float(_flashes[i][1]) <= 0.0:
			if is_instance_valid(_flashes[i][0]):
				(_flashes[i][0] as Node).queue_free()
			_flashes.remove_at(i)
	for i in range(_blood_marks.size() - 1, -1, -1):
		_blood_marks[i][1] = float(_blood_marks[i][1]) - delta
		if float(_blood_marks[i][1]) <= 0.0:
			if is_instance_valid(_blood_marks[i][0]):
				(_blood_marks[i][0] as Node).queue_free()
			_blood_marks.remove_at(i)

func _blood(at: Vector3, dir: Vector3, body: Node3D, size: float = 1.0) -> void:
	# Loaded by path: a build without it shows none.
	if not ResourceLoader.exists(BLOOD_FX):
		return
	var fx: Script = load(BLOOD_FX) as Script
	if fx == null:
		return
	var hit: Dictionary = fx.call("wound", attempt_fx_root(), body, at, _swing_force(dir) if _melee else dir, size, _blow_kind())
	if not hit.is_empty() and body != null and body.get_node_or_null(Ep2CreatureHealth.COMPONENT_NAME) != null:
		var spot: Array = Ep2HorseWound.spot_of(hit)
		if not spot.is_empty():
			body.set_meta("wound_spots", (body.get_meta("wound_spots", []) as Array) + [spot])

# --- hand-off and read-only state -------------------------------------------------------------------------------------

## Which lane side the branch leaves on (+1 = the rider's right as he travels now).
func _fork_side() -> float:
	var right := Vector3(-cos(_travel_yaw), 0.0, sin(_travel_yaw))
	return signf(right.dot(Vector3(sin(Ep2LakeRoad.FORK_YAW), 0.0, cos(Ep2LakeRoad.FORK_YAW))))

## The A/D input (from HIS view) that eases him toward the fork's side. K7 made A/D follow his own right/left, so riding back with his
## back to the lake the key that heads for the branch is the opposite of the trail's right.
func fork_steer() -> float:
	var facing: float = cos(_look_yaw - _travel_yaw)
	var direction: float = signf(facing) if absf(facing) > REVERSE_LOOK else _ride_dir
	return _fork_side() * direction

func _at_fork() -> bool:
	return (auction_fork_open or is_instance_valid(early)) and absf(_route_s - Ep2LakeRoad.FORK_S) < FORK_REACH and not _in_departure_area

## He means to take the auction road: near the fork he steers to the branch's side, or rides forward looking down the branch.
func _wants_branch(direction: float) -> bool:
	var gap: float = absf(_route_s - Ep2LakeRoad.FORK_S)
	if not auction_fork_open or gap > FORK_LOOK_REACH:
		return false
	if gap < FORK_STEER_REACH and _move_input.x * direction * _fork_side() > 0.3:
		return true
	return _move_input.y > 0.3 and absf(wrapf(_look_yaw - Ep2LakeRoad.FORK_YAW, -PI, PI)) < FORK_LOOK_CONE

## What this trail is for now that the river battle is done; before that, `lake_text` (the lake's own errand) goes on.
func say_errand(lake_text: String = "") -> void:
	if _hud == null:
		return
	if river_done and _horse_hp > 0:
		_hud.objective = Ep2LakeRoad.AUCTION_OBJECTIVE
	elif lake_text != "":
		_hud.objective = lake_text

## True once he has steered out onto the branch (world_routes hands him to the road, or takes_fork() resolves onto it the first time).
func on_auction_fork() -> bool:
	return auction_fork_open and has_player_control() and (_on_branch or (_at_fork() and _lane * _fork_side() > FORK_TAKE))

var _fork_ask_t: float = 0.0
var _fork_told: bool = false
func _tick_fork() -> void:
	if armory.river_won and not auction_fork_open:      # standing still or riding
		river_done = true
		auction_fork_open = true
	_fork_ask_t -= 1.0 / 30.0
	var gap: float = absf(_route_s - Ep2LakeRoad.FORK_S)
	if auction_fork_open and gap < FORK_TELL and not _fork_told and _hud != null:
		_fork_told = true
		_hud.toast("AUCTION ROAD - TURN %s AT THE SIGN" % ("RIGHT" if fork_steer() > 0.0 else "LEFT"), 3.0)
	elif gap > FORK_TELL + 20.0:
		_fork_told = false
	if river_done and _fork_ask_t <= 0.0 and _route_s >= Ep2LakeRoad.FORK_S + LAKE_ASK_PAST and not _lake_still_parked():
		_fork_ask_t = 1.0
		prebuild_requested.emit("logans_lake")       # a loaded run riding on past the fork: the lake is the next room, not the road
		return
	if auction_fork_open and _fork_ask_t <= 0.0 and (_on_branch or _route_s < Ep2LakeRoad.FORK_S + (INF if _lake_still_parked() else LAKE_ASK_PAST - 20.0)):
		_fork_ask_t = 1.0
		_fork_prebuild_asked = true
		prebuild_requested.emit("auction_road")

## The road is drawn all the way to the grounds here, so the survey's short branch (this room's and the lent town's) is put away.
func _road_drawn_ahead() -> void:
	if is_instance_valid(early) or _road_ahead != null:
		Ep2LakeRoad.show_branch(_visuals, false)

## The road ahead from the fork: once the road room is built behind the trail its visuals are copied here
## where they stand in the world (the branch, the claim wagon, the auction grounds far off), one root child per frame.
## The early view of the grounds stays until the copy is whole, then goes in the same frame.
var _road_ahead: Node3D = null
var _road_copied: Dictionary = {}
func preview_road(room: Node) -> void:
	var visuals: Node3D = room.get("_visuals")
	if visuals == null:
		return
	if _road_ahead == null:
		_road_ahead = Node3D.new()
		_road_ahead.name = "RoadAhead"
		_road_ahead.transform = AuctionRoadChamber.trail_xform().affine_inverse()
		_road_ahead.visible = not is_instance_valid(early)
		_visuals.add_child(_road_ahead)
		if is_instance_valid(early) and room is AuctionRoadChamber:
			early.pass_on(room)
	for child in visuals.get_children():
		if child.name in ["Desert", "LakeBehind", "DesertBeyond", "Player"] or _road_copied.has(child.get_instance_id()):
			continue
		var copy: Node
		if child is Ep2AuctionHouse:
			# The porch is 395 m down the road. Keep its silhouette without
			# cloning the crowd, skeletons, lights and audio into the trail.
			var shell: Node3D = child.get_node_or_null("Auc_Building")
			if shell == null:
				continue
			var hall := Node3D.new()
			hall.name = child.name
			hall.transform = child.transform
			hall.add_child(shell.duplicate(0))
			copy = hall
		else:
			copy = child.duplicate(0)
		copy.process_mode = Node.PROCESS_MODE_DISABLED
		_road_ahead.add_child(copy)
		_road_copied[child.get_instance_id()] = copy
		if child.name == "AuctionRoad":
			Ep2LakeRoad.show_branch(_visuals, false)     # the road room's own road now stands on the branch: one road (F9)
		return
	if is_instance_valid(early) and not _on_branch:
		early.queue_free()
		early = null
		_road_ahead.visible = true

## Back off the auction road onto the trail at the fork (world_routes, after travel()): on the branch's side of the lane where he came off
## the road, not at Dude's departure area where travel() puts a rider by default.
func from_auction_fork(p: Vector3) -> void:
	_place_on_route(Vector3(p.x, 0.0, p.z), Ep2LakeRoad.FORK_S - 25.0, Ep2LakeRoad.FORK_S + 25.0)
	_in_departure_area = false
	say_errand()

## The auction road takes over where he is. Until it is built he turns off and rides on down it in this room, never held at the sign.
func take_fork() -> void:
	if _resolved:
		return
	if not (bool(road_ready.call()) if road_ready.is_valid() else _handoff_ok()):
		if not _on_branch:
			_bar_told = false
			_turn_off_to_auction()
			_fork_ask_t = 0.0
		return
	_resolve({"next_chamber": "auction_road", "road_mounted": _mounted and _horse_hp > 0, "trail_fork": true, "companion": ""})

func get_handoff() -> Dictionary:
	var result: Dictionary = super.get_handoff()
	result["trail_from"] = _player_pos
	result["road_mounted"] = _mounted and _horse_hp > 0
	result["yaw"] = _look_yaw
	result["pitch"] = _look_pitch
	result["horse"] = true
	result["lake_yaw"] = wrapf(_look_yaw-lake_transform().basis.get_euler().y,-PI,PI)
	result["lake_pitch"] = _look_pitch
	result["lake_player"] = lake_transform().affine_inverse()*_player_pos
	result["lake_horse_yaw"] = wrapf(_travel_yaw-lake_transform().basis.get_euler().y,-PI,PI)
	result["lake_speed"] = _speed
	result["horse_anim_pos"] = _horse_anim.current_animation_position if _horse_anim != null and _horse_anim.is_playing() else 0.0
	result["arrived_mounted"] = _mounted and _horse_hp > 0
	result["trail_seconds"] = _trail_time
	result["bandits_down"] = _bandits_down
	if river_done:
		result["after_day88"] = true
	return result

## Back from the lake (world routes): in the saddle of Dude's horse, or on foot because the horse was left drinking at the water.
## There is one horse - when it stayed at the lake, the trail's copy is not shown.
func set_return_mounted(on: bool) -> void:
	_mounted = on
	_unhorse_active = false
	_unhorse_roll = 0.0
	_horse_left = not on
	if on:
		_horse_hp = HORSE_HP_MAX - armory.horse_wounds
		_show_horse_blood()
		eye_height = MOUNTED_EYE
	else:
		eye_height = FPS_EYE_HEIGHT
	if _horse != null:
		_horse.visible = on
		_horse.rotation = Vector3.ZERO

## True while Lil Blunt is mounted and the trail is still being ridden.
func is_riding() -> bool:
	return _mounted and not _ending and not _unhorse_active and not _failing

## True while the UNHORSE camera stumble is playing.
func is_unhorsing() -> bool:
	return _unhorse_active

## Whether he still has Dude's horse beneath him.
func is_mounted() -> bool:
	return _mounted

func respawn_at_dude() -> void:
	_failing = false
	_resolved = false
	_retry_trail()
	if _hud != null:
		_hud.objective = "Dude patched you up and put you back on the horse. Ride to Logan's Lake, and leave Logan's back alone."
		_hud.toast("BACK AT DUDE'S", 2.0)
	say_errand()

## The horse's three-wound state; zero has already produced the UNHORSE event.
func get_horse_hp() -> int:
	return _horse_hp

## Number of UNHORSE events in this room (retries do not erase the evidence).
func get_unhorse_count() -> int:
	return _unhorse_events

## The visible horse node, for pose and camera-clearance checks.
func get_horse_node() -> Node3D:
	return _horse

## Current horse animation name (horse_walk, horse_stand or horse_graze).
func get_horse_clip() -> String:
	return _horse_clip

## Route length in metres.
func get_route_length() -> float:
	return _route_total

## Arc length travelled in this attempt, in metres.
func get_route_distance() -> float:
	return _route_s

## Current ground speed in metres per second.
func get_route_speed() -> float:
	return _speed

## Signed lateral lane offset; within +/-2.2 m (a hand-off from beside the road eases into that band at LANE_SETTLE).
func get_lane_offset() -> float:
	return _lane

## Bandits dropped by Lil Blunt in this attempt.
func get_bandits_down() -> int:
	return _bandits_down

## Ambushers plus the single chasing rider.
func get_bandit_count() -> int:
	return _bandits.size()

## One bandit's AI state: cover, telegraph, recover, outrun or dead.
func get_bandit_state(index: int) -> String:
	return str((_bandits[index] as Dictionary)["state"]) if index >= 0 and index < _bandits.size() else ""

## True only while the rise / Draw / bark / glint tell is actually visible.
func is_bandit_telegraphing(index: int) -> bool:
	if index < 0 or index >= _bandits.size():
		return false
	var b: Dictionary = _bandits[index]
	return str(b["state"]) == "telegraph" and (b["glint"] as MeshInstance3D).visible \
		and (b["gun"] as Node3D).visible and (b["folk"] as Ep2TownFolk).pose_name == "draw"

## Seconds of visible tell immediately before the last shot.
func get_bandit_last_tell(index: int) -> float:
	return float((_bandits[index] as Dictionary)["last_tell"]) if index >= 0 and index < _bandits.size() else 0.0

## Shots fired by one bandit.
func get_bandit_shots(index: int) -> int:
	return int((_bandits[index] as Dictionary)["shots"]) if index >= 0 and index < _bandits.size() else 0

## A body-centre aim point for the current pose (including the chasing rider's saddle height).
func get_bandit_aim_position(index: int) -> Vector3:
	if index < 0 or index >= _bandits.size():
		return Vector3.ZERO
	var b: Dictionary = _bandits[index]
	var at: Vector3 = _bandit_world_position(b)
	at.y += (SADDLE_HEIGHT + 0.6) if bool(b["rider"]) else 1.05
	return at

## Current attempt number; zero is the first ride.
func get_attempt() -> int:
	return _attempt

## True during the short out-of-hearts attempt ending.
func is_failing() -> bool:
	return _failing

## Where Logan's Lake stands in this room (its SPAWN on the trail's last point, along the trail's last heading less 0.1 rad). One source:
## Ep2LakeRoad.lake_xform(), which the lake's own landform also reads to open the ground along this trail (F9).
func lake_transform() -> Transform3D:
	return Ep2LakeRoad.lake_xform()

## Reuse the exact prebuilt destination geometry, one root child per frame.
## What becomes visible on the horizon is what the player later walks into.
## Every piece of the lake is on the horizon (one is copied per frame).
func lake_preview_done() -> bool:
	return _lake_preview != null and _preview_nodes.size() > 0 and _preview_complete


var _preview_complete: bool = false
func preview_lake(room: Node3D) -> void:
	_preview_complete = false
	if _lake_preview == null:
		_lake_reference=room
		_lake_preview=Node3D.new()
		_lake_preview.name="ActualLogansLake"
		_visuals.add_child(_lake_preview)
		_lake_preview.transform=lake_transform()
		# K8: the trail's visuals may be standing behind him at the real lake (LogansLakeChamber.adopt_trail) - then a copy of that
		# same lake would be a second lake and a second Logan beside the real ones. Built hidden; return_trail shows it.
		if _visuals.get_parent() != self:
			_lake_preview.visible = false
	# The prebuilt room does not simulate: retry streamed Logan before copying.
	if room.has_method("prepare_approach"):room.prepare_approach()
	else:
		room._people()
		room._build_skiff()
	for id in _preview_copied.keys():
		if not is_instance_id_valid(id):
			if is_instance_valid(_preview_copied[id]):_preview_copied[id].free()
			_preview_copied.erase(id)
	_preview_nodes=room._visuals.get_children()
	for child in _preview_nodes:
		if child.name=="Player" or _preview_copied.has(child.get_instance_id()):continue
		var copy: Node=child.duplicate(0) # visual hierarchy only; never run duplicated constructors
		copy.process_mode=Node.PROCESS_MODE_DISABLED
		_lake_preview.add_child(copy)
		_preview_copied[child.get_instance_id()]=copy
		if child.name=="ShoreAndMountain":
			_sand_material.set_shader_parameter("lake_visible",true)
			_ecotone_material.set_shader_parameter("lake_visible",true)
		return # one new root per frame; late streamed children are not lost
	_preview_complete = true

var _lake_lent_from: Node3D
var _lake_lent_root: Node3D
var _lake_lent_visuals: Node3D
var _lake_lent_horse: Node3D

func adopt_lake(lake: Node3D) -> void:
	var visuals: Node3D = lake.get("_visuals")
	if visuals == null or _lake_lent_root != null:
		return
	_lake_lent_from = lake
	_lake_reference = lake                        # the light, the water clarity and the shore pace read the real lake too
	_lake_lent_root = Node3D.new()
	_lake_lent_root.name = "LakeBehindReal"
	_lake_lent_root.transform = lake_transform()
	_visuals.add_child(_lake_lent_root)
	visuals.reparent(_lake_lent_root, false)
	visuals.transform = Transform3D.IDENTITY
	_lake_lent_visuals = visuals
	if not bool(lake.get("_riding")):
		_lake_lent_horse = lake.get("_horse")
		if _lake_lent_horse != null and _lake_lent_horse.get_parent() != visuals:
			_lake_lent_horse.reparent(visuals, false)   # a horse he left at the water stays at the water
		else:
			_lake_lent_horse = null
	if _lake_preview != null:
		_lake_preview.visible = false
	if _sand_material != null: _sand_material.set_shader_parameter("lake_visible", true)
	if _ecotone_material != null: _ecotone_material.set_shader_parameter("lake_visible", true)

## Back into the lake (Ep2WorldRoutes.travel) or the trail put away: the lake's own visuals go home, untouched.
func return_lake() -> void:
	if _lake_lent_root == null:
		return
	if is_instance_valid(_lake_lent_from) and is_instance_valid(_lake_lent_visuals):
		_lake_lent_visuals.reparent(_lake_lent_from, false)
		_lake_lent_visuals.transform = Transform3D.IDENTITY
		if _lake_lent_horse != null and is_instance_valid(_lake_lent_horse):
			_lake_lent_horse.reparent(_lake_lent_from, false)
	_lake_lent_horse = null
	_lake_lent_from = null
	_lake_lent_visuals = null
	_lake_lent_root.queue_free()
	_lake_lent_root = null
	if _lake_preview != null:
		_lake_preview.visible = true
	elif _sand_material != null:
		_sand_material.set_shader_parameter("lake_visible", false)
		_ecotone_material.set_shader_parameter("lake_visible", false)

var _lake_visible_before: bool = false
func set_standing_at_lake(on: bool) -> void:
	if _sand_material == null:
		return
	if on:
		_lake_visible_before = _sand_material.get_shader_parameter("lake_visible") == true      # null until first set
	var v: bool = true if on else _lake_visible_before
	_sand_material.set_shader_parameter("lake_visible", v)
	if _ecotone_material != null: _ecotone_material.set_shader_parameter("lake_visible", v)

## True while the real lake is lent to this trail.
func has_real_lake() -> bool:
	return _lake_lent_root != null

var _adopted_town: Node3D
func adopt_departure(town: Node3D, woods: Node3D = null) -> void:
	# The exact visited street/cast/body is moved into the mounted world; no rebuilt copy.
	var copy: Node = _visuals.get_node_or_null("DepartureTown")
	if copy != null: copy.free()
	_adopted_town=town
	if is_instance_valid(town._town_audio) and town._town_audio.get_parent()==town: town._town_audio.reparent(town._visuals)
	if town._visuals.get_parent()!=_visuals: town._visuals.reparent(_visuals)
	town._visuals.position=-GoldTownChamber.DEPART_HORSE
	_hidden_town_floor=town._visuals.get_node_or_null(TOWN_FLOOR) as Node3D
	if _hidden_town_floor != null: _hidden_town_floor.hide()
	_hidden_rock_copy=town._visuals.get_node_or_null(GoldTownChamber.TRAIL_ROCKS_NAME) as Node3D
	if _hidden_rock_copy != null: _hidden_rock_copy.hide()      # the real rocks are this trail's own, in the same places
	_hidden_trail_mesas=_visuals.get_node_or_null("Mesas") as Node3D
	if _hidden_trail_mesas != null and town._visuals.get_node_or_null("Mesas") != null: _hidden_trail_mesas.hide()
	else: _hidden_trail_mesas=null
	# The retained town already has this exact road. Draw it once at the mapped origin.
	if _road_survey != null: _road_survey.hide()
	_road_drawn_ahead()
	_town_walls=town._town_col.get("walls",[])
	_town_props=town._town_col.get("props",[])
	_departure_yard=town._stable_yard
	_return_crowd=town._people
	if _departure_yard != null:
		_departure_yard.rail_horse().hide()
		for entry in _departure_yard._solids.duplicate():
			if entry[0]==_departure_yard.rail_horse():
				_town_props.erase(entry[1]);_departure_yard._solids.erase(entry)
	# The trail keeps the town's own woods horizon, at the same place in its frame, so the horizon does not change at the mount.
	var town_copy: Node3D = town._visuals.get_node_or_null(Ep2WoodsHorizon.NAME) as Node3D
	if town_copy != null and _visuals.get_node_or_null(Ep2WoodsHorizon.NAME) == null:
		town_copy.reparent(_visuals, false)
		town_copy.position=-GoldTownChamber.DEPART_HORSE
		_lent_woods_horizon=town_copy
	elif woods != null:
		Ep2WoodsHorizon.adopt(_visuals, woods, -GoldTownChamber.DEPART_HORSE, ["ForestFloor"])   # the same pieces the town draws

## The town's woods horizon, lent to the trail while the town rides under it; restore_departure gives it back.
var _lent_woods_horizon: Node3D

var _hidden_trail_mesas: Node3D
var _hidden_rock_copy: Node3D
func restore_departure() -> void:
	if is_instance_valid(_lent_woods_horizon) and is_instance_valid(_adopted_town) and _adopted_town._visuals.get_node_or_null(Ep2WoodsHorizon.NAME) == null:
		_lent_woods_horizon.reparent(_adopted_town._visuals, false)
		_lent_woods_horizon.position=Vector3.ZERO
	_lent_woods_horizon=null
	if is_instance_valid(_hidden_rock_copy): _hidden_rock_copy.show()
	_hidden_rock_copy=null
	if is_instance_valid(_hidden_trail_mesas): _hidden_trail_mesas.show()
	_hidden_trail_mesas=null
	if is_instance_valid(_hidden_town_floor): _hidden_town_floor.show()
	_hidden_town_floor=null
	if is_instance_valid(_adopted_town):
		Ep2LakeRoad.show_branch(_adopted_town._visuals, true)   # the town has no copy of the road room: it draws the branch again
		_adopted_town._visuals.reparent(_adopted_town)
		_adopted_town._visuals.position=Vector3.ZERO
		if is_instance_valid(_adopted_town._town_audio) and _adopted_town._town_audio.get_parent()==_adopted_town._visuals:
			_adopted_town._town_audio.reparent(_adopted_town)
		_adopted_town=null
	if _road_survey != null: _road_survey.show()

## The part of the ride's light blend by which the desert's glow and colour grade have faded out.
const GRADE_OFF_AT := 0.6

const OPEN_TRAIL_SHADOWS := 120.0         # m: out of sight of the yard's trees nothing throws a shadow worth drawing beyond this

func _blend_lake_light() -> void:
	var out_here: float=lerpf(Ep2SunShadows.RANGE,OPEN_TRAIL_SHADOWS,smoothstep(0.0,60.0,_route_s))
	_sun.directional_shadow_max_distance=out_here
	if not is_instance_valid(_lake_reference) or _desert_env==null:return
	var blend: float=smoothstep(200.0,_route_total,_route_s)
	var env: Environment=_env_node.environment
	var target: Environment=_lake_reference._env_node.environment
	for prop in ["ambient_light_color","fog_light_color"]:
		env.set(prop,(_desert_env.get(prop) as Color).lerp(target.get(prop),blend))
	for prop in ["ambient_light_energy","fog_density","fog_sun_scatter","fog_sky_affect"]:
		env.set(prop,lerpf(float(_desert_env.get(prop)),float(target.get(prop)),blend))
	var early: float=clampf(blend/GRADE_OFF_AT,0.0,1.0)
	var glow_to: float=float(target.glow_intensity) if target.glow_enabled else 0.0
	env.glow_intensity=lerpf(float(_desert_env.glow_intensity),glow_to,early)
	for prop in ["adjustment_saturation","adjustment_contrast","adjustment_brightness"]:
		env.set(prop,lerpf(float(_desert_env.get(prop)),float(target.get(prop)) if target.adjustment_enabled else 1.0,early))
	env.tonemap_white=lerpf(float(_desert_env.tonemap_white),float(target.tonemap_white),early)
	env.glow_enabled=_desert_env.glow_enabled and (target.glow_enabled or blend<GRADE_OFF_AT)
	env.adjustment_enabled=true
	env.tonemap_exposure=lerpf(float(_desert_env.tonemap_exposure),float(target.tonemap_exposure),blend)
	if _vm != null: _vm.match_scene(env)
	var sky: ProceduralSkyMaterial=env.sky.sky_material
	var start: ProceduralSkyMaterial=_desert_env.sky.sky_material
	var finish: ProceduralSkyMaterial=target.sky.sky_material
	for prop in ["sky_top_color","sky_horizon_color","ground_horizon_color","ground_bottom_color"]:
		sky.set(prop,(start.get(prop) as Color).lerp(finish.get(prop),blend))
	sky.sky_energy_multiplier=lerpf(start.sky_energy_multiplier,finish.sky_energy_multiplier,blend)
	sky.sun_angle_max=lerpf(start.sun_angle_max,finish.sun_angle_max,blend)
	var target_basis: Basis=lake_transform().basis*_lake_reference._sun.basis
	_sun.basis=Basis.from_euler(Vector3(deg_to_rad(-16),deg_to_rad(160),0)).slerp(target_basis,blend)
	_sun.light_color=Color(1,.80,.56).lerp(_lake_reference._sun.light_color,blend)
	_sun.light_energy=lerpf(2.3,_lake_reference._sun.light_energy,blend)
	_sun.directional_shadow_max_distance=lerpf(out_here,_lake_reference._sun.directional_shadow_max_distance,blend)

## Their model and recordings, one a slice, ahead of the flock.
func _warm_vultures() -> void:
	await Ep2VultureMesh.ready_ahead()
	for path in [Ep2TrailVultures.WINGS, Ep2TrailVultures.CRY]:
		await Ep2Slice.warm(path)

func _build_vultures() -> void:
	var flock := Ep2TrailVultures.new()
	flock.name="CirclingVultures"
	_visuals.add_child(flock)
	flock.position = _route_sample(160.0)[0]
	_vultures = flock
	_carrion = Ep2CarrionVultures.new()
	_carrion.name = "CarrionVultures"
	_visuals.add_child(_carrion)
