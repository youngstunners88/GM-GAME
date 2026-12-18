extends Node
## ONE HORSE (founder 2026-12-09, FIX THE SHIT 2 G7). Skill: ep2-one-horse-one-world.
##   "when lil Blunt selects a horse it switches with another!!! I want him to select a horse and fucking ride it mounting it ... its just
##   mount. And when he mounts the fucking horse changes to a brown horse"
## Causes found: (1) choosing a horse led it to the rail and walked the rail horse into its spot - the swap; (2) the lake trail is prebuilt
## while he is still in town (from GEARED on), so its horse was coated from Ep2HorseCoat.ridden's default "brown" and its copy of Dude's yard
## hid the default rail horse - and nothing applied his pick when the hand-off arrived. Every coat but brown turned brown on the mount.
## This gate drives the real production order: the town, the trail PREBUILT with no hand-off, then activated with the town's own hand-off.
## Run: godot --headless --path . res://tests/ep2_one_horse_one_world_test.tscn  -> "EP2_ONE_HORSE: N checks, 0 FAIL"
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const TRAIL := preload("res://src/episode2/chamber/lake_trail.tscn")

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


## Edges used by exactly one triangle, with vertices welded by position (the glTF split at UV seams is not a hole). -1 if no mesh.
func _open_edges(scene: PackedScene) -> int:
	if scene == null:
		return -1
	var root: Node = scene.instantiate()
	var uses: Dictionary = {}
	var found: bool = false
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m == null or m.get_surface_count() == 0 or str(mi.name).to_lower().contains("ico"):
			continue
		found = true
		for s in m.get_surface_count():
			var arr: Array = m.surface_get_arrays(s)
			var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var key := func(i: int) -> Vector3i: return Vector3i((pos[i] * 10000.0).round())
			for t in range(0, idx.size(), 3):
				for e in 3:
					var a: Vector3i = key.call(idx[t + e])
					var b: Vector3i = key.call(idx[t + (e + 1) % 3])
					if a == b:
						continue
					var k: String = str(a) + str(b) if str(a) < str(b) else str(b) + str(a)
					uses[k] = int(uses.get(k, 0)) + 1
	root.free()
	if not found:
		return -1
	var n: int = 0
	for k in uses:
		if int(uses[k]) == 1:
			n += 1
	return n


func _ready() -> void:
	print("-- EP2 ONE HORSE")
	var town: GoldTownChamber = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	await get_tree().process_frame
	var yard: Ep2StableYard = town._stable_yard
	var coats: Array = yard.horses.map(func(h: Node3D) -> String: return Ep2HorseCoat.coat_of(h))
	# every for-sale horse, each coat: walk up, mount, and the trail (prebuilt first) carries THAT horse
	var tried: Dictionary = {}
	for i in range(1, yard.horses.size()):
		var coat: String = str(coats[i])
		if tried.has(coat) or coat == "brown":
			continue
		tried[coat] = true
		await _mount_and_ride(town, yard, i, coat)
	check("every non-brown coat in the yard was ridden off (white, black, palomino)", tried.size() >= 3, str(tried.keys()))
	# FIX THE SHIT 6 L10 (founder images 2026-12-17): the first-person horse's head and neck were torn white shards. The game horse had been
	# decimated with its UV seams unwelded: 7,668 open edges, the ground showing through the neck. Welded by position it must be closed.
	var open_edges: int = _open_edges(load(LogansLakeChamber.HORSE_MODEL) as PackedScene)
	check("the ridden horse's mesh is closed: no open edges for the ground to show through its neck (was 7,668)", open_edges >= 0 and open_edges <= 8,
		"%d open edges" % open_edges)
	town.queue_free()
	await get_tree().process_frame
	print("EP2_ONE_HORSE: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _mount_and_ride(town: GoldTownChamber, yard: Ep2StableYard, i: int, coat: String) -> void:
	Ep2HorseCoat.ridden = "brown"                                       # a fresh run: nothing ridden yet
	var spots: Array = yard.horses.map(func(h: Node3D) -> Vector3: return h.position)
	var at_horse: Vector3 = Ep2ShotLine.relative(yard.horses[i], town).origin
	# the trail is prebuilt while he is still in town: no hand-off yet
	var trail: LakeTrailChamber = TRAIL.instantiate() as LakeTrailChamber
	trail.prebuild_begin(true)
	trail.prebuild_finish()
	# he walks up to horse i (bought, GEARED) and presses E
	town._beat = GoldTownChamber.Beat.GEARED
	town._horse_bought = true
	town._depart_mounted = false
	town._world_revisit = false
	town._mounted_transport = false
	town._show_active = false
	town._resolved = false                                              # the previous ride resolved this room: a fresh mount
	town._running = true
	town._player_pos = Ep2ShotLine.relative(yard.horses[i], town).origin + Vector3(1.2, 0.0, 0.0)
	check("[%s] beside horse %d the verb is mount (no choose step)" % [coat, i], town.can_mount_departure() and yard.mount_candidate(town._player_pos) == i)
	var mounted: bool = town.start_rig()
	check("[%s] E mounts it" % coat, mounted and town._depart_mounted)
	for k in 45:
		town.step(1.0 / 30.0)
		yard.step(1.0 / 30.0, town._player_pos)
	var moved: int = 0
	for j in yard.horses.size():
		if j != 4 and yard.horses[j].position.distance_to(spots[j]) > 0.05:   # 4 is the paddock walker (its own beat)
			moved += 1
	check("[%s] he swings up where the horse stands: no horse is led, none takes its place" % coat, moved == 0
		and Vector2(town._player_pos.x, town._player_pos.z).distance_to(Vector2(at_horse.x, at_horse.z)) < 0.6,
		"moved %d, at %s" % [moved, str(town._player_pos)])
	# the town's own hand-off, as _resolve builds it on Beat.DONE
	var handoff: Dictionary = {"horse": true, "horse_coat": yard.chosen_coat(), "horse_index": yard.chosen_index(), "mount_at": town._depart_to}
	check("[%s] the hand-off names that horse and its coat" % coat, int(handoff.horse_index) == i and str(handoff.horse_coat) == coat)
	trail.activate(self, handoff)
	await get_tree().process_frame
	check("[%s] the horse under him on the trail wears HIS coat (not brown)" % coat, Ep2HorseCoat.coat_of(trail._horse) == coat and Ep2HorseCoat.ridden == coat,
		"%s / ridden %s" % [Ep2HorseCoat.coat_of(trail._horse), Ep2HorseCoat.ridden])
	var copy: Ep2StableYard = trail._departure_yard
	if copy != null:
		var hidden: Array = []
		for j in copy.horses.size():
			if not copy.horses[j].visible:
				hidden.append(j)
		check("[%s] the trail's yard hides exactly the horse he rode off on (no second one in the paddock, no other missing)" % coat,
			hidden == [i], str(hidden))
	var start: Vector3 = (handoff.mount_at as Vector3) - GoldTownChamber.DEPART_HORSE
	check("[%s] the ride starts where he mounted (no jump to a rail)" % coat, Vector2(trail._player_pos.x, trail._player_pos.z).distance_to(Vector2(start.x, start.z)) < 0.1,
		"%s vs %s" % [str(trail._player_pos), str(start)])
	trail.queue_free()
	await get_tree().process_frame
