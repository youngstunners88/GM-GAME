class_name Ep2AuctionEarly
extends Node3D
## The auction grounds as the lake trail sees them until the road room is built, all where AuctionRoadChamber puts them. Before the river
## battle is won a timber bar closes the road and the two claim men send him back; after it (`open_road`) the farmer's donkey cart stands there.

const NAME := "AuctionEarly"
const BAR_S := AuctionRoadChamber.CLAIM_S
const STOP_S := BAR_S - 7.0                        # the horse's nose stays short of the clerk
const HAIL_S := BAR_S - 16.0
const REARM_S := BAR_S - 45.0                      # ridden back this far, the men will hail him again
const LANE_HALF := 4.0                             # how far off the road's crown he may ride, clear of the shade trees' beds
const TURN_RATE := 1.5                             # rad/s, a horse brought round
const LEAD_BACK := 9.0                             # metres ridden back before he has the reins again
const LEAD_SPEED := 3.0
const FOLK_NEAR := 140.0
const LINES := [
	["road_early_clerk_1", "CLAIM CLERK", "Whoa there, rider. You're way too early. There's no auction yet, and nobody goes through to the grounds.", 0],
	["road_early_officer_1", "CERTIFICATE OFFICER", "Way too early, friend. Settle your business at Logan's Lake and down on the river first, then come back.", 1],
	["road_early_clerk_2", "CLAIM CLERK", "Turn that horse around. The lake is back the way you came.", 0],
]
const SHUT_LINE := "The auction road is barred. Come back after the river battle."

enum Talk { APPROACH, TALKING, TURNING, DONE }
var talk: int = Talk.APPROACH
var wagon: Ep2RoadCart                             # hidden until the road is open
var is_open: bool = false
var clerk: Ep2TownFolk
var officer: Ep2TownFolk
var said: Array = []                               # ids spoken, in order
var down: Dictionary = {}                          # node name -> true once shot
var _line: int = -1
var _line_t: float = 0.0
var _led: float = 0.0
var _rig: AuctionRoadChamber                       # used as the builder of its own pieces; never in the tree, never played
var _hud: Object
var _voice: AudioStreamPlayer                       # the line being said


func _init() -> void:
	name = NAME
	transform = AuctionRoadChamber.trail_xform().affine_inverse()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_drop_rig()


func steps() -> Array:
	return [_begin, _road, _props, _markers, _gate, _hall, _shade, _bar, _claim_cart, _men, _men, _drop_rig]


func _begin() -> void:
	_rig = AuctionRoadChamber.new()
	_rig._visuals = self


func _drop_rig() -> void:
	if is_instance_valid(_rig):
		_rig._visuals = null
		_rig.free()
	_rig = null


func _road() -> void: _rig.draw_road()
func _props() -> void: await _rig._road_props()
func _markers() -> void: _rig._far_markers()
func _gate() -> void: _rig._build_gate()
func _shade() -> void: await _rig._build_shade_trees()


func _hall() -> void:
	if not Ep2Extras.has(Ep2AuctionHouse.KIT):
		return
	await Ep2Slice.warm(Ep2AuctionHouse.KIT)
	var hall: Node3D = Ep2AuctionHouse.far_shell()
	hall.name = "AuctionHouse"
	hall.transform = AuctionRoadChamber.porch_transform()
	add_child(hall)


func _claim_cart() -> void:
	await _rig._build_wagon()
	wagon = _rig._cart
	wagon.visible = is_open


## The river battle is won: the bar comes down for good and the man with the donkey stands at the claim office.
func open_road() -> void:
	if is_open:
		return
	is_open = true
	talk = Talk.DONE
	var bar: Node = get_node_or_null("RoadBar")
	if bar != null:
		bar.queue_free()
		(bar as Node3D).visible = false
	if is_instance_valid(wagon):
		wagon.visible = true


## The bar across the road where the claim wagon stands later: two posts, a pole and the claim office's own board.
func _bar() -> void:
	if is_open:
		return
	var bar := Node3D.new()
	bar.name = "RoadBar"
	add_child(bar)
	bar.position = _rig.at(BAR_S)
	bar.rotation.y = AuctionRoadChamber.ROAD_YAW
	var wood: StandardMaterial3D = Ep2GoldTown._tex_mat("", Color(0.62, 0.46, 0.32), 0.9, Ep2GoldTown.TIMBER_TEX)
	var half: float = AuctionRoadChamber.ROAD_HALF + 0.5
	for side in [-1.0, 1.0]:
		_rig._box(Vector3(0.22, 1.5, 0.22), Vector3(side * half, 0.75, 0.0), wood, bar)
	_rig._box(Vector3(half * 2.0 + 0.8, 0.16, 0.16), Vector3(0.0, 1.2, -0.19), wood, bar)
	var board: Node3D = Ep2PaintedSign.board("CLAIMOFFICE", 1.9)
	if board != null:
		board.position = Vector3(1.4, 1.2, -0.3)
		board.rotation.y = PI
		bar.add_child(board)


func _men() -> void:
	await Ep2Slice.warm(AuctionRoadChamber.clerk_model_path() if clerk == null else AuctionRoadChamber.officer_model_path())
	if clerk == null and Ep2Extras.has(AuctionRoadChamber.clerk_model_path()):
		clerk = _rig._person("ClaimClerk", AuctionRoadChamber.clerk_model_path(), _rig.at(AuctionRoadChamber.CLAIM_S - 2.6, -2.2))
	elif officer == null and Ep2Extras.has(AuctionRoadChamber.officer_model_path()):
		officer = _rig._person("CertificateOfficer", AuctionRoadChamber.officer_model_path(),
			_rig.at(AuctionRoadChamber.CLAIM_S + 0.5, AuctionRoadChamber.OFFICER_D))


func men() -> Array:
	return [clerk, officer].filter(func(m: Variant) -> bool: return is_instance_valid(m) and not down.has((m as Node).name))


## Where he is on this road: x = metres from the fork, y = metres right of the crown (`p` in the trail's frame).
static func on_road(p: Vector3) -> Vector2:
	var q: Vector3 = AuctionRoadChamber.from_trail(p)
	var yaw: float = AuctionRoadChamber.ROAD_YAW
	return Vector2(q.dot(Vector3(sin(yaw), 0.0, cos(yaw))), q.dot(Vector3(cos(yaw), 0.0, -sin(yaw))))


static func to_trail(at: Vector2) -> Vector3:
	var yaw: float = AuctionRoadChamber.ROAD_YAW
	return AuctionRoadChamber.to_trail(Vector3(sin(yaw), 0.0, cos(yaw)) * at.x + Vector3(cos(yaw), 0.0, -sin(yaw)) * at.y)


func holds_him() -> bool:
	return talk == Talk.TALKING


func turns_him() -> bool:
	return talk == Talk.TURNING


## One frame of the men and their talk. `s` is his distance down this road, or -1 while he is on the trail.
func step(delta: float, s: float, player: Vector3, hud: Object) -> void:
	_hud = hud
	var here: Vector3 = AuctionRoadChamber.from_trail(player)
	for m in [clerk, officer]:
		if not is_instance_valid(m) or here.distance_to(m.position) > FOLK_NEAR:
			continue
		if not down.has(m.name) and here.distance_to(m.position) < 30.0:
			m.face_point(here)
		m.step(delta)
	if is_open:
		if is_instance_valid(wagon) and here.distance_to(wagon.position) < FOLK_NEAR:
			wagon.advance_motion(delta, 0.0)
		return
	match talk:
		Talk.APPROACH:
			if s >= HAIL_S:
				if men().is_empty():
					talk = Talk.DONE
					_tell(SHUT_LINE)
				else:
					talk = Talk.TALKING
					_line = -1
					_next_line()
		Talk.TALKING:
			_line_t -= delta
			if _line_t <= 0.0:
				_next_line()
		Talk.DONE:
			if s < REARM_S:
				talk = Talk.APPROACH


## The horse is brought round and led back: [heading, speed] for this frame (road heading in the trail's frame, its axes are shared).
func lead_back(delta: float, yaw: float) -> Array:
	var back: float = wrapf(AuctionRoadChamber.ROAD_YAW + PI, -PI, PI)
	var turned: float = rotate_toward(yaw, back, TURN_RATE * delta)
	var speed: float = LEAD_SPEED if absf(angle_difference(turned, back)) < 0.5 else 0.0
	_led += speed * delta
	if _led >= LEAD_BACK:
		talk = Talk.DONE
	return [turned, speed]


func _next_line() -> void:
	_line += 1
	while _line < LINES.size() and _speaker(int(LINES[_line][3])) == null:
		_line += 1
	if _line >= LINES.size():
		_led = 0.0
		talk = Talk.TURNING if not men().is_empty() else Talk.DONE
		_tell("Way too early for the auction. Ride to Logan's Lake and win the river battle first.")
		return
	var row: Array = LINES[_line]
	var id: String = row[0]
	var text: String = "%s: %s" % [row[1], row[2]]
	_line_t = Ep2Speech.pace(id, text)
	said.append(id)
	_speaker(int(row[3])).gesture("Talk")
	var take: AudioStream = Ep2TownVoiceBank.stream(id)
	if take != null:
		AudioManager.play_voice(id, take)
		_voice = AudioManager._voice_player
		AudioManager.duck_for_speech(_line_t)
	else:
		_tell("%s: \"%s\"" % [str(row[1]).capitalize(), row[2]])
	if _hud != null:
		_hud.speech(text, _line_t, take != null)


func _speaker(who: int) -> Ep2TownFolk:
	var m: Ep2TownFolk = [clerk, officer][who]
	return m if is_instance_valid(m) and not down.has(m.name) else null


func _tell(text: String) -> void:
	if _hud != null:
		_hud.objective = text


## The nearest man on this line within `reach` (world space): [distance, man], or [].
func man_on_line(eye: Vector3, dir: Vector3, reach: float) -> Array:
	var best: Array = []
	for m in men():
		var centre: Vector3 = (m as Node3D).global_position + Vector3(0, 1.0, 0)
		var t: float = (centre - eye).dot(dir)
		if t > 0.0 and t < reach and (best.is_empty() or t < float(best[0])):
			var off: Vector3 = eye + dir * t - centre
			if Vector2(off.x, off.z).length() < 0.42 and absf(off.y) < 0.95:
				best = [t, m]
	return best


func shoot(m: Ep2TownFolk) -> void:
	down[m.name] = true
	m.fall_dead()
	if talk == Talk.TALKING or talk == Talk.TURNING:
		talk = Talk.DONE                             # nobody talks on over a dead man
		if is_instance_valid(_voice):
			_voice.stop()
		_tell(SHUT_LINE)


## A man shot here stays dead when the road itself opens.
func pass_on(road: AuctionRoadChamber) -> void:
	for pair in [["ClaimClerk", "clerk", road._clerk], ["CertificateOfficer", "claimant", road._claimant]]:
		if down.has(StringName(pair[0])) and is_instance_valid(pair[2]) and not road._down.has(pair[1]):
			road._down[(pair[2] as Node).name] = true
			road._down[pair[1]] = true
			(pair[2] as Ep2TownFolk).fall_dead()
