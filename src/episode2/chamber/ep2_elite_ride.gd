extends Node3D
## Hammer's mounted gang on the station road, in the house frame. Two men gallop out from the station at Lil Blunt and one of them wheels
## round in front of him to ride with him, three elite run up the flanks, a river veteran comes through from behind, the gang's wagon cuts in off the range.
## Beats follow how far up the road he is, never a clock.
const Gait := preload("res://src/episode2/actors/ep2_horse_gait.gd")
const Seat := preload("res://src/episode2/actors/ep2_rider_seat.gd")
const MEN := ["hammer_tommy_gold", "hammer_tommy_a", "hammer_outlaw"]
const LANES := [2.2, -2.4, 4.1]
const SIGN_S := Vector2(146.0, 172.0)         # the cemetery's sign stands on the right here:
const SIGN_LANES := Vector2(-7.7, -3.9)        # whoever would ride between these lanes goes round its far side
const KERB_FROM := 160.0                       # from here on kerb stones line the road's left edge,
const KERB_LANE := 3.6                         # so nobody on that side rides wider than this
const Wagon := preload("res://src/episode2/chamber/ep2_gang_wagon.gd")
const RideGun := preload("res://src/episode2/actors/ep2_ride_gun.gd")
const RiderFall := preload("res://src/episode2/actors/ep2_rider_fall.gd")
const Partners := preload("res://src/episode2/chamber/ep2_partners_ride.gd")
const MESHY := {"Spine": "Spine02", "Spine1": "Spine01", "Spine2": "Spine", "Neck": "neck"}
## "meet" rides at him from the station, "rejoin" does and then turns to ride with him, "pass" comes through from behind.
const CREW := [
	{"id": "BlackSuit", "model": "hammer_tommy_b", "coat": -1, "gun": Ep2ArmoryState.WIN, "horse": "black", "lane": 6.1, "part": "meet", "from": 12.0},
	{"id": "RiverRider", "model": "hammer_outlaw", "coat": 2, "gun": Ep2ArmoryState.BUFF, "horse": "palomino", "lane": -8.8, "part": "rejoin", "from": 24.0},
	{"id": "RiverVeteran", "model": "hammer_outlaw", "coat": 0, "gun": Ep2ArmoryState.WIN, "horse": "brown", "lane": -7.2, "part": "pass", "from": 0.0},
]
## What to trim off each guard scan [deeper than z, from y, to y], his cloth's shade, and the height it starts at (gold boots stay gold).
const GUARD_CUT := {
	"hammer_tommy_gold": [0.115, 0.0, 1.35, Color(0.45, 0.42, 0.39), 0.36],
	"hammer_tommy_a": [0.09, 1.09, 9.0, Color(0.32, 0.36, 0.45), 0.0],
	"hammer_tommy_b": [0.09, 1.09, 9.0, Color(0.40, 0.42, 0.48), 0.0],
	"elite_outlaw": [9.0, 0.0, 0.0, Color(0.28, 0.23, 0.22), 0.0],
}
const BLACK_FELT := Color(0.055, 0.05, 0.045)
const MEET_SPEED := 12.0
const MEET_AT := 8.0                          # Lil Blunt's metres up the road when they come out: they meet him clear of the hall
const WHEEL_R := 3.2                          # the turn one of them makes in front of Lil Blunt, how far ahead it starts, and its pace
const WHEEL_AHEAD := 24.0
const WHEEL_SPEED := 6.0
const PASS_AT := 80.0                         # Lil Blunt's metres up the road when the veteran comes through
const QUIET := Vector2(158.0, 184.0)          # the cemetery: the gang's guns are silent and the right-hand side is clear
const LAST_SHOT := 206.0
const GRIPS := {"tommy": [Vector3(0.15, 0.105, 0), 0.55], "borchardt": [Vector3(0.07, 0.08, 0), 0.26]}     # [grip on the model, grip to muzzle]
const LEADS := [2.9, -0.4, 5.0]                 # how far ahead of him each elite rider keeps: the Tommy men near enough abreast to turn their guns on him,
const SWINGS := [2.2, 4.0, 2.2]                # and how far each drifts to and fro
const BURST := 9                               # rounds of one pull on a Tommy gun
const SHOT_GAPS := [1.2, 0.8, 1.5, 0.9, 1.7]  # seconds between one man's shot and the next man's
const SHOTS := {"win": "res://src/assets/sounds/ep2_winchester_shot_1.wav", "sharps": "res://src/assets/sounds/ep2_winchester_shot_2.wav",
	"tommy": "res://src/episode2/extras/audio/town/gatling_shot_a.wav", "borchardt": "res://src/assets/sounds/ep2_revolver_blast_1.wav"}
var riders: Array[Dictionary] = []
var crew: Array[Dictionary] = []              # CREW on their horses
var wagon: Wagon
signal struck(from: Vector3)                  # a round hit Lil Blunt; `from`: the muzzle, in the house's space
signal missed(from: Vector3)                  # a round went by him
signal dropped(man: Ep2TownFolk, at: Vector3, dir: Vector3)        # one of the gang is shot out of his saddle, in the house's space
signal fell(at: Vector3)                      # ...he strikes the ground
signal lies(id: String, man: Ep2TownFolk)     # ...and lies still

const BODY_REACH := 0.46                      # how wide of the middle of a mounted man a round still hits him
const BODY := Vector2(-0.12, 0.84)            # from his hips: the part of him a round can hit
const SHOT_RANGE := 180.0
const STRAY_LANE := 13.0                      # a horse without its rider leaves the road this far to its side

var hold_fire: bool = false                   # nobody shoots yet
var _pulls: Dictionary = {}                   # man -> how often he has fired: whoever has fired least goes next
var _luck := RandomNumberGenerator.new()
var coaches: Array = []                       # the gang's royal carriages, already on the road: everybody rides round them
var shots: Array = []                         # gate-readable: [who, his metres up the road, heard]
var _slice := Ep2Slice.new()
var _ready_to_ride: bool = false
var _eye := Vector3.ZERO                      # Lil Blunt's chest, house frame
var _gap: float = 1.0
var _turn: int = 0
var _burst: Array = []                        # [shooter, rounds left, seconds to the next]
var _flash: Array = []                        # [node, seconds left]
var _voices: Array[AudioStreamPlayer3D] = []
var _heard: int = 0
var _rifles: int = 0                          # single shots so far: every other one goes for Rich or Utah
var partners: Partners                        # Rich and Utah
var down: Array = []                          # gate-readable: names of the men shot off, in order
var past_partners: Array = []                 # gate-readable: [who fired, at whom]
var _falling: Array = []                      # [name, man, his fall, gun, its speed]
var _at_partner: Node3D = null                # the partner the man firing now has picked
var track: Curve3D
var joined := -1.0


## Carry on getting the gang ready, out of sight, for up to `budget_ms`. True once they all are.
func prepare(route: Curve3D, budget_ms: float) -> bool:
	if not _ready_to_ride:
		track = route
		_ready_to_ride = _slice.advance(_build_all, budget_ms)
	return _ready_to_ride


func _build_all() -> void:
	partners = Partners.new()
	partners.name = "Partners"
	add_child(partners)
	await partners.build(self)
	for i in MEN.size():
		var made: Dictionary = await _mount(MEN[i], ["black", "brown", "palomino"][i], i)
		if made.is_empty():
			continue
		var weapon := "borchardt" if i == 2 else "tommy"
		var prop: String = Ep2ArmoryRacks.SOURCES[weapon]
		if not Ep2Extras.has(prop):
			(made.pair as Node).free()
			continue
		await Ep2Slice.warm(prop)
		var arm: SkeletonModifier3D = RideGun.give(made.man, "", MESHY, _gun_of(weapon, prop))
		if arm == null:
			(made.pair as Node).free()
			continue
		if made.hat != null:
			made.seat.modification_processed.connect(_wear.bind(made.seat, made.hat, MEN[i]))
		made.merge({"i": i, "gun": arm.gun, "arm": arm, "lane": LANES[i], "s": track.get_closest_offset(Vector3(21, 0, 45)) - i * 3.0, "sound": weapon})
		made.pair.position = _point(made.s, LANES[i])
		made.pair.visible = false
		riders.append(made)
	for spec in CREW:
		if Ep2Slice.due(): await Ep2Slice.next()
		var made: Dictionary = await _mount(spec.model, spec.horse, -1)
		if made.is_empty():
			continue
		made.pair.name = spec.id
		if int(spec.coat) >= 0:
			Ep2HammerLoadout.wear_coat(made.man, int(spec.coat))
		var arm: SkeletonModifier3D = RideGun.give(made.man, spec.gun, MESHY)
		if arm == null:
			(made.pair as Node).free()
			continue
		if made.hat != null:
			made.seat.modification_processed.connect(_wear.bind(made.seat, made.hat, spec.model))
		var out: bool = spec.part != "pass"
		made.merge({"spec": spec, "arm": arm, "lane": float(spec.lane) - (4.0 if spec.part == "rejoin" else 0.0), "way": -1.0 if out else 1.0, "state": "wait", "turned": 0.0,
			"s": track.get_baked_length() - 30.0 - float(spec.from) if out else 0.0, "sound": "sharps" if spec.gun == Ep2ArmoryState.BUFF else "win"})
		_place(made, 0.0)
		made.pair.visible = false
		crew.append(made)
	if Ep2Slice.due(): await Ep2Slice.next()
	wagon = Wagon.new()
	wagon.name = "GangWagon"
	wagon.visible = false
	add_child(wagon)
	await wagon.build(track, _point, _dress_for_wagon)
	_build_effects()


## A man of the gang on his saddled horse. Empty when a piece of him is not in the build.
func _mount(model_name: String, coat: String, i: int) -> Dictionary:
	return await mount_up(Ep2AuctionHouse.PEOPLE + model_name + ".glb", model_name, coat, 1.84, i)


## Any rigged man on a saddled horse of that coat.
func mount_up(path: String, model_name: String, coat: String, height: float, i: int = -1) -> Dictionary:
	if not Ep2Extras.has(path):
		return {}
	await Ep2Slice.warm(path)
	var pair := Node3D.new()
	pair.name = model_name
	pair.visible = false
	add_child(pair)
	var horse := Node3D.new()
	pair.add_child(horse)
	var model := (load(LogansLakeChamber.HORSE_MODEL) as PackedScene).instantiate() as Node3D
	horse.add_child(model)
	model.rotation.y = -PI * 0.5
	Ep2HorseCoat.apply(horse, coat)
	if Ep2Slice.due(): await Ep2Slice.next()
	Ep2HorseTack.put_on(horse)
	var anim := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for clip in anim.get_animation_list():
		anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	Gait.install(anim)
	if Ep2Slice.due(): await Ep2Slice.next()
	var man := Ep2TownFolk.new()
	pair.add_child(man)
	if not man.setup(path, height) or not man.has_clips():
		pair.free()
		return {}
	man.set_meta("hat_of", model_name)
	await _dress(man, "elite_outlaw" if i >= 0 and model_name == "hammer_outlaw" else model_name)
	if Ep2Slice.due(): await Ep2Slice.next()
	_toes(man, pair)
	var seat := Seat.seat_on(man, horse) as Seat
	if seat == null:
		pair.free()
		return {}
	seat.rig.begin()
	var axes := seat.rig._to.basis.inverse()
	var ap := man.anim_player()
	if not Ep2RanchPose.install_ride(ap, seat.rig.skel, (axes * Vector3.BACK).normalized(), (axes * Vector3.UP).normalized(), seat.rig.unit):
		pair.free()
		return {}
	man.hold_clip(Ep2RanchPose.RIDE)
	ap.seek(0.0, true)
	man.position = Vector3(0, 1.58, -0.15) - seat.rig.at("Hips")
	return {"pair": pair, "man": man, "seat": seat, "anim": anim, "speed": 0.0, "hat": _hat(pair) if HAT_AT.has(model_name) else null}


## The guard skeletons end at the ankle. Supply unweighted direction
## markers on these instances only for the stirrup solver.
func _toes(man: Ep2TownFolk, pair: Node3D) -> void:
	var skel := man.model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for side in ["Left", "Right"]:
		var foot := skel.find_bone(side + "Foot")
		if foot >= 0 and skel.find_bone(side + "ToeBase") < 0:
			var toe := skel.get_bone_count()
			skel.add_bone(side + "ToeBase")
			skel.set_bone_parent(toe, foot)
			var dir := (pair.global_basis.inverse() * skel.global_basis * skel.get_bone_global_rest(foot).basis).inverse() * Vector3(0, -0.05, 0.16)
			skel.set_bone_rest(toe, Transform3D(Basis.IDENTITY, dir))
			skel.reset_bone_pose(toe)


func _dress_for_wagon(man: Ep2TownFolk, model_name: String, on: Node3D) -> void:
	await _dress(man, model_name)
	_toes(man, on)
	if HAT_AT.has(model_name):
		var rig: Ep2ContactRig = Ep2ContactRig.of(man)
		if rig == null:
			rig = Ep2ContactRig.of(man, MESHY)
		if rig != null:
			var hat: Node3D = _hat(on)
			hat.name = "Hat_%s" % man.name
			rig.skel.skeleton_updated.connect(_set_hat.bind(rig, hat, model_name))


## Everyone whose place is in sight from the start stands or rides there now.
func begin() -> void:
	_luck.seed = 1887
	for r in crew:
		r.pair.visible = float(r.way) < 0.0
	if wagon != null:
		wagon.visible = true


## Right wrist follows the saddle modifier. The left hand stays on the reins.
## A rider's own gun turned to lie as the gang's long guns do: grip at the origin, barrel along +z.
func _gun_of(weapon: String, prop: String) -> Node3D:
	var root := Node3D.new()
	root.name = weapon
	var model := (load(prop) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	model.basis = Basis(Vector3.UP, PI * 0.5)
	model.position = -(model.basis * (GRIPS[weapon][0] as Vector3))
	root.set_meta("muzzle", GRIPS[weapon][1])
	return root


## Where each bare-headed guard scan's crown is in bind space: behind the generic head joint.
const HAT_AT := {"hammer_tommy_a": Vector3(-0.006, 1.745, -0.174), "hammer_tommy_b": Vector3(-0.03, 1.745, -0.10)}


func _wear(seat: Seat, hat: Node3D, model_name: String) -> void:
	_set_hat(seat.rig, hat, model_name)


func _set_hat(rig: Ep2ContactRig, hat: Node3D, model_name: String) -> void:
	rig.begin()
	var head: int = rig.skel.find_bone("Head")
	var follow := rig._to * rig.skel.get_bone_global_pose(head) * rig.skel.get_bone_global_rest(head).affine_inverse()
	hat.transform = Transform3D(follow.basis.orthonormalized(), follow * (HAT_AT[model_name] as Vector3))


func _point(s: float, lane: float) -> Vector3:
	var p := track.sample_baked(s)
	var ahead := track.sample_baked(s + 1.5) - p
	return p + Vector3(ahead.z, 0, -ahead.x).normalized() * lane


## Every man of the gang who is in a saddle or on the wagon and in sight: {name, man, space, arm, r, at}. `at`: his hips, house space.
func marks() -> Array:
	var out: Array = []
	for r in crew + riders:
		if r.pair.visible and not r.has("dead"):
			out.append({"name": str(r.pair.name), "man": r.man, "space": r.pair, "arm": r.arm, "r": r, "at": r.pair.transform * Vector3(0.0, 1.58, -0.15)})
	if wagon != null and wagon.rig != null and wagon.is_visible_in_tree():
		for i in wagon.men.size():
			if wagon.men[i] != null:
				out.append({"name": "Wagon%d" % i, "man": wagon.men[i], "space": wagon.rig, "arm": wagon.arms[i], "r": {}, "at": wagon.rig.transform * (Wagon.MEN[i][1] as Vector3)})
	return out


## Lil Blunt's round along (eye, dir), house space. The nearest man on the line is shot out of his saddle; a carriage stops the round.
func shot(eye: Vector3, dir: Vector3, spread: float = 1.0) -> bool:
	var best: Dictionary = {}
	var nearest: float = SHOT_RANGE
	for m in marks():
		var far: float = RiderFall.ray_hit(eye, dir, m.at + Vector3.UP * BODY.x, m.at + Vector3.UP * BODY.y, BODY_REACH * (spread if eye.distance_to(m.at) < 30.0 else 1.0))
		if far < nearest:
			nearest = far
			best = m
	if best.is_empty() or _blocked(eye, eye + dir.normalized() * nearest):
		return false
	drop(best, eye + dir.normalized() * nearest, dir)
	return true


## `mark` leaves his saddle with his horse's speed and falls away from the road's middle; his horse runs on without him.
func drop(mark: Dictionary, at: Vector3, dir: Vector3) -> void:
	var man: Ep2TownFolk = mark.man
	var space: Node3D = mark.space
	var r: Dictionary = mark.r
	var pace: float = wagon.speed if r.is_empty() else float(r.speed)
	var aside: Vector3 = space.position - track.sample_baked(track.get_closest_offset(space.position))
	var side: float = 1.0 if aside.dot(space.basis.x) >= 0.0 else -1.0
	if r.is_empty():
		side = signf((Wagon.MEN[int(String(mark.name).trim_prefix("Wagon"))][1] as Vector3).x)
	dropped.emit(man, at, dir)
	var hips: Vector3 = man.transform.affine_inverse() * (space.transform.affine_inverse() * (mark.at as Vector3))
	var gun: Node3D = null
	if mark.arm != null:
		gun = mark.arm.gun
		mark.arm.active = false
		gun.reparent(self)
	if r.is_empty():
		wagon.lose(int(String(mark.name).trim_prefix("Wagon")))
		var hat: Node3D = space.get_node_or_null("Hat_%s" % man.name)
		if hat != null:
			hat.reparent(self)
	else:
		r["dead"] = true
		r.seat.leave()
		if r.hat != null:
			(r.hat as Node3D).reparent(self)
			r.seat.rig.skel.skeleton_updated.connect(_set_hat.bind(r.seat.rig, r.hat, man.get_meta("hat_of", "")))
	if not _burst.is_empty() and _burst[0].name == mark.name:
		_burst.clear()
	down.append(mark.name)
	_falling.append([mark.name, man, RiderFall.begin(man, space, self, hips, pace, side, false, _room_to_fall(mark, side)), gun, space.basis.z * pace * 0.7 + Vector3.UP * 1.2])


## How fast he goes sideways: he drops straight down beside his own horse when another rides close on that side.
func _room_to_fall(mark: Dictionary, side: float) -> float:
	var out: Vector3 = (mark.space as Node3D).basis.x * side
	for m in marks() + partners.places():
		if m.space == mark.space:
			continue
		var off: Vector3 = (m.space as Node3D).position - (mark.space as Node3D).position
		if off.dot(out) > 0.3 and off.dot(out) < 5.0 and absf(off.dot((mark.space as Node3D).basis.z)) < 14.0:
			return 0.5
	return 2.3


func _tick_falls(dt: float) -> void:
	for f in _falling:
		var was: bool = f[2].done
		if RiderFall.step(f[1], f[2], dt, func(at: Vector3) -> void: fell.emit(at)) and not was:
			lies.emit(f[0], f[1])
		var gun: Node3D = f[3]
		if gun != null and f[4] != Vector3.ZERO:
			f[4] += Vector3.DOWN * 9.8 * dt
			gun.position += (f[4] as Vector3) * dt
			gun.rotate_object_local(Vector3.RIGHT, dt * 3.0)
			if gun.position.y <= 0.05:
				gun.position.y = 0.05
				gun.basis = Basis(Vector3.UP, gun.rotation.y) * Basis(Vector3.BACK, PI * 0.5)
				f[4] = Vector3.ZERO


## A horse whose rider is down runs on with the others until the ground beside it is clear, then leaves the road and stops.
func _stray(r: Dictionary, dt: float) -> bool:
	if not r.has("off"):
		var out: float = signf(float(r.lane))
		if not _clear_aside(r, out):
			return false
		r["off"] = float(r.lane) + out * STRAY_LANE
	r.speed = move_toward(r.speed, 0.0 if absf(float(r.off) - float(r.lane)) < 2.0 else 6.5, dt * 3.0)
	r.s += float(r.way if r.has("way") else 1.0) * r.speed * dt
	r.lane = move_toward(r.lane, r.off, dt * minf(3.2, float(r.speed) * 0.5))
	return true


func _clear_aside(r: Dictionary, out: float) -> bool:
	var s: float = r.s
	if out > 0.0 and (s > KERB_FROM - 30.0 or (wagon != null and wagon.rig != null and (wagon.s < 60.0 and s > 60.0 or absf(track.get_closest_offset(wagon.rig.position) - s) < 20.0))):
		return false
	if out < 0.0 and s > SIGN_S.x - 30.0 and s < SIGN_S.y + 4.0:
		return false
	for b in bodies():
		if b.node != r.pair and absf(float(b.s) - s) < 12.0 and (float(b.lane) - float(r.lane)) * out > -0.5:
			return false
	return true


## Everything on the road that a horse goes round: {node, s, lane, half, front, back, way}.
func bodies() -> Array:
	var out: Array = []
	for r in crew + riders:
		if r.pair.visible:
			out.append({"node": r.pair, "s": r.s, "lane": r.lane, "half": 0.42, "front": 1.3, "back": 1.3, "way": r.get("way", 1.0)})
	if wagon != null and wagon.rig != null and wagon.visible:
		var on: Vector2 = along(wagon.rig.position)
		out.append({"node": wagon.rig, "s": on.x, "lane": on.y, "half": 1.05, "front": 5.0, "back": 2.0, "way": 1.0})
	for c in coaches:
		var on: Vector2 = along((c.rig as Node3D).position)
		out.append({"node": c.rig, "s": on.x, "lane": on.y, "half": float((c.spec["half"] as Vector2).x), "front": 7.6, "back": float((c.spec["half"] as Vector2).y), "way": 1.0})
	return out


## Metres along the gang's track, and how far to its left.
func along(p: Vector3) -> Vector2:
	var s: float = track.get_closest_offset(p * Vector3(1, 0, 1))
	var on: Vector3 = track.sample_baked(s)
	var ahead: Vector3 = (track.sample_baked(s + 0.5) - track.sample_baked(maxf(s - 0.5, 0.0))).normalized()
	return Vector2(s, (p - on).dot(Vector3(ahead.z, 0, -ahead.x)))


func advance(here: Vector3, dt: float) -> void:
	_tick_falls(dt)
	var player_s := track.get_closest_offset(here * Vector3(1, 0, 1))
	_eye = Vector3(here.x, 2.1, here.z)
	for r in crew:
		_ride_crew(r, player_s, dt)
	if wagon != null:
		wagon.advance(player_s, dt)
	partners.ride(here, player_s, dt)
	_tick_shots(player_s, dt)
	if joined < 0.0 and here.z < 51.0:
		return
	joined = maxf(joined, 0.0) + dt
	for r in riders:
		var i: int = r.i
		var pair: Node3D = r.pair
		if r.has("dead") and _stray(r, dt):
			_place(r, dt)
			continue
		var lead: float = LEADS[i] + float(SWINGS[i]) * sin(joined * 0.95 - i * 2.1)
		var target := minf(player_s + lead, track.get_baked_length() - 37.0 - i * 4.0)
		var speed := clampf((target - r.s) * 1.6 + 10.0, 0.0, 15.0)
		r.speed = move_toward(r.speed, speed, dt * 9.0)
		r.s += r.speed * dt
		r.lane = move_toward(r.lane, _room(r.s, LANES[i]), dt * 2.4)
		var next := _point(r.s, r.lane)
		var move := next - pair.position
		if move.length_squared() > 0.000001:
			pair.rotation.y = atan2(move.x, move.z)
		pair.position = next
		pair.visible = true
		Gait.drive(r.anim, move.length() / maxf(dt, 0.0001))
		r.seat.run = smoothstep(2.0, 8.0, r.speed)


func _ride_crew(r: Dictionary, player_s: float, dt: float) -> void:
	if r.state == "done":
		return
	if r.has("dead") and r.state == "with" and _stray(r, dt):
		_place(r, dt)
		return
	var goal: float = 0.0
	match r.state:
		"wait":
			if r.spec.part == "pass":
				if player_s < PASS_AT:
					return
				r.s = player_s - 11.0
				r.speed = 11.0
				r.state = "with"
				r.pair.visible = true
			elif player_s >= MEET_AT:
				r.state = "out"
		"out":
			goal = MEET_SPEED
			if r.spec.part == "rejoin" and r.s < player_s + WHEEL_AHEAD:
				r.state = "wheel"
				r.turned = r.speed * dt / WHEEL_R
			elif r.s < player_s:
				r.state = "away"
		"away":
			goal = MEET_SPEED
			if r.s < player_s - 30.0:
				_retire(r)
				return
		"wheel":
			goal = WHEEL_SPEED
			r.turned += r.speed * dt / WHEEL_R
			if r.turned >= PI:
				r.s += (r.turned - PI) * WHEEL_R - r.speed * dt
				r.turned = 0.0
				r.way = 1.0
				r.lane -= 2.0 * WHEEL_R * signf(r.lane)
				r.state = "with"
		"with":
			var lead: float = (12.0 if r.spec.part == "pass" else 14.5) + 1.4 * sin(player_s * 0.09 + r.lane)
			if player_s > QUIET.x - 8.0:
				lead = -16.0
				if r.s < player_s - 10.0:
					_retire(r)
					return
			goal = clampf(10.5 + (player_s + lead - r.s) * 1.1, 4.0, 15.5)
			r.lane = move_toward(r.lane, _room(r.s, float(r.spec.lane), 2.0 if r.spec.part == "pass" else 3.6), dt * 1.2)
	r.speed = move_toward(r.speed, goal, dt * 7.0)
	if r.state != "wheel":
		r.s += r.way * r.speed * dt
	_place(r, dt)


func _retire(r: Dictionary) -> void:
	r.state = "done"
	r.pair.visible = false
	r.anim.stop(true)


## The lane nearest his own that leaves room for a royal carriage beside or just ahead of him. `wide` keeps files of men apart round the sign.
func _room(s: float, lane: float, wide: float = 0.0) -> float:
	for c in coaches:
		if c.gone:
			continue
		var at: Vector3 = (c.rig as Node3D).position
		var cs: float = track.get_closest_offset(at)
		if s > cs + 14.0 or s < cs - 15.0:
			continue
		var on: Vector3 = track.sample_baked(cs)
		var ahead: Vector3 = (track.sample_baked(cs + 1.5) - on).normalized()
		var beside: float = (at - on).dot(Vector3(ahead.z, 0, -ahead.x))
		var need: float = float((c.spec["half"] as Vector2).x) + 1.25
		if absf(lane - beside) < need:
			lane = beside + need * (1.0 if lane > 0.0 else -1.0)
	if s > SIGN_S.x and s < SIGN_S.y and lane < SIGN_LANES.y:
		lane = minf(lane, SIGN_LANES.x - wide)
	return minf(lane, KERB_LANE) if s > KERB_FROM else lane


## On the road where `r` is now; half way round his turn he is between the lane he left and the one he comes back in.
func _place(r: Dictionary, dt: float) -> void:
	var s: float = r.s
	var lane: float = r.lane
	if r.get("state", "") == "wheel":
		s -= WHEEL_R * sin(r.turned)
		lane -= signf(r.lane) * WHEEL_R * (1.0 - cos(r.turned))
	var next := _point(s, lane)
	var move: Vector3 = next - r.pair.position
	if dt <= 0.0:
		move = (_point(s + r.get("way", 1.0), lane) - next)
	if move.length_squared() > 0.000001:
		r.pair.rotation.y = atan2(move.x, move.z)
	r.pair.position = next
	Gait.drive(r.anim, r.speed)
	r.seat.run = smoothstep(2.0, 8.0, r.speed)


## One man at a time: he levels, fires, comes back to the carry, then somebody else. Nobody fires while the cemetery goes by.
func _tick_shots(player_s: float, dt: float) -> void:
	for f in _flash:
		f[1] -= dt
		(f[0] as Node3D).visible = f[1] > 0.0
	for r in crew + riders:
		if r.has("dead"):
			continue
		r.arm.target = (r.pair as Node3D).transform.affine_inverse() * _aimed_at(str(r.pair.name))
		r.arm.step(dt)
	if wagon != null and wagon.rig != null:
		for i in wagon.arms.size():
			if wagon.arms[i] != null:
				wagon.arms[i].target = (wagon.rig as Node3D).transform.affine_inverse() * _aimed_at("Wagon%d" % i)
	if not _burst.is_empty():
		_burst[2] -= dt
		if _burst[2] <= 0.0:
			_fire(_burst[0], player_s)
			_burst[1] -= 1
			_burst[2] = 0.11
			if _burst[1] <= 0:
				_burst[0].arm.want = 0.0
				_burst.clear()
		return
	_gap -= dt
	if hold_fire or _gap > 0.0 or player_s > LAST_SHOT or (player_s > QUIET.x - 12.0 and player_s < QUIET.y):
		return
	var who: Dictionary = _next_shooter()
	if who.is_empty():
		return
	_gap = SHOT_GAPS[shots.size() % SHOT_GAPS.size()]
	_burst = [who, BURST if who.sound == "tommy" else 1, 0.55]
	who.arm.want = 1.0
	_rifles += 1 if who.sound != "tommy" else 0
	_at_partner = partners.someone(_rifles / 2) if who.sound != "tommy" and _rifles % 2 == 0 else null


## The man firing may have picked a partner; everyone else aims at Lil Blunt.
func _aimed_at(who: String) -> Vector3:
	if _at_partner != null and not _burst.is_empty() and _burst[0].name == who:
		return _at_partner.position + Vector3.UP * 2.1
	return _eye


func _next_shooter() -> Dictionary:
	var all: Array = []
	for r in crew:
		if r.has("dead"):
			continue
		all.append({"name": r.spec.id, "space": r.pair, "arm": r.arm, "sound": r.sound, "on": r.pair.visible and r.speed > 5.0, "ahead": true})
	if wagon != null and wagon.rig != null:
		for i in wagon.arms.size():
			if wagon.arms[i] != null:
				all.append({"name": "Wagon%d" % i, "space": wagon.rig, "arm": wagon.arms[i], "on": wagon.speed > 5.0,
					"sound": "sharps" if Wagon.MEN[i][2] == Ep2ArmoryState.BUFF else "win"})
	for r in riders:
		if r.has("dead"):
			continue
		all.append({"name": r.pair.name, "space": r.pair, "arm": r.arm, "sound": r.sound, "on": r.pair.visible and r.speed > 5.0})
	var best: Dictionary = {}
	for k in all.size():
		var c: Dictionary = all[(_turn + k) % all.size()]
		var far: float = (c.space as Node3D).position.distance_to(_eye * Vector3(1, 0, 1))
		if c.on and far < (55.0 if c.has("ahead") else 30.0) and far > 2.4 and c.arm.can_aim():
			if best.is_empty() or int(_pulls.get(c.name, 0)) < int(_pulls.get(best.name, 0)):
				best = c
	if not best.is_empty():
		_turn += 1
		_pulls[best.name] = int(_pulls.get(best.name, 0)) + 1
	return best


func _fire(c: Dictionary, player_s: float) -> void:
	var at: Vector3 = c.arm.muzzle()
	c.arm.kick = 0.35 if c.sound == "tommy" else 1.0
	at = (c.space as Node3D).transform * at
	var heard: bool = boom(at, c.sound)
	shots.append([c.name, player_s, heard])
	var goal: Vector3 = _aimed_at(c.name)
	var far: float = at.distance_to(goal)
	if _blocked(at, goal):
		return
	if goal != _eye:
		past_partners.append([c.name, str(_at_partner.name)])
		return
	if _luck.randf() < clampf((0.50 if c.sound == "tommy" else 0.62) - far * 0.008, 0.12, 0.6):
		struck.emit(at)
	else:
		missed.emit(at)


## The flash and the sound of one round at a muzzle. True when it can be heard.
func boom(at: Vector3, sound: String) -> bool:
	for f in _flash:
		(f[0] as Node3D).position = at
		f[1] = 0.06
		(f[0] as Node3D).visible = true
	var heard: bool = false
	if not _voices.is_empty():
		_heard += 1
		var v: AudioStreamPlayer3D = _voices[_heard % _voices.size()]
		v.stream = load(SHOTS[sound]) if Ep2Extras.has(SHOTS[sound]) else null
		v.pitch_scale = 0.82 if sound == "sharps" else 1.0
		v.position = at
		heard = v.stream != null
		if heard and v.is_inside_tree():
			v.play()
	return heard


## Does a royal carriage stand between a muzzle and him?
func _blocked(from: Vector3, to: Vector3) -> bool:
	for c in coaches:
		if c.gone:
			continue
		var home: Transform3D = (c.rig as Node3D).transform.affine_inverse()
		var half: Vector2 = c.spec["half"]
		if AABB(Vector3(-half.x, 0.5, -half.y), Vector3(half.x * 2.0, 2.4, half.y * 2.0)).intersects_segment(home * from, home * to):
			return true
	return false


func _build_effects() -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.78, 0.42)
	light.light_energy = 3.0
	light.omni_range = 5.0
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.09
	mesh.height = 0.18
	mesh.radial_segments = 8
	mesh.rings = 4
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.84, 0.5)
	mesh.material = glow
	ball.mesh = mesh
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in [light, ball]:
		n.visible = false
		add_child(n)
		_flash.append([n, 0.0])
	for i in 5:
		var v := AudioStreamPlayer3D.new()
		v.bus = "SFX"
		v.unit_size = 9.0
		v.max_distance = 140.0
		v.volume_db = -7.0
		add_child(v)
		_voices.append(v)


## Guard scans have a gun baked across their chests. Trim its projecting
## geometry in bind space on private surfaces, before the riding pose.
func _dress(man: Ep2TownFolk, model_name: String) -> void:
	if not GUARD_CUT.has(model_name):
		return
	var cut: Array = GUARD_CUT[model_name]

	for mi in man.model.find_children("*", "MeshInstance3D", true, false):
		var source: Mesh = mi.mesh
		if source == null or source.get_aabb().size.y < 1.4:
			continue
		var arrays := source.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var legs: Dictionary = _leg_binds(man, mi) if weights.size() == vertices.size() * 4 and model_name != "elite_outlaw" else {}
		var colors := PackedColorArray()
		var keep := PackedByteArray()
		for k in vertices.size():
			if k % 512 == 0 and Ep2Slice.due(): await Ep2Slice.next()
			var v: Vector3 = vertices[k]
			keep.append(0 if v.z > float(cut[0]) and v.y > float(cut[1]) and v.y < float(cut[2]) else 1)
			var shade := Color.WHITE
			if v.y < 1.47 and v.y > float(cut[4]):
				shade = cut[3]
			elif v.y > 1.665 and model_name == "elite_outlaw":
				shade = BLACK_FELT
			colors.append(shade)
			if legs.is_empty() or v.y > 0.95:
				continue
			var pinned: float = 0.0
			for n in 4:
				if bones[k * 4 + n] == int(legs.Hips):
					pinned += weights[k * 4 + n]
			if pinned < 0.5:
				continue
			var leg: Array = _leg_weights(v)
			for n in 4:
				bones[k * 4 + n] = int(legs[leg[n][0]])
				weights[k * 4 + n] = leg[n][1]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var clean := PackedInt32Array()
		for j in range(0, indices.size(), 3):
			if keep[indices[j]] and keep[indices[j+1]] and keep[indices[j+2]]:
				clean.append(indices[j])
				clean.append(indices[j+1])
				clean.append(indices[j+2])
		arrays[Mesh.ARRAY_INDEX] = clean
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		var body := ArrayMesh.new()
		body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := source.surface_get_material(0).duplicate() as BaseMaterial3D
		mat.vertex_color_use_as_albedo = true
		body.surface_set_material(0, mat)
		mi.mesh = body


## The standing guards' legs are all pinned to the hips. In the saddle each thigh, shin and boot has to go with its own bone.
## Bone name -> its place in the mesh's skin.
func _leg_binds(man: Ep2TownFolk, mi: MeshInstance3D) -> Dictionary:
	var skel := man.model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var out: Dictionary = {}
	for i in (mi.skin.get_bind_count() if mi.skin != null else 0):
		var bone: int = mi.skin.get_bind_bone(i)
		var bone_name: String = String(mi.skin.get_bind_name(i)) if bone < 0 else skel.get_bone_name(bone)
		if bone_name in ["Hips", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]:
			out[bone_name] = i
	return out if out.size() == 7 else {}


## Four [bone, share] for a point of a standing man's legs: hip joint at 0.91 m, knee at 0.51, ankle at 0.09. The skirt of his coat
## spreads over both thighs.
static func _leg_weights(v: Vector3) -> Array:
	var hips: float = smoothstep(0.80, 0.95, v.y)
	if v.y > 0.62:
		var left: float = smoothstep(-0.05, 0.05, v.x)
		return [["Hips", hips], ["LeftUpLeg", (1.0 - hips) * left], ["RightUpLeg", (1.0 - hips) * (1.0 - left)], ["Hips", 0.0]]
	var side: String = "Left" if v.x > 0.0 else "Right"
	var thigh: float = smoothstep(0.44, 0.58, v.y)
	var boot: float = 1.0 - smoothstep(0.06, 0.15, v.y)
	return [[side + "UpLeg", thigh], [side + "Leg", (1.0 - thigh) * (1.0 - boot)], [side + "Foot", (1.0 - thigh) * boot], ["Hips", 0.0]]


func _hat(pair: Node3D) -> Node3D:
	var hat := Node3D.new()
	pair.add_child(hat)
	for spec in [[0.22, 0.22, 0.014, 0.0], [0.105, 0.137, 0.135, 0.07], [0.133, 0.137, 0.024, 0.022]]:
		var part := MeshInstance3D.new()
		var felt := CylinderMesh.new()
		felt.top_radius = spec[0]
		felt.bottom_radius = spec[1]
		felt.height = spec[2]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("684527") if spec[3] == 0.022 else Color("171619")
		felt.material = mat
		part.mesh = felt
		part.scale.z = 1.12
		part.position.y = spec[3]
		hat.add_child(part)
	return hat
