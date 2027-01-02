extends Node3D
## In the house frame. They join from the far side of the hall, run up the
## flanks in waves and lose ground before the parked coaches.
const Gait := preload("res://src/episode2/actors/ep2_horse_gait.gd")
const Seat := preload("res://src/episode2/actors/ep2_rider_seat.gd")
const MEN := ["hammer_tommy_gold", "hammer_tommy_a", "hammer_outlaw"]
const LANES := [2.2, -2.4, 4.1]
var riders: Array[Dictionary] = []
var track: Curve3D
var joined := -1.0


func build(route: Curve3D) -> void:
	track = route
	for i in MEN.size():
		var path: String = Ep2AuctionHouse.PEOPLE + MEN[i] + ".glb"
		var weapon := "borchardt" if i == 2 else "tommy"
		var prop: String = Ep2ArmoryRacks.SOURCES[weapon]
		if not Ep2Extras.has(path) or not Ep2Extras.has(prop):
			continue
		var pair := Node3D.new()
		pair.name = MEN[i]
		add_child(pair)
		var horse := Node3D.new()
		pair.add_child(horse)
		var model := (load(LogansLakeChamber.HORSE_MODEL) as PackedScene).instantiate() as Node3D
		horse.add_child(model)
		model.rotation.y = -PI * 0.5
		Ep2HorseCoat.apply(horse, ["black", "brown", "palomino"][i])
		Ep2HorseTack.put_on(horse)
		var anim := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for clip in anim.get_animation_list():
			anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		Gait.install(anim)
		var man := Ep2TownFolk.new()
		pair.add_child(man)
		if not man.setup(path, 1.84) or not man.has_clips():
			pair.free()
			continue
		_dress(man, i)
		# The Tommy skeletons end at the ankle. Supply unweighted direction
		# markers on these instances only for the stirrup solver.
		var skel := man.model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for side in ["Left", "Right"]:
			var foot := skel.find_bone(side + "Foot")
			if foot >= 0 and skel.find_bone(side + "ToeBase") < 0:
				var toe := skel.get_bone_count()
				skel.add_bone(side + "ToeBase")
				skel.set_bone_parent(toe, foot)
				var dir := (pair.global_basis.inverse() * skel.global_basis * skel.get_bone_global_rest(foot).basis).inverse() * Vector3(0, -0.05, 0.16)
				skel.set_bone_rest(toe, Transform3D(Basis.IDENTITY, dir))
				skel.reset_bone_pose(toe)
		var seat := Seat.seat_on(man, horse) as Seat
		if seat == null:
			pair.free()
			continue
		seat.rig.begin()
		var axes := seat.rig._to.basis.inverse()
		var ap := man.anim_player()
		if not Ep2RanchPose.install_ride(ap, seat.rig.skel, (axes * Vector3.BACK).normalized(), (axes * Vector3.UP).normalized(), seat.rig.unit):
			pair.free()
			continue
		man.hold_clip(Ep2RanchPose.RIDE)
		ap.seek(0.0, true)
		man.position = Vector3(0, 1.58, -0.15) - seat.rig.at("Hips")
		var gun := (load(prop) as PackedScene).instantiate() as Node3D
		gun.name = weapon
		pair.add_child(gun)
		seat.modification_processed.connect(_carry.bind(seat, gun, i, _hat(pair) if i == 1 else null))
		var start := track.get_closest_offset(Vector3(21, 0, 45)) - i * 3.0
		pair.position = _point(start, LANES[i])
		pair.visible = false
		riders.append({"pair": pair, "seat": seat, "anim": anim, "i": i, "s": start, "speed": 0.0, "gun": gun})


## Right wrist follows the saddle modifier. The left hand stays on the reins.
func _carry(seat: Seat, gun: Node3D, i: int, hat: Node3D) -> void:
	if hat != null:
		# The guard scan's crown is 17 cm behind the generic head joint.
		var skel := seat.rig.skel
		var head := skel.find_bone("Head")
		var follow := seat.rig._to * skel.get_bone_global_pose(head) * skel.get_bone_global_rest(head).affine_inverse()
		hat.transform = Transform3D(follow.basis.orthonormalized(), follow * Vector3(-0.006, 1.745, -0.174))
	var lift := 0.92 + 0.32 * sin(joined * 2.0 + i)
	gun.basis = Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, -lift)
	var grip := Vector3(0.07, 0.08, 0) if i == 2 else Vector3(0.15, 0.105, 0)
	gun.position = seat.rig.at("RightHand") + Vector3(-0.04, 0.02, 0.055) - gun.basis * grip


func _point(s: float, lane: float) -> Vector3:
	var p := track.sample_baked(s)
	var ahead := track.sample_baked(s + 1.5) - p
	return p + Vector3(ahead.z, 0, -ahead.x).normalized() * lane


func advance(here: Vector3, dt: float) -> void:
	if joined < 0.0 and here.z < 51.0:
		return
	joined = maxf(joined, 0.0) + dt
	var player_s := track.get_closest_offset(here * Vector3(1, 0, 1))
	for r in riders:
		var i: int = r.i
		var pair: Node3D = r.pair
		var lead := 5.0 + 2.2 * sin(joined * 0.95 - i * 2.1)
		var target := minf(player_s + lead, track.get_baked_length() - 37.0 - i * 4.0)
		var speed := clampf((target - r.s) * 1.6 + 10.0, 0.0, 15.0)
		r.speed = move_toward(r.speed, speed, dt * 9.0)
		r.s += r.speed * dt
		var next := _point(r.s, LANES[i])
		var move := next - pair.position
		if move.length_squared() > 0.000001:
			pair.rotation.y = atan2(move.x, move.z)
		pair.position = next
		pair.visible = true
		Gait.drive(r.anim, move.length() / maxf(dt, 0.0001))
		r.seat.run = smoothstep(2.0, 8.0, r.speed)


## Guard scans have a gun baked across their chests. Trim its projecting
## geometry in bind space on private surfaces, before the riding pose.
func _dress(man: Ep2TownFolk, i: int) -> void:
	for mi in man.model.find_children("*", "MeshInstance3D", true, false):
		var source: Mesh = mi.mesh
		if source == null or source.get_aabb().size.y < 1.4:
			continue
		var arrays := source.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors := PackedColorArray()
		var keep := PackedByteArray()
		for v in vertices:
			var trim := (i == 0 and v.z > 0.115 and v.y < 1.35) or (i == 1 and v.z > 0.09 and v.y > 1.09)
			keep.append(0 if trim else 1)
			var shade := Color.WHITE
			if v.y > 1.665 and i != 1:
				shade = Color(0.055, 0.05, 0.045)
			elif v.y < 1.47:
				shade = [Color(0.45, 0.42, 0.39), Color(0.32, 0.36, 0.45), Color(0.28, 0.23, 0.22)][i]
			colors.append(shade)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var clean := PackedInt32Array()
		for j in range(0, indices.size(), 3):
			if keep[indices[j]] and keep[indices[j+1]] and keep[indices[j+2]]:
				clean.append(indices[j])
				clean.append(indices[j+1])
				clean.append(indices[j+2])
		arrays[Mesh.ARRAY_INDEX] = clean
		arrays[Mesh.ARRAY_COLOR] = colors
		var body := ArrayMesh.new()
		body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := source.surface_get_material(0).duplicate() as BaseMaterial3D
		mat.vertex_color_use_as_albedo = true
		body.surface_set_material(0, mat)
		mi.mesh = body


func _hat(pair: Node3D) -> Node3D:
	var hat := Node3D.new()
	pair.add_child(hat)
	for spec in [[0.22, 0.22, 0.014, 0.0], [0.105, 0.137, 0.135, 0.07], [0.133, 0.137, 0.024, 0.022]]:
		var part := MeshInstance3D.new()
		var felt := CylinderMesh.new()
		felt.top_radius = spec[0]
		felt.bottom_radius = spec[1]
		felt.height = spec[2]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("684527") if spec[3] == 0.022 else Color("171619")
		felt.material = mat
		part.mesh = felt
		part.scale.z = 1.12
		part.position.y = spec[3]
		hat.add_child(part)
	return hat
