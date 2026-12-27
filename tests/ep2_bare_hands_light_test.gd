extends Node
## Lil Blunt's bare gloves, bracers and forearms keep the held gun's colours on the ridge rope and on the Shipment at the lake, in every pose he
## works in, with no world shadow striping them. Reads the drawn picture, so it needs a renderer:
##   xvfb-run -a -s "-screen 0 960x540x24" godot --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy \
##       --resolution 960x540 --fixed-fps 60 --path . res://tests/ep2_bare_hands_light_test.tscn [-- rope | push] -> "EP2_BARE_HANDS_LIGHT: ALL PASS"
const DT := 1.0 / 60.0
## Each part's middle colour, 0-255: [least red, most red, most green]. The glove on the gun at the lake reads 100,102,74 and in town 126,114,62.
const PARTS := ["glove", "forearm", "bracer"]
const LIMITS := [[80, 150, 145], [55, 140, 150], [70, 175, 155]]
var failures := 0
var checks := 0
var cam: Camera3D
var room: Node3D


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failures += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "  ", detail)


func _ready() -> void:
	var only: PackedStringArray = OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	if only.is_empty() or only.has("push"): await _push()
	if only.is_empty() or only.has("rope"): await _rope()
	print("EP2_BARE_HANDS_LIGHT: %s (%d checks, %d failed)" % ["ALL PASS" if failures == 0 and checks > 0 else "FAILED", checks, failures])
	get_tree().quit(1 if failures else 0)


func _open(scene: String) -> void:
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.purchase_sniper("btc")
	if scene == "river_cover": st.mark_day88_outflow_started()
	room = load("res://src/episode2/chamber/%s.tscn" % scene).instantiate()
	add_child(room)
	room.set_physics_process(false)
	room.bind_armory(st)
	room.setup(0, [], 0)
	cam = room._camera


func _push() -> void:
	_open("logans_lake")
	var c := room as LogansLakeChamber
	c._beat = LogansLakeChamber.Beat.STAGE
	c._player_pos = c._collide(LogansLakeChamber.STAGING_MARK)
	c._look_yaw = PI * 0.5
	c._look_pitch = -0.35
	for i in 30: c.step(DT)
	c._grab_cargo()
	for stage in [["hands_on", 80, 0.0, 0.0], ["looking_right", 2, 0.0, -0.45], ["looking_left", 2, 0.0, 0.45], ["leaning", 25, 1.0, 0.0], ["leaning_looking_right", 2, 0.0, -0.45]]:
		for i in int(stage[1]):
			c._look_yaw = PI * 0.5 + float(stage[3])
			c._look_pitch = -0.35
			c._move_input = Vector2(0.0, stage[2])
			c.step(DT)
		await _judge("push " + str(stage[0]), c._cargo_hands)
	_whole("push", c._cargo_hands)
	c.free()


func _rope() -> void:
	_open("river_cover")
	var c := room as RiverCoverChamber
	var post: Array = c._barracks[0]
	for i in 10: c.step(DT)
	c._player_pos = (post[0] as Vector3) + (post[2] as Vector3) * 2.6
	c._ground_y = c._player_pos.y
	var eye: Vector3 = c._player_pos + Vector3(0.0, c.eye_height, 0.0)
	var far: Vector3 = c.river_point(c.river_s_of(RiverCoverChamber.LAUNCH_POINT))
	var to: Vector3 = (far - eye).normalized()
	c._look_yaw = atan2(to.x, to.z)
	c._look_pitch = asin(to.y)
	c._make_rope()
	c._rope_barrack = 0
	c._rope.take_in_hand()
	var hands: Ep2RopeHands = c._rope_hands
	hands.take_up()
	await _work(c, eye, far, 1)
	await _picture()                                   # the key light is in the picture from its second drawing on
	await _work(c, eye, far, 60)
	await _judge("rope swing", hands._arms)
	hands.cast()
	await _work(c, eye, far, 18)
	await _judge("rope cast", hands._arms)
	hands.hold()
	await _work(c, eye, far, 40)
	await _judge("rope hold", hands._arms)
	for k in 2:
		hands.pull()
		await _work(c, eye, far, 8)
		await _judge("rope pull %d in" % k, hands._arms)
		await _work(c, eye, far, 12)
		await _judge("rope pull %d reach" % k, hands._arms)
		await _work(c, eye, far, 20)
	_whole("rope", hands._arms)
	c.free()


## The rope in his hands for `frames`, with the gun told what the room tells it.
func _work(c: RiverCoverChamber, eye: Vector3, far: Vector3, frames: int) -> void:
	cam.global_transform = Transform3D(Basis.IDENTITY, eye).looking_at(eye + c._look_dir() * 10.0)
	cam.fov = Ep2Interlude.FPS_FOV
	for i in frames:
		c._rope_hands.step(DT, eye, c._look_yaw, c._look_pitch, far)
		c._tick_viewmodel(DT)


const MARK := "shader_type spatial;\nrender_mode unshaded, cull_disabled, fog_disabled;\nuniform mat4 hand; uniform vec3 at; uniform vec3 out_way; uniform bool arm;\nvarying vec3 p;\nvoid vertex() { p = (hand * vec4(VERTEX, 1.0)).xyz; }\nvoid fragment() {\n\tfloat along = dot(p - at, out_way);\n\tALBEDO = arm ? vec3(0.0, 1.0, 0.0) : (along > -0.15 ? vec3(0.0, 0.0, 1.0) : (along < -0.2 ? vec3(1.0, 0.0, 0.0) : vec3(0.0)));\n}\n"


func _picture() -> Image:
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	return img


## Draw the pose, then the same pose with every part of him in a flat key colour, and read each part's own pixels off the first.
func _judge(pose: String, arms: Node3D) -> void:
	for l in room.find_children("*", "CanvasLayer", true, false): l.visible = false
	var seen: Image = await _picture()
	if OS.has_environment("SHOT_OUT"): seen.save_png("%s/%s.png" % [OS.get_environment("SHOT_OUT"), pose.replace(" ", "_")])
	var was: Array = []
	var shader := Shader.new()
	shader.code = MARK
	for i in 2:
		var hand: Node3D = arms._hands[i]
		for m: MeshInstance3D in hand.find_children("*", "MeshInstance3D", true, false):
			var key := ShaderMaterial.new()
			key.shader = shader
			key.set_shader_parameter("hand", Projection(Ep2LilBluntArms._in_hand(hand, m)))
			key.set_shader_parameter("at", Ep2LilBluntArms.mouth(i == 0))
			key.set_shader_parameter("out_way", Ep2ArmoryGunView._side(Ep2LilBluntArms.MOUTH_OUT, i == 0).normalized())
			key.set_shader_parameter("arm", m.name == &"ForearmSkin")
			was.append([m, m.material_override])
			m.material_override = key
	var parts: Image = await _picture()
	if OS.has_environment("SHOT_OUT"): parts.save_png("%s/%s_parts.png" % [OS.get_environment("SHOT_OUT"), pose.replace(" ", "_")])
	for w in was: w[0].material_override = w[1]
	var got := [[], [], []]
	for y in range(0, seen.get_height(), 2):
		for x in range(0, seen.get_width(), 2):
			var k: Color = parts.get_pixel(x, y)
			for n in 3:
				if k[n] > 0.85 and k[(n + 1) % 3] < 0.12 and k[(n + 2) % 3] < 0.12: got[n].append(seen.get_pixel(x, y))
	for n in 3:
		var c: Color = _median(got[n])
		var most: Array = LIMITS[n]
		var own: bool = c.b < 0.85 * c.g if n < 2 else c.r >= c.g - 4.0
		var said: String = "%.0f,%.0f,%.0f over %d px" % [c.r, c.g, c.b, got[n].size()]
		check("%s: the %s is his own colour" % [pose, PARTS[n]], got[n].size() > 300 and c.r >= most[0] and c.r <= most[1] and c.g <= most[2] and own, said)


## No world shadow stripes his hands, nothing of the pistol is left in the fist, and the wrist stays inside the bracer.
func _whole(place: String, arms: Node3D) -> void:
	for i in 2:
		var left: bool = i == 0
		var hand: Node3D = arms._hands[i]
		var side: String = place + ": the " + ("left" if left else "right")
		var shaded: Array = []
		var tip: float = INF
		var filling: int = 0
		for m: MeshInstance3D in hand.find_children("*", "MeshInstance3D", true, false):
			if not (m.get_active_material(0) as BaseMaterial3D).disable_receive_shadows: shaded.append(m.name)
			if not str(m.name).begins_with("GunHand"): continue
			var at: Transform3D = Ep2LilBluntArms._in_hand(hand, m)
			var f: PackedVector3Array = at * m.mesh.get_faces()
			for t in range(0, f.size(), 3):
				tip = minf(tip, minf(f[t].x, minf(f[t + 1].x, f[t + 2].x)))
				var mid: Vector3 = Ep2ArmoryGunView._side((f[t] + f[t + 1] + f[t + 2]) / 3.0, left)
				if AABB(Vector3(-0.06, 0.15, -0.035), Vector3(0.08, 0.22, 0.05)).has_point(mid): filling += 1
		check(side + " hand takes no world shadow", shaded.is_empty(), str(shaded))
		check(side + " fist has no trigger finger sticking out", tip > -0.2, "%.3f" % tip)
		check(side + " fist holds no filling cut from a pistol grip", filling < 20, "%d faces" % filling)
		check(side + " wrist stays inside the bracer", _through(hand, left) == 0, "%d points through the leather" % _through(hand, left))


## How many points of his wrist lie outside the bracer round it.
func _through(hand: Node3D, left: bool) -> int:
	var plain: Node3D = Ep2LilBluntArms.glove(left)
	var band: PackedVector3Array = Ep2LilBluntArms._bracer_mesh(plain, left).get_faces()
	plain.free()
	var out_way: Vector3 = Ep2ArmoryGunView._side(Ep2LilBluntArms.MOUTH_OUT, left).normalized()
	var at: Vector3 = Ep2LilBluntArms.mouth(left)
	var arm: MeshInstance3D = hand.get_node("ForearmSkin")
	var seen := {}
	var n: int = 0
	for v in arm.mesh.get_faces():
		if seen.has(v): continue
		seen[v] = true
		var p: Vector3 = arm.transform * v - at
		var along: float = p.dot(out_way)
		var off: Vector3 = p - out_way * along
		if along < -0.12 or along > -0.03 or off.length() < 0.09 or off.length() > 0.2: continue
		off = off.normalized()
		var covered := false
		for t in range(0, band.size(), 3):
			if Geometry3D.ray_intersects_triangle(p + at, off, band[t], band[t + 1], band[t + 2]) != null:
				covered = true
				break
		if not covered: n += 1
	return n


func _median(of: Array) -> Color:
	if of.is_empty(): return Color(0, 0, 0)
	var out := Color()
	for i in 3:
		var v: Array = of.map(func(c: Color) -> float: return c[i] * 255.0)
		v.sort()
		out[i] = v[v.size() / 2]
	return out
