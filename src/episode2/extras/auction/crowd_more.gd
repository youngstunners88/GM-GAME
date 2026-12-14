extends RefCounted
## A FULL HOUSE (founder brief 2026-11-29: "more people at the auction - busy and attended, not sparse"). Twenty more townsfolk, in twos and
## threes, the way people stand at an event: a knot of bidders on each side of the front floor, talkers in the standing room behind the rail,
## a row on each set of bleachers and a few at the porch steps. They join the room's own crowd (Ep2AuctionHouse._crowd), so they answer
## Renegade's calls in their own time, turn to Jack and scramble back when the pot is taken, and fall when shot (COMMON-SENSE RULE).
## Every mark keeps clear of the centre aisle (|x| < 1.4), the servers' walks, the band pocket, the heist crew's marks and Hammer's way out
## (tests/ep2_lake_auction_road_test checks the spacing). Streamed (extras/auction, loaded by path, no class_name).

const FLOOR_Y := 0.12
## [model, house-local position (y = the floor or a bleacher tier), height, faces: "block" or a point]
const PEOPLE := [
	# front floor, right and left knots
	["townsman_rancher", Vector3(2.4, FLOOR_Y, 14.2), 1.8, "block"],         # not the oldtimer: the oldtimer bidder stands 2.15 m off (twin within 3 m, 2026-12-01)
	["townswoman_lady", Vector3(3.3, FLOOR_Y, 13.6), 1.64, "block"],
	["townsman_grandfather", Vector3(-3.6, FLOOR_Y, 13.8), 1.72, "block"],     # not a clerk: the clerk bidder stands 2.2 m off (no twins within 3 m)
	["townsgirl_braided", Vector3(-4.6, FLOOR_Y, 13.2), 1.6, "block"],
	["townsman_grandfather", Vector3(7.0, FLOOR_Y, 19.6), 1.72, "block"],
	["townswoman_dressmaker", Vector3(7.7, FLOOR_Y, 20.7), 1.62, "block"],
	# standing room behind the rail
	["townsman_youth", Vector3(3.6, FLOOR_Y, 5.0), 1.8, Vector3(4.5, 0, 4.4)],
	["townswoman_grandmother", Vector3(4.5, FLOOR_Y, 4.4), 1.6, Vector3(3.6, 0, 5.0)],
	["townsman_rancher", Vector3(5.3, FLOOR_Y, 5.3), 1.82, "block"],
	["townsgirl_bob", Vector3(-4.4, FLOOR_Y, 5.0), 1.62, Vector3(-5.3, 0, 5.6)],
	["townsman_bald_worker", Vector3(-5.3, FLOOR_Y, 5.6), 1.78, Vector3(-4.4, 0, 5.0)],
	# the bleachers (tiers at x 9.4 / 0.9 m and 10.2 / 1.35 m)
	["townswoman_grandmother", Vector3(9.4, 0.9, 7.0), 1.6, "block"],    # the grandma watcher is 2.5 m along the same tier
	["townsman_oldtimer", Vector3(9.4, 0.9, 12.6), 1.74, "block"],
	["townsman_youth", Vector3(10.2, 1.35, 17.6), 1.78, "block"],
	["townswoman_lady", Vector3(-9.4, 0.9, 8.0), 1.64, "block"],
	["townsman_clerk", Vector3(-9.4, 0.9, 16.6), 1.76, "block"],
	["townsman_rancher", Vector3(-10.2, 1.35, 10.6), 1.8, "block"],
	# at the porch steps, outside: talking, glancing at the doors
	["townsman_grandfather", Vector3(-4.6, 0.0, -2.2), 1.72, Vector3(-3.7, 0, -2.9)],
	["townswoman_dressmaker", Vector3(-3.7, 0.0, -2.9), 1.62, Vector3(-4.6, 0, -2.2)],
	["townsboy", Vector3(6.4, 0.0, -2.8), 1.36, Vector3(5.4, 0, 1.3)],
]
const BLOCK := Vector3(0.0, 0.0, 26.0)


## Puts the twenty in the room: each one a person of the house (stepped, shootable), part of the answering crowd, solid to Lil Blunt.
static func populate(house: Node3D) -> Array:
	var made: Array = []
	for step in populate_steps(house, made):
		(step as Callable).call()
	return made


## J11 (founder 2026-12-14, the pause while Logan speaks): the same people in the same order with the same seeded draws, PER_STEP of them
## per call, so the auction house can build them one slice a frame (twenty in one slice was ~0.4 s frozen). `made` fills as they run.
const PER_STEP := 4

static func populate_steps(house: Node3D, made: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1129
	var steps: Array = []
	for i0 in range(0, PEOPLE.size(), PER_STEP):
		steps.append(func() -> void:
			for row in PEOPLE.slice(i0, i0 + PER_STEP):
				# +-4 % in height: the same Tripo body never stands at one size twice
				var f: Ep2TownFolk = house.call("_person", str(row[0]), row[1], float(row[2]) * rng.randf_range(0.96, 1.04))
				f.name = "Crowd%d" % made.size()
				if str(row[3]) == "block":
					f.face_point(BLOCK)
				else:
					f.face_point(row[3])
				f.rotation.y = f.facing
				_tone(f, rng.randf_range(0.82, 1.08), rng.randf_range(-0.05, 0.05))
				var ap: AnimationPlayer = f.anim_player()
				f.hold_clip("Talk" if str(row[3]) != "block" and rng.randf() < 0.6 else "Idle")
				if ap != null and ap.current_animation != "":
					ap.seek(rng.randf_range(0.0, maxf(ap.current_animation_length - 0.1, 0.0)), true)
				house.call("_solid", (row[1] as Vector3).x, (row[1] as Vector3).z, 0.28, 0.28)
				made.append(f)
	)
	return steps


## Their own clothes: the same few Tripo townsfolk, each worn a little lighter or darker and warmer or cooler, so twins do not stand side by side.
static func _tone(f: Ep2TownFolk, value: float, warm: float) -> void:
	if f.model == null:
		return
	var c := Color(value + warm, value, value - warm)
	for mi in f.model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for k in (mesh.get_surface_count() if mesh != null else 0):
			var m := (mi as MeshInstance3D).get_active_material(k) as StandardMaterial3D
			if m != null:
				var own := m.duplicate() as StandardMaterial3D
				own.albedo_color = own.albedo_color * c
				(mi as MeshInstance3D).set_surface_override_material(k, own)
