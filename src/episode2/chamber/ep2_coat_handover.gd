class_name Ep2CoatHandover
extends Node3D
## Renegade gives Lil Blunt the golden coat between the heist film and the chase. He hurries after him, slips the coat off and holds it out;
## Lil Blunt keeps the use of his legs all the while. The room calls `step` every frame and asks `dressing` whether the gun is down.

enum Part { READY, COMING, GIVING, DONE }

const COSTUME := "res://src/episode2/extras/costume/renegade_no_coat.glb"
const MAPS := "res://src/episode2/extras/costume/renegade_no_coat_%s.jpg"
const LINES := ["RENEGADE: Take my coat. They'll turn those machine guns on you now.", "RENEGADE: It won't stop it all. It'll keep you riding."]
const LINE_S := 2.9
const LEAVES_AT := 0.3                       # seconds after the picture is back he starts down from the block
const WAY_DOWN := [Vector3(6.2, 0.0, 25.2), Vector3(8.05, 0.0, 25.2), Vector3(8.05, 0.0, 22.5)]
const HURRY := 3.8
const GAIN := 2.6                            # faster than Lil Blunt by this much, up to MOST
const MOST := 7.8
const BRISK := 1.5                           # handed up to a man already in the saddle, it goes this much quicker
const WALK_TO := 2.2                         # above this pace he runs
const LOST_M := 7.0                          # further back than this, and out of sight, he has caught up as far as BEHIND_M
const BEHIND_M := 4.5
const AHEAD := 1.55                          # where he stands to give it, off Lil Blunt's eye
const ASIDE := 0.30
const RUN_LEAD := 0.75                       # ...and further on the more he runs
const NEAR := 0.75
const GAZE_M := 14.0
const CRUMB := 0.4
## The giving, seconds: the coat is off his back, it is held out, it goes over, it is on.
const OFF_S := 0.6
const HELD_S := 1.6
const OVER_S := 2.2
const ON_S := 2.5
const GUN_DOWN := Vector2(0.15, 2.3)
const COLLAR := Vector3(0.0, 1.53, -0.03)    # on his back
const SCUFF_AT := Vector3(0.125, -0.28, 0.0)

var part: int = Part.READY
var given_at: Vector3 = Vector3.INF          # gate-readable: where Lil Blunt stood when it was his
var seen_giving: float = 0.0                 # gate-readable: seconds the coat was in his view while it was given
var _t: float = 0.0
var _trail: Array[Vector3] = []
var _way: Array[Vector3] = []
var _last: Vector3 = Vector3.INF
var _coat: MeshInstance3D = null
var _scuff_front: float = 0.0
var _hand: Ep2AskHand = null
var _palm: BoneAttachment3D = null           # his right hand with the reach laid over the clip
var _worn_mesh: Mesh = null
var _worn_mat: Material = null
var _bare_mesh: Mesh = null
var _bare_mat: StandardMaterial3D = null
var _gaze: float = NAN                       # where he looks from the standing horse
var _prep: int = 0
var _swatch: Node3D = null                   # crumbs of the new cloth on the stage, drawn behind the film so their shaders are ready
var _line: int = -1                          # the last line he has said; he starts with the coat off his back
var _line_left: float = 0.0


## Made the first time the room asks.
static func of(room: Node) -> Ep2CoatHandover:
	var h := room.get_node_or_null("CoatHandover") as Ep2CoatHandover
	if h == null:
		h = Ep2CoatHandover.new()
		h.name = "CoatHandover"
		room.add_child(h)
	return h


## Lil Blunt's hands are on the coat, not the gun.
func dressing() -> bool:
	return part == Part.GIVING and _t > GUN_DOWN.x and _t < GUN_DOWN.y


## Renegade is still coming with the coat's words, or saying them.
func speaking() -> bool:
	return part == Part.GIVING or (_line >= 0 and (_line < LINES.size() - 1 or _line_left > 0.0))


func step(delta: float, room: AuctionRoadChamber) -> void:
	var house: Ep2AuctionHouse = room.house()
	if house == null or not house.built or house.renegade == null or not Ep2Extras.has(COSTUME):
		return
	var man: Ep2TownFolk = house.renegade
	var after: Ep2HeistAftermath = house.aftermath
	if after == null or not after.staged:
		if part != Part.READY:
			_start_over(man)
		if room.armory.gold_coat and _prep < 3:
			_prepare(man, room)
		_wear(man, not room.armory.gold_coat)
		house.coat_due = false
		return
	if _prep < 4:
		_prepare(man, room)
		return
	if not after.released and not Ep2GoldCoat.worn:
		var bare: Array = Ep2GoldCoat.untailored()
		if not bare.is_empty():
			Ep2GoldCoat.tailor(bare[0])
			return
	if after.released and _swatch != null:
		_swatch.queue_free()
		_swatch = null
	_talk(delta, room)
	if part == Part.DONE:
		return
	if room.armory.gold_coat or man.dead:
		_wear(man, not room.armory.gold_coat)
		_finish(house)
		return
	house.coat_due = true
	if not after.released:
		return
	var p: Vector3 = room.to_house(room._player_pos)
	var pace: float = 0.0 if _last == Vector3.INF else Vector2(p.x - _last.x, p.z - _last.z).length() / maxf(delta, 0.0001)
	_last = p
	if _trail.is_empty() or _trail[-1].distance_to(p) > CRUMB:
		_trail.append(p * Vector3(1, 0, 1))
	_t += delta
	if room._chase_t >= 0.0:
		_hold_horse(man, room, delta)
	match part:
		Part.READY:
			if _t >= LEAVES_AT:
				part = Part.COMING
				_way.assign(WAY_DOWN)
		Part.COMING:
			_come(man, house, room, p, pace)
		Part.GIVING:
			_give(man, house, room, p, pace, delta)


## In the saddle already: the horse stands until he has the coat, and he looks round to the man who brings it.
func _hold_horse(man: Ep2TownFolk, room: AuctionRoadChamber, delta: float) -> void:
	room._chase_t = 0.0
	if is_nan(_gaze):
		_gaze = room._look_yaw
	var to: Vector3 = man.global_position - room._player_pos
	if Vector2(to.x, to.z).length() < GAZE_M:
		_gaze = lerp_angle(_gaze, atan2(to.x, to.z), clampf(delta * 5.0, 0.0, 1.0))
	room._look_yaw = _gaze


## The costume and his running step are read while the film covers the screen, one thing a frame.
func _prepare(man: Ep2TownFolk, room: AuctionRoadChamber) -> void:
	_prep += 1
	match _prep:
		1:
			var set_: Node = (load(COSTUME) as PackedScene).instantiate()
			_bare_mesh = (set_.find_child("ShirtSleeves", true, false) as MeshInstance3D).mesh
			_coat = MeshInstance3D.new()
			_coat.name = "GoldCoat"
			_coat.mesh = (set_.find_child("EmptyCoat", true, false) as MeshInstance3D).mesh
			_coat.visible = false
			add_child(_coat)
			set_.free()
		2:
			var body: MeshInstance3D = _body(man)
			if body == null:
				return
			_worn_mesh = body.mesh
			_worn_mat = body.get_active_material(0)
			_bare_mat = _worn_mat.duplicate() as StandardMaterial3D
			_bare_mat.resource_name = "RenegadeShirtSleeves"
			_bare_mat.albedo_texture = load(MAPS % "albedo") as Texture2D
			_bare_mat.normal_texture = load(MAPS % "normal") as Texture2D
			_bare_mat.metallic_texture = load(MAPS % "orm") as Texture2D
			_bare_mat.roughness_texture = _bare_mat.metallic_texture
			if _bare_mat.ao_enabled:
				_bare_mat.ao_texture = _bare_mat.metallic_texture
			var cloth := _worn_mat.duplicate() as StandardMaterial3D
			cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
			_coat.material_override = cloth
			_scuff(_coat)
		3:
			Ep2AuctionHouse.lend(man, Ep2AuctionHouse.DUDE, {"Run": "run_001"})
			_hand = Ep2AskHand.add_to(man)
			if _hand != null:
				_hand.upper_dir = Vector3(0.22, -0.12, 0.90)
				_hand.fore_dir = Vector3(-0.05, 0.42, 0.90)
				var sk: Skeleton3D = _hand.get_skeleton()
				_palm = BoneAttachment3D.new()
				_palm.name = "CoatHand"
				_palm.bone_name = sk.get_bone_name(Ep2AskHand.find_arm(sk)[2])
				sk.add_child(_palm)
		4:
			_swatch = Node3D.new()
			_swatch.name = "ClothSwatch"
			add_child(_swatch)
			_swatch.global_position = room.from_house(Ep2AuctionHouse.RENEGADE_MARK + Vector3(0.0, 0.05, -0.5))
			_swatch.scale = Vector3.ONE * 0.02
			var coat := _coat.duplicate() as MeshInstance3D
			coat.visible = true
			_swatch.add_child(coat)
			for n in room._vm.rifle.find_children("*", "MeshInstance3D", true, false):
				if n.is_in_group(Ep2GoldCoat.GROUP):
					Ep2GoldCoat.tailor(n)
					for piece in [Ep2GoldCoat.SLEEVE, Ep2GoldCoat.SHIRT]:
						var crumb := (n.get_node(piece) as MeshInstance3D).duplicate() as MeshInstance3D
						crumb.visible = true
						_swatch.add_child(crumb)


static func _body(man: Ep2TownFolk) -> MeshInstance3D:
	for n in man.model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.skin != null and mi.mesh != null and not "mouth" in mi.name.to_lower():
			return mi
	return null


## Renegade with his coat on, or in the waistcoat and shirt sleeves that were under it.
func _wear(man: Ep2TownFolk, coat_on: bool) -> void:
	if _bare_mat == null or _worn_mesh == null:
		return
	var body: MeshInstance3D = _body(man)
	var want: Mesh = _worn_mesh if coat_on else _bare_mesh
	if body == null or body.mesh == want:
		return
	body.mesh = want
	body.set_surface_override_material(0, null if coat_on else _bare_mat)
	man.set_meta("coat_off", not coat_on)


## The one mark on it: a round scorched into the left breast.
func _scuff(coat: MeshInstance3D) -> void:
	var front: float = 0.0
	for v: Vector3 in coat.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(v.x - SCUFF_AT.x) < 0.03 and absf(v.y - SCUFF_AT.y) < 0.04:
			front = maxf(front, v.z)
	var mark := MeshInstance3D.new()
	mark.name = "Scuff"
	var q := QuadMesh.new()
	q.size = Vector2(0.075, 0.06)
	mark.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = Ep2BulletWounds._stain_texture()
	m.albedo_color = Color(0.09, 0.06, 0.04)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.9
	mark.material_override = m
	mark.position = Vector3(SCUFF_AT.x, SCUFF_AT.y, front + 0.005)
	mark.rotation.z = 0.5
	coat.add_child(mark)


## His second line follows the first.
func _talk(delta: float, room: AuctionRoadChamber) -> void:
	if _line < 0:
		return
	_line_left -= delta
	if _line_left <= 0.0 and _line < LINES.size() - 1:
		_line += 1
		_say(room)


## Through the room's speech; a line that has no recording yet is written on the screen.
func _say(room: AuctionRoadChamber) -> void:
	var line: String = LINES[_line]
	_line_left = room._caption(line, LINE_S)
	if not Ep2Speech.voiced(Ep2Speech.line_id(line)):
		room._hud.toast(line, LINE_S, Ep2FpsHud.Token.NONE, true)


## He comes after Lil Blunt: down the steps, then the way Lil Blunt went, then round to where he can be seen.
func _come(man: Ep2TownFolk, house: Ep2AuctionHouse, room: AuctionRoadChamber, p: Vector3, pace: float) -> void:
	var here: Vector3 = man.position * Vector3(1, 0, 1)
	var flat: Vector3 = p * Vector3(1, 0, 1)
	_slip_closer(man, room, flat)
	here = man.position * Vector3(1, 0, 1)
	var spot: Vector3 = _giving_spot(room, house, flat, pace)
	var speed: float = clampf(pace + GAIN, HURRY, MOST) if room._chase_t < 0.0 else MOST      # a man in the saddle is waiting for him
	if not _way.is_empty():
		if here.distance_to(_way[0]) < 0.35:
			_way.pop_front()
	if _way.is_empty():
		while _trail.size() > 1 and (here.distance_to(_trail[0]) < 0.6 or flat.distance_to(here) < 4.0):
			_trail.pop_front()
	var goal: Vector3 = _way[0] if not _way.is_empty() else (spot if _trail.size() <= 1 else _trail[0])
	_go(man, house, goal, speed)
	var close: bool = _way.is_empty() and here.distance_to(spot) < NEAR
	if close:
		part = Part.GIVING
		_t = 0.0
		_wear(man, false)
		_coat.visible = true
		if _hand != null:
			_hand.ask(ON_S)
		_line = 0
		_say(room)


## Out of Lil Blunt's sight and far behind, he has made up the ground along the way Lil Blunt took.
func _slip_closer(man: Ep2TownFolk, room: AuctionRoadChamber, p: Vector3) -> void:
	var here: Vector3 = man.position * Vector3(1, 0, 1)
	if here.distance_to(p) < (LOST_M if room._chase_t < 0.0 else BEHIND_M) or _trail.size() < 4:
		return
	var look: Vector3 = _look(room)
	var at: int = _trail.size() - 1
	while at > 0 and _trail[at].distance_to(p) < BEHIND_M:
		at -= 1
	var there: Vector3 = _trail[at]
	if there.distance_to(p) < BEHIND_M or there.distance_to(p) > here.distance_to(p) - 1.0:
		return
	if (here - p).normalized().dot(look) > 0.05 or (there - p).normalized().dot(look) > 0.05:
		return
	_way.clear()
	_trail = _trail.slice(at)
	man.place(there + Vector3(0, room.house().stage_floor(there), 0))


static func _look(room: AuctionRoadChamber) -> Vector3:
	return room.to_house(room._player_pos + Vector3(sin(room._look_yaw), 0.0, cos(room._look_yaw))) * Vector3(1, 0, 1) - room.to_house(room._player_pos) * Vector3(1, 0, 1)


## Ahead of Lil Blunt's eye and a little to the left, on open floor.
static func _giving_spot(room: AuctionRoadChamber, house: Ep2AuctionHouse, p: Vector3, pace: float) -> Vector3:
	var look: Vector3 = _look(room).normalized()
	var left: Vector3 = Vector3.UP.cross(look)
	var far: float = AHEAD + (0.5 if room._mounted and not room._hitched else 0.0) + RUN_LEAD * minf(pace / Ep2Interlude.RUN_SPEED, 1.0)
	return house.collide(p + look * far + left * ASIDE) * Vector3(1, 0, 1)


func _go(man: Ep2TownFolk, house: Ep2AuctionHouse, goal: Vector3, speed: float) -> void:
	man.walk_clip = "Run" if speed > WALK_TO else "Walk"
	man.walk_to(Vector3(goal.x, house.stage_floor(goal), goal.z), speed)
	man._follow_ground = true                        # the goal moves with Lil Blunt: his boots take each step under them


func _give(man: Ep2TownFolk, house: Ep2AuctionHouse, room: AuctionRoadChamber, p: Vector3, pace: float, delta: float) -> void:
	var flat: Vector3 = p * Vector3(1, 0, 1)
	var spot: Vector3 = _giving_spot(room, house, flat, pace)
	var off: float = (man.position * Vector3(1, 0, 1)).distance_to(spot)
	if _t < OVER_S and (pace > 0.4 or off > 1.2):
		_go(man, house, spot, clampf(pace + off * 1.5, 1.0, MOST))
		var to_him: Vector3 = flat - man.position       # running, he is turned toward Lil Blunt
		man.rotation.y = lerp_angle(man.rotation.y, lerp_angle(man.facing, atan2(to_him.x, to_him.z), 0.62), smoothstep(0.0, 0.4, _t))
	else:
		man.stop()
		man.face_point(flat)
	if room._mounted and not room._hitched:
		_t += delta * (BRISK - 1.0)
	_carry(man, room)
	if _in_view(room, _coat.global_position + Vector3.DOWN * 0.4):
		seen_giving += delta
	if _t >= OVER_S and not room.armory.gold_coat:
		given_at = p
		Ep2GoldCoat.follow(room.armory)
		room.armory.put_on_gold_coat()
	if _t >= ON_S:
		_finish(house)


## The coat from his shoulders to his hand, held out by the collar, then over to Lil Blunt and round him.
func _carry(man: Ep2TownFolk, room: AuctionRoadChamber) -> void:
	var cam: Transform3D = room._camera.global_transform
	var back := Transform3D(man.global_basis.orthonormalized(), man.global_transform * COLLAR)
	var hand: Vector3 = back.origin + man.global_basis.z * 0.5 + Vector3.DOWN * 0.1
	if _palm != null:
		hand = _palm.global_position + Vector3.UP * 0.05
	var to_him: Vector3 = (cam.origin - hand) * Vector3(1, 0, 1)
	var faces := Basis(Vector3.UP, atan2(to_him.x, to_him.z) + 0.25 + 0.06 * sin(_t * 5.0))
	var held := Transform3D(faces, hand + to_him.normalized() * 0.12)
	var over := Transform3D(Basis(Vector3.UP, atan2(to_him.x, to_him.z) + PI), cam.origin + Vector3.DOWN * 0.10 - cam.basis.z * 0.32)
	if _t < OFF_S:
		var k: float = smoothstep(0.0, OFF_S, _t)
		var at: Transform3D = back.interpolate_with(held, k)
		at.origin += man.global_basis.x * -0.34 * sin(k * PI)
		_coat.global_transform = at
	elif _t < HELD_S:
		_coat.global_transform = held
	else:
		_coat.global_transform = held.interpolate_with(over, smoothstep(HELD_S, OVER_S, _t))
	_coat.visible = _t < OVER_S


static func _in_view(room: AuctionRoadChamber, at: Vector3) -> bool:
	var cam: Camera3D = room._camera
	return cam != null and cam.is_position_in_frustum(at)


func _finish(house: Ep2AuctionHouse) -> void:
	part = Part.DONE
	house.coat_due = false
	if _coat != null:
		_coat.visible = false
	if not house.renegade.dead:
		house.renegade.stop()
		house.renegade.walk_clip = "Walk"


func _start_over(man: Ep2TownFolk) -> void:
	part = Part.READY
	_t = 0.0
	_trail.clear()
	_way.clear()
	_last = Vector3.INF
	_gaze = NAN
	given_at = Vector3.INF
	seen_giving = 0.0
	_line = -1
	_line_left = 0.0
	man.walk_clip = "Walk"
	if _hand != null:
		_hand.lower()
	if _coat != null:
		_coat.visible = false
