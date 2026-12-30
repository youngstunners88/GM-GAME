extends Node
## Two things he sees from the street. The pickaxe is not a gun: with it in his hands the HUD draws no rounds, reserve, pips or reload
## prompt, and each gun gets its own back. And the auction house stands on the town's skyline where the auction road builds it, with no
## mesa in front, and is never drawn twice. Run headless.

var checks := 0
var failures := 0


func check(what: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failures += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", what, detail])


func _ready() -> void:
	await _pickaxe()
	await _skyline()
	print("EP2_PICKAXE_AND_SKYLINE: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _drawn(hud: Control) -> Array:
	hud.drawn_texts.clear()
	hud.queue_redraw()
	for i in 3: await get_tree().process_frame
	return hud.drawn_texts.duplicate()


func _pickaxe() -> void:
	var hud: Control = load("res://src/episode2/chamber/ep2_fps_hud.gd").new()
	hud.size = Vector2(1280, 720)
	add_child(hud)
	hud.armory = Ep2ArmoryState.post_hideout()
	hud.armory.equipped = Ep2ArmoryState.WIN
	hud.set_ammo(4, 24, 4)
	var gun: Array = await _drawn(hud)
	check("the rifle shows its rounds and its reserve", "4" in gun and " / 24" in gun, str(gun))
	hud.armory.equipped = Ep2ArmoryState.PICK
	var pick: Array = await _drawn(hud)
	check("the pickaxe shows no rounds and no reserve", not ("4" in pick) and not (" / 24" in pick), str(pick))
	hud.set_ammo(0, 24, 4)
	pick = await _drawn(hud)
	check("the pickaxe never asks for a reload, even over an empty gun", not ("0" in pick) and not ("RELOAD  [R]" in pick), str(pick))
	check("the weapon picker still opens with the pickaxe out", hud.show_ammo and not hud.shows_rounds())
	hud.armory.equipped = Ep2ArmoryState.WIN
	hud.set_ammo(3, 20, 4)
	gun = await _drawn(hud)
	check("back to the rifle: its own numbers, none left over", "3" in gun and " / 20" in gun and not (" / 24" in gun), str(gun))
	hud.queue_free()


func _skyline() -> void:
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(town)
	town.armory = Ep2ArmoryState.post_hideout()
	town.setup()
	town.set_physics_process(false)
	var far: Node3D = null
	for i in 200:
		far = town._visuals.get_node_or_null(Ep2AuctionFar.NAME)
		if far != null and far.has_node("AuctionHouse"): break
		await get_tree().process_frame
	check("the town has the auction house on its skyline", far != null and far.has_node("AuctionHouse") and far.is_visible_in_tree())
	if far == null: return
	var road := AuctionRoadChamber.new()
	var true_place: Vector3 = AuctionRoadChamber.to_trail(road.at(AuctionRoadChamber.PORCH_S)) + Ep2LakeRoad.ORIGIN
	road.free()
	var stands: Vector3 = town._visuals.to_local((far.get_node("AuctionHouse") as Node3D).global_position)
	check("it stands where the auction road ends, on the map's own spot", stands.distance_to(true_place) < 0.05, "%s, %s" % [str(stands), str(true_place)])
	var box: AABB = (Ep2GoldTown.desert_meshes()[1] as Mesh).get_aabb()
	var view: Array = [Ep2GoldTown._dense([Ep2GoldTown.VIEW_FROM, Vector2(true_place.x, true_place.z)])]
	var hidden: int = Ep2GoldTown.mesa_transforms(box).filter(func(xf: Transform3D) -> bool: return Ep2GoldTown.mesa_road_hit(xf, box, view, 12.0).x != INF).size()
	check("no mesa stands between the town and the auction house", hidden == 0, str(hidden))
	var trail := LakeTrailChamber.new()
	add_child(trail)
	trail.set_physics_process(false)
	town._visuals.reparent(trail, false)
	check("lent to the trail, which draws the grounds itself, the town's copy is hidden", not far.visible)
	town._visuals.reparent(town, false)
	check("home again it is seen again", far.visible)
	trail.queue_free()
	town.queue_free()
	await get_tree().process_frame
