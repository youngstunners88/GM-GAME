extends Node3D
## In the house frame. They join from the far side of the hall, run up the
## flanks in waves and lose ground before the parked coaches.
const Gait := preload("res://src/episode2/actors/ep2_horse_gait.gd")
const Seat := preload("res://src/episode2/actors/ep2_rider_seat.gd")
const MEN := ["hammer_tommy_gold", "hammer_tommy_a", "hammer_outlaw"]
const LANES := [2.7, -2.8, 4.8]
var riders: Array[Dictionary] = []
var track: Curve3D
var joined := -1.0


func build(route: Curve3D) -> void:
	track = route
	for i in MEN.size():
		var path: String = Ep2AuctionHouse.PEOPLE + MEN[i] + ".glb"
		var weapon := "borchardt" if i == 2 else "tommy"
		var prop: String = Ep2ArmoryRacks.SOURCES[weapon]
		if not Ep2Extras.has(path) or not Ep2Extras.has(prop):
			continue
		var pair := Node3D.new()
		pair.name = MEN[i]
		add_child(pair)
		var horse := Node3D.new()
		pair.add_child(horse)
		var model := (load(LogansLakeChamber.HORSE_MODEL) as PackedScene).instantiate() as Node3D
		horse.add_child(model)
		model.rotation.y = -PI * 0.5
		Ep2HorseCoat.apply(horse, ["black", "brown", "palomino"][i])
		Ep2HorseTack.put_on(horse)
		var anim := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for clip in anim.get_animation_list():
			anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		Gait.install(anim)
		var man := Ep2TownFolk.new()
		pair.add_child(man)
		if not man.setup(path, 1.84) or not man.has_clips():
			pair.free()
			continue
		var seat := Seat.seat_on(man, horse) as Seat
		if seat == null:
			pair.free()
			continue
		seat.rig.begin()
		var axes := seat.rig._to.basis.inverse()
		var ap := man.anim_player()
		if not Ep2RanchPose.install_ride(ap, seat.rig.skel, (axes * Vector3.BACK).normalized(), (axes * Vector3.UP).normalized(), seat.rig.unit):
			pair.free()
			continue
		man.hold_clip(Ep2RanchPose.RIDE)
		ap.seek(0.0, true)
		man.position = Vector3(0, 1.58, -0.15) - seat.rig.at("Hips")
		var gun := (load(prop) as PackedScene).instantiate() as Node3D
		gun.name = weapon
		pair.add_child(gun)
		seat.modification_processed.connect(_carry.bind(seat, gun, i))
		var start := track.get_closest_offset(Vector3(21, 0, 45)) - i * 3.0
		pair.position = _point(start, LANES[i])
		pair.visible = false
		riders.append({"pair": pair, "seat": seat, "anim": anim, "i": i, "s": start, "speed": 0.0, "gun": gun})


## Right wrist follows the saddle modifier. The left hand stays on the reins.
func _carry(seat: Seat, gun: Node3D, i: int) -> void:
	var lift := 0.48 + 0.22 * sin(joined * 2.0 + i)
	gun.basis = Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, -lift)
	var grip := Vector3(0.07, 0.08, 0) if i == 2 else Vector3(0.15, 0.105, 0)
	gun.position = seat.rig.at("RightHand") - gun.basis * grip


func _point(s: float, lane: float) -> Vector3:
	var p := track.sample_baked(s)
	var ahead := track.sample_baked(s + 1.5) - p
	return p + Vector3(ahead.z, 0, -ahead.x).normalized() * lane


func advance(here: Vector3, dt: float) -> void:
	if joined < 0.0 and here.z < 51.0:
		return
	joined = maxf(joined, 0.0) + dt
	var player_s := track.get_closest_offset(here * Vector3(1, 0, 1))
	for r in riders:
		var i: int = r.i
		var pair: Node3D = r.pair
		var lead := 5.5 + 3.5 * sin(joined * 0.95 - i * 2.1)
		var target := minf(player_s + lead, track.get_baked_length() - 37.0 - i * 4.0)
		var speed := clampf((target - r.s) * 1.6 + 10.0, 0.0, 15.0)
		r.speed = move_toward(r.speed, speed, dt * 9.0)
		r.s += r.speed * dt
		var next := _point(r.s, LANES[i])
		var move := next - pair.position
		if move.length_squared() > 0.000001:
			pair.rotation.y = atan2(move.x, move.z)
		pair.position = next
		pair.visible = true
		Gait.drive(r.anim, move.length() / maxf(dt, 0.0001))
		r.seat.run = smoothstep(2.0, 8.0, r.speed)
