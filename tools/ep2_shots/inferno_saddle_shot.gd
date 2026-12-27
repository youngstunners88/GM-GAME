extends Node3D
## Inferno on the quad in the pose he rides into town with, alone on plain ground: his left arm and side as Lil Blunt sees them from the street.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --resolution 800x800 --path . \
##       res://tools/ep2_shots/inferno_saddle_shot.tscn -- out=<dir> [dump=<file>: his drawn skin for analysis]
var _dump := ""


func _ready() -> void:
	var out := ".farm/saddle"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("dump="): _dump = a.substr(5)
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false      # drawn frames only for the pictures
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.75, 0.80, 0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 130.0, 0.0)
	add_child(sun)
	var rig: Array = seated(self)
	var bull: Ep2Actor = rig[0]
	var quad: Ep2TownQuad = rig[1]
	for i in 40:
		seat(bull, quad)
		bull.step(1.0 / 60.0)
		await get_tree().process_frame
	if _dump != "":
		_write(bull)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.fov = 38.0
	add_child(cam)
	var arm: Vector3 = Ep2SpatialFit.bone_world(bull.skeleton, bull.skeleton.find_bone("LeftArm")).origin
	for v in [["street", Vector3(1.9, -0.75, -0.55)], ["level", Vector3(2.3, 0.0, 0.0)], ["ahead", Vector3(1.6, 0.0, 1.7)], ["behind", Vector3(1.3, 0.1, -1.9)], ["above", Vector3(1.4, 1.6, 0.2)], ["below", Vector3(1.3, -1.1, 0.7)]]:
		cam.look_at_from_position(arm + v[1], arm + Vector3(0.0, -0.12, 0.25))
		cam.make_current()
		RenderingServer.render_loop_enabled = true
		for f in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()


## Inferno dressed and seated on his quad (seat() every frame before step()).
static func seated(parent: Node) -> Array:
	var quad := Ep2TownQuad.new()
	parent.add_child(quad)
	quad.build()
	var bull := Ep2Actor.new()
	parent.add_child(bull)
	bull.setup(SmeltingFacilityChamber.BULL_RIG_MODEL, 2.4, 2.9, {}, [SmeltingFacilityChamber.BULL_IDLE])
	bull.add_all_clips(SmeltingFacilityChamber.BULL_SIT_CLIPS)
	Ep2BullHero.dress(bull)
	Ep2SpatialFit.attach_tap(bull)
	bull.play(WoodsQuadChamber.BULL_SIT_CLIP, 0.0, 0.0)
	bull.anim.seek(Ep2TownQuad.sit_at(Ep2TownQuad.QuadPosture.CRUISE), true)
	return [bull, quad]


static func seat(bull: Ep2Actor, quad: Ep2TownQuad) -> void:
	bull.position = quad.seat_position()
	bull.facing = quad.yaw
	bull.rotation.y = quad.yaw
	Ep2TownQuad.hands_on_bars(bull, quad)


func _write(bull: Ep2Actor) -> void:
	var sk: Skeleton3D = bull.skeleton
	var data: Dictionary = {"bones": [], "world": [], "surfaces": []}
	var inv: Transform3D = bull.global_transform.affine_inverse()
	for b in sk.get_bone_count():
		data.bones.append([sk.get_bone_name(b), sk.get_bone_parent(b)])
		var x: Transform3D = inv * Ep2SpatialFit.bone_world(sk, b)
		data.world.append([x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x, x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y, x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z])
	var f := FileAccess.open(_dump, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
