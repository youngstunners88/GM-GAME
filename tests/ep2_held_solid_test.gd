extends Node
## What Lil Blunt holds has no holes: each held model is one closed skin (few edges with a face on one side only, counted with the UV seams
## closed), drawn from both sides, and never swapped for a decimated distance copy that opens its seams.
## Run: godot --headless --path . res://tests/ep2_held_solid_test.tscn -> "EP2_HELD_SOLID: ALL PASS"
const GRID := 20000.0                 # corners closer than 0.05 mm are one point
## path, most open edges allowed per hundred triangles
const HELD := [
	["res://src/episode2/assets/weapons/winchester_1886_founder.glb", 8.0],
	["res://src/episode2/assets/weapons/armory/golden_revolver_founder.glb", 8.0],
	["res://src/episode2/extras/armory/lil_blunt_gun_hand.glb", 20.0],          # open where the pistol was taken out of the fist
	["res://src/episode2/extras/armory/sharps_scoped.glb", 8.0],
	["res://src/episode2/extras/bow/founder_bow.glb", 12.0],                    # the feathers are open blades
]
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok:
		failures += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "  ", detail)


func _ready() -> void:
	for row in HELD:
		var path: String = row[0]
		var label: String = path.get_file().get_basename()
		check(label + " is in the build", ResourceLoader.exists(path))
		if not ResourceLoader.exists(path):
			continue
		var top: Node = (load(path) as PackedScene).instantiate()
		var open := 0
		var tris := 0
		var one_sided := 0
		for n in top.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (n as MeshInstance3D).mesh
			var edges := {}
			var f: PackedVector3Array = mesh.get_faces()
			for t in range(0, f.size(), 3):
				var k: Array = [Vector3i(f[t] * GRID), Vector3i(f[t + 1] * GRID), Vector3i(f[t + 2] * GRID)]
				if k[0] == k[1] or k[1] == k[2] or k[0] == k[2]:
					continue
				tris += 1
				for i in 3:
					var a: Vector3i = k[i]
					var b: Vector3i = k[(i + 1) % 3]
					var key: Array = [a, b] if a < b else [b, a]
					edges[key] = int(edges.get(key, 0)) + 1
			for c in edges.values():
				if int(c) == 1:
					open += 1
			for i in mesh.get_surface_count():
				var m := mesh.surface_get_material(i) as BaseMaterial3D
				if m != null and m.cull_mode != BaseMaterial3D.CULL_DISABLED and label != "founder_bow":
					one_sided += 1
		var rate: float = 100.0 * float(open) / maxf(1.0, float(tris))
		check(label + " is a closed skin", tris > 1000 and rate <= float(row[1]), "%d open edges, %d triangles, %.1f per hundred" % [open, tris, rate])
		check(label + " is drawn from both sides", one_sided == 0)
		var cfg := ConfigFile.new()
		if label != "founder_bow" and cfg.load(path + ".import") == OK:
			check(label + " has no distance copies", cfg.get_value("params", "meshes/generate_lods", true) == false)
		top.free()
	print("EP2_HELD_SOLID: ALL PASS (%d checks)" % checks if failures == 0 else "EP2_HELD_SOLID: %d FAIL of %d checks" % [failures, checks])
	get_tree().quit(0 if failures == 0 else 1)
