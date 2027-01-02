class_name Ep2HeistAftermath
extends Node3D
## The hall as the heist film leaves it, staged behind the film so play resumes in the same moment.
## Renegade wounded at the block, the crowd and band down and silent, the stage shot up, the gang outside.
## A child of Ep2AuctionHouse; FILM_FACTS lists what the gate checks. Run inside an Ep2Slice, stage() shares its work over many frames.

const FILM_FACTS := {
	"pot_gone": "the gold box, the Bitcoin chest and the sack left with the gang",
	"renegade_wounded": "Renegade's gold suit has five bullet holes: both shoulders, left chest, right lower chest, left belly",
	"crowd_down": "nobody in the hall is standing easy: they crouch, heads covered, trembling",
	"hall_shot_up": "holes in the stage front, the THIS WEEK board and the back wall; smoke under the roof",
	"band_silent": "the band does not play",
	"gang_outside": "Jack and every one of his men are at the royal carriages, not in the hall",
}
## The gang fired from the aisle toward the block: holes [plane, centre, half-extent (x, y), count]. Planes face the room.
const HOLE_PATCHES := [
	["stage_front", Vector3(0.0, 0.62, 23.985), Vector2(5.2, 0.32), 9],
	["this_week", Vector3(0.0, 6.5, 23.57), Vector2(1.9, 0.3), 4],
	["back_wall", Vector3(0.0, 4.4, 31.74), Vector2(5.5, 1.7), 12],
	["lectern", Vector3(-0.85, 1.75, 25.24), Vector2(0.22, 0.25), 3],
]
const THREAT := Vector3(0.0, 0.12, 14.0)            # where the gang stood and fired from (the aisle)
## Where the player stands when the picture comes back: on the aisle short of the block, looking at Renegade (the film's last shot).
const RESUME_EYE := Vector3(0.6, 0.12, 19.6)
const SMOKE_SECONDS := 45.0
const WOUND_LINE := "RENEGADE: They shot up my hall and took the week's pot - and they're stealing the royal carriages out front! Somebody stop them!"
const DRIVE_LINE := "JACK HAMMER: Drive!"
const AFTER_LINES := [
	"LIL BLUNT: The whole pot - Bitcoin AND gold - and they're riding for the rail line. 'What's shipping'... he's after the claim shipment next.",
	"RENEGADE: Fetch the Sheriff!",
]

var house: Node3D
var getaway: Ep2HeistGetaway
var staged: bool = false
var released: bool = false
var renegade_busy: bool = false                    # he has left the block to hand Lil Blunt the coat (Ep2CoatHandover)
var cowering: Array = []                            # gate-readable: the people put down by the shooting
var holes: Array = []                               # gate-readable: [patch name, house-local point]
var _smoke: CPUParticles3D
var _hole_root: Node3D
var _t: float = 0.0
var _said: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _before: Array = []                             # [folk, position, yaw, clip] of everyone in the hall before the shooting


func setup(owner_house: Node3D) -> void:
	house = owner_house
	name = "HeistAftermath"
	getaway = Ep2HeistGetaway.new()
	add_child(getaway)
	getaway.setup(house, (house.get("visitors") as Array).filter(func(v: Node3D) -> bool: return Ep2HeistGetaway._kind_of(v) != ""))


## Behind the film's first frame: the room becomes the film's last. `outside_men`: Hammer's men the road owns (the gate and door guards).
func stage(outside_men: Array) -> void:
	if staged:
		return
	staged = true
	_t = 0.0
	_said.clear()
	_rng.seed = 6501
	var heist: Node3D = house.get("heist")
	var jack: Ep2TownFolk = house.get("jack")
	var renegade: Ep2TownFolk = house.get("renegade")
	if heist != null:
		for id in heist.get("props"):
			(heist.get("props")[id] as Node3D).visible = false
			(heist.get("away") as Dictionary)[id] = true
		var key: Node = heist.get_node_or_null("PotKey")
		if key != null:
			(key as Light3D).visible = false
		var driver: Ep2TownFolk = heist.get("driver")
		if driver != null:
			(heist.get("_seated") as Dictionary).erase(driver)
	await getaway.build_station()
	await _crowd_down()
	await _shoot_up_hall()
	_gunsmoke()
	house.call("_band_playing", false)
	for f in cowering:                                  # the band's players stopped playing, but they tremble like everyone else
		var ap: AnimationPlayer = (f as Ep2TownFolk).anim_player()
		if ap != null and not ap.is_playing():
			ap.play()
	if renegade != null and not renegade.dead:
		renegade.place(Ep2AuctionHouse.RENEGADE_MARK)
		renegade.face_point(Vector3(0.0, 0.0, 10.0))
		renegade.rotation.y = renegade.facing
		renegade.hold_clip("Idle")
		if Ep2Slice.due(): await Ep2Slice.next()
		Ep2BulletWounds.apply(renegade)
	await _board_gang(heist, jack, outside_men)
	await getaway.split_wheels()


## Every guest down where they are: the seated off the benches onto their feet first, then crouched with their heads covered.
func _crowd_down() -> void:
	cowering.clear()
	_before.clear()
	for f in _guests():
		var folk: Ep2TownFolk = f
		if folk != null and not folk.dead:
			_before.append([folk, folk.position, folk.rotation.y, folk.current_clip()])
	var sitters: Array = house.get("_sitters")
	if not sitters.is_empty():
		for row in sitters.duplicate():
			if Ep2Slice.due(): await Ep2Slice.next()
			load(Ep2AuctionHouse.SEATED).stand_up([row], THREAT)
	var gang: Array = []
	var heist: Node3D = house.get("heist")
	if heist != null:
		gang = heist.call("people")
	var renegade: Ep2TownFolk = house.get("renegade")
	for f in _guests():
		var folk: Ep2TownFolk = f
		if folk == null or folk.dead or gang.has(folk) or folk == renegade:
			continue
		if Ep2Slice.due(): await Ep2Slice.next()
		folk.stop()
		var plays: Node = folk.get_node_or_null("Plays")
		if plays != null and plays.has_method("set_down"):
			plays.call("set_down")
		if Ep2CowerPose.cower(folk, THREAT, _rng):
			cowering.append(folk)
		else:
			folk.face_point(THREAT)
			folk.hold_clip("Alert")
	for s in house.get("_servers"):
		var server: Ep2TownFolk = s[0]
		var tray: Node3D = server.held_prop("Auc_Tray")
		if tray == null:
			continue
		var att: Node = tray.get_parent()
		var local: Transform3D = tray.transform
		var at: Vector3 = house.to_local(tray.global_position)
		att.remove_child(tray)
		house.add_child(tray)
		tray.transform = Transform3D(Basis(Vector3.UP, server.rotation.y + 0.6) * Basis.from_scale(tray.transform.basis.get_scale()),
			Vector3(at.x, 0.13 if bool(house.call("inside", at)) else 0.01, at.z) + Vector3(0.25, 0, 0.15))
		(house.get("_trays") as Array).append([tray, att, local])


func _shoot_up_hall() -> void:
	holes.clear()
	if _hole_root != null:
		_hole_root.get_parent().remove_child(_hole_root)
		_hole_root.queue_free()
	_hole_root = Node3D.new()
	_hole_root.name = "BulletHoles"
	add_child(_hole_root)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.02, 0.015)
	dark.roughness = 1.0
	var splinter := StandardMaterial3D.new()
	splinter.albedo_color = Color(0.78, 0.62, 0.42)
	splinter.roughness = 0.9
	splinter.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = 1874
	for patch in HOLE_PATCHES:
		var centre: Vector3 = patch[1]
		var half: Vector2 = patch[2]
		for i in int(patch[3]):
			if Ep2Slice.due(): await Ep2Slice.next()
			var at := centre + Vector3(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y), 0.0)
			var hole := Node3D.new()
			hole.name = "%s_%d" % [patch[0], i]
			hole.position = at
			_hole_root.add_child(hole)
			var r: float = rng.randf_range(0.012, 0.02)
			var d := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = r
			cm.bottom_radius = r
			cm.height = 0.004
			cm.radial_segments = 8
			cm.rings = 1
			d.mesh = cm
			d.material_override = dark
			d.rotation.x = PI * 0.5
			hole.add_child(d)
			for k in 5:
				var s := MeshInstance3D.new()
				var pm := PrismMesh.new()
				pm.size = Vector3(r * 0.7, r * rng.randf_range(1.1, 2.0), 0.003)
				s.mesh = pm
				s.material_override = splinter
				var a: float = TAU * float(k) / 5.0 + rng.randf_range(-0.4, 0.4)
				s.rotation.z = a - PI * 0.5
				s.position = Vector3(cos(a), sin(a), 0.0) * r * 1.6 + Vector3(0, 0, -0.003)
				hole.add_child(s)
			holes.append([str(patch[0]), at])


func _gunsmoke() -> void:
	if _smoke != null:
		_smoke.get_parent().remove_child(_smoke)
		_smoke.queue_free()
	_smoke = CPUParticles3D.new()
	_smoke.name = "Gunsmoke"
	_smoke.amount = 26
	_smoke.lifetime = 14.0
	_smoke.preprocess = 14.0
	_smoke.local_coords = false
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_smoke.emission_box_extents = Vector3(6.0, 1.2, 6.0)
	_smoke.position = Vector3(0.0, 5.0, 18.0)
	_smoke.direction = Vector3(0.3, 0.1, -0.2)
	_smoke.spread = 60.0
	_smoke.initial_velocity_min = 0.05
	_smoke.initial_velocity_max = 0.18
	_smoke.gravity = Vector3(0, 0.02, 0)
	_smoke.scale_amount_min = 2.4
	_smoke.scale_amount_max = 4.2
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.8, 0.76, 0.7, 0.1)
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	puff.gradient = g
	m.albedo_texture = puff
	q.material = m
	_smoke.mesh = q
	add_child(_smoke)
	_smoke.emitting = true


## Who rides where: the palace carriage takes Jack on the box beside his driver and two men on the footmen's platform; the state coach
## takes three of the crew (two of them still running out of the hall with the last of the pot) and the third guard behind.
func _board_gang(heist: Node3D, jack: Ep2TownFolk, outside_men: Array) -> void:
	var crew: Array = heist.get("crew") if heist != null else []
	var driver: Ep2TownFolk = heist.get("driver") if heist != null else null
	# [who, carriage, role, slot(, where he runs from)]
	var seats: Array = [[driver, 0, "drive", 0], [jack, 0, "bench", 1]]
	if jack != null:
		jack.visible = true
	var stands: Array = outside_men.duplicate()
	for row in [[0, 0, 0], [2, 0, 1], [1, 1, 0]]:
		if stands.size() > int(row[0]):
			seats.append([stands[row[0]], row[1], "stand", row[2]])
	var crew_seats: Array = [[1, "drive", 0, Vector3(2.4, 0.0, -1.6)], [1, "bench", 1, Vector3(1.6, 0.0, -0.6)], [1, "inside", 0, null]]
	for i in mini(crew.size(), crew_seats.size()):
		seats.append([crew[i]] + crew_seats[i])
	for s in seats:
		if s[0] == null:
			continue
		if Ep2Slice.due(): await Ep2Slice.next()
		getaway.board(s[0], s[1], s[2], s[3], s[4] if (s as Array).size() > 4 else null)
	for r in getaway.riders:
		for mi in (r["folk"] as Node).find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).visibility_range_end = Ep2AuctionHouse.YARD_DRAW_FAR


## The film is over: the picture comes back on this moment.
func release() -> void:
	if not staged or released:
		return
	released = true
	_t = 0.0
	getaway.release()
	var renegade: Ep2TownFolk = house.get("renegade")
	if renegade != null and not renegade.dead:
		renegade.face_point(Vector3(0.0, 0.0, 0.0))
		renegade.gesture("Point")
		house.call("_say", WOUND_LINE, 5.5)
		_said["wound"] = true
		_said["point_at"] = 0.0


func tick(delta: float, p: Vector3) -> void:
	if not staged:
		return
	_t += delta
	if released:
		getaway.tick(delta, p)
		if not _said.has("drive") and _t > Ep2HeistGetaway.LEAD_DELAY - 0.4:
			_said["drive"] = true
			house.call("_say", DRIVE_LINE, 1.5)
	if _smoke != null and _smoke.emitting and _t > SMOKE_SECONDS:
		_smoke.emitting = false
	var renegade: Ep2TownFolk = house.get("renegade")
	if renegade != null and not renegade.dead and released and not renegade_busy:
		if not getaway.gone and _t > float(_said.get("point_at", 0.0)) + 7.0:
			_said["point_at"] = _t
			renegade.face_point(Vector3(0.0, 0.0, 0.0))
			renegade.gesture("Point")
		elif getaway.gone and not _said.has("turned"):
			_said["turned"] = true
			renegade.face_point(p)


## Gate-readable: every fact the film established is true in the room now.
func facts() -> Dictionary:
	var out: Dictionary = {}
	var heist: Node3D = house.get("heist")
	var pot_gone := true
	if heist != null:
		for id in heist.get("props"):
			pot_gone = pot_gone and not (heist.get("props")[id] as Node3D).visible
	out["pot_gone"] = pot_gone
	out["renegade_wounded"] = Ep2BulletWounds.count(house.get("renegade")) == Ep2BulletWounds.RENEGADE.size()
	var down := 0
	var guests := 0
	var gang: Array = heist.call("people") if heist != null else []
	for f in _guests():
		var folk: Ep2TownFolk = f
		if folk.dead or gang.has(folk) or folk == house.get("renegade") or not bool(house.call("inside", folk.position)):
			continue
		guests += 1
		if folk.has_meta("cowering") and folk.current_clip() == Ep2CowerPose.CLIP.to_lower():
			down += 1
	out["crowd_down"] = guests > 0 and down == guests
	var patches: Dictionary = {}
	for h in holes:
		patches[h[0]] = true
	out["hall_shot_up"] = patches.size() == HOLE_PATCHES.size() and _smoke != null
	var playing := false                                 # a player still holding his instrument up, or still keeping time
	for b in house.get("_band"):
		var plays: Node = (b as Node).get_node_or_null("Plays")
		playing = playing or (plays != null and (plays.is_processing() or bool(plays.get("playing"))))
	out["band_silent"] = not playing
	var outside := true
	for r in getaway.riders:
		var f: Ep2TownFolk = r["folk"]
		if not bool(r["outside"]) and bool(house.call("inside", f.position)):
			outside = false
	out["gang_outside"] = outside and not getaway.riders.is_empty()
	return out


## Everyone in the hall's crowd: the house's own people and the standing extras.
func _guests() -> Array:
	var all: Array = (house.get("_folk") as Array).duplicate()
	for n in house.get_children():
		if "extras" in n:
			for e in n.get("extras"):
				if e != null and is_instance_valid(e.folk) and not all.has(e.folk):
					all.append(e.folk)
	return all


## Back to before the visit (a retry).
func reset() -> void:
	getaway.reset()
	staged = false
	released = false
	renegade_busy = false
	_said.clear()
	_t = 0.0
	for f in cowering:
		if is_instance_valid(f) and (f as Node).has_meta("cowering"):
			(f as Node).remove_meta("cowering")
	cowering.clear()
	for row in _before:
		var folk: Ep2TownFolk = row[0]
		if not is_instance_valid(folk) or folk.dead:
			continue
		var plays: Node = folk.get_node_or_null("Plays")
		if plays != null and plays.has_method("take_up"):
			plays.call("take_up")
		folk.place(row[1])
		folk.rotation.y = float(row[2])
		folk.facing = float(row[2])
		if str(row[3]) != "":
			folk.hold_clip(str(row[3]))
	_before.clear()
	Ep2BulletWounds.clear(house.get("renegade"))
	if _hole_root != null:
		_hole_root.get_parent().remove_child(_hole_root)
		_hole_root.queue_free()
		_hole_root = null
	holes.clear()
	if _smoke != null:
		_smoke.get_parent().remove_child(_smoke)
		_smoke.queue_free()
		_smoke = null
	var heist: Node3D = house.get("heist")
	if heist != null:
		var key: Node = heist.get_node_or_null("PotKey")
		if key != null:
			(key as Light3D).visible = true
