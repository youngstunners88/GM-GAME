class_name Ep2UfoAbduction
extends Node3D
## THE COW AND THE UFO (founder 2026-12-11): "I basically need for there to be a cow that gets taken up by a UFO when Lil Blunt is on
## his way to Dude."
##
## A one-time ambient gag, never combat: nobody shoots the saucer and it is not an enemy. On his first walk from the Minister's office down
## to Dude's stables (GoldTownChamber Beat.STABLES / GEARED) a Hereford grazes in the open desert west of the ranch road, ahead and to
## the left of the way he is walking. The moment she is in his camera at a sensible distance:
##   ARRIVE  a classic saucer drops out of the sky and stops over her, its hum rising,
##   BEAM    the tractor beam opens (a translucent cone, green light on the sand and on her), she moos in alarm,
##   LIFT    she rises slowly inside the beam, legs kicking, head tossing, turning, and is drawn up into the belly,
##   CLOSE   the beam shuts behind her,
##   ZIP     the saucer tilts and zips off up and away; the sky is empty again.
## About 9 s in all. The player never stops: no input lock, no camera grab, no caption, no dialogue. The flag
## GameManager.ep2_ufo_cow_done is written the moment it starts, so it plays once per save and the cow is never back on a revisit.
##
## Common sense (ep2-world-common-sense): she stands on the ground and grazes until the saucer comes; the beam really carries her (her
## position is driven by it every frame - no pop-in, no pop-out: she shrinks into the emitter in the last half second); afterwards there
## is no cow, no saucer and no beam left anywhere; her spot is outside the walkable yard, so he can never walk through her.
##
## Props from tools/ep2_blender/build_ufo_cow.py, sounds from tools/ep2_audio/synth_ufo.py. The room drives `step()` from its _tick.

const COW_MODEL := "res://src/episode2/assets/ufo/ranch_cow.glb"
const SAUCER_MODEL := "res://src/episode2/assets/ufo/flying_saucer.glb"
const SND := "res://src/episode2/assets/ufo/"

## Where she grazes, in the town room's frame: in the open desert WEST of the road from the town to Dude's stables, 6 m past the room's
## x -40 walk limit (he can never reach her) and north of the ranch pines (x -30..-38, z 1201..1245), so nothing stands between them.
## Walking south from the Certificates office she is ~30 degrees left of his line, against the dunes and away from the low sun.
const COW_AT := Vector3(-46.0, 0.0, 1272.0)
const COW_YAW := 0.3                        # head toward the road, side-on to his walk: the silhouette reads as a cow
const SAUCER_SCALE := 1.4                   # flying_saucer.glb is 9 m across; 12.6 m reads as a saucer, not a hat, at 70 m
const HOVER_Y := 18.0                       # saucer centre over her
const BELLY_Y := HOVER_Y - 0.62 * SAUCER_SCALE   # the emitter: where the beam starts and she disappears
## When it fires: she is in the camera's frustum, within this distance band, and he is on his way (the room checks the story beat).
const SEE_MIN := 22.0
const SEE_MAX := 72.0
const NEAR_FORCE := 18.0                    # walking right up to her fires it too (she can never be reached)

## The timeline (s from the trigger).
const T_ARRIVE := 2.0
const T_BEAM := 0.6
const T_LIFT := 5.0
const T_CLOSE := 0.5
const T_ZIP := 1.2
const TOTAL := T_ARRIVE + T_BEAM + T_LIFT + T_CLOSE + T_ZIP
const SHRINK_S := 0.55                      # the last part of the lift: drawn into the emitter
const COW_TALL := 1.62                      # hooves to horn tips (ranch_cow.glb)
const COW_SOLID_R := 1.2                    # her footprint for the room's walk collision while she stands there
const ARRIVE_FROM := Vector3(-60.0, 70.0, -90.0)   # offset of the saucer's entry point from its hover point
const LEAVE_TO := Vector3(-300.0, 150.0, -240.0)

signal started
signal finished

var state: String = "idle"                  # idle -> grazing -> arrive -> beam -> lift -> close -> zip -> done
var t: float = 0.0                          # seconds since the trigger
var cow: Node3D = null
var saucer: Node3D = null
var beam: MeshInstance3D = null
var ground_glow: MeshInstance3D = null
var beam_light: OmniLight3D = null
var cow_lift: float = 0.0                   # her height above the ground, read by the gate
var _graze_t: float = 0.0
var _moo_cd: float = 4.0
var _legs: Array = []
var _head: Node3D = null
var _tail: Node3D = null
var _beam_mat: StandardMaterial3D = null
var _glow_mat: StandardMaterial3D = null
var _hum: AudioStreamPlayer3D = null
var _beam_snd: AudioStreamPlayer3D = null
var _zip: AudioStreamPlayer3D = null
var _moo: AudioStreamPlayer3D = null
var _moo_up_stream: AudioStream = null
var _lamps: Array = []
## Tests drive `step()` themselves; in the game the show runs on _process once begun, so it always finishes - even if the room hands
## the player on (mounting at Dude's) mid-show and stops ticking it.
var manual: bool = false


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	if playing():
		step(delta)
	else:
		set_process(false)


## Builds her (and the hidden saucer) unless the gag has already played in this save - then nothing at all is built.
func build() -> void:
	name = "UfoAbduction"
	if GameManager.ep2_ufo_cow_done:
		state = "done"
		return
	position = COW_AT
	cow = _instance(COW_MODEL, "RanchCow")
	if cow == null:
		state = "done"                      # no model, no gag: never a floating stand-in
		return
	cow.rotation.y = COW_YAW
	_legs = []
	for leg_name in ["Leg_FL", "Leg_FR", "Leg_BL", "Leg_BR"]:
		var leg: Node3D = cow.find_child(leg_name, true, false) as Node3D
		if leg != null:
			_legs.append(leg)
	_head = cow.find_child("Head", true, false) as Node3D
	_tail = cow.find_child("Tail", true, false) as Node3D
	saucer = _instance(SAUCER_MODEL, "FlyingSaucer")
	if saucer != null:
		saucer.visible = false
		saucer.scale = Vector3.ONE * SAUCER_SCALE
		var rim: Node = saucer.find_child("RimLights", true, false)
		if rim != null:
			_lamps = rim.get_children()
	_build_beam()
	_hum = _voice("UfoHum", _loop(SND + "ufo_hum.ogg"), 14.0, 4.0)
	_beam_snd = _voice("UfoBeam", _loop(SND + "ufo_beam.ogg"), 10.0, 2.0)
	_zip = _voice("UfoZip", load(SND + "ufo_zip.ogg") as AudioStream, 16.0, 4.0)
	_moo = _voice("CowMoo", load(SND + "cow_moo.ogg") as AudioStream, 9.0, 3.0)
	_moo_up_stream = load(SND + "cow_moo_up.ogg") as AudioStream
	state = "grazing"


## True while the abduction is playing (not while she only grazes).
func playing() -> bool:
	return state in ["arrive", "beam", "lift", "close", "zip"]


## Should it start now? `eye` and the camera in the room's frame; `on_the_way` is the room's story test.
func wants_to_start(cam: Camera3D, eye: Vector3, on_the_way: bool) -> bool:
	if state != "grazing" or not on_the_way or cow == null:
		return false
	var target: Vector3 = COW_AT + Vector3(0.0, 0.8, 0.0)
	var d: float = Vector2(eye.x - target.x, eye.z - target.z).length()
	if d < NEAR_FORCE:
		return true
	if d < SEE_MIN or d > SEE_MAX or cam == null:
		return false
	# the frustum test reads the camera's real transform; COW_AT is in the room's frame, so map it through this node's parent
	var world_target: Vector3 = (get_parent() as Node3D).global_transform * target if get_parent() is Node3D else target
	return cam.is_inside_tree() and cam.is_position_in_frustum(world_target)


## Starts the abduction (once per save).
func begin() -> void:
	if state != "grazing":
		return
	GameManager.ep2_ufo_cow_done = true
	state = "arrive"
	t = 0.0
	if saucer != null:
		saucer.visible = true
		saucer.position = Vector3(0.0, HOVER_Y, 0.0) + ARRIVE_FROM
	if _hum != null:
		_hum.volume_db = -30.0
		_hum.play()
	set_process(not manual)
	started.emit()


## Driven every frame by the room. `listener_pos` (room frame) only times her idle moos.
func step(delta: float, listener_pos: Vector3 = Vector3.INF) -> void:
	match state:
		"grazing":
			_tick_graze(delta, listener_pos)
		"arrive", "beam", "lift", "close", "zip":
			t += delta
			_tick_show(delta)


func _tick_graze(delta: float, listener_pos: Vector3) -> void:
	_graze_t += delta
	if _head != null:
		_head.rotation.z = -0.55 + 0.12 * sin(_graze_t * 1.3) + 0.05 * sin(_graze_t * 4.1)   # head down, cropping
	if _tail != null:
		_tail.rotation.x = 0.35 * sin(_graze_t * 2.2)
	_moo_cd -= delta
	if _moo_cd <= 0.0:
		_moo_cd = 9.0 + fmod(_graze_t * 7.31, 5.0)
		if _moo != null and listener_pos != Vector3.INF and listener_pos.distance_to(COW_AT) < 90.0:
			_moo.play()


func _tick_show(delta: float) -> void:
	var hover := Vector3(0.0, HOVER_Y, 0.0)
	var t_beam: float = T_ARRIVE
	var t_lift: float = t_beam + T_BEAM
	var t_close: float = t_lift + T_LIFT
	var t_zip: float = t_close + T_CLOSE
	var wob: float = sin(t * 2.6) * 0.18
	# --- the saucer
	if saucer != null:
		saucer.rotation.y += delta * (1.4 if t < t_zip else 4.0)
		if t < t_beam:
			var u: float = _ease_out(t / T_ARRIVE)
			saucer.position = hover + ARRIVE_FROM * (1.0 - u) + Vector3(0.0, wob * u, 0.0)
			saucer.rotation.x = 0.35 * (1.0 - u)
		elif t < t_zip:
			saucer.position = hover + Vector3(0.0, wob, 0.0)
			saucer.rotation.x = 0.0
		else:
			var z: float = clampf((t - t_zip) / T_ZIP, 0.0, 1.0)
			saucer.position = hover + LEAVE_TO * (z * z * z)
			saucer.rotation.x = -0.4 * minf(1.0, z * 4.0)
			saucer.scale = Vector3.ONE * SAUCER_SCALE * (1.0 - 0.6 * z)
	for i in _lamps.size():
		var lamp: Node3D = _lamps[i] as Node3D
		if lamp != null:
			lamp.visible = fmod(t * 6.0 + float(i) * 0.5, 2.0) < 1.4      # the rim chases
	# --- the beam (0 = shut, 1 = full)
	var open: float = 0.0
	if t >= t_beam and t < t_lift:
		open = (t - t_beam) / T_BEAM
	elif t >= t_lift and t < t_close:
		open = 1.0
	elif t >= t_close and t < t_zip:
		open = 1.0 - (t - t_close) / T_CLOSE
	_set_beam(clampf(open, 0.0, 1.0))
	# --- her
	if cow != null and cow.visible:
		if t < t_lift:
			cow_lift = 0.0
			if t >= t_beam:
				_struggle(t, 0.35)                                       # the light hits her: she startles on the spot
		elif t < t_close:
			var u: float = (t - t_lift) / T_LIFT
			var rise: float = (BELLY_Y - COW_TALL) * _ease_in_out(u)      # her back just under the belly at the top
			var k: float = clampf(1.0 - (t_close - t) / SHRINK_S, 0.0, 1.0)   # the last half second: drawn in
			var s: float = 1.0 - 0.88 * k
			cow_lift = lerpf(rise, BELLY_Y - COW_TALL * s, k)
			cow.position.y = cow_lift
			cow.scale = Vector3.ONE * s
			cow.rotation.y = COW_YAW + u * u * 2.4
			cow.rotation.z = 0.25 * sin(t * 1.7) * (1.0 - u)
			_struggle(t, 1.0 - 0.6 * k)
		else:
			cow.visible = false                                         # inside the saucer: shrunk into the emitter first
			cow_lift = BELLY_Y
	# --- sound
	if _hum != null:
		_hum.volume_db = lerpf(-30.0, 0.0, clampf(t / 1.2, 0.0, 1.0)) if t < t_zip else lerpf(0.0, -40.0, clampf((t - t_zip) / 0.5, 0.0, 1.0))
		if _hum.playing:
			_hum.global_position = saucer.global_position if saucer != null else global_position
	if _beam_snd != null:
		if open > 0.0 and not _beam_snd.playing:
			_beam_snd.play()
			if _moo != null and _moo_up_stream != null:
				_moo.stream = _moo_up_stream
				_moo.position = Vector3(0.0, 1.0, 0.0)
				_moo.play()
		_beam_snd.volume_db = linear_to_db(maxf(open, 0.001))
		if open <= 0.0 and _beam_snd.playing and t >= t_close:
			_beam_snd.stop()
	if _moo != null and _moo.playing:
		_moo.position.y = cow_lift + 1.0
	if t >= t_zip and _zip != null and not _zip.playing and not has_meta("zipped"):
		set_meta("zipped", true)
		_zip.position = Vector3(0.0, HOVER_Y, 0.0)
		_zip.play()
	if t >= TOTAL:
		_finish()


func _struggle(time: float, amount: float) -> void:
	for i in _legs.size():
		var leg: Node3D = _legs[i] as Node3D
		leg.rotation.z = amount * 0.7 * sin(time * 11.0 + float(i) * 1.7)
	if _head != null:
		_head.rotation.z = amount * (0.35 + 0.3 * sin(time * 5.0))       # head up, tossing
	if _tail != null:
		_tail.rotation.x = amount * 0.8 * sin(time * 9.0)


func _finish() -> void:
	state = "done"
	_set_beam(0.0)
	if _hum != null: _hum.stop()
	if _beam_snd != null: _beam_snd.stop()
	for n in [cow, saucer]:
		if n != null:
			(n as Node3D).queue_free()
	cow = null
	saucer = null
	finished.emit()


# --- building -------------------------------------------------------------------------------------------------------------------------
func _build_beam() -> void:
	beam = MeshInstance3D.new()
	beam.name = "TractorBeam"
	var cone := CylinderMesh.new()
	cone.top_radius = 1.15 * SAUCER_SCALE
	cone.bottom_radius = 3.0
	cone.height = BELLY_Y
	cone.radial_segments = 32
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	beam.mesh = cone
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA     # a mix, not additive: additive vanished against the bright desert sky
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.no_depth_test = false
	_beam_mat.albedo_color = Color(0.42, 1.0, 0.6, 0.0)
	beam.material_override = _beam_mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = Vector3(0.0, BELLY_Y * 0.5, 0.0)
	beam.visible = false
	add_child(beam)
	ground_glow = MeshInstance3D.new()
	ground_glow.name = "BeamPool"
	var disc := CylinderMesh.new()
	disc.top_radius = 3.1
	disc.bottom_radius = 3.1
	disc.height = 0.02
	disc.radial_segments = 32
	ground_glow.mesh = disc
	_glow_mat = _beam_mat.duplicate() as StandardMaterial3D
	ground_glow.material_override = _glow_mat
	ground_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground_glow.position = Vector3(0.0, 0.03, 0.0)
	ground_glow.visible = false
	add_child(ground_glow)
	beam_light = OmniLight3D.new()
	beam_light.name = "BeamLight"
	beam_light.light_color = Color(0.5, 1.0, 0.75)
	beam_light.omni_range = 9.0
	beam_light.light_energy = 0.0
	beam_light.shadow_enabled = false
	beam_light.position = Vector3(0.0, 3.0, 0.0)
	beam_light.visible = false
	add_child(beam_light)


func _set_beam(open: float) -> void:
	if beam == null:
		return
	var on: bool = open > 0.001
	beam.visible = on
	ground_glow.visible = on
	beam_light.visible = on
	if not on:
		return
	# the cone opens from the saucer downward: scale its radius, keep its top at the belly
	beam.scale = Vector3(open, 1.0, open)
	var shimmer: float = 0.85 + 0.15 * sin(t * 13.0)
	_beam_mat.albedo_color.a = 0.42 * open * shimmer
	_glow_mat.albedo_color.a = 0.5 * open * shimmer
	ground_glow.scale = Vector3(open, 1.0, open)
	beam_light.light_energy = 2.2 * open


func _instance(path: String, label: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return null
	var n: Node3D = scene.instantiate() as Node3D
	n.name = label
	add_child(n)
	return n


func _loop(path: String) -> AudioStream:
	var s: AudioStream = load(path) as AudioStream if ResourceLoader.exists(path) else null
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	return s


func _voice(label: String, stream: AudioStream, unit: float, max_db: float) -> AudioStreamPlayer3D:
	if stream == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.name = label
	p.stream = stream
	p.unit_size = unit
	p.max_db = max_db
	p.bus = "SFX"
	add_child(p)
	return p


static func _ease_out(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - (1.0 - u) * (1.0 - u) * (1.0 - u)


static func _ease_in_out(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)
