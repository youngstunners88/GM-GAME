class_name Ep2LoganSkiff
extends Node3D
## Logan and his boat: he walks to it, steps in over the stern, rows out, ships the oars, picks up his rod and fishes - cast, wait, bite,
## strike, reel, cast again. Called ashore he does it all in reverse and walks home.
enum State { MOORED, WALK_TO_BOAT, BOARD, ROW, FISH, SETTLE, UNSETTLE, ROW_HOME, LAND, WALK_HOME }
## Settle timeline (seconds from the last stroke). Each step has its own window so a viewer can read it.
const SETTLE_LIFT_END := 0.7        # blades come up out of the water, hands still on the grips
const SETTLE_SHIP_END := 1.9        # oars swing in and lie along the gunwales
const SETTLE_HANDS_END := 3.2       # he leans down and his right hand closes on the rod lying by his boot
const SETTLE_RAISE_END := 4.6       # the rod comes up
const SETTLE_SECONDS := 5.2         # his left hand is on the reel and the float hangs from the tip
const SHIP_YAW := 1.32              # shipped oar swing (rad): blade alongside the hull, out of the water
const DRIFT_SECONDS := 1.5          # the boat coasts to a stop after the last stroke
const ROW_SECONDS := 22.0
## One fishing cycle (seconds): the cast, the wait, the bite, the strike, the reel, a breath.
const CAST_RELEASE := 1.42          # the line leaves the rod on the forward stroke
const CAST_FLIGHT := 1.2
const CAST_END := 3.2
const BITE_AT := 15.0
const STRIKE_AT := 15.6
const REEL_AT := 16.1
const REEL_END := 20.8
const CYCLE_SECONDS := 22.0
const FISH_CYCLES := 2              # how many casts before he rows on (never, once `hold_fishing`)
const CAST_REACH := 6.4             # metres from his seat to where the float lands
const LINE_HANG := 0.5              # line out while the float hangs from the tip
const LINE_STOWED := 0.05
## Where he sits fishing on the return from the ridge: open water, in view of the shore path down from the overlook, rod out over the lake.
const FISH_SPOT := Vector3(6.5, -0.15, 26.0)
const FISH_YAW := -1.28             # boat -Z (his rod) points east over the lake, slightly south: a three-quarter view from the path
const MODEL := "res://src/episode2/extras/lake/rowing_skiff.glb"
const SHORE_YAW := 1.75              # boat -Z points at the bank: he fishes facing whoever comes down the path
const SPLASH := "res://src/episode2/extras/audio/river/body_splash.wav"
const WATER_Y := -0.18
const MOOR := Vector3(2.2, -0.15, 13.0)
const EMPTY_RISE := 0.025           # an empty boat rides this much higher
const STROKE_SECONDS := 2.7
const HOME_STROKE_SECONDS := 1.9
## The loaded boat has weight: only a blade in the water drives or turns her, and the water slows her all the time.
const DRIVE_PULL := .68             # m/s2 at the hardest of the stroke, both oars
const GLIDE_DRAG := .55             # 1/s: she runs on between strokes and after the last one
const KEEL_DRAG := 3.0              # 1/s: sliding sideways dies much faster than running ahead
const TURN_PULL := .75              # rad/s2 at the hardest of the stroke, all the work on one oar
const TURN_DRAG := .8
const WAY_NEAR := 1.2               # close enough to a turning point to steer for the next
const TRIM_LEAN := .055             # rad of trim for each rad he leans: his weight moves bow and stern
const TRIM_SURGE := .012            # rad of bow lift at the hardest of the stroke
const HOME_GATHER := .7             # m/s2, rowing home
const HOME_SPIN := 1.1              # rad/s2
const HOME_SPEED := 1.25
const HOME_TURN := 0.9              # rad/s, one oar forward and one back
const HOME_BEND := [Vector3(6.5, 0, 15.2), Vector3(2.2, 0, 15.2)]   # he turns the boat at the first point and backs in round the second
const WALK_SPEED := 1.2
const SONG := "logan_boat_song"
const SONG_LEAD := .12              # the take before its first word: that word lands as the blades go in, and each line takes one stroke
const SONG_REACH := 10.0            # metres at full level: a man singing across still water
const SONG_DUCK_DB := -8.0
const SONG_FADE := .3
const BOARD_SECONDS := 5.6
const DOCK_STAND := Vector3(2.08, 0, 11.0)
const ANKLE := 0.124
const STAND_HIP := 0.95
var state: int = State.MOORED
var ready_art: bool = false
var circuit_distance: float = 0.0
var stroke_phase: float = 0.0
var board_blend: float = 0.0
var boat: Node3D
var actor: Ep2TownFolk
var oars: Array[Node3D] = []
var grips: Array[Node3D] = []
var blades: Array[Node3D] = []
var hull_widths := PackedFloat32Array()
## Set by start_fishing_now(): he keeps fishing for the whole visit instead of rowing on.
var hold_fishing: bool = false
## False while anybody has something to say at the lake: he does not start singing, and he breaks off.
var may_sing: bool = true
## How many times he has thrown the line out this visit.
var casts: int = 0
var _seat: Node3D
var _floor: Node3D
var _stern: Node3D
var _rope: MeshInstance3D
var _sk: Skeleton3D
var _rig: Ep2ContactRig
var _rest: Dictionary = {}
var _ids: Dictionary = {}
var _palms: Dictionary = {}
var _hip_actor := Vector3.ZERO
var _lean: float = 0.0
var _water_material: ShaderMaterial
var _shore_mark := Vector3.ZERO
var _time: float = 0.0
var _route_i: int = 0
var _route: Array[Vector3] = [Vector3(9, 0, 14.5), Vector3(13, 0, 25), Vector3(8, 0, 31), Vector3(6.5, 0, 24)]
var _walk_out: Array[Vector3] = [Vector3(-2.7, 0, 9.5), Vector3(1.2, 0, 10.1), DOCK_STAND]
var _called: bool = false
var _stand_t: float = 0.0
var _home_leg: int = 0
var _home_s: float = 0.0
var _fish_t := 0.0
var _fish_c := 0.0
var _rowing_t := 0.0
var _rod: Node3D
var _rod_segments: Array[Node3D] = []
var _crank: Node3D
var _line_mesh: MeshInstance3D
var _bobber: MeshInstance3D
var _hooked: MeshInstance3D
var _hooked_drop: Vector3 = Vector3.INF
var _ripples: Ep2WaterRipples
var _ripple_t: float = 0.0
var _fish_grips: Array[Node3D] = []     # left hand on the reel's crank, right hand on the cork
var _wake: MeshInstance3D
var _settle_t: float = 0.0
var _oar_from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _hand_blend: float = 0.0        # 0 = palms on the oar grips, 1 = the right palm on the rod
var _rod_raise: float = 0.0         # 0 = rod lying in the boat, 1 = fishing angle
var _cast: float = 0.0              # 0 = line reeled in, 1 = float on the water
var _rod_bend: float = 0.0
var _crank_turn: float = 0.0
var _lure: Vector3 = Vector3.ZERO
var _lure_v: Vector3 = Vector3.ZERO
var _line_out: float = LINE_STOWED
var _flying: bool = false
var _flinch_t: float = -1.0
var _rock: float = 0.0
var _step: float = 0.0
var _way: Vector3 = Vector3.ZERO    # the boat's speed over the water
var _spin: float = 0.0              # rad/s
var _steer: float = 0.0             # -1 all the work on his left-hand oar .. +1 on his right-hand one
var _trim: float = 0.0
var _voice: AudioStreamPlayer3D
var _voice_fade: Tween
var _sung: bool = false             # once for each time he rows
const OAR_RATE := 2.6                 # rad/s


func build(parent: Node3D, logan: Ep2TownFolk, water: ShaderMaterial = null) -> bool:
	_water_material = water
	actor = logan
	if actor != null and not ready_art: _shore_mark = actor.position
	if ready_art or actor == null or not Ep2Extras.has(MODEL): return ready_art
	name = "LogansWorkingSkiff"
	if get_parent() == null: parent.add_child(self)
	boat = (load(MODEL) as PackedScene).instantiate() as Node3D
	boat.name = "RowingSkiff"
	add_child(boat)
	boat.position = MOOR
	_seat = boat.find_child("SeatContact", true, false) as Node3D
	_floor = boat.find_child("FloorContact", true, false) as Node3D
	_stern = boat.find_child("SternMooring", true, false) as Node3D
	for i in 18:
		var marker := boat.find_child("WaterCut_%02d" % i, true, false) as Node3D
		hull_widths.append(marker.position.x if marker != null else 0.0)
	if _water_material != null:
		_water_material.set_shader_parameter("boat_half_width", hull_widths)
		_water_material.set_shader_parameter("boat_present", true)
	for side in ["L", "R"]:
		oars.append(boat.find_child("OarPivot_" + side, true, false) as Node3D)
		grips.append(boat.find_child("GripContact_" + side, true, false) as Node3D)
		blades.append(boat.find_child("BladeContact_" + side, true, false) as Node3D)
	Ep2Pbr.dress(boat, {"LakeCedar": ["planks_weathered", .8, 0.0, 1.0, Color(.17, .095, .04)], "LakeOarGrip": ["leather_brown", .25, 0.0, 1.0]}, [], true)
	_sk = actor.model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for i in _sk.get_bone_count():
		var key: String = str(_sk.get_bone_name(i)).trim_prefix("mixamorig_").trim_prefix("mixamorig:")
		_ids[key] = i
		_rest[key] = _sk.get_bone_global_rest(i)
	_sk.force_update_all_bone_transforms()
	_hip_actor = actor.to_local(_rest_world("Hips").origin)
	for side in ["Left", "Right"]:
		_palms[side] = (_rest[side + "Hand"] as Transform3D).affine_inverse() * (((_rest[side + "HandIndex1"] as Transform3D).origin + (_rest[side + "HandPinky1"] as Transform3D).origin) * .5)
	_rig = Ep2ContactRig.of(actor)
	_rope = MeshInstance3D.new()
	_rope.name = "FittedMooringLine"
	var rope_mat := StandardMaterial3D.new()
	rope_mat.albedo_color = Color(.38, .29, .15)
	rope_mat.roughness = .95
	_rope.material_override = rope_mat
	add_child(_rope)
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.2, 5.0)
	_wake = MeshInstance3D.new()
	_wake.name = "RowingWake"
	_wake.mesh = plane
	_wake.position = Vector3(0.0, -0.02, -3.4)
	var wm := ShaderMaterial.new()
	wm.shader = load("res://src/episode2/art/lake_wake.gdshader")
	_wake.material_override = wm
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boat.add_child(_wake)
	_wake.hide()
	_build_fishing_tackle()
	_build_voice()
	ready_art = _rig != null
	_update_mooring()
	return ready_art


## A full stride on planted boots (heel, flat, toe-off), built for the speed he walks at.
## Its own step after `build()`, so a background build can pause between the two.
func teach_walk() -> void:
	if not ready_art: return
	_key_whole_body()
	if Ep2Slice.due(): await Ep2Slice.next()
	_rest_hands()
	if Ep2Slice.due(): await Ep2Slice.next()
	Ep2StrideWalk.install(actor, WALK_SPEED)
	actor.clip_blend = .25
	actor.ease_m = .45
	actor.max_turn_deg_s = 170.0


## His standing clips only key the bones that move in them. Every other bone gets its rest key, so his legs come back under him when he
## stops walking instead of staying in the last stride.
func _key_whole_body() -> void:
	var ap: AnimationPlayer = actor.anim_player()
	if ap == null: return
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
	var path: String = str(ap.get_node(ap.root_node).get_path_to(_sk))
	var whole_clips: Dictionary = {}
	for clip in lib.get_animation_list():
		var whole: Animation = lib.get_animation(clip).duplicate() as Animation
		for i in _sk.get_bone_count():
			var bone := NodePath("%s:%s" % [path, _sk.get_bone_name(i)])
			if whole.find_track(bone, Animation.TYPE_ROTATION_3D) < 0:
				var turn: int = whole.add_track(Animation.TYPE_ROTATION_3D)
				whole.track_set_path(turn, bone)
				whole.rotation_track_insert_key(turn, 0.0, _sk.get_bone_rest(i).basis.get_rotation_quaternion())
			if i == int(_ids["Hips"]) and whole.find_track(bone, Animation.TYPE_POSITION_3D) < 0:
				var place: int = whole.add_track(Animation.TYPE_POSITION_3D)
				whole.track_set_path(place, bone)
				whole.position_track_insert_key(place, 0.0, _sk.get_bone_rest(i).origin)
		whole_clips[clip] = whole
	Ep2TownFolk.put_clips(lib, whole_clips)
	actor.play_clip("Idle")


## His arms hang with the palms to his thighs and the fingers half closed, standing and walking.
func _rest_hands() -> void:
	var ap: AnimationPlayer = actor.anim_player()
	if ap == null or _rig == null or not ap.has_animation("Idle"): return
	var idle: Animation = ap.get_animation("Idle")
	var path: String = str(ap.get_node(ap.root_node).get_path_to(_sk))
	ap.play("Idle", 0.0)
	ap.seek(0.0, true)
	_rig.begin()
	var facing: Basis = actor.transform.basis.orthonormalized()
	for side in ["Left", "Right"]:
		var inward: float = -1.0 if side == "Left" else 1.0
		var along: Vector3 = (_rig.at(side + "HandMiddle1") - _rig.at(side + "Hand")).normalized()
		var want: Vector3 = facing * Vector3(inward, 0, -.35)
		want = (want - along * want.dot(along)).normalized()
		var turn: float = _rig.palm_normal(side).signed_angle_to(want, along)
		var axis: Vector3 = (_sk.get_bone_rest(int(_ids[side + "HandMiddle1"])).origin).normalized()
		_turn_keys(idle, "%s:%s" % [path, _sk.get_bone_name(int(_ids[side + "Hand"]))], Quaternion(axis, turn))
		var across: Vector3 = (_rest[side + "HandMiddle1"] as Transform3D).origin - (_rest[side + "Hand"] as Transform3D).origin
		var knuckles: Vector3 = (_rest[side + "HandIndex1"] as Transform3D).origin - (_rest[side + "HandPinky1"] as Transform3D).origin
		var palm: Vector3 = across.cross(knuckles) if side == "Left" else knuckles.cross(across)
		var hinge: Vector3 = across.cross(palm).normalized()
		for finger in ["Index", "Middle", "Ring", "Pinky"]:
			for joint in [1, 2, 3]:
				var i: int = int(_ids[side + "Hand" + finger + str(joint)])
				var bend := Quaternion((_sk.get_bone_global_rest(i).basis.inverse() * hinge).normalized(), [.35, .55, .4][joint - 1])
				var track: int = idle.find_track(NodePath("%s:%s" % [path, _sk.get_bone_name(i)]), Animation.TYPE_ROTATION_3D)
				var held: Quaternion = _sk.get_bone_rest(i).basis.get_rotation_quaternion() * bend
				for k in idle.track_get_key_count(track): idle.track_set_key_value(track, k, held)


func _turn_keys(clip: Animation, bone: String, by: Quaternion) -> void:
	var track: int = clip.find_track(NodePath(bone), Animation.TYPE_ROTATION_3D)
	for k in clip.track_get_key_count(track):
		clip.track_set_key_value(track, k, (clip.track_get_key_value(track, k) as Quaternion) * by)


func reset_routine() -> void:
	if not ready_art: return
	hush()
	_drive_clip(false)
	state = State.MOORED
	hold_fishing = false
	_called = false
	_rest_rod = false
	_drop_catch()
	casts = 0
	_fish_t = 0.0
	_fish_c = 0.0
	_rowing_t = 0.0
	_settle_t = 0.0
	_flinch_t = -1.0
	_rock = 0.0
	_lean = 0.0
	_lose_way()
	_time = 0.0
	circuit_distance = 0.0
	_route_i = 0
	board_blend = 0.0
	boat.position = MOOR + Vector3(0, EMPTY_RISE, 0)
	boat.rotation = Vector3.ZERO
	for i in 2: _oar_from[i] = Vector3.ZERO
	_apply_settle(0.0)
	_reel_in()
	_rope.show()
	_wake.hide()
	actor.stop()
	actor.use_height = true
	actor.place(_shore_mark)
	actor.carry_sole_fix(0.0)
	actor.face_yaw(PI)
	actor.rotation = Vector3(0, PI, 0)
	_update_mooring()
	_update_water_cut()


## Someone on the bank needs him: from wherever he is he finishes what his hands are doing, rows in, steps out and walks to his mark.
## He stays there until `release()`.
func call_ashore() -> void: _called = true
func release() -> void: _called = false
## Somebody talks to him: he winds in and sits with the rod up and the float at its tip until told otherwise.
func rest_rod(on: bool) -> void: _rest_rod = on
func is_called() -> bool: return _called
## On his feet at the shore, free to be sent somewhere.
func is_ashore() -> bool: return ready_art and state == State.MOORED
## By his boat on the dock, not yet told to step in.
func is_waiting() -> bool: return _waiting
var _waiting: bool = false


## `may_depart`: he may walk to the boat; `may_board`: he may step in once he is there.
func advance(delta: float, may_depart: bool, may_board: bool = true) -> void:
	if not ready_art: return
	_waiting = false
	_time += delta
	_step = delta
	_advance_flinch(delta)
	if _contact_state():
		_drive_clip(true, delta)
	match state:
		State.MOORED:
			_float_empty()
			if may_depart and not _called and not actor.is_walking():
				_walk(_walk_out)
				state = State.WALK_TO_BOAT
		State.WALK_TO_BOAT:
			_float_empty()
			if _called:
				_start_home_walk()
			elif not actor.is_walking() and not may_board:
				_waiting = true
				_stand_t = 0.0
			elif not actor.is_walking():
				actor.face_yaw(0.0)
				_stand_t += delta
				if _stand_t > .35 and absf(wrapf(actor.rotation.y, -PI, PI)) < .06:
					state = State.BOARD
					board_blend = 0.0
					_drive_clip(true)
			else:
				_stand_t = 0.0
		State.BOARD:
			board_blend = minf(1.0, board_blend + delta / BOARD_SECONDS)
			_pose_boarding(board_blend * BOARD_SECONDS)
			if _called and board_blend < 1.0:
				state = State.LAND
			elif board_blend >= 1.0:
				state = State.ROW
				_time = 0.0
				_rowing_t = 0.0
				_sung = false
				_lose_way()
				for i in 2: _oar_from[i] = Vector3.ZERO
				_rope.hide()
				_wake.show()
		State.ROW:
			_row(delta)
			_rowing_t += delta
			if _called:
				_begin_home()
			elif _rowing_t > ROW_SECONDS:
				state = State.SETTLE
				_settle_t = 0.0
				for i in 2: _oar_from[i] = oars[i].rotation      # from wherever the last stroke left them
		State.SETTLE:
			_settle_t = minf(SETTLE_SECONDS, _settle_t + delta)
			_glide(delta, 0.0)                                   # she runs on after the last stroke until the water stops her
			if _settle_t >= DRIFT_SECONDS: _wake.hide()
			_hold_station(delta)
			if _called:
				state = State.UNSETTLE
			elif _settle_t >= SETTLE_SECONDS:
				state = State.FISH
				_fish_t = 0.0
				_fish_c = 0.0
		State.FISH:
			_fish_t += delta
			_advance_cycle(delta)
			_hold_station(delta)
		State.UNSETTLE:
			_settle_t = maxf(0.0, _settle_t - delta * (1.5 if _called else 1.0))
			_hold_station(delta)
			if _settle_t <= 0.0:
				state = State.ROW
				_rowing_t = 0.0
				_sung = false
				_time = 0.0                                      # the first stroke starts at the catch the oars were set to
				for i in 2: _oar_from[i] = oars[i].rotation
				_wake.show()
		State.ROW_HOME:
			_row_home(delta)
		State.LAND:
			board_blend = maxf(0.0, board_blend - delta / BOARD_SECONDS)
			_pose_boarding(board_blend * BOARD_SECONDS)
			if board_blend <= 0.0:
				_drive_clip(false)
				actor.carry_sole_fix(0.0)
				actor.position = DOCK_STAND
				_start_home_walk()
		State.WALK_HOME:
			_float_empty()
			if not actor.is_walking():
				state = State.MOORED
				actor.face_yaw(PI)
	if not state in [State.SETTLE, State.FISH, State.UNSETTLE]: _reel_in()      # the float is at the tip wherever the boat goes
	_tick_song()
	_update_water_cut()


# --- singing at the oars ------------------------------------------------------------------------------------------------------------

func _build_voice() -> void:
	_voice = AudioStreamPlayer3D.new()
	_voice.name = "Singing"
	_voice.bus = "SFX"
	_voice.unit_size = SONG_REACH
	_voice.max_db = 2.0
	actor.add_child(_voice)
	AudioManager.voice_started.connect(_on_voice_started)


func _on_voice_started(_line: Node) -> void: hush()


## Once each time he rows, on a stroke, if nobody is talking and he will still be rowing when it ends.
func _tick_song() -> void:
	if is_singing():
		_voice.global_position = boat.to_global(head_local())
		if state != State.ROW or _called or not may_sing: hush()
		return
	if state != State.ROW or _called or _sung or not may_sing or AudioManager.is_voice_playing(): return
	var to_catch: float = STROKE_SECONDS - fposmod(_time, STROKE_SECONDS)
	if to_catch > SONG_LEAD: return
	var take: AudioStream = Ep2TownVoiceBank.stream(SONG)
	if take == null or _rowing_t + take.get_length() > ROW_SECONDS: return
	_sung = true
	if _voice_fade != null: _voice_fade.kill()
	_voice.global_position = boat.to_global(head_local())
	_voice.volume_db = AudioManager.TOWN_TAKE_GAIN_DB
	var cam: Camera3D = get_viewport().get_camera_3d()
	Ep2Speech.play_3d(_voice, take, cam.global_position.distance_to(_voice.global_position) if cam != null else 0.0, SONG_REACH * 3.0, SONG_DUCK_DB)


func is_singing() -> bool:
	return _voice != null and _voice.playing and (_voice_fade == null or not _voice_fade.is_valid())


## He breaks off: a breath's fade, and the rest is not sung this time out.
func hush() -> void:
	if not is_singing(): return
	_voice_fade = create_tween()
	_voice_fade.tween_property(_voice, "volume_db", -40.0, SONG_FADE)
	_voice_fade.tween_callback(_voice.stop)
	if not AudioManager.is_voice_playing(): AudioManager.duck_for_speech(SONG_FADE, SONG_DUCK_DB)     # the music comes back now, not at the song's end


## The clip is stepped here by hand while his body is laid onto things, and left to the engine while he only walks or stands.
func _drive_clip(by_hand: bool, delta: float = 0.0) -> void:
	var ap: AnimationPlayer = actor.anim_player()
	if ap == null: return
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if by_hand else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	if by_hand and delta > 0.0:
		_sk.reset_bone_poses()
		ap.advance(delta)


func _contact_state() -> bool:
	return state in [State.BOARD, State.ROW, State.FISH, State.SETTLE, State.UNSETTLE, State.ROW_HOME, State.LAND]


func _walk(points: Array[Vector3]) -> void:
	actor.use_height = true
	_stand_t = 0.0
	actor.walk_path(points, WALK_SPEED)


func _start_home_walk() -> void:
	state = State.WALK_HOME
	var back: Array[Vector3] = []
	for i in range(_walk_out.size() - 2, -1, -1):
		if _walk_out[i].x < actor.position.x + .1: back.append(_walk_out[i])
	back.append(_shore_mark)
	_walk(back)


func _float_empty() -> void:
	boat.position = MOOR + Vector3(0, EMPTY_RISE + sin(_time * .72) * .006, 0)
	boat.rotation = Vector3(0, 0, sin(_time * .62) * .006)
	_update_mooring()


# --- stepping in and out ------------------------------------------------------------------------------------------------------------

## Everything his body does between the dock and the thwart at second `c`. LAND runs the same seconds backwards.
func _pose_boarding(c: float) -> void:
	var aboard: float = smoothstep(1.0, 1.7, c)
	var seated: float = smoothstep(4.1, 5.0, c)
	boat.position = MOOR + Vector3(0, EMPTY_RISE * (1.0 - aboard) + sin(_time * .72) * .006, 0)
	boat.rotation = Vector3(-.035 * aboard * (1.0 - seated), 0, .05 * sin(PI * smoothstep(1.1, 2.2, c)) - .05 * sin(PI * smoothstep(2.7, 4.0, c)) + sin(_time * .62) * .006)
	_update_mooring()
	for i in 2:
		oars[i].rotation = Vector3.ZERO
	var b: Transform3D = boat.transform
	var dock_r := DOCK_STAND + Vector3(-.165, ANKLE, -.07)
	var dock_l := DOCK_STAND + Vector3(.165, ANKLE, -.07)
	var well_r: Vector3 = b * Vector3(-.11, -.035, -1.0)
	var well_l: Vector3 = b * Vector3(.09, -.035, -.86)
	var turn_l: Vector3 = b * Vector3(-.02, .015, -.50)
	var end_r: Vector3 = b * Vector3(.15, .015, -.56)
	var end_l: Vector3 = b * Vector3(-.15, .015, -.56)
	var foot_r: Vector3 = Ep2MotionTrack.at([[0.0, dock_r], [.6, dock_r], [1.0, Vector3(2.03, .47, 11.45)], [1.4, well_r], [2.75, well_r],
		[3.05, b * Vector3(.10, .20, -.80)], [3.35, end_r], [6.0, end_r]], c)
	var foot_l: Vector3 = Ep2MotionTrack.at([[0.0, dock_l], [1.5, dock_l], [1.85, Vector3(2.22, .47, 11.5)], [2.15, well_l], [2.25, well_l],
		[2.5, b * Vector3(.04, .16, -.68)], [2.8, turn_l], [3.45, turn_l], [3.7, b * Vector3(-.09, .10, -.54)], [3.95, end_l], [6.0, end_l]], c)
	var toe_r: float = Ep2MotionTrack.at([[0.0, 0.0], [2.1, 0.0], [2.75, -.9], [3.35, -PI], [6.0, -PI]], c)
	var toe_l: float = Ep2MotionTrack.at([[0.0, 0.0], [2.25, 0.0], [2.8, -1.5], [3.45, -1.8], [3.95, -PI], [6.0, -PI]], c)
	var yaw: float = Ep2MotionTrack.at([[0.0, 0.0], [2.0, 0.0], [2.8, -1.35], [3.7, -PI], [6.0, -PI]], c)
	var hip_seat: Vector3 = b * (_seat.position + Vector3(0, .12, 0))
	var hips: Vector3 = Ep2MotionTrack.at([[0.0, DOCK_STAND + Vector3(0, STAND_HIP, 0)], [.6, DOCK_STAND + Vector3(.07, STAND_HIP - .04, .03)],
		[1.35, Vector3(2.16, .80, 11.42)], [1.8, b * Vector3(-.07, .70, -1.0)], [2.6, b * Vector3(-.05, .72, -.86)], [3.0, b * Vector3(-.02, .74, -.62)],
		[3.7, b * Vector3(.05, .74, -.50)], [4.2, b * Vector3(0, .70, -.42)], [5.0, hip_seat], [6.0, hip_seat]], c)
	var lean: float = Ep2MotionTrack.at([[0.0, .0], [.9, .26], [1.8, .34], [2.7, .24], [3.6, .18], [4.4, .52], [5.1, .10], [5.6, .02], [6.0, .02]], c)
	var turned := Basis(Vector3.UP, yaw)
	# arms out for balance, then down to the gunwales to take his weight, then onto the oars
	var out: float = smoothstep(.3, 1.0, c)
	var rail: float = smoothstep(3.7, 4.4, c)
	var oar: float = smoothstep(4.95, 5.5, c)
	var hands: Array = []
	for i in 2:
		var side: float = 1.0 if i == 0 else -1.0
		var free: Vector3 = hips + turned * Vector3(side * .46, .24 + .05 * sin(c * 3.0 + i), .24)
		var on_rail: Vector3 = b * Vector3(-side * .56, .21, -.16)
		var at: Vector3 = free.lerp(on_rail, rail).lerp(_in_yard(grips[i]), oar) + Vector3(0, .07 * sin(PI * oar), 0)
		hands.append({"palm": at, "fingers": (turned * Vector3(side * .55 * (1.0 - oar), -.1 * (1.0 - oar), 1.0)).normalized(), "faces": -b.basis.y,
			"grip": lerpf(.25, 1.0, maxf(rail * .5, smoothstep(5.3, 5.6, c))), "w": out})
	_put_body({"hips": hips, "yaw": yaw, "lean": lean, "w": smoothstep(0.0, .4, c), "stand": DOCK_STAND,
		"feet": [[foot_l, toe_l], [foot_r, toe_r]], "hands": hands,
		"look": hips + turned * Vector3(0, -.5, 1.1), "look_w": out * (1.0 - smoothstep(4.4, 5.2, c))})


# --- seated work --------------------------------------------------------------------------------------------------------------------

func _row(delta: float) -> void:
	stroke_phase = fposmod(_time / STROKE_SECONDS, 1.0)
	var target: Vector3 = _route[_route_i]
	var d := Vector3(target.x - boat.position.x, 0, target.z - boat.position.z)
	if d.length() < WAY_NEAR: _route_i = (_route_i + 1) % _route.size()
	var off: float = wrapf(atan2(d.x, d.z) - boat.rotation.y, -PI, PI)
	_steer = move_toward(_steer, clampf(off * 1.6 - _spin * 1.2, -1.0, 1.0), delta * 1.4)
	var power: float = sin(PI * clampf(stroke_phase / .55, 0.0, 1.0)) * smoothstep(0.0, .8, _time)
	circuit_distance += _glide(delta, power * lerpf(.2, 1.0, pow(maxf(0.0, cos(off)), 3.0)), power)   # he brings her round first, then pulls ahead
	_pull_oars(stroke_phase, 1.0, 1.0, smoothstep(0.0, .8, _time))


## One step of the boat running over the water; returns the metres she made. `drive` and `turn` are how hard the blades pull (0..1).
func _glide(delta: float, drive: float, turn: float = 0.0) -> float:
	_spin += (turn * _steer * TURN_PULL - _spin * TURN_DRAG) * delta
	boat.rotation.y += _spin * delta
	var ahead := Vector3(sin(boat.rotation.y), 0, cos(boat.rotation.y))
	var run: float = _way.dot(ahead)
	var slide: Vector3 = (_way - ahead * run) * exp(-KEEL_DRAG * delta)
	run = (run + drive * DRIVE_PULL * delta) * exp(-GLIDE_DRAG * delta)
	_way = ahead * run + slide
	boat.position += _way * delta
	return _way.length() * delta


func _lose_way() -> void:
	_way = Vector3.ZERO
	_spin = 0.0
	_steer = 0.0
	_trim = 0.0


## Bow up or down (rad) toward `want`, as slowly as a hull settles.
func _settle_trim(want: float) -> void:
	_trim = lerpf(_trim, want, 1.0 - exp(-5.0 * _step))
	boat.rotation.x = _trim


## Both oars and the body behind them at `phase` of a stroke; `left` and `right` are +1 to drive the boat on, -1 to back it.
func _pull_oars(phase: float, left: float, right: float, from_rest: float) -> void:
	boat.position.y = MOOR.y + sin(_time * .72) * .007
	_settle_trim(-_lean * TRIM_LEAN - (TRIM_SURGE * sin(PI * phase / .55) * from_rest if phase < .55 and left > 0.0 and right > 0.0 else 0.0))
	boat.rotation.z = sin(_time * .9) * .006
	var swing: Array = []
	for i in 2:
		var way: float = left if i == 0 else right
		var p: float = phase if way > 0.0 else fposmod(.55 - phase, 1.0)
		var sweep: float = lerpf(-.32, .32, p / .55) if p < .55 else lerpf(.32, -.32, smoothstep(0.0, 1.0, (p - .55) / .45))
		var recovery: float = 0.0 if p < .55 else sin(PI * (p - .55) / .45)
		var sign_side: float = -1.0 if i == 0 else 1.0
		if state == State.ROW: sweep *= 1.0 - .45 * maxf(0.0, sign_side * _steer)       # the oar on the inside of a turn pulls short
		var blade: Vector3 = _oar_from[i].lerp(Vector3(0.0, sign_side * sweep, -sign_side * lerpf(.24, .07, recovery)), from_rest)
		oars[i].rotation = blade if state == State.ROW else oars[i].rotation.move_toward(blade, OAR_RATE * _step)   # one oar changing over to back never jumps
		swing.append(sign_side * oars[i].rotation.y)
	var reach: float = (float(swing[0]) + float(swing[1])) * .5
	_lean = .05 * from_rest - reach * .62
	_put_seated(_oar_hands(1.0), (float(swing[1]) - float(swing[0])) * .5, 0.0, Vector3.INF)


func _oar_hands(grip: float) -> Array:
	var hands: Array = []
	for i in 2:
		hands.append({"palm": _in_yard(grips[i]), "fingers": -boat.basis.z, "faces": -boat.basis.y, "grip": grip, "w": 1.0})
	return hands


func _begin_home() -> void:
	state = State.ROW_HOME
	_home_leg = 0
	_home_s = 0.0
	_time = 0.0
	for i in 2: _oar_from[i] = oars[i].rotation


## Turn toward the landing, pull for it, spin the boat off the dock and back her in to the mooring.
func _row_home(delta: float) -> void:
	var phase: float = fposmod(_time / HOME_STROKE_SECONDS, 1.0)
	var ease_in: float = smoothstep(0.0, .8, _time)
	var goal: Vector3 = HOME_BEND[0]
	var d := Vector3(goal.x - boat.position.x, 0, goal.z - boat.position.z)
	if _home_leg == 0:
		var diff: float = wrapf(atan2(d.x, d.z) - boat.rotation.y, -PI, PI)
		_swing_round(diff, delta)
		var run: float = _gather(HOME_SPEED * maxf(0.0, cos(diff)) * smoothstep(0.0, 1.5, d.length() + .25) if absf(diff) < .9 else 0.0, delta)
		boat.position += Vector3(sin(boat.rotation.y), 0, cos(boat.rotation.y)) * minf(d.length(), run * delta)
		var hard: bool = absf(diff) > .5
		_pull_oars(phase, -1.0 if hard and diff < 0.0 else 1.0, -1.0 if hard and diff > 0.0 else 1.0, ease_in)
		if d.length() < .35:
			_home_leg = 1
			_way = Vector3.ZERO
	elif _home_leg == 1:
		_wake.hide()
		boat.position = boat.position.lerp(Vector3(goal.x, boat.position.y, goal.z), minf(1.0, delta * 1.5))
		var off: float = wrapf(PI * .5 - boat.rotation.y, -PI, PI)
		_swing_round(off, delta)
		_pull_oars(phase, 1.0 if off > 0.0 else -1.0, -1.0 if off > 0.0 else 1.0, ease_in)
		if absf(off) < .02 and d.length() < .06: _home_leg = 2
	else:
		var a: Vector3 = HOME_BEND[0]
		var m: Vector3 = HOME_BEND[1]
		var t0: Vector3 = _bend_slope(a, m, _home_s)
		_home_s = minf(1.0, _home_s + delta * _gather(lerpf(1.0, .3, smoothstep(.7, 1.0, _home_s)), delta) / maxf(t0.length(), .1))
		var at: Vector3 = a.lerp(m, _home_s).lerp(m.lerp(MOOR, _home_s), _home_s)
		var along: Vector3 = _bend_slope(a, m, _home_s)
		boat.position = Vector3(at.x, boat.position.y, at.z)
		boat.rotation.y = lerp_angle(boat.rotation.y, atan2(-along.x, -along.z), 1.0 - exp(-lerpf(5.0, 30.0, _home_s) * delta))
		var rest: float = 1.0 - smoothstep(.86, 1.0, _home_s)
		for i in 2: _oar_from[i] = Vector3.ZERO if _home_s > .5 else _oar_from[i]
		_pull_oars(phase, -1.0, -1.0, rest)
		if _home_s >= 1.0:
			state = State.LAND
			board_blend = 1.0
			_lose_way()
			_rope.show()


## Turns the boat by up to `off` rad, gathering and losing her swing.
func _swing_round(off: float, delta: float) -> void:
	_spin = move_toward(_spin, clampf(off * 2.2, -HOME_TURN, HOME_TURN), HOME_SPIN * delta)
	boat.rotation.y += _spin * delta


## Her speed (m/s) one step nearer to `want`.
func _gather(want: float, delta: float) -> float:
	var run: float = move_toward(_way.length(), want, HOME_GATHER * delta)
	_way = Vector3.FORWARD * run
	return run


func _bend_slope(a: Vector3, m: Vector3, s: float) -> Vector3:
	return (m - a).lerp(MOOR - m, s) * Vector3(2, 0, 2)


## Seated and still on the water (settling, fishing or unsettling): bob, lean, tackle and the settle chain at `_settle_t`.
func _hold_station(delta: float) -> void:
	_rock = maxf(0.0, _rock - delta / 3.5)
	boat.position.y = MOOR.y + sin(_time * .72) * .007 + .03 * _rock * sin(_time * 4.1)
	_settle_trim(-_lean * TRIM_LEAN * .5)
	boat.rotation.z = sin(_time * .62) * .006 + .075 * _rock * _rock * sin(_time * 3.4)
	_apply_settle(_settle_t)
	_pose_fisher()
	_step_line(delta)


## Oars, rod and hand weights at time `t` of the settle chain (0 = rowing, SETTLE_SECONDS = rod up). Played forwards and backwards.
func _apply_settle(t: float) -> void:
	var lift: float = smoothstep(0.0, SETTLE_LIFT_END, t)
	var ship: float = smoothstep(SETTLE_LIFT_END, SETTLE_SHIP_END, t)
	_hand_blend = smoothstep(SETTLE_SHIP_END + .15, SETTLE_HANDS_END - .35, t)
	_rod_raise = smoothstep(SETTLE_HANDS_END, SETTLE_RAISE_END, t)
	for i in 2:
		var sign_side: float = -1.0 if i == 0 else 1.0
		var lifted := Vector3(0.0, _oar_from[i].y, -sign_side * .05)
		var shipped := Vector3(0.0, sign_side * SHIP_YAW, -sign_side * .02)
		oars[i].rotation = _oar_from[i].lerp(lifted, lift).lerp(shipped, ship)
	var held: Array = _rod_keys(t)
	if state == State.FISH: held = _cycle_keys(_fish_c)
	_rod.transform = Transform3D(Basis(Vector3.UP, float(held[2])) * Basis(Vector3.RIGHT, float(held[1])), held[0])
	_flex_rod(held)


## [right hand in the boat, tip angle above level, swing to his left] while the rod comes up off the bottom boards.
func _rod_keys(t: float) -> Array:
	var a: float = SETTLE_HANDS_END
	var b: float = SETTLE_RAISE_END
	return [Ep2MotionTrack.at([[0.0, ROD_STOW], [a, ROD_STOW], [lerpf(a, b, .55), Vector3(.24, .34, -.34)], [b, ROD_READY], [9.0, ROD_READY]], t),
		Ep2MotionTrack.at([[0.0, .31], [a, .31], [lerpf(a, b, .6), .72], [b, .62], [9.0, .62]], t),
		Ep2MotionTrack.at([[0.0, -.10], [a, -.10], [b, 0.0], [9.0, 0.0]], t)]


const ROD_STOW := Vector3(.29, .10, -.34)
const ROD_READY := Vector3(.09, .44, -.22)
## The same three through one fishing cycle: load, swing back over the right shoulder, snap forward, follow through, wait, strike, pump.
func _cycle_keys(c: float) -> Array:
	var hand: Vector3 = Ep2MotionTrack.at([[0.0, ROD_READY], [.4, Vector3(.10, .43, -.24)], [1.0, Vector3(.33, .70, -.10)], [1.16, Vector3(.33, .70, -.10)],
		[1.5, Vector3(.13, .62, -.30)], [1.75, Vector3(.09, .50, -.32)], [2.5, Vector3(.09, .46, -.28)], [CAST_END, ROD_READY], [BITE_AT, ROD_READY],
		[STRIKE_AT, Vector3(.09, .43, -.26)], [STRIKE_AT + .35, Vector3(.15, .60, -.13)], [REEL_AT + .3, Vector3(.10, .50, -.16)], [REEL_END, Vector3(.10, .50, -.16)],
		[CYCLE_SECONDS, ROD_READY]], c)
	var tip: float = Ep2MotionTrack.at([[0.0, .62], [.4, .42], [1.0, 2.0], [1.16, 2.0], [1.5, .72], [1.75, .26], [2.5, .30], [CAST_END, .40], [BITE_AT, .40],
		[STRIKE_AT, .28], [STRIKE_AT + .35, 1.22], [REEL_AT + .3, .92], [REEL_END, .92], [CYCLE_SECONDS, .62]], c)
	var swing: float = Ep2MotionTrack.at([[0.0, 0.0], [.4, 0.0], [1.0, -.30], [1.16, -.30], [1.6, .03], [2.5, 0.0], [CYCLE_SECONDS, 0.0]], c)
	if _catch_at != Catch.NONE: tip += .55 * smoothstep(REEL_END - .7, REEL_END + .3, c) * (1.0 - smoothstep(REEL_END + .4, CYCLE_SECONDS, c))
	if c > REEL_AT and c < REEL_END:
		tip += .20 * sin((c - REEL_AT) * 2.7) * smoothstep(REEL_AT, REEL_AT + .5, c) * (1.0 - smoothstep(REEL_END - .6, REEL_END, c))
	elif c > CAST_END and c < BITE_AT:
		tip += .02 * sin(c * 1.3)
	return [hand, tip, swing]


## The rod bends against its own swing and against a fish.
func _flex_rod(held: Array) -> void:
	var bend: float = 0.0
	if state == State.FISH:
		bend = clampf((float(_cycle_keys(maxf(0.0, _fish_c - .07))[1]) - float(held[1])) * 1.5, -.75, .75)
		if _fish_c > STRIKE_AT and _fish_c < REEL_END:
			bend -= (1.15 if _catch_at != Catch.NONE else .95 if _fish_on() else .28) * smoothstep(STRIKE_AT, STRIKE_AT + .3, _fish_c) * (1.0 - smoothstep(REEL_END - 1.4, REEL_END - .7, _fish_c))
	_rod_bend = bend
	var total: float = 0.0
	for i in _rod_segments.size(): total += float(i * i)
	for i in _rod_segments.size(): _rod_segments[i].rotation.x = bend * float(i * i) / total


## Every second cast something takes it: it fights at the end of the line and throws the hook beside the boat.
func _fish_on() -> bool: return casts % 2 == 0 and _catch_at == Catch.NONE


func _advance_cycle(delta: float) -> void:
	if _flinch_t >= 0.0: return                              # he forgets the line while something flies over him
	if _called and _catch == null and _fish_c > CAST_END and _fish_c < REEL_AT:
		_fish_c = REEL_AT
	var was: float = _fish_c
	if (_rest_rod or _catch != null) and _catch_at == Catch.NONE:
		if was < .1:                                        # the float hangs from the tip: he listens, or casts for what he was asked to fetch
			if _catch == null: return
			_catch_at = Catch.CAST
		elif was > CAST_END and was < BITE_AT:
			_fish_c = BITE_AT
	elif _catch_at == Catch.HOOKED and was > CAST_END and was < BITE_AT:
		_fish_c = BITE_AT + .2
	_fish_c += delta
	if was < CAST_RELEASE and _fish_c >= CAST_RELEASE:
		casts += 1
		_flying = true
		var land: Vector3 = _cast_mark()
		_lure_v = (land - _lure) / CAST_FLIGHT + Vector3(0, 4.9 * CAST_FLIGHT, 0)
	if was < STRIKE_AT and _fish_c >= STRIKE_AT and _catch_at == Catch.NONE:
		_touch_water(_lure, 1.2)
		_plop(_lure, 1.7, -13.0)
	if _fish_c >= CYCLE_SECONDS or (_called and _catch == null and (_fish_c >= REEL_END or _fish_c < .1)):
		if _called and _catch == null or (not hold_fishing and _catch == null and _fish_t >= CYCLE_SECONDS * FISH_CYCLES - .1):
			state = State.UNSETTLE                           # the same chain backwards: rod down, oars out
			_fish_c = 0.0
			for i in 2:
				var sign_side: float = -1.0 if i == 0 else 1.0
				_oar_from[i] = Vector3(0.0, sign_side * -.32, -sign_side * .24)   # stroke phase 0: the catch he rows on from
		else:
			_fish_c = 0.0 if _rest_rod or _catch != null else _fish_c - CYCLE_SECONDS


## Where the float comes down, in the yard: out past the stern, on the water.
func _cast_mark() -> Vector3:
	if _catch_at == Catch.CAST: return _catch.position + _catch.basis * CATCH_HOOK
	var p: Vector3 = boat.transform * Vector3(.25 * sin(casts * 2.1), 0, -CAST_REACH)
	return Vector3(p.x, WATER_Y, p.z)


## His body while the settle chain or the fishing cycle runs.
func _pose_fisher() -> void:
	var t: float = _settle_t
	var stoop: float = Ep2MotionTrack.at([[0.0, .0], [SETTLE_SHIP_END, .06], [SETTLE_HANDS_END - .35, .86], [SETTLE_HANDS_END, .86], [SETTLE_RAISE_END, .10], [9.0, .10]], t)
	var tilt: float = Ep2MotionTrack.at([[0.0, 0.0], [SETTLE_SHIP_END, 0.0], [SETTLE_HANDS_END - .35, .26], [SETTLE_HANDS_END, .26], [SETTLE_RAISE_END, 0.0], [9.0, 0.0]], t)
	if state == State.SETTLE or state == State.UNSETTLE:
		stoop += (.05 + .32 * .62 * signf(-_oar_from[1].y)) * (1.0 - smoothstep(0.0, SETTLE_LIFT_END, t)) * minf(1.0, absf(_oar_from[1].y) / .32)
	var twist: float = 0.0
	if state == State.FISH:
		stoop = Ep2MotionTrack.at([[0.0, .10], [.4, .16], [1.0, -.08], [1.16, -.08], [1.55, .30], [2.4, .18], [CAST_END, .12], [BITE_AT, .12], [STRIKE_AT, .20],
			[STRIKE_AT + .35, -.18], [REEL_AT + .4, .0], [REEL_END, .04], [CYCLE_SECONDS, .10]], _fish_c) + .02 * sin(_fish_t * .7)
		twist = Ep2MotionTrack.at([[0.0, 0.0], [.4, 0.0], [1.0, -.30], [1.16, -.30], [1.6, .14], [2.6, 0.0], [CYCLE_SECONDS, 0.0]], _fish_c)
	var duck: float = 0.0
	if _flinch_t >= 0.0: duck = smoothstep(0.0, .35, _flinch_t) * (1.0 - smoothstep(1.0, FLINCH_SECONDS, _flinch_t))
	_lean = stoop + .50 * duck
	var right: float = _hand_blend
	var left_down: float = smoothstep(SETTLE_SHIP_END, SETTLE_SHIP_END + .8, t)
	var left_reel: float = smoothstep(SETTLE_RAISE_END - .75, SETTLE_SECONDS - .15, t)
	if state == State.FISH and _fish_c > REEL_AT and _fish_c < REEL_END:
		_crank_turn = -(_fish_c - REEL_AT) * 8.5
	_crank.rotation.x = _crank_turn
	var knob: Vector3 = _in_yard(_fish_grips[0])
	var cork: Vector3 = _in_yard(_fish_grips[1])
	var rod: Basis = boat.basis * _rod.basis
	var up: Vector3 = boat.basis.y
	var l_at: Vector3 = _in_yard(grips[0]).lerp(boat.transform * Vector3(-.55, .21, -.14), left_down).lerp(knob, left_reel)
	l_at += Vector3(0, .07 * sin(PI * left_down) + .06 * sin(PI * left_reel), 0)
	var r_at: Vector3 = _in_yard(grips[1]).lerp(cork, right) + Vector3(0, .08 * sin(PI * right), 0)
	var l_fingers: Vector3 = (-boat.basis.z).lerp(-rod.z * .8 + rod.x * .25 + rod.y * .2, left_reel).normalized()
	var r_fingers: Vector3 = (-boat.basis.z).lerp(-rod.z * .72 - rod.x * .35 - rod.y * .45, right).normalized()
	var hands: Array = [
		{"palm": l_at, "fingers": l_fingers, "faces": (-up).lerp(rod.x, left_reel).normalized(), "w": 1.0,
			"grip": 1.0 - .75 * sin(PI * left_down) - .4 * left_down * (1.0 - left_reel)},
		{"palm": r_at, "fingers": r_fingers, "faces": (-up).lerp(-rod.x, right).normalized(), "w": 1.0,
			"grip": 1.0 - .85 * smoothstep(SETTLE_SHIP_END, SETTLE_SHIP_END + .3, t) * (1.0 - smoothstep(SETTLE_HANDS_END - .38, SETTLE_HANDS_END - .02, t))}]
	var look: Vector3 = Vector3.INF
	if _flinch_t >= 0.0: look = boat.transform * Vector3(2.4 * smoothstep(.55, 1.3, _flinch_t) + .2, 1.0 - .6 * _flinch_t, -1.6)
	elif t < SETTLE_RAISE_END and right > .02: look = cork
	elif state == State.FISH: look = _lure if _fish_c > CAST_RELEASE else boat.transform * Vector3(0, .4, -CAST_REACH)
	_put_seated(hands, twist, tilt, look)


func _put_seated(hands: Array, twist: float, tilt: float, look: Vector3) -> void:
	var yaw: float = boat.rotation.y - PI
	var b: Transform3D = boat.transform
	_put_body({"hips": b * (_seat.position + Vector3(0, .12, 0)), "yaw": yaw, "lean": _lean, "twist": twist, "tilt": tilt, "w": 1.0,
		"feet": [[b * (_floor.position + Vector3(-.15, .12, 0)), yaw], [b * (_floor.position + Vector3(.15, .12, 0)), yaw]],
		"hands": hands, "look": look, "look_w": 0.0 if look == Vector3.INF else .85})


## Lays his body: pelvis on a point, boots flat on theirs (left, right), a bend shared over the back, palms on what they hold.
func _put_body(at: Dictionary) -> void:
	var w: float = at["w"]
	var yaw: float = at["yaw"]
	var facing := Basis(Vector3.UP, yaw)
	var hips: Vector3 = at["hips"]
	actor.rotation = Vector3(0, yaw, 0)
	actor.facing = yaw
	var under: Vector3 = hips - facing * _hip_actor
	actor.position = under if w >= 1.0 else (at["stand"] as Vector3).lerp(under, w)
	actor._floor_y = actor.position.y
	_rig.begin()
	_rig.seat(hips, w)
	_rig.square(facing.x, w)
	_rig.upright(Vector3.UP, w)
	_rig.lean(facing.x, float(at["lean"]) * w)
	_rig.lean(facing.z, float(at.get("tilt", 0.0)))
	_rig.lean(Vector3.UP, float(at.get("twist", 0.0)))
	for i in 2:
		var side: String = "Left" if i == 0 else "Right"
		var foot: Array = at["feet"][i]
		var toes := Basis(Vector3.UP, float(foot[1]))
		_rig.foot(side, foot[0], facing.z + Vector3.UP * .25 + facing.x * (.12 if i == 0 else -.12), toes.z, w)
	if float(at["look_w"]) > 0.0: _rig.look(at["look"], at["look_w"])
	for i in 2:
		_take_hold("Left" if i == 0 else "Right", at["hands"][i], facing)


## The palm itself on the point (not the wrist): the wrist is moved until the knuckles sit there.
func _take_hold(side: String, hand: Dictionary, facing: Basis) -> void:
	var w: float = hand["w"]
	if w <= 0.0: return
	var out: float = 1.0 if side == "Left" else -1.0
	var pole: Vector3 = facing * Vector3(out * .7, -.8, -.35)
	var want: Vector3 = hand["palm"]
	var wrist: Vector3 = want - (hand["fingers"] as Vector3) * .09
	for pass_i in (3 if w >= 1.0 else 1):
		_rig.hand(side, wrist, pole, hand["fingers"], hand["faces"], w, hand["grip"])
		wrist += want - (_rig.at(side + "HandIndex1") + _rig.at(side + "HandPinky1")) * .5


# --- tackle -------------------------------------------------------------------------------------------------------------------------

const ROD_AHEAD := 2.2              # metres of rod in front of his hand
const ROD_SEGMENTS := 10


func _stick(parent: Node3D, thick: float, thin: float, length: float, m: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = thick
	mesh.top_radius = thin
	mesh.height = length
	mesh.radial_segments = 10
	mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.rotation.x = -PI * .5                                 # the cylinder's top looks along -Z, up the rod
	parent.add_child(mi)
	return mi


static func _finish(c: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


## A split-cane rod: cork handle where his right hand holds it, a brass reel with a crank for his left, a tapering tip that bends.
func _build_fishing_tackle() -> void:
	_rod = Node3D.new()
	_rod.name = "FishingRod"
	boat.add_child(_rod)
	var cane := _finish(Color(.40, .23, .09), .35)
	var brass := _finish(Color(.62, .46, .20), .32, .85)
	var cork := _finish(Color(.62, .46, .29), .95)
	_stick(_rod, .017, .015, .42, cork).position.z = .07
	_stick(_rod, .021, .021, .03, brass).position.z = .28
	var length: float = (ROD_AHEAD - .14) / ROD_SEGMENTS
	var hold: Node3D = _rod
	for i in ROD_SEGMENTS:
		var seg := Node3D.new()
		seg.position.z = -.14 if i == 0 else -length
		hold.add_child(seg)
		_stick(seg, lerpf(.012, .003, float(i) / ROD_SEGMENTS), lerpf(.012, .003, float(i + 1) / ROD_SEGMENTS), length, cane).position.z = -length * .5
		if i % 3 == 0:
			var guide := MeshInstance3D.new()
			var hoop := TorusMesh.new()
			hoop.inner_radius = .007
			hoop.outer_radius = .010
			hoop.rings = 10
			hoop.ring_segments = 5
			guide.mesh = hoop
			guide.material_override = brass
			guide.position = Vector3(0, -.018, -length)
			guide.rotation.x = PI * .5
			seg.add_child(guide)
		_rod_segments.append(seg)
		hold = seg
	var tip := Node3D.new()
	tip.name = "Tip"
	tip.position.z = -length
	hold.add_child(tip)
	_rod_segments.append(tip)
	var reel := Node3D.new()
	reel.name = "Reel"
	reel.position = Vector3(0, -.062, -.13)
	_rod.add_child(reel)
	var drum := _stick(reel, .040, .040, .045, brass)
	drum.rotation = Vector3(0, 0, PI * .5)
	_crank = Node3D.new()
	_crank.position.x = -.032
	reel.add_child(_crank)
	var arm := _stick(_crank, .005, .005, .065, brass)
	arm.position.z = -.032
	var knob := _stick(_crank, .010, .010, .035, cork)
	knob.rotation = Vector3(0, 0, PI * .5)
	knob.position = Vector3(-.018, 0, -.062)
	var left := Node3D.new()
	left.position = Vector3(-.026, 0, -.062)
	_crank.add_child(left)
	var right := Node3D.new()
	_rod.add_child(right)
	_fish_grips = [left, right]
	_line_mesh = MeshInstance3D.new()
	_line_mesh.name = "FishingLine"
	add_child(_line_mesh)
	var thread := _finish(Color(.80, .78, .66), 1.0)
	thread.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line_mesh.material_override = thread
	_line_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bobber = MeshInstance3D.new()
	_bobber.name = "Float"
	var ball := SphereMesh.new()
	ball.radius = .045
	ball.height = .10
	_bobber.mesh = ball
	_bobber.material_override = _finish(Color(.70, .10, .06), .3)
	var cap := MeshInstance3D.new()
	var half := SphereMesh.new()
	half.radius = .0465
	half.height = .05
	half.is_hemisphere = true
	cap.mesh = half
	cap.material_override = _finish(Color(.92, .90, .84), .3)
	_bobber.add_child(cap)
	add_child(_bobber)
	_hooked = Ep2LakeFishGag.make_body(.46)
	if _hooked != null:
		_hooked.name = "HookedFish"
		add_child(_hooked)
		_hooked.hide()
	_ripples = Ep2WaterRipples.new()
	_ripples.name = "FloatRipples"
	_ripples.water_y = WATER_Y
	add_child(_ripples)
	_reel_in()


## The float snug against the tip, nothing out.
func _reel_in() -> void:
	_flying = false
	_line_out = LINE_STOWED
	_cast = 0.0
	_lure = _tip() - Vector3(0, LINE_STOWED, 0)
	_lure_v = Vector3.ZERO
	_hooked_drop = Vector3.INF
	if _hooked != null: _hooked.hide()
	_draw_line()


## The rod's tip in the yard (this node's own space), bend and all.
func _tip() -> Vector3:
	var t: Transform3D = boat.transform * _rod.transform
	for seg in _rod_segments: t = t * seg.transform
	return t.origin


## The float as a weight on a line: it swings from the tip, flies when he lets go, rides the water, and comes when he reels.
func _step_line(delta: float) -> void:
	var tip: Vector3 = _tip()
	var out: float = LINE_STOWED
	if state == State.FISH: out = LINE_HANG
	elif _settle_t > SETTLE_RAISE_END: out = lerpf(LINE_STOWED, LINE_HANG, smoothstep(SETTLE_RAISE_END, SETTLE_SECONDS, _settle_t))
	var waiting: bool = state == State.FISH and _fish_c >= CAST_RELEASE and _fish_c < REEL_AT
	var reeling: bool = state == State.FISH and _fish_c >= REEL_AT and _fish_c < REEL_END
	if waiting:
		_line_out = maxf(_line_out, tip.distance_to(_lure) + .3)
	elif reeling:
		_line_out = move_toward(_line_out, LINE_HANG, delta * (_line_out - LINE_HANG + .35) / maxf(.12, (REEL_END - .5 - _fish_c) * .55))
	else:
		_line_out = move_toward(_line_out, out, delta * 1.6)
	var steps: int = maxi(1, ceili(delta * 120.0))
	var h: float = delta / steps
	for i in steps:
		_lure_v.y -= 9.8 * h
		if not _flying: _lure_v *= maxf(0.0, 1.0 - (1.2 if waiting else 3.2) * h)
		var next: Vector3 = _lure + _lure_v * h
		if _catch_at == Catch.CAST and _flying:
			_lure = next
			if _fish_c >= CAST_RELEASE + CAST_FLIGHT: _hook_catch(tip)
			continue
		if _catch_at == Catch.HOOKED:
			if _fish_c < STRIKE_AT:
				_lure_v = Vector3.ZERO
				continue
			_lure_v *= maxf(0.0, 1.0 - 3.0 * h)
			var bed: float = _catch_floor(next)
			if next.y <= bed:
				next.y = bed
				_lure_v = Vector3(_lure_v.x, 0, _lure_v.z) * maxf(0.0, 1.0 - 4.0 * h)
			if next.distance_to(tip) > _line_out:
				next = tip + (next - tip).normalized() * _line_out
				next.y = clampf(next.y, bed, maxf(bed, tip.y - _line_out * .8))      # a load hangs: it never swings up over the tip
				_lure_v = ((next - _lure) / h).limit_length(6.0)
			_lure = next
			continue
		if next.y <= WATER_Y and tip.y - _line_out <= WATER_Y:
			if _flying:
				_flying = false
				_cast = 1.0
				_line_out = next.distance_to(tip) + .5
				_touch_water(next, 1.4)
				_plop(next, 2.1, -15.0)
			next.y = WATER_Y
			_lure_v = Vector3(_lure_v.x, 0, _lure_v.z) * maxf(0.0, 1.0 - 5.0 * h)
		if not _flying and next.distance_to(tip) > _line_out:
			next = tip + (next - tip).normalized() * _line_out
			_lure_v = ((next - _lure) / h).limit_length(9.0)
		_lure = next
	if _flying: _cast = clampf((_fish_c - CAST_RELEASE) / CAST_FLIGHT, 0.0, .99)
	elif not waiting: _cast = 0.0
	_step_catch(delta)
	_ripple_t -= delta
	if _catch_at != Catch.NONE: pass
	elif waiting and _cast >= 1.0 and _ripple_t <= 0.0:
		var nibble: bool = _nibble() > .02
		_ripple_t = .5 if nibble else 3.4
		_touch_water(_lure, .55 if nibble else .3)
	elif reeling and _lure.y < WATER_Y + .05 and _ripple_t <= 0.0:
		_ripple_t = .28
		_touch_water(_lure, .8 if _fish_on() else .45)
	_step_hooked(delta, reeling)
	_draw_line()


# --- fetching something off the bank with the rod ------------------------------------------------------------------------------------

enum Catch { NONE, CAST, HOOKED, ABOARD }
const CATCH_HOOK := Vector3(0, .2, .52)                  # where his hook bites: the horseshoe on the board's nose
const CATCH_LIES := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0.9131, 0.4078), Vector3(0, 0.4078, -0.9131)), Vector3(0, .30, -1.48))      # propped on the bow, clear of his boots
var _rest_rod: bool = false
var _catch: Node3D = null
var _catch_at: int = Catch.NONE
var _catch_bed: Callable
var _catch_wet: bool = false
var _catch_lift: float = 0.0
var _catch_tow := Vector3.RIGHT
var _catch_k: float = 0.0                                # 0 hanging from the rod .. 1 lying in the boat
var _catch_from := Transform3D.IDENTITY
signal caught


## Cast for `thing` (a node in this lake's space), hook it, reel it over the water and lay it in the boat. `bed` gives the ground at (x, z).
func fetch(thing: Node3D, bed: Callable) -> void:
	_catch = thing
	_catch_bed = bed
	_catch_at = Catch.NONE
	_catch_wet = false
	_catch_lift = 0.0
	_catch_k = 0.0


func is_fetching() -> bool: return _catch != null


## It lies in the boat from the start (he fetched it on an earlier day).
func stow(thing: Node3D) -> void:
	if thing.get_parent() != null: thing.get_parent().remove_child(thing)
	boat.add_child(thing)
	thing.transform = CATCH_LIES


func _drop_catch() -> void:
	_catch = null
	_catch_at = Catch.NONE


func _hook_catch(tip: Vector3) -> void:
	_flying = false
	_cast = 1.0
	_catch_at = Catch.HOOKED
	_lure = _catch.position + _catch.basis * CATCH_HOOK
	_lure_v = Vector3.ZERO
	_line_out = _lure.distance_to(tip) + .1
	_catch_tow = _catch.basis.z


func _catch_floor(at: Vector3) -> float:
	return maxf(float(_catch_bed.call(at.x, at.z)) + CATCH_HOOK.y, WATER_Y + .12)


## The board follows the hook: round onto the line, down the bank, across the water, up off it under the rod's tip, then into the boat.
func _step_catch(delta: float) -> void:
	if _catch == null or _catch_at < Catch.HOOKED: return
	if _catch_at == Catch.HOOKED and _fish_c >= STRIKE_AT:
		var tip: Vector3 = _tip()
		var flat := Vector3(tip.x - _lure.x, 0, tip.z - _lure.z)
		if flat.length() > .6:
			_catch_tow = _catch_tow.slerp(flat.normalized(), clampf(delta * 5.0, 0.0, 1.0)).normalized()
		_catch_lift = move_toward(_catch_lift, smoothstep(.05, .6, _lure.y - _catch_floor(_lure)), delta * 3.0)
		var a: float = _catch_lift * 1.45
		var nose: Vector3 = _catch_tow * cos(a) + Vector3.UP * sin(a)
		var deck: Vector3 = Vector3.UP * cos(a) - _catch_tow * sin(a)
		_catch.basis = Basis(deck.cross(nose), deck, nose)
		_catch.position = _lure - _catch.basis * CATCH_HOOK
		var wet: bool = float(_catch_bed.call(_lure.x, _lure.z)) < WATER_Y and _catch_lift < .3
		if wet and not _catch_wet:
			_touch_water(_lure, 2.0)
			_plop(_lure, .9, -5.0)
		_catch_wet = wet
		if wet and _ripple_t <= 0.0:
			_ripple_t = .16
			_touch_water(_lure, .9)
		if _fish_c >= REEL_END + .3:
			_catch_at = Catch.ABOARD
			_catch_from = boat.transform.affine_inverse() * _catch.transform
			_catch.get_parent().remove_child(_catch)
			boat.add_child(_catch)
			_catch.transform = _catch_from
	elif _catch_at == Catch.ABOARD:
		_catch_k = minf(1.0, _catch_k + delta / 1.1)
		var e: float = smoothstep(0.0, 1.0, _catch_k)
		_catch.transform = Transform3D(Basis(_catch_from.basis.get_rotation_quaternion().slerp(CATCH_LIES.basis.get_rotation_quaternion(), e)),
			_catch_from.origin.lerp(CATCH_LIES.origin, e) + Vector3(0, .25 * sin(PI * e), 0))
		if _catch_k >= 1.0:
			rock()
			_drop_catch()
			caught.emit()


## How far something under the water is pulling the float down: two nibbles, then the take.
func _nibble() -> float:
	if state != State.FISH or _cast < 1.0 or _catch_at != Catch.NONE: return 0.0
	var pull: float = 0.0
	for at in [8.6, 9.3, 12.4]:
		pull = maxf(pull, .05 * sin(PI * clampf((_fish_c - float(at)) / .35, 0.0, 1.0)))
	return maxf(pull, .16 * smoothstep(BITE_AT, BITE_AT + .25, _fish_c) * (1.0 - smoothstep(STRIKE_AT, STRIKE_AT + .2, _fish_c)))


func _step_hooked(delta: float, reeling: bool) -> void:
	if _hooked == null: return
	var skin := _hooked.material_override as ShaderMaterial
	skin.set_shader_parameter("beat", _time * 24.0)
	if _hooked_drop != Vector3.INF:                          # it threw the hook: back into the lake
		_hooked_drop.y -= 9.8 * delta
		_hooked.position += _hooked_drop * delta
		_hooked.rotation.x += delta * 5.0
		if _hooked.position.y < WATER_Y - .25:
			_hooked_drop = Vector3.INF
			_hooked.hide()
			_touch_water(_hooked.position, 1.8)
			_plop(_hooked.position, 1.5, -9.0)
	elif reeling and _fish_on() and _fish_c > REEL_AT + .4:
		var tip: Vector3 = _tip()
		var up_line: Vector3 = (tip - _lure).normalized()
		if tip.distance_to(_lure) < 1.75 and _hooked.visible:
			_hooked_drop = Vector3(up_line.z * .5, 1.6, -up_line.x * .5) - Vector3(up_line.x, 0, up_line.z) * .8
			return
		if tip.distance_to(_lure) < 1.75: return
		_hooked.show()
		var fight: float = .35 * sin(_time * 7.0)
		var nose: Vector3 = (up_line + up_line.cross(Vector3.UP).normalized() * fight).normalized()
		_hooked.basis = Basis.looking_at(-nose, Vector3.UP).scaled(Vector3.ONE * (.46 / Ep2LakeFishGag.LENGTH))
		_hooked.position = _lure - nose * .26 + Vector3(0, -.02 + .07 * maxf(0.0, sin(_time * 5.0)), 0)


func _touch_water(at: Vector3, size: float) -> void:
	if _ripples.is_inside_tree(): _ripples.touch(to_global(at), size)


func _plop(at: Vector3, pitch: float, db: float) -> void:
	if not is_inside_tree() or not ResourceLoader.exists(SPLASH): return
	var sfx := AudioStreamPlayer3D.new()
	sfx.stream = load(SPLASH) as AudioStream
	sfx.bus = "SFX"
	sfx.pitch_scale = pitch
	sfx.volume_db = db
	sfx.unit_size = 7.0
	add_child(sfx)
	sfx.position = at
	sfx.play()
	sfx.finished.connect(sfx.queue_free)


func _draw_line() -> void:
	var tip: Vector3 = _tip()
	var ride: Vector3 = _lure
	if _cast >= 1.0: ride.y += .012 * sin(_time * 2.1) - _nibble()
	_bobber.position = ride
	_line_mesh.visible = _line_out > .12
	if not _line_mesh.visible: return
	var slack: float = clampf(_line_out - tip.distance_to(ride), 0.0, .4) + (.16 if _cast >= 1.0 and _fish_c < STRIKE_AT else (.5 * sin(PI * _cast) if _flying else 0.0))
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 17:
		var k: float = i / 16.0
		var p: Vector3 = tip.lerp(ride, k)
		p.y = maxf(p.y - slack * sin(PI * k), minf(p.y, WATER_Y + .004))
		mesh.surface_add_vertex(p)
	mesh.surface_end()
	_line_mesh.mesh = mesh


# --- what the lake asks him ---------------------------------------------------------------------------------------------------------

## Already fishing when Lil Blunt rides back from the ridge: seated at FISH_SPOT, oars shipped, line in the water. No reset to rowing.
func start_fishing_now(yaw: float = FISH_YAW) -> void:
	if not ready_art: return
	reset_routine()
	hold_fishing = true
	state = State.FISH
	casts = 1
	_fish_t = 0.0
	_fish_c = CAST_END
	boat.position = FISH_SPOT
	boat.rotation = Vector3(0.0, yaw, 0.0)
	_rope.hide()
	_wake.hide()
	for i in 2:
		var sign_side: float = -1.0 if i == 0 else 1.0
		_oar_from[i] = Vector3(0.0, sign_side * SHIP_YAW, -sign_side * .02)
	_settle_t = SETTLE_SECONDS
	_drive_clip(true, .01)
	_apply_settle(_settle_t)
	_lure = _cast_mark()
	_lure_v = Vector3.ZERO
	_cast = 1.0
	_hold_station(0.0001)
	_update_water_cut()


## Rod up, float on the water, nothing happening yet: the moment for something to jump over him.
func is_fishing_settled() -> bool:
	return ready_art and state == State.FISH and _cast >= 1.0 and _fish_c >= CAST_END and _fish_c < BITE_AT


const FLINCH_SECONDS := 1.9
## Something huge is about to go over his hat: after `delay` seconds he ducks under it, watches where it went, then minds his line.
func flinch(delay: float = 0.0) -> void:
	_flinch_t = 0.0
	_flinch_wait = delay


## A big body hits the water beside the boat.
func rock() -> void: _rock = 1.0


var _flinch_wait: float = 0.0
func _advance_flinch(delta: float) -> void:
	if _flinch_wait > 0.0:
		_flinch_wait -= delta
	elif _flinch_t >= 0.0:
		_flinch_t += delta
		if _flinch_t > FLINCH_SECONDS: _flinch_t = -1.0


## Logan's head in boat space (the fish gag aims its arc over it).
func head_local() -> Vector3:
	var key: String = "Head" if _ids.has("Head") else "Neck"
	return boat.to_local(_pose_world(key).origin)


## Rod tip in world space (where the line leaves the rod).
func rod_tip_world() -> Vector3: return to_global(_tip())
func line_visible() -> bool: return _line_mesh.visible
func bobber_world() -> Vector3: return _bobber.global_position
func palm_position(side: String) -> Vector3: return _pose_world(side + "Hand") * (_palms[side] as Vector3)
func seat_error() -> float: return _pose_world("Hips").origin.distance_to(boat.to_global(_seat.position + Vector3(0, .12, 0)))


## A node inside the boat, in the yard's space (works outside the scene tree and under a moved parent).
func _in_yard(n: Node3D) -> Vector3:
	var t := Transform3D.IDENTITY
	var c: Node = n
	while c != self:
		t = (c as Node3D).transform * t
		c = c.get_parent()
	return t.origin


func _rest_world(key: String) -> Transform3D:
	return _sk.global_transform * (_rest[key] as Transform3D)


func _pose_world(key: String) -> Transform3D:
	return _sk.global_transform * _sk.get_bone_global_pose(int(_ids[key]))


func _update_mooring() -> void:
	var a := Vector3(3.4, .17, 10.0)
	var b: Vector3 = _in_yard(_stern)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		var p: Vector3 = a.lerp(b, float(i) / 20.0) + Vector3(0, -.14 * sin(PI * float(i) / 20.0), 0)
		var q: Vector3 = a.lerp(b, float(i + 1) / 20.0) + Vector3(0, -.14 * sin(PI * float(i + 1) / 20.0), 0)
		var w := Vector3(.009, 0, 0)
		for v in [p-w, q+w, q-w, p-w, p+w, q+w]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	_rope.mesh = st.commit()

func _update_water_cut() -> void:
	if _water_material != null and boat != null:
		_water_material.set_shader_parameter("boat_inverse", boat.global_transform.affine_inverse())
