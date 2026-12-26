extends Node
## The Stockpile's gold rock and its reluctant barrow man, in the real town. Nothing that moves wears a picture fixed to the ground; the
## pick knocks the dirt off a rock blow by blow before the hammer man lifts that same rock; the barrow man smokes, wants to be let alone,
## and has to be asked before he works.
## godot --headless --path . res://tests/ep2_stockpile_pick_smoke_test.tscn [-- only=<grain|pick|smoke>]
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const DT := 0.05
const FAR := Vector3(12.0, 0.0, 1440.0)
var failures: int = 0
var checks: int = 0
var town: GoldTownChamber
var sp: Node
var yard: Node


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	checks += 1
	if not ok:
		failures += 1


func _ready() -> void:
	var only: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="): only = a.trim_prefix("only=")
	town = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	town.setup(0, [], 0)
	sp = town.get("_stockpile")
	sp.set_process(false)
	yard = sp.hands
	yard.rng.seed = 7
	yard._errand_t = INF
	town._player_pos = FAR
	town._beat = town.Beat.TO_BAR
	if only in ["", "grain"]: await _grain()
	if only in ["", "pick"]: await _pick()
	if only in ["", "smoke"]: await _smoke()
	town.free()
	print("STOCKPILE PICK AND SMOKE: %s (%d checks)" % ["ALL PASS" if failures == 0 else "%d FAIL" % failures, checks])
	get_tree().quit(1 if failures else 0)


func _tick(seconds: float, until: Callable = func() -> bool: return false) -> bool:
	for i in int(seconds / DT):
		if until.call(): return true
		sp.tick(DT)
	return until.call()


func _hurt(m: Node3D) -> void:
	m.wound = {"part": "leg", "side": "Left", "bone": "LeftUpLeg", "local": Vector3.ZERO}
	m.down = "hurt"


# ---------------------------------------------------------------- the picture travels with the thing
func _grain() -> void:
	print("-- what moves carries its own grain")
	var where: Dictionary = {}
	var moved: Dictionary = {}
	for i in int(150.0 / DT):
		sp.tick(DT)
		town.step(DT)
		if i % 20 != 0: continue
		for mi: MeshInstance3D in town.find_children("*", "MeshInstance3D", true, false):
			var x: Transform3D = mi.global_transform
			if where.has(mi) and (where[mi] as Transform3D).origin.distance_to(x.origin) > 0.02: moved[mi] = true
			where[mi] = x
	var fixed: Array = []
	for mi in moved:
		if not is_instance_valid(mi) or mi.mesh == null: continue
		for k in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(k) as BaseMaterial3D
			if mat != null and mat.uv1_triplanar and mat.uv1_world_triplanar:
				fixed.append(str(town.get_path_to(mi)))
				break
	var names: Array = moved.keys().filter(is_instance_valid).map(func(m: Node) -> String: return str(m.name))
	check("both barrows, the shovel, the pick and the sledge were seen moving", ["Barrow_Frame", "Shovel_Handle", "Handle", "Sledge"].all(func(n: String) -> bool: return n in names)
		and names.count("Barrow_Frame") == 2, "%d things moved" % names.size())
	check("none of them has the ground's picture sliding over it", fixed.is_empty(), str(fixed))
	for b: Node3D in [sp.barrow, yard.barrow.node]:
		var tyre := b.find_child("Wheel_Tyre", true, false) as MeshInstance3D
		check("%s: dark iron, no mirror for the sand" % b.name, (tyre.get_active_material(0) as BaseMaterial3D).albedo_color.v < 0.35)


# ---------------------------------------------------------------- the pick, then the hammer
func _pick() -> void:
	print("-- the rock is picked clean, then lifted, then broken")
	var p = yard.shovels.stacker
	check("the man at the heap has a pickaxe", p.node.name == "Pickaxe" and yard.find_child("StackerShovel", true, false) == null)
	var lumps: int = sp.rock.crust.size()
	var blows: int = 0
	var worst: float = 0.0
	var rocks: int = 0
	var dirty: int = 0
	var gap: float = 0.0
	var jump: float = 0.0
	var was: String = ""
	var under: float = INF
	var flat_blow: float = 0.0
	var men: float = INF
	var last := Vector3.INF
	for i in int(240.0 / DT):
		sp.tick(DT)
		if sp.rock.crust.size() < lumps and yard.by_id.stacker.state == "pick":
			blows += lumps - sp.rock.crust.size()
			worst = maxf(worst, (p.node.global_transform * p.TIP).distance_to(sp.rock.home))
			under = minf(under, (p.node.global_transform * p.TIP).y - SITE.ground(sp.rock.home))
		lumps = sp.rock.crust.size()
		var b = sp.by_id["breaker"]
		if b.state == "lift" and was != "lift":
			rocks += 1
			dirty += lumps
			gap = maxf(gap, Vector2(b.folk.position.x - sp.rock.home.x, b.folk.position.z - sp.rock.home.z).length())
			last = sp.next_boulder.global_position
		if b.state in ["lift", "to_block", "set"] and last != Vector3.INF:
			var at: Vector3 = sp.boulder.global_position if sp.boulder.visible else sp.next_boulder.global_position
			jump = maxf(jump, at.distance_to(last))
			last = at
		if b.state == "swing" and b.leg == 1 and b.t < 0.8:
			flat_blow = maxf(flat_blow, absf(sp.sledge.global_basis.x.normalized().y))
		was = b.state
		men = minf(men, b.folk.position.distance_to(yard.by_id.stacker.m.position))
	check("every blow of the pick knocks a lump off", blows >= 24 and yard.stacked >= blows, "%d blows" % blows)
	check("...and lands on the rock, not in the air or the ground", worst < 0.36 and under > 0.0, "%.2f m from its middle, %.2f m up" % [worst, under])
	check("the hammer man takes rock after rock", rocks >= 4, "%d" % rocks)
	check("...only when all the dirt is off", dirty == 0, "%d lumps" % dirty)
	check("...from right beside it", gap < 0.62, "%.2f m" % gap)
	check("...and it is the same rock all the way to the block", jump < 0.16, "%.2f m a step" % jump)
	check("the hammer comes down on its face", flat_blow > 0.75, "%.2f" % flat_blow)
	check("nobody stands under the pick", men > 1.2, "%.2f m" % men)
	check("the hammer man is called over", "clean" in sp.calls.made)
	town._player_pos = sp.rock.home + SITE.xform().basis * Vector3(0.0, 0.0, 0.8)
	_tick(1.6)
	var left: int = sp.rock.crust.size()
	_tick(1.0)
	check("no pick comes down beside Lil Blunt", sp.rock.crust.size() == left, "%d, %d" % [left, sp.rock.crust.size()])
	town._player_pos = FAR
	_tick(60.0, func() -> bool: return sp.rock.here() and not sp.rock.crust.is_empty() and yard.by_id.foreman.state != "shoo")
	_hurt(yard.by_id.stacker.m)
	var made: int = sp.ore.made
	_tick(150.0, func() -> bool: return sp.ore.made >= made + 8)
	check("with nobody on the pick the hammer man helps himself", sp.ore.made >= made + 8, "%d pieces" % (sp.ore.made - made))
	yard.by_id.stacker.m.down = ""
	await get_tree().process_frame


# ---------------------------------------------------------------- the barrow man
func _smoke() -> void:
	print("-- the man at the barrow smokes and wants to be let alone")
	var h = sp.by_id["hauler"]
	var s = sp.smoke
	var m: Node3D = h.folk
	var near: float = INF
	var parked: float = 0.0
	var balked: int = 0
	var pushed: int = 0
	var lost: int = 0
	var was: String = ""
	var unasked: int = 0
	var d0: int = s.draws
	for i in int(200.0 / DT):
		sp.tick(DT)
		if i % 4 == 0: await get_tree().process_frame
		if h.state == "park":
			parked += DT
			if s.t > s.UP_AT + 0.4 and s.t < s.DOWN_AT: near = minf(near, (m.wanted_at("Right") as Vector3).distance_to(s.lips()))
		if h.state != was:
			if h.state == "balk": balked += 1
			if h.state == "grip" and was != "balk": unasked += 1
			was = h.state
		if h.state == "push":
			pushed += 1
			if not s.in_lips or s.stick.global_position.distance_to(s.lips()) > 0.10: lost += 1
	check("he draws on his smoke, again and again", s.draws - d0 >= 5 and near < 0.20, "%d times in %.0f s by the barrow, hand %.2f m from his lips" % [s.draws - d0, parked, near])
	check("he never takes the shafts without putting it off first", balked >= 2 and unasked == 0, "%d times" % balked)
	check("...and works with it between his lips", pushed > 20 and lost == 0, "%d of %d steps" % [lost, pushed])
	for i in 3:
		check("...and says so: take %d" % i, sp.voice.length(m, "yard_balk_%d" % i) > 1.0)
	_tick(200.0, func() -> bool: return h.state == "park" and h.t > 1.0 and h.t < 4.0)
	sp.voice.log.clear()
	town._player_pos = m.global_position + m.global_basis.x.normalized() * -1.9 + m.global_basis.z.normalized() * 0.3
	var him: Vector3 = town._player_pos
	_tick(2.0)
	check("Lil Blunt comes up to him: he says to leave him be", sp.voice.log.any(func(id: String) -> bool: return id.begins_with("yard_smoke_")), str(sp.voice.log))
	check("...with a wave of his free hand", s.waved >= 1 and m.wants("Left") > 0.0)
	_tick(2.5)
	check("...and shows him his back", m.global_basis.z.normalized().dot((him - m.global_position).normalized()) < 0.0 and s.bothered)
	var said: int = sp.voice.log.count("yard_smoke_0") + sp.voice.log.count("yard_smoke_1") + sp.voice.log.count("yard_smoke_2") + sp.voice.log.count("yard_smoke_3")
	check("...once, not over and over", said == 1, "%d" % said)
	town._player_pos = FAR
	check("left alone, he turns back to his barrow", _tick(8.0, func() -> bool: return absf(wrapf(m.rotation.y - h.home_yaw, -PI, PI)) < 0.15))
	check("...and the work still gets done", _tick(120.0, func() -> bool: return h.state == "tip"))
	_hurt(m)
	sp.tick(DT)
	check("a man who is shot has no smoke hanging in the air", not s.stick.visible)
	m.down = ""
