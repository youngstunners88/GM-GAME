class_name Ep2TownLife
extends Node3D

const HORSE := "res://src/episode2/assets/town/horse.glb"           # head toward +X, 3 clips: horse_stand / horse_graze / horse_walk
const WATER_SHADER := "res://src/episode2/art/water_river.gdshader"
const ROCK := "res://src/episode2/assets/woods/woods_rock.glb"

const TRAIN_SPEED := 7.0                         # m/s
const TRAIN_FROM_X := 190.0
const TRAIN_GONE_X := -215.5                     # the last car is past the left edge of the view
const TRAIN_GAP := 22.0                          # seconds of empty track between trains
const RAIL_TOP := 0.52
const BUILDING_HEIGHT := 6.0
const RAILWAY_LENGTH := 800.0                    # metres of ballast, rails and ties, centred on the street

## Which of Ep2GoldTrain.DAYS runs next. Shared, so coming back into the town carries on the sequence.
static var _next_train: int = 0

var _train: Ep2GoldTrain
var _smoke: CPUParticles3D
const TRAIN_STEAM_SFX := "res://src/episode2/extras/audio/town/train_steam_loop.ogg"
const TRAIN_STEAM_WHISTLE_SFX := "res://src/episode2/extras/audio/town/train_whistle_steam.ogg"
const TRAIN_CARS_SFX := "res://src/episode2/extras/audio/town/train_cars_loop.ogg"
const TRAIN_BELL_SFX := "res://src/episode2/extras/audio/town/train_bell.wav"
const TOWN_SFX_ROOT := "res://src/episode2/extras/audio/town/"
const TRAIN_RUN_DB := 6.0
const TRAIN_WHISTLE_DB := 6.0
const TRAIN_CARS_DB := 4.0
const TRAIN_BELL_DB := 4.0
const TRAIN_UNDER_SPEECH_DB := -12.0            # how far the train dips while someone is talking
const TRAIN_UNIT_SIZE := 42.0                   # full level within 42 m; ~-8 dB at mid-street; silent past MAX
const TRAIN_MAX_DISTANCE := 245.0
const WHISTLE_AT_X := [150.0, 40.0]             # blow as it appears, and as it comes level with the town
const BELL_AT_X := [105.0, 8.0]                 # rung on the way in and again at the end of the street
var _run_sfx: AudioStreamPlayer3D
var _cars_sfx: AudioStreamPlayer3D
var _bell_sfx: AudioStreamPlayer3D
var _whistle_sfx: AudioStreamPlayer3D
var _whistles_due: Array = []
var _bells_due: Array = []
var _train_x: float = TRAIN_FROM_X
var _wait: float = 4.0
const DEAD_ROLL := 1.46                   # on its side, one shoulder still a little off the ground
const DEAD_LYING_Y := 0.27

var _walker: Node3D
var _walker_dir: float = 1.0
## Inferno's quad in this street: () -> [Vector3 position, float yaw], or [] while there is none.
var quad_fn: Callable = Callable()
var _walker_held: float = 0.0
var _t: float = 0.0
var _rng := RandomNumberGenerator.new()
## Horse ambience is explicitly enabled by GoldTownChamber, so a TownLife backdrop in the woods/a prebuild stays silent.
var town_ambient: bool = false
var _horse_voices: Dictionary = {}
var _horse_next: Dictionary = {}
var _horse_rows: Dictionary = {}
var _dead_horses: Dictionary = {}
var _props: Array = []
var _last_horse_sound: float = -100.0
var _hooves: AudioStreamPlayer3D = null
var horse_effect_counts: Dictionary = {}


## [x, z, yaw, clip]: horses tied at the hitch rails (head to the rail), one grazing by the armory lane. Yaw 0 = head toward +X.
const HORSES: Array = [
	[-4.5, 1418.0, PI, "horse_stand"], [4.5, 1431.0, 0.0, "horse_graze"], [-4.5, 1441.0, PI, "horse_stand"],
	[-27.0, 1462.5, 2.4, "horse_graze"],
]
const HORSE_END := 0.72                                               # m from a horse's middle to its chest / rump
const HORSE_END_R := 0.4
const SPINE := 0.86                                                   # a horse on the ground: a capsule this long either side of its middle
const GIRTH := 0.33
const DEAD_ACROSS := Vector2(0.95, 1.0)                              # lying: how far its middle is to the side, and its radius
const QUAD_KEEP := 0.5                                                # m the roaming horse keeps off the quad
const QUAD_WAIT := 2.0                                                # s it waits for the quad before it turns back
const QUAD_ROAD := preload("res://src/episode2/actors/ep2_quad_road.gd")
const WALK_FROM := Vector3(8.0, 0.0, 1453.5)                          # past the Grand Hotel porch end (z 1451.2): his whole length stays off the boards
const WALK_TO := Vector3(8.0, 0.0, 1472.0)


static func build(root: Node3D, props: Array) -> void:
	var life := Ep2TownLife.new()
	life.name = "TownLife"
	root.add_child(life)
	life._build_river()
	if Ep2Slice.due(): await Ep2Slice.next()
	life._build_railway()
	if Ep2Slice.due(): await Ep2Slice.next()
	life._build_train()
	await Ep2Slice.warm(HORSE)
	life._build_horses(props)


func _build_river() -> void:
	var z: float = Ep2GoldTown.RIVER_Z
	var w: float = Ep2GoldTown.RIVER_W
	var bank := MeshInstance3D.new()
	bank.name = "RiverBank"
	var bm := PlaneMesh.new()
	bm.size = Vector2(520.0, w + 7.0)
	bank.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.33, 0.25, 0.16)
	bmat.roughness = 1.0
	bank.material_override = bmat
	bank.position = Vector3(0.0, 0.02, z)
	add_child(bank)
	var water := MeshInstance3D.new()
	water.name = "River"
	var pm := PlaneMesh.new()
	pm.size = Vector2(520.0, w)
	water.mesh = pm
	if ResourceLoader.exists(WATER_SHADER):
		var sm := ShaderMaterial.new()
		sm.shader = load(WATER_SHADER)
		water.material_override = sm
	else:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color(0.08, 0.26, 0.34)
		water.material_override = fallback
	water.position = Vector3(0.0, 0.07, z)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	# boulders on the banks so the river sits in the land (the town's own rock, hashed so both rooms agree)
	if ResourceLoader.exists(ROCK):
		var rock_scene: PackedScene = load(ROCK)
		for i in 14:
			var rx: float = -120.0 + float(i) * 18.0 + 6.0 * sin(float(i) * 2.3)
			var side: float = -1.0 if i % 2 == 0 else 1.0
			var r: Node3D = rock_scene.instantiate() as Node3D
			r.position = Vector3(rx, -0.2, z + side * (w * 0.5 + 1.2 + float(i % 3)))
			r.rotation.y = float(i) * 1.7
			r.scale = Vector3.ONE * (0.8 + 0.5 * float(i % 4))
			add_child(r)


func _build_railway() -> void:
	var z: float = Ep2GoldTown.TRACK_Z
	var ballast := MeshInstance3D.new()
	ballast.name = "Ballast"
	var bm := BoxMesh.new()
	bm.size = Vector3(RAILWAY_LENGTH, 0.36, 3.6)
	ballast.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.36, 0.33, 0.30)
	bmat.roughness = 1.0
	ballast.material_override = bmat
	ballast.position = Vector3(0.0, 0.18, z)
	add_child(ballast)
	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_color = Color(0.30, 0.28, 0.30)
	rail_mat.metallic = 0.0
	rail_mat.roughness = 0.6
	for s in [-0.78, 0.78]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(RAILWAY_LENGTH, 0.14, 0.14)
		rail.mesh = rm
		rail.material_override = rail_mat
		rail.position = Vector3(0.0, RAIL_TOP - 0.04, z + float(s))
		add_child(rail)
	var tie_mesh := BoxMesh.new()
	tie_mesh.size = Vector3(0.26, 0.15, 2.5)
	var tie_mat := StandardMaterial3D.new()
	tie_mat.albedo_color = Color(0.20, 0.13, 0.08)
	tie_mat.roughness = 1.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tie_mesh
	var n: int = int(RAILWAY_LENGTH / 0.7)
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(-RAILWAY_LENGTH * 0.5 + float(i) * 0.7, 0.42, z)))
	var ties := MultiMeshInstance3D.new()
	ties.name = "Ties"
	ties.multimesh = mm
	ties.material_override = tie_mat
	ties.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ties)


func _build_train() -> void:
	_train = Ep2GoldTrain.make(Ep2GoldTrain.DAYS[_next_train])
	_train.name = "Train"
	add_child(_train)
	_smoke = Ep2GoldTrain.plume(Color(0.36, 0.34, 0.33), 96, 4.5, 1.7)
	_smoke.name = "Smoke"
	_train.add_child(_smoke)
	_train.position = Vector3(TRAIN_FROM_X, RAIL_TOP + 0.08, Ep2GoldTown.TRACK_Z)
	_train.visible = false
	_smoke.emitting = false
	_run_sfx = _train_sound("TrainRunSfx", TRAIN_RUN_DB, Vector3(2.0, 1.6, 0.0))
	_whistle_sfx = _train_sound("TrainWhistleSfx", TRAIN_WHISTLE_DB, Ep2GoldTrain.WHISTLE)
	_cars_sfx = _train_sound("TrainCarsSfx", TRAIN_CARS_DB, Vector3(_train.length_behind * 0.6, 0.6, 0.0))
	_bell_sfx = _train_sound("TrainBellSfx", TRAIN_BELL_DB, Ep2GoldTrain.BELL)
	_fit_train()


## Put the smoke and the sounds where this train's fittings are; a bigger engine smokes more and sounds deeper.
func _fit_train() -> void:
	var bulk: float = _train.bulk()
	_smoke.position = _train.fitting(Ep2GoldTrain.FUNNEL)
	_smoke.scale_amount_min = 0.8 * bulk
	_smoke.scale_amount_max = 1.25 * bulk
	_whistle_sfx.position = _train.fitting(Ep2GoldTrain.WHISTLE, true)
	_bell_sfx.position = _train.fitting(Ep2GoldTrain.BELL)
	_cars_sfx.position.x = _train.length_behind * 0.6
	for voice in [_run_sfx, _whistle_sfx, _cars_sfx, _bell_sfx]:
		voice.pitch_scale = 1.0 / bulk


## The clatter comes from the cars nearest the listener, so a long train is heard until its last car has gone by.
func _cars_sound_follow() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		_cars_sfx.position.x = clampf(_train.to_local(cam.global_position).x, _train.length_behind * 0.25, _train.length_behind * 0.95)


## True when one of the town's buildings stands on a normalized world line within `reach` metres.
func building_on_line(eye: Vector3, dir: Vector3, reach: float) -> bool:
	for entry in Ep2GoldTown.LAYOUT:
		var size: Array = Ep2GoldTown.FOOTPRINT.get(entry[0], [])
		if size.is_empty():
			continue
		var inv: Transform3D = (global_transform * Ep2GoldTown.building_xform(entry)).affine_inverse()
		var from: Vector3 = inv * eye
		var walls := AABB(Vector3(-float(size[0]) * 0.5, 0.0, -float(size[1])), Vector3(size[0], BUILDING_HEIGHT, size[1]))
		var at: Variant = walls.intersects_ray(from, inv.basis * dir)
		if at != null and (at as Vector3).distance_to(from) < reach:
			return true
	return false


func _train_sound(n: String, db: float, at: Vector3) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = n
	p.bus = "SFX"
	p.volume_db = db
	p.unit_size = TRAIN_UNIT_SIZE
	p.max_distance = TRAIN_MAX_DISTANCE
	p.max_db = 6.0
	p.attenuation_filter_cutoff_hz = 9000.0      # a distant train keeps some of its clack (the 5 kHz default dulls it to a hum)
	p.position = at
	_train.add_child(p)
	return p


## The sound files live in the streamed extras pack: load them when the train first runs, not at build time (the pack may still be
## arriving while the woods are built). Only in the room being played: a room built off-screen stays silent.
func _ensure_train_audio() -> bool:
	if _run_sfx == null or not is_inside_tree() or get_viewport() != get_tree().root:
		return false
	if _run_sfx.stream == null and ResourceLoader.exists(TRAIN_STEAM_SFX):
		_run_sfx.stream = load(TRAIN_STEAM_SFX)
		(_run_sfx.stream as AudioStreamOggVorbis).loop = true
	if _whistle_sfx.stream == null and ResourceLoader.exists(TRAIN_STEAM_WHISTLE_SFX):
		_whistle_sfx.stream = load(TRAIN_STEAM_WHISTLE_SFX)
	if _cars_sfx.stream == null and ResourceLoader.exists(TRAIN_CARS_SFX):
		_cars_sfx.stream = load(TRAIN_CARS_SFX)
		(_cars_sfx.stream as AudioStreamOggVorbis).loop = true
	if _bell_sfx.stream == null and ResourceLoader.exists(TRAIN_BELL_SFX):
		_bell_sfx.stream = load(TRAIN_BELL_SFX)
	return _run_sfx.stream != null


func _train_audio_step() -> void:
	if _run_sfx == null:
		return
	if not _train.visible:
		for voice in [_run_sfx, _cars_sfx, _bell_sfx, _whistle_sfx]:
			if voice.playing:
				voice.stop()
		return
	if not _ensure_train_audio():
		return
	if not _run_sfx.playing:
		_run_sfx.play(fmod(_t, maxf(1.0, _run_sfx.stream.get_length())))
	if _cars_sfx.stream != null and not _cars_sfx.playing:
		_cars_sfx.play()
	_cars_sound_follow()
	var am: Node = get_node_or_null("/root/AudioManager")
	var talking: bool = am != null and am.has_method("is_speech_ducking") and bool(am.call("is_speech_ducking"))
	var goal: float = TRAIN_RUN_DB + (TRAIN_UNDER_SPEECH_DB if talking else 0.0)
	_run_sfx.volume_db = move_toward(_run_sfx.volume_db, goal, 30.0 * get_process_delta_time())
	for voice in [[_cars_sfx, TRAIN_CARS_DB], [_whistle_sfx, TRAIN_WHISTLE_DB], [_bell_sfx, TRAIN_BELL_DB]]:
		voice[0].volume_db = move_toward(voice[0].volume_db, float(voice[1]) + (TRAIN_UNDER_SPEECH_DB if talking else 0.0), 30.0 * get_process_delta_time())
	if not _whistles_due.is_empty() and _train_x <= float(_whistles_due[0]):
		_whistles_due.pop_front()
		if _whistle_sfx.stream != null and not talking:
			_whistle_sfx.play()
	if not _bells_due.is_empty() and _train_x <= float(_bells_due[0]):
		_bells_due.pop_front()
		if _bell_sfx.stream != null and not talking:
			_bell_sfx.play()


func _build_horses(props: Array) -> void:
	if not ResourceLoader.exists(HORSE):
		return
	_props = props
	var scene: PackedScene = load(HORSE)
	for i in HORSES.size():
		var h: Array = HORSES[i]
		var horse := _horse(scene, str(h[3]))
		horse.name = "Horse%d" % i
		horse.position = Vector3(float(h[0]), 0.0, float(h[1]))
		horse.rotation.y = float(h[2])
		add_child(horse)
		_register_horse(horse)
		_attach_health(horse, Ep2ArmoryState.HORSE_WOUNDS_MAX)
		var row: Array = [Vector2(float(h[0]), float(h[1])), 1.0]
		var rows: Array = [row]                                        # solid: nobody walks through a horse, rump to nose
		var along: Vector3 = horse.basis.x * HORSE_END
		for end in [-1.0, 1.0]:
			rows.append([Vector2(float(h[0]) + along.x * end, float(h[1]) + along.z * end), HORSE_END_R])
		props.append_array(rows)
		_horse_rows[horse.get_instance_id()] = rows
		_restore_dead(horse)
	_walker = _horse(scene, "horse_walk")
	_walker.name = "HorseRoaming"
	_walker.position = WALK_FROM
	_walker.rotation.y = -PI * 0.5                                         # head toward +Z, up the street
	add_child(_walker)
	_register_horse(_walker)
	_attach_health(_walker, Ep2ArmoryState.HORSE_WOUNDS_MAX)
	_hooves = _horse_voice(_walker, "HorseHooves")
	_hooves.position.y = 0.35
	_hooves.unit_size = 4.0
	_hooves.max_distance = 30.0
	_hooves.volume_db = -15.0
	_hooves.set_meta("base_db", -15.0)
	_restore_dead(_walker)


func _horse_voice(horse: Node3D, label: String) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.name = label
	voice.bus = "SFX"
	voice.position = Vector3(0.0, 1.1, 0.0)
	voice.unit_size = 7.0
	voice.max_distance = 42.0
	voice.volume_db = -10.0
	voice.set_meta("base_db", -10.0)
	horse.add_child(voice)
	return voice


func _register_horse(horse: Node3D) -> void:
	var id: int = horse.get_instance_id()
	_horse_voices[id] = _horse_voice(horse, "HorseVoice")
	_horse_next[id] = _rng.randf_range(12.0, 30.0)


func _attach_health(horse: Node3D, pool: int) -> void:
	var health := Ep2CreatureHealth.attach(horse, pool)
	health.died.connect(_on_horse_died.bind(horse))
	horse.add_to_group(Ep2CreatureHealth.HORSE_GROUP)


## Shot dead before the reload: it is still lying where it fell. Called once its prop row exists, so the row goes with it.
func _restore_dead(horse: Node3D) -> void:
	var health := Ep2CreatureHealth.of(horse)
	if health != null and ("town:" + horse.name) in GameManager.ep2_dead_horses:
		health.take_hit(health.max_hp)


## A town horse took its third wound. It falls where it stands, its prop row leaves the town survey (no invisible barrier), and
## its voice is shut off. The roaming horse simply stops walking.
func _on_horse_died(_at: Vector3, horse: Node3D) -> void:
	if horse == null or not is_instance_valid(horse):
		return
	var id: int = horse.get_instance_id()
	_dead_horses[id] = true
	horse.set_meta("law_dead", true)
	GameManager.note_dead_horse("town:" + horse.name)
	if _horse_rows.has(id):
		if _props != null:
			for row in _horse_rows[id]:
				_props.erase(row)
		_horse_rows.erase(id)
	var pain: Node = PAIN.of(horse)
	if pain != null:
		pain.drop()
	for ap in horse.find_children("*", "AnimationPlayer", true, false):
		(ap as AnimationPlayer).pause()
	# This model's head is +X, so its roll is the X axis (Z would stand it on its nose).
	Ep2CreatureHealth.topple(horse, DEAD_ROLL, 0.0, DEAD_LYING_Y)
	if _horse_voices.has(id):
		var voice: AudioStreamPlayer3D = _horse_voices[id]
		if is_instance_valid(voice):
			voice.stop()
	if horse == _walker:
		_walker = null
		if _hooves != null:
			_hooves.stop()


const PAIN := preload("res://src/episode2/actors/ep2_horse_pain.gd")

## Shot and still on its feet: it breaks loose and runs from `from`, and stands lame where it ends up. `open` is the town's own ground.
func horse_shot(horse: Node3D, pain: Node, from: Vector3, open: Callable) -> void:
	if pain == null or not _horse_alive(horse):
		return
	if horse == _walker:
		_walker = null
		if _hooves != null:
			_hooves.stop()
	play_horse_effect(horse, "horse_whinny", -2.0)
	pain.bolt(from, open)
	if not horse in _runaways:
		_runaways.append(horse)


var _runaways: Array = []

## The ground a running horse takes up goes with it.
func _step_runaways() -> void:
	for horse in _runaways:
		if not _horse_alive(horse):
			continue
		var rows: Array = rows_of(horse)
		var at := Vector2(horse.position.x, horse.position.z)
		var along := Vector2(horse.basis.x.x, horse.basis.x.z) * HORSE_END
		for k in rows.size():
			(rows[k] as Array)[0] = at + along * float([0.0, -1.0, 1.0][k])


## The solid rows of `horse` in the town's survey.
func rows_of(horse: Node3D) -> Array:
	return _horse_rows.get(horse.get_instance_id(), [])


func _horse_alive(horse: Node3D) -> bool:
	return horse != null and is_instance_valid(horse) and not _dead_horses.has(horse.get_instance_id())


func _town_recording(id: String, loop: bool = false) -> AudioStream:
	var path: String = Ep2TownSoundscape.file(id)
	if not ResourceLoader.exists(path):
		return null
	var stream: AudioStream = load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop
	return stream


## A bump/shy/kick effect on a particular horse. Kept here so the same voice and speech dip serve ambience and contact.
func play_horse_effect(horse: Node3D, id: String, db: float = -7.0) -> bool:
	if not town_ambient or horse == null or not _horse_voices.has(horse.get_instance_id()) or _dead_horses.has(horse.get_instance_id()):
		return false
	var stream: AudioStream = _town_recording(id)
	if stream == null:
		return false
	var voice: AudioStreamPlayer3D = _horse_voices[horse.get_instance_id()]
	voice.stream = stream
	voice.set_meta("base_db", db)
	voice.volume_db = db
	voice.play()
	_last_horse_sound = _t
	horse_effect_counts[id] = int(horse_effect_counts.get(id, 0)) + 1
	return true


func _horse_audio_step(delta: float) -> void:
	if not town_ambient:
		if _hooves != null and _hooves.playing:
			_hooves.stop()
		return
	var am: Node = get_node_or_null("/root/AudioManager")
	var talking: bool = am != null and am.has_method("is_speech_ducking") and bool(am.call("is_speech_ducking"))
	for id in _horse_voices:
		if _dead_horses.has(id):
			continue
		var voice: AudioStreamPlayer3D = _horse_voices[id]
		if voice.playing:
			var base: float = float(voice.get_meta("base_db", -10.0))
			voice.volume_db = move_toward(voice.volume_db, base - (8.0 if talking else 0.0), 30.0 * delta)
		_horse_next[id] = float(_horse_next[id]) - delta
		if float(_horse_next[id]) <= 0.0 and _t - _last_horse_sound >= 3.0 and not voice.playing:
			var clip: String = "horse_whinny" if _rng.randf() < 0.28 else "horse_snort"
			var stream: AudioStream = _town_recording(clip)
			if stream != null:
				voice.stream = stream
				voice.set_meta("base_db", -11.0)
				voice.volume_db = -11.0 - (8.0 if talking else 0.0)
				voice.play()
				_last_horse_sound = _t
				_horse_next[id] = _rng.randf_range(12.0, 30.0)
	if is_instance_valid(_walker) and _hooves != null:
		if _hooves.stream == null:
			_hooves.stream = _town_recording("horse_hooves_loop", true)
		if _hooves.stream != null:
			if not _hooves.playing:
				_hooves.play()
			_hooves.volume_db = move_toward(_hooves.volume_db, -15.0 - (8.0 if talking else 0.0), 30.0 * delta)


func _horse(scene: PackedScene, clip: String) -> Node3D:
	var horse: Node3D = scene.instantiate() as Node3D
	var aps: Array = horse.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		var ap: AnimationPlayer = aps[0]
		for cn in ap.get_animation_list():
			ap.get_animation(cn).loop_mode = Animation.LOOP_LINEAR
		if ap.has_animation(clip):
			ap.play(clip)
			ap.seek(_rng.randf() * ap.get_animation(clip).length, true)          # the herd is never in lock-step
	return horse


## Every horse of the street as it stands now, for the quad: [nose end, tail end, radius] on the ground; a dead one as it lies.
func horse_bodies() -> Array:
	var out: Array = []
	for node in get_children():
		if node is Node3D and str(node.name).begins_with("Horse"):
			out.append(_body_at(node, node.position))
	return out


func _body_at(horse: Node3D, at: Vector3) -> Array:
	var along := Vector2(cos(horse.rotation.y), -sin(horse.rotation.y)) * SPINE
	var c := Vector2(at.x, at.z)
	var r: float = GIRTH
	if _dead_horses.has(horse.get_instance_id()):
		c += Vector2(sin(horse.rotation.y), cos(horse.rotation.y)) * DEAD_ACROSS.x
		r = DEAD_ACROSS.y
	return [c + along, c - along, r]


func _quad_in_its_way(to: Vector3) -> bool:
	var quad: Array = quad_fn.call() if quad_fn.is_valid() else []
	if quad.is_empty():
		return false
	var g: float = QUAD_ROAD.gap(quad[0], quad[1], _body_at(_walker, to))
	return g < QUAD_KEEP and g < QUAD_ROAD.gap(quad[0], quad[1], _body_at(_walker, _walker.position))


func _walker_clip(clip: String) -> void:
	for ap in _walker.find_children("*", "AnimationPlayer", true, false):
		if (ap as AnimationPlayer).has_animation(clip): (ap as AnimationPlayer).play(clip, 0.3)
	if _hooves != null: _hooves.stream_paused = clip != "horse_walk"


func _process(delta: float) -> void:
	_t += delta
	if _train != null:
		if _train.visible:
			_train_x -= TRAIN_SPEED * delta
			_train.position.x = _train_x
			_train.roll(TRAIN_SPEED * delta)
			_train.position.y = RAIL_TOP + 0.08 + sin(_t * 9.0) * 0.012            # a faint judder on the rails
			if _train_x + _train.length_behind < TRAIN_GONE_X:
				_train.visible = false
				_smoke.emitting = false
				_wait = TRAIN_GAP
				_whistles_due = []
				_bells_due = []
				_train.change_day(Ep2GoldTrain.DAYS[_next_train])
				_fit_train()
		else:
			_wait -= delta
			if _wait <= 0.0:
				_train_x = TRAIN_FROM_X
				_train.position.x = _train_x
				_train.dress()
				if is_inside_tree() and get_viewport() == get_tree().root:
					_next_train = (Ep2GoldTrain.DAYS.find(_train.day) + 1) % Ep2GoldTrain.DAYS.size()
				_train.visible = true
				_smoke.emitting = true
				_whistles_due = WHISTLE_AT_X.duplicate()
				_bells_due = BELL_AT_X.duplicate()
		_train_audio_step()
	if is_instance_valid(_walker):
		var step: float = 0.95 * delta                                              # matches the walk cycle's stride
		if _quad_in_its_way(_walker.position + Vector3(0.0, 0.0, _walker_dir * step)):
			if _walker_held == 0.0: _walker_clip("horse_stand")
			_walker_held += delta
			if _walker_held >= QUAD_WAIT:
				_walker_dir = -_walker_dir
				_walker.rotation.y = -PI * 0.5 * _walker_dir
				_walker_held = 0.0001
		else:
			if _walker_held > 0.0: _walker_clip("horse_walk")
			_walker_held = 0.0
			_walker.position.z += _walker_dir * step
		if _walker.position.z > WALK_TO.z:
			_walker_dir = -1.0
			_walker.rotation.y = PI * 0.5
		elif _walker.position.z < WALK_FROM.z:
			_walker_dir = 1.0
			_walker.rotation.y = -PI * 0.5
	_step_runaways()
	_horse_audio_step(delta)
