extends Node
## The Stockpile at work and Lil Blunt in its way, from his own eyes, stepped at 30 Hz and captured.
## xvfb-run -a godot --path . --rendering-driver opengl3 res://tools/ep2_shots/stockpile_way_shot.tscn -- <out_dir> <pass_on|barrow|foreman>
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const DT := 1.0 / 30.0
var town: GoldTownChamber
var sp: Node
var cam: Camera3D
var out: String = ""
var wanted: Dictionary = {}


func _ready() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	out = a[0]
	town = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	town.setup(0, [], 0)
	sp = town.get("_stockpile")
	sp.set_process(false)
	sp.hands.rng.seed = 7
	sp.hands._errand_t = INF
	town._beat = town.Beat.TO_BAR
	town._player_pos = Vector3(12.0, 0.0, 1440.0)
	if town._hud != null: town._hud.hide()
	if town._vm != null: town._vm.queue_free()
	cam = Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	match a[1]:
		"pass_on": await _pass_on()
		"barrow": await _barrow()
		"foreman": await _foreman()
	get_tree().quit()


func _until(seconds: float, ready_: Callable) -> void:
	for i in int(seconds / DT):
		if ready_.call(): return
		sp.tick(DT)


func _shoot(name_: String, eye: Vector3, at: Vector3) -> void:
	cam.global_position = eye
	cam.look_at(at)
	cam.make_current()
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join(name_ + ".jpg"), 0.9)
	print("SHOT ", name_)


func _eyes(name_: String, at: Vector3) -> void:
	await _shoot(name_, town._player_pos + Vector3.UP * 1.55, at)


func _pass_on() -> void:
	for row in [["full", "loader"], ["bring", "carrier"], ["weighed", "weighmaster"]]:
		var n: int = sp.calls.made.count(row[0])
		_until(120.0, func() -> bool: return sp.calls.made.count(row[0]) > n)
		_until(0.8, func() -> bool: return false)
		var m: Node3D = sp.by_id[row[1]].folk
		await _shoot("pass_" + row[0], m.global_position + SITE.xform().basis * Vector3(0.9, 1.7, 4.0), m.global_position + Vector3.UP * 1.0)
	await _shoot("yard", SITE.to_world(Vector3(0.5, 2.6, 11.5)), SITE.to_world(Vector3(0.0, 0.8, 0.0)))


func _barrow() -> void:
	var w = sp.by_id["hauler"]
	_until(150.0, func() -> bool: return w.state == "push" and sp._s > 0.8)
	town._player_pos = w.folk.global_position + w.folk.global_basis.z * 2.7
	for k in 4:
		_until([1.0, 3.4, 1.4, 1.6][k], func() -> bool: return false)
		await _eyes("barrow_%d" % k, w.folk.global_position + Vector3.UP * 1.1)


func _foreman() -> void:
	var f = sp.hands.by_id.foreman
	_until(120.0, func() -> bool: return f.state == "watch" and f.path.is_empty())
	town._player_pos = town._collide(SITE.to_world(Vector3(-4.95, 0.0, 3.0)))
	_until(40.0, func() -> bool: return sp.voice.log.any(func(id: String) -> bool: return id.begins_with("yard_shoo_")))
	for k in 3:
		_until(0.8, func() -> bool: return false)
		await _eyes("foreman_%d" % k, f.m.global_position + Vector3.UP * 1.3)
