extends Node
## The mine lift's view: from the lever to the top, Inferno's drawn skin never fills Lil Blunt's screen, wherever he stands in the cage.
## Real chamber, real fixed standing places; the skin is deformed on the CPU and splatted on a 32 x 18 grid of his own camera's screen.
## Run: godot --headless res://tests/ep2_lift_view_test.tscn [-- part=0|1|2]   (one third of the places)
const F := preload("res://src/debug/ep2_spatial_fit.gd")
const DT := 1.0 / 30.0
const GX := 32
const GY := 18
const MAX_AHEAD := 0.45       # share of the screen he may cover while Lil Blunt looks at the gate or where the game turns him
const MAX_AT_HIM := 0.40      # ...and while he looks straight at him
const MIN_SKIN_M := 0.55      # his nearest skin to the eye
const MIN_TURN_M := 0.35      # ...and he or his rifle while he turns round
const MAX_EASE_MPS := 2.0     # Lil Blunt makes room at a walk, never in a jump
const PLACES := {
	"walked straight on": Vector2(0.0, 0.14), "middle of the cage": Vector2(0.0, 0.0), "by the lever": Vector2(-1.3, 0.35),
	"left of the lever": Vector2(-1.3, -0.4), "Inferno's own corner": Vector2(-1.4, 1.4), "at the gate": Vector2(0.0, 1.4),
	"far gate corner": Vector2(1.4, 1.4), "right wall": Vector2(1.4, 0.0), "walkway corner": Vector2(-1.4, -1.4), "just inside": Vector2(0.0, -1.4)}
var checks := 0
var failures := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


## The drawn points of whatever he carries (rigid meshes: the rifle).
func _held(bull: Node) -> PackedVector3Array:
	var out := PackedVector3Array()
	for n in bull.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin != null or not mi.is_visible_in_tree():
			continue
		var faces: PackedVector3Array = mi.get_meta("view_faces", PackedVector3Array())
		if faces.is_empty():
			faces = mi.mesh.get_faces()
			mi.set_meta("view_faces", faces)
		for i in range(0, faces.size(), 5):
			out.append(mi.global_transform * faces[i])
	return out


## Share of the screen `pts` cover for an eye at `eye` looking along `yaw`, `pitch` (vertical fov FPS_FOV, 16:9).
func _share(pts: PackedVector3Array, eye: Vector3, yaw: float, pitch: float) -> float:
	var f := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var r: Vector3 = f.cross(Vector3.UP).normalized()
	var u: Vector3 = r.cross(f)
	var th: float = tan(deg_to_rad(Ep2Interlude.FPS_FOV) * 0.5)
	var hit: Dictionary = {}
	for p in pts:
		var d: Vector3 = p - eye
		var z: float = d.dot(f)
		if z < 0.05:
			continue
		var x: float = d.dot(r) / (z * th * 16.0 / 9.0)
		var y: float = d.dot(u) / (z * th)
		if absf(x) < 1.0 and absf(y) < 1.0:
			hit[int((x + 1.0) * 0.5 * GX) + GX * int((y + 1.0) * 0.5 * GY)] = true
	return float(hit.size()) / float(GX * GY)


func _ride(tag: String, at: Vector2, first: bool, pushing := false) -> void:
	var lift: MineLiftChamber = load("res://src/episode2/chamber/mine_lift.tscn").instantiate()
	add_child(lift)
	lift.set_process(false)
	lift.set_physics_process(false)
	lift.setup()
	await get_tree().process_frame
	var bull: Ep2Actor = lift.get_bull()
	F.attach_tap(bull)
	if first:                                      # he is there before Inferno is
		lift._player_pos = Vector3(at.x, 0.0, at.y)
	var m := {"ahead": 0.0, "ahead_at": "", "him": 0.0, "near": INF, "turn": INF, "near_at": "", "out": 0.0, "pen": 0.0, "ease": 0.0, "lever": INF, "bars": 0.0}
	var n := 0
	var rise_end := false
	var last: Vector3 = lift._player_pos
	for i in int(70.0 / DT):
		if lift.get_beat_name() == "SURFACE":
			rise_end = true
			if bull.position.z > 3.2:
				break
		# let him take his place on foot: the last stretch of the walk he would do with the keys
		if not first and lift.get_beat_name() == "ARRIVE" and not lift.is_show_active() and lift._player_pos.z < -3.0:
			lift._player_pos = Vector3(0.0, 0.0, -1.5)
			last = lift._player_pos
		if not first and lift.get_beat_name() in ["ARRIVE", "BOARD", "LEVER"] and lift._player_pos.z > -3.0 and n < 45:
			n += 1
			var want := Vector3(at.x - lift._player_pos.x, 0.0, at.y - lift._player_pos.z)
			if want.length() > 0.12:
				var q: Vector3 = lift._collide(lift._player_pos + want.normalized() * 2.4 * DT)
				lift._player_pos.x = q.x
				lift._player_pos.z = q.z
			last = lift._player_pos
		if pushing and lift.get_beat_name() in ["LEVER", "RISE"]:      # he keeps walking at Inferno, a little off centre
			lift._look_yaw = atan2(bull.position.x + 0.2 - lift._player_pos.x, bull.position.z - lift._player_pos.z)
			lift.set_move_input(Vector2(0.0, 1.0))
		lift.step(DT)
		await get_tree().process_frame
		var moved := Vector2(lift._player_pos.x - last.x, lift._player_pos.z - last.z).length() / DT
		if not pushing: m.ease = maxf(m.ease, moved)
		last = lift._player_pos
		m.pen = maxf(m.pen, F.point_penetration_cm(bull, lift._player_pos, MineLiftChamber.BODY_R, 1.6))
		var beat: String = lift.get_beat_name()
		if beat in ["ARRIVE", "BOARD"] and lift._on_cage and bull.position.z > 0.5 and i % 3 == 0:     # he turns round with his rifle
			var turning: PackedVector3Array = F.skinned_points(bull, 5)
			turning.append_array(_held(bull))
			for p in turning:
				m.turn = minf(m.turn, p.distance_to(lift._player_pos + Vector3.UP * lift.eye_height))
		if beat == "LEVER":
			m.lever = minf(m.lever, lift.lever_contact_error())
		if beat == "SURFACE" and i % 3 == 0:
			m.bars = maxf(m.bars, _through_gate(F.skinned_points(bull, 5), lift._gate_open))
		var k: int = 3 if beat == "LEVER" else 8 if lift._rise_t < 3.0 else 90
		if not beat in ["LEVER", "RISE"] or i % k != 0:
			continue
		var pts: PackedVector3Array = F.skinned_points(bull, 5)
		pts.append_array(_held(bull))
		var eye: Vector3 = lift._player_pos + Vector3.UP * lift.eye_height
		var here := "%s inferno %s facing %.1f him %s" % [beat, str(bull.position.snapped(Vector3.ONE * 0.01)), bull.facing, str(lift._player_pos.snapped(Vector3.ONE * 0.01))]
		for look in [[lift.get_look_yaw(), lift._look_pitch], [0.0, 0.0]]:
			var s: float = _share(pts, eye, look[0], look[1])
			if s > m.ahead:
				m.ahead = s
				m.ahead_at = here
		var to: Vector3 = bull.position - eye
		m.him = maxf(m.him, _share(pts, eye, atan2(to.x, to.z), 0.0))
		for p in pts:
			var d: float = p.distance_to(eye)
			if d < m.near:
				m.near = d
				m.near_at = here
		var cy: float = lift.get_cage_y()
		var h: float = MineLiftChamber.CAGE_HALF - 0.12
		m.out = maxf(m.out, _out(pts, h))
	print("PLACE %-22s first %s | ahead %2.0f%% at him %2.0f%% near %.2f m | out %.1f cm pen %.1f cm lever %.3f eased %.2f m/s bars %.1f cm | %s" % [tag, first, m.ahead * 100.0, m.him * 100.0, m.near, m.out, m.pen, m.lever, m.ease, m.bars, m.near_at])
	var who := "%s%s" % [tag, " (there first)" if first else " (walking at him)" if pushing else ""]
	check("%s: he covers at most %d%% of the view ahead" % [who, MAX_AHEAD * 100], rise_end and m.ahead <= MAX_AHEAD, "%.0f%% %s" % [m.ahead * 100.0, m.ahead_at])
	check("...at most %d%% when looked straight at" % (MAX_AT_HIM * 100), rise_end and m.him <= MAX_AT_HIM, "%.0f%%" % (m.him * 100.0))
	check("...and no part of him comes nearer the eye than %.2f m" % MIN_SKIN_M, m.near >= MIN_SKIN_M, "%.2f m" % m.near)
	check("...nor does he or his rifle as he turns round in the cage", m.turn >= MIN_TURN_M, "%.2f m" % m.turn)
	check("...his fist closes on the grip, he stays in the cage and out of Lil Blunt", m.lever <= MineLiftChamber.LEVER_CONTACT_M and m.out <= 0.0 and m.pen <= 0.0,
		"lever %.3f m, out %.1f cm, inside %.1f cm" % [m.lever, m.out, m.pen])
	check("...and Lil Blunt is never jumped anywhere", m.ease <= MAX_EASE_MPS, "%.2f m/s" % m.ease)
	check("...and he walks out at the top through the open gate, not its bars or posts", m.bars <= 5.0, "%.1f cm" % m.bars)
	lift.queue_free()
	await get_tree().process_frame


func _out(pts: PackedVector3Array, h: float) -> float:
	var worst: float = 0.0
	for p in pts:
		worst = maxf(worst, maxf(absf(p.x), absf(p.z)) - h)
	return worst * 100.0


## How deep (cm) his skin is in the gate's closed part or the door post while he crosses the gate's plane.
func _through_gate(pts: PackedVector3Array, open: float) -> float:
	var plane: float = MineLiftChamber.CAGE_HALF - 0.05
	var post: float = MineLiftChamber.CAGE_DOOR_HALF
	var gate_left: float = -post - 0.05 + 2.3 * open
	var worst: float = 0.0
	for p in pts:
		if absf(p.z - plane) < 0.04 and p.y < MineLiftChamber.TOP_Y + 3.2:
			worst = maxf(worst, maxf(absf(p.x) - post, p.x - gate_left))
	return worst * 100.0


func _ready() -> void:
	print("EP2 LIFT VIEW:")
	var only: int = -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="): only = int(a.substr(5))
	var i := 0
	for tag: String in PLACES:
		for first in ([false, true] if tag in ["by the lever", "Inferno's own corner", "walked straight on", "just inside", "at the gate"] else [false]):
			if only < 0 or i % 3 == only:
				await _ride(tag, PLACES[tag], first)
			i += 1
	if only < 0 or only == 2:
		await _ride("middle of the cage", PLACES["middle of the cage"], false, true)
	print("EP2_LIFT_VIEW: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)
