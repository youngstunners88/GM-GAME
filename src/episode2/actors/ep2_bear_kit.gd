class_name Ep2BearKit
extends RefCounted

const RIG := "res://src/episode2/assets/bear_rigged.glb"
const WALK_CLIP := "res://src/episode2/assets/inferno_bull_walking_clip.glb"
const RUN_CLIP := "res://src/episode2/assets/inferno_bull_running_clip.glb"
const SIT_CLIPS := "res://src/episode2/assets/inferno_bull_sit_clips.glb"
## Bear-specific combat + gait clips authored on THIS rig (tools/ep2_blender/build_bear_combat_clips.py): a lumbering walk, an
## all-fours-leaning charge, a rear-up claw swipe and a lunging, head-shaking bite. Same skeleton, so they drive it directly.
const COMBAT_CLIPS := "res://src/episode2/assets/bear_combat_clips.glb"
const BEAR_WALK := "Bear_Walk"
const BEAR_RUN := "Bear_Run"
const RUN_STANCE_MPS := 3.25             # Bear_Run at speed 1 on the 2.3 m bear: the planted foot's speed (build_bear_combat_clips.py run())
const SWIPE := "Bear_Swipe"
const BITE := "Bear_Bite"
## Seconds into each attack clip at which the blow connects (swipe: paw lands at frame 15; bite: jaws close at frame 12, 30 fps).
const SWIPE_IMPACT := 0.5
const MOCAP_DIR := "res://src/episode2/extras/bears/"
const SLAM := "Bear_Slam"                  # rears up, both paws high, crashes them down (take 1.0-3.6 s). The take's lunge/maul was dropped: it runs toward the camera and MediaPipe lost it
const ARCHER := "Bear_Archer"              # nock, draw to the anchor, hold, release, follow-through, lower (take 2.3-6.6 s)
const SLAM_SPEED := 1.6
const SLAM_IMPACT := 2.0 / SLAM_SPEED      # paws hit at 3.0 s of the take
const ARCHER_RELEASE := 2.6                # seconds into Bear_Archer the string is loosed (4.9 s of the take)
const LOOSE_AT := 1.7                      # seconds from the start of a draw to the loose: nock, draw, a held aim
const SNAP_LOOSE_AT := 1.15                # the hurried draw at a target racing past
const SNAP_END := 0.75
const SHOT_END := 0.9                      # seconds of follow-through after the loose before he moves again

## Seconds this bear's current draw takes to the loose: LOOSE_AT, or what set_draw gave him.
static func loose_s(b: Ep2Actor) -> float:
	return float(b.get_meta("loose_s", LOOSE_AT))


## Choose his next draw: a held aim, or a snap shot. Call before pose(b, "aim").
static func set_draw(b: Ep2Actor, snap: bool) -> void:
	b.set_meta("loose_s", SNAP_LOOSE_AT if snap else LOOSE_AT)

const RIVER_CLIPS := "res://src/episode2/extras/bears/bear_river_clips.glb"   # streamed: swim, dive, haul on this same rig
const SWIM := "Bear_Swim"
const DIVE := "Bear_Dive"
const HAUL := "Bear_Haul"
const BITE_IMPACT := 0.42
const SIT := "Chair_Sit_Idle_M"
const READ_SIT := "Bear_Read_Seat"
const IDLE := "Idle"
const SCAN := "Archery_Aim_with_Lateral_Scan"
const SHOT := "Archery_Shot"
const HIT := "Hit_Reaction_with_Bow"
const STOMP := "Angry_Ground_Stomp"
const LEAP := "Leap_and_Punch"
const FALL := "Shot_and_Fall_Backward"
const FRONT_FALL := preload("res://src/episode2/actors/ep2_bear_front_fall.gd")
const FROM_BEHIND := 0.45               # a blow this much from behind puts him on his face
const SPUN_MOST := 1.1                  # radians a killing blow from the side turns him as he goes down
const SIT_DROP := 0.055          # rest-relative hips now keep the bear's height; only the seated sole gap remains
const WAKE_TIME := 2.2           # seconds a sleeper takes to roll up off the ground (the fall clip played backward at 1.6x)


## A bear actor at `pos` under `parent`, `height` metres tall, with every clip registered and the arms-down stance ready.
static func make_bear(parent: Node3D, pos: Vector3, height: float = 2.2) -> Ep2Actor:
	var b := Ep2Actor.new()
	b.name = "Bear"
	b.position = pos
	b.body_radius = 0.75 * height / 2.2         # K2: a bear is a solid body (shoulder half-width), never walked through
	parent.add_child(b)
	if not b.setup(RIG, 1.9, height, {"walk": WALK_CLIP, "run": RUN_CLIP}, [IDLE, SCAN]):
		return b
	b.add_all_clips(SIT_CLIPS)
	b.add_all_clips(COMBAT_CLIPS)
	if Ep2Extras.has(RIVER_CLIPS):
		b.add_all_clips(RIVER_CLIPS)
		for c in [SWIM, HAUL]:
			if b.anim and b.anim.has_animation(c):
				b.anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	# G9 round 2: Bear_Run's planted foot sweeps back 0.76 m in 0.233 s on the 2.3 m bear (tools/ep2_shots/bear_charge_frames); the actor
	# plays it at his ground speed over this, so a charging bear's feet stay where they land
	b.run_mps = RUN_STANCE_MPS * height / 2.3
	if b.anim and b.anim.has_animation(BEAR_WALK):
		b.walk_clip = BEAR_WALK
		b.run_clip = BEAR_RUN
		for c in [BEAR_WALK, BEAR_RUN]:
			b.anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR
		for c in [SWIPE, BITE]:
			b.anim.get_animation(c).loop_mode = Animation.LOOP_NONE
	if b.anim:
		var lib0: AnimationLibrary = b.anim.get_animation_library("")
		for c in [SLAM, ARCHER]:
			var path: String = MOCAP_DIR + c.to_lower() + ".res"
			if Ep2Extras.has(path) and not lib0.has_animation(c):
				var clip: Animation = (load(path) as Animation).duplicate()
				clip.loop_mode = Animation.LOOP_NONE
				lib0.add_animation(c, clip)
	if b.anim:
		var library: AnimationLibrary = b.anim.get_animation_library("")
		if not library.has_animation(READ_SIT):
			var seat: Animation = b.anim.get_animation(SIT).duplicate(true)
			# Keep the seated legs/hips, but the human clip's periodic torso hunch
			# pushes this short-necked bear's face through the book. Contact and gaze
			# layers own its restrained upper-body performance.
			for track in range(seat.get_track_count() - 1, -1, -1):
				var bone: String = str(seat.track_get_path(track)).get_slice(":", 1)
				if bone in ["Spine", "Spine01", "Spine02", "neck", "Head"] and seat.track_get_type(track) == Animation.TYPE_ROTATION_3D:
					var rest: Quaternion = b.skeleton.get_bone_rest(b.skeleton.find_bone(bone)).basis.get_rotation_quaternion()
					for key in seat.track_get_key_count(track):
						seat.track_set_key_value(track, key, rest)
			seat.loop_mode = Animation.LOOP_LINEAR
			library.add_animation(READ_SIT, seat)
	b.idle_clip = IDLE
	for c in [SIT]:
		if b.anim != null and b.anim.has_animation(c):
			b.anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	for c in [FALL, LEAP, SHOT, HIT, STOMP]:
		if b.anim != null and b.anim.has_animation(c):
			b.anim.get_animation(c).loop_mode = Animation.LOOP_NONE
	if b.skeleton != null:
		var arms := Ep2BearArmsDown.new()
		arms.name = "ArmsDown"
		b.skeleton.add_child(arms)
		b.set_meta("arms", arms)
		var hold := Ep2BearArmsDown.new()            # reading: paws forward, holding the magazine up in front of the chest
		hold.name = "ArmsRead"
		hold.upper_dir = Vector3(0.50, -0.84, 0.06)
		hold.fore_dir = Vector3(0.50, 0.45, -0.74)
		hold.influence = 0.0
		b.skeleton.add_child(hold)
		b.set_meta("arms_read", hold)
		var head := Ep2BearHeadDown.new()
		head.name = "HeadDown"
		head.influence = 0.0
		b.skeleton.add_child(head)
		b.set_meta("head", head)
		var motion := Ep2MotionLayer.new()
		motion.actor = b
		motion.phase_offset = pos.x * 0.73 + pos.z * 0.19
		b.skeleton.add_child(motion)
		var contact := Ep2HandContacts.new()
		# Measured on the drawn paw surfaces (vertices 52285 / 24194), not the wrist origins.
		contact.palm_local_m = {"Left": Vector3(0.057665, 0.016540, -0.046777), "Right": Vector3(-0.057709, 0.016161, -0.046855)}
		for side in contact.palm_local_m:
			contact.palm_local_m[side] *= height / 1.9
		contact.influence = 0.0
		b.skeleton.add_child(contact)
		b.set_meta("contacts", contact)
	if b.anim != null:
		b.play(IDLE, 1.0, 0.0)
		if b.is_inside_tree():
			FRONT_FALL.install(b)
	return b


## Whether he travels on his legs or swims: the clip his ground speed drives while he is walking somewhere.
static func set_swimming(b: Ep2Actor, on: bool, stroke_mps: float = 1.6) -> void:
	if b.anim == null:
		return
	var land: bool = b.anim.has_animation(BEAR_WALK)
	var has_swim: bool = b.anim.has_animation(SWIM)
	b.walk_clip = SWIM if on and has_swim else (BEAR_WALK if land else "walk")
	b.run_clip = SWIM if on and has_swim else (BEAR_RUN if land else "run")
	b.natural_mps = stroke_mps if on else 0.77 * b.height_m
	b.run_mps = stroke_mps if on else RUN_STANCE_MPS * b.height_m / 2.3


## Switch `b` to a named pose: idle, walk, run, sit_read, sleep, aim, shot, leap, swipe, bite, stomp, hit, swim, dive, haul, dead.
## Props follow the pose.
static func pose(b: Ep2Actor, state: String) -> void:
	if b.anim == null:
		return
	if b.has_meta("pose") and pose_name(b) == state:
		return                           # repeated requests cannot reset draw/page timing every frame
	var arms: SkeletonModifier3D = (b.get_meta("arms") if b.has_meta("arms") else null)
	var head: SkeletonModifier3D = (b.get_meta("head") if b.has_meta("head") else null)
	var arms_down: bool = state in ["idle", "stomp", "walk", "run"]
	var reading: bool = state == "sit_read"
	if arms:
		arms.influence = 1.0 if arms_down else 0.0
		# while walking the clip swings the arms; the modifier only lowers them a little so they don't swing out like an archer's
		if state in ["walk", "run"]:
			arms.influence = 0.85 if state == "walk" else 0.75
			if b.walk_clip == BEAR_WALK:
				arms.influence = 0.0                 # the authored gait swings its own arms
	if head:
		head.influence = 1.0 if reading else 0.0
	var hold: SkeletonModifier3D = (b.get_meta("arms_read") if b.has_meta("arms_read") else null)
	if hold:
		hold.influence = 1.0 if reading else 0.0
	_set_prop(b, "magazine", reading)
	# the library chair-sit keeps a man's chair height: on the short-legged bear the feet would hang 0.59 m up, so the
	# whole body drops onto a stump (measured with tools/ep2_shots/bear_poses_shot.gd: toes 0.59 m, hips 1.05 m at 2.2 m).
	# The stump is part of the WORLD (it stays when he gets up); tick_pose eases the body down onto it / back up off it.
	b.set_meta("drop_goal", -SIT_DROP * b.height_m if reading else 0.0)
	if reading and not b.has_meta("prop_stump"):
		var st: Node3D = _stump(b)
		b.set_meta("prop_stump", st)
		if b.model:
			b.model.position.y = -SIT_DROP * b.height_m          # placed seated: no slide down on the first frame
	_set_prop(b, "zzz", state == "sleep")
	b.set_meta("pose", state)
	b.set_meta("pose_t", 0.0)
	var contact: Ep2HandContacts = b.get_meta("contacts") if b.has_meta("contacts") else null
	if contact:
		contact.targets.clear()
		contact.finger_directions.clear()
		contact.prop_frame = null
		var carrying_bow: bool = b.has_meta("bow") and state not in ["dead", "sleep", "hit", "leap", "swipe", "bite", "slam", "sit_read", "swim", "dive", "haul"]
		contact.influence = 1.0 if reading or carrying_bow else 0.0
		if reading:
			var magazine: Node3D = b.get_meta("prop_magazine")
			contact.targets = {"Left": magazine.get_node("LeftGrip"), "Right": magazine.get_node("RightGrip")}
		elif contact.influence > 0.0:
			var bow: Node3D = b.get_meta("bow")
			contact.prop_frame = bow
			contact.prop_bone = b.skeleton.find_bone("Spine")
			contact.targets = {"Left": bow.get_node("Grip")}
			contact.finger_directions = {"Left": Vector3.DOWN}
			if state == "aim":
				contact.targets["Right"] = bow.get_node("Nock")
				contact.finger_directions["Right"] = Vector3.RIGHT
	match state:
		"idle":
			b.play(IDLE, 1.0, 0.35)
		"walk":
			b.play(b.walk_clip, 0.62 if b.walk_clip == BEAR_WALK else 0.9, 0.3)    # 1.2 s cycle at 0.62x = a heavy 1.9 s stride
		"run":
			b.play(b.run_clip, 1.0, 0.25)
		"sit_read":
			b.play(READ_SIT, 0.6, 0.6)
		"sleep":
			b.play(FALL, 1.0, 0.0)                                   # no blend: a frozen clip never finishes a crossfade
			b.anim.seek(_clip_len(b, FALL) - 0.05, true)
			b.anim.speed_scale = 0.0
		"wake":
			# getting up: the backward fall played in reverse from where he lies (same clip, so only the speed changes)
			if b.current_clip() != FALL:
				b.play(FALL, 1.0, 0.0)
				b.anim.seek(_clip_len(b, FALL) - 0.05, true)
			b.anim.speed_scale = -1.6
		"aim":
			# the archer's whole body draws (shoulders back, bow arm out, anchor at the jaw); the paws stay on grip and nock by contact
			if b.anim and b.anim.has_animation(ARCHER):
				b.play(ARCHER, ARCHER_RELEASE / loose_s(b), 0.2)      # the clip's release lands on the loose
			else:
				b.play(IDLE, 1.0, 0.3)
		"shot":
			# the same clip carries on through the release and follow-through (never restarted at the loose)
			if b.current_clip() != ARCHER:
				b.play(IDLE, 1.0, 0.12)  # string/paw release and local recoil own the shot phase
		"leap":
			b.play(LEAP, 1.15, 0.12)
		"swipe":
			b.play(SWIPE, 1.0, 0.12)
		"bite":
			b.play(BITE, 1.0, 0.12)
		"slam":
			b.play(SLAM, SLAM_SPEED, 0.12)
		"swim":
			b.play(SWIM if b.anim.has_animation(SWIM) else b.walk_clip, 1.0, 0.35)
		"dive":
			b.play(DIVE if b.anim.has_animation(DIVE) else LEAP, 1.0, 0.12)
		"haul":
			b.play(HAUL if b.anim.has_animation(HAUL) else SWIPE, 1.0, 0.3)
		"stomp":
			b.play(STOMP, 1.0, 0.2)
		"hit":
			b.play(HIT, 1.2, 0.08)
		"dead":
			b.play(FRONT_FALL.CLIP if fell_forward(b) else FALL, 1.0, 0.1)


## The killing blow came along `dir` (world, flat): struck from behind he falls on his face, from the front on his back, and he turns as he
## goes so that the fall follows the blow. Call it before the "dead" pose.
static func fall_by(b: Ep2Actor, dir: Vector3) -> void:
	var blow := Vector3(dir.x, 0.0, dir.z)
	if blow.length_squared() < 1e-6:
		return
	blow = blow.normalized()
	var front: bool = blow.dot(Vector3(sin(b.facing), 0.0, cos(b.facing))) > FROM_BEHIND and FRONT_FALL.install(b)
	b.set_meta("fell_forward", front)
	var way: float = atan2(blow.x, blow.z) if front else atan2(-blow.x, -blow.z)
	b.face_yaw(b.facing + clampf(angle_difference(b.facing, way), -SPUN_MOST, SPUN_MOST))


static func fell_forward(b: Ep2Actor) -> bool:
	return bool(b.get_meta("fell_forward", false))


## Which way from his feet a fallen bear's head lies (flat, length 1).
static func head_lies(b: Ep2Actor) -> Vector3:
	return Vector3(sin(b.facing), 0.0, cos(b.facing)) * (1.0 if fell_forward(b) else -1.0)


## A bear that was dead before Lil Blunt came: he lies where he fell and does not fall again.
static func lie_dead(b: Ep2Actor) -> void:
	pose(b, "dead")
	if b.anim != null:
		b.anim.stop()
		b.anim.play(FALL, 0.0)
		b.anim.seek(_clip_len(b, FALL) - 0.05, true)


static func pose_name(b: Ep2Actor) -> String:
	return str(b.get_meta("pose", "idle"))


## Per-frame life of a pose: a sleeper breathes and his z's drift; a reader turns a page now and then.
static func tick_pose(b: Ep2Actor, delta: float) -> void:
	var st: String = pose_name(b)
	var t: float = float(b.get_meta("pose_t", 0.0)) + delta
	b.set_meta("pose_t", t)
	if b.model == null:
		return
	var base_s: float = float(b.get_meta("base_scale", b.model.scale.x))
	b.set_meta("base_scale", base_s)
	if st == "sleep":
		b.model.scale = Vector3.ONE * base_s          # chest motion owns breathing; support does not stretch
		var z: Node3D = b.get_meta("prop_zzz") if b.has_meta("prop_zzz") else null
		if z:
			z.position = Vector3(0.25, 0.9 + fmod(t * 0.35, 0.9), 0.0)
			(z as Label3D).modulate.a = 1.0 - fmod(t * 0.35, 0.9) / 0.9
	else:
		b.model.scale = Vector3.ONE * base_s
	if b.model:
		b.model.position.y = move_toward(b.model.position.y, float(b.get_meta("drop_goal", 0.0)), delta * 1.4)
	if st == "sit_read":
		_hold_magazine(b, t)
		var stump: Node3D = b.get_meta("prop_stump") if b.has_meta("prop_stump") else null
		if stump and b.skeleton and b.is_inside_tree() and t < 1.0:
			# the first second seated: slide the stump under his haunches (the seated clip's hips sit off the actor origin)
			var hb: int = b.skeleton.find_bone("Hips")
			var hw: Vector3 = b.skeleton.global_transform * b.skeleton.get_bone_global_pose(hb).origin
			var back: Vector3 = -Vector3(sin(b.facing), 0.0, cos(b.facing)) * 0.04 * b.height_m
			stump.global_position = Vector3(hw.x + back.x, stump.global_position.y, hw.z + back.z)
	if b.has_meta("bow"):
		_tick_bow(b, t, st, delta)


## The magazine sits IN his paws (midpoint of both hands, opened toward his face) - never floating in front of him.
static func _hold_magazine(b: Ep2Actor, t: float) -> void:
	var m: Node3D = b.get_meta("prop_magazine") if b.has_meta("prop_magazine") else null
	if m == null or not m.is_inside_tree():
		return
	# The BOOK owns independent edge contacts; it is not placed from the same paw midpoint we measure.
	m.position = Vector3(0.0, b.height_m * 0.48, b.height_m * 0.17)
	m.rotation = Vector3(-0.55, PI, 0.0)
	var page: Node3D = m.get_node("TurningPage")
	var k: float = clampf((fmod(t, 7.0) - 6.0), 0.0, 1.0)
	page.rotation.y = -0.22 + sin(k * PI) * 1.9
	# One paw supports the cover while the other follows the turning leaf toward the spine.
	var right: Marker3D = m.get_node("RightGrip")
	right.position = Vector3(0.23 - sin(k * PI) * 0.20, -0.10 + sin(k * PI) * 0.12, 0.015)


static func clip_len(b: Ep2Actor, clip: String) -> float:
	return _clip_len(b, clip)


static func _clip_len(b: Ep2Actor, clip: String) -> float:
	if b.anim == null or not b.anim.has_animation(clip):
		return 1.0
	return b.anim.get_animation(clip).length


# --- props ---------------------------------------------------------------------------------------------------------

static func _set_prop(b: Ep2Actor, which: String, on: bool) -> void:
	var key: String = "prop_" + which
	var n: Node3D = b.get_meta(key) if b.has_meta(key) else null
	if n == null and on:
		n = _make_prop(b, which)
		b.set_meta(key, n)
	if n != null:
		n.visible = on


static func _make_prop(b: Ep2Actor, which: String) -> Node3D:
	match which:
		"magazine":
			return _magazine(b)
		"zzz":
			var z := Label3D.new()
			z.text = "z Z z"
			z.font_size = 96
			z.outline_size = 18
			z.modulate = Color(0.95, 0.95, 1.0)
			z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			z.no_depth_test = false
			z.pixel_size = 0.004
			b.add_child(z)
			return z
	return null


## A magazine held open in both paws in front of the chest (the seated reading pose): two pages and a glossy cover.
## Age-appropriate: a hunting / honey glossy - "BEAR MONTHLY".
static func _magazine(b: Ep2Actor) -> Node3D:
	var root := Node3D.new()
	root.name = "Magazine"
	var h: float = b.height_m
	root.position = Vector3(0.0, h * 0.50, h * 0.20)          # in front of the chest at lap/chest height of the seated pose
	root.rotation = Vector3(-0.95, 0.0, 0.0)                   # tilted up toward his lowered face
	b.add_child(root)
	for spec in [["LeftGrip", -0.23], ["RightGrip", 0.23]]:
		var grip := Marker3D.new()
		grip.name = str(spec[0])
		grip.position = Vector3(float(spec[1]), -0.10, 0.0)
		root.add_child(grip)
	var page := StandardMaterial3D.new()
	page.albedo_color = Color(0.93, 0.90, 0.82)
	page.roughness = 0.9
	var cover := StandardMaterial3D.new()
	cover.albedo_color = Color(0.85, 0.25, 0.12)
	cover.roughness = 0.4
	for sx in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.24, 0.32, 0.012)
		p.mesh = bm
		p.material_override = page
		p.position = Vector3(0.125 * sx, 0.0, 0.0)
		p.rotation.y = -0.22 * sx
		root.add_child(p)
		var c := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.245, 0.325, 0.006)
		c.mesh = cm
		c.material_override = cover
		c.position = Vector3(0.125 * sx, 0.0, -0.01)
		c.rotation.y = -0.22 * sx
		root.add_child(c)
	var title := Label3D.new()
	title.text = "BEAR\nMONTHLY"
	title.font_size = 30
	title.outline_size = 6
	title.modulate = Color(1.0, 0.92, 0.5)
	title.position = Vector3(-0.13, 0.05, -0.045)              # on the front cover (one half of the open spread)
	title.rotation.y = PI + 0.22
	title.pixel_size = 0.0022
	root.add_child(title)
	var turning := MeshInstance3D.new()
	turning.name = "TurningPage"
	var turn_mesh := BoxMesh.new()
	turn_mesh.size = Vector3(0.235, 0.31, 0.002)
	turning.mesh = turn_mesh
	turning.material_override = page
	turning.position = Vector3(0.12, 0.0, 0.012)
	root.add_child(turning)
	return root


## A sawn pine stump under a seated bear's backside (top at the seated hips minus the haunch).
static func _stump(b: Ep2Actor) -> Node3D:
	var h: float = b.height_m
	var mi := MeshInstance3D.new()
	mi.name = "Stump"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.30 * h / 2.2
	cm.bottom_radius = 0.36 * h / 2.2
	cm.height = 0.36 * h / 2.2
	cm.radial_segments = 10
	mi.mesh = cm
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.30, 0.21, 0.14)
	bark.roughness = 0.95
	mi.material_override = bark
	var host: Node3D = b.get_parent() as Node3D if b.get_parent() is Node3D else b
	host.add_child(mi)
	var back: Vector3 = -Vector3(sin(b.facing), 0.0, cos(b.facing)) * 0.46 * h / 2.2
	mi.global_position = Vector3(b.global_position.x + back.x, cm.height * 0.5, b.global_position.z + back.z) if b.is_inside_tree() \
		else b.position + back + Vector3(0.0, cm.height * 0.5, 0.0)
	var top := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = cm.top_radius * 0.96
	tm.bottom_radius = cm.top_radius * 0.96
	tm.height = 0.01
	top.mesh = tm
	var ring := StandardMaterial3D.new()
	ring.albedo_color = Color(0.62, 0.48, 0.30)
	top.material_override = ring
	top.position = Vector3(0.0, cm.height * 0.5 + 0.004, 0.0)
	mi.add_child(top)
	return mi


## A longbow in the left paw (archers): a stave of bent segments and a string.
static func add_bow(b: Ep2Actor) -> Node3D:
	if b.skeleton == null:
		return null
	var root := Ep2BowView.make()
	b.add_child(root)
	root.position = Vector3(0.70, 1.45, 0.35) * b.height_m / 2.2
	root.rotation.y = PI * 0.5
	var grip: Node3D = root.get_node("Grip")
	var nock: Node3D = root.get_node("Nock")
	b.set_meta("bow", root)
	var torso: int = b.skeleton.find_bone("Spine")
	var torso_inv: Transform3D = (b.skeleton.global_transform * b.skeleton.get_bone_global_rest(torso)).affine_inverse()
	b.set_meta("bow_aim_frame", torso_inv * root.global_transform)
	root.position = Vector3(0.55, 1.10, 0.32) * b.height_m / 2.2
	root.rotation.y = 0.15
	b.set_meta("bow_carry_frame", torso_inv * root.global_transform)
	# Also works when a bow is equipped after the actor already entered aim.
	var contact: Ep2HandContacts = b.get_meta("contacts")
	contact.prop_frame = root
	contact.prop_bone = torso
	contact.prop_local = b.get_meta("bow_carry_frame")
	contact.targets = {"Left": grip}
	contact.finger_directions = {"Left": Vector3.DOWN}
	contact.influence = 1.0
	if pose_name(b) in ["aim", "shot"]:
		contact.prop_local = b.get_meta("bow_aim_frame")
		if pose_name(b) == "aim":
			contact.targets["Right"] = nock
			contact.finger_directions["Right"] = Vector3.RIGHT
		contact.influence = 1.0
	_tick_bow(b, 0.0, pose_name(b))
	return root


static func _tick_bow(b: Ep2Actor, t: float, state: String, delta: float = 1.0 / 60.0) -> void:
	var bow: Node3D = b.get_meta("bow")
	bow.visible = state not in ["dead", "sleep", "sit_read"]
	var draw: float = draw_at(t * LOOSE_AT / loose_s(b)) if state == "aim" else maxf(0.0, 1.0 - t / 0.06) if state == "shot" else 0.0
	Ep2BowView.update(bow, draw, state == "aim")
	var contacts: Ep2HandContacts = b.get_meta("contacts")
	var frame: Transform3D = b.get_meta("bow_aim_frame" if state in ["aim", "shot"] else "bow_carry_frame")
	contacts.prop_local = contacts.prop_local.interpolate_with(frame, clampf(delta * 12.0, 0.0, 1.0))


## How far the string is back `t` seconds into a draw: nock, a pull that slows as the bow stacks, then the hold with a slight strain.
static func draw_at(t: float) -> float:
	var pull: float = clampf((t - 0.22 * LOOSE_AT) / (0.45 * LOOSE_AT), 0.0, 1.0)
	return clampf(1.0 - pow(1.0 - pull, 2.2) - (0.012 * (1.0 + sin(t * 31.0)) if pull >= 1.0 else 0.0), 0.0, 1.0)


static func arrow_origin(b: Ep2Actor) -> Vector3:
	if b.has_meta("bow"):
		return (b.get_meta("bow") as Node3D).get_node("Nock").global_position
	return b.global_position + Vector3(0.0, b.height_m * 0.62, 0.0)


## The awareness mark over a bear's head: "?" amber (heard / half-seen), "!" red (seen: coming for you), with the bear's name.
static func set_mark(b: Ep2Actor, text: String, color: Color) -> void:
	var lb: Label3D = (b.get_meta("mark") if b.has_meta("mark") else null)
	if lb == null:
		lb = Label3D.new()
		lb.name = "AwarenessMark"
		lb.font_size = 72
		lb.outline_size = 16
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.pixel_size = 0.006
		lb.position = Vector3(0.0, b.height_m + 0.55, 0.0)
		lb.no_depth_test = true
		b.add_child(lb)
		b.set_meta("mark", lb)
	lb.text = text
	lb.modulate = color
	lb.visible = text != ""
