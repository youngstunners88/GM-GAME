extends Node3D
## Inferno's fists are really closed round his Winchester: the drawn skin of each hand is measured against the drawn wood of the gun, upright
## in his left fist (standing, walking, running), in the two-handed carry and at the shoulder; and on the quad his back leans with his chest. Palm-to-marker checks cannot see a gun mesh that is drawn beside its markers; this one can.
##   godot --headless --path . res://tests/ep2_inferno_grip_test.tscn   -> EP2_INFERNO_GRIP: 26 checks, 0 FAIL
## The stock behind the lever is 16 cm deep at his scale, so his right fist clasps it from both sides; the slimmer fore-end is wrapped.
const SADDLE := preload("res://tools/ep2_shots/inferno_saddle_shot.gd")
const BINS := 24                        # 15 degrees each
var n: int = 0
var bad: int = 0


func check(label: String, ok: bool) -> void:
	n += 1
	bad += 0 if ok else 1
	print("  [%s] %s" % ["PASS" if ok else "FAIL", label])


func _ready() -> void:
	var bull := Ep2Actor.new()
	add_child(bull)
	bull.setup(SmeltingFacilityChamber.BULL_RIG_MODEL, 2.4, 2.9, {}, [SmeltingFacilityChamber.BULL_IDLE])
	bull.idle_clip = SmeltingFacilityChamber.BULL_IDLE
	bull.play(bull.idle_clip, 1.0, 0.0)
	var hero := Ep2BullHero.dress(bull)
	Ep2SpatialFit.attach_tap(bull)
	var sk: Skeleton3D = bull.skeleton
	for b in ["RightFingers1", "RightFingers2", "LeftFingers1", "LeftFingers2", "LeftThumb1"]:
		if sk.find_bone(b) < 0:
			check("the model has the finger bone %s" % b, false)
	var gun: PackedVector3Array = _gun_points(hero.rifle)
	for spot in [["stock", Ep2BullHipFire.WRIST_GRIP], ["fore-end", Ep2BullHipFire.FORE_GRIP]]:
		var off: float = _off_wood(gun, spot[1])
		check("the %s grip marker is inside the drawn wood (%.1f cm off its centre)" % [spot[0], off * 100.0], off < 0.02)
	var old: float = _off_wood(gun, Ep2BullHipFire.WRIST_GRIP + Vector3(0.0, -0.175, 0.0))
	check("self-test: a gun drawn 17.5 cm off its markers would fail (%.1f cm)" % (minf(old, 9.99) * 100.0), old > 0.02)
	await _settle(bull, hero, false)
	_stance("standing", bull, hero)
	for pace in [["walking", 1.4], ["running", 4.4]]:
		bull.walk_to(bull.position + Vector3(0.0, 0.0, 30.0), pace[1])
		await _settle(bull, hero, false)
		_stance(pace[0], bull, hero)
	bull.stop()
	hero.at_ease = false
	await _settle(bull, hero, false)
	_pose("carry", bull, hero, 60.0, 35.0)
	var fwd: Vector3 = Basis(Vector3.UP, bull.facing) * Vector3.BACK
	var dir: Vector3 = hero.rifle.global_basis.z.normalized()
	check("carry: the rifle stands nearly upright, its barrel a touch in front of him (up %.3f, forward %.2f)" % [dir.y, dir.dot(fwd)], dir.y > 0.97 and dir.dot(fwd) > 0.0)
	await _settle(bull, hero, true)
	_pose("aim", bull, hero, 60.0, 60.0)
	await _saddle()
	print("EP2_INFERNO_GRIP: %d checks, %d FAIL" % [n, bad])
	get_tree().quit(1 if bad else 0)


func _settle(bull: Ep2Actor, hero: Ep2BullHero, aim: bool) -> void:
	for i in 90:
		if aim:
			hero.aim_at(bull.global_position + Basis(Vector3.UP, bull.facing) * Vector3(0.0, 1.6, 12.0))
		bull.step(1.0 / 60.0)
		await get_tree().process_frame


## The rifle stands in his left fist, clear of his face, and his right hand is nowhere on it.
func _stance(what: String, bull: Ep2Actor, hero: Ep2BullHero) -> void:
	var m: Array = _wrap(bull, hero.rifle, "Left", Ep2BullHipFire.WRIST_GRIP)
	check("%s: his left fist is round the wrist of the stock (%d of 360 degrees, skin %.1f cm from its middle)" % [what, m[0], m[1] * 100.0], m[0] >= 165 and m[1] < 0.06)
	var up: float = hero.rifle.global_basis.z.normalized().y
	check("%s: the rifle is upright (%.2f)" % [what, up], up > 0.93)
	var free: float = INF
	var hand: Vector3 = Ep2SpatialFit.bone_world(bull.skeleton, bull.skeleton.find_bone("RightHand")).origin
	for i in 25:
		free = minf(free, hand.distance_to(hero.rifle.global_transform * Vector3(0.0, 0.0, lerpf(-0.6, 0.6, i / 24.0))))
	check("%s: his right hand is off the rifle (%.2f m)" % [what, free], free > 0.35)


## Riding, the skin of his back (Back* joints) has to turn with the chest that leans to the bars, or the back of his arm is left behind.
func _saddle() -> void:
	var rig: Array = SADDLE.seated(self)
	var bull: Ep2Actor = rig[0]
	for i in 40:
		SADDLE.seat(bull, rig[1])
		bull.step(1.0 / 60.0)
		await get_tree().process_frame
	var sk: Skeleton3D = bull.skeleton
	var least: float = INF
	for pair in [["Hips", "BackHips"], ["Spine02", "BackSpine02"], ["Spine01", "BackSpine01"]]:
		var a: Basis = Ep2SpatialFit.bone_world(sk, sk.find_bone(pair[0])).basis.orthonormalized()
		var b: Basis = Ep2SpatialFit.bone_world(sk, sk.find_bone(pair[1])).basis.orthonormalized()
		least = minf(least, rad_to_deg((a.inverse() * b).get_rotation_quaternion().get_angle()))
	check("on the quad his back leans with his chest (%.0f degrees)" % least, least > 8.0)


func _pose(what: String, bull: Ep2Actor, hero: Ep2BullHero, right_max: float, left_max: float) -> void:
	for right in [true, false]:
		var side: String = "Right" if right else "Left"
		var at: Vector3 = Ep2BullHipFire.WRIST_GRIP if right else Ep2BullHipFire.FORE_GRIP
		var m: Array = _wrap(bull, hero.rifle, side, at)
		check("%s: the %s hand goes round the wood (%d of 360 degrees)" % [what, side.to_lower(), m[0]], m[0] >= (165 if right else 210))
		check("%s: the %s hand touches the wood (skin %.1f cm from its middle)" % [what, side.to_lower(), m[1] * 100.0], m[1] < 0.05)
		var bend: float = _bend(bull.skeleton, side)
		check("%s: the %s wrist is not broken (%.0f degrees)" % [what, side.to_lower(), bend], bend < (right_max if right else left_max))


static func _gun_points(rifle: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	var inv: Transform3D = rifle.global_transform.affine_inverse()
	for mi in rifle.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		for i in m.mesh.get_surface_count():
			for v in m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				out.append(inv * m.global_transform * v)
	return out


## Distance from `at` to the middle of the gun's cross-section there (rifle frame); INF when there is no gun round it.
static func _off_wood(gun: PackedVector3Array, at: Vector3) -> float:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for v in gun:
		if absf(v.z - at.z) < 0.02:
			lo = lo.min(Vector2(v.x, v.y))
			hi = hi.max(Vector2(v.x, v.y))
	return INF if lo.x == INF else ((lo + hi) * 0.5).distance_to(Vector2(at.x, at.y))


## [degrees of the wood's circumference with hand skin over it, nearest skin to the wood's middle (rifle units)].
static func _wrap(bull: Ep2Actor, rifle: Node3D, side: String, at: Vector3) -> Array:
	var inv: Transform3D = rifle.global_transform.affine_inverse()
	var tilt := Basis(Vector3.RIGHT, -Ep2BullHipFire.WRIST_SLOPE) if side == "Right" else Basis.IDENTITY
	var seen: Dictionary = {}
	var near: float = INF
	for p in _hand_points(bull, side):
		var q: Vector3 = tilt.transposed() * (inv * p - at)
		var r: float = Vector2(q.x, q.y).length()
		if absf(q.z) < 0.06 and r < 0.11:
			seen[int(fposmod(atan2(q.y, q.x), TAU) / TAU * BINS)] = true
			near = minf(near, r)
	return [seen.size() * 360 / BINS, near]


## The drawn (skinned) vertices of one hand and its fingers, world space.
static func _hand_points(bull: Ep2Actor, side: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	var sk: Skeleton3D = bull.skeleton
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.skin == null:
			continue
		var mats: Array[Transform3D] = []
		var is_hand: Array[bool] = []
		for bi in m.skin.get_bind_count():
			var b: int = m.skin.get_bind_bone(bi)
			if b < 0:
				b = sk.find_bone(m.skin.get_bind_name(bi))
			mats.append(Ep2SpatialFit.bone_world(sk, b) * m.skin.get_bind_pose(bi))
			var name_: String = sk.get_bone_name(b)
			is_hand.append(name_.begins_with(side + "Hand") or name_.begins_with(side + "Fingers") or name_.begins_with(side + "Thumb"))
		for si in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per: int = bones.size() / maxi(v.size(), 1)
			for i in v.size():
				var mine: float = 0.0
				var all: float = 0.0
				var p := Vector3.ZERO
				for k in per:
					var wk: float = w[i * per + k]
					if wk > 0.0:
						var b2: int = bones[i * per + k]
						mine += wk if is_hand[b2] else 0.0
						all += wk
						p += mats[b2] * v[i] * wk
				if all > 0.0 and mine > all * 0.6:
					out.append(p / all)
	return out


static func _bend(sk: Skeleton3D, side: String) -> float:
	var h: int = sk.find_bone(side + "Hand")
	var fore: Basis = Ep2SpatialFit.bone_world(sk, sk.find_bone(side + "ForeArm")).basis.orthonormalized()
	var hand: Basis = Ep2SpatialFit.bone_world(sk, h).basis.orthonormalized()
	var rest: Basis = sk.get_bone_rest(h).basis.orthonormalized()
	var along: Vector3 = sk.get_bone_rest(h).origin.normalized()
	return rad_to_deg((fore.transposed() * hand * rest.transposed() * along).angle_to(along))
