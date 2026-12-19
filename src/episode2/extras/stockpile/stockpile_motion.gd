extends RefCounted
## Stockpile-only work performance. Local weights reach the same endpoint at
## both sides of a loop. The stockpile drives held objects; arms follow those
## fixed grip points, not whichever wrist is higher in the imported mocap.
const FOLK := preload("res://src/episode2/extras/folk_mpfb/mpfb_folk.gd")
const POSE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const CLIPS := {"DepotRest": 4.8, "DepotShovel": 5.6, "DepotScale": 6.6, "DepotFire": 7.1}

# [phase, forward chest lean, head pitch, chest twist]
const BEATS := {
	"DepotShovel": [[0., .06, .12, 0.], [.17, .28, .20, 0.],
		[.32, .38, .26, 0.], [.52, .13, .11, -.08], [.69, .09, .13, -.18], [1., .06, .12, 0.]],
	"DepotScale": [[0., .03, .06, 0.], [.25, .22, .19, 0.], [.52, .20, .26, -.07],
		[.72, .11, .14, .04], [1., .03, .06, 0.]],
	"DepotFire": [[0., .07, .10, 0.], [.28, .25, .23, .03], [.50, .23, .24, -.08],
		[.73, .13, .16, .04], [1., .07, .10, 0.]],
}
# [phase, dominant hand relative to planted feet, handle axis toward hand]
const SCOOP := [
	[0., Vector3(-.10, 1.20, .13), Vector3(-.29, .65, -.70)],
	[.17, Vector3(-.16, 1.13, .19), Vector3(-.26, .70, -.67)],
	[.30, Vector3(-.21, 1.10, .16), Vector3(-.27, .66, -.71)],
	[.43, Vector3(-.19, 1.12, .18), Vector3(-.31, .60, -.74)],
	[.57, Vector3(-.19, 1.19, .19), Vector3(-.54, .17, -.82)],
	[.71, Vector3(-.19, 1.23, .22), Vector3(-.45, .26, -.85)],
	[1., Vector3(-.10, 1.20, .13), Vector3(-.29, .65, -.70)]]

static func install(f: Ep2TownFolk, role: String) -> void:
	var sk: Skeleton3D = FOLK.skeleton(f)
	var ap: AnimationPlayer = f.anim_player()
	if sk == null or ap == null:
		return
	var old_blend: float = f.clip_blend
	f.clip_blend = 0.0
	ap.play("Idle", 0.0)
	ap.seek(0.34, true)
	ap.advance(0.0)
	var hips: int = FOLK.bone(f, "Hips")
	var hp: Vector3 = sk.get_bone_pose_position(hips)
	var upper: Dictionary = {}
	for b in sk.get_bone_count():
		upper[b] = sk.get_bone_pose_rotation(b)
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
	var basis: Basis = sk.global_basis.inverse() * f.global_basis
	var up: Vector3 = basis.y.normalized()
	var across: Vector3 = basis.x.normalized()
	var path: String = str(ap.get_node(ap.root_node).get_path_to(sk))
	for title in ["DepotRest", role]:
		if title == "" or lib.has_animation(title):
			continue
		var anim := Animation.new()
		anim.length = CLIPS[title]
		anim.loop_mode = Animation.LOOP_LINEAR
		var tracks: Array[int] = []
		for b in sk.get_bone_count():
			var t: int = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(t, NodePath("%s:%s" % [path, sk.get_bone_name(b)]))
			tracks.append(t)
		var hip_track: int = anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(hip_track, NodePath("%s:%s" % [path, sk.get_bone_name(hips)]))
		var spine: int = FOLK.bone(f, "Spine")
		var chest: int = FOLK.bone(f, "Spine2")
		var head: int = FOLK.bone(f, "Head")
		for i in 73:
			var p: float = float(i % 72) / 72.0
			var time: float = float(i) / 72.0 * anim.length
			var r: Dictionary = upper.duplicate()
			var G := func(b: int) -> Transform3D: return POSE._global(sk, b, r, hp, hips)
			var beat: Vector3 = _beat(BEATS[title], p) if BEATS.has(title) else Vector3(0.018, 0.04, 0.0)
			var breath: float = .018 * sin(p * TAU)
			POSE._rotate_global(sk, spine, r, G, across, beat.x * .6 + breath)
			POSE._rotate_global(sk, chest, r, G, across, beat.x * .4)
			POSE._rotate_global(sk, chest, r, G, up, beat.z)
			POSE._rotate_global(sk, head, r, G, across, beat.y)
			POSE._rotate_global(sk, head, r, G, up, .045 * sin(p * TAU + .5))
			for b in sk.get_bone_count():
				anim.rotation_track_insert_key(tracks[b], time, r[b])
			anim.position_track_insert_key(hip_track, time, hp)
		lib.add_animation(title, anim)
	f.clip_blend = old_blend

static func _beat(rows: Array, p: float) -> Vector3:
	for i in range(1, rows.size()):
		var a: Array = rows[i - 1]
		var b: Array = rows[i]
		if p <= float(b[0]):
			var t: float = smoothstep(float(a[0]), float(b[0]), p)
			return Vector3(a[1], a[2], a[3]).lerp(Vector3(b[1], b[2], b[3]), t)
	return Vector3.ZERO

static func scoop(p: float) -> Array:
	for i in range(1, SCOOP.size()):
		var a: Array = SCOOP[i - 1]
		var b: Array = SCOOP[i]
		if p <= float(b[0]):
			var t: float = smoothstep(float(a[0]), float(b[0]), p)
			return [(a[1] as Vector3).lerp(b[1], t), (a[2] as Vector3).slerp(b[2], t)]
	return [SCOOP[0][1], SCOOP[0][2]]
