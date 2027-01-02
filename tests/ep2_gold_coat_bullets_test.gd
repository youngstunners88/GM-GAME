extends Node
## The golden coat: a bullet costs a twentieth of a heart with it on, a whole heart without it; claws and arrows cost what they always did.

var checks: int = 0
var failed: int = 0


func check(what: String, ok: bool, note: String = "") -> void:
	checks += 1
	if not ok: failed += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", what, note])


func _ready() -> void:
	var state := Ep2ArmoryState.post_hideout()
	check("no coat: a bullet costs a heart", is_equal_approx(state.bullet_cost(), 1.0))
	state.put_on_gold_coat()
	check("coat: a twentieth", is_equal_approx(state.bullet_cost(), 0.05))
	GameManager.chill_buds = 0
	for path in ["res://src/episode2/chamber/lake_trail.gd", "res://src/episode2/chamber/river_cover.gd"]:
		var room: Node = (load(path) as GDScript).new()
		var tag: String = path.get_file().get_basename() + ": "
		_shoot(room, "bullet")
		check(tag + "without it one bullet takes one heart", room._health == 2 and room._heart_worn == 0.0, "%d" % room._health)
		room._health = 3
		room.armory = state
		for i in 19: _shoot(room, "bullet")
		check(tag + "19 bullets wear one heart down", room._health == 3 and absf(room._heart_worn - 0.95) < 0.001, "%d, %.2f" % [room._health, room._heart_worn])
		_shoot(room, "bullet")
		check(tag + "the 20th takes it", room._health == 2 and room._heart_worn == 0.0, "%d, %.2f" % [room._health, room._heart_worn])
		_shoot(room, "claw")
		check(tag + "a claw still takes a whole heart", room._health == 1, "%d" % room._health)
		room.free()
	print("EP2_GOLD_COAT_BULLETS: %d checks, %d failed" % [checks, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _shoot(room: Node, cause: String) -> void:
	room._invuln = 0.0
	if "_shot_mercy" in room: room._shot_mercy = 0.0
	room._hurt_player(Vector3.INF, cause)
