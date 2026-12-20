class_name LakeTrailChamber
extends Ep2Interlude
## THE RIDE TO LOGAN'S LAKE (founder lock 2026-10-27). Dude's horse is transport, not a protocol: Lil Blunt waters it at
## Logan's Lake before Logan teaches him about liquidity and the day-88 river shipment. The room is one continuous first-person
## trail: desert, two bandit ambushes, a chasing rider, then trees and the glint of the lake. The lake room is built behind this
## one from the first moment of the ride, and the arrival waits for that build rather than freezing at the cut.
##
## Mounted: W/S ride forward/back relative to the view, A/D choose a lane inside +/-2.2 m, and the mouse looks
## freely through 360 degrees. Bandits always rise, draw, bark and show a gun glint for 0.8-1.2 seconds before firing.
## Three hearts belong to Lil Blunt; the horse has three separate wounds. Losing the horse is a playable UNHORSE event, not a game
## over: the camera stumbles down and rolls, then the trail continues on foot. Losing all hearts restores the whole attempt.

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
## ...or, wherever the departure bounds would stop him, within this far of the road: the bound is the trail's way in, never a wall
## (founder 2026-11-03 "an invisible wall prevents the horse from moving forward": the old 2 m capture let a rider on the road's edge
## ride into the z = -80 bound and stop dead).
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
const HORSE_CLIP_SPEED := 1.9          # ground metres per second represented by horse_walk at speed_scale 1
const HEALTH_MAX := 3
const HORSE_HP_MAX := 3
const SHOT_RANGE := 54.0
const AMBUSH_AHEAD := 48.0
const AMBUSH_BEHIND := 14.0
const RIDER_START_S := 215.0
const RIDER_END_S := 294.0
## FIX THE SHIT 2 G10 (founder 2026-12-09: "We need more men appearing on horses. Why would there only be one"): Hammer's riders, each
## released at `start` on the route, chasing `lag` m behind Lil Blunt in the lane `side` m off the trail's centre, outrun at `end`.
## Two in each ambush; the first chaser (RIDER_START_S..RIDER_END_S) stays LAST in the list (tests read it as "the chasing rider").
## None is out while the stampede can run (STAMPEDE_S .. RIDER_START_S - 20).
const RIDER_SPECS: Array = [
	{"start": 200.0, "end": 262.0, "side": -1.55, "lag": 13.0, "ambush": 0},
	{"start": 318.0, "end": 400.0, "side": 1.55, "lag": 9.0, "ambush": 1},
	{"start": 340.0, "end": 466.0, "side": -1.55, "lag": 14.0, "ambush": 1},
	{"start": RIDER_START_S, "end": RIDER_END_S, "side": 1.55, "lag": 8.5, "ambush": 0},
]
const UNHORSE_SECONDS := 1.4
## The last metres are one motion (founder 2026-11-07; was an 8 s stop, then a cut): over SHORE_RUN m he eases to a walk and slides off.
const SHORE_RUN := 7.0
const DISMOUNT_SIDE := 1.3                     # the lake room expects the horse 1.3 m to his left (LogansLakeChamber._on_setup)
## Water clarity by metres from Logan: dusty far out, clear inside CLEAR_NEAR (the whole lake room), so the hand-over draws it the same.
const CLEAR_NEAR := 40.0
const CLEAR_FAR := 240.0
const LAKE_REVEAL_DISTANCE := 130.0     # founder 2026-11-01: a longer, readable shore approach (was 80 m)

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
const BANDIT_BARKS: Array = ["jh_bandit_1", "jh_bandit_2", "jh_bandit_3"]
## TWO KINDS OF AMBUSHER (founder 2026-11-01: "some of the bandits actually run towards Lil Blunt while some hide behind the rocks").
## Holdouts stay crouched below their rock's crest and only rise to telegraph and fire. Rushers break cover when he comes in range and
## run at him across the open ground, stopping at the trail's edge or a few metres short of him, then fight standing in the open.
## Both keep the full rise / Draw / glint tell before every shot - nothing fires from stealth.
const RUSHER_SLOTS: Array = [1, 3]           # bandit index % 5 in these slots is a rusher (7 of the 18)
const RUSH_SPEED := 4.6
const RUSH_STANDOFF := 7.0
const RUSH_TRAIL_EDGE := 2.8
const RUSH_MAX_SECONDS := 6.0
const HOLDOUT_HIDE := 0.78                   # crouch depth: the head stays below the 1.1 m rock crest
## The chasing rider SITS the saddle (founder: mounted bandits "are actually standing on the horse. They need to be riding"): a rigged
## townsman with the ranch's solved RanchRide pose (Ep2RanchPose, the same seat Dude rides), hips placed on the saddle.
const RIDER_MODELS: Array = ["res://src/episode2/extras/people/townsman_rancher.glb", "res://src/episode2/assets/town/stable_assistant.glb"]
const RIDER_HIP_LIFT := 0.1
const LB_LINES: Dictionary = {
	"trail_lb_start": "Logan's Lake first. Dude's horse needs water in this heat.",
	"trail_lb_ambush": "Hammer's men on the ridge! Keep moving.",
	"trail_lb_unhorse": "She's down! Easy, girl... I'll finish this on foot.",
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
var auction_fork_open: bool = false
var _fork_prebuild_asked: bool = false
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
## THE BUFFALO STAMPEDE (Ep2Stampede, founder 2026-11-01 "Guns Buff" §5): once per save, between the first ambush and the chasing rider.
const STAMPEDE_S := 165.0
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

func _build_steps() -> Array:
	return [_step_light, _step_path, _step_ground, _step_trail, _step_desert, _step_lake, _step_horse, _step_departure_yard, _step_departure_space, _step_departure_crowd, _step_bandits, _build_vultures, _step_warm_music]


## The ride song (2.5 MB) is read here, in a budgeted build step, not in the frame he swings into the saddle: that read used to land in
## the hand-over frame on top of the swap (founder 2026-11-01: the music "is not smooth ... a glitch" when mounting).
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
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 85.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS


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
	var survey: Dictionary = Ep2GoldTown.build(parent, true, false)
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


## G7 (founder 2026-12-09: "when he mounts the fucking horse changes to a brown horse"). The trail is prebuilt while he is in town, so its
## horse was coated from Ep2HorseCoat.ridden's default ("brown") before he had mounted anything, and nothing put his pick on it when the
## hand-off came. Now the hand-off's coat and index are applied here, on the mount frame, to the horse under him and to the yard copy.
func _ride_handoff_horse() -> void:
	if handoff.has("horse_coat"):
		Ep2HorseCoat.ridden = str(handoff["horse_coat"])
	if _horse != null:
		Ep2HorseCoat.apply(_horse, Ep2HorseCoat.ridden)
	if handoff.has("horse_index"):
		_mark_ridden_in_copy(int(handoff["horse_index"]))


## The town crowd behind the departure is its own two steps (graph, people), not part of the town step (founder 2026-11-01: no stalls).
var _departure_survey: Dictionary = {}
var _departure_parent: Node3D = null
func _step_departure_space() -> void:
	_return_crowd = Ep2TownPeople.new()
	_return_crowd.configure_space(_departure_survey)


func _step_departure_crowd() -> void:
	if _return_crowd != null and _departure_parent != null:
		_return_crowd.build(_departure_parent)

## The trail's own floor. Founder 2026-11-22 (images 1 and 3, "sand on the green trail", asked again): the town rides along with him
## (adopt_departure reparents its _visuals), and its 1400 x 1300 m DesertFloor sat at the SAME height as this floor and reached to trail
## z -430, beside the lake. Where this floor greens toward the lake the two z-fought, and inside the lake rect (where this floor and the
## ecotone discard for the lake's own ground) the town's sand showed whole. The town's floor is now hidden while it rides here, so this
## floor covers the town's whole extent too: x -710..890, z -810..890 (the town's floor: x -687..713, z -430..870 in this frame).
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
	_road_survey=Ep2LakeRoad.build(_visuals)

	var ecotone := ShaderMaterial.new()
	_ecotone_material=ecotone
	ecotone.shader=load("res://src/episode2/art/trail_ecotone.gdshader")
	ecotone.set_shader_parameter("lake_inverse",lake_transform().affine_inverse())
	ecotone.set_shader_parameter("sand",load("res://src/episode2/assets/town/tex_desert.jpg"))
	ecotone.set_shader_parameter("forest",load(Ep2LakeLandscape.FLOOR))
	var field: MeshInstance3D = _ribbon(_route_pts,190.0,ecotone,0.006)
	field.name="GradualGrassApproach"
	ecotone.set_shader_parameter("node_to_trail",Projection(field.transform))          # L5: the lake test in the trail's own frame
	_build_lake_signpost()


## A trail sign well before the shore (founder 2026-11-01: "we cant anticipate that Logan is in the distance"): it names the lake and
## Logan's camp and points at the smoke column the lake room raises beside his landing.
const SIGNPOST_BEFORE_END := 175.0
func _build_lake_signpost() -> void:
	var sample: Array = _route_sample(_route_total - SIGNPOST_BEFORE_END)
	var yaw: float = float(sample[1])
	var right := Vector3(-cos(yaw), 0.0, sin(yaw))
	var root := Node3D.new()
	root.name = "LogansLakeSignpost"
	_visuals.add_child(root)
	root.position = (sample[0] as Vector3) - right * 3.4
	root.rotation.y = yaw + PI            # the board faces the oncoming rider
	var wood: Material = _plain(Color(0.42, 0.27, 0.14), 0.9)
	# founder 2026-11-22 ("the words are floating in mid air"): the post stands in the ground behind the boards and the words are painted
	# on the boards (Ep2Signpost), fitted inside them; they used to run past the planks' ends.
	_box(Vector3(0.16, 2.9, 0.16), Vector3(0, 1.15, -0.13), wood, root)
	Ep2Signpost.board(root, Vector3(2.5, 0.62, 0.1), Vector3(0, 2.05, 0), wood, "LOGAN'S LAKE", Color(0.97, 0.84, 0.56))   # root +Z faces the rider
	Ep2Signpost.board(root, Vector3(1.9, 0.42, 0.1), Vector3(0.18, 1.42, 0), wood, "LOGAN'S CAMP AHEAD", Color(0.97, 0.84, 0.56))


func _step_desert() -> void:
	var meshes: Array = Ep2GoldTown.desert_meshes()
	var branch: Array = []
	for q in Ep2LakeRoad.branch_points(): branch.append(Vector2(q.x, q.z))     # C7: the auction fork's branch stays clear too
	Ep2GoldTown.build_desert(_visuals, TRAIL_POINTS, -650.0, 300.0, meshes[0], meshes[1],
		Ep2GoldTown.scrub_mat(), Ep2GoldTown.desert_rock_mat(), 365.0, [branch])


func _step_lake() -> void:
	# Use the lake's authored firs on the approach, rather than primitive tree stand-ins.
	if not Ep2Extras.has(Ep2LakeLandscape.KIT): return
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
		if Ep2LakeRoad.branch_dist(at)<8.0:continue      # C7: no tree stands on the auction fork's road
		var local: Vector3=lake_transform().affine_inverse()*at
		if local.x>=-130 and local.x<=170 and local.z>=-100 and local.z<=210:
			at.y=Ep2LakeLandform.terrain_height(local.x,local.z)
		placements.append(Transform3D(Basis(Vector3.UP,float(i)*2.4).scaled(Vector3.ONE*(0.55+progress*.55)),at))
	for piece in ["Wood","Needles"]:
		var template: MeshInstance3D=kit.find_child("FirA_"+piece,true,false)
		landscape._instances(_visuals,template.mesh,placements,landscape._bark() if piece=="Wood" else landscape._foliage(Ep2LakeLandscape.BRANCH,12.0,.1),"ApproachFir_"+piece)
	kit.free()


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
	_horse = _horse_instance(_visuals)
	_horse.name = "DudesHorse"
	Ep2HorseCoat.ridden = str(handoff.get("horse_coat", Ep2HorseCoat.ridden))     # the horse Lil Blunt picked at Dude's yard
	Ep2HorseCoat.apply(_horse, Ep2HorseCoat.ridden)
	_horse_anim = _find_horse_anim(_horse)
	# Founder 2026-11-17: no saddle. Ridden bareback, the horse reads the same on the trail, at the water and on the road.
	_set_horse_clip("horse_stand", 1.0)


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
		_set_horse_clip("horse_walk", clampf(_speed / HORSE_CLIP_SPEED, 0.4, 3.8))      # walking on to the water as he slides off
	elif _mounted:
		var pace: float = Vector2(_speed, _side_speed).length()
		_set_horse_clip("horse_walk", clampf(pace / HORSE_CLIP_SPEED, 0.1, 3.8)) if pace > 0.05 else _set_horse_clip("horse_stand", 1.0)
	else:
		_set_horse_clip("horse_stand", 1.0)


# --- bandits and their cover -----------------------------------------------------------------------------------------

func _step_bandits() -> void:
	_ride_rock_solids.clear()
	_build_ambush_cover()
	_spawn_bandits()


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
		# FIX THE SHIT 2 G10 (2026-12-09): the rock lies ACROSS his front (long axis side to side, 0.8 m deep), so its back face stays
		# ~0.35 m in front of him. Spun at i * 1.17 rad, its 1.65-2.0 m long axis ran back through him: he was drawn half inside the
		# stone and, with rock now stopping rounds (Ep2ShotLine), could not be hit from any side.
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
	_bandits.clear()
	_bandits_root = Node3D.new()
	_bandits_root.name = "TrailBandits"
	_visuals.add_child(_bandits_root)
	for i in BANDIT_SPECS.size():
		var spec: Dictionary = BANDIT_SPECS[i]
		var sample: Array = _route_sample(float(spec["s"]))
		var yaw: float = float(sample[1])
		var right := Vector3(-cos(yaw), 0.0, sin(yaw))
		var home: Vector3 = (sample[0] as Vector3) + right * float(spec["lat"])
		home.y = 0.42 if i % 3 == 2 else 0.0
		var root := Node3D.new()
		root.name = "Ambusher%d" % i
		_bandits_root.add_child(root)
		var role: String = "rush" if RUSHER_SLOTS.has(i % 5) else "hold"
		root.position = home + Vector3(0.0, -HOLDOUT_HIDE, 0.0)
		var height: float = 1.74 + float(i % 3) * 0.055
		# P3-C: the zone's loadout table says which men carry the 1886 (two-handed Hammer riflemen) and which the Borchardt
		var gun_id: String = Ep2HammerLoadout.gun_for(Ep2HammerLoadout.LAKE_TRAIL, i)
		if gun_id == Ep2ArmoryState.WIN and not Ep2HammerLoadout.rifle_available():
			gun_id = BANDIT_GUN
		var parts: Dictionary = _make_bandit(root, height, BANDIT_TINTS[i % BANDIT_TINTS.size()], gun_id)
		var folk: Ep2TownFolk = parts["folk"]
		folk.face_yaw(atan2((sample[0] as Vector3).x - home.x, (sample[0] as Vector3).z - home.z))
		_bandits.append({"root": root, "home": home, "s": float(spec["s"]), "ambush": int(spec["ambush"]),
			"state": "cover", "cool": 0.25 + float(i % 3) * 0.42, "tell": 0.0, "tell_need": 1.0,
			"last_tell": 0.0, "shots": 0, "rider": false, "released": true, "chase_s": 0.0,
			"horse_anim": null, "height": height, "folk": folk, "gun": parts["gun"], "glint": parts["glint"],
			"accents": parts["accents"], "role": role, "exposed": false, "rush_t": 0.0, "gun_id": gun_id})
	for spec in RIDER_SPECS:
		_spawn_rider(spec)


func _make_bandit(root: Node3D, height: float, tint: Color, gun_id: String = BANDIT_GUN) -> Dictionary:
	if gun_id == Ep2ArmoryState.WIN:
		return _make_rifleman(root, height, tint)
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


## A Hammer rifleman (P3-C): the founder's two-handed rifleman, Idle = low ready behind his rock, Draw = aimed; his own red hatband is
## the Hammer mark. "gun" is an empty marker (the rifle is in his hands); the glint sits on his rifle's muzzle.
func _make_rifleman(root: Node3D, height: float, tint: Color) -> Dictionary:
	var folk := Ep2TownFolk.new()
	root.add_child(folk)
	folk.setup(Ep2HammerLoadout.RIFLEMAN_MODEL, height, Color(0.22, 0.16, 0.11), false)
	folk.set_pose("idle")
	if folk.model != null:
		var shade: Color = Color(1, 1, 1).lerp(tint, 0.18)
		for mi in folk.model.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			for k in (mesh.get_surface_count() if mesh != null else 0):
				var m := mesh.surface_get_material(k) as StandardMaterial3D
				if m != null:
					var own := m.duplicate() as StandardMaterial3D
					own.albedo_color = own.albedo_color * shade
					(mi as MeshInstance3D).set_surface_override_material(k, own)
	var gun := Node3D.new()
	gun.name = "BanditRifle"
	folk.add_child(gun)
	gun.visible = false
	var glint := _sphere(0.055, Ep2HammerLoadout.muzzle_local(height), _glow(Color(1.0, 0.91, 0.60), 5.0), folk)
	glint.name = "TelegraphGlint"
	glint.visible = false
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return {"folk": folk, "gun": gun, "glint": glint, "accents": []}


## Hammer's men carry the town-draw stranger's gun, the Borchardt C93 since 2026-11-02 (Colt kit stand-in without the extras); it drops when he dies.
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
	# a horse like any other (founder 2026-11-05 wildlife combat): rounds land in it instead of passing through
	Ep2CreatureHealth.attach(horse, Ep2ArmoryState.HORSE_WOUNDS_MAX - 1)
	var anim: AnimationPlayer = _find_horse_anim(horse)
	var height: float = 1.86
	var parts: Dictionary = _make_rider(root, Color(0.24, 0.035, 0.025))
	if parts.is_empty():
		parts = _make_bandit(root, height, Color(0.24, 0.035, 0.025))
		parts["seat_y"] = SADDLE_HEIGHT
	var folk: Ep2TownFolk = parts["folk"]
	folk.position.y = float(parts["seat_y"])
	if bool(parts.get("seated", false)):
		height = 1.0          # seated: saddle to the crown of his hat is the target, not a standing man
	_bandits.append({"root": root, "home": Vector3.ZERO, "s": 0.0, "ambush": 2, "state": "cover",
		"cool": 0.5, "tell": 0.0, "tell_need": 1.0, "last_tell": 0.0, "shots": 0, "rider": true,
		"released": false, "chase_s": 0.0, "horse_anim": anim, "horse": horse, "height": height, "folk": folk,
		"gun": parts["gun"], "glint": parts["glint"], "accents": parts["accents"], "role": "ride",
		"exposed": true, "rush_t": 0.0, "seat_y": float(parts["seat_y"]), "seated": bool(parts.get("seated", false)), "spec": spec})


## A rigged rider in the RanchRide pose with his hips on the saddle, or {} when no rigged townsman is in the build.
func _make_rider(root: Node3D, tint: Color) -> Dictionary:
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
	folk.hold_clip(Ep2RanchPose.RIDE)
	ap.seek(0.0, true)
	# Sit him: the hips (measured in the solved pose) land just above the saddle board, over its centre.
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
	var accent_mat: StandardMaterial3D = _plain(tint, 0.9)
	var accents: Array = []
	accents.append(_box(Vector3(0.30, 0.13, 0.045), hip_local + Vector3(0.0, 0.42, 0.13), accent_mat, folk))   # bandana
	var gun := Node3D.new()
	gun.name = "BanditRevolver"
	folk.add_child(gun)
	_arm_bandit(gun)
	gun.position = hip_local + Vector3(0.24, 0.42, 0.38)       # gun hand out over the horse's shoulder
	gun.visible = false
	var glint := _sphere(0.055, Vector3(0.0, 0.0, 0.23), _glow(Color(1.0, 0.91, 0.60), 5.0), gun)
	glint.name = "TelegraphGlint"
	glint.visible = false
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return {"folk": folk, "gun": gun, "glint": glint, "accents": accents, "seat_y": seat_y, "seated": true}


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
		folk.play_clip(Ep2RanchPose.RIDE)
	else:
		folk.set_pose("idle")


func _tick_bandits(delta: float) -> void:
	var telegraphs: int = 0
	for i in _bandits.size():
		if str((_bandits[i] as Dictionary)["state"]) == "telegraph":
			telegraphs += 1
	for i in _bandits.size():
		var b: Dictionary = _bandits[i]
		var root: Node3D = b["root"]
		var folk: Ep2TownFolk = b["folk"]
		if str(b["state"]) == "dead":
			folk.step(delta)
			if bool(b["rider"]):
				# shot out of the saddle: he slides off the horse's side to the ground
				folk.position.y = move_toward(folk.position.y, 0.0, delta * 2.6)
				folk.position.x = move_toward(folk.position.x, 1.1, delta * 1.6)
			continue
		var rider: bool = bool(b["rider"])
		var active: bool = false
		if rider:
			active = _tick_rider(b, delta)
		else:
			var spec_s: float = float(b["s"])
			if _route_s > spec_s + AMBUSH_BEHIND:
				_outrun_bandit(b)
			active = str(b["state"]) != "outrun" and _route_s > spec_s - AMBUSH_AHEAD and _route_s <= spec_s + AMBUSH_BEHIND
		if not active:
			if str(b["state"]) == "telegraph":
				_cancel_telegraph(b)
			folk.step(delta)
			if rider:
				folk.position.y = float(b["seat_y"])
			continue
		if str(b["state"]) == "rush":
			if _tick_rush(i, delta, telegraphs < 2):
				telegraphs += 1
			continue
		if str(b["state"]) == "cover" and str(b.get("role", "")) == "rush" and not bool(b["exposed"]) \
				and _bandit_world_position(b).distance_to(_player_pos) <= SHOT_RANGE:
			_begin_rush(b)
			continue
		_bandit_face_player(b)
		var distance: float = _bandit_world_position(b).distance_to(_player_pos)
		var state: String = str(b["state"])
		if state != "telegraph":
			b["cool"] = maxf(0.0, float(b["cool"]) - delta)
		if state == "telegraph":
			b["tell"] = float(b["tell"]) + delta
			var tell: float = float(b["tell"])
			if not rider and not bool(b["exposed"]):
				var home: Vector3 = b["home"]
				var rise: float = clampf(tell / 0.28, 0.0, 1.0)
				root.position.y = home.y - HOLDOUT_HIDE * (1.0 - rise)
			var glint: MeshInstance3D = b["glint"]
			glint.scale = Vector3.ONE * (1.0 + 0.35 * sin(tell * 25.0))
			if tell >= float(b["tell_need"]):
				if distance <= SHOT_RANGE + 4.0:
					_fire_bandit(i)
				else:
					_cancel_telegraph(b)
				if bool(b.get("resume_approach", false)):
					b["resume_approach"] = false
					b["state"] = "rush"
		elif float(b["cool"]) <= 0.0 and distance <= SHOT_RANGE and telegraphs < 2:
			_begin_telegraph(i)
			telegraphs += 1
		folk.step(delta)
		if rider:
			folk.position.y = float(b["seat_y"])


## A rusher leaves his rock: he stands, draws nothing yet, and runs at Lil Blunt.
func _begin_rush(b: Dictionary) -> void:
	b["state"] = "rush"
	b["exposed"] = true
	b["rush_t"] = 0.0
	b["resume_approach"] = false
	var root: Node3D = b["root"]
	var home: Vector3 = b["home"]
	root.position.y = home.y
	_bandit_rest(b)


## The approach can include a brief plant-and-fire beat rather than a silent
## sprint. It uses the same visible warning and shared scene budget as the holdouts.
func _tick_rush(index: int, delta: float, can_telegraph: bool) -> bool:
	var b: Dictionary = _bandits[index]
	var folk: Ep2TownFolk = b["folk"]
	b["rush_t"] = float(b["rush_t"]) + delta
	b["cool"] = maxf(0.0, float(b["cool"]) - delta)
	var at: Vector3 = _bandit_world_position(b)
	var to: Vector3 = _player_pos - at
	to.y = 0.0
	# his distance from the trail's centre line, measured where his ambush sits on it (not where Lil Blunt is)
	var sample: Array = _route_sample(float(b["s"]))
	var yaw: float = float(sample[1])
	var right := Vector3(-cos(yaw), 0.0, sin(yaw))
	var lateral: float = absf((at - (sample[0] as Vector3)).dot(right))
	if to.length() <= RUSH_STANDOFF or lateral <= RUSH_TRAIL_EDGE or float(b["rush_t"]) >= RUSH_MAX_SECONDS:
		folk.stop()
		b["state"] = "cover"
		b["cool"] = minf(float(b["cool"]), 0.35)
		_bandit_face_player(b)
		folk.step(delta)
		return false
	if can_telegraph and float(b["rush_t"]) >= 0.55 and float(b["cool"]) <= 0.0 and to.length() <= SHOT_RANGE:
		folk.stop()
		_bandit_face_player(b)
		_begin_telegraph(index)
		b["resume_approach"] = true
		folk.step(delta)
		return true
	folk.walk_to(folk.position + to.normalized() * 2.0, RUSH_SPEED)
	folk.step(delta)
	return false


func _tick_rider(b: Dictionary, delta: float) -> bool:
	var root: Node3D = b["root"]
	var spec: Dictionary = b.get("spec", {})
	var lag: float = float(spec.get("lag", 8.5))
	if not bool(b["released"]):
		if _route_s < float(spec.get("start", RIDER_START_S)):
			return false
		b["released"] = true
		b["chase_s"] = maxf(0.0, _route_s - lag - 11.5)
		root.visible = true
	if _route_s >= float(spec.get("end", RIDER_END_S)):
		_outrun_bandit(b)
		return false
	if str(b["state"]) == "outrun":
		return false
	var chase_speed: float = maxf(6.4, _speed + 0.45)
	b["chase_s"] = minf(_route_s - lag, float(b["chase_s"]) + chase_speed * delta)
	var sample: Array = _route_sample(float(b["chase_s"]))
	var yaw: float = float(sample[1])
	var right := Vector3(-cos(yaw), 0.0, sin(yaw))
	root.position = (sample[0] as Vector3) + right * float(spec.get("side", 1.55))
	root.rotation.y = yaw
	b["home"] = root.position
	var anim: AnimationPlayer = b["horse_anim"] as AnimationPlayer
	if anim != null:
		if anim.current_animation != "horse_walk" or not anim.is_playing():
			anim.play("horse_walk", 0.15)
		anim.speed_scale = chase_speed / HORSE_CLIP_SPEED
	return true


func _outrun_bandit(b: Dictionary) -> void:
	if str(b["state"]) == "dead":
		return
	_cancel_telegraph(b)
	b["state"] = "outrun"
	var root: Node3D = b["root"]
	if not bool(b["rider"]):
		var home: Vector3 = b["home"]
		root.position = home


func _begin_telegraph(index: int) -> void:
	var b: Dictionary = _bandits[index]
	var folk: Ep2TownFolk = b["folk"]
	b["state"] = "telegraph"
	b["tell"] = 0.0
	b["tell_need"] = _rng.randf_range(0.85, 1.2)
	folk.set_pose("draw")
	(b["gun"] as Node3D).visible = true
	var glint: MeshInstance3D = b["glint"]
	glint.visible = true
	glint.scale = Vector3.ONE
	_bandit_bark(index)


func _cancel_telegraph(b: Dictionary) -> void:
	if str(b["state"]) == "telegraph":
		b["state"] = "cover"
		b["cool"] = maxf(float(b["cool"]), 0.45)
	(b["gun"] as Node3D).visible = false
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
	(b["gun"] as Node3D).visible = false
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
		_hurt_horse()
	else:
		_hurt_player(muzzle, "bullet")


func _bandit_face_player(b: Dictionary) -> void:
	var folk: Ep2TownFolk = b["folk"]
	var at: Vector3 = _bandit_world_position(b)
	folk.face_yaw(atan2(_player_pos.x - at.x, _player_pos.z - at.z))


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
	_armory_snapshot = armory.snapshot()
	_checkpoint_take(Ep2DrawMusic.TRACK)     # the purse and tallies at the trail start, and the trail's own song
	_beat = Beat.RIDE
	_health = HEALTH_MAX
	_horse_hp = HORSE_HP_MAX - armory.horse_wounds   # a horse shot earlier is still shot (a saved run, a later ride)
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
	# Founder 2026-11-29 ("the horse snaps ~180 degrees on mount"): he swings up onto the horse as it stands at Dude's rail, so the
	# ride starts from THAT horse's heading (it faces the yard; the road leaves the other way). It turns only when he rides it.
	var rail_yaw: float = mount_yaw()
	_travel_yaw = rail_yaw
	_previous_travel_yaw = rail_yaw
	_speed = 0.0
	# the gaze he mounted with, whole (founder 2026-11-01: the old +-0.65 rad clamp swung his view round to the road the moment the
	# trail took over - "forces the player to turn around"). Free look is the trail's normal state while riding.
	_apply_handoff_gaze(_travel_yaw, -0.075, PI)
	_clamp_look()
	_player_yaw = _travel_yaw
	if _hud != null:
		_hud.objective = "Ride to Logan's Lake — or turn back to town. W/S ride, A/D steer; mouse looks freely." if TouchUi.keys_shown() else "Ride to Logan's Lake — or turn back to town."
		_hud.show_health = true
	if _vm != null:
		_vm.set_world_shadows(false)
		_vm.set_own_light(WoodsQuadChamber.VM_KEY_ENERGY, _sun)
	var from_lake_end: bool = bool(handoff.get("lake_end", false))
	_lake_in_world = from_lake_end
	if not from_lake_end:
		_say_trail_line("trail_lb_start")
		# The next room starts building now, not when the horse reaches the shore.
		prebuild_requested.emit("logans_lake")
	if from_lake_end:
		# (the lake he walked out of is already in the world: nothing to build behind him, no "setting out" line; the fork builds the road)
		# New Fixes C7: built fresh for a run loaded at the lake (no trail in the world yet) and walked into from the shore - he starts at
		# the trail's lake end, as a ridden return from the lake does (world_routes.travel), and rides back down towards the fork.
		set_return_mounted(bool(handoff.get("lake_riding", false)))
		if handoff.has("ridge_from"): place_from_lake(handoff.ridge_from)
		else: _place_at_distance(_route_total - 2.0)
		# J13: he is riding AWAY from the lake - the ride-in's "Bandits!" line and objective (route_s >= 94) belong to the ride in, not to
		# the first frame at the shore; the lake's own objective carries on unchanged across the line.
		_first_ambush_said = true
		if _hud != null:
			_hud.objective = "Ride back down the trail · the auction road forks off it, signposted."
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
	# K7 (founder 2026-12-15: "the controls of the horse dont work well on the trail"). Before: the horse's direction came from where he
	# LOOKED (forward only while the view was within ~80 deg of the trail), so turning his head to shoot a man on the flank stopped the
	# horse dead, and A/D steered by the trail's right even with his back turned (inverted). Now the riding direction latches: it only
	# flips when he clearly looks back down the trail (past REVERSE_LOOK), side looks keep the horse going, and A/D always move toward
	# HIS right/left. The horse also eases sideways a little quicker than a man on foot.
	var facing: float = cos(_look_yaw - _travel_yaw)
	if facing < -REVERSE_LOOK:
		_ride_dir = -1.0
	elif facing > REVERSE_LOOK:
		_ride_dir = 1.0
	var direction: float = _ride_dir
	var bounds: Array = _lane_bounds()
	var side_rate: float = LANE_RATE_MOUNTED if _mounted else LANE_RATE
	# Use the latched direction for lateral input as well. A glance just past
	# 90 degrees must not reverse left and right halfway through a turn.
	var steer: float = _move_input.x * direction
	var old_lane: float = _lane
	var lane_wish: float = clampf(_lane + steer * side_rate * delta, float(bounds[0]), float(bounds[1]))
	if _lane < float(bounds[0]) or _lane > float(bounds[1]):
		lane_wish = move_toward(_lane, lane_wish, LANE_SETTLE * delta)
	var wanted: float = _move_input.y * direction * (MAX_RIDE_SPEED if _mounted else FOOT_SPEED)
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
	if station == _route_s and absf(_move_input.y) > 0.05:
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


func _move_departure_area(delta: float) -> void:
	# The ranch and town remain freely traversable in the saddle. Looking behind never
	# turns the horse unless the player actually asks it to move that way.
	var forward := Vector3(sin(_look_yaw),0,cos(_look_yaw))
	var right := Vector3(-cos(_look_yaw),0,sin(_look_yaw))
	var wish: Vector3 = forward * _move_input.y + right * _move_input.x
	var at_bound: bool = false
	var target_speed: float = (MAX_RIDE_SPEED if _mounted else FOOT_SPEED) * minf(1.0,wish.length())
	_speed = move_toward(absf(_speed),target_speed,6.0*delta)
	_moving = wish.length() > 0.05 and _speed > 0.05
	if _moving:
		var direction: Vector3 = wish.normalized()
		# A horse turns at a horse's pace and walks the way it faces (no snap to the stick, no sideways slide): pressing back turns
		# her round first. Founder 2026-11-29 (the mount snap).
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
	var rail_local: float = float(Ep2StableYard.HORSES[Ep2StableYard.RAIL][1])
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
	_in_departure_area = distance < 60.0
	_route_s = clampf(distance, 0.0, _route_total)
	_sync_route_pose(0.0)


## J13 (founder 2026-12-14, "we teleport"): out of the lake he goes on from exactly where he is - the lake position (lake frame) is put
## through lake_transform() and laid onto the trail's last stretch (distance along it + his lane), instead of a fixed 2 m from the end.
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

func _tick(delta: float) -> void:
	_tick_fork()
	_blend_lake_light()
	_clear_lake_water()
	if _route_s >= _route_total-LAKE_REVEAL_DISTANCE:
		# FOUNDER 2026-11-10 (horse music): this asked for a track EVERY FRAME, so a ride that crossed the lake boundary more than once
		# (reining back over it, a retry) restarted an eight-second blend on top of the one already running - heard as the music pumping
		# and jumping. Latched: one equal-power blend per stage, and the ride song is never re-triggered mid-blend.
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
		if GameManager.ep2_stampede_done or not _mounted or _ending or _unhorse_active or _route_s < STAMPEDE_S or _route_s > RIDER_START_S - 20.0:
			return
		_begin_stampede()
	_stampede.step(delta, _player_pos)
	if _camera != null:
		var shake: float = _stampede.ground_shake()
		_camera.v_offset = sin(_trail_time * 41.0) * 0.016 * shake * shake     # the ground itself, felt through the saddle


## The herd aims at where he WILL be if he keeps riding as he is: holding his pace runs him into it, so he must rein back, push on
## harder, or shoot (founder: "the option of shooting them or getting out the way").
func _begin_stampede() -> void:
	_stampede = Ep2Stampede.new()
	_stampede.name = "Stampede"
	_visuals.add_child(_stampede)
	var arrive: float = Ep2Stampede.TELEGRAPH + Ep2Stampede.START_DIST / Ep2Stampede.SPEED
	var ahead: float = clampf(_route_s + maxf(_speed, 2.5) * arrive, _route_s + 8.0, _route_total - 30.0)
	var sample: Array = _route_sample(ahead)
	var target: Vector3 = sample[0]
	var dir: Vector3 = Vector3(sin(float(sample[1])), 0.0, cos(float(sample[1])))
	_stampede.begin(target, dir, -1.0)          # out of the open desert (the pine line stands on the other side)
	_stampede.trampled.connect(_on_trampled)
	_stampede.bison_down.connect(func(at: Vector3) -> void:
		if _carrion != null:
			_carrion.add_body(at, 1.7))
	_stampede.finished.connect(func(_killed: int) -> void:
		GameManager.ep2_stampede_done = true
		AudioManager.duck_for_speech(0.6, STAMPEDE_MUSIC_DB))      # the herd is gone: bring the music back now, not on the clock
	# No toast, no objective, no banner: the rumble and the dust wall are the only warning (founder: a surprise).
	# The music steps back under the herd instead of cutting out. The duck carries its own timer, so even a herd that is torn down
	# mid-charge (a failed attempt, leaving the room) can never leave the music muted.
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
		_hurt_horse()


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
	# K8 (founder 2026-12-15: "If Lil Blunt arrives without the horse he mustnt stupidly tell it to drink!!!!!!"): what he says on
	# arrival is decided by what is under him - a sound horse is told to drink, a shot horse is soothed, and on foot he talks only
	# about walking in (Ep2WorldFacts-style: never a line about something that is not there).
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
	return _ending


## The lake this trail was walked out of, still parked in the world (Ep2WorldRoutes keeps visited rooms; the session root is our parent).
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
	# an arm's-length chop forgives aim a little: the crosshair first, then a small fan round it (founder 2026-11-22: "not effective")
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
	# G10 (founder 2026-12-09): a rock or ledge on the line takes the round before anything behind it. Nothing past it is hit.
	var solid_t: float = shot_line.first_solid(eye, direction, best_t)
	if solid_t < INF:
		best_t = solid_t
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
	if best < 0:
		if solid_t < INF:
			IMPACTS.hit(attempt_fx_root(), eye + direction * solid_t, -direction, "stone", 1.7 if _melee else 1.0)   # the rock takes it
			return
		_impact_ground(eye, direction, shot_reach(181.0), "dirt")     # nobody on the line: the trail takes the round
		return
	if best >= 0:
		var hit_folk: Ep2TownFolk = (_bandits[best] as Dictionary)["folk"]
		if _melee:
			# founder 2026-11-22: two landed pick swings put a man down; the first wounds him and spoils the shot he was lining up
			var bb: Dictionary = _bandits[best]
			bb["pick_hits"] = int(bb.get("pick_hits", 0)) + 1
			if int(bb["pick_hits"]) < Ep2ArmoryState.PICK_HITS_PERSON:
				_cancel_telegraph(bb)
				if _hud != null:
					_hud.hit_marker(false)
				_blood(eye + direction * best_t, direction, hit_folk.model if hit_folk.model != null else hit_folk)
				return
		_drop_bandit(best, true)
		if _hud != null:
			_hud.hit_marker(true)
		_blood(eye + direction * best_t, direction, hit_folk.model if hit_folk.model != null else hit_folk)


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
			_stampede.shoot(eye, dir, buffalo_gun)
			killed = _stampede.killed > before
		"mount":
			_wound_mount()
			killed = _horse_hp <= 0
			_blood(eye + dir * float(hit["t"]), dir, _horse)
		"bandit_horse":
			var bandit_horse: Node3D = hit["node"]
			var at: Vector3 = eye + dir * float(hit["t"])
			killed = Ep2CreatureHealth.of(bandit_horse).take_hit(2 if buffalo_gun else 1, at)
			_blood(at, dir, bandit_horse)
			if killed:
				_bandit_horse_down(bandit_horse, true)
		"town_horse":
			var horse: Node3D = hit["node"]
			var point: Vector3 = eye + dir * float(hit["t"])
			killed = Ep2CreatureHealth.of(horse).take_hit(1, point)
			_blood(point, dir, horse)
	if _hud != null:
		_hud.hit_marker(killed)


## The chasing rider's horse is shot down: it goes over on its side where it fell and stays there, and he is thrown with it.
func _bandit_horse_down(horse: Node3D, player_caused: bool = false) -> void:
	for i in _bandits.size():
		var b: Dictionary = _bandits[i]
		if b.get("horse", null) != horse:
			continue
		var anim: AnimationPlayer = b["horse_anim"] as AnimationPlayer
		if anim != null:
			anim.stop()
		Ep2CreatureHealth.topple(horse, horse.rotation.x, LogansLakeChamber.DEAD_ROLL, horse.position.y + LogansLakeChamber.DEAD_LYING_Y)
		_drop_bandit(i, player_caused)
		b["horse_down"] = true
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
	var anim: AnimationPlayer = b["horse_anim"] as AnimationPlayer
	var mount: Node3D = b.get("horse", null)
	var mount_alive: bool = mount == null or Ep2CreatureHealth.of(mount) == null or Ep2CreatureHealth.of(mount).is_alive()
	if anim != null and mount_alive and anim.has_animation("horse_stand"):
		anim.play("horse_stand", 0.2)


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
	# K7 (founder 2026-12-15: "we dont have to press E to collect the weapons. It must be a case of just walking past the weapons that
	# automatically lets you get them"): riding or walking past a fallen man's gun takes it - abreast of it (within PASS_ALONG along the
	# trail) and within PASS_REACH to the side. No key, no stop, no detour onto the rocks.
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


# --- K7: Hammer's men's horses are horses like his: lose yours, take theirs ------------------------------------------------------
## Founder 2026-12-15: "Hammer's men's horses should be mountable so that if Lil Blunt loses his horse he can still ride."
## A rider shot out of the saddle leaves his horse standing where he fell (_drop_bandit plays horse_stand). On foot, walking up to it
## shows "Mount" and [E] mounts it; walking into it on a phone (INTERACT) does the same. That horse is then THE horse: the one he rides
## on, waters at the lake and rides to the auction (one horse, one world) - Dude's horse stays lying where it went down.

## Index (into _bandits) of a dead rider whose living horse stands within reach of him on foot, else -1.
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
	Ep2HorseCoat.ridden = "brown"                   # Hammer's horses wear the plain brown coat: the lake and the road show the same horse
	if _hud != null:
		_hud.set_search_prompt("")
		_hud.toast("You take the outlaw's horse.", 1.8)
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
		_horse_hp = HORSE_HP_MAX
		armory.treat_horse()                        # a fresh, sound horse under him
		eye_height = MOUNTED_EYE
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


## `from` / `cause` drive his reaction (Ep2HitReaction, founder 2026-12-13); the damage rules are unchanged.
func _hurt_player(from: Vector3 = Vector3.INF, cause: String = "bullet") -> void:
	if _invuln > 0.0 or _failing or _resolved or debug_invulnerable:
		return
	_health = clampi(_health - 1, 0, HEALTH_MAX)
	_invuln = 1.15
	react_to_hit(cause, from)
	_sfx("damage")
	if _health <= 0 and _auto_bud_revive():
		_health = HEALTH_MAX
		_invuln = 2.0
		if _hud != null:
			_hud.health = _health
	elif _health <= 0:
		_fail()


func _hurt_horse() -> void:
	if not _mounted or _horse_hp <= 0 or _invuln > 0.0 or _failing or _resolved or debug_invulnerable:
		return
	_invuln = 0.8
	_wound_mount()


## One wound to the horse under him, from any source. The third puts it down and leaves him on foot.
func _wound_mount() -> void:
	if not _mounted or _horse_hp <= 0:
		return
	_horse_hp = maxi(0, _horse_hp - 1)
	armory.wound_horse()                             # it stays shot beyond this ride: the lake, the road back, the save
	if _hud != null:
		_hud.toast("HORSE WOUNDED - %d/3" % _horse_hp, 1.8)
	if _horse_hp == 0:
		_unhorse()


func _unhorse() -> void:
	if _unhorse_active or not _mounted:
		return
	_mounted = false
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
	_checkpoint_restore()                    # bandit bounties earned on the failed run are taken back (founder 2026-11-29)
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
	# K7: a retry starts on Dude's horse again; an outlaw horse he took goes with the failed attempt
	_taking_horse = -1
	if not _fallen_horses.is_empty():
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
			Ep2HorseCoat.ridden = str(handoff.get("horse_coat", "brown"))
	if _carrion != null:
		_carrion.clear()
	if _vultures != null:
		_vultures.reset_flock()
	if _stampede != null and is_instance_valid(_stampede) and not _stampede.done:
		_stampede.queue_free()            # a failed attempt meets the herd again; a passed herd never returns
		_stampede = null
	if _camera != null:
		_camera.v_offset = 0.0
	_rng.seed = 1886 + _attempt * 31
	_spawn_bandits()
	_health = HEALTH_MAX
	_horse_hp = HORSE_HP_MAX
	_mounted = true
	_horse_left = false
	_unhorse_active = false
	_unhorse_t = 0.0
	_unhorse_roll = 0.0
	_ending = false
	_end_t = 0.0
	_trail_time = 0.0
	_bandits_down = 0
	_first_ambush_said = false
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
	_set_horse_clip("horse_walk", _speed / HORSE_CLIP_SPEED)
	_place_at_distance(0.0)
	_speed = 0.0
	_look_pitch = -0.075
	_beat = Beat.RIDE
	beat_changed.emit(_beat)
	if _hud != null:
		_hud.objective = "Fresh horse, fresh attempt. Ride to Logan's Lake."
		_hud.fade_to(0.0, 0.8)
		_hud.toast("BACK AT THE TRAIL START", 2.0)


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
		_hud.speech(caption, Ep2Speech.pace(id, caption), Ep2Speech.voiced(id))   # heard, not subtitled (founder 2026-11-01)
	_speak(id)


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
	AudioManager.duck_for_speech(stream.get_length())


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


func _blood(at: Vector3, dir: Vector3, body: Node3D) -> void:
	# The shared restrained effect (Ep2BloodFx: a short spurt where the round lands and a stain on the body); loaded by path, so a
	# build without it simply shows none - never a large fallback splatter.
	if not ResourceLoader.exists(BLOOD_FX):
		return
	var fx: Script = load(BLOOD_FX) as Script
	if fx == null:
		return
	var spray: Variant = fx.call("spurt", _visuals, at, dir)
	if body != null:
		fx.call("stain", body, at, -dir.normalized())
	if spray is Node:
		_blood_marks.append([spray, 2.5])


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
	return auction_fork_open and absf(_route_s - Ep2LakeRoad.FORK_S) < FORK_REACH and not _in_departure_area


## True once he has steered out onto the branch (world_routes hands him to the road, or takes_fork() resolves onto it the first time).
func on_auction_fork() -> bool:
	return _at_fork() and _lane * _fork_side() > FORK_TAKE and has_player_control()


## The road builds behind the trail as he rides back towards the fork (the first time; after that it is a parked world room).
## Asked again every second while he is near (the session ignores a repeat, and a request made while another room's build is still being
## freed would otherwise be lost for good - a run loaded at the lake frees the road the lake built when it builds this trail).
var _fork_ask_t: float = 0.0
func _tick_fork() -> void:
	_fork_ask_t -= 1.0 / 30.0
	if auction_fork_open and _fork_ask_t <= 0.0 and _route_s < Ep2LakeRoad.FORK_S + 260.0:
		_fork_ask_t = 1.0
		_fork_prebuild_asked = true
		prebuild_requested.emit("auction_road")


## THE ROAD AHEAD from the fork (C7, as the lake used to show it): once the road room is built behind the trail its visuals are copied here
## where they stand in the world (the branch, the claim wagon, the auction grounds far off), one root child per frame.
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
		_visuals.add_child(_road_ahead)
	for child in visuals.get_children():
		if child.name in ["Desert", "LakeBehind", "DesertBeyond", "Player"] or _road_copied.has(child.get_instance_id()):
			continue
		var copy: Node = child.duplicate(0)            # visual hierarchy only; never run duplicated constructors
		copy.process_mode = Node.PROCESS_MODE_DISABLED
		_road_ahead.add_child(copy)
		_road_copied[child.get_instance_id()] = copy
		if child.name == "AuctionRoad":
			Ep2LakeRoad.show_branch(_visuals, false)     # the road room's own road now stands on the branch: one road (F9)
		break


## Back off the auction road onto the trail at the fork (world_routes, after travel()): on the branch's side of the lane where he came off
## the road, not at Dude's departure area where travel() puts a rider by default.
func from_auction_fork(p: Vector3) -> void:
	# J13 (one world): exactly where he stands, laid onto the trail around the fork - it used to snap him to the fork's centre line
	# (FORK_S, lane clamped to FORK_LANE): 4.85 m in one frame, measured (tests/ep2_world_is_one_place_test).
	_place_on_route(Vector3(p.x, 0.0, p.z), Ep2LakeRoad.FORK_S - 25.0, Ep2LakeRoad.FORK_S + 25.0)
	_in_departure_area = false


func take_fork() -> void:
	if _resolved or not _handoff_ok():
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


## Logan shot him: "you start all over from Dude on the horse" (founder 2026-11-04). The whole ride again from Dude's end of the trail, the horse
## patched up (Dude's care is what clears a wound), hearts full. The trail's own retry does exactly that.
func respawn_at_dude() -> void:
	_failing = false
	_resolved = false
	_retry_trail()
	if _hud != null:
		_hud.objective = "Dude patched you up and put you back on the horse. Ride to Logan's Lake, and leave Logan's back alone."
		_hud.toast("BACK AT DUDE'S", 2.0)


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
func preview_lake(room: Node3D) -> void:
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
		break # one new root per frame; late streamed children are not lost

## J13 (founder 2026-12-14, "the path is not visible ... Logan is standing when we turn around"): the REAL lake he rode out of stands
## at the trail's lake end, not a copy taken earlier and not nothing. Ep2SessionRoot / Ep2WorldRoutes lend its visuals here whenever this
## trail is the live room and the lake is parked (as the ridge and the auction road already do), so the shore, its path, the cabin, the
## horse he left drinking and Logan himself - sitting in his skiff, fishing, whatever the lake's own Ep2LoganSkiff says - are the very
## nodes he just saw. The approach copy (preview_lake) steps aside while the real one is here. One owner for Logan: the lake room.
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


## L5 (FIX THE SHIT 6, founder 2026-12-17, "the lake and the grass at Logan's lake is back to the sand"): while this trail's visuals
## stand behind him at the REAL lake (LogansLakeChamber.adopt_trail, K8) the lake's own ground is right there, so this floor and the
## grass approach step out of the lake's rect exactly as they do when a lake is drawn here. Restored when the visuals come home.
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
	# The saloon piano and the street chatter ride with the streets (founder 2026-11-01: the music/sound "is not smooth" on mounting):
	# they fade with distance as he rides out instead of stopping dead when the town is parked.
	if is_instance_valid(town._town_audio) and town._town_audio.get_parent()==town: town._town_audio.reparent(town._visuals)
	if town._visuals.get_parent()!=_visuals: town._visuals.reparent(_visuals)
	town._visuals.position=-GoldTownChamber.DEPART_HORSE
	# One floor under the ride (founder 2026-11-22, images 1 and 3): the town's desert floor would z-fight this one and show as sand
	# patches on the green stretch and at the lake. This floor already covers the town's ground, in the same sand.
	_hidden_town_floor=town._visuals.get_node_or_null(TOWN_FLOOR) as Node3D
	if _hidden_town_floor != null: _hidden_town_floor.hide()
	# K3 (FIX THE SHIT 5, founder 2026-12-15, image8: "after speaking with Dude and mounting the horse the scene changes"): the town's own
	# horizon (its mesas and rock hills) rides along with its streets, and this trail ALSO drew its own set in its own frame, so a second
	# ring of mesas popped onto the horizon the moment he mounted. One horizon: the town's stays, this trail's copy steps aside.
	_hidden_rock_copy=town._visuals.get_node_or_null(GoldTownChamber.TRAIL_ROCKS_NAME) as Node3D
	if _hidden_rock_copy != null: _hidden_rock_copy.hide()      # the real rocks are this trail's own, in the same places
	_hidden_trail_mesas=_visuals.get_node_or_null("Mesas") as Node3D
	if _hidden_trail_mesas != null and town._visuals.get_node_or_null("Mesas") != null: _hidden_trail_mesas.hide()
	else: _hidden_trail_mesas=null
	# The retained town already has this exact road. Draw it once at the mapped origin.
	if _road_survey != null: _road_survey.hide()
	_town_walls=town._town_col.get("walls",[])
	_town_props=town._town_col.get("props",[])
	_departure_yard=town._stable_yard
	_return_crowd=town._people
	if _departure_yard != null:
		_departure_yard.rail_horse().hide()          # the horse at the rail is the one he picked (founder 2026-11-22)
		for entry in _departure_yard._solids.duplicate():
			if entry[0]==_departure_yard.rail_horse():
				_town_props.erase(entry[1]);_departure_yard._solids.erase(entry)
	# The town drew the wood on its own horizon (GoldTownChamber.open_woods_return). K3 (FIX THE SHIT 5, founder 2026-12-15, image8: "the
	# scene changes" at the mount): this used to free the town's copy and build the trail's own WITH the forest floor, so a strip of forest
	# ground appeared on the far-left horizon the moment he mounted. Now the town's very copy moves under the trail, in the same place
	# (the trail's frame is the town's shifted by DEPART_HORSE): nothing on the horizon changes. It goes back to the town on a return.
	var town_copy: Node3D = town._visuals.get_node_or_null(Ep2WoodsHorizon.NAME) as Node3D
	if town_copy != null and _visuals.get_node_or_null(Ep2WoodsHorizon.NAME) == null:
		town_copy.reparent(_visuals, false)
		town_copy.position=-GoldTownChamber.DEPART_HORSE
		_lent_woods_horizon=town_copy
	elif woods != null:
		Ep2WoodsHorizon.adopt(_visuals, woods, -GoldTownChamber.DEPART_HORSE, ["ForestFloor"])   # the same pieces the town draws

## The town's woods horizon, lent to the trail while the town rides under it (K3); restore_departure gives it back.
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

## J7: where on the lake blend the desert's post pass (glow + colour adjustment) goes off, and the exposure that keeps the frame the same
## brightness across that switch in the GL compatibility renderer (measured: no-post at 0.66x exposure = post at 1x, white point 1).
const POST_OFF_AT := 0.6
const POST_PATH_MATCH := 0.66

func _blend_lake_light() -> void:
	if not is_instance_valid(_lake_reference) or _desert_env==null:return
	var blend: float=smoothstep(200.0,_route_total,_route_s)
	var env: Environment=_env_node.environment
	var target: Environment=_lake_reference._env_node.environment
	for prop in ["ambient_light_color","fog_light_color"]:
		env.set(prop,(_desert_env.get(prop) as Color).lerp(target.get(prop),blend))
	for prop in ["ambient_light_energy","fog_density","fog_sun_scatter","fog_sky_affect"]:
		env.set(prop,lerpf(float(_desert_env.get(prop)),float(target.get(prop)),blend))
	# FIX THE SHIT 4 J7 (founder 2026-12-14: "The transition at arriving at Logan's lake it glitchy"): the desert grade renders through the
	# post pass (glow + a colour adjustment); the lake has both OFF. The old blend lerped their values but left them on to the last metre,
	# so the hand-over frame switched renderer path and the whole screen brightened ~22% at once. Measured in the GL compatibility renderer
	# (the web build's): turning the post pass off brightens the frame even at neutral values; at the lake's white point the no-post frame
	# matches the post frame at POST_PATH_MATCH x the exposure. So: glow, the adjustment and the white point reach the lake's values by
	# POST_OFF_AT of the blend; there the post pass goes off with the exposure held at that match, and the exposure then eases up to the
	# lake's own over the last stretch of road (~18 s at a canter) - nothing steps, at the switch or at the hand-over.
	var early: float=clampf(blend/POST_OFF_AT,0.0,1.0)
	var glow_to: float=float(target.glow_intensity) if target.glow_enabled else 0.0
	env.glow_intensity=lerpf(float(_desert_env.glow_intensity),glow_to,early)
	for prop in ["adjustment_saturation","adjustment_contrast","adjustment_brightness"]:
		env.set(prop,lerpf(float(_desert_env.get(prop)),float(target.get(prop)) if target.adjustment_enabled else 1.0,early))
	env.tonemap_white=lerpf(float(_desert_env.tonemap_white),float(target.tonemap_white),early)
	var post_on: bool=blend<POST_OFF_AT or target.glow_enabled or target.adjustment_enabled
	env.glow_enabled=_desert_env.glow_enabled and (target.glow_enabled or blend<POST_OFF_AT)
	env.adjustment_enabled=_desert_env.adjustment_enabled and (target.adjustment_enabled or blend<POST_OFF_AT)
	var exposure: float=lerpf(float(_desert_env.tonemap_exposure),float(target.tonemap_exposure),blend)
	if not post_on and (_desert_env.glow_enabled or _desert_env.adjustment_enabled):
		exposure*=lerpf(POST_PATH_MATCH,1.0,smoothstep(POST_OFF_AT,1.0,blend))
	env.tonemap_exposure=exposure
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

func _build_vultures() -> void:
	var flock := Ep2TrailVultures.new()
	flock.name="CirclingVultures"
	_visuals.add_child(flock)
	flock.position = _route_sample(160.0)[0]
	_vultures = flock
	_carrion = Ep2CarrionVultures.new()
	_carrion.name = "CarrionVultures"
	_visuals.add_child(_carrion)
