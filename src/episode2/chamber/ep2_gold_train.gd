class_name Ep2GoldTrain
extends Node3D
## A GoldMine steam train for each day in the white paper: 288 and 888 (Gold Vein payouts), 2888 (the longest Fort Knox lock).
## The later the day, the longer and bigger the train. Nose toward -X, rail head at y 0; wheels and rods follow the distance rolled.
## Shooting it costs FINE_BTC, and the purse may go below zero.

const MODEL := "res://src/episode2/extras/train/gold_train.glb"
const ART := "res://src/episode2/extras/train/"
const GM_DISC := "res://src/episode2/extras/auction/gm_logo_disc.png"
const SPARE_LOCO := "res://src/assets/models/goldmine_train/goldmine_train.glb"    # drawn while the streamed pack is missing
const GROUP := "gold_train"
const CONSIST := ["VaultCar", "CoinCar", "Coach", "OreCar", "VaultCar", "Coach"]
const HALF := {"CoinCar": 3.9, "VaultCar": 3.95, "Coach": 4.45, "OreCar": 3.45}      # half length over the couplings, metres
const CAR_TOP := {"CoinCar": 4.4, "VaultCar": 3.95, "Coach": 4.2, "OreCar": 3.2}
const TENDER_END := 6.15
## Per day: `scale` is length and height, `width` the bodies' breadth (the wheels keep the gauge), `stretch` the metres added to the engine
## for its extra driving axles.
const KINDS := {
	288: {"scale": 1.0, "width": 1.0, "stretch": 0.0, "engine": "", "consist": CONSIST},
	888: {"scale": 1.1, "width": 1.06, "stretch": 1.93514, "engine": "gold_engine_888.glb",
		"consist": ["VaultCar", "CoinCar", "Coach", "OreCar", "VaultCar", "Coach", "OreCar", "VaultCar", "Coach"]},
	2888: {"scale": 1.2, "width": 1.12, "stretch": 3.87027, "engine": "gold_engine_2888.glb",
		"consist": ["VaultCar", "CoinCar", "Coach", "OreCar", "VaultCar", "Coach", "OreCar", "VaultCar", "Coach", "OreCar", "VaultCar", "Coach",
			"CoinCar", "VaultCar"]},
}
const DAYS := [288, 888, 2888]
const FUNNEL := Vector3(-4.68, 4.45, 0.0)
const WHISTLE := Vector3(-0.16, 4.2, 0.0)
const BELL := Vector3(-3.53, 3.1, 0.0)
const CYLINDER := Vector3(-5.35, 0.75, 0.0)
const DRIVER_R := 0.72
const CRANK := 0.24
const ROD_REACH := 1.7297
const CAR_WHEEL_R := 0.43
const PILOT_WHEEL_R := 0.36
const TENDER_WHEEL_R := 0.37
const FINE_BTC := 10
const FINE_GAP := 8.0                    # s: one bill per burst, however many rounds land in it
const RANGE := 180.0
const HIT_SOUNDS := ["train_hit_a.wav", "train_hit_b.wav"]
const SOUND_DIR := "res://src/episode2/extras/audio/town/"

static var _materials: Dictionary = {}

var cars: Array[Node3D] = []
var day: int = 288
var length_behind: float = TENDER_END     # from the origin back to the last coupling
var streamed: bool = false                # the full model is drawn, not the spare
var hits: int = 0
var bills: int = 0

var _consist: Array = CONSIST
var _boxes: Array[AABB] = []
var _wheels: Array = []                   # [node, radius]
var _car_wheels: MultiMesh                # every car wheelset of the train, drawn together
var _car_axles: Array[Transform3D] = []
var _size := Vector3.ONE
var _drivers: Array[Node3D] = []
var _rods: Dictionary = {}
var _rod_home: Vector3
var _main_home: Vector3
var _angle: float = 0.0
var _t: float = 0.0
var _billed_at: float = -INF
var _hit_voices: Array[AudioStreamPlayer3D] = []


static func make(for_day: int = 288) -> Ep2GoldTrain:
	var train := Ep2GoldTrain.new()
	train._set_day(for_day)
	train.add_to_group(GROUP)
	train.dress()
	return train


## Turn this train into the one for another day. Meant for while it is out of sight.
func change_day(to: int) -> void:
	if to == day:
		return
	_set_day(to)
	streamed = false
	_strip()
	dress()


func _set_day(to: int) -> void:
	day = to
	var kind: Dictionary = KINDS[to]
	_consist = kind["consist"]
	_size = Vector3(kind["scale"], kind["scale"], kind["width"])


## A point on the Day 288 engine, moved to the same fitting on this one. `behind_boiler`: it sits aft of the added length.
func fitting(at: Vector3, behind_boiler: bool = false) -> Vector3:
	return (at + Vector3(float(KINDS[day]["stretch"]) if behind_boiler else 0.0, 0.0, 0.0)) * _size


## How much bigger than the Day 288 train it is; its sounds are that much deeper and its smoke that much thicker.
func bulk() -> float:
	return _size.y


## Draw the train, or replace the spare once the streamed pack has arrived. Cheap when there is nothing to do.
func dress() -> void:
	if streamed or (not cars.is_empty() and not ResourceLoader.exists(MODEL)):
		return
	_strip()
	var stretch: float = KINDS[day]["stretch"]
	_boxes.assign([AABB(Vector3(-7.1, 0.0, -1.25) * _size, Vector3(13.2 + stretch, 3.5, 2.5) * _size),
		AABB(Vector3(-5.3, 3.4, -0.6) * _size, Vector3(1.2, 1.05, 1.2) * _size)])
	length_behind = (TENDER_END + stretch) * _size.x
	if ResourceLoader.exists(MODEL):
		_dress_streamed()
	else:
		_dress_spare()


func _strip() -> void:
	for old in find_children("*", "Node3D", false, false):
		if old.has_meta("train_body"):
			remove_child(old)
			old.queue_free()
	cars.clear()
	_wheels.clear()
	_car_wheels = null
	_car_axles.clear()
	_drivers.clear()
	_rods.clear()


func _dress_streamed() -> void:
	streamed = true
	var kit: Node3D = (load(MODEL) as PackedScene).instantiate() as Node3D
	var engine: String = ART + str(KINDS[day]["engine"])
	var own_engine: bool = KINDS[day]["engine"] != "" and ResourceLoader.exists(engine)
	var engine_kit: Node3D = (load(engine) as PackedScene).instantiate() as Node3D if own_engine else kit
	var loco: Node3D = _take(engine_kit.find_child("Loco", true, false) as Node3D, "Locomotive", 0.0)
	for n in loco.find_children("*", "Node3D", true, false):
		var part: String = n.name
		if part.begins_with("Wheel_"):
			(n as Node3D).scale.z = 1.0 / _size.z          # on the rails, however broad the body
			_wheels.append([n, PILOT_WHEEL_R if part.begins_with("Wheel_P") else TENDER_WHEEL_R])
		elif part.begins_with("Driver_"):
			_drivers.append(n)
		elif "Rod_" in part or part.begins_with("Cross_"):
			_rods[part] = n
	_rod_home = (_rods["SideRod_L"] as Node3D).position
	_main_home = (_rods["MainRod_L"] as Node3D).position
	var wheel_mesh: Mesh = null
	var bodies: Dictionary = {}
	for i in _consist.size():
		var kind: String = _consist[i]
		if not bodies.has(kind):
			var body: Node3D = kit.find_child(kind, true, false) as Node3D
			var axles: Array = []
			for w in body.find_children("Wheel_*", "MeshInstance3D", true, false):
				wheel_mesh = (w as MeshInstance3D).mesh
				axles.append((w as Node3D).position)
				w.get_parent().remove_child(w)
				w.free()
			bodies[kind] = [body, axles]
		var car: Node3D = _take((bodies[kind][0] as Node3D).duplicate() as Node3D, "Car%d" % i, _next_centre(kind))
		for at in bodies[kind][1]:
			_car_axles.append(Transform3D(Basis.from_scale(Vector3(_size.x, _size.y, 1.0)), car.transform * (at as Vector3)))
		_note_car(car, kind)
	_hang_car_wheels(wheel_mesh)
	kit.free()
	if own_engine:
		engine_kit.free()
	roll(0.0)


func _hang_car_wheels(mesh: Mesh) -> void:
	if mesh == null:
		return
	_car_wheels = MultiMesh.new()
	_car_wheels.transform_format = MultiMesh.TRANSFORM_3D
	_car_wheels.mesh = mesh.duplicate() as Mesh
	for s in mesh.get_surface_count():
		_car_wheels.mesh.surface_set_material(s, _material(mesh.surface_get_material(s).resource_name))
	_car_wheels.instance_count = _car_axles.size()
	var drawn := MultiMeshInstance3D.new()
	drawn.name = "CarWheels"
	drawn.set_meta("train_body", true)
	drawn.multimesh = _car_wheels
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn)


func _take(node: Node3D, as_name: String, x: float) -> Node3D:
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.owner = null
	node.name = as_name
	node.set_meta("train_body", true)
	node.position = Vector3(x, 0.0, 0.0)
	node.scale = _size
	var meshes: Array = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for m in meshes:
		var mesh: Mesh = (m as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var from: Material = mesh.surface_get_material(s)
			if from != null:
				(m as MeshInstance3D).set_surface_override_material(s, _material("Day%d" % day if from.resource_name == "Day288" else from.resource_name))
	for m in meshes:                         # the bodies' shadows cover the running gear
		if m != node:
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _next_centre(kind: String) -> float:
	return length_behind + float(HALF[kind]) * _size.x


func _note_car(car: Node3D, kind: String) -> void:
	var half: float = float(HALF[kind]) * _size.x
	cars.append(car)
	_boxes.append(AABB(Vector3(car.position.x - half + 0.25, 0.0, -1.3 * _size.z), Vector3(half * 2.0 - 0.5, float(CAR_TOP[kind]) * _size.y, 2.6 * _size.z)))
	length_behind += half * 2.0


func _dress_spare() -> void:
	if ResourceLoader.exists(SPARE_LOCO):
		var loco: Node3D = (load(SPARE_LOCO) as PackedScene).instantiate() as Node3D
		loco.name = "Locomotive"
		loco.set_meta("train_body", true)
		loco.scale = loco.scale * _size
		add_child(loco)
	for i in _consist.size():
		var kind: String = _consist[i]
		var car := Node3D.new()
		car.name = "Car%d" % i
		car.set_meta("train_body", true)
		car.position.x = _next_centre(kind)
		car.scale = _size
		var half: float = HALF[kind]
		_spare_box(car, Vector3(half * 2.0 - 0.7, 2.6, 2.4), 1.95, Color(0.30, 0.15, 0.10))
		_spare_box(car, Vector3(half * 2.0 - 0.4, 0.2, 2.7), 3.35, Color(0.10, 0.09, 0.09))
		_spare_box(car, Vector3(half * 2.0 - 0.5, 0.3, 2.2), 0.62, Color(0.10, 0.09, 0.09))
		add_child(car)
		_note_car(car, kind)


func _spare_box(parent: Node3D, size: Vector3, y: float, colour: Color) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.95
	mi.material_override = m
	mi.position.y = y
	parent.add_child(mi)


## The look of each named surface in the model, shared by every train.
## Load the Day 288 train's paint one surface per slice, ahead of make().
static func warm_paint() -> void:
	for surface in ["Iron", "Under", "Steel", "Brass", "Wood", "Sides", "Day288"]:
		if Ep2Slice.due(): await Ep2Slice.next()
		_material(surface)


static func _material(surface: String) -> StandardMaterial3D:
	if _materials.has(surface):
		return _materials[surface]
	var m := StandardMaterial3D.new()
	m.resource_name = surface
	match surface:
		"Iron": _paint(m, "train_iron.jpg", Color(0.82, 0.78, 0.76), 0.45, 0.42)
		"Under": _paint(m, "train_iron.jpg", Color(0.36, 0.34, 0.33), 0.1, 0.85)
		"Steel": _paint(m, "train_iron.jpg", Color(1.5, 1.4, 1.32), 0.5, 0.4)
		"Brass": _paint(m, "train_brass.jpg", Color(1.15, 1.02, 0.86), 0.55, 0.34)
		"Wood": _paint(m, "train_wood.jpg", Color(0.95, 0.9, 0.9), 0.0, 0.6)
		"Sides":
			_paint(m, "train_sides.jpg", Color(0.62, 0.60, 0.59), 0.0, 0.7)
			m.metallic_specular = 0.15
			_glow(m, "train_glow.jpg", 1.2)
		"SidesGlow":
			_paint(m, "train_sides.jpg", Color(0.7, 0.66, 0.64), 0.0, 0.5)
			m.metallic_specular = 0.15
			_glow(m, "train_glow.jpg", 0.6)
		"Day288", "Day888", "Day2888":
			var plate: String = surface.to_lower() + "_medallion.jpg"
			_paint(m, plate, Color(0.72, 0.70, 0.66), 0.0, 0.55)
			m.metallic_specular = 0.12
			_glow(m, plate, 0.5)
			m.disable_fog = true             # the symbol stays readable through the town's haze
		"GmDisc":
			m.albedo_texture = load(GM_DISC) if ResourceLoader.exists(GM_DISC) else null
			m.roughness = 0.4
		"Lamp": _light(m, Color(0.95, 0.78, 0.46), 0.55)
		"Glow": _light(m, Color(1.0, 0.62, 0.26), 1.1)
		"Pane":
			_light(m, Color(0.30, 0.17, 0.07), 0.6)
			m.roughness = 0.15
		"Gold":
			m.albedo_color = Color(0.95, 0.66, 0.20)
			m.metallic = 0.4
			m.roughness = 0.32
			m.emission_enabled = true
			m.emission = Color(0.25, 0.14, 0.02)
		"Coal":
			m.albedo_color = Color(0.045, 0.045, 0.05)
			m.roughness = 0.55
	_materials[surface] = m
	return m


static func _paint(m: StandardMaterial3D, file: String, tint: Color, metal: float, rough: float) -> void:
	m.albedo_texture = load(ART + file) if ResourceLoader.exists(ART + file) else null
	m.albedo_color = tint
	m.metallic = metal
	m.roughness = rough


static func _glow(m: StandardMaterial3D, file: String, energy: float) -> void:
	m.emission_enabled = true
	m.emission = Color.BLACK
	m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	m.emission_texture = load(ART + file) if ResourceLoader.exists(ART + file) else null
	m.emission_energy_multiplier = energy


static func _light(m: StandardMaterial3D, colour: Color, energy: float) -> void:
	m.albedo_color = colour
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = energy


## Turn everything that turns for `metres` of track rolled toward -X.
func roll(metres: float) -> void:
	if not streamed:
		return
	_angle = fposmod(_angle + metres / (DRIVER_R * _size.x), TAU * 1000.0)
	var travelled: float = _angle * DRIVER_R                  # in the model's own metres
	for w in _wheels:
		(w[0] as Node3D).rotation.z = fposmod(travelled / float(w[1]), TAU)
	if _car_wheels != null:
		var turn := Basis(Vector3.BACK, fposmod(travelled / CAR_WHEEL_R, TAU))
		for i in _car_axles.size():
			_car_wheels.set_instance_transform(i, Transform3D(_car_axles[i].basis * turn, _car_axles[i].origin))
	for d in _drivers:
		d.rotation.z = fposmod(_angle, TAU)
	for side in [["L", 0.0], ["R", PI * 0.5]]:
		var a: float = _angle + float(side[1])
		var pin := Vector3(cos(a), sin(a), 0.0) * CRANK
		(_rods["SideRod_" + str(side[0])] as Node3D).position = _rod_home + pin
		var slide: float = pin.x - sqrt(ROD_REACH * ROD_REACH - pin.y * pin.y) + ROD_REACH
		var main: Node3D = _rods["MainRod_" + str(side[0])]
		main.position = _main_home + Vector3(slide, 0.0, 0.0)
		main.rotation.z = asin(pin.y / ROD_REACH)
		(_rods["Cross_" + str(side[0])] as Node3D).position = _main_home + Vector3(slide, 0.0, 0.0)


func _process(delta: float) -> void:
	_t += delta


## Distance along a normalized world ray to the train, or INF. An unseen train is not there.
func ray_distance(eye: Vector3, direction: Vector3) -> float:
	if not is_inside_tree() or not is_visible_in_tree():
		return INF
	var inv: Transform3D = global_transform.affine_inverse()
	var from: Vector3 = inv * eye
	var ray: Vector3 = inv.basis * direction
	var best: float = INF
	for box in _boxes:
		var p: Variant = box.intersects_ray(from, ray)
		if p != null:
			best = minf(best, (p as Vector3).distance_to(from))
	return best if best <= RANGE else INF


## A round lands on the ironwork: sparks and a clang. True when it opens a new bill (which charges the purse).
func take_round(point: Vector3, direction: Vector3) -> bool:
	hits += 1
	_spark(point, direction)
	_clang(point)
	if _t - _billed_at < FINE_GAP:
		return false
	_billed_at = _t
	bills += 1
	GameManager.purse_charge_btc(FINE_BTC)
	return true


## A plume of soft puffs that swell, thin out and drift back along the track. `shade` is the colour at the funnel.
static func plume(shade: Color, amount: int, seconds: float, size: float) -> CPUParticles3D:
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 0.9))
	soft.set_color(1, Color(1, 1, 1, 0.0))
	soft.add_point(0.45, Color(1, 1, 1, 0.62))
	var disc := GradientTexture2D.new()
	disc.gradient = soft
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.98, 0.5)
	disc.width = 64
	disc.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = disc
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * size
	puff.material = m
	var p := CPUParticles3D.new()
	p.mesh = puff
	p.amount = amount
	p.lifetime = seconds
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = size * 0.14
	p.direction = Vector3.UP
	p.spread = 11.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 4.4
	p.damping_min = 0.6
	p.damping_max = 0.9
	p.gravity = Vector3(0.9, 0.35, 0.0)
	var grow := Curve.new()
	grow.max_value = 4.0
	grow.add_point(Vector2(0.0, 0.7))
	grow.add_point(Vector2(0.2, 1.8))
	grow.add_point(Vector2(1.0, 3.6))
	p.scale_amount_curve = grow
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.25
	var fade := Gradient.new()
	fade.set_color(0, Color(shade, 0.85))
	fade.set_color(1, Color(0.93, 0.90, 0.86, 0.0))
	fade.add_point(0.35, Color(shade.lerp(Color(0.88, 0.85, 0.81), 0.6), 0.5))
	p.color_ramp = fade
	return p


func _spark(point: Vector3, direction: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 12
	p.lifetime = 0.45
	p.direction = -direction
	p.spread = 55.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 10.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE * 0.06
	bit.material = _material("Lamp")
	p.mesh = bit
	add_child(p)
	p.global_position = point - direction * 0.05
	p.emitting = true
	p.finished.connect(p.queue_free)


func _clang(point: Vector3) -> void:
	var path: String = SOUND_DIR + str(HIT_SOUNDS[hits % HIT_SOUNDS.size()])
	if not ResourceLoader.exists(path):
		return
	if _hit_voices.size() < 4:
		var fresh := AudioStreamPlayer3D.new()
		fresh.bus = "SFX"
		fresh.unit_size = 45.0
		fresh.max_distance = 260.0
		fresh.attenuation_filter_cutoff_hz = 12000.0
		add_child(fresh)
		_hit_voices.append(fresh)
	var voice: AudioStreamPlayer3D = _hit_voices[hits % _hit_voices.size()]
	voice.stream = load(path)
	voice.pitch_scale = randf_range(0.92, 1.08)
	voice.global_position = point
	voice.play()


## The banner for a bill, told from the purse as it stands now.
static func fine_text() -> String:
	var text: String = "YOU SHOT THE TRAIN!  FINE: %d BTC" % FINE_BTC
	var left: float = GameManager.purse_btc_balance()
	return text + ("  -  YOU OWE %s BTC" % GameManager.coin_text(-left) if left < 0.0 else "  -  %s BTC LEFT" % GameManager.coin_text(left))
