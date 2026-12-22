extends Node
## A walking Ep2Actor gets out of pockets, round walls and horses, and never stays walking on the spot.
## Run: godot --headless res://tests/ep2_inferno_never_stuck_test.tscn
var failures := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _walk(from: Vector3, to: Vector3, circles: Array, walls: Array, seconds: float) -> Dictionary:
	var a := Ep2Actor.new()
	add_child(a)
	a.body_radius = 0.5
	a.position = from
	a.obstacles = circles
	a.walls = walls
	a.walk_to(to, 1.5)
	var deepest: float = 0.0
	var crossed: bool = false
	for i in int(60 * seconds):
		var before := Vector2(a.position.x, a.position.z)
		a.step(1.0 / 60.0)
		var now := Vector2(a.position.x, a.position.z)
		for w in walls:
			crossed = crossed or Geometry2D.segment_intersects_segment(before, now, w[0], w[1]) != null
		for c in circles:
			deepest = maxf(deepest, float(c[1]) + 0.5 - now.distance_to(c[0]))
	return {"actor": a, "left": a.position.distance_to(to), "deepest": deepest, "crossed": crossed}


func _ready() -> void:
	await get_tree().process_frame
	print("EP2 INFERNO NEVER STUCK:")
	# a porch corner: wall ahead and to one side, a post on the other
	var walls: Array = [[Vector2(-3, 4), Vector2(2, 4)], [Vector2(2, 0), Vector2(2, 4)]]
	var r: Dictionary = _walk(Vector3(0, 0, 1), Vector3(0, 0, 8), [[Vector2(-2.6, 3.0), 0.85]], walls, 20.0)
	check("out of a porch corner to the goal", r["left"] < 0.2, "left %.2f m" % r["left"])
	check("never through a wall", not r["crossed"])
	check("never into the post", r["deepest"] <= 0.02, "%.2f m" % r["deepest"])
	# a horse (three circles in a row) with a crate beside it
	var horse: Array = [[Vector2(-0.8, 4), 0.6], [Vector2(0, 4), 0.6], [Vector2(0.8, 4), 0.6], [Vector2(2.0, 3.2), 0.6]]
	r = _walk(Vector3(0, 0, 1), Vector3(0, 0, 8), horse, [], 20.0)
	check("round a horse to the goal", r["left"] < 0.2, "left %.2f m" % r["left"])
	check("never into the horse", r["deepest"] <= 0.02, "%.2f m" % r["deepest"])
	# boxed in with no way out: the walk ends, he does not tread on the spot
	var box: Array = [[Vector2(-2, -2), Vector2(2, -2)], [Vector2(2, -2), Vector2(2, 2)], [Vector2(2, 2), Vector2(-2, 2)], [Vector2(-2, 2), Vector2(-2, -2)]]
	var ring: Array = []
	for i in 16:
		ring.append([Vector2.from_angle(TAU * i / 16.0) * 1.6, 0.45])
	r = _walk(Vector3.ZERO, Vector3(0, 0, 8), ring, box, 20.0)
	check("with no way out the walk ends", not (r["actor"] as Ep2Actor).is_walking())
	print("EP2 INFERNO NEVER STUCK: %s" % ("OK" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(1 if failures > 0 else 0)
