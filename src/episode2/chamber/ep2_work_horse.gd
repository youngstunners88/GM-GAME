class_name Ep2WorkHorse
extends Node3D
## The horse Dude lends out to work. It has one keeper at a time: nobody, Dude, or the man who came for it, and whoever has it leads it by
## a rope from the bit. It is never the horse Lil Blunt may ride away on and never Dude's own. Let go of on the road, it walks home.

const LENDS: Array = [3, 2]                   # the yard's horses that may go out, best first
## Hitched at the Stockpile: the horse's middle, the rail its nose is at, and where a man ties and unties it.
const HITCH_AT := Vector3(13.9, 0.0, 1464.5)
const HITCH_YAW := 0.0
const RAIL_AT := Vector3(15.35, 0.0, 1464.5)
const RAIL_STAND := Vector3(14.7, 0.0, 1463.1)
const KNOT := Vector3(15.35, 1.0, 1464.2)
const BIT := Vector3(1.077, 1.412, 0.027)     # the middle of the bit, rest space
const SLACK := 1.75                           # metres from whoever leads to the horse's middle when it stands behind him
const TAUT := 3.0                             # ...and where he has to wait for it
const TURN := deg_to_rad(75.0)
const WALK := 0.95                            # Dude with it
const ALONE := 1.05                           # the horse by itself
const CATCH := 1.0                            # s his hand takes to the bit, with the rope in it at the end
const REACH_OUT := 0.5
## Dude beside the man he serves: along the yard toward the gate, and to the side the horse's place is on. He stands clear of the line from
## its head to the other man's hand, whichever way the rope goes.
const GIVES_AT := Vector2(-0.75, 1.10)
const TAKES_AT := Vector2(0.50, 1.15)
const MINDS := 3.0                            # a horse Lil Blunt stands this close to is not taken from under his nose
const PATIENT := 20.0                         # s it waits for somebody in front of it before it goes by
## Dude's right hand, in his own space: leading, and held out to the other man.
const LEADS := Vector3(-0.27, 1.00, 0.20)
const OFFERS := Vector3(-0.12, 1.16, 0.50)
const DUDES := ["fetch", "bring", "offer", "receive", "keep", "stable"]

var yard: Ep2StableYard
## home | asked | fetch | bring | offer | out | hitched | receive | keep | stable | loose
var at: String = "home"
var horse: int = -1
var man: Node3D = null                        # the man it is for, or who has it
var meet := Vector3.ZERO                      # where that man stands to take it or give it back, yard space
var holding: bool = false                     # Dude has the rope
var offered: float = 0.0                      # 0..1 Dude's hand is out to the other man
var head: String = ""                         # what Dude's head says while he listens: "", "nod", "shake"
var way: Array = []                           # the loose horse's way home, yard space
var mps: float = 0.0
var _homeward: bool = false                   # once caught it goes back to its place, not to the man
var _catch: float = 0.0
var _w: float = 0.0
var _head_w: float = 0.0
var _head_t: float = 0.0
var _goal := Vector3.INF
var _pause: float = 0.0
var _round := Vector3.INF
var _leg: int = 0
var _blocked: float = 0.0
var _grip := Vector3.ZERO                     # Dude's hand on the rope, yard space
var _frame: Ep2HorseFrame = null
var _rope: ImmediateMesh


static func open(where: Ep2StableYard, walls: Array) -> Ep2WorkHorse:
	if where.horses.size() < 8 or where.actors.is_empty(): return null
	var w := Ep2WorkHorse.new()
	w.name = "WorkHorse"
	w.yard = where
	w.process_priority = Ep2ReinHand.LATE
	where.add_child(w)
	w._build(walls)
	w.settle()
	return w


func _build(walls: Array) -> void:
	var wood: StandardMaterial3D = yard._wood()
	var rail := Node3D.new()
	rail.name = "HitchRail"
	add_child(rail)
	rail.position = RAIL_AT
	for z in [-0.8, 0.8]:
		yard._part(rail, "HitchPost", Vector3(0.0, 0.55, z), Vector3(0.13, 1.1, 0.13), wood)
	yard._part(rail, "HitchBar", Vector3(0.0, 1.0, 0.0), Vector3(0.10, 0.10, 2.0), wood)
	walls.append([Vector2(RAIL_AT.x, RAIL_AT.z - 1.0), Vector2(RAIL_AT.x, RAIL_AT.z + 1.0)])
	var mi := MeshInstance3D.new()
	mi.name = "LeadRope"
	_rope = ImmediateMesh.new()
	mi.mesh = _rope
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-60.0, -2.0, 1150.0), Vector3(120.0, 8.0, 360.0))
	add_child(mi)


# --- whose it is ------------------------------------------------------------------------------------------------------------------


## This horse is spoken for.
func has(i: int) -> bool:
	return at != "home" and i == horse


func body() -> Node3D:
	return yard.horses[horse] if horse >= 0 else null


## Out of Dude's hands and his yard.
func away() -> bool:
	return at in ["out", "hitched", "loose"]


func led_by(who: Node3D) -> bool:
	return at == "out" and man == who


func _dude() -> Ep2TownFolk:
	if yard.actors.is_empty(): return null
	var who: Ep2TownFolk = yard.actors[0]
	return who if is_instance_valid(who) and not who.dead else null


## A living horse that is nobody's business now, -1 when there is none.
func available(player: Vector3) -> int:
	if at != "home" or _dude() == null: return -1
	var spare: int = -1
	for i in LENDS:
		if not yard._horse_alive(i) or not yard.horses[i].visible or yard._leads.has(i): continue
		if i == yard._taken or i == yard._chosen_horse or i == yard._rail_horse: continue
		if player.distance_to(yard.horses[i].global_position) < MINDS: continue
		if yard.hand != null and yard.hand.task == "brush" and int(yard.hand.goal.get("horse", -1)) == i:
			spare = i if spare < 0 else spare
			continue
		return i
	return spare


## Put one by for `who`, who stands at `where` (world).
func reserve(who: Node3D, where: Vector3, player: Vector3) -> bool:
	var i: int = available(player)
	if i < 0: return false
	_take_up(i)
	at = "asked"
	man = who
	meet = yard.to_local(where)
	_homeward = false
	return true


func _take_up(i: int) -> void:
	horse = i
	_frame = Ep2HorseFrame.of(yard.horses[i])
	mps = 0.0
	_blocked = 0.0
	_catch = 0.0
	_goal = Vector3.INF
	_leg = 0


## Still on its way to him.
func promised(who: Node3D) -> bool:
	return man == who and at in ["asked", "fetch", "bring", "offer"] and not _homeward


func bring() -> void:
	if at == "asked":
		at = "fetch"
		_goal = Vector3.INF


## The man takes the rope out of Dude's hand.
func pass_to() -> void:
	if at != "offer": return
	at = "out"
	holding = false
	GameManager.ep2_work_horse = horse
	yard._sfx3d("horse_tack_1", body().position + Vector3(0, 1.4, 0), -10.0, 16.0)


## Dude comes for the horse the man has brought back...
func receive(where: Vector3) -> void:
	if at == "out":
		meet = yard.to_local(where)
		at = "receive"
		offered = 0.0
		_goal = Vector3.INF


## ...and has it.
func take_back() -> void:
	if at != "receive": return
	at = "keep"
	holding = true
	GameManager.ep2_work_horse = -1
	yard._sfx3d("horse_tack_1", body().position + Vector3(0, 1.4, 0), -10.0, 16.0)


## The man has no more to do with it: it goes back to its place by whoever's hand it is in.
func release() -> void:
	man = null
	offered = 0.0
	match at:
		"asked": _home()
		"fetch", "bring", "offer", "keep":
			_homeward = true
			if holding:
				at = "stable"
				_leg = 0
			elif not _in_place():
				at = "fetch"
			else:
				_home()
			_goal = Vector3.INF
		"receive", "out": let_go([])


## Nobody has hold of it any more: it walks home along `path` (yard space).
func let_go(path: Array) -> void:
	if not at in ["out", "receive", "hitched"]: return
	man = null
	holding = false
	offered = 0.0
	GameManager.ep2_work_horse = -1
	at = "loose"
	way = path.duplicate()
	var home: Array = yard.HORSES[horse]
	way.append((home[0] as Vector3) - _nose(float(home[1])) * 1.7)


func hitch() -> void:
	if at != "out": return
	at = "hitched"
	man = null


func unhitch(who: Node3D) -> void:
	if at != "hitched": return
	at = "out"
	man = who
	mps = 0.0


func horse_died(i: int) -> void:
	if not has(i): return
	GameManager.ep2_work_horse = -1
	_forget()


func _home() -> void:
	if horse >= 0: yard._play_horse(horse, str(yard.HORSES[horse][2]), 1.0, 0.8)
	_forget()


func _forget() -> void:
	at = "home"
	horse = -1
	man = null
	holding = false
	offered = 0.0
	way.clear()
	mps = 0.0


## The yard as the save has it: a horse that was out is at the Stockpile's rail, and nowhere else.
func settle() -> void:
	if at != "home":
		var h: Node3D = body()
		h.position = yard.HORSES[horse][0]
		h.rotation.y = float(yard.HORSES[horse][1])
		_home()
	var i: int = GameManager.ep2_work_horse
	if i < 0: return
	if not i in LENDS or not yard._horse_alive(i) or i == yard._taken:
		GameManager.ep2_work_horse = -1
		return
	_take_up(i)
	at = "hitched"
	body().position = _ground(HITCH_AT)
	body().rotation.y = HITCH_YAW
	yard._play_horse(i, "horse_stand", 1.0, 0.0)
	yard._move_solid(body())


# --- the horse's own walk -----------------------------------------------------------------------------------------------------------


static func _nose(yaw: float) -> Vector3:
	return Basis(Vector3.UP, yaw).x


static func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, Ep2GoldTown.ground_y(p) if p.z > 1300.0 else 0.0, p.z)


static func _gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## It hangs too far back on the rope: whoever leads it waits.
func lagging(leader: Vector3) -> bool:
	return _gap(leader, body().position) > TAUT


## It follows `leader` on a slack rope.
func trail(delta: float, leader: Vector3) -> void:
	if horse < 0: return
	var n: int = maxi(1, ceili(delta / 0.1))
	for _k in n:
		var gap: float = _gap(leader, body().position) - SLACK
		_walk_on(delta / n, leader, clampf(gap * 2.2, 0.0, 1.7), gap > 0.12)
	yard._move_solid(body())


func _walk_on(dt: float, to: Vector3, want: float, turns: bool) -> void:
	var h: Node3D = body()
	var d: Vector3 = to - h.position
	var err: float = wrapf(atan2(-d.z, d.x) - h.rotation.y, -PI, PI) if turns else 0.0
	_blocked = _blocked + dt if _somebody_ahead() else 0.0
	if _blocked > 0.0 and _blocked < PATIENT:
		want = 0.0
	var turned: float = clampf(err * 2.6, -TURN, TURN) * dt
	h.rotation.y += turned if absf(turned) < absf(err) else err
	mps = move_toward(mps, want * clampf(cos(err), 0.0, 1.0), dt * (1.5 if want > 0.0 else 3.0))
	h.position = _ground(h.position + _nose(h.rotation.y) * mps * dt)
	if mps > 0.06: yard._play_horse(horse, "horse_walk", mps / Ep2HorseFrame.WALK_MPS)
	elif absf(err) > 0.12: yard._play_horse(horse, "horse_walk", 0.6)
	else: yard._play_horse(horse, "horse_stand", 1.0)


## Lil Blunt or one of the yard's men in front of its chest, and not the one who leads it.
func _somebody_ahead() -> bool:
	var into: Transform3D = body().transform.affine_inverse()
	var who: Array = [yard._last_player]
	for i in yard.actors.size():
		if i > 0 or not holding: who.append(yard.actors[i].position)
	for p: Vector3 in who:
		var l: Vector3 = into * p
		if l.x > 0.3 and l.x < 1.9 and absf(l.z) < 0.55 and absf(l.y) < 2.0: return true
	return false


## The last steps, square onto its mark. True when it stands there.
func _park(dt: float, mark: Vector3, yaw: float) -> bool:
	var h: Node3D = body()
	var left: float = _gap(h.position, mark)
	var off: float = absf(wrapf(h.rotation.y - yaw, -PI, PI))
	h.position = _ground(h.position.move_toward(Vector3(mark.x, h.position.y, mark.z), 0.45 * dt))
	h.rotation.y = rotate_toward(h.rotation.y, yaw, deg_to_rad(32.0) * dt)
	mps = 0.0
	if left < 0.01 and off < 0.01:
		yard._play_horse(horse, "horse_stand", 1.0)
		return true
	yard._play_horse(horse, "horse_walk", 0.65)
	return false


func _in_place() -> bool:
	return _gap(body().position, yard.HORSES[horse][0]) < 0.05


## Once a frame, whatever the yard is doing.
func step(delta: float, player: Vector3) -> void:
	if at == "home": return
	if horse >= 0 and not yard._horse_alive(horse):
		horse_died(horse)
		return
	if not is_instance_valid(man) and (at in ["asked", "bring", "offer", "out", "receive", "keep"] or at == "fetch" and not _homeward):
		man = null                                           # the men of the depot were rebuilt under it
		if at in ["out", "receive"]: settle()
		else: release()
		if at == "home": return
	if _dude() == null and at in DUDES:
		holding = false
		at = "out"
		let_go([])
	match at:
		"loose":
			var n: int = maxi(1, ceili(delta / 0.1))
			for _k in n:
				if way.is_empty():
					if _park(delta / n, yard.HORSES[horse][0], float(yard.HORSES[horse][1])):
						_home()
						return
				else:
					_walk_on(delta / n, way[0], ALONE, true)
					if _gap(body().position, way[0]) < (0.35 if way.size() == 1 else 1.0): way.pop_front()
			yard._move_solid(body())
		"hitched":
			_park(delta, HITCH_AT, HITCH_YAW)
			yard._move_solid(body())
	if away() and player.distance_to(body().global_position) < 160.0: (yard._horse_anims[horse] as AnimationPlayer).advance(delta)


# --- Dude's part --------------------------------------------------------------------------------------------------------------------


## His hands are on the rope or going for it.
func hands_full() -> bool:
	return _w > 0.05


## He is wanted for something that needs both hands: the horse stands where it is until he comes back for it.
func drop() -> void:
	if not at in DUDES: return
	offered = 0.0
	if at == "receive": return
	_homeward = _homeward or at in ["keep", "stable"]
	if holding: yard._play_horse(horse, "horse_stand", 1.0)
	holding = false
	_catch = 0.0
	_goal = Vector3.INF
	at = "fetch"


## Where Dude stands beside the man he serves.
func spot() -> Vector3:
	var by: Vector2 = TAKES_AT if at in ["receive", "keep"] else GIVES_AT
	return Vector3(meet.x + by.x, 0.0, meet.z + by.y * (1.0 if (yard.HORSES[horse][0] as Vector3).z > meet.z else -1.0))


## Where he stands to take hold of the bit: on whichever side of its head he comes to.
func _head_stand(from: Vector3) -> Vector3:
	var h: Transform3D = body().transform
	var l: Vector3 = h * Vector3(1.0, 0.0, -0.62)
	var r: Vector3 = h * Vector3(1.0, 0.0, 0.67)
	return l if _gap(l, from) < _gap(r, from) else r


## In place of his routine; false when the horse needs nothing of him.
func tick_dude(delta: float, player: Vector3) -> bool:
	var dude: Ep2TownFolk = _dude()
	if dude == null or not at in DUDES: return false
	if yard._ride_state == "to_horse":
		yard._ride_state = ""
		yard._ride_next = yard._time + 12.0
		dude.stop()
	elif yard._ride_state != "": return false
	if yard._conv_active:                                   # Lil Blunt has his attention; the horse waits on the rope
		offered = move_toward(offered, 0.0, delta / REACH_OUT)
		dude.stop()
		_goal = Vector3.INF
		_face(dude, player, delta)
		if holding: trail(delta, dude.position)
		return true
	match at:
		"fetch":
			var stand: Vector3 = _head_stand(dude.position)
			if _catch > 0.0 or _go(dude, stand, delta, player):
				if _catch <= 0.0: yard._play_horse(horse, "horse_stand", 1.0, 0.7)
				_catch += delta
				_face(dude, body().transform * BIT, delta)
				if _catch >= CATCH:
					_catch = 0.0
					holding = true
					at = "stable" if _homeward or man == null else "bring"
					_leg = 0
					_goal = Vector3.INF
					yard._sfx3d("horse_tack_2", body().position + Vector3(0, 1.4, 0), -10.0, 16.0)
		"bring":
			if _go(dude, spot(), delta, player): at = "offer"
			trail(delta, dude.position)
		"receive":
			if _gap(dude.position, spot()) < 0.16 or _go(dude, spot(), delta, player): _hold_out(dude, delta)
		"offer":
			if _gap(dude.position, spot()) > 0.5: at = "bring"
			else: _hold_out(dude, delta)
			trail(delta, dude.position)
		"keep":
			offered = move_toward(offered, 0.0, delta / REACH_OUT)
			_face(dude, yard.to_local(man.global_position) if man != null else player, delta)
			trail(delta, dude.position)
		"stable":
			_lead_home(dude, delta, player)
	return true


func _hold_out(dude: Ep2TownFolk, delta: float) -> void:
	_face(dude, yard.to_local(man.global_position), delta)
	var turned: bool = absf(wrapf(dude.rotation.y - dude.facing, -PI, PI)) < 0.25
	offered = move_toward(offered, 1.0 if turned and _gap(yard.to_local(man.global_position), meet) < 0.6 else 0.0, delta / REACH_OUT)


func _face(dude: Ep2TownFolk, p: Vector3, delta: float) -> void:
	if dude.is_walking(): dude.stop()
	dude.face_point(p)
	yard._advance_folk(dude, delta)


## Into its place nose first, and the rope off.
func _lead_home(dude: Ep2TownFolk, delta: float, player: Vector3) -> void:
	var mark: Vector3 = yard.HORSES[horse][0]
	var yaw: float = float(yard.HORSES[horse][1])
	offered = move_toward(offered, 0.0, delta / REACH_OUT)
	match _leg:
		0:
			if _go(dude, mark - _nose(yaw) * 0.6, delta, player): _leg = 1
			trail(delta, dude.position)
		1:
			if _go(dude, mark + _nose(yaw) * SLACK, delta, player): _leg = 2
			trail(delta, dude.position)
		_:
			_face(dude, body().transform * BIT, delta)
			if _park(delta, mark, yaw):
				_catch += delta
				if _catch >= CATCH: _home()


## Walk him to `to`, waiting for the horse and for whoever crosses his way. True when he is there.
func _go(dude: Ep2TownFolk, to: Vector3, delta: float, player: Vector3) -> bool:
	if _gap(dude.position, to) < 0.14:
		dude.stop()
		_goal = Vector3.INF
		return true
	_pause = maxf(0.0, _pause - delta)
	var hand: Ep2StableHand = yard.hand
	if holding and lagging(dude.position): _pause = maxf(_pause, 0.3)
	elif hand != null and (hand.crosses(dude, hand.folk.position, 0.55) or hand.crosses(dude, player, 0.55 if _round != Vector3.INF else 0.75)):
		_pause = 1.0
		_round = player
	if _pause > 0.0:
		dude.stop()
		_goal = Vector3.INF
	elif _goal == Vector3.INF or _goal.distance_to(to) > 0.3 or not dude.is_walking():
		_goal = to
		dude.hold_clip("idle")
		var about: Vector3 = _round if _round != Vector3.INF else meet if man != null else Vector3.INF
		_round = Vector3.INF
		dude.walk_path(hand.plan(dude.position, to, about, 0) if hand != null else [to], WALK)
	yard._advance_folk(dude, delta)
	return false


## His hand on the rope and his nod, over the clip he is in.
func pose(delta: float, seen: bool) -> void:
	var dude: Ep2TownFolk = _dude()
	if dude == null or yard.rider == null: return
	var busy: bool = at in DUDES and (holding or _catch > 0.0 or offered > 0.0) and yard._ride_state == ""
	_w = move_toward(_w, 1.0 if busy else 0.0, delta / 0.45)
	_head_w = move_toward(_head_w, 1.0 if head != "" else 0.0, delta / 0.4)
	_head_t += delta
	if not at in DUDES: offered = move_toward(offered, 0.0, delta / REACH_OUT)
	if yard._ride_state != "" or _w <= 0.0 and _head_w <= 0.0: return
	var his := Transform3D(Basis(Vector3.UP, dude.rotation.y), Vector3(dude.position.x, dude.position.y, dude.position.z))
	_grip = his * LEADS.lerp(OFFERS, smoothstep(0.0, 1.0, offered))
	if horse >= 0 and (at == "fetch" or _leg == 2 and at == "stable"):
		_grip = _grip.lerp(bit(), smoothstep(0.0, 0.7, _catch))
	if not seen: return
	var rig: Ep2ContactRig = yard.rider.rig
	rig.begin()
	if _w > 0.0:
		var fwd: Vector3 = his.basis.z
		var left: Vector3 = his.basis.x
		rig.hand("Right", _grip, -left * 0.7 - Vector3.UP - fwd * 0.5, fwd + Vector3.UP * 0.1, left, smoothstep(0.0, 1.0, _w), 1.0)
	if _head_w > 0.0:
		var shakes: bool = head == "shake"
		rig.turn("Head", Vector3.UP if shakes else his.basis.x, (0.24 * sin(_head_t * 6.0) if shakes else 0.13 * maxf(0.0, sin(_head_t * 3.6))) * _head_w)


# --- the rope -----------------------------------------------------------------------------------------------------------------------


## The middle of the bit now, yard space.
func bit() -> Vector3:
	return _frame.on("head") * BIT


## Where the hand of the man on foot goes to take the rope or give it, world.
func rope_hand() -> Vector3:
	return yard.to_global(_grip)


## The two ends of the rope in yard space, or [] when nobody and nothing has it.
func rope() -> Array:
	if horse < 0 or _frame == null: return []
	if holding: return [bit(), _grip]
	if at in ["out", "receive"] and is_instance_valid(man) and man.has_method("hand"): return [bit(), yard.to_local(man.hand("Right"))]
	if at == "hitched": return [bit(), KNOT]
	return []


func _process(_delta: float) -> void:
	_rope.clear_surfaces()
	var ends: Array = rope()
	if ends.is_empty(): return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(yard.to_global(ends[0])) > Ep2HorseTack.SEEN: return
	var a: Vector3 = ends[0]
	var b: Vector3 = ends[1]
	var sag: float = clampf(0.55 - 0.18 * a.distance_to(b), 0.06, 0.45)
	var side: Vector3 = (b - a).cross(Vector3.UP).normalized()
	_rope.surface_begin(Mesh.PRIMITIVE_TRIANGLES, Ep2HorseTack.leather())
	Ep2HorseTack.strap(_rope, [a, a.lerp(b, 0.3) - Vector3.UP * sag, a.lerp(b, 0.7) - Vector3.UP * sag, b], side)
	Ep2HorseTack.strap(_rope, [b, b + Vector3(0.0, -0.10, 0.0), b + Vector3(0.03, -0.20, 0.02), b + Vector3(0.02, -0.30, 0.0)], side)
	_rope.surface_end()
