extends Node
## The golden Bitcoin coat: off until Renegade hands it over after the heist film, on from then on, in every view, room, save and body.
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const SESSION := preload("res://src/episode2/session/ep2_session_root.tscn")
const DT := 1.0 / 30.0
const VIEWS := [Ep2ArmoryState.WIN, Ep2ArmoryState.REM, Ep2ArmoryState.SHOT, Ep2ArmoryState.MP18, Ep2ArmoryState.TOMMY, Ep2ArmoryState.BORCH,
	Ep2ArmoryState.BUFF, Ep2ArmoryState.BOW, Ep2ArmoryState.PICK]
## A prompt mount waits no longer than this for the coat, seconds.
const MOUNT_WAIT := 3.5
var checks: int = 0
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	failures += 0 if ok else 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	print("-- EP2 GOLD COAT")
	_flag()
	_views()
	_loose_hands()
	_session()
	_body()
	await _handover()
	print("EP2_GOLD_COAT: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


## The story's fact: a new game without it, kept by the save, gone with a new one.
func _flag() -> void:
	var st := Ep2ArmoryState.post_hideout()
	check("a new story starts without the coat", not Ep2ArmoryState.new().gold_coat and not st.gold_coat)
	Ep2GoldCoat.follow(st)
	check("...and nobody wears it", not Ep2GoldCoat.worn)
	var told: Array = [0]
	st.changed.connect(func() -> void: told[0] += 1)
	st.put_on_gold_coat()
	st.put_on_gold_coat()
	check("once it is his he wears it, and the save hears of it once", st.gold_coat and Ep2GoldCoat.worn and told[0] == 1, str(told[0]))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(st.snapshot()))
	var back := Ep2ArmoryState.new()
	back.restore(saved)
	check("a save read back from disk keeps it", back.gold_coat)
	check("...a room's own copy too", st.detached_copy().gold_coat)
	saved.erase("gold_coat")
	back.restore(saved)
	check("a save from before the coat has none", not back.gold_coat)
	Ep2Playtest.grant(st, Ep2Playtest.AUCTION)
	check("a playtest jump to a room before the auction takes it off again", not st.gold_coat and not Ep2GoldCoat.worn)
	GameManager.personal_armory = {}


static func _arms(view: Node) -> Array:
	return view.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return n.is_in_group(Ep2GoldCoat.GROUP))


static func _sleeved(arm: Node) -> bool:
	var s := Ep2GoldCoat.sleeve_of(arm)
	return s != null and s.visible and s.mesh != null and s.mesh.get_surface_count() == 1 \
		and (s.get_active_material(0) as StandardMaterial3D).albedo_texture.resource_path == Ep2GoldCoat.CLOTH % "albedo" \
		and (arm.get_node(Ep2GoldCoat.SHIRT) as Node3D).visible


## The same pieces of every view but the coat's: where they are, their shape and what they are made of.
static func _print_of(view: Node) -> Array:
	var out: Array = []
	for n in view.find_children("*", "MeshInstance3D", true, false):
		if n.name == Ep2GoldCoat.SLEEVE or n.name == Ep2GoldCoat.SHIRT:
			continue
		out.append([view.get_path_to(n), n.transform, n.mesh, n.visible, n.material_override])
	return out


func _views() -> void:
	var st := Ep2ArmoryState.post_hideout()
	Ep2GoldCoat.follow(st)
	var cam := Camera3D.new()
	add_child(cam)
	var vm := Ep2Viewmodel.new()
	add_child(vm)
	vm.bind_armory(st)
	vm.attach(cam)
	for id in VIEWS:
		st.acquire(id)
		st.select(id)
		vm.step(DT, false, false, 0.0)
		var view: Node3D = vm.rifle
		var arms: Array = _arms(view)
		check("%s: his own green arm before the handover" % id, arms.size() > 0 and not arms.any(_sleeved), "%d arms" % arms.size())
	var was: Dictionary = {}
	for id in VIEWS:
		was[id] = _print_of(vm._weapon_views[id])
	st.put_on_gold_coat()
	for id in VIEWS:
		st.select(id)
		vm.step(DT, false, false, 0.0)
		var arms: Array = _arms(vm.rifle)
		check("%s: gold cloth and a shirt edge over every arm after it" % id, arms.size() > 0 and arms.all(_sleeved), "%d arms" % arms.size())
		var clear := true
		var low: bool = id in [Ep2ArmoryState.REM, Ep2ArmoryState.BORCH, Ep2ArmoryState.PICK]
		for arm in arms:
			var from: float = float(arm.get_meta("arm_cut").get("inside", Ep2LilBluntArms.ARM_INSIDE)) - (Ep2GoldCoat.LOW_CUFF if low else 0.0)
			clear = clear and Ep2GoldCoat.sleeve_of(arm).mesh.get_aabb().position.y > from and (arm.get_node(Ep2GoldCoat.SHIRT) as MeshInstance3D).mesh.get_aabb().position.y > from
		check("%s: ...all of it behind the bracer%s" % [id, "'s leaf" if low else ""], clear)
	check("gloves, bracers, weapons and arms are untouched by it", VIEWS.all(func(id: String) -> bool: return _same(was[id], _print_of(vm._weapon_views[id]))))
	for id in [Ep2ArmoryState.WIN, Ep2ArmoryState.PICK]:
		st.select(id)
		for i in 90: vm.step(DT, false, false, 0.0)
		var high: float = vm.rifle.position.y
		Ep2GoldCoat.wear(false)
		for i in 90: vm.step(DT, false, false, 0.0)
		check("%s: carried higher in the coat, so that its sleeve shows" % id, high > vm.rifle.position.y + 0.02, "%.3f m" % (high - vm.rifle.position.y))
		Ep2GoldCoat.wear(true)
	st.select(Ep2ArmoryState.WIN)
	vm.one_handed = true
	for i in 90: vm.step(DT, false, false, 0.0)
	check("in the saddle, the reins in his left hand, the rifle stays low", vm._coat_k == 0.0)
	vm.one_handed = false
	vm.set_aim(true)
	for i in 90: vm.step(DT, false, false, 0.0)
	var aimed: Vector3 = vm.rifle.position
	Ep2GoldCoat.wear(false)
	for i in 180: vm.step(DT, false, false, 0.0)
	check("aimed, the coat moves nothing", aimed.distance_to(vm.rifle.position) < 0.01, "%.4f m" % aimed.distance_to(vm.rifle.position))
	vm.set_aim(false)
	Ep2GoldCoat.wear(true)
	vm.set_world_shadows(false)
	var arm: Node = _arms(vm._weapon_views[Ep2ArmoryState.WIN])[0]
	check("the cloth takes the room's light as the arm does", (Ep2GoldCoat.sleeve_of(arm).get_active_material(0) as BaseMaterial3D).disable_receive_shadows)
	Ep2GoldCoat.follow(Ep2ArmoryState.post_hideout())
	check("another story without the coat: green in every view again", VIEWS.all(func(id: String) -> bool: return not _arms(vm._weapon_views[id]).any(_sleeved)))
	vm.free()
	cam.free()


static func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i][0] != b[i][0] or a[i][2] != b[i][2] or a[i][3] != b[i][3] and a[i][0] != b[i][0]:
			return false
	return true


## Hands with no gun: pushing, on the reins, holding his certificate up.
func _loose_hands() -> void:
	var st := Ep2ArmoryState.post_hideout()
	Ep2GoldCoat.follow(st)
	var push := Ep2PushArms.new()
	add_child(push)
	push.build()
	var hold := func() -> void:
		push.pose(Vector3(0, 1.6, 0), 0.0, [Vector3(0.3, 1.1, 0.7), Vector3(-0.3, 1.1, 0.7)], Vector3.RIGHT, true)
	hold.call()
	check("pushing: two green arms before", _arms(push).size() == 2 and not _arms(push).any(_sleeved))
	st.put_on_gold_coat()
	check("pushing: two gold sleeves after", _arms(push).all(_sleeved))
	var mesh: Mesh = Ep2GoldCoat.sleeve_of(_arms(push)[0]).mesh
	var goal: Vector3 = _arms(push)[0].get_meta("arm_cut")["goal"]
	var was: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	push.pose(Vector3(0, 1.6, 0), 0.0, [Vector3(0.3, 1.1, 0.35), Vector3(-0.3, 1.1, 0.35)], Vector3.RIGHT, true)
	check("...and they bend with the elbow", _arms(push).all(_sleeved) and mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] != was, "%s -> %s" % [goal, _arms(push)[0].get_meta("arm_cut")["goal"]])
	push.free()
	var rein := Ep2ReinHand.new()
	add_child(rein)
	rein.build()
	rein.reach(0, Vector3(0.3, 1.2, 0.5), Vector3.UP, Vector3(0.2, 1.3, 0.0), 0.0, Vector3(0, 1.6, 0))
	check("the rein hand wears it", _arms(rein).size() == 1 and _arms(rein).all(_sleeved))
	rein.free()
	var cert := Ep2CertificateShow.new()
	add_child(cert)
	cert.show_for(1.0)
	check("the empty hand that holds a paper up wears it", _arms(cert).size() == 1 and _arms(cert).all(_sleeved))
	cert.free()


## Save, Continue, a new game.
func _session() -> void:
	GameManager.personal_armory = {}
	var s: Node = SESSION.instantiate()
	add_child(s)
	s.configure([{"chamber": "smelting_facility"}], false)
	check("a new session: no coat", not s.armory.gold_coat and not Ep2GoldCoat.worn)
	s.armory.put_on_gold_coat()
	s._persist_armory()
	check("the coat is saved the moment it is his", bool(GameManager.personal_armory.get("gold_coat", false)) and Ep2GoldCoat.worn)
	s.free()
	Ep2GoldCoat.follow(null)
	check("out of Episode 2 nobody wears it", not Ep2GoldCoat.worn)
	var again: Node = SESSION.instantiate()
	add_child(again)
	again.configure([{"chamber": "smelting_facility"}], false)
	check("Continue: he has it on", again.armory.gold_coat and Ep2GoldCoat.worn)
	again._runner_armory_checkpoint = again.armory.snapshot()
	again.armory.restore(again._runner_armory_checkpoint)
	check("death and a retry: he still has it on", again.armory.gold_coat and Ep2GoldCoat.worn)
	GameManager.personal_armory = {}
	again.configure([{"chamber": "smelting_facility"}], false)
	check("a new game after it: without the coat", not again.armory.gold_coat and not Ep2GoldCoat.worn)
	again.free()


## His whole body, as a director's shot shows it.
func _body() -> void:
	var st := Ep2ArmoryState.post_hideout()
	Ep2GoldCoat.follow(st)
	var hero: Node3D = (load(RunnerView.HERO_MODEL) as PackedScene).instantiate()
	add_child(hero)
	Ep2GoldCoat.on_body(hero)
	check("his body has no coat before", hero.find_child(Ep2GoldCoat.ON_BODY, true, false) == null)
	st.put_on_gold_coat()
	var coat := hero.find_child(Ep2GoldCoat.ON_BODY, true, false) as MeshInstance3D
	var body: MeshInstance3D = hero.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return m != coat)[0]
	check("his body wears the frock coat after, on his own bones", coat != null and coat.visible and coat.skin == body.skin and coat.get_node(coat.skeleton) is Skeleton3D)
	Ep2GoldCoat.follow(null)
	check("...and not in another story", not coat.visible)
	hero.free()
	check("every room's Lil Blunt is dressed by that one rule",
		FileAccess.get_file_as_string("res://src/episode2/chamber/interlude_base.gd").contains("Ep2GoldCoat.on_body(_hero_model)"))


func _handover() -> void:
	var road: AuctionRoadChamber = ROAD.instantiate()
	road.handoff = {"road_mounted": false}
	var screen := SubViewport.new()                # the player's wide picture: without a window the view is square
	screen.size = Vector2i(1280, 720)
	add_child(screen)
	screen.add_child(road)
	road.set_physics_process(false)
	var st := Ep2ArmoryState.post_hideout()
	road.bind_armory(st)
	Ep2GoldCoat.follow(st)
	road.setup(0, [], 0)
	road.set_process(false)
	while road.house() == null or not road.house().built:
		road.step(DT)
	for who in ["slow", "rush", "backs away"]:
		st.gold_coat = false
		st.changed.emit()
		road._on_setup()
		await _visit(road, st, who)
	# a room entered with the coat already his
	road._on_setup()
	for i in 6:
		road.step(DT)
	check("the coat is his already: Renegade has none, and hands nothing over", bool(road.house().renegade.get_meta("coat_off", false)))
	_stage(road)
	for i in 30:
		road.step(DT)
	check("...also after the film", Ep2CoatHandover.of(road).part == Ep2CoatHandover.Part.DONE and st.gold_coat)
	screen.free()


func _stage(road: AuctionRoadChamber) -> void:
	road._claim_done = true
	road._spooked = true
	road.film_played = true
	road._hitched = true
	road._mounted = true
	road._player_pos = road.from_house(Vector3(1.5, 0, -2.0))
	road._place_horse(road.from_house(Ep2AuctionHouse.HITCH + Vector3(1.3, 0, 0)), AuctionRoadChamber.ROAD_YAW - PI * 0.5)
	for i in 5:
		road.step(DT)
	road.house().film_heist(road.hammer_men())
	for i in 40:
		road.step(DT)
	road._on_heist_film_done()


func _visit(road: AuctionRoadChamber, st: Ep2ArmoryState, who: String) -> void:
	_stage(road)
	var house: Ep2AuctionHouse = road.house()
	var man: Ep2TownFolk = house.renegade
	var hand := Ep2CoatHandover.of(road)
	check("%s: when the film ends Renegade has his coat on and Lil Blunt is green" % who, not man.get_meta("coat_off", false) and not st.gold_coat and not Ep2GoldCoat.worn)
	var wounds: int = Ep2BulletWounds.count(man)
	house.shot(road.to_house(road._player_pos) + Vector3(0, 1.0, 0), (man.position + Vector3.UP - road.to_house(road._player_pos) - Vector3(0, 1.0, 0)).normalized())
	check("%s: a shot does not stop him before he has given it" % who, not man.dead)
	road._hud.speech_log.clear()
	var way: Array[Vector3] = [Vector3(0.6, 0, 1.0), Vector3(-1.5, 0, -6.0), Vector3(-3.6, 0, -15.0)]
	var sewn: bool = Ep2GoldCoat.untailored().is_empty()
	var t: float = 0.0
	var on_at: float = -1.0
	var mounted_at: float = -1.0
	var rode_green: float = 0.0
	var free := true
	var leap: float = 0.0
	var floating: float = 0.0
	var was: Vector3 = man.position
	while t < 20.0 and (on_at < 0.0 or t < on_at + 4.0):
		if who != "slow" and mounted_at < 0.0:
			_run(road, way, who == "backs away")
		if who != "slow" and mounted_at < 0.0 and road.chase_open() and road._player_pos.distance_to(road._horse.position) < AuctionRoadChamber.REMOUNT_REACH:
			road._remount()
			mounted_at = t
		var at: Vector3 = road._player_pos
		road.step(DT)
		if hand.part == Ep2CoatHandover.Part.GIVING:
			await get_tree().process_frame
		t += DT
		free = free and (road._chase_t >= 0.0 or road.has_player_control())
		if not st.gold_coat and mounted_at >= 0.0:
			rode_green = maxf(rode_green, at.distance_to(road._player_pos))
		if st.gold_coat and on_at < 0.0:
			on_at = t
			check("%s: every sleeve was cut before he put it on" % who, sewn and Ep2GoldCoat.untailored().is_empty())
		var step_: float = Vector2(man.position.x - was.x, man.position.z - was.z).length()
		if step_ > 0.5:
			var cam: Camera3D = road._camera
			leap += 1.0 if (man.global_position - cam.global_position).dot(-cam.global_basis.z) > 0.0 else 0.0
		was = man.position
		floating = maxf(floating, absf(man.floor_y() - house.stage_floor(man.position)))
	check("%s: the coat is his" % who, st.gold_coat and Ep2GoldCoat.worn and hand.part == Ep2CoatHandover.Part.DONE, "after %.1f s" % on_at)
	check("%s: ...soon" % who, on_at > 0.0 and on_at < 9.0, "%.1f s" % on_at)
	check("%s: ...held out where he sees it" % who, hand.seen_giving > 1.0, "%.2f s in view" % hand.seen_giving)
	check("%s: ...and never holding him fast" % who, free)
	check("%s: Renegade is in shirt sleeves now, with the film's wounds" % who, man.get_meta("coat_off", false) and Ep2BulletWounds.count(man) == wounds
		and Ep2CoatHandover._body(man).mesh == hand._bare_mesh)
	check("%s: he says what the coat is for, and nothing the film has said" % who, road._hud.speech_log.filter(func(l: String) -> bool: return l.begins_with("RENEGADE")) == Ep2CoatHandover.LINES,
		str(road._hud.speech_log))
	check("%s: he never jumps in sight and his boots keep to the floor" % who, leap == 0.0 and floating < 0.35, "%.0f leaps, %.2f m off" % [leap, floating])
	if who != "slow":
		check("%s: the horse does not set off without the coat" % who, mounted_at >= 0.0 and rode_green < 0.02, "%.3f m" % rode_green)
		check("%s: ...nor wait long for it" % who, on_at - mounted_at < MOUNT_WAIT, "%.1f s" % (on_at - mounted_at))
		check("%s: then the chase is on" % who, road._chase_t > 1.0, "%.1f s" % road._chase_t)


## One step of his run to the horse. `facing_back`: he keeps his eyes on Renegade, who then has to run every metre in sight.
func _run(road: AuctionRoadChamber, way: Array[Vector3], facing_back: bool) -> void:
	var p: Vector3 = road.to_house(road._player_pos) * Vector3(1, 0, 1)
	while way.size() > 1 and p.distance_to(way[0]) < 0.5:
		way.pop_front()
	var d: Vector3 = (way[0] - p).normalized()
	var w: Vector3 = road.from_house(d) - road.from_house(Vector3.ZERO)
	road._look_yaw = lerp_angle(road._look_yaw, atan2(w.x, w.z) + (PI if facing_back else 0.0), 0.25)
	road._player_pos = road.from_house(p + d * Ep2Interlude.RUN_SPEED * DT) + Vector3(0, road._player_pos.y, 0)
