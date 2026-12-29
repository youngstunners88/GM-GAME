extends Node
## Gate for the ranch cow's grazing: her lips are down in the grass while she crops, she lifts her head to chew, her hooves stay put, and the
## skin of her neck and chest follows its bones smoothly.
##   Godot_v4.3 --headless --path . res://tests/ep2_cow_graze_test.tscn
const DT := 1.0 / 60.0
const IN_GRASS := 0.20                       # m: the pasture's blades stand higher than this
const STEP_MAX := 0.30                       # most the neck's hold on the skin may change along one mesh edge
var checks := 0
var failed := 0


func check(label: String, ok: bool, note: String = "") -> void:
	checks += 1
	if not ok:
		failed += 1
	print(("[PASS] " if ok else "[FAIL] ") + label + ("  (" + note + ")" if note != "" else ""))


func _ready() -> void:
	var cow: Node3D = (load(Ep2UfoAbduction.cow_model()) as PackedScene).instantiate()
	add_child(cow)
	var rig := Ep2CowRig.attach(cow, 0.0)
	_grazes(rig)
	_skin(cow, rig)
	print("%d checks, %d failed" % [checks, failed])
	print("COW GRAZE: %s" % ("ALL PASS" if failed == 0 else "%d FAIL" % failed))
	get_tree().quit(1 if failed > 0 else 0)


func _grazes(rig: Ep2CowRig) -> void:
	var down := 0
	var n := 0
	var low := INF
	var high := -INF
	var hoof0: Vector3 = Vector3.ZERO
	var slid := 0.0
	for i in int(Ep2CowRig.GRAZE_CYCLE * 2.0 / DT):
		rig.graze(i * DT)
		rig.commit(DT, true)
		if i * DT < 2.0:
			hoof0 = rig.hoof_at("BL")
			continue
		var h: float = rig.muzzle_height()
		n += 1
		down += int(h < IN_GRASS)
		low = minf(low, h)
		high = maxf(high, h)
		slid = maxf(slid, rig.hoof_at("BL").distance_to(hoof0))
	check("her lips are in the grass for most of the time she grazes", down > n * 0.5, "%d%% of the time, lowest %.2f m" % [down * 100 / n, low])
	check("...and never under the ground", low > 0.0, "%.2f m" % low)
	check("she lifts her head to chew and look round", high > 0.6, "%.2f m" % high)
	check("her standing hoof does not slide", slid < 0.05, "%.3f m" % slid)


func _skin(cow: Node3D, rig: Ep2CowRig) -> void:
	var sk: Skeleton3D = rig.skeleton
	var worst := 0.0
	var edges := 0
	for mi: MeshInstance3D in cow.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null:
			continue
		var fore := {}
		for b in mi.skin.get_bind_count():
			var id: int = mi.skin.get_bind_bone(b)
			if id < 0:
				id = sk.find_bone(mi.skin.get_bind_name(b))
			while id >= 0 and sk.get_bone_name(id) != "Neck":
				id = sk.get_bone_parent(id)
			if id >= 0:
				fore[b] = true
		for s in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(s)
			var count: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var per: int = a[Mesh.ARRAY_BONES].size() / count
			var hold := PackedFloat32Array()
			hold.resize(count)
			for v in count:
				for k in per:
					if fore.has(a[Mesh.ARRAY_BONES][v * per + k]):
						hold[v] += a[Mesh.ARRAY_WEIGHTS][v * per + k]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, ix.size(), 3):
				for e in 3:
					edges += 1
					worst = maxf(worst, absf(hold[ix[t + e]] - hold[ix[t + (e + 1) % 3]]))
	check("the skin of her neck and chest follows its bones with no tear", edges > 1000 and worst < STEP_MAX, "worst step %.2f" % worst)
	check("her neck bends along its length, not at one joint", sk.find_bone("Neck2") >= 0)
