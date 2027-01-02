extends "res://tests/ep2_hammer_chase_variety_test.gd"
## Rich and Utah: their two marked horses, riding in to the robbed hall whatever Lil Blunt does, the talk before he may mount, the ride
## beside him, whose shots drop whom, and a save from after they joined. `-- only=horses|front|side|back|stay|ride|shoot|save` runs one part.
const DT_RIDE := 1.0 / 30.0
## Least distance between the average flank colours of the light brown and of any coat already in the game (0..1 RGB).
const NEW_COAT := 0.09
const WALK := 4.6
## His way out of the hall from the block, and on to his horse.
const WAYS := {
	"front": [Vector3(0.4, 0, 1.0), Vector3(-1.6, 0, -6.5), Vector3(-3.4, 0, -14.4)],
	"side": [Vector3(-7.5, 0, 23.0), Vector3(-9.9, 0, 25.9), Vector3(-12.6, 0, 26.0), Vector3(-13.4, 0, 1.0), Vector3(-7.5, 0, -5.5), Vector3(-3.4, 0, -14.4)],
	"back": [Vector3(8.4, 0, 21.5), Vector3(9.2, 0, 30.5), Vector3(9.2, 0, 33.6), Vector3(13.2, 0, 33.6), Vector3(13.2, 0, 0.0), Vector3(3.5, 0, -8.0), Vector3(-3.4, 0, -14.4)],
}
## He has them in view, still riding, no later than this after the film ends by each door.
const SEEN_BY := {"front": 9.0, "side": 18.0, "back": 20.0}


func _ready() -> void:
	print("-- EP2 RICH AND UTAH RIDE")
	var only: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
	for part: String in ["horses", "front", "side", "back", "stay", "ride", "shoot", "save"]:
		if only != "" and only != part:
			continue
		match part:
			"horses": await _horses()
			"front", "side", "back": await _out_by(part)
			"stay": await _stay()
			"ride": await _ride_together()
			"shoot": await _shoot_them()
			"save": await _saved()
		if is_instance_valid(road):
			road.free()
	print("EP2_RICH_UTAH_RIDE: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


# --- the horses ----------------------------------------------------------------------------------------------------------

func _horses() -> void:
	var flank: Dictionary = {}
	for coat in Ep2HorseCoat.COATS:
		var h := (load(LogansLakeChamber.HORSE_MODEL) as PackedScene).instantiate() as Node3D
		add_child(h)
		Ep2HorseCoat.apply(h, coat)
		flank[coat] = _flank(h, coat)
		var marked: bool = not Ep2HorseCoat.marked_meshes(h).is_empty()
		check("%s: %s" % [coat, "white snout and golden hooves" if coat in Ep2HorseCoat.PARTNERS.values() else "no marks"], marked == (coat in Ep2HorseCoat.PARTNERS.values()))
		h.free()
	for coat in ["brown", "white", "black", "palomino"]:
		var apart: float = _between(flank.fawn, flank[coat])
		check("the light brown is a new colour next to %s" % coat, apart > NEW_COAT, "%.3f" % apart)
	check("...a palomino would not pass for it", _between(flank.palomino, flank.palomino) < NEW_COAT)
	var f: Color = flank.fawn
	check("...and it is a light brown", f.r > f.g and f.g > f.b and f.get_luminance() > flank.brown.get_luminance() * 1.3, str(f))
	check("Rich's horse is black", flank.raven.get_luminance() < 0.12, str(flank.raven))
	var marks: Image = (load(Ep2HorseCoat.MARKS) as Texture2D).get_image()
	if marks.is_compressed(): marks.decompress()
	var on: Vector2 = Vector2.ZERO
	var soft: int = 0
	for y in marks.get_height():
		for x in marks.get_width():
			var c: Color = marks.get_pixel(x, y)
			on += Vector2(c.r, c.g)
			if c.r > 0.15 and c.r < 0.85: soft += 1
	check("the marks are small: a snout and four hooves, the white soft at its edge", on.x > 400 and on.x < 9000 and on.y > 400 and on.y < 9000 and soft > 200, "%s, %d soft" % [on, soft])
	await _stage(false)
	var who: Array = []
	for mi in Ep2HorseCoat.marked_meshes(get_tree().root):
		var n: Node = mi
		while n != null and not String(n.name) in ["Rich", "Utah"]:
			n = n.get_parent()
		who.append(String(n.name) if n != null else String(mi.get_path()))
	check("in the whole room only Rich's and Utah's horses are marked", who == ["Rich", "Utah"], str(who))
	var coats: Array = []
	for h in house.find_children("TiedHorse*", "", true, false) + [road._horse]:
		coats.append(Ep2HorseCoat.coat_of(h))
	check("the tied horses and Lil Blunt's keep their coats", coats == ["white", "black", "brown"], str(coats))
	check("Dude's yard sells neither", not Ep2HorseCoat.YARD_ORDER.any(func(c: String) -> bool: return c in Ep2HorseCoat.PARTNERS.values()))


## What the coat's own formula makes of the flank's part of the horse's picture.
func _flank(h: Node3D, coat: String) -> Color:
	var mat: Material = (h.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_active_material(0)
	var tex: Texture2D = mat.get_shader_parameter("albedo_tex") if mat is ShaderMaterial else (mat as BaseMaterial3D).albedo_texture
	var img: Image = tex.get_image()
	if img.is_compressed(): img.decompress()
	var spec: Dictionary = Ep2HorseCoat.COATS[coat]
	var sum := Vector3.ZERO
	var k: float = float(img.get_width()) / 1024.0
	for y in range(560, 680, 6):
		for x in range(70, 180, 6):
			var c: Color = img.get_pixel(int(x * k), int(y * k)).srgb_to_linear()
			var v := Vector3(c.r, c.g, c.b)
			var tint: Color = (spec.tint as Color).srgb_to_linear()
			if not spec.keep_hue:
				v = Vector3.ONE * v.dot(Vector3(0.299, 0.587, 0.114))
			sum += v * Vector3(tint.r, tint.g, tint.b) * float(spec.gain)
	sum /= 20.0 * 19.0
	return Color(minf(sum.x, 1.0), minf(sum.y, 1.0), minf(sum.z, 1.0)).linear_to_srgb()


static func _between(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


# --- coming out to them --------------------------------------------------------------------------------------------------

## The hall as the film leaves it, the riders made, the film just over.
func _film_over(armory: Ep2ArmoryState = null) -> void:
	RenderingServer.render_loop_enabled = false
	road = ROAD.instantiate()
	road.handoff = {"road_mounted": false}
	add_child(road)
	road.set_physics_process(false)
	road.bind_armory(armory if armory != null else Ep2ArmoryState.post_hideout())
	road.setup(0, [], 0)
	road.set_process(false)
	var guard: int = 0
	while (road.house() == null or not road.house().built or road.guards.size() < 3) and guard < 4000:
		road._claim_done = true
		road._spooked = true
		road._player_pos = road.from_house(Vector3(1.5, 0, -2.0))
		road.step(DT)
		guard += 1
	house = road.house()
	road.film_played = true
	house.film_heist(road.hammer_men())
	road._ready_gang(1.0e6)
	road._hitched = true
	road._place_horse(road.from_house(Ep2AuctionHouse.HITCH + Vector3(1.3, 0, 0)), road.ROAD_YAW - PI * 0.5)
	road._on_heist_film_done()
	road._hud.speech_log.clear()


func _go(way: Array) -> void:
	if way.is_empty():
		return
	var to: Vector3 = (way[0] as Vector3 - road.to_house(road._player_pos)) * Vector3(1, 0, 1)
	if to.length() < 0.35:
		way.pop_front()
		return
	var ahead: Vector3 = road.from_house(road.to_house(road._player_pos) + to) - road._player_pos
	road._look_yaw = lerp_angle(road._look_yaw, atan2(ahead.x, ahead.z), 0.35)
	road._player_pos = road._collide(road._player_pos + (ahead * Vector3(1, 0, 1)).normalized() * minf(WALK * DT, to.length()))


func _out_by(door: String) -> void:
	_film_over()
	var two: Node3D = road.partners()
	check(door + ": both riders are made before the film ends", two != null)
	if two == null:
		return
	var way: Array = WAYS[door].duplicate()
	var t: float = 0.0
	var told_at: float = -1.0
	var offered_early := false
	var moved_in_talk: float = 0.0
	var held := true
	var out_at: float = -1.0
	var near: float = INF
	while t < 70.0 and not road._can_remount():
		if two.part == two.Part.TALK and way.is_empty():
			# he strolls up and down by the rail while they talk
			way = [Vector3(-3.4, 0, -14.4)] if road.to_house(road._player_pos).z < -15.0 else [Vector3(-3.2, 0, -16.2)]
		var was: Vector3 = road._player_pos
		_go(way)
		road.step(DT)
		t += DT
		if out_at < 0.0 and not house.inside(road.to_house(road._player_pos)):
			out_at = t
		held = held and road.has_player_control()
		if two.part == two.Part.TALK:
			moved_in_talk += was.distance_to(road._player_pos)
		if road._can_remount() or two.told():
			told_at = t
		if told_at < 0.0 and road._hud._search != null and road._hud._search.text.begins_with("Mount"):
			offered_early = true
		for who in two.men:
			near = minf(near, _foot_gap(two.men[who].pair, road.to_house(road._player_pos)))
			if house.inside(two.men[who].pair.position): near = -1.0
	check(door + ": he has them in view, riding in", two.seen_at > 0.0 and two.seen_speed > 2.0 and two.seen_left > 4.0,
		"%.1f s after the film (out at %.1f), %.1f m/s, %.0f m to go" % [two.seen_at, out_at, two.seen_speed, two.seen_left])
	check(door + ": ...in good time", two.seen_at > 0.0 and two.seen_at < float(SEEN_BY[door]), "%.1f s" % two.seen_at)
	check(door + ": hooves are heard before they are seen", two.heard_at > 0.0 and two.heard_at < two.seen_at, "%.1f s" % two.heard_at)
	check(door + ": nobody's horse steps on him, none of them goes into the hall", near > 0.1, "%.2f m" % near)
	check(door + ": the talk in order, each line once", two.said == two.TALK.map(func(l: Array) -> String: return l[1]), str(two.said))
	check(door + ": he may mount only when he has answered", road._can_remount() and not offered_early and told_at > 0.0, "%.1f s" % told_at)
	check(door + ": he can walk while they talk", held and moved_in_talk > 2.0, "%.1f m" % moved_in_talk)
	check(door + ": no armed Hammer man is left standing where they ride by", road.hammer_men().all(func(g: Node) -> bool: return g.has_meta("aboard")), str(road.hammer_men().size()))
	var palace = house.aftermath.getaway.carriages[0]
	road.start_rig()
	for i in 20:
		road.step(DT)
	print("   %s: set off at %.1f s, the palace carriage %.0f of %.0f m up its track" % [door, t, palace.s, palace.length])
	check(door + ": Hammer's carriage is still on the road when they set off", not palace.gone and palace.s < palace.length - 20.0, "%.0f m ahead" % palace.s)
	var said_at: float = 0.0
	while two.said.size() < 5 and said_at < 12.0:
		road.step(DT)
		said_at += DT
	check(door + ": they see the coat and ride with him", two.said.slice(3) == two.JOIN.map(func(l: Array) -> String: return l[1]) and road.armory.partners_joined, str(two.said.slice(3)))
	var talk: float = 0.0
	for l in two.TALK + two.JOIN: talk += float(l[2])
	check(door + ": the whole talk is short", talk < 15.0, "%.1f s" % talk)


## Metres from a man on foot to a standing or ridden horse.
func _foot_gap(pair: Node3D, p: Vector3) -> float:
	var l: Vector3 = pair.transform.affine_inverse() * p
	return Vector2(l.x, l.z - clampf(l.z, -0.95, 1.05)).length() - 0.42


func _stay() -> void:
	_film_over()
	var two: Node3D = road.partners()
	var t: float = 0.0
	var went_in := false
	while t < 45.0:
		road.step(DT)
		t += DT
		for who in two.men: went_in = went_in or house.inside(two.men[who].pair.position)
	var there: bool = true
	for who in two.men: there = there and two.men[who].pair.position.distance_to(two.MEN[who].spot) < 0.3 and two.men[who].speed < 0.05
	check("stay: with him inside they ride in all the same and wait by the rail", there and two.men.size() == 2, str(two.men.rich.pair.position))
	check("stay: ...never into the hall, and without a word", not went_in and two.said.is_empty(), str(two.said))
	check("stay: he cannot mount before he has spoken to them", not road._can_remount())
	var facing: Vector3 = two.men.rich.pair.basis.z
	check("stay: ...facing the hall", facing.z > 0.95, str(facing))


# --- the ride ------------------------------------------------------------------------------------------------------------

func _mount_up() -> void:
	_film_over()
	var way: Array = WAYS.front.duplicate()
	var t: float = 0.0
	while t < 70.0 and not road._can_remount():
		_go(way)
		road.step(DT)
		t += DT
	road.start_rig()


func _ride_together() -> void:
	for late in [false, true]:
		var tag: String = "ride, late: " if late else "ride: "
		if late:
			road.free()
			await _stage(true)
			road.start_rig()
		else:
			_mount_up()
		var r: Dictionary = await _follow(tag, Callable())
		var two: Node3D = road.partners()
		check(tag + "he reaches the train and the episode ends there", r.ended and r.t < 75.0, "%.1f s" % r.t)
		check(tag + "both pull up beside him", r.ended and r.at_end.all(func(d: float) -> bool: return d < 11.0), str(r.at_end))
		check(tag + "...slowing down, not at a gallop", r.last_speed < 7.0, "%.1f m/s" % r.last_speed)
		check(tag + "they ride either side of him", r.sides[0] > 0.55 and r.sides[1] > 0.9, "left %.2f, right %.2f of the ride" % r.sides)
		check(tag + "...and keep up with him", r.behind < 14.0, "%.1f m" % r.behind)
		check(tag + "their horses touch no carriage, horse or wagon", r.closest[0] > 0.10, "%.2f m, %s" % r.closest)
		check(tag + "...no kerb, lamp post or sign, nor the hall", r.brushed[0] > 0.05 and r.indoors == 0, "%.2f m, %s" % r.brushed)
		check(tag + "no jumps, and they face the way they go", r.jump < 0.08 and r.turn < 14.0, "%.3f m %s, %.1f deg" % [r.jump, r.jumper, r.turn])
		check(tag + "they stay in their saddles, guns in hand", r.touch.read > 100 and r.touch.saddle < 0.05 and r.touch.grip < 0.02, "%.3f m, grip %.3f m, %d poses" % [r.touch.saddle, r.touch.grip, r.touch.read])
		check(tag + "both shoot, each his own way", two.shots.filter(func(s: Array) -> bool: return s[0] == "rich").size() >= 4 and two.shots.filter(func(s: Array) -> bool: return s[0] == "utah").size() >= 10, "%d rounds" % two.shots.size())
		check(tag + "...they drop a few and miss the most", two.kills <= two.KILLS and road._elite.down.size() == two.kills and two.shots.size() > 6 * maxi(1, two.kills), "%d down of %d rounds: %s" % [two.kills, two.shots.size(), road._elite.down])
		check(tag + "...never through a carriage", r.through == 0, "%d" % r.through)
		check(tag + "...silent past the cemetery", two.shots.all(func(s: Array) -> bool: return s[2] <= road._elite.QUIET.x or s[2] >= road._elite.QUIET.y))
		check(tag + "some of the gang's rounds go past them", road._elite.past_partners.size() >= 1, str(road._elite.past_partners))
		check(tag + "nobody hits Rich or Utah", not two.men.rich.man.dead and not two.men.utah.man.dead)


## Steps the ride to its end and measures the partners every frame. `act` runs after each step.
func _follow(tag: String, act: Callable) -> Dictionary:
	var gang = road._elite
	var two: Node3D = gang.partners
	var out: Dictionary = {"ended": false, "t": 0.0, "closest": [INF, ""], "brushed": [INF, ""], "jump": 0.0, "jumper": "", "turn": 0.0, "indoors": 0, "behind": 0.0,
		"through": 0, "touch": {"saddle": 0.0, "grip": 0.0, "read": 0}, "sides": [0.0, 0.0], "at_end": [], "last_speed": 0.0, "over": INF}
	road.chamber_cleared.connect(func(r: Dictionary) -> void: out.ended = bool(r.get("chase_begun", false)), CONNECT_ONE_SHOT)
	for who in two.men:
		two.men[who].arm.modification_processed.connect(_read_rider.bind(two.men[who], out.touch))
	var solids: Array = _roadside()
	for p: Vector3 in Ep2AuctionHouse.LAMP_POSTS: solids.append([p, 0.12, "hall lamp"])
	for rect: Rect2 in house.solids():
		if rect.position.y > -14.0 and not house.aftermath.getaway.carriages.any(func(c) -> bool: return c.solids.has(rect) or c.moving_rects.has(rect) or rect.get_center().distance_to(Vector2(c.rig.position.x, c.rig.position.z)) < 5.0): solids.append([rect, 0.0, "hall solid %s" % rect])
	var last: Dictionary = {}
	var was_him: Vector3 = road._player_pos
	var frame: int = 0
	var rode: float = 0.0
	while not out.ended and out.t < 80.0:
		var rounds: int = two.shots.size()
		road.step(DT)
		out.t += DT
		frame += 1
		out.last_speed = was_him.distance_to(road._player_pos) / DT
		was_him = road._player_pos
		var him: Vector3 = road.to_house(road._player_pos) * Vector3(1, 0, 1)
		var his: Vector2 = gang.along(him)
		if act.is_valid(): act.call(float(out.t))
		if two.shots.size() > rounds:
			var s: Array = two.shots[-1]
			for m in gang.marks():
				if m.name == s[1] and gang._blocked(two.men[s[0]].pair.transform * two.men[s[0]].arm.muzzle(), m.at + Vector3.UP * 0.42): out.through += 1
		for f in gang._falling:
			for who in two.men:
				if f[2].down:
					var over: Vector3 = two.men[who].pair.transform.affine_inverse() * (f[2].hips as Vector3)
					out.over = minf(out.over, Vector2(maxf(absf(over.x) - 0.3, 0.0), maxf(absf(over.z) - 1.1, 0.0)).length())
		var others: Array = []
		for r in gang.crew + gang.riders:
			if r.pair.visible: others.append({"name": str(r.pair.name), "node": r.pair, "half": 0.42, "front": 1.3, "back": 1.3})
		others.append({"name": "Wagon", "node": gang.wagon.rig, "half": 1.05, "front": 5.0, "back": 2.0})
		for c in house.aftermath.getaway.carriages:
			others.append({"name": c.kind, "node": c.rig, "half": c.spec["half"].x, "front": 6.6, "back": c.spec["half"].y})
		others.append({"name": "Lil Blunt", "node": road._horse, "half": 0.42, "front": 1.3, "back": 1.3})
		for who in two.men:
			var m: Dictionary = two.men[who]
			var me := {"name": who, "node": m.pair, "half": 0.42, "front": 1.3, "back": 1.3}
			for o in others + ([{"name": "Utah", "node": two.men.utah.pair, "half": 0.42, "front": 1.3, "back": 1.3}] if who == "rich" else []):
				var d: float = _apart(me, o)
				if d < out.closest[0]: out.closest = [d, "%s / %s at %.1f s" % [who, o.name, out.t]]
			if house.inside(m.pair.position): out.indoors += 1
			for q in solids:
				var miss: float = _brush(m.pair.transform, q)
				if miss < out.brushed[0]: out.brushed = [miss, "%s / %s at %.1f s" % [who, q[2], out.t]]
			if last.has(who):
				var moved: Vector3 = m.pair.position - last[who]
				var off: float = absf(moved.length() - m.speed * DT) - 0.3 * m.speed * DT
				if off > out.jump:
					out.jump = off
					out.jumper = "%s at %.1f s, %.1f m up, moved %s at %.1f m/s" % [who, out.t, m.s, moved, m.speed]
				if moved.length() > 0.06: out.turn = maxf(out.turn, rad_to_deg(moved.angle_to(m.pair.basis.z)))
			last[who] = m.pair.position
			if his.x > 40.0:
				out.behind = maxf(out.behind, his.x - m.s)
		if his.x > 20.0:
			rode += 1.0
			out.sides[0] += 1.0 if two.men.rich.lane > his.y + 0.8 else 0.0
			out.sides[1] += 1.0 if two.men.utah.lane < his.y - 0.8 else 0.0
		if frame % 5 == 0: await get_tree().process_frame
	out.sides = [out.sides[0] / maxf(rode, 1.0), out.sides[1] / maxf(rode, 1.0)]
	for who in two.men: out.at_end.append((two.men[who].pair.position as Vector3).distance_to(road.to_house(road._player_pos) * Vector3(1, 0, 1)))
	print("   %s%d rounds, down %s, gang's shots %d" % [tag, two.shots.size(), gang.down, gang.shots.size()])
	return out


## Metres from a horse's footprint to a post [place, radius] or a rectangle of the hall [rect, 0].
func _brush(horse: Transform3D, q: Array) -> float:
	if q[0] is Rect2:
		var best: float = INF
		for z in [-1.3, -0.65, 0.0, 0.65, 1.3]:
			var p: Vector3 = horse * Vector3(0, 0, z)
			var r: Rect2 = q[0]
			best = minf(best, Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0), maxf(maxf(r.position.y - p.z, p.z - r.end.y), 0.0)).length() - 0.42)
		return best
	var l: Vector3 = horse.affine_inverse() * (q[0] as Vector3)
	return Vector2(maxf(absf(l.x) - 0.42, 0.0), maxf(absf(l.z) - 1.3, 0.0)).length() - float(q[1])


## Lil Blunt fires at every man of the gang in turn: first over his head, then at him.
func _shoot_them() -> void:
	_mount_up()
	var gang = road._elite
	gang.partners.kills = gang.partners.KILLS                  # only his own rounds count here
	var hit: Dictionary = {}
	var wild: Array = []
	var fired: Dictionary = {}
	var lying: Dictionary = {}
	var buried: Array = []
	road.person_died.connect(func(who: String, _b: Node3D, _l: bool) -> void: buried.append(who))
	var r: Dictionary = await _follow("shoot: ", func(t: float) -> void:
		for m in gang.marks():
			var at: Vector3 = house.to_global(m.at) + Vector3.UP * 0.4
			var eye: Vector3 = road._camera.global_position
			if eye.distance_to(at) > 40.0 or t < 2.0 or gang._blocked(house.to_local(eye), house.to_local(at)):
				continue
			var before: int = gang.down.size()
			road._camera.look_at(at + Vector3.UP * 2.6)
			road._on_player_shot()
			if gang.down.size() != before: wild.append(m.name)
			road._camera.look_at(at)
			road._on_player_shot()
			if gang.down.size() == before + 1:
				hit[gang.down[-1]] = t
				fired[gang.down[-1]] = gang.shots.size()
			break)
	var all: Array = ["BlackSuit", "RiverRider", "RiverVeteran", "hammer_outlaw", "hammer_tommy_a", "hammer_tommy_gold", "Wagon0", "Wagon1", "Wagon2"]
	var missed: Array = all.filter(func(n: String) -> bool: return not hit.has(n))
	check("shoot: every mounted man of Hammer's can be shot down", missed.is_empty(), "never hit: %s" % [missed])
	check("shoot: a round over a man's head drops nobody", wild.is_empty(), str(wild))
	for f in gang._falling: lying[f[0]] = [f[2].done, (f[1] as Node3D).position.y, house.inside((f[1] as Node3D).position)]
	check("shoot: each falls to the ground and lies there", lying.size() == hit.size() and lying.values().filter(func(v: Array) -> bool: return not v[0] or absf(v[1]) > 0.05 or v[2]).size() <= 1, str(lying))
	check("shoot: ...for the undertaker to find", buried.size() >= hit.size() - 1 and buried.all(func(b: String) -> bool: return b.begins_with("road_")), str(buried))
	check("shoot: a dead man's gun is silent", fired.keys().all(func(n: String) -> bool: return gang.shots.slice(fired[n]).all(func(s: Array) -> bool: return s[0] != n)), "%d rounds of the gang's" % gang.shots.size())
	check("shoot: horses without riders still touch nobody", r.closest[0] > 0.10, "%.2f m, %s" % r.closest)
	check("shoot: nobody they ride past lies under Rich's or Utah's horse", r.over > 0.25, "%.2f m" % r.over)
	check("shoot: the ride ends at the train all the same", r.ended, "%.1f s" % r.t)


# --- a saved game --------------------------------------------------------------------------------------------------------

func _saved() -> void:
	_mount_up()
	for i in 240: road.step(DT)
	check("save: they have joined him", road.armory.partners_joined and road.armory.gold_coat)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(road.armory.snapshot()))
	road.free()
	var back := Ep2ArmoryState.new()
	back.restore(kept)
	check("save: the fact is in the file", back.partners_joined)
	kept.erase("partners_joined")
	var old := Ep2ArmoryState.new()
	old.restore(kept)
	check("save: an older save has them still to come", not old.partners_joined)
	RenderingServer.render_loop_enabled = false
	road = ROAD.instantiate()
	add_child(road)
	road.set_physics_process(false)
	road.set_process(false)
	road.bind_armory(back)
	road.setup(0, [], 0)
	house = road.house()
	for i in 5: road.step(DT)
	var two: Node3D = road.partners()
	check("save: Continue stands him at the rail with both of them", two != null and two.men.values().all(func(m: Dictionary) -> bool: return m.pair.visible and m.pair.position.distance_to(road.to_house(road._player_pos)) < 9.0))
	check("save: ...nothing is said or given twice, and he may mount at once", two != null and two.said.is_empty() and road._can_remount() and house.renegade.get_meta("coat_off", false))
	road.start_rig()
	var r: Dictionary = await _follow("save: ", Callable())
	check("save: ...and the three ride to the train", r.ended and r.at_end.all(func(d: float) -> bool: return d < 11.0), "%.1f s %s" % [r.t, r.at_end])
	road._on_setup()
	for i in 5: road.step(DT)
	check("save: the road started over stands the three at the rail again", road.partners() != null and road._can_remount() and road._elite.down.is_empty() and road.partners().men.rich.pair.visible)
	road.armory.partners_joined = false
	road._on_setup()
	check("save: a story from before leaves nobody behind", road._elite == null and road.partners() == null)
