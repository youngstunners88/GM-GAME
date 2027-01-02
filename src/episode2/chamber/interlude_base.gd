class_name Ep2Interlude
extends Node3D
const IMPACTS := preload("res://src/episode2/fx/ep2_impacts.gd")

signal chamber_cleared(result: Dictionary)
signal chamber_failed
signal line_spoken(line_id: String)
signal beat_changed(beat: int)
signal prebuild_requested(chamber_id: String)
## Somebody Lil Blunt shot is dead where `body` lies (`laid_out`: his own people have wrapped him and carried him to the street).
signal person_died(who: String, body: Node3D, laid_out: bool)

# --- free roam (the same feel as the hideout; skill ep2-free-roam-controls) ----------------------------------------
const RUN_SPEED := 5.6
const JUMP_VELOCITY := 5.4
const GRAVITY := 15.0
const MAX_AIR_JUMPS := 1
const LOOK_SENSITIVITY := 0.0032
const LOOK_PITCH_MIN := -0.85
const LOOK_PITCH_MAX := 0.45
const PLAYER_SCALE := 0.95
const BULL_HEIGHT := 2.9
const BULL_RIG_H := 2.4
const BULL_IDLE := "Idle_02"
const NO_FOCUS := Vector3(INF, INF, INF)

# --- first person (the same numbers as the hideout's range: skill ep2-fps-shooter-feel) --------------------------------
const FPS_EYE_HEIGHT := 1.55
const FPS_FOV := 78.0
const FPS_ADS_FOV := 58.0              # aimed down the sights: a ~1.3x zoom, the Modern Warfare ADS feel
const FPS_PITCH_MIN := -1.35
const FPS_PITCH_MAX := 1.35
const ADS_LOOK_SCALE := 0.55           # mouse look slows while aimed
const ADS_MOVE_SCALE := 0.55           # ...and so does walking
const HELD_RIFLE_POS := Vector3(0.45, 1.05, 0.25)       # the rifle at his hip in a director shot (the hideout's third-person carry)
const HELD_RIFLE_ROT := Vector3(0.0, 0.0, -0.314)

const ROCK_TEX := "res://src/episode2/assets/textures/tex_rock_wall.jpg"
const GRAVEL_TEX := "res://src/episode2/assets/textures/tex_gravel.jpg"
const TIMBER_TEX := "res://src/episode2/assets/textures/tex_timber.jpg"
const LANTERN_MODEL := "res://src/episode2/assets/lantern.glb"

## Tunables a chamber sets before the room is built.
var walk_speed: float = 3.4
var cam_distance: float = 3.9              # follow-camera boom length (the quad ride pulls it back)
var cam_height: float = 1.45               # how far above his feet the camera looks
var title_card: String = ""
var _world_revisit: bool = false
var _mounted_transport: bool = false
var music_path: String = ""
var camera_min: Vector3 = Vector3(-60.0, 0.4, -60.0)
var camera_max: Vector3 = Vector3(60.0, 40.0, 60.0)
## First person is the DEFAULT of every story room (the game is a shooter). A chamber may turn it off to be shot third-person.
var fps_mode: bool = true
var eye_height: float = FPS_EYE_HEIGHT
## Scales the rifle's albedo for a very bright scene (daylight makes its metal read cream): 1.0 in a lamp-lit mine, ~0.7 in the open.
var viewmodel_exposure: float = 1.0

# --- live state -----------------------------------------------------------------------------------------------------
var _beat: int = 0
var _elapsed: float = 0.0
var _kit_poll: float = 0.0                 # seconds to the next Ep2KitProps.upgrade_pending() while stand-ins wait for a kit
var _running: bool = false
var _resolved: bool = false
var _room_built: bool = false
## Background build (see prebuild_begin): the room is built hidden, a few steps per frame, while the previous chamber is still played.
var _pb_steps: Array = []
var _pb_i: int = 0
## A still picture covers the screen: long frames are unseen, so the warm-up shows several looks per draw.
var covered: bool = false
var _pb_slice := Ep2Slice.new()
var _pb_active: bool = false
var _pb_warm_i: int = 0
var handoff: Dictionary = {}
## True once this chamber was handed over seamlessly: no title card, the music and the beats simply carry on.
var handoff_seamless: bool = false
var handoff_ready: Callable = Callable()


func _handoff_ok() -> bool:
	return handoff_ready.is_null() or bool(handoff_ready.call())


func is_waiting_for_handoff() -> bool:
	return _running and not _resolved and not _handoff_ok() and _wants_handoff()


## A chamber overrides this: true while it is ready to leave but is held for the next chamber's build.
func _wants_handoff() -> bool:
	return false
var _hold: float = 0.0                       # seconds the current spoken line still has to run (FacilityShow reads it)
var _hop_v: float = 0.0
var _hop_y: float = 0.0
var _vo_lens: Dictionary = {}
var _show: FacilityShow = null
var _show_active: bool = false
var _show_blocks_control: bool = false

var _visuals: Node3D = null
var _camera: Camera3D = null
var _env_node: WorldEnvironment = null
var _sun: DirectionalLight3D = null
var _player_node: Node3D = null
var _player_skel: Skeleton3D = null
var _player_pose: RunnerArmRest = null
var _hero_anim: AnimationPlayer = null
var _hero_clip: String = ""
var _bull: Ep2Actor = null
var hit_reaction := Ep2HitReaction.new()
var _heartbeat: AudioStreamPlayer = null
var armory: Ep2ArmoryState = Ep2ArmoryState.post_hideout()
var _heart_worn: float = 0.0                    # how much of the heart he is on is worn away (0 whole)
var _vm: Ep2Viewmodel = null                  # the Winchester in his hands (first person)
var _held_rifle: Node3D = null                # ...and the same rifle on the third-person body, seen only in a director shot
var _held_revolver: Node3D = null
var _hud_layer: CanvasLayer = null
var _hud: Ep2FpsHud = null
var _look_goal_on: bool = false               # a scripted beat turns his view toward `_look_goal` (he keeps the rifle in his hands)
var _look_goal: Vector3 = Vector3.ZERO
var _look_goal_rate: float = 2.4
var _look_goal_t: float = 0.0
var _look_goal_input: float = 0.0
const GLANCE_S := 1.4                             # with the controls free, a scripted glance lets go after this at the latest
const GLANCE_ARRIVED := 0.052                     # ... or once the view is this close to the goal (3 degrees)
const GLANCE_YIELD_PX := 2.0                      # ... or once this much look input has come in since it began
var _scope_k: float = 0.0                     # 0..1 blend toward `_scope_fov` (the woods' spyglass)
var _scope_fov: float = 16.0
var _fps_view_on: bool = false                # whether the eye camera (not a director shot) is showing right now

var _player_pos: Vector3 = Vector3.ZERO      # feet, absolute world height
var _ground_y: float = 0.0                   # what he stands on right now (a rising lift moves this)
var _player_yaw: float = 0.0
var _look_yaw: float = 0.0
var _look_pitch: float = -0.22
var _vel_y: float = 0.0
var _air_jumps: int = 0
# Chamber time pauses with gameplay. Keep look, mouse capture and scripted movement independent.
var _listen_until: float = 0.0
var _move_input: Vector2 = Vector2.ZERO
var _run_input: bool = false
var _moving: bool = false
var _anim_t: float = 0.0
var _walk_phase: float = 0.0

## Director override: when `_cam_goal_active` the camera goes to this exact pose instead of following Lil Blunt.
var _cam_goal_active: bool = false
var _cam_goal_pos: Vector3 = Vector3.ZERO
var _cam_goal_look: Vector3 = Vector3.ZERO
var _cam_goal_fov: float = 62.0
var _cam_fov_follow: float = 68.0
var _cam_snap: bool = false
var _soft_tex: GradientTexture2D = null


# --- lifecycle ------------------------------------------------------------------------------------------------------

func _ready() -> void:
	_ready_fallback.call_deferred()


## Instantiated without setup() (a capture rig, a scene preview): still show the room.
func _ready_fallback() -> void:
	if not _running and not _room_built:
		_ensure_room()


func _ensure_room() -> void:
	if _room_built:
		return
	prebuild_begin(false)
	prebuild_finish()


## The ordered build steps (Callables). A chamber overrides `_build_steps` to split its set into slices of a few ms each; the
## default is the whole `_build_room()` as ONE step. Order: the set, then the player body, the first-person rig, a visuals sync.
func _build_steps() -> Array:
	return [Callable(self, "_build_room")]


## One build step per file: a model's textures, then the model, read here and held until the room is built, so the step that instances it
## does not also pay for the read. `shared` files (his body, his guns) are the same in every room: held until release_shared_art().
func _hold_steps(paths: Array, shared: bool = false) -> Array:
	var steps: Array = []
	for p in paths:
		var path: String = str(p)
		if _shared_art.has(path) or not ResourceLoader.exists(path):
			continue
		for dep in ResourceLoader.get_dependencies(path):
			var file: String = dep.get_slice("::", 2) if dep.contains("::") else dep
			steps.append(_hold_resource.bind(file, false))
		steps.append(_hold_resource.bind(path, shared))
	return steps


var _pb_held: Array = []
static var _shared_art: Dictionary = {}
func _hold_resource(path: String, shared: bool) -> void:
	if not _pb_active or not ResourceLoader.exists(path):
		return
	var art: Resource = load(path)
	if shared:
		_shared_art[path] = art
	else:
		_pb_held.append(art)


## Let go of the shared files when Episode 2 closes.
static func release_shared_art() -> void:
	_shared_art.clear()


## Every body in the room is read once for where a blow lands on it, so the first shot costs no frame.
func _warm_bodies() -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		if not is_instance_valid(node) or (node as MeshInstance3D).skin == null or not (node as MeshInstance3D).mesh is ArrayMesh:
			continue
		if Ep2Slice.due(): await Ep2Slice.next()
		if is_instance_valid(node):
			Ep2BloodFx.BODY._thin(node)


func prebuild_begin(_hidden: bool = true) -> void:
	if _room_built:
		return
	_room_built = true
	_pb_active = true
	_visuals = Node3D.new()
	_visuals.name = "Visuals"
	add_child(_visuals)
	_camera = get_node_or_null("Camera3D") as Camera3D
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "Camera3D"
		_camera.fov = 68.0
		add_child(_camera)
	_env_node = get_node_or_null("WorldEnvironment") as WorldEnvironment
	if _env_node == null:
		_env_node = WorldEnvironment.new()
		_env_node.name = "WorldEnvironment"
		add_child(_env_node)
	_sun = get_node_or_null("Sun") as DirectionalLight3D
	if _sun == null:
		_sun = DirectionalLight3D.new()
		_sun.name = "Sun"
		add_child(_sun)
	_pb_steps = _build_steps() + [Ep2BloodFx.warm, IMPACTS.warm, _warm_bodies]
	_pb_steps.append_array(_player_steps())
	if fps_mode:
		_pb_steps.append_array(_first_person_steps())
		if _gun_in_the_sun():
			_pb_steps.append(_light_viewmodel)
	_pb_steps.append(_sync_visuals)
	_pb_i = 0
	_pb_warm_i = 0


## Run build steps until `budget_ms` is spent; a long step pauses at its Ep2Slice points and resumes on the next call.
## Returns true when the room is built AND warmed (one view per call).
func prebuild_step(budget_ms: float) -> bool:
	if not _pb_active:
		return true
	var t0: int = Time.get_ticks_usec()
	while _pb_i < _pb_steps.size():
		if not _pb_slice.advance(_pb_steps[_pb_i], budget_ms - float(Time.get_ticks_usec() - t0) / 1000.0):
			return false
		_pb_i += 1
		if float(Time.get_ticks_usec() - t0) / 1000.0 >= budget_ms:
			return false
	if _pb_steps.size() > 0:
		_pb_steps = []
		_finish_build()
	if budget_ms < 1.0e8 and Ep2LookWarm.wanted():
		if not _warm_looks(budget_ms):
			return false
	else:
		_end_looks()
		var views: Array = _warm_views()
		if _pb_warm_i < views.size():
			_apply_warm_view(views[_pb_warm_i] as Dictionary)
			_pb_warm_i += 1
			return false
	_pb_active = false
	_hide_unentered_body()
	return true


const LOOK_FULL_PACE_MS := 20.0          # a caller giving this much per frame has nothing else on screen
const LOOK_REST_CALLS := 4               # otherwise a new look is shown on every n-th call, so play keeps most of its frames
var _pb_looks: Ep2LookWarm = null
var _pb_look_calls: int = 0
var _pb_look_changed: bool = false
var _pb_overhead: bool = false
var _pb_whole: bool = false
var _pb_camera_was: Array = []           # [transform, far] before the view from above

## Draw the finished room look by look: from each warm-up view, then everything left from above, then the whole room once from the
## first view, where he comes in. True when all of it was shown.
func _warm_looks(budget_ms: float) -> bool:
	if _pb_looks == null:
		_pb_looks = Ep2LookWarm.new()
		_pb_looks.begin(self)
		return false
	_pb_look_calls += 1
	if budget_ms < LOOK_FULL_PACE_MS and _pb_look_calls % LOOK_REST_CALLS != 0:
		return false
	_pb_look_changed = true
	var batch: int = 1
	if covered:
		batch = Ep2LookWarm.MAX_BATCH
	elif budget_ms >= LOOK_FULL_PACE_MS:
		batch = _pb_looks.next_batch()
	if _pb_looks.reveal():
		for i in batch - 1:
			_pb_looks.reveal()
		return false
	var views: Array = _warm_views()
	if _pb_warm_i < views.size():
		_apply_warm_view(views[_pb_warm_i] as Dictionary)
		_pb_looks.aim(_camera)
		_pb_warm_i += 1
		return false
	if not _pb_overhead and _camera != null:
		_pb_overhead = true
		var box: AABB = _pb_looks.hidden_bounds()
		if box.size != Vector3.ZERO:
			var up: float = maxf(box.size.x, box.size.z) + box.size.y
			_pb_camera_was = [_camera.transform, _camera.far]
			_camera.far = maxf(_camera.far, up * 2.0)
			_camera.look_at_from_position(box.get_center() + Vector3.UP * up, box.get_center(), Vector3.FORWARD)
		_pb_looks.aim(null)
		return false
	if not _pb_whole:
		_pb_whole = true
		_pb_looks.finish()
		_restore_warm_camera()
		if not views.is_empty():
			_apply_warm_view(views[0] as Dictionary)
			return false
	_end_looks()
	return true

## Show whatever is still hidden and give the camera back its own place and reach.
func _end_looks() -> void:
	if _pb_looks == null:
		return
	_pb_looks.finish()
	_pb_looks = null
	_restore_warm_camera()

func _restore_warm_camera() -> void:
	if not _pb_camera_was.is_empty():
		_camera.transform = _pb_camera_was[0]
		_camera.far = _pb_camera_was[1]
		_pb_camera_was = []

## True once after each change to what the warm-up shows: the hidden view needs one draw.
func take_look_change() -> bool:
	var changed: bool = _pb_look_changed
	_pb_look_changed = false
	return changed


## Finish whatever is left right now (the player reached the hand-over before the background build did).
func prebuild_finish() -> void:
	while not prebuild_step(1.0e9):
		pass


## True while the background build still has pieces to make (false during the warm-up views and after).
func has_build_steps() -> bool:
	return _pb_active and not _pb_steps.is_empty()


## 0..1 through the background build, 1 only when it is finished.
func build_progress() -> float:
	if is_prebuilt():
		return 1.0
	if not _pb_steps.is_empty():
		return 0.5 * float(_pb_i) / float(_pb_steps.size())
	return 0.5 + 0.49 * (_pb_looks.fraction() if _pb_looks != null else 0.0)


func is_prebuilt() -> bool:
	return _room_built and not _pb_active


func is_prebuilding() -> bool:
	return _pb_active


func _finish_build() -> void:
	_pb_held.clear()
	if _camera != null:
		_camera.current = true


## Views the camera takes while the room is warmed in the background: [{"eye": Vector3, "yaw": float, "pitch": float}, ...]. A chamber
## overrides this with the views the player will see first (the more it covers, the less the first draw has left to compile).
func _warm_views() -> Array:
	return []


func _apply_warm_view(v: Dictionary) -> void:
	if _camera == null:
		return
	var yaw: float = float(v.get("yaw", 0.0))
	var pitch: float = float(v.get("pitch", 0.0))
	var eye: Vector3 = v.get("eye", Vector3(0.0, 1.5, 0.0))
	_camera.global_position = eye
	_camera.look_at(eye + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)), Vector3.UP)


## Move a room that was built and warmed in the background into the main scene tree under `new_parent` and start it (the seamless
## hand-over): same frame, its camera current, its HUD on.
func activate(new_parent: Node, handoff_data: Dictionary = {}) -> void:
	handoff = handoff_data
	handoff_seamless = true
	prebuild_finish()
	var old_parent: Node = get_parent()
	if old_parent != null:
		old_parent.remove_child(self)
	new_parent.add_child(self)
	if _camera != null:
		_camera.current = true
	setup()


## Where the previous chamber leaves the player's gaze, for the next chamber's first frame (same yaw convention everywhere: 0 = +Z).
func get_handoff() -> Dictionary:
	return {"yaw": _look_yaw, "pitch": _look_pitch, "run": _run_input,
		"move": _move_input, "moving": _moving, "walk_phase": _walk_phase, "anim_t": _anim_t}


## Apply the previous chamber's gaze (clamped so the cut never lands him facing a wall behind him).
func _apply_handoff_gaze(default_yaw: float, default_pitch: float, max_yaw: float = 0.9) -> void:
	_look_yaw = default_yaw
	_look_pitch = default_pitch
	if handoff.has("yaw"):
		_look_yaw = default_yaw + clampf(wrapf(float(handoff["yaw"]) - default_yaw, -PI, PI), -max_yaw, max_yaw)
		_look_pitch = clampf(float(handoff.get("pitch", default_pitch)), -0.5, 0.35)


func setup(_gold_principal: int = 0, _bears: Array = [], _diamonds_paid: int = 0) -> void:
	_running = true
	_resolved = false
	_elapsed = 0.0
	_listen_until = 0.0
	_hold = 0.0
	_show_active = false
	_show_blocks_control = false
	_move_input = Vector2.ZERO
	_run_input = false
	_vel_y = 0.0
	_air_jumps = 0
	_ensure_room()
	_on_setup()
	# The root only forwards held keys when they CHANGE. Keep the actual held input and
	# foot/bob phase through a seamless doorway, including its very first rendered frame.
	if handoff_seamless:
		_move_input = handoff.get("move", Vector2.ZERO)
		_run_input = bool(handoff.get("run", false))
		_moving = bool(handoff.get("moving", false))
		_walk_phase = float(handoff.get("walk_phase", 0.0))
		_anim_t = float(handoff.get("anim_t", 0.0))
	_apply_music()
	# The handoff must render the new eye pose immediately, before its first physics tick.
	_update_camera(0.0)
	_sync_visuals()
	if handoff_seamless:
		_tick_viewmodel(0.0)                        # and the held gun and its ammo count, not the build's defaults (a 0 / 0 flash)
	_tick_reins(0.0)
	beat_changed.emit(_beat)


func _physics_process(delta: float) -> void:
	if _running:
		step(delta)


## Deterministic advance - the headless-test entry point (mirrors the facility).
func step(delta: float) -> void:
	if not _running or _resolved:
		return
	_elapsed += delta
	_anim_t += delta
	if _hold > 0.0:
		_hold = maxf(0.0, _hold - delta)
	_tick_queued_line(delta)
	# streamed CAD props (Ep2KitProps: the town's furniture, the smelter's kit) built as stand-ins before the web pack mounted turn into
	# the CAD pieces the moment it is
	if Ep2KitProps.pending_count() > 0:
		_kit_poll -= delta
		if _kit_poll <= 0.0:
			_kit_poll = 0.2
			Ep2KitProps.upgrade_pending()
	if has_player_control() and (_elapsed >= _listen_until or _may_walk_up()):
		_move_player(delta)
	else:
		_moving = false
	var shove: Vector3 = hit_reaction.step(delta)
	if shove != Vector3.ZERO and has_player_control() and _can_be_shoved():
		var pushed: Vector3 = _collide(_player_pos + shove)      # the room's own walls and edges: a claw never shoves him through them
		_player_pos.x = pushed.x
		_player_pos.z = pushed.z
	_update_vertical(delta)
	if _show_active and _show != null:
		_show.step(delta)
	_tick(delta)
	_tick_stride(delta)
	if _bull != null and is_instance_valid(_bull):
		_bull.step(delta)
	_tick_viewmodel(delta)
	_update_camera(delta)
	_animate(delta)
	_sync_visuals()
	_tick_reins(delta)


# --- hooks a chamber overrides ----------------------------------------------------------------------------------------

func _build_room() -> void:
	pass


func _on_setup() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


## A scripted show finished (the dialogue / choreography of the current beat).
func _show_finished() -> void:
	pass


## Keep the player inside the set. `p` is the wished-for position; return where he may stand.
func _collide(p: Vector3) -> Vector3:
	return p


func _beat_label(b: int) -> String:
	return str(b)


## A round left the Winchester (first person). A chamber decides what a shot means: noise in the woods, nothing in the shaft.
func _on_player_shot() -> void:
	pass


## A round from the gun in his hands, tried against the GoldMine train wherever a room draws it.
func _round_at_train() -> void:
	if _camera == null or armory.equipped == Ep2ArmoryState.BOW:
		return
	shoot_train(_camera.global_position, -_camera.global_transform.basis.z)


## One round along a line at any train this room draws. True when it hit; a new bill is announced by `_train_fined()`.
func shoot_train(eye: Vector3, dir: Vector3) -> bool:
	if not is_inside_tree():
		return false
	for node in get_tree().get_nodes_in_group(Ep2GoldTrain.GROUP):
		var train: Ep2GoldTrain = node as Ep2GoldTrain
		if not is_ancestor_of(train):
			continue
		var t: float = train.ray_distance(eye, dir)
		if t == INF or _train_covered(eye, dir, t):
			continue
		if train.take_round(eye + dir * t, dir):
			_train_fined()
		if _hud != null:
			_hud.hit_marker(false)
		return true
	return false


## True when something in the room stops the round before `t` metres: the town's buildings here; a room with people on the line answers
## from its own hit test.
func _train_covered(eye: Vector3, dir: Vector3, t: float) -> bool:
	for node in find_children("TownLife", "Node3D", true, false):
		if node is Ep2TownLife and (node as Ep2TownLife).building_on_line(eye, dir, t):
			return true
	return false


func _train_fined() -> void:
	if _hud != null:
		_hud.toast(Ep2GoldTrain.fine_text(), 4.5, 0, true)


## The pickaxe lands part-way through its swing (Ep2Viewmodel.pickaxe_landed). A room with something to hit answers `_on_pickaxe_hit()`;
## `shot_reach()` is the pick's reach while that runs, so a room can put the swing through the same hit test as a round, limited to arm's length.
var _melee: bool = false


func _pickaxe_landed() -> void:
	if not has_player_control():
		return
	_melee = true
	_on_pickaxe_hit()
	_melee = false


## What a landed pickaxe swing does in this room (nothing by default).
func _on_pickaxe_hit() -> void:
	pass


## How far the thing in his hands reaches: `gun_range` for a round, the pick's length for a swing.
func shot_reach(gun_range: float) -> float:
	return minf(gun_range, Ep2ArmoryState.PICK_REACH) if _melee else gun_range


## True while the rifle should be at low ready (the woods' spyglass is up).
func _viewmodel_lowered() -> bool:
	return false


# --- the show -------------------------------------------------------------------------------------------------------

func _start_show(steps: Array, blocks_control: bool = false) -> void:
	if steps.is_empty():
		_show_finished()
		return
	if _show == null:
		_show = FacilityShow.new()
		_show.f = self
	_show_blocks_control = blocks_control
	_show_active = true
	_show.start(steps)


## FacilityShow calls this when its last step ends.
func _on_show_done() -> void:
	_show_active = false
	_show_blocks_control = false
	_show_finished()


const RETRY_MUSIC_FADE := 2.5
var _cp_ledger: Dictionary = {}
var _cp_music: String = ""
var _attempt_fx: Node3D = null


## Record the checkpoint. `music` names the bed that belongs to it; empty reads whatever is playing now.
func _checkpoint_take(music: String = "") -> void:
	_cp_ledger = GameManager.checkpoint_ledger()
	_cp_music = music if music != "" else Ep2SectionMusic.current_bed(self)


## Put everything back as the checkpoint recorded it (call from the room's retry, before it rebuilds its encounter).
func _checkpoint_restore() -> void:
	GameManager.restore_checkpoint_ledger(_cp_ledger)
	if _cp_music != "":
		Ep2SectionMusic.enter(self, _cp_music, RETRY_MUSIC_FADE)
	clear_attempt_fx()
	hit_reaction.reset()
	Ep2Stride.rest_fully()


## What the weapon in his hands does to a body (Ep2BloodFx.BLOWS).
func _blow_kind() -> String:
	if _melee:
		return "axe"
	return "heavy" if armory != null and armory.equipped == Ep2ArmoryState.BUFF else "round"


## The way the pick drives what it strikes: into it along `dir`, and along the cut he is making (down, across, or back across).
func _swing_force(dir: Vector3) -> Vector3:
	if _vm == null or dir.length_squared() < 1e-8:
		return dir
	var ahead: Vector3 = dir.normalized()
	var right: Vector3 = ahead.cross(Vector3.UP).normalized()
	var cut: Vector2 = Ep2Viewmodel.swing_way(_vm.pick_combo)
	return (ahead * 0.75 + right * cut.x + right.cross(ahead) * cut.y * 0.45).normalized()


## The weapon in his hands strikes timber at `point`: it is chipped there. `hit` is Ep2TrunkStrike's or a ray's {"point", "normal", "bend"}.
func _chip_timber(hit: Dictionary, dir: Vector3, kind: String = "") -> void:
	if kind == "":
		kind = _blow_kind()
	IMPACTS.chip(attempt_fx_root(), hit["point"], hit["normal"], kind, _swing_force(dir) if kind == "axe" else Vector3.ZERO, float(hit.get("bend", 0.0)))
	if _wood_sound == null and ResourceLoader.exists(WOOD_SOUND):
		_wood_sound = load(WOOD_SOUND)
	if _wood_sound == null or not is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _wood_sound
	p.bus = "SFX"
	p.unit_size = 9.0
	p.max_distance = 80.0
	p.volume_db = -3.0 if kind == "axe" else -6.0
	p.pitch_scale = randf_range(0.82, 0.98) if kind == "axe" else randf_range(0.98, 1.15)
	attempt_fx_root().add_child(p)
	p.global_position = hit["point"]
	p.finished.connect(p.queue_free)
	p.play()


const WOOD_SOUND := "res://src/episode2/extras/audio/town/wood_splinter.wav"
const TRUNKS := preload("res://src/episode2/fx/ep2_trunk_strike.gd")
var _wood_sound: AudioStream = null


func _impact_ground(eye: Vector3, dir: Vector3, reach: float, surface: String, floor_y: float = 0.0) -> bool:
	var p: Variant = IMPACTS.ground_point(eye, dir, floor_y, reach)
	if p == null:
		return false
	return IMPACTS.hit(attempt_fx_root(), p, Vector3.UP, surface, 1.7 if _melee else 1.0) != null


## Where an attempt's leftovers go (blood pools, spurts, impact marks): freed whole on the retry.
func attempt_fx_root() -> Node3D:
	if _attempt_fx == null or not is_instance_valid(_attempt_fx):
		_attempt_fx = Node3D.new()
		_attempt_fx.name = "AttemptFx"
		(_visuals if _visuals != null else self).add_child(_attempt_fx)
	return _attempt_fx


func clear_attempt_fx() -> void:
	if _attempt_fx != null and is_instance_valid(_attempt_fx):
		_attempt_fx.get_parent().remove_child(_attempt_fx)
		_attempt_fx.queue_free()
	_attempt_fx = null


func _advance_to(beat: int) -> void:
	_beat = beat
	if _hud != null and _hud.has_method("set_search_prompt"):
		_hud.set_search_prompt("")
	_on_beat_entered(beat)
	beat_changed.emit(_beat)


func _on_beat_entered(_beat_id: int) -> void:
	pass


## Length in seconds of a committed voice clip (a hold always matches the real audio).
func _vo_len(id: String) -> float:
	var recorded: AudioStream = Ep2TownVoiceBank.stream(id)
	if recorded != null: return recorded.get_length()
	if _vo_lens.has(id):
		return float(_vo_lens[id])
	var path: String = "res://src/assets/sounds/voice/%s.mp3" % id
	var l: float = 3.0
	if ResourceLoader.exists(path):
		var st: AudioStream = load(path)
		if st:
			l = st.get_length()
	_vo_lens[id] = l
	return l


func _speak(line_id: String) -> void:
	line_spoken.emit(line_id)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_voice"):
		am.play_voice(line_id,Ep2TownVoiceBank.stream(line_id))


## He talks while he walks / stands (FacilityShow's `until` nudge uses this).
func _begin_carry_line(id: String) -> void:
	_hold = _vo_len(id)
	_speak(id)


## A carry line that waits `delay` seconds first: the line the previous room's speaker was saying as they walked through the doorway
## (`handoff.voice_left`) plays to its end, then this one starts. Speakers never overlap and nobody is cut off mid-word.
var _queued_line: String = ""
var _queued_in: float = 0.0


func _begin_carry_line_after(delay: float, id: String) -> void:
	if delay <= 0.0:
		_begin_carry_line(id)
		return
	_queued_line = id
	_queued_in = delay
	_hold = delay + _vo_len(id)


func _tick_queued_line(delta: float) -> void:
	if _queued_line == "":
		return
	_queued_in -= delta
	if _queued_in <= 0.0:
		var id: String = _queued_line
		_queued_line = ""
		_begin_carry_line(id)


func _bull_play(clip: String, speed: float = 1.0) -> void:
	if _bull:
		_bull.play(clip, speed)


## The Tabs count wounds separately from confirmed deaths.
func _bear_hit_tally(killed: bool) -> void:
	if not killed:
		GameManager.tally_bear_wound()


var _kill_react_at: int = -100000

## Pays for a kill. `btc` sets the amount (default: a bear a half, a man a quarter); `remark` lets Lil Blunt say his line.
func _pay_combat_kill(bear: bool, at: Vector3, btc: float = -1.0, remark: bool = true) -> void:
	var amount: float = btc if btc > 0.0 else (0.5 if bear else 0.25)
	GameManager.purse_add_btc(amount)
	if _hud != null:
		_hud.show_btc_reward(_camera, at, amount)
	_sfx("coin")
	if not remark:
		return
	var now: int = Time.get_ticks_msec()
	if now - _kill_react_at < 1500:
		return
	if _hold <= 0.0:
		_begin_carry_line(_kill_line(bear))
	_kill_react_at = now


## What he says over a kill here. A room with words of its own answers with those.
func _kill_line(bear: bool) -> String:
	return next_kill_line(bear)


## The order the kill lines are heard in. Static, so the bag carries from room to room (woods -> trail -> ridge): every line
## of a category plays once before any repeats, and a new round never opens with the line that just played.
static var _kill_bags: Dictionary = {}
static var _kill_last: Dictionary = {}


static func next_kill_line(bear: bool) -> String:
	var cat: String = "bear_down" if bear else "man_down"
	var ids: Array = VoiceBank.CATEGORIES[cat]["ids"]
	var bag: Array = _kill_bags.get(cat, [])
	if bag.is_empty():
		bag = ids.duplicate()
		bag.shuffle()
		if bag.size() > 1 and bag[-1] == _kill_last.get(cat, ""):
			bag.reverse()   # pop_back takes the end: the line just heard goes to the far end of the round instead
	var id: String = bag.pop_back()
	_kill_bags[cat] = bag
	_kill_last[cat] = id
	return id


func _sfx(name: String) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx(name)


## A looping effect owned by this chamber (an engine, a rising cage). `bus` is the SFX bus.
func _loop_player(path: String, volume_db: float = -6.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.volume_db = volume_db
	if ResourceLoader.exists(path):
		var st: AudioStream = load(path)
		if st is AudioStreamMP3:
			(st as AudioStreamMP3).loop = true
		p.stream = st
	add_child(p)
	return p


func _apply_music() -> void:
	if music_path == "":
		return
	var am: Node = get_node_or_null("/root/AudioManager")
	var playing: AudioStreamPlayer = am.get("current_music_player") if am != null else null
	if playing != null and is_instance_valid(playing) and playing.playing:
		Ep2SectionMusic.enter(self, music_path)
	elif am and am.has_method("play_room_music"):
		am.play_room_music(music_path, 2.5)


func has_player_control() -> bool:
	return _running and not _resolved and not _show_blocks_control and not armory_open()


func wants_mouse_capture() -> bool:
	return has_player_control()


func set_move_input(v: Vector2, run: bool = false) -> void:
	_move_input = v.limit_length(1.0)
	_run_input = run


func walk(direction: float) -> void:
	set_move_input(Vector2(0.0, clampf(direction, -1.0, 1.0)))


func walk_stop() -> void:
	set_move_input(Vector2.ZERO)


func look(relative: Vector2) -> void:
	if not has_player_control():
		return
	_yield_glance(relative)
	var ads: float = _vm.gun.ads if _vm != null else 0.0
	var k: float = LOOK_SENSITIVITY * lerpf(1.0, ADS_LOOK_SCALE, ads) * lerpf(1.0, 0.22, _scope_k) * Ep2ArmoryState.aimed_look_scale(armory, ads, FPS_ADS_FOV)
	_look_yaw -= relative.x * k
	if fps_mode:
		_look_pitch = clampf(_look_pitch - relative.y * k, FPS_PITCH_MIN, FPS_PITCH_MAX)
	else:
		_look_pitch = clampf(_look_pitch - relative.y * k, LOOK_PITCH_MIN, LOOK_PITCH_MAX)
	if _vm != null:
		_vm.add_look(relative)


func jump() -> bool:
	if _elapsed < _listen_until or not has_player_control() or not _can_jump():
		return false
	if _player_pos.y <= _ground_y + 0.001:
		_vel_y = JUMP_VELOCITY
		_air_jumps = 0
		return true
	if _air_jumps < MAX_AIR_JUMPS:
		_air_jumps += 1
		_vel_y = JUMP_VELOCITY * 0.85
		return true
	return false


func _can_jump() -> bool:
	return true


## True when a living hostile is under the centre of the view (the HUD sight turns red). Each room answers from its own hit test.
func aim_on_target(_eye: Vector3, _dir: Vector3) -> bool:
	return false


## LMB: a round out of the Winchester in his hands. True when a shot left the barrel (not while a scripted beat has the
## controls, not mid lever-cycle, not on an empty chamber). What the shot MEANS is the chamber's `_on_player_shot()`.
func shoot() -> bool:
	if _vm == null or not has_player_control():
		return false
	return _vm.fire()


## RMB (held): aim down the sights. The woods' spy point overrides this with the spyglass.
func set_aim(on: bool) -> void:
	if _vm == null:
		return
	_vm.set_aim(on and has_player_control())


## R: load shells one at a time.
func reload() -> bool:
	if _vm == null or not has_player_control():
		return false
	return _vm.reload()


## The miner-rig / cover verbs belong to the protocol chambers: the root's E / S / dash are accepted and ignored here.
func start_rig(_payment: String = "") -> bool: return false
func early_claim() -> bool: return false
func take_cover() -> void: pass
func leave_cover() -> void: pass

# State the entry host / HUD read (the facility's vocabulary, so the host treats an interlude like any story room).
func get_beat() -> int: return _beat
func get_beat_name() -> String: return _beat_label(_beat)
func get_title_card() -> String: return title_card
func has_winchester() -> bool: return armory.owns(Ep2ArmoryState.WIN)
func get_molds_left() -> int: return 0
func get_btc_paid() -> int: return 1
func get_health() -> int: return 3        # the hideout's cap; a story room that can hurt (the bear woods) overrides it - same 3 hearts
## True in a room where Lil Blunt can be hurt: the HUD shows his hearts.
func _shows_health() -> bool: return false

## Use one of Dude's Chill Buds from the Tabs ledger. The room must confirm
## that it actually restored all three hearts before the stored item is spent. Rooms
## without health (and full-health rooms) keep the bud and say why.
func use_chill_bud() -> bool:
	if GameManager.chill_buds <= 0:
		if _hud != null and GameManager.chill_buds_unlocked:
			_hud.toast("NO CHILL BUDS - VISIT DUDE", 1.6)
		return false
	if not _heal_full():
		if _hud != null:
			_hud.toast("ALREADY FEELING CHILL", 1.6)
		return false
	if not GameManager.take_chill_bud():
		return false
	if _hud != null:
		_hud.toast("DUDE'S CHILL BUDS - THREE HEARTS RESTORED", 1.6)
	GameManager.save_session()
	return true

func _auto_bud_revive() -> bool:
	if GameManager.chill_buds <= 0 or not GameManager.take_chill_bud():
		return false
	auto_buds_used += 1
	if _hud != null:
		_hud.toast("DUDE'S CHILL BUD - BACK ON HIS FEET", 1.8)
	_sfx("heal")
	return true


var auto_buds_used: int = 0                  # evidence for tests and captures


## Room-specific healing hook. Base rooms have no damageable health, so they
## never consume a bud. A health room returns true only when it restored health.
func _heal_full() -> bool:
	return false

func get_ammo() -> int: return _vm.gun.rounds if _vm != null else 0
func get_reserve() -> int: return _vm.gun.reserve if _vm != null else 0
func get_gun() -> Ep2Winchester: return _vm.gun if _vm != null else null
func get_viewmodel() -> Ep2Viewmodel: return _vm
func get_hud() -> Ep2FpsHud: return _hud
func get_live_bear_count() -> int: return 0
func get_vest() -> float: return 0.0
func is_rig_started() -> bool: return false
func is_in_cover() -> bool: return false
func is_fps() -> bool: return fps_mode
func is_ads() -> bool: return _vm != null and _vm.is_ads()
func get_episode_mode() -> int: return Episode2Mode.Mode.FPS if fps_mode else Episode2Mode.Mode.HIDEOUT
func get_player_position() -> Vector3: return _player_pos
func get_look_yaw() -> float: return _look_yaw
func get_bull() -> Ep2Actor: return _bull
func is_resolved() -> bool: return _resolved
func is_running() -> bool: return _running
func is_show_active() -> bool: return _show_active
func get_line_hold() -> float: return _hold
func get_elapsed() -> float: return _elapsed
func get_camera() -> Camera3D: return _camera
func is_moving() -> bool: return _moving


func _resolve(extra: Dictionary = {}) -> void:
	if _resolved:
		return
	_resolved = true
	_running = false
	var res: Dictionary = {
		"story": true,
		"chamber": _chamber_id(),
		"gold_awarded": 0,
		"gold_forfeited": 0,
		"btc_paid": 0,
		"companion": "inferno_bull",
		"seconds": _elapsed,
	}
	res.merge(extra, true)
	chamber_cleared.emit(res)


func _chamber_id() -> String:
	return "interlude"


# --- movement ---------------------------------------------------------------------------------------------------------

func _move_player(delta: float) -> void:
	var fwd := Vector3(sin(_look_yaw), 0.0, cos(_look_yaw))
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var wish: Vector3 = fwd * _move_input.y + right * _move_input.x
	if wish.length_squared() > 1.0:
		wish = wish.normalized()
	_moving = wish.length_squared() > 0.0025
	if not _moving:
		return
	var speed: float = _current_speed()
	var next: Vector3 = _kept_near(_player_pos, _collide(_player_pos + wish * speed * delta))
	if _elapsed < _listen_until and next.is_equal_approx(_player_pos):
		_moving = false
		return
	_player_pos.x = next.x
	_player_pos.z = next.z
	_player_yaw = lerp_angle(_player_yaw, atan2(wish.x, wish.z), clampf(12.0 * delta, 0.0, 1.0))
	_walk_phase += delta * (13.0 if _run_input else 9.5)


## A man who is speaking to Lil Blunt keeps him: he may look about, step round him and come closer, and no step takes him away.
const KEEP_R := 3.2                        # m from the speaker he moves freely in; from further off he can only come nearer
const PRESENCE_R := 10.0                   # further off than this nobody is speaking to him face to face


## Where the man who keeps Lil Blunt now stands (world), or Vector3.INF. A room with such people overrides it.
func _kept_by() -> Vector3:
	return Vector3.INF


## A line holds his feet, but he is still too far off to talk: he may walk up to the speaker. A room with such people overrides it.
func _may_walk_up() -> bool:
	return false


func _kept_near(from: Vector3, to: Vector3) -> Vector3:
	var who: Vector3 = _kept_by()
	if who == Vector3.INF:
		return to
	var at := Vector2(who.x, who.z)
	var was: float = at.distance_to(Vector2(from.x, from.z))
	var most: float = maxf(KEEP_R, was)
	var out: Vector2 = Vector2(to.x, to.z) - at
	if was > PRESENCE_R or out.length() <= most:
		return to
	var round_him: Vector2 = at + out.normalized() * most
	var held: Vector3 = _collide(Vector3(round_him.x, to.y, round_him.y))
	return held if at.distance_to(Vector2(held.x, held.z)) <= most + 0.01 else from


## Shift on horseback pushes the horse into a gallop: its own pace times this.
const HORSE_SPRINT := 1.75
const HORSE_TOP := 13.0                    # m/s: a flat-out gallop


## True while he rides (rooms with a horse override it): the horse's pace is walk_speed, and Shift gallops it.
func _on_horseback() -> bool:
	return false


func _current_speed() -> float:
	var base: float = RUN_SPEED if _run_input else walk_speed
	if _on_horseback():
		base = minf(walk_speed * HORSE_SPRINT, maxf(walk_speed, HORSE_TOP)) if _run_input else walk_speed
	return base * lerpf(1.0, ADS_MOVE_SCALE, _vm.gun.ads if _vm != null else 0.0) * hit_reaction.speed_scale()


## His own legs are carrying him (not a horse, a quad, a ladder or a mounted gun).
func _on_foot() -> bool:
	return not _on_horseback()


## What is under his boots, for the sound of them: "leaf", "dirt", "wood" or "stone".
func _foot_surface() -> String:
	return "dirt"


## Nothing is after him: he can afford to stop and sigh.
func _is_calm() -> bool:
	return true


var stride: Ep2Stride = null


func _tick_stride(delta: float) -> void:
	if stride == null:
		stride = Ep2Stride.new()
		stride.name = "Stride"
		add_child(stride)
	var control: bool = has_player_control()
	var line: String = stride.step(delta, _player_pos, _player_pos.y - _ground_y, control and _on_foot(), _run_input, _foot_surface(),
		control or _show_active, control and not _show_active and _hold <= 0.0 and _queued_line == "", _is_calm())
	if line != "":
		_hold = Ep2Stride.stream(line).get_length()
		line_spoken.emit(line)
		AudioManager.play_voice(line, Ep2Stride.stream(line))


func _update_vertical(delta: float) -> void:
	if _player_pos.y <= _ground_y and _vel_y <= 0.0:
		_player_pos.y = _ground_y
		_vel_y = 0.0
		return
	_vel_y -= GRAVITY * delta
	_player_pos.y += _vel_y * delta
	if _player_pos.y <= _ground_y:
		_player_pos.y = _ground_y
		_vel_y = 0.0
		_air_jumps = 0


## Move the ground the player stands on (a lift): he rides it unless he is airborne.
func _set_ground(y: float) -> void:
	var grounded: bool = _player_pos.y <= _ground_y + 0.02 and _vel_y <= 0.0
	_ground_y = y
	if grounded or _player_pos.y < y:
		_player_pos.y = y
		_vel_y = 0.0


# --- camera -----------------------------------------------------------------------------------------------------------

func _update_camera(delta: float) -> void:
	if _camera == null or not is_instance_valid(_camera):
		return
	if _cam_goal_active:
		# a DIRECTOR shot (the hidden lever, the leaves coming off): the cinema camera sees Lil Blunt's body, rifle at his hip
		_set_eye_view(false)
		var t: float = 1.0 if _cam_snap else clampf(2.4 * delta, 0.0, 1.0)
		_camera.position = _camera.position.lerp(_cam_goal_pos, t)
		_camera.fov = lerpf(_camera.fov, _cam_goal_fov, clampf(4.0 * delta, 0.0, 1.0) if not _cam_snap else 1.0)
		if _camera.position.distance_squared_to(_cam_goal_look) > 1e-4:
			_camera.look_at(_cam_goal_look, Vector3.UP)
		_cam_snap = false
		return
	if fps_mode:
		_set_eye_view(true)
		_apply_look_goal(delta)
		_fps_camera(delta)
		return
	_follow_camera(delta)


## Turn the player's eye toward `p` (first person, the rifle stays in view). While a show blocks the controls it holds until
## `release_look()`; while he has the controls it is a glance that his own look input, arrival or GLANCE_S ends.
func look_toward(p: Vector3, rate: float = 2.4) -> void:
	_look_goal_on = true
	_look_goal_t = 0.0
	_look_goal_input = 0.0
	_look_goal = p
	_look_goal_rate = rate


func release_look() -> void:
	_look_goal_on = false


## True while a scripted look goal is turning the eye (the gates read it).
func look_goal_on() -> bool:
	return _look_goal_on


## The player's own look input takes the view back from a glance. Rooms that override `look()` without calling the base call this.
func _yield_glance(relative: Vector2) -> void:
	if not _look_goal_on:
		return
	_look_goal_input += relative.length()
	if _look_goal_input >= GLANCE_YIELD_PX:
		release_look()


func _apply_look_goal(delta: float) -> void:
	if not _look_goal_on:
		return
	var eye := Vector3(_player_pos.x, _player_pos.y + eye_height, _player_pos.z)
	var d: Vector3 = _look_goal - eye
	if d.length() < 0.5:
		return
	var k: float = 1.0 - exp(-_look_goal_rate * delta)
	_look_yaw = lerp_angle(_look_yaw, atan2(d.x, d.z), k)
	var pitch: float = clampf(atan2(d.y, Vector2(d.x, d.z).length()), FPS_PITCH_MIN, FPS_PITCH_MAX)
	_look_pitch = lerpf(_look_pitch, pitch, k)
	if has_player_control():
		_look_goal_t += delta
		var off: float = maxf(absf(angle_difference(_look_yaw, atan2(d.x, d.z))), absf(pitch - _look_pitch))
		if _look_goal_t >= GLANCE_S or off <= GLANCE_ARRIVED:
			release_look()


## FIRST PERSON: the camera IS Lil Blunt's eye (mouse look, the kick lifts the view, a little walk bob), fov 78, ADS ~1.3x.
func _fps_camera(_delta: float) -> void:
	var ads: float = _vm.gun.ads if _vm != null else 0.0
	var bob: float = (sin(_walk_phase) * 0.035 if _moving else 0.0) * lerpf(1.0, 0.25, ads)
	_camera.position = Vector3(_player_pos.x, _player_pos.y + eye_height, _player_pos.z) + Vector3(0.0, bob, 0.0)
	var kick: float = _vm.cam_kick if _vm != null else 0.0
	var pitch: float = clampf(_look_pitch + kick + hit_reaction.pitch, -1.4, 1.4)         # the kick lifts the VIEW, not the aim point
	var cp: float = cos(pitch)
	var yaw: float = _look_yaw + hit_reaction.yaw
	var dir := Vector3(sin(yaw) * cp, sin(pitch), cos(yaw) * cp)
	_camera.look_at(_camera.position + dir, Vector3.UP)
	_apply_hit_roll()
	var ads_k: float = ads * ads * (3.0 - 2.0 * ads)
	var fov: float = Ep2ArmoryState.aimed_fov(armory, ads_k, FPS_FOV, FPS_ADS_FOV)
	if _scope_k > 0.0:
		fov = lerpf(fov, _scope_fov, _scope_k)
	_camera.fov = fov


## The hit's roll, after the room's look_at (a room with its own `_fps_camera` calls this too).
func _apply_hit_roll() -> void:
	if absf(hit_reaction.roll) > 0.0001 and _camera != null:
		_camera.rotate_object_local(Vector3(0.0, 0.0, 1.0), hit_reaction.roll)


# --- getting hit ------------------------------------------------------------------------------------------------------------------

func react_to_hit(cause: String, from: Vector3 = Vector3.INF) -> void:
	var r: Dictionary = hit_reaction.hit(cause, _look_yaw, _player_pos, from)
	if str(r["sfx"]) != "":
		_sfx(str(r["sfx"]))
	if str(r["grunt"]) != "":
		_sfx("voice/" + str(r["grunt"]))      # an SFX voice: a grunt never cuts the line someone is speaking (play_voice would)
	if bool(r["spoil"]) and _vm != null and _vm.gun is Ep2Bow and (_vm.gun as Ep2Bow).drawing:
		_vm.gun.cancel_reload()                # the draw is spoiled; the arrow stays on the string
	if _hud != null:
		_hud.hurt(0.2 if cause == "coat" else 0.55)


## Whole hearts a bullet takes now. Under the golden coat it only wears the heart he is on, which goes when it is worn through.
func _bullet_hearts() -> int:
	_heart_worn += armory.bullet_cost()
	if _heart_worn < 0.999:
		return 0
	_heart_worn = 0.0
	return 1


## A claw's shove moves him only while he is on his own feet (a room that carries him - a vehicle, a glide - says no).
func _can_be_shoved() -> bool:
	return true


## A round the cover, a wall or the sandbags took: a small flinch toward nothing, no heart, no grunt.
func react_near_miss(from: Vector3 = Vector3.INF) -> void:
	hit_reaction.hit("near_miss", _look_yaw, _player_pos, from)


## One heart left: his heartbeat is heard until he is healed or the attempt ends (the HUD pulses the screen edge with it).
func _tick_heartbeat() -> void:
	var low: bool = _running and not _resolved and _shows_health() and get_health() == 1
	if low and _heartbeat == null:
		_heartbeat = _loop_player("res://src/assets/sounds/ep2_film_heartbeat.mp3", -10.0)
		_heartbeat.play()
	elif not low and _heartbeat != null:
		_heartbeat.queue_free()
		_heartbeat = null
	if _hud != null:
		_hud.low_health = low


## The horse he brought into a room that has none of its own (Ep2WorldRoutes), null when he came on foot.
var ridden_in: Node3D = null
var _rein_hand: Ep2ReinHand = null


## The horse whose reins he has: [horse, is he leading it on foot]. Empty when he has none. A room with its own horse overrides it.
func _reins() -> Array:
	return [ridden_in, false] if is_instance_valid(ridden_in) else []


func get_rein_hand() -> Ep2ReinHand:
	return _rein_hand


func _tick_reins(delta: float) -> void:
	var r: Array = _reins()
	if _rein_hand == null:
		if r.is_empty() or _camera == null: return
		_build_rein_hand()
	_rein_hand.step(delta, r[0] if not r.is_empty() else null, not r.is_empty() and bool(r[1]), _vm, _camera, _look_yaw)


func _build_rein_hand() -> void:
	if _rein_hand != null: return
	_rein_hand = Ep2ReinHand.new()
	_rein_hand.build()
	add_child(_rein_hand)


## Eye camera (rifle + HUD, no body) versus director camera (body + held rifle, no viewmodel, no HUD).
func _set_eye_view(on: bool) -> void:
	_fps_view_on = on
	if _player_node != null and is_instance_valid(_player_node):
		_player_node.visible = not on
	if _vm != null:
		_vm.set_shown(on)
	if _hud != null:
		_hud.visible = on


## A room built ahead of the player (behind the current chamber, or seen through its doorway) holds no Lil Blunt: in first person
## the body is only drawn for a director shot, and he has not entered yet.
func _hide_unentered_body() -> void:
	if fps_mode and _player_node != null and is_instance_valid(_player_node):
		_player_node.visible = false


## Build the Winchester viewmodel on the camera and the first-person HUD (ammo, crosshair).
func _build_first_person() -> void:
	if _vm != null:
		return
	for s in _first_person_steps():
		(s as Callable).call()


## A room in the sun lights the held gun in its last build step, so the shaders for it are prepared with the room and not in the frame he
## enters. Rooms under a roof leave this false.
func _gun_in_the_sun() -> bool:
	return false


## The held gun takes no world shadows and has its own light in the open.
func _light_viewmodel() -> void:
	if _vm != null:
		_vm.set_world_shadows(false)
		_vm.set_own_light(Ep2SharedFacts.VM_KEY_ENERGY, _sun)


func _first_person_steps() -> Array:
	var steps: Array = _hold_steps(Ep2Viewmodel.MODELS, true)
	steps.append(_begin_viewmodel)
	for i in Ep2Viewmodel.ATTACH_STEPS:
		steps.append(_attach_viewmodel.bind(i))
	steps.append(_build_fps_hud)
	return steps


func _begin_viewmodel() -> void:
	if _vm != null or _camera == null:
		return
	_vm = Ep2Viewmodel.new()
	_vm.name = "Viewmodel"
	add_child(_vm)
	_vm.bind_armory(armory)


func _attach_viewmodel(i: int) -> void:
	if _vm != null:
		_vm.attach_step(_camera, i)


func _build_fps_hud() -> void:
	if _vm == null or _hud_layer != null:
		return
	_vm.set_exposure(viewmodel_exposure)
	_vm.fired.connect(_on_player_shot)
	_vm.fired.connect(_round_at_train)
	_vm.pickaxe_landed.connect(_pickaxe_landed)
	_vm.dry_fired.connect(func() -> void:
		if _hud != null:
			_hud.toast("EMPTY  -  NO RESERVE" if _vm.gun.reserve == 0 else "OUT OF ROUNDS  -  PRESS R", 1.6))
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 12
	add_child(_hud_layer)
	_hud = Ep2FpsHud.new()
	_hud.mag = Ep2Winchester.MAG
	_hud.show_ammo = true
	_hud.show_crosshair = true
	_hud_layer.add_child(_hud)
	_hud.bind_armory(armory)
	_hud.weapon_selected.connect(select_weapon)
	_hud.armory_requested.connect(toggle_armory)
	_hud.chill_bud_requested.connect(use_chill_bud)


## One physics step of the rifle and the HUD numbers.
func _tick_viewmodel(delta: float) -> void:
	if _vm == null:
		return
	if _vm.gun is Ep2Bow and not has_player_control():
		_vm.gun.cancel_reload()
	_vm.lowered = _viewmodel_lowered()
	_vm.hit_offset = hit_reaction.weapon_offset()
	_vm.hit_twist = hit_reaction.weapon_twist()
	_vm.step(delta, _moving, _run_input and _moving, _walk_phase)
	if _hud != null:
		_hud.spread_deg = _vm.gun.spread_deg(_moving, _player_pos.y > _ground_y + 0.05)
		_hud.ads = maxf(_vm.gun.ads, _scope_k)
		_hud.scope = _vm.scope_k()
		var armed: bool = armory == null or armory.equipped != Ep2ArmoryState.PICK
		_hud.on_target = armed and has_player_control() and _camera != null and aim_on_target(_camera.global_position, -_camera.global_transform.basis.z)
		_hud.mounted_gun = false
		if armed:
			_hud.set_ammo(_vm.gun.rounds, _vm.gun.reserve, _vm.gun.capacity)
		else:
			_hud.pick_recovery = _vm.pick_recovery()
		_hud.health = get_health()
		_hud.heart_worn = _heart_worn
		_hud.health_max = 3
		_hud.show_health = _shows_health()
		_hud.hit_arc_t = hit_reaction.arc_t
		_hud.hit_arc_angle = hit_reaction.hud_angle
	_tick_heartbeat()


func _follow_camera(delta: float) -> void:
	var target: Vector3 = Vector3(_player_pos.x, _player_pos.y + cam_height, _player_pos.z)
	var cp: float = cos(_look_pitch)
	var dir := Vector3(sin(_look_yaw) * cp, sin(_look_pitch), cos(_look_yaw) * cp)
	var want: Vector3 = target - dir * cam_distance + Vector3(0.0, 0.25, 0.0)
	want = want.clamp(camera_min, camera_max)
	want.y = maxf(want.y, _ground_y + 0.5)
	_camera.position = _camera.position.lerp(want, clampf(10.0 * delta, 0.0, 1.0))
	_camera.fov = lerpf(_camera.fov, _cam_fov_follow, clampf(6.0 * delta, 0.0, 1.0))
	var look_at_p: Vector3 = target + dir * 2.0
	if _camera.position.distance_squared_to(look_at_p) > 1e-4:
		_camera.look_at(look_at_p, Vector3.UP)


## Cut the camera to a director shot (smoothly unless `snap`). Pass `release_camera()` to return to following Lil Blunt.
func set_camera_shot(pos: Vector3, look_at_point: Vector3, fov: float = 62.0, snap: bool = false) -> void:
	_cam_goal_active = true
	_cam_goal_pos = pos
	_cam_goal_look = look_at_point
	_cam_goal_fov = fov
	_cam_snap = snap


func release_camera() -> void:
	_cam_goal_active = false


# --- actors -----------------------------------------------------------------------------------------------------------

func _animate(delta: float) -> void:
	if _player_node == null or not is_instance_valid(_player_node):
		return
	if fps_mode and _fps_view_on:
		_player_yaw = _look_yaw                       # the body (hidden now) already faces where he is looking
	elif _show_active and not _moving and _bull != null:
		var to_bull: float = atan2(_bull.position.x - _player_pos.x, _bull.position.z - _player_pos.z)
		_player_yaw = lerp_angle(_player_yaw, to_bull, clampf(5.0 * delta, 0.0, 1.0))
	if _hop_v != 0.0 or _hop_y > 0.0:
		_hop_v -= 15.0 * delta
		_hop_y = maxf(0.0, _hop_y + _hop_v * delta)
		if _hop_y <= 0.0:
			_hop_v = 0.0
	var breath: float = 0.010 * sin(_anim_t * 2.1)
	var sway: float = 0.0 if _hero_anim else (sin(_walk_phase) * 0.07 if _moving else 0.02 * sin(_anim_t * 0.9))
	_player_node.basis = Basis.from_euler(Vector3(0.0, _player_yaw, sway)).scaled(Vector3(1.0, 1.0 + breath, 1.0))
	_player_node.position = Vector3(_player_pos.x, _player_pos.y + _hop_y, _player_pos.z)
	if _hero_anim:
		var clip: String = ""
		if _moving and _player_pos.y <= _ground_y + 0.001:
			clip = "run" if _run_input else "walk"
		if clip != _hero_clip:
			_hero_clip = clip
			if clip == "":
				_hero_anim.pause()
			else:
				_hero_anim.play(clip, 0.15)
				_hero_anim.speed_scale = 1.25 if clip == "run" else 1.7
		if _player_pose:
			_player_pose.legs_free = clip != ""


func _sync_visuals() -> void:
	if _player_node and is_instance_valid(_player_node):
		_player_node.position = Vector3(_player_pos.x, _player_pos.y, _player_pos.z)


## Lil Blunt: the rigged hero with the walk / run clips, a key light, and the Winchester slung on his back.
func _player_steps() -> Array:
	return _hold_steps([RunnerView.HERO_MODEL, SmeltingFacilityChamber.HERO_WALK_CLIP, SmeltingFacilityChamber.HERO_RUN_CLIP, HELD_RIFLE], true) \
		+ [_build_hero, _build_hero_clips, _build_hero_pose, _build_hero_hold]


var _hero_model: Node3D = null
func _build_hero() -> void:
	var root := Node3D.new()
	root.name = "Player"
	root.position = _player_pos
	_visuals.add_child(root)
	_player_node = root
	var hero: Node3D = null
	if ResourceLoader.exists(RunnerView.HERO_MODEL):
		hero = (load(RunnerView.HERO_MODEL) as PackedScene).instantiate() as Node3D
	if hero == null:
		var pm := BoxMesh.new()
		pm.size = Vector3(0.7, 1.7, 0.7)
		var box := MeshInstance3D.new()
		box.mesh = pm
		box.material_override = Ep2Palette.make("leaf_green")
		box.position = Vector3(0.0, 0.85, 0.0)
		root.add_child(box)
		return
	_hero_model = hero
	hero.scale = Vector3(-PLAYER_SCALE, PLAYER_SCALE, PLAYER_SCALE)
	root.add_child(hero)
	for ap in hero.find_children("*", "AnimationPlayer", true, false):
		(ap as AnimationPlayer).stop()
		if _hero_anim == null:
			_hero_anim = ap


func _build_hero_clips() -> void:
	if _hero_anim:
		_add_hero_clip("walk", SmeltingFacilityChamber.HERO_WALK_CLIP)
		_add_hero_clip("run", SmeltingFacilityChamber.HERO_RUN_CLIP)
		if not _hero_anim.has_animation("walk"):
			_hero_anim = null


func _build_hero_pose() -> void:
	var hero: Node3D = _hero_model
	if hero == null:
		return
	var sks: Array = hero.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		_player_skel = sks[0]
		_player_pose = RunnerArmRest.new()
		_player_pose.body_frame = true
		_player_pose.standing = true
		_player_pose.head_back = 0.25
		_player_pose.spine_back = 0.04
		_player_pose.gun_upper = Vector3(0.25, -0.95, 0.25)
		_player_pose.gun_fore = Vector3(0.75, -0.35, 0.2)
		_player_pose.gun_barrel = Vector3(0.85, -0.45, 0.1)
		_player_pose.pick_upper = Vector3(0.3, -0.9, 0.3)
		_player_pose.pick_fore = Vector3(0.55, 0.8, 0.1)
		_player_pose.pick_handle = Vector3(-0.45, 0.85, 0.3)
		_player_skel.add_child(_player_pose)
	RunnerView.self_light(hero, 0.08, Color(1.0, 0.86, 0.66))
	RunnerView.brighten_hero(hero)
	var key := OmniLight3D.new()
	key.light_color = Color(1.0, 0.84, 0.62)
	key.light_energy = 1.0
	key.omni_range = 4.5
	key.position = Vector3(0.8, 2.2, -1.2)
	_player_node.add_child(key)


func _build_hero_hold() -> void:
	if _hero_model != null:
		Ep2GoldCoat.on_body(_hero_model)
		_hold_rifle(_player_node)


const HELD_RIFLE := "res://src/episode2/assets/weapons/winchester_1886_founder.glb"
func _hold_rifle(root: Node3D) -> void:
	var path: String = HELD_RIFLE
	if not ResourceLoader.exists(path):
		return
	var rifle: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	if rifle == null:
		return
	rifle.name = "HeldRifle"
	rifle.scale = Vector3.ONE * 0.8
	rifle.position = HELD_RIFLE_POS
	rifle.rotation = HELD_RIFLE_ROT
	root.add_child(rifle)
	_held_rifle = rifle
	_held_revolver = Ep2RemingtonView.make_held()   # gun only: the director shows the hero's own hand
	_held_revolver.name = "HeldRevolver"
	_held_revolver.scale = Vector3.ONE * 0.8
	_held_revolver.position = HELD_RIFLE_POS
	_held_revolver.rotation = HELD_RIFLE_ROT
	root.add_child(_held_revolver)
	_sync_held_weapon()


func _add_hero_clip(clip_name: String, path: String) -> void:
	if _hero_anim == null or not ResourceLoader.exists(path):
		return
	var src: Node = (load(path) as PackedScene).instantiate()
	var aps: Array = src.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		var sp: AnimationPlayer = aps[0]
		var list: PackedStringArray = sp.get_animation_list()
		if not list.is_empty():
			var anim: Animation = sp.get_animation(list[0]).duplicate(true)
			anim.loop_mode = Animation.LOOP_LINEAR
			var lib: AnimationLibrary = _hero_anim.get_animation_library("")
			if lib and not lib.has_animation(clip_name):
				lib.add_animation(clip_name, anim)
	src.free()


## Inferno Bull: rigged, with the walk / run clips, matte PBR and a visible, solid body (skills ep2-solid-models, ep2-bull-rest-pose).
const BULL_TURN_MAX := 6.5       # rad/s: a big man turns about in half a second, he never whips round
func _build_bull(pos: Vector3, facing: float = 0.0) -> Ep2Actor:
	var b := Ep2Actor.new()
	b.name = "InfernoBull"
	b.position = pos
	b.body_radius = 0.55                         # K2: Inferno is a solid body
	b.turn_max = BULL_TURN_MAX
	_visuals.add_child(b)
	var ok: bool = b.setup(SmeltingFacilityChamber.BULL_RIG_MODEL, BULL_RIG_H, BULL_HEIGHT,
		{"walk": SmeltingFacilityChamber.BULL_WALK_CLIP, "run": SmeltingFacilityChamber.BULL_RUN_CLIP}, [BULL_IDLE])
	if not ok:
		var bm := BoxMesh.new()
		bm.size = Vector3(1.4, 2.4, 1.0)
		var fb := MeshInstance3D.new()
		fb.mesh = bm
		fb.material_override = Ep2Palette.make("bandit")
		fb.position = Vector3(0, 1.2, 0)
		b.add_child(fb)
		return b
	Ep2BullGait.install(b)
	b.idle_clip = BULL_IDLE
	b.facing = facing
	b.rotation.y = facing
	b.play(BULL_IDLE, 1.0, 0.0)
	_fix_bull_materials(b.model)
	Ep2BullHero.dress(b)    # sheet stance: arms at rest while walking, his rifle vertical in the left fist (ep2-bull-repose-hero)
	return b


static func _fix_bull_materials(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		for i in m.mesh.get_surface_count():
			var src: Material = m.mesh.surface_get_material(i)
			if src is StandardMaterial3D:
				var d: StandardMaterial3D = (src as StandardMaterial3D).duplicate()
				d.cull_mode = BaseMaterial3D.CULL_DISABLED
				d.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				d.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
				d.resource_name = "InfernoBullRestoredPBR"
				if not Ep2BullHero.PAINTED_GLB:    # the painted Bull carries its own UV-matched textures
					d.albedo_texture = preload("res://src/episode2/assets/textures/bull_albedo.jpg")
					d.metallic_texture = preload("res://src/episode2/assets/textures/bull_metal_rough.png")
					d.roughness_texture = d.metallic_texture
					d.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
					d.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
					d.metallic = 0.65
					d.metallic_specular = 0.25
					d.roughness = 1.0
					d.normal_enabled = true
					d.normal_texture = preload("res://src/episode2/assets/textures/bull_normal.png")
					d.normal_scale = 0.65
				d.rim_enabled = true
				d.rim = 0.12
				d.rim_tint = 0.5
				d.emission_enabled = true
				d.emission = Color(1.0, 0.78, 0.55)
				d.emission_texture = d.albedo_texture
				d.emission_energy_multiplier = 0.04 if Ep2BullHero.PAINTED_GLB else 0.1    # 0.35 fogged the painted figure
				d.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				m.set_surface_override_material(i, d)


# --- set-building helpers -----------------------------------------------------------------------------------------------

func _tex(path: String, tint: Color, uv_scale: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = 0.9
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * uv_scale
	return m


func _plain(c: Color, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _glow(c: Color, energy: float = 2.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	(parent if parent != null else _visuals).add_child(mi)
	return mi


func _cyl(r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, parent: Node3D = null, sides: int = 12) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = sides
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	(parent if parent != null else _visuals).add_child(mi)
	return mi


func _sphere(r: float, pos: Vector3, mat: Material, parent: Node3D = null, squash: float = 1.0) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0 * squash
	sm.radial_segments = 10
	sm.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	(parent if parent != null else _visuals).add_child(mi)
	return mi


func _lantern(pos: Vector3, energy: float = 3.2, rng: float = 12.0, parent: Node3D = null) -> void:
	var holder := Node3D.new()
	holder.position = pos
	(parent if parent != null else _visuals).add_child(holder)
	if ResourceLoader.exists(LANTERN_MODEL):
		var l: Node3D = (load(LANTERN_MODEL) as PackedScene).instantiate() as Node3D
		if l:
			l.scale = Vector3.ONE * 0.55
			holder.add_child(l)
	var o := Ep2Palette.make_lantern_light()
	o.light_energy = energy
	o.omni_range = rng
	holder.add_child(o)


func _soft_blob() -> GradientTexture2D:
	if _soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = g
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(1.0, 0.5)
		_soft_tex.width = 64
		_soft_tex.height = 64
	return _soft_tex


func _particles(amount: int, lifetime: float, color: Color, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft_blob()
	q.material = m
	p.mesh = q
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.emitting = true
	return p


func bind_armory(state: Ep2ArmoryState) -> void:
	if armory.changed.is_connected(_sync_held_weapon):
		armory.changed.disconnect(_sync_held_weapon)
	armory = state
	armory.changed.connect(_sync_held_weapon)
	_sync_held_weapon()
	if _vm != null:
		_vm.bind_armory(state)
	if _hud != null:
		_hud.bind_armory(state)


func armory_open() -> bool:
	return _hud != null and _hud.armory_open


func select_weapon(id: String) -> bool:
	if not _running or _resolved or _show_blocks_control:
		return false
	var selected: bool = armory.select(id)
	_sync_held_weapon()
	if selected and _hud != null:
		_hud.toast(Ep2ArmoryState.display_name(id), 1.0)
	return selected


func select_previous_weapon() -> bool:
	return select_weapon(armory.previous)


func toggle_armory() -> void:
	if _hud == null or not _running or _resolved or _show_blocks_control:
		return
	_hud.toggle_armory()
	_move_input = Vector2.ZERO
	_run_input = false
	set_aim(false)


func _sync_held_weapon() -> void:
	if _held_rifle != null:
		_held_rifle.visible = armory.owns(Ep2ArmoryState.WIN) and armory.equipped == Ep2ArmoryState.WIN
	if _held_revolver != null:
		_held_revolver.visible = armory.owns(Ep2ArmoryState.REM) and armory.equipped == Ep2ArmoryState.REM
