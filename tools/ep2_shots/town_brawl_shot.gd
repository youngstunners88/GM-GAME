extends Node
## A quarrel in Main Street as Lil Blunt sees it: the words, the fists, the one who parts them, and the street afterwards.
## SHOT_OUT=<folder outside res://> xvfb-run godot --path . res://tools/ep2_shots/town_brawl_shot.tscn
const PLACES := {"rancher": Vector2(0.4, 1428.0), "clerk": Vector2(-1.9, 1425.8), "youth": Vector2(2.2, 1423.0), "lady": Vector2(-1.8, 1432.6),
	"dressmaker": Vector2(2.2, 1433.0), "grandma": Vector2(-2.2, 1422.0), "boy": Vector2(2.2, 1430.6)}
var town: GoldTownChamber
var crowd: Ep2TownPeople
var vp: SubViewport
var out: String
var n: int = 0


func _ready() -> void:
	RenderingServer.render_loop_enabled = false        # nothing is drawn between pictures; the script steps people and clips itself
	out = OS.get_environment("SHOT_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	vp = SubViewport.new()
	vp.size = Vector2i(960, 540)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	town = load("res://src/episode2/chamber/gold_town.tscn").instantiate() as GoldTownChamber
	vp.add_child(town)
	town.setup(0, [], 0)
	town.set_physics_process(false)
	await get_tree().process_frame
	crowd = town.get_people()
	for p in crowd.people:
		p.folk.anim_player().callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if PLACES.has(p.id):
			var q: Vector2 = crowd.navigation.closest(PLACES[p.id])
			p.folk.place(Vector3(q.x, 0.0, q.y))
			p.state = "pause"
			p.timer = 60.0
	crowd.brawl.start(crowd, "clerk", "rancher", true)
	var eye: Vector2 = crowd.navigation.closest(crowd.brawl.centre + Vector2(4.6, 0.5))
	for cand: Vector2 in [Vector2(3.0, -6.0), Vector2(0.5, -6.6), Vector2(-2.0, -6.0), Vector2(0.5, 6.6)]:
		var at: Vector2 = crowd.navigation.closest(crowd.brawl.centre + cand)
		if crowd._body_clear(at, null, Vector3(99, 0, 0)):
			eye = at
			break
	_look_from(eye)
	_run(func() -> bool: return crowd.brawl.phase == "argue" and crowd.brawl.t > 2.0)
	await _shoot("argue")
	_run(func() -> bool: return crowd.brawl.phase == "fight" and crowd.brawl.t > 0.6)
	await _shoot("first_fist")
	_run(func() -> bool: return crowd.brawl.t > 2.5 and crowd.brawl._landing > 0.0 and crowd.brawl._landing < 0.03)
	await _shoot("blow")
	var landed: int = crowd.brawl.blows
	_run(func() -> bool: return crowd.brawl.phase != "fight" or crowd.brawl.blows > landed)
	_advance(0.2)
	await _shoot("reels")
	_run(func() -> bool: return crowd.brawl.phase == "part" and crowd.brawl.t > 1.2)
	await _shoot("parted")
	_run(func() -> bool: return crowd.brawl.phase == "")
	_advance(4.0)
	await _shoot("after")
	get_tree().quit()


func _look_from(at: Vector2) -> void:
	town._player_pos = Vector3(at.x, 0.0, at.y)
	var d: Vector3 = Vector3(crowd.brawl.centre.x, 1.1, crowd.brawl.centre.y) - town._player_pos - Vector3(0.0, town.eye_height, 0.0)
	town._look_yaw = atan2(d.x, d.z)
	town._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())


func _advance(seconds: float) -> void:
	for i in int(seconds * 60.0):
		crowd.step(1.0 / 60.0, town._player_pos)
		for p in crowd.people:
			p.folk.anim_player().advance(1.0 / 60.0)


func _run(until: Callable) -> void:
	for i in 3000:
		if until.call():
			return
		_advance(1.0 / 59.0)


func _shoot(label: String) -> void:
	RenderingServer.render_loop_enabled = true
	town._update_camera(0)
	town._sync_visuals()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	n += 1
	_save(label)
	var near := Camera3D.new()                         # a second look from beside them, for hands and feet
	near.fov = 50.0
	town.add_child(near)
	var c: Vector3 = Vector3(crowd.brawl.centre.x, 1.0, crowd.brawl.centre.y) if crowd.brawl.phase != "" else crowd.person("clerk").folk.position + Vector3.UP
	var a: Vector3 = crowd.person("clerk").folk.position - crowd.person("rancher").folk.position
	var side: Vector3 = Vector3(a.z, 0.0, -a.x).normalized()
	for id: String in crowd.brawl.roles:
		if crowd.brawl.role_of(id) == "part" and side.dot(crowd.person(id).folk.position - c) > 0.0:
			side = -side
			break
	near.look_at_from_position(c + side * 3.0 + Vector3.UP * 0.3, c)
	near.make_current()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_save(label + "_near")
	near.queue_free()
	town.get_camera().make_current()
	RenderingServer.render_loop_enabled = false
	print("SHOT ", label, " ", crowd.brawl.phase, " t %.2f blows %d " % [crowd.brawl.t, crowd.brawl.blows], crowd.brawl.roles.keys().map(func(i: String) -> String: return i + ":" + crowd.brawl.role_of(i)))


func _save(label: String) -> void:
	vp.get_texture().get_image().save_jpg(out.path_join("%d_%s.jpg" % [n, label]), 0.9)
