extends Node
## The road to the auction as a carriage road to a prestigious place: no boxes in the open ground, whitewashed kerbs, lamp-lined
## approach, the lake's hill and the desert's mesas standing clear beside it; two small shade trees over the claim wagon's certificate men; the men's open hand
## when they ask for papers; Lil Blunt's certificate held up at the wagon and at the hall door, the rifle lowered meanwhile.
## Headless: tests plain meshes, counts and placement functions, never MultiMesh instance transforms (the dummy renderer has none).
##   godot --headless --path . res://tests/ep2_road_prestige_test.tscn      ->  EP2_ROAD_PRESTIGE: N checks, 0 FAIL
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
var checks: int = 0
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("EP2_ROAD_PRESTIGE gate")
	Ep2Extras.start(self)
	var road: AuctionRoadChamber = ROAD.instantiate() as AuctionRoadChamber
	add_child(road)
	road.set_physics_process(false)
	road.setup(0, [], 0)
	road.set_process(false)
	await get_tree().process_frame
	_dressing(road)
	_mountains(road)
	_trees(road)
	await _claim(road)
	_door(road)
	_nothing_beside_the_paper(road)
	print("EP2_ROAD_PRESTIGE: %d checks, %d FAIL" % [checks, failures])
	if failures == 0:
		print("ALL PASS")
	get_tree().quit(1 if failures > 0 else 0)


func _sd(road: AuctionRoadChamber, p: Vector3) -> Vector2:
	return Vector2(road.road_s(p), p.dot(Vector3(cos(AuctionRoadChamber.ROAD_YAW), 0.0, -sin(AuctionRoadChamber.ROAD_YAW))))


func _dressing(road: AuctionRoadChamber) -> void:
	var vis: Node3D = road.get("_visuals")
	var boxes: int = 0
	for c in vis.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is BoxMesh:
			boxes += 1
	check("no blocks lying about the open ground (the field stones are rounded)", boxes == 0, "%d box meshes" % boxes)
	var field := vis.get_node_or_null("FieldStones") as MultiMeshInstance3D
	check("the field stones are one rounded multimesh", field != null and field.multimesh.mesh is SphereMesh and field.multimesh.instance_count > 20,
		str(field.multimesh.instance_count) if field != null else "missing")
	var kerb := vis.get_node_or_null("KerbStones") as MultiMeshInstance3D
	var want: int = int((AuctionRoadChamber.ARRIVE_S - 10.0) / AuctionRoadChamber.KERB_EVERY * 2.0 * 0.8)
	check("whitewashed kerb stones line both edges of the carriage way", kerb != null and kerb.multimesh.instance_count >= want,
		"%d (want >= %d)" % [kerb.multimesh.instance_count if kerb != null else 0, want])
	var lamps: Array = vis.get_node("RoadLamps").find_children("LampPost*", "MeshInstance3D", true, false) if vis.has_node("RoadLamps") else []
	var placed: bool = lamps.size() >= 8
	for l in lamps:
		var sd: Vector2 = _sd(road, (l as Node3D).global_position)
		placed = placed and absf(absf(sd.y) - AuctionRoadChamber.LAMP_D) < 0.05 and sd.x >= AuctionRoadChamber.LAMP_FROM_S - 0.1 \
			and sd.x <= AuctionRoadChamber.ARRIVE_S
	check("lamp posts line the last stretch to the gate, both sides, just off the kerb", placed, "%d posts" % lamps.size())
	check("milestones stand at the roadside", vis.find_children("Milestone*", "MeshInstance3D", false, false).size() == 4)


func _mountains(road: AuctionRoadChamber) -> void:
	var far: Array = []
	for mi in (road.get("_visuals") as Node3D).find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh != null and m.mesh.get_aabb().size.y > 60.0:
			far.append(m.name)
	check("the road room adds no mountain of its own: only the lake's hill and the desert's mesas stand there", far.is_empty(), str(far))
	# the lake's hill west of the water, along its high ground: crests and gullies, not one smooth mound
	var turns: int = 0
	var low: float = INF
	var top: float = -INF
	var last: float = Ep2LakeLandform.terrain_height(-100.0, 0.0)
	var from: float = last
	var up: bool = true
	for z in range(0, 201, 2):
		var h: float = Ep2LakeLandform.terrain_height(-100.0, float(z))
		top = maxf(top, h)
		low = minf(low, h)
		if (h > last) != up:
			if absf(last - from) >= 2.5:
				turns += 1
				from = last
			up = h > last
		last = h
	check("the lake's hill has crests and gullies (%d turns of 2.5 m or more, %.0f-%.0f m high)" % [turns, low, top], turns >= 4 and top > 35.0)
	var flat: bool = true
	for ridge in [0.0, 2.0, 4.0]:
		flat = flat and is_equal_approx(Ep2LakeLandform._crags(-40.0, 30.0, ridge), 1.0)
	check("the low ground he walks at the lake keeps its shape", flat)
	var env := Environment.new()
	env.fog_density = 0.0031
	env.fog_light_color = Color(0.2, 0.4, 0.6)
	Ep2GoldTown.mesa_air(env, 1.0)
	var mat: ShaderMaterial = Ep2GoldTown.mesa_mat()
	check("the mesas carry their own thin haze, so the fog does not fade them out", mat.shader.code.contains("fog_disabled")
		and is_equal_approx(float(mat.get_shader_parameter("air_density")), 0.0031) and float(mat.get_shader_parameter("clarity")) == 1.0)
	road.set("_light_s", -999.0)
	road.call("_tick_light", 200.0)
	check("the road's light keeps the mesas' haze in step with its fog",
		is_equal_approx(float(mat.get_shader_parameter("air_density")), (road.get("_env") as Environment).fog_density))


func _trees(road: AuctionRoadChamber) -> void:
	var trees: Array = road.shade_trees
	if not Ep2Extras.has(Ep2AuctionHouse.OAK):
		check("the oak builder is in the build (streamed pack)", false)
		return
	check("two shade trees at the claim wagon", trees.size() == 2, str(trees.size()))
	if trees.size() != 2:
		return
	var men: Array = [road.at(AuctionRoadChamber.CLAIM_S - 2.6, -2.2), road.at(AuctionRoadChamber.CLAIM_S + 0.5, AuctionRoadChamber.OFFICER_D)]
	for i in 2:
		var t: Node3D = trees[i]
		var man: Vector3 = men[i]
		var reach: float = float(t.get("canopy_radius")) if float(t.get("canopy_radius")) > 0.0 else 9.4 * AuctionRoadChamber.SHADE_TREE_SIZE
		var flat: float = Vector2(t.global_position.x - man.x, t.global_position.z - man.z).length()
		var sd_t: Vector2 = _sd(road, t.global_position)
		var sd_m: Vector2 = _sd(road, man)
		check("shade tree %d stands over its certificate man (he is under the crown), on his side, off the carriage way" % i,
			flat < reach - 0.3 and signf(sd_t.y) == signf(sd_m.y) and absf(sd_t.y) > AuctionRoadChamber.ROAD_HALF + 1.5,
			"%.1f m from him, crown reach %.1f m, d %.1f" % [flat, reach, sd_t.y])
		var h: float = float(t.get("height"))
		check("shade tree %d is small: a sign of standing, not a landmark (5-10 m tall)" % i, h > 5.0 and h < 10.0, "%.1f m" % h)
		check("shade tree %d bears no apples (an ornamental tree, not the grounds' orchard oaks)" % i, (t.get("apples") as Array).is_empty())
		check("shade tree %d sits in a dressed stone bed" % i, t.get_node_or_null("Bed") != null)
		var spot: Vector2 = Vector2(float(AuctionRoadChamber.SHADE_TREES[i][0]), float(AuctionRoadChamber.SHADE_TREES[i][1]))
		var pushed: Vector2 = road._tree_push(spot.x + 0.2, spot.y + 0.1)
		check("shade tree %d is solid: the horse is kept off its trunk and bed" % i, pushed.distance_to(spot) >= 1.25 + AuctionRoadChamber.SHADE_TRUNK_PAD - 0.01)
		var clear: float = INF
		var m: float = 0.0
		while m <= road.cart_path_length():
			var pose: Array = road.cart_pose(m)
			var mid: Vector3 = (pose[0] as Vector3) + (pose[1] as Vector3) * AuctionRoadChamber.CART_MID_Z
			clear = minf(clear, Vector2(mid.x - t.global_position.x, mid.z - t.global_position.z).length())
			m += 0.25
		check("shade tree %d is clear of the claim cart's pull-out" % i, clear > AuctionRoadChamber.CART_HALF.x + 1.4, "%.1f m" % clear)


func _claim(road: AuctionRoadChamber) -> void:
	for i in 8:
		road.call("_build_people")
	var clerk: Ep2TownFolk = road.get("_clerk")
	var officer: Ep2TownFolk = road.get("_claimant")
	check("both certificate men are built", clerk != null and officer != null)
	if clerk == null or officer == null:
		return
	for f in [clerk, officer]:
		var sks: Array = (f as Node).find_children("*", "Skeleton3D", true, false)
		check("%s has a right arm to hold out" % (f as Node).name, not sks.is_empty() and Ep2AskHand.find_arm(sks[0]).size() == 3)
	var cert: Ep2CertificateShow = road.cert
	check("his certificate rides on the first-person camera", cert != null and cert.get_parent() == road.get("_camera"))
	check("the certificate is the drawn licence to bid, in the streamed pack", Ep2Extras.has(Ep2CertificateShow.TEXTURE)
		and Ep2CertificateShow.TEXTURE.begins_with("res://src/episode2/extras/"))
	_weapon_hand(cert)
	road.set("_player_pos", road.at(AuctionRoadChamber.CLAIM_S - 5.0))
	road.call("_advance_to", AuctionRoadChamber.Beat.CLAIM)
	check("the rifle is up before anyone asks", not road._viewmodel_lowered())
	check("he can show his papers at the wagon", road.start_rig())
	check("line 1: the clerk asks with his open hand out", road.asking(clerk.name))
	check("the rifle goes down for the papers talk", road._viewmodel_lowered())
	road.call("_next_claim_line")
	check("line 2: Lil Blunt holds his certificate up to them", cert != null and cert.is_out())
	for i in 40:
		cert.step(0.05)
	check("it comes all the way up, readable", cert.is_held(), "amount %.2f" % cert.amount)
	road.call("_next_claim_line")
	check("line 3: the officer reaches for it too, while the certificate is still up", road.asking(officer.name) and cert.is_out())
	road.call("_next_claim_line")
	road.call("_next_claim_line")
	for i in 200:
		cert.step(0.05)
	check("once they wave him on the certificate is put away and the rifle comes back", not cert.is_out() and not road._viewmodel_lowered())


## The hand on the paper is the hand on his guns: same source glove (a grip may bend it), same material resource, same size, same light layer, no stand-in parts.
func _weapon_hand(cert: Ep2CertificateShow) -> void:
	var rifle: Node3D = Ep2ArmoryGunView.make(Ep2ArmoryState.BUFF)
	var on_gun: Node3D = rifle.find_child("GunHandLeft", true, false) as Node3D
	var on_paper: Node3D = cert.find_child("GunHandLeft", true, false) as Node3D
	check("the certificate is held by his weapon hand", on_paper != null and on_gun != null)
	if on_paper == null or on_gun == null:
		rifle.free()
		return
	var same: bool = true
	var parts: Array = []
	for root in [on_gun, on_paper]:
		var row: Dictionary = {}
		for n in (root as Node).find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			row[str(mi.name)] = [mi.mesh.surface_get_material(0), mi.material_override, mi.get_surface_override_material(0)]
			if mi.name != &"ForearmSkin":
				var source: Mesh = mi.get_meta("glove", mi.mesh)
				row[str(mi.name)].append(source.get_meta("glove", source))
		parts.append(row)
	same = parts[0] == parts[1]
	check("...the same glove mesh, bracer and forearm skin, nothing re-tinted", same, str(parts[1].keys()))
	check("...at the size it is on the long guns", is_equal_approx(on_paper.scale.x, on_gun.scale.x * Ep2Viewmodel.VM_SCALE * float(rifle.get_meta("vm_scale", 1.0))), "%.3f" % on_paper.scale.x)
	var lit: bool = true
	var meshes: Array = cert.find_children("*", "MeshInstance3D", true, false)
	for n in meshes:
		if n.name != &"Certificate":
			lit = lit and (n as MeshInstance3D).layers & Ep2Viewmodel.VM_LIGHT_LAYER != 0
	check("...in the same key light", lit)
	check("...and no other hand parts on the paper", meshes.size() == parts[1].size() + 1, "%d meshes" % meshes.size())
	rifle.free()


func _door(road: AuctionRoadChamber) -> void:
	var house: Ep2AuctionHouse = road.house()
	check("the hall's doorman says when he asks for the licence", house != null and house.has_signal("door_asked"))
	if house == null:
		return
	check("the road room answers the doorman", house.door_asked.is_connected(road._on_door_asked))
	house.door_asked.emit(3.0)
	check("at the door the certificate comes out", road.cert != null and road.cert.is_out() and road._viewmodel_lowered())
	var src: String = FileAccess.get_file_as_string("res://src/episode2/chamber/ep2_auction_house.gd")
	check("the doorman's own hand goes out, palm up, as he asks", src.contains("door_hand.ask(") and src.contains("door_asked.emit("))


## With each weapon he can own: once it is down, none of it is drawn beside the certificate, the key light on his hand and paper is the one he
## shoots by, and the same weapon is back where it was carried when the paper is away.
func _nothing_beside_the_paper(road: AuctionRoadChamber) -> void:
	var vm: Ep2Viewmodel = road.get_viewmodel()
	road.set("_player_pos", road.at(300.0))
	for id in Ep2ArmoryState.IDS: road.armory.acquire(id)
	for id in Ep2ArmoryState.IDS + [Ep2ArmoryState.PICK]:
		road.call("_ensure_cert")
		road.select_weapon(id)
		_step(road, 1.0)
		var up: bool = road.armory.equipped == id and vm.rifle.is_visible_in_tree()
		var carried: Vector3 = vm.rifle.position
		var light: float = vm.key_energy()
		road.cert.show_for(2.0)
		_step(road, 0.6)
		var drawn: int = 0
		for i in 90:
			_step(road, 1.0 / 60.0)
			if vm.rifle.is_visible_in_tree(): drawn += 1
		check("%s: it is not drawn while he holds the certificate up" % id, up and road.cert.is_out() and drawn == 0, "%d of 90 frames" % drawn)
		check("...and the light on his hand is unchanged", light > 0.0 and is_equal_approx(vm.key_energy(), light), "%.3f, was %.3f" % [vm.key_energy(), light])
		_step(road, 2.0)
		check("...and it is back in his hand after", not road.cert.is_out() and vm.rifle.is_visible_in_tree() and vm.rifle.position.distance_to(carried) < 0.02,
			"%.3f m from its carry" % vm.rifle.position.distance_to(carried))


func _step(road: AuctionRoadChamber, seconds: float) -> void:
	for i in roundi(seconds * 60.0): road.step(1.0 / 60.0)
