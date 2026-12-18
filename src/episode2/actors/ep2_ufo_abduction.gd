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
## Founder 2026-12-15 (K4): "I want the cow to moo as it gets taken and it needs to be the black and white dairy cow. Lets have one more
## cow that looks up at the incident and keeps starring at the sky looking for his friend and moos for him to return." So: she is a
## black-and-white dairy cow (ranch_cow.glb), she moos in fright over and over from the moment the beam hits her until she is inside
## (recorded cow_moo_taken / cow_moo_taken2), and a second cow grazes a few metres from her (FRIEND_AT). The friend startles and turns
## to the light when the saucer comes, then for the rest of the game keeps her head raised to the sky where her friend went, turning
## slowly to search it, and calls a long mournful moo every so often (cow_moo_friend). She is still there on a revisit (the save flag
## only removes the taken cow and the saucer).
##
## The cow is the rigged Meshy Holstein (tools/ep2_blender/rig_meshy_cow.py). The saucer (2026-12-18) is the founder's "URANUS" design built in Meshy
## (artifacts/founder-art/references/ufo_uranus_design.png; provenance in src/episode2/assets/founder_meshy_sources.json),
## normalized by tools/ep2_blender/normalize_meshy_ufo.py to the same contract: 9 m across, +Y up, beam axis at x=z=0, belly
## at y=-0.62. Sounds from tools/ep2_audio/synth_ufo.py and scripts/generate-town-audio.mjs
## (the recorded moos). The room drives `step()` from its _tick.

## L3 (2026-12-18): the rigged Meshy Holstein lives in the streamed extras pack (the main pack had no room); the old box cow stays in
## the main pack as the stand-in until the pack has mounted (Ep2Extras rule: never a missing cow).
const COW_RIGGED := "res://src/episode2/extras/ufo/ranch_cow.glb"
const COW_MODEL := "res://src/episode2/assets/ufo/ranch_cow.glb"
## The founder's URANUS saucer (Meshy, 2026-12-18) is streamed in ep2_extras.pck (the main pack has no room for it); the old
## procedural saucer stays in the main pack as the stand-in until the pack has mounted (same rule as the cow: never a missing saucer).
const SAUCER_MODEL := "res://src/episode2/extras/ufo/flying_saucer.glb"
const SAUCER_STANDIN := "res://src/episode2/assets/ufo/flying_saucer.glb"
const SND := "res://src/episode2/assets/ufo/"

## Where she grazes, in the town room's frame: on her pasture WEST of the road between Dude's ranch and the town, north of the paddock
## (x -24..-4, z 1204..1240) and the ranch pines. R2 (founder 2026-12-17) moved her in from (-46, 1272): out there, 50 m off the road
## and behind the pines, the ride in with Inferno showed her as a white speck. Here she is ~19 m from the road, in full view on the
## ride in; walking south from the Certificates office she is ~45 degrees left of his line. She, her friend and the hay are solid
## (pasture_solids()), so nobody walks through them.
const COW_AT := Vector3(-15.0, 0.0, 1302.0)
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
const COW_TALL := 1.60                      # hooves to horn tips (ranch_cow.glb, the Meshy Holstein: rig_meshy_cow.py TALL)
const COW_SOLID_R := 1.2                    # her footprint for the room's walk collision while she stands there
## The friend who stays: 7 m south-west of her, farther from the road, side-on to it.
const FRIEND_AT := Vector3(-20.0, 0.0, 1297.0)
const FRIEND_YAW := -0.6
const TAKEN_MOO_GAP := 1.15                 # s between her frightened moos while the beam has her
const FRIEND_CALL_GAP := Vector2(6.5, 10.5) # s between the friend's calls to the sky (varied)
const ARRIVE_FROM := Vector3(-60.0, 70.0, -90.0)   # offset of the saucer's entry point from its hover point
const LEAVE_TO := Vector3(-300.0, 150.0, -240.0)
## R2 (founder 2026-12-17: "We need to see the original cows on the way past Dude's ranch with Inferno so that its clear that they were
## always grazing there initially before the UFO. There should also be a patch of grass and some hay."). Their pasture: a patch of
## green grass under both cows and a few hay bales at its edge, built with the cows in EVERY room that draws this spot (the quad ride in
## with Inferno and the town), and left there for good - a normal pasture, not a prop for the abduction.
const PASTURE_AT := Vector3(-18.0, 0.0, 1299.5)   # between her and her friend (room frame)
const PASTURE_R := 9.0                            # the grass reaches past both cows by ~3 m
const GRASS_TUFTS := 520
const HAY_BALES: Array = [                          # [room-frame position, yaw]: at the road side of the patch, seen from the ride in
	[Vector3(-10.4, 0.0, 1294.6), 0.35], [Vector3(-11.2, 0.0, 1296.7), 0.2], [Vector3(-10.7, 0.66, 1295.6), 0.28]]
const HAY_PILE_AT := Vector3(-12.6, 0.0, 1299.0)    # loose hay the cows have pulled from the bales
## A grazing-only copy (the woods/quad room's town): the same cows and pasture in the same places, grazing; it never starts the
## abduction, never writes the save flag, and drops the taken cow (the friend looks to the sky) once the town's copy has played it.
var preview: bool = false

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
var _rig: Ep2CowRig = null                  # L3: her skeleton (neck, ears, tail, legs) - see Ep2CowRig
var _dt: float = 0.0
var _beam_mat: StandardMaterial3D = null
var _glow_mat: StandardMaterial3D = null
var _hum: AudioStreamPlayer3D = null
var _beam_snd: AudioStreamPlayer3D = null
var _zip: AudioStreamPlayer3D = null
var _moo: AudioStreamPlayer3D = null
var _moo_up_stream: AudioStream = null
var _lamps: Array = []
var friend: Node3D = null                   # the cow who stays and watches the sky (K4)
var friend_state: String = "grazing"        # grazing -> startled -> watching
var friend_rig: Ep2CowRig = null            # L3: the friend's skeleton; the gate reads friend_rig.head_pitch
var _friend_call_t: float = 99.0            # s since her last call (she stretches her neck up as she moos)
var _friend_t: float = 0.0
var _friend_call_cd: float = 3.0
var _friend_moo: AudioStreamPlayer3D = null
var _taken_moos: Array = []                 # her frightened moos (alternated)
var _taken_moo_cd: float = 0.0
var taken_moo_count: int = 0                # read by the gate: how many times she mooed while being taken
var friend_call_count: int = 0
## Tests drive `step()` themselves; in the game the show runs on _process once begun, so it always finishes - even if the room hands
## the player on (mounting at Dude's) mid-show and stops ticking it.
var manual: bool = false


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	if preview:
		_tick_preview(delta)
		return
	if playing() and not manual:
		step(delta)
	if friend != null and not manual:
		step_friend(delta)
	if not playing() and friend == null:
		set_process(false)


## Builds her (and the hidden saucer) unless the gag has already played in this save - then nothing at all is built.
func build() -> void:
	name = "UfoAbductionPreview" if preview else "UfoAbduction"
	position = COW_AT
	build_pasture()
	_build_friend(GameManager.ep2_ufo_cow_done)
	if GameManager.ep2_ufo_cow_done:
		state = "done"
		set_process(friend != null)
		return
	cow = _instance(cow_model(), "RanchCow")
	if cow == null:
		state = "done"                      # no model, no gag: never a floating stand-in
		return
	cow.rotation.y = COW_YAW
	_rig = Ep2CowRig.attach(cow, 0.0)
	if preview:
		_moo = _voice("CowMoo", load(SND + "cow_moo.ogg") as AudioStream, 9.0, 3.0)
		state = "grazing"
		set_process(true)
		return
	saucer = _instance(SAUCER_MODEL if Ep2Extras.has(SAUCER_MODEL) else SAUCER_STANDIN, "FlyingSaucer")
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
	for f in ["cow_moo_taken.ogg", "cow_moo_taken2.ogg"]:
		if ResourceLoader.exists(SND + f):
			_taken_moos.append(load(SND + f) as AudioStream)
	if _moo_up_stream != null and _taken_moos.is_empty():
		_taken_moos.append(_moo_up_stream)
	state = "grazing"
	set_process(friend != null)


## True while the abduction is playing (not while she only grazes).
func playing() -> bool:
	return state in ["arrive", "beam", "lift", "close", "zip"]


## Should it start now? `eye` and the camera in the room's frame; `on_the_way` is the room's story test.
func wants_to_start(cam: Camera3D, eye: Vector3, on_the_way: bool) -> bool:
	if state != "grazing" or not on_the_way or cow == null or preview:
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
	if state != "grazing" or preview:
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
	if friend_state == "grazing":
		friend_state = "startled"
		_friend_t = 0.0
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
	if _rig != null:
		_rig.graze(_graze_t)                # L3: head down cropping, bites, ear flicks, tail swishes, a hoof shifted now and then
		_rig.commit(delta)
	else:
		_legacy_pose(cow, -0.55 + 0.12 * sin(_graze_t * 1.3), 0.35 * sin(_graze_t * 2.2))
	_moo_cd -= delta
	if _moo_cd <= 0.0:
		_moo_cd = 9.0 + fmod(_graze_t * 7.31, 5.0)
		if _moo != null and listener_pos != Vector3.INF and listener_pos.distance_to(COW_AT) < 90.0:
			_moo.play()


func _tick_show(delta: float) -> void:
	_dt = delta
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
			elif _rig != null:
				_rig.alert(t, clampf(t / 0.8, 0.0, 1.0))                 # the hum and the shadow: her head comes up from the grass
				_rig.commit(delta)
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
	# K4: she moos in fright from the moment the light hits her until she is inside - again and again, never once
	if t >= t_beam and t < t_close and _moo != null and not _taken_moos.is_empty():
		_taken_moo_cd -= delta
		if _taken_moo_cd <= 0.0:
			var moo: AudioStream = _taken_moos[taken_moo_count % _taken_moos.size()]
			_moo.stream = moo
			_moo.pitch_scale = 1.0 + 0.04 * float(taken_moo_count % 3)
			_moo.play()
			taken_moo_count += 1
			# the next one as this one ends (a breath between), never on top of it
			_taken_moo_cd = maxf(TAKEN_MOO_GAP, moo.get_length() / _moo.pitch_scale + 0.12) if moo != null else TAKEN_MOO_GAP
	if _beam_snd != null:
		if open > 0.0 and not _beam_snd.playing:
			_beam_snd.play()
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
	if _rig != null:
		_rig.struggle(time, amount)         # legs kicking at nothing, head tossing, tail thrashing
		_rig.commit(_dt)
	else:
		_legacy_pose(cow, amount * (0.35 + 0.3 * sin(time * 5.0)), amount * 0.8 * sin(time * 9.0))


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


# --- the grazing-only copy (R2) ------------------------------------------------------------------------------------------------------
func _tick_preview(delta: float) -> void:
	if GameManager.ep2_ufo_cow_done and cow != null:
		# the town's copy has played it: she is gone from here too, and her friend watches the sky (never a cow that comes back)
		cow.queue_free()
		cow = null
		_rig = null
		state = "done"
		if friend != null:
			friend_state = "watching"
			_friend_t = 0.0
		finished.emit()                     # the room drops her solid
	if state == "grazing":
		_tick_graze(delta, Vector3.INF)
	if friend != null:
		step_friend(delta)


## R2: the footprints that stay solid for good (the friend, the bales, the heap), [Vector2 room xz, radius] like the room's props.
## The taken cow's own solid is the room's (it goes when she is taken).
static func pasture_solids() -> Array:
	var out: Array = [[Vector2(FRIEND_AT.x, FRIEND_AT.z), COW_SOLID_R], [Vector2(HAY_PILE_AT.x, HAY_PILE_AT.z), 1.1]]
	for b in HAY_BALES:
		var at: Vector3 = b[0]
		if at.y < 0.1:
			out.append([Vector2(at.x, at.z), 0.75])
	return out


## The pasture they graze (R2): a patch of grass and some hay, in this node's frame (the node sits at COW_AT). Always built, whether
## or not the abduction has played - a pasture does not go away with one cow.
func build_pasture() -> Node3D:
	var root := Node3D.new()
	root.name = "Pasture"
	add_child(root)
	var centre: Vector3 = PASTURE_AT - COW_AT
	# the ground: three overlapping low discs of grass-green turf, so the patch has a ragged, natural edge, just above the sand
	var turf := StandardMaterial3D.new()
	turf.albedo_color = Color(0.29, 0.33, 0.14)         # sun-dried pasture green, darker than the sand round it
	turf.roughness = 1.0
	var discs: Array = [[Vector3(0.0, 0.0, 0.0), PASTURE_R], [Vector3(3.6, 0.0, -2.4), PASTURE_R * 0.62], [Vector3(-3.2, 0.0, 2.8), PASTURE_R * 0.66]]
	for i in discs.size():
		var d := MeshInstance3D.new()
		d.name = "Turf%d" % i
		var m := CylinderMesh.new()
		m.top_radius = float(discs[i][1])
		m.bottom_radius = float(discs[i][1]) + 0.3
		m.height = 0.04
		m.radial_segments = 28
		m.rings = 1
		d.mesh = m
		d.material_override = turf
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.position = centre + (discs[i][0] as Vector3) + Vector3(0.0, 0.02 + 0.004 * float(i), 0.0)
		root.add_child(d)
	# the grass itself: tufts of blades (a crossed pair of thin tapering prisms), scattered over the patch, varied height and tint
	var blade := PrismMesh.new()
	blade.size = Vector3(0.24, 0.56, 0.02)          # knee-high to a cow: it reads as grass from the road, not a green line
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(1, 1, 1)
	grass.vertex_color_use_as_albedo = true
	grass.roughness = 1.0
	grass.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade.material = grass
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade
	mm.instance_count = GRASS_TUFTS * 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 1272
	for i in GRASS_TUFTS:
		var a: float = rng.randf() * TAU
		var r: float = PASTURE_R * sqrt(rng.randf()) * 0.95
		var at: Vector3 = centre + Vector3(cos(a) * r, 0.0, sin(a) * r)
		var h: float = rng.randf_range(0.7, 1.5)
		var yaw: float = rng.randf() * PI
		var tint := Color(0.27, 0.38, 0.12).lerp(Color(0.46, 0.47, 0.20), rng.randf())
		for k in 2:
			var b := Basis(Vector3.UP, yaw + float(k) * PI * 0.5).scaled(Vector3(1.0, h, 1.0))
			mm.set_instance_transform(i * 2 + k, Transform3D(b, at + Vector3(0.0, 0.28 * h, 0.0)))
			mm.set_instance_color(i * 2 + k, tint)
	var tufts := MultiMeshInstance3D.new()
	tufts.name = "Grass"
	tufts.multimesh = mm
	tufts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tufts)
	# the hay: the stable yard's bales (same straw, same twine), two on the ground and one on top, and a loose heap the cows pull at
	var hay := StandardMaterial3D.new()
	hay.albedo_color = Color(0.50, 0.40, 0.19)            # weathered straw under the desert sun (the yard's bales sit in shade)
	hay.roughness = 1.0
	var twine := StandardMaterial3D.new()
	twine.albedo_color = Color(0.36, 0.27, 0.13)
	twine.roughness = 0.9
	for i in HAY_BALES.size():
		var bale := Node3D.new()
		bale.name = "HayBale%d" % i
		bale.position = (HAY_BALES[i][0] as Vector3) - COW_AT
		bale.rotation.y = float(HAY_BALES[i][1])
		root.add_child(bale)
		_box(bale, "Straw", Vector3(0.0, 0.33, 0.0), Vector3(1.1, 0.66, 0.62), hay)
		for sx in [-0.3, 0.3]:
			_box(bale, "Twine", Vector3(sx, 0.33, 0.0), Vector3(0.02, 0.67, 0.63), twine)
	var heap := MeshInstance3D.new()
	heap.name = "HayHeap"
	var dome := SphereMesh.new()
	dome.radius = 0.9
	dome.height = 0.7
	dome.is_hemisphere = true
	heap.mesh = dome
	heap.material_override = hay
	heap.scale = Vector3(1.3, 1.0, 1.0)
	heap.position = HAY_PILE_AT - COW_AT
	root.add_child(heap)
	return root


func _box(parent: Node3D, label: String, at: Vector3, size: Vector3, mat: Material) -> void:
	var b := MeshInstance3D.new()
	b.name = label
	var m := BoxMesh.new()
	m.size = size
	b.mesh = m
	b.material_override = mat
	b.position = at
	parent.add_child(b)


# --- the friend who stays (K4) --------------------------------------------------------------------------------------------------------
func _build_friend(after: bool) -> void:
	friend = _instance(cow_model(), "FriendCow")
	if friend == null:
		return
	# the node sits at COW_AT; the friend stands FRIEND_AT in the room's frame
	friend.position = FRIEND_AT - COW_AT
	friend.rotation.y = FRIEND_YAW
	friend_rig = Ep2CowRig.attach(friend, 1.7)          # her own clock: never in step with the other cow
	var call: AudioStream = load(SND + "cow_moo_friend.ogg") as AudioStream if ResourceLoader.exists(SND + "cow_moo_friend.ogg") else null
	if call == null:
		call = load(SND + "cow_moo.ogg") as AudioStream if ResourceLoader.exists(SND + "cow_moo.ogg") else null
	_friend_moo = _voice("FriendMoo", call, 10.0, 3.0)
	if _friend_moo != null:
		_friend_moo.position = friend.position + Vector3(0.0, 1.3, 0.0)
	friend_state = "watching" if after else "grazing"


## The friend's life: grazing beside her; startled (head up, turning to the light) when the saucer comes; and after, for good, head
## raised to the sky where her friend went, slowly searching it, calling now and then. `listener_pos` (room frame) gates the calls.
func step_friend(delta: float, listener_pos: Vector3 = Vector3.INF) -> void:
	if friend == null:
		return
	_friend_t += delta
	var ft: float = _friend_t
	_friend_call_t += delta
	match friend_state:
		"grazing":
			if friend_rig != null:
				friend_rig.graze(ft)
		"startled":
			if friend_rig != null:
				friend_rig.alert(ft, clampf(ft / 0.8, 0.0, 1.0))
			# she turns toward the light over her friend
			var to_light: float = atan2(COW_AT.x - FRIEND_AT.x, COW_AT.z - FRIEND_AT.z) - PI * 0.5
			friend.rotation.y = lerp_angle(friend.rotation.y, to_light, clampf(delta * 1.5, 0.0, 1.0))
			if state == "done":
				friend_state = "watching"
				_friend_t = 0.0
				_friend_call_cd = 1.5
		_:
			if friend_rig != null:
				# nose to the sky, slowly searching it; the neck stretches up as she calls
				friend_rig.sky(ft, Ep2CowRig._pulse(_friend_call_t, 0.0, 1.6))
			friend.rotation.y += delta * 0.12 * sin(ft * 0.21)      # slowly turning to search it
	if friend_rig != null:
		friend_rig.commit(delta)
	else:
		var hz: float = 0.62 if friend_state == "watching" else (0.0 if friend_state == "startled" else -0.55 + 0.1 * sin(ft * 1.1))
		_legacy_pose(friend, hz, 0.3 * sin(ft * 2.6))
	if friend_state == "watching" and _friend_moo != null:
		_friend_call_cd -= delta
		var near: bool = listener_pos == Vector3.INF or listener_pos.distance_to(FRIEND_AT) < 120.0
		if _friend_call_cd <= 0.0:
			_friend_call_cd = lerpf(FRIEND_CALL_GAP.x, FRIEND_CALL_GAP.y, 0.5 + 0.5 * sin(ft * 1.7))
			if near:
				_friend_moo.play()
				friend_call_count += 1
				_friend_call_t = 0.0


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


## The rigged Holstein once the extras pack is mounted (always in the editor, tests and desktop), else the old cow.
static func cow_model() -> String:
	return COW_RIGGED if Ep2Extras.has(COW_RIGGED) else COW_MODEL


## The stand-in box cow (no skeleton) only nods her Head node and swings her Tail node, as before L3.
static func _legacy_pose(cow_node: Node3D, head_z: float, tail_x: float) -> void:
	if cow_node == null:
		return
	var h: Node3D = cow_node.find_child("Head", true, false) as Node3D
	var tl: Node3D = cow_node.find_child("Tail", true, false) as Node3D
	if h != null:
		h.rotation.z = head_z
	if tl != null:
		tl.rotation.x = tail_x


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
