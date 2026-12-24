extends Node
## Details of the weapons in Lil Blunt's hands that a glance misses.
## Thompson: both wrists wear his own glove's studded bracer, closed all the way round, its leaf medallion turned to his eye.
## Run: godot --headless --path . res://tests/ep2_weapon_details_test.tscn -> "EP2_WEAPON_DETAILS: ALL PASS"
var failures: int = 0
var checks: int = 0
var _cam: Camera3D
var _vm: Ep2Viewmodel
var _st: Ep2ArmoryState


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok:
		failures += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "  ", detail)


func _run(seconds: float) -> void:
	for i in int(seconds * 60.0):
		_vm.step(1.0 / 60.0, false, false, 0.0)


func _take(id: String) -> void:
	_vm.set_aim(false)
	_st.acquire(id)
	if _st.firearm(id) != null:
		_st.firearm(id).reserve = 20
	_st.select(id)
	_run(1.0)


func _ready() -> void:
	_cam = Camera3D.new()
	add_child(_cam)
	_vm = Ep2Viewmodel.new()
	add_child(_vm)
	_st = Ep2ArmoryState.post_hideout()
	_vm.bind_armory(_st)
	_vm.attach(_cam)
	_bracers()
	print("EP2_WEAPON_DETAILS: ALL PASS (%d checks)" % checks if failures == 0 else "EP2_WEAPON_DETAILS: %d FAILED of %d" % [failures, checks])
	get_tree().quit(1 if failures > 0 else 0)


## The points of a mesh's drawn faces in `to`'s frame.
func _points(mi: MeshInstance3D, to: Node3D) -> PackedVector3Array:
	return (to.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_faces()


# --- the Thompson's bracers ---------------------------------------------------------------------------------------------------

func _bracers() -> void:
	_take(Ep2ArmoryState.BUFF)
	var sharps := _vm.rifle.get_node("Hands/GunHand").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var his: Material = sharps.get_active_material(0)
	_take(Ep2ArmoryState.TOMMY)
	var worn: Array = _vm.rifle.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool:
		return m.mesh != null and m.mesh.get_surface_count() == 1 and m.get_active_material(0) == his)
	check("Thompson: both wrists wear his own glove's bracer, colour and all", worn.size() == 2, "%d of 2" % worn.size())
	var foreign := 0
	for n in _vm.rifle.get_node("Gun").find_children("*", "MeshInstance3D", true, false):
		for s in (n as MeshInstance3D).mesh.get_surface_count():
			var m: Material = (n as MeshInstance3D).mesh.surface_get_material(s)
			var a: Array = (n as MeshInstance3D).mesh.surface_get_arrays(s)
			if m == null or Ep2LilBluntArms.is_glove(m):
				continue
			for i: int in a[Mesh.ARRAY_INDEX]:
				# inside the scan's own bracer, clear of the gun
				foreign += 1 if (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i].distance_to(Vector3(0.064, -0.180, 0.069)) < 0.075 else 0
	check("Thompson: nothing gold is left on the left wrist", foreign < 300, "%d gilded corners there" % foreign)
	var arms: Array = _vm.rifle.find_children("ForearmSkin*", "MeshInstance3D", true, false)
	for k in arms.size():
		var arm: MeshInstance3D = arms[k]
		var side: String = ["left", "right"][k]
		var on: MeshInstance3D = null
		for w: MeshInstance3D in worn:
			if on == null or _middle(w, arm).length() < _middle(on, arm).length():
				on = w
		if on == null:
			check("Thompson: the %s bracer goes all the way round" % side, false, "no bracer")
			continue
		var skin := _points(arm, arm)
		var around := {}
		var sunk := 0
		var leather := _points(on, arm)
		for p in leather:
			around[int((atan2(p.x, p.z) + PI) / TAU * 36.0) % 36] = true
		check("Thompson: the %s bracer goes all the way round" % side, around.size() == 36, "%d of 360 degrees" % (around.size() * 10))
		# at the mouth: the leather's inner edge against the skin inside it
		var far: float = -INF
		for p in leather:
			far = maxf(far, p.y)
		var inner := PackedFloat32Array()
		for p in leather:
			if p.y > far - 0.06:
				inner.append(Vector2(p.x, p.z).length())
		inner.sort()
		var wrist := PackedFloat32Array()
		for p in skin:
			if absf(p.y - far) < 0.02:
				wrist.append(Vector2(p.x, p.z).length())
		wrist.sort()
		var size: float = arm.transform.basis.get_scale().x * _vm.rifle.scale.x * 100.0
		var gap: float = (inner[int(inner.size() * 0.05)] - wrist[int(wrist.size() * 0.5)]) * size
		check("Thompson: the arm fills the %s bracer, no step and no hole" % side, absf(gap) < 0.6, "%.2f cm between them" % gap)
		var leaf: Vector3 = _medallion(on)
		var axis: Vector3 = arm.global_basis.y.normalized()
		var away: Vector3 = leaf - (arm.global_position + axis * (leaf - arm.global_position).dot(axis))
		var eye: Vector3 = _cam.global_position - leaf
		eye -= axis * eye.dot(axis)
		var turned: float = rad_to_deg(away.angle_to(eye))
		check("Thompson: the %s leaf medallion faces his eye" % side, turned < 35.0, "%.0f degrees off" % turned)


func _middle(mi: MeshInstance3D, to: Node3D) -> Vector3:
	return (to.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb().get_center()


## The middle of the brass leaf in the world: the glove picture's brass on the broad side of the bracer.
func _medallion(band: MeshInstance3D) -> Vector3:
	var a: Array = band.mesh.surface_get_arrays(0)
	var tex: Image = (band.get_active_material(0) as BaseMaterial3D).albedo_texture.get_image()
	if tex.is_compressed():
		tex.decompress()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var brass := PackedVector3Array()
	for i: int in a[Mesh.ARRAY_INDEX]:
		var c: Color = tex.get_pixelv(Vector2i(uv[i].posmod(1.0) * Vector2(tex.get_size() - Vector2i.ONE)))
		if c.r > 0.42 and c.r - c.b > 0.18:
			brass.append(v[i])
	# the leaf is where most brass lies within the medallion's own radius
	var best := Vector3.ZERO
	var most := 0
	for k in range(0, brass.size(), maxi(1, brass.size() / 120)):
		var sum := Vector3.ZERO
		var n := 0
		for p in brass:
			if p.distance_to(brass[k]) < 0.05:
				sum += p
				n += 1
		if n > most:
			most = n
			best = sum / n
	return band.global_transform * best
