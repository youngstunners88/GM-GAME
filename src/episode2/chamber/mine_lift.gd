class_name MineLiftChamber
extends Ep2Interlude

enum Beat { ARRIVE, BOARD, LEVER, RISE, SURFACE, DONE }

const MUSIC := "res://src/assets/music/ep2_inferno_bull2_lift.ogg"
const LOOP_SFX := "res://src/assets/sounds/ep2_lift_loop.mp3"
const KIT_MODEL := "res://src/episode2/assets/mine_lift/mine_lift_kit.glb"
const CAGE_MODEL := "res://src/episode2/assets/mine_lift/mine_lift_cage.glb"
const SKULL_MODEL := "res://src/episode2/assets/mine_lift/bull_skull.glb"
const PLANK_TEX := "res://src/episode2/assets/mine_lift/tex_lift_planks.jpg"
const IRON_TEX := "res://src/episode2/assets/mine_lift/tex_lift_rust_iron.jpg"
const BANNER_TEX := "res://src/episode2/assets/mine_lift/tex_lift_banner.png"
const BARREL_MODEL := "res://src/episode2/assets/mine_lift/mine_barrel.glb"
const CRATE_MODEL := "res://src/episode2/assets/mine_lift/mine_crate.glb"
const NEXT_CHAMBER := "woods_quad"

# --- layout (metres) ---
const SHAFT_HALF := 4.5            # the shaft is 9 m square
const CAGE_HALF := 1.9             # the cage is 3.8 m square
const MID_Y := 7.5                 # first floor up
var _return_down: bool = true
const TOP_Y := 15.0                # the surface (second floor up)
const ROOF_Y := 26.0              # tall enough for the Tripo cage's roof gears at the surface
const PIT_Y := -7.0                # the floor of the pit under the walkway bridge
const CAVE_H := 9.5                # the cavern roof
const CAVE_HALF_X := 7.4           # the cavern is ~15 m wide (the bridge + the right-hand gallery)
const CAVE_Z0 := -14.0             # the cavern's back wall (the hideout tunnel mouth): an 8 m approach
const CAGE_TOP := 3.75             # the cage roof (its gears stand ~1.8 m above it)
const RISE_SECONDS := 22.0
const START_POS := Vector3(0.0, 0.0, -11.0)
## Inferno's place for the whole ride: the gate-side corner by the lever, his back to the bars, so he is never between Lil Blunt and the lever.
const CAGE_STAND_BULL := Vector3(-0.79, 0.0, 0.93)
const CORNER_STEP := Vector3(-0.6, 0.0, 0.6)    # here he turns round and steps back into his corner
const BULL_ROOM := 1.52              # m kept between his place and Lil Blunt, centre to centre
const BULL_LANE := 0.9               # m kept between Lil Blunt and the line he is walking through the cage
const MAKE_ROOM_MPS := 1.6           # how fast Lil Blunt steps aside for him
const CAGE_EYE_HALF := CAGE_HALF - 0.45    # Lil Blunt's reach in the closed cage: the eye stays off the panels and bars
const CAGE_DOOR_HALF := 1.05        # the doorways' half width (cut out of the Tripo cage by tools/ep2_blender/cage_open_doorways.py)
const BODY_R := 0.3                  # Lil Blunt's body radius against the cage bars
const EXIT_Z := 8.0
## Inferno's run when Lil Blunt is ahead of him on the walkway or already standing on the cage (the hideout's own catch-up pace). He has to
## pull the lever, so a player who got there first was left standing on the lift for the length of his stroll ("a pause at the elevator").
const BULL_HUSTLE := 4.6
## Lift mouth z=6 matches woods mouth z=4.
const SURFACE_OFFSET := Vector3(0.0, TOP_Y, 2.0)
var _surface_environment: Environment = null
var _surface_sun: DirectionalLight3D = null
var _mine_environment: Environment = null
var _surface_daylight := false
var _vista: Node3D = null
var _vista_trees: Array = []
var _trees_cast: bool = true
const LEVER_POS := Vector3(-1.42, 1.15, 0.35)
const LEVER_WALL_X := -1.80          # the inner face of the cage's left bars

const PORTAL_Z := CAVE_Z0 + 0.4
const MOUTH_MIN_Z := CAVE_Z0 + 0.35
var _mouth_plug: MeshInstance3D = null
var _mouth_wall: MeshInstance3D = null
var _mouth_open: bool = false


## The hideout's doorway is about to look into this room: open the mouth, keep Inferno hidden until the hideout's Inferno walks through.
func portal_begin() -> void:
	_surface_light()
	_set_mouth_open(true)
	_hide_unentered_body()      # the doorway must show an EMPTY cage: Lil Blunt is still in the hideout holding his rifle
	if _vm != null: _vm.set_shown(false)
	if _hud != null: _hud.hide()
	if _bull != null:
		_bull.visible = false


## Retained rooms skip setup: restore the player presentation after a doorway preview.
func portal_finish_preview() -> void:
	if _vm != null: _vm.set_shown(true)
	if _hud != null: _hud.show()


## One frame of the view through the hideout's doorway. `d` = {"xf": the camera in this room's frame, "fov": degrees,
## "bull": Inferno's position here once the hideout's Inferno has passed the doorway (absent before), "bull_facing": radians}.
func portal_view(d: Dictionary) -> void:
	if _camera == null:
		return
	_camera.current = true
	_camera.global_transform = d.get("xf", _camera.global_transform)
	_camera.fov = float(d.get("fov", _camera.fov))
	if _bull != null:
		_bull.visible = d.has("bull")
		if d.has("bull"):
			_bull.position = d["bull"]
			_bull.facing = float(d.get("bull_facing", _bull.facing))
			_bull.motion_time = float(d.get("bull_time", _bull.motion_time))
			_bull.rotation.y = float(d.get("bull_rotation", _bull.facing))
			# This preview actor has no simulation clock. Mirror the actual
			# walking pose, rather than showing a statue that pops on activation.
			if _bull.anim != null and d.has("bull_clip") and _bull.anim.has_animation(d["bull_clip"]):
				_bull.play(str(d["bull_clip"]), 1.0, 0.0)
				if _bull.skeleton != null: _bull.skeleton.reset_bone_poses()
				_bull.anim.seek(float(d["bull_clip_time"]), true)
				_bull.anim.advance(0.0)
			if d.get("bull_pose") is Array:_bull.apply_skeletal_pose(d.bull_pose)
			Ep2Mouth.pass_on(d.get("bull_body"), _bull)


func _set_mouth_open(open: bool) -> void:
	_mouth_open = open
	for n in [_mouth_plug, _mouth_wall]:
		if n != null:
			n.visible = not open

var _rock: StandardMaterial3D = null
var _kit_root: Node3D = null
var _kit_mats: Dictionary = {}
var _halo_tex: GradientTexture2D = null
var _cage: Node3D = null
var _gate: Node3D = null
var _exit_crossbeam: Node3D = null
var _gate_in: Node3D = null          # the walkway-side gate: up (open) until both are aboard, then it drops shut
var _gate_in_k: float = 1.0          # 1 = raised / open, 0 = down / shut
var _gate_in_goal: float = 1.0
var _counter: Node3D = null
var _lever: Node3D = null
var _lever_t: float = -1.0
var _cage_y: float = 0.0
var _rise_t: float = -1.0
var _rise_len: float = RISE_SECONDS
var _reply_started: bool = false
var _on_cage: bool = false
var _arrive_hurried: bool = false        # Lil Blunt boarded during the lead-in: Inferno comes straight to the lever
var _bull_on_cage: bool = false
var _gate_open: float = 0.0
var _loop: AudioStreamPlayer = null
var _plan_started: bool = false
var _arrived: bool = false


func _init() -> void:
	title_card = "THE MINE LIFT"
	music_path = MUSIC
	camera_min = Vector3(-4.1, 0.4, -4.1)
	camera_max = Vector3(4.1, 25.0, 4.1)


func _chamber_id() -> String:
	return "mine_lift"


func _beat_label(b: int) -> String:
	return Beat.keys()[clampi(b, 0, Beat.size() - 1)]


# --- the set ----------------------------------------------------------------------------------------------------------

var _rock_dark: StandardMaterial3D = null
var _gravel: StandardMaterial3D = null
var _iron: StandardMaterial3D = null
var _timber: StandardMaterial3D = null


func _build_room() -> void:
	for step in _build_steps():
		(step as Callable).call()


func _build_steps() -> Array:
	return [_build_materials, _step_cavern, _step_shaft, _step_top, _step_pulley, _build_cage_step, _build_lever, _step_bull]


func _build_materials() -> void:
	_rock = _tex(ROCK_TEX, Color(0.42, 0.36, 0.31), 0.22)
	_rock_dark = _tex(ROCK_TEX, Color(0.22, 0.19, 0.16), 0.16)
	_gravel = _tex(GRAVEL_TEX, Color(0.30, 0.26, 0.22), 0.45)
	_kit_mats = {
		"Planks": _tex_mat(PLANK_TEX, Color(0.92, 0.86, 0.80), 0.77, 0.88),
		"Timber": _tex_mat(PLANK_TEX, Color(0.62, 0.50, 0.40), 1.4, 0.85),
		"RustIron": _tex_mat(IRON_TEX, Color(0.95, 0.85, 0.80), 2.2, 0.62, 0.35),
	}
	_iron = _kit_mats["RustIron"]
	_timber = _kit_mats["Timber"]
	_apply_light()


## The first views of the lift (the tunnel mouth, both sides, the cage from the walkway, the shaft above) for the GPU warm-up.
func _warm_views() -> Array:
	var eye: Vector3 = START_POS + Vector3(0.0, 1.55, 0.0)
	return [{"eye": eye, "yaw": 0.0, "pitch": -0.04}, {"eye": eye, "yaw": 0.7, "pitch": -0.1}, {"eye": eye, "yaw": -0.7, "pitch": -0.1},
		{"eye": Vector3(0.0, 1.55, -2.0), "yaw": 0.0, "pitch": 0.5}, {"eye": Vector3(0.0, 1.55, 2.0), "yaw": 0.4, "pitch": 0.0}]


## Each light the ride passes through, seen all round, then the start again: the first daylight, the wood coming into sight, both suns,
## the trees' shadows and the top each need their own shaders.
func _warm_states() -> Array:
	var states: Array = []
	for y in [TOP_Y - SURFACE_BLEND_M + 0.5, WOOD_SEEN_Y + 0.1, TOP_Y - SURFACE_BLEND_M * 0.5, TOP_Y - 1.3, TOP_Y]:
		for yaw in [0.0, PI * 0.5, PI, -PI * 0.5]:
			states.append(_warm_at.bind(y, yaw))
	states.append(_warm_at.bind(0.0, 0.0))
	return states


func _warm_at(y: float, yaw: float) -> void:
	_cage_y = y
	_cage.position.y = y
	_surface_light()
	_apply_warm_view({"eye": Vector3(0.0, y + 1.6, -0.6), "yaw": yaw, "pitch": -0.1})


func _step_bull() -> void:
	if _bull == null:      # Inferno is built (and his shaders warmed) in the background too, not at the cut
		_bull = _build_bull(START_POS + Vector3(-1.2, 0.0, 4.0), 0.0)


func _step_cavern() -> void:
	_build_cavern(_rock_dark, _gravel, _iron)


func _step_shaft() -> void:
	_build_shaft(_rock_dark, _gravel, _timber, _iron)


func _step_top() -> void:
	await _build_top(_gravel)


func _step_pulley() -> void:
	# pulley wheel + the counterweight that sinks as the cage climbs
	var wheel := _cyl(1.1, 1.1, 0.5, Vector3(0.0, ROOF_Y - 1.6, 0.0), _iron, null, 20)
	wheel.rotation = Vector3(0.0, 0.0, PI * 0.5)
	_counter = Node3D.new()
	_counter.position = Vector3(-3.55, TOP_Y, 3.55)
	_visuals.add_child(_counter)
	_box(Vector3(0.9, 1.2, 0.9), Vector3(0.0, 0.0, 0.0), _iron, _counter)


func _build_cage_step() -> void:
	_build_cage(_timber, _iron)


func _build_cavern(rock_dark: StandardMaterial3D, gravel: StandardMaterial3D, iron: StandardMaterial3D) -> void:
	var zc: float = (CAVE_Z0 + -5.0) * 0.5
	var zl: float = -5.0 - CAVE_Z0
	_box(Vector3(16.0, 1.0, zl + 1.0), Vector3(0.0, PIT_Y - 0.5, zc), gravel)                              # pit floor, far below
	for sx in [-1.0, 1.0]:
		_box(Vector3(2.0, CAVE_H - PIT_Y, zl + 1.0), Vector3((CAVE_HALF_X + 1.0) * sx, (CAVE_H + PIT_Y) * 0.5, zc), _rock)
		var w: float = CAVE_HALF_X - SHAFT_HALF + 1.0                                                      # the cavern meets the shaft's south wall
		_box(Vector3(w, CAVE_H - PIT_Y, 1.6), Vector3((SHAFT_HALF + w * 0.5) * sx, (CAVE_H + PIT_Y) * 0.5, -SHAFT_HALF - 0.8), _rock)
	_mouth_wall = _box(Vector3(18.0, CAVE_H - PIT_Y, 2.0), Vector3(0.0, (CAVE_H + PIT_Y) * 0.5, CAVE_Z0 - 1.0), _rock)  # back wall (the hideout side)
	_box(Vector3(18.0, 1.6, zl + 1.0), Vector3(0.0, CAVE_H + 0.8, zc), rock_dark)                          # cavern roof
	# the hideout tunnel mouth in the back wall, framed in timber
	_mouth_plug = _box(Vector3(3.6, 4.2, 0.6), Vector3(0.0, 2.1, CAVE_Z0 + 0.1), _plain(Color(0.02, 0.015, 0.01), 1.0))
	for sx in [-1.0, 1.0]:
		_kit("Beam4m", Vector3(1.9 * sx, 2.0, CAVE_Z0 + 0.6), Vector3(0.0, 0.0, PI * 0.5), Vector3(1.05, 1.0, 1.0))
	_kit("Beam4m", Vector3(0.0, 4.3, CAVE_Z0 + 0.6), Vector3.ZERO, Vector3(1.15, 1.0, 1.0))
	_skull(Vector3(0.0, 5.0, CAVE_Z0 + 0.8), 0.0)
	# the bridge: 3 m wide, deck top at y = 0, rails + chains both sides
	_walkway(Vector3(0.0, 0.0, CAVE_Z0 + 0.5), 4, true, true)
	_build_shaft_sill()
	# timber bents carrying the bridge: posts from the pit floor to the roof, a cap beam, a bearer under the deck and a brace
	for bz in [CAVE_Z0 + 2.0, CAVE_Z0 + 6.0]:
		for sx in [-1.0, 1.0]:
			_kit("Beam4m", Vector3(1.75 * sx, (PIT_Y + CAVE_H) * 0.5, bz), Vector3(0.0, 0.0, PI * 0.5), Vector3((CAVE_H - PIT_Y) / 4.0, 0.8, 0.8))
		_kit("Beam4m", Vector3(0.0, CAVE_H - 1.6, bz), Vector3.ZERO, Vector3(0.95, 0.9, 0.9))
		_kit("Beam4m", Vector3(0.0, -0.45, bz), Vector3.ZERO, Vector3(0.95, 0.7, 0.7))
		_kit("Beam4m", Vector3(0.0, PIT_Y * 0.5 - 0.6, bz), Vector3(0.0, 0.0, 0.62), Vector3(1.4, 0.6, 0.6))
		_haze_lantern(Vector3(-1.75, 2.6, bz), 3.6, 15.0)
		_haze_lantern(Vector3(1.75, 2.9, bz + 2.0), 3.6, 15.0)
	# the right-hand gallery (the target's second walkway, with the emblem wall). Looking down +z, screen-right is -x.
	_walkway(Vector3(-5.0, 0.0, CAVE_Z0 + 1.0), 3, false, true)
	for gz in [CAVE_Z0 + 2.0, CAVE_Z0 + 6.0]:
		_kit("Beam4m", Vector3(-5.0, -0.45, gz), Vector3.ZERO, Vector3(0.95, 0.7, 0.7))
		_kit("Beam4m", Vector3(-6.3, (PIT_Y - 0.4) * 0.5, gz), Vector3(0.0, 0.0, PI * 0.5), Vector3(-PIT_Y / 4.0, 0.7, 0.7))
	_emblem_wall(Vector3(-CAVE_HALF_X + 0.2, 0.0, CAVE_Z0 + 4.0))
	_brazier(Vector3(-5.9, 0.0, CAVE_Z0 + 1.4))
	_brazier(Vector3(-5.9, 0.0, CAVE_Z0 + 6.6))
	# the walls: rock behind a timber frame - posts every 4 m, two rails, a diagonal brace in every second bay
	for sx in [-1.0, 1.0]:
		var x: float = (CAVE_HALF_X - 0.25) * sx
		for fz in [CAVE_Z0 + 0.5, CAVE_Z0 + 4.5, CAVE_Z0 + 8.5]:
			_kit("Beam4m", Vector3(x, CAVE_H * 0.5 - 1.0, fz), Vector3(0.0, 0.0, PI * 0.5), Vector3((CAVE_H + 2.0) / 4.0, 0.8, 0.8))
		_kit("Beam4m", Vector3(x, 5.2, CAVE_Z0 + 4.5), Vector3(0.0, PI * 0.5, 0.0), Vector3(2.1, 0.7, 0.7))
		_kit("Beam4m", Vector3(x, 1.6, CAVE_Z0 + 4.5), Vector3(0.0, PI * 0.5, 0.0), Vector3(2.1, 0.6, 0.6))
		_kit("Beam4m", Vector3(x, 3.4, CAVE_Z0 + 6.5), Vector3(0.0, PI * 0.5, 0.78 * sx), Vector3(1.3, 0.55, 0.55))
	_skull(Vector3(CAVE_HALF_X - 0.3, 6.0, CAVE_Z0 + 4.5), -PI * 0.5)
	_banner(Vector3(CAVE_HALF_X - 0.3, 3.3, CAVE_Z0 + 2.5), -PI * 0.5, 1.0)
	_banner(Vector3(CAVE_HALF_X - 0.3, 3.1, CAVE_Z0 + 6.6), -PI * 0.5, 0.9)
	_banner(Vector3(-CAVE_HALF_X + 0.3, 5.6, CAVE_Z0 + 1.6), PI * 0.5, 0.85)
	_haze_lantern(Vector3(CAVE_HALF_X - 0.5, 3.0, CAVE_Z0 + 4.6), 3.2, 13.0)
	_haze_lantern(Vector3(CAVE_HALF_X - 0.5, 3.4, CAVE_Z0 + 8.2), 3.2, 13.0)
	_haze_lantern(Vector3(-CAVE_HALF_X + 0.5, 4.6, CAVE_Z0 + 8.2), 3.2, 13.0)
	_haze_lantern(Vector3(-SHAFT_HALF + 0.6, 3.2, -SHAFT_HALF + 0.4), 3.2, 12.0)
	_haze_lantern(Vector3(SHAFT_HALF - 0.6, 3.6, -SHAFT_HALF + 0.4), 3.2, 12.0)
	_lantern(Vector3(-2.0, PIT_Y + 1.2, CAVE_Z0 + 4.0), 2.0, 8.0)                                            # far down in the pit
	var ember := OmniLight3D.new()                                                                           # a brazier glowing in the pit
	ember.light_color = Color(1.0, 0.45, 0.15)
	ember.light_energy = 2.5
	ember.omni_range = 11.0
	ember.position = Vector3(3.0, PIT_Y + 1.0, CAVE_Z0 + 2.0)
	_visuals.add_child(ember)
	_box(Vector3(0.8, 0.5, 0.8), Vector3(3.0, PIT_Y + 0.25, CAVE_Z0 + 2.0), _glow(Color(1.0, 0.42, 0.1), 3.0))
	# a neutral fill high in the cavern so beams and the lift machinery read (art review: less amber wash, more structure)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.78, 0.80, 0.84)
	fill.light_energy = 0.9
	fill.omni_range = 18.0
	fill.position = Vector3(0.0, CAVE_H - 1.0, -4.0)
	_visuals.add_child(fill)
	# barrels, crates and a coil of chain on the gallery and the landing (the target's clutter), never in the walking lane
	_prop(BARREL_MODEL, Vector3(-5.7, 0.0, CAVE_Z0 + 2.6), 0.4)
	_prop(BARREL_MODEL, Vector3(-6.4, 0.0, CAVE_Z0 + 3.1), 1.9)
	_prop(BARREL_MODEL, Vector3(-4.3, 0.0, CAVE_Z0 + 7.2), 0.8, Vector3(PI * 0.5, 0.0, 0.0), 0.36)        # one on its side
	_prop(CRATE_MODEL, Vector3(-6.3, 0.0, CAVE_Z0 + 5.6), 0.3)
	_prop(CRATE_MODEL, Vector3(-6.3, 0.62, CAVE_Z0 + 5.5), 1.1, Vector3.ZERO, 0.0, 0.8)
	_prop(BARREL_MODEL, Vector3(0.0, PIT_Y, CAVE_Z0 + 3.0), 2.0)
	_prop(CRATE_MODEL, Vector3(-1.5, PIT_Y, CAVE_Z0 + 5.0), 0.6)
	_prop(BARREL_MODEL, Vector3(3.6, 0.0, -3.6), 0.2)
	_prop(CRATE_MODEL, Vector3(3.5, 0.0, -2.6), 0.9)
	for k in 6:                                                                                             # a coil of chain beside the cage landing
		_kit("Chain2m", Vector3(-3.4 + 0.12 * k, 0.02 + 0.04 * k, -3.4 + 0.1 * k), Vector3(PI * 0.5, 0.9 * k, 0.0), Vector3(0.6, 0.6, 0.6))
	# hanging chains with pulley blocks in the air over the bridge
	for hc in [Vector3(-1.0, 0.0, CAVE_Z0 + 3.0), Vector3(0.8, 0.0, CAVE_Z0 + 5.5), Vector3(2.6, 0.0, CAVE_Z0 + 1.5)]:
		var ln: float = 3.2 + 1.6 * absf(sin(hc.z))
		_cyl(0.025, 0.025, ln, Vector3(hc.x, CAVE_H - ln * 0.5, hc.z), iron, null, 5)
		var dark := _plain(Color(0.10, 0.08, 0.07), 0.55, 0.6)                  # a pulley block: iron cheeks round a sheave, a hook below
		_box(Vector3(0.08, 0.32, 0.22), Vector3(hc.x, CAVE_H - ln - 0.12, hc.z), dark)
		var pw := _cyl(0.11, 0.11, 0.05, Vector3(hc.x, CAVE_H - ln - 0.1, hc.z), iron, null, 12)
		pw.rotation = Vector3(0.0, 0.0, PI * 0.5)
		_cyl(0.015, 0.015, 0.28, Vector3(hc.x, CAVE_H - ln - 0.4, hc.z), dark, null, 5)


## The target's secondary focal point: a timber board on the right gallery wall with emblems in iron rings.
func _emblem_wall(base: Vector3) -> void:
	var timber: StandardMaterial3D = _kit_mats["Timber"]
	var iron: StandardMaterial3D = _kit_mats["RustIron"]
	_box(Vector3(0.12, 2.6, 4.4), base + Vector3(0.0, 2.3, 0.0), timber)
	var logos: Array = ["logo_titanx.png", "logo_gold_mine.png", "logo_bear.png"]
	for i in logos.size():
		var path: String = "res://src/episode2/assets/textures/logos/" + String(logos[i])
		if not ResourceLoader.exists(path):
			continue
		var p: Vector3 = base + Vector3(0.1, 2.5 + (0.45 if i == 1 else 0.0), -1.4 + 1.4 * float(i))
		var ring := _cyl(0.4, 0.4, 0.06, p, iron, null, 20)
		ring.rotation = Vector3(0.0, 0.0, PI * 0.5)
		var qm := QuadMesh.new()
		qm.size = Vector2(0.66, 0.66)
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(path)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.roughness = 0.5
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.25
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = m
		mi.position = p + Vector3(0.04, 0.0, 0.0)
		mi.rotation = Vector3(0.0, PI * 0.5, 0.0)
		_visuals.add_child(mi)


const SILL_Z0 := -5.5               # the bridge's last board
const SILL_Z1 := -4.0               # the shaft landing's first plank
func _build_shaft_sill() -> void:
	var tread: float = (SILL_Z1 - SILL_Z0) * 0.5
	for k in 2:
		var tz: float = SILL_Z0 + tread * (float(k) + 0.5)
		for lx in [-3.0, 0.0, 3.0]:
			var board: Node3D = _kit("Deck2m", Vector3(lx, 0.0, tz), Vector3.ZERO, Vector3(1.25, 1.0, tread / 2.0))
			if board != null: board.name = "ShaftSill_%d_%d" % [k, int(lx)]
	var bearer: Node3D = _kit("Beam4m", Vector3(0.0, -0.45, SILL_Z0 + 0.2), Vector3.ZERO, Vector3(2.25, 0.8, 0.8))
	if bearer != null: bearer.name = "ShaftSillBearer"


## THE SHAFT (9 m square around the cage): rock walls, a plank landing, timber guides, the first-floor gallery.
func _build_shaft(rock_dark: StandardMaterial3D, gravel: StandardMaterial3D, timber: StandardMaterial3D, iron: StandardMaterial3D) -> void:
	var h: float = ROOF_Y
	for sx in [-1.0, 1.0]:
		_box(Vector3(2.0, h - PIT_Y, 10.0), Vector3((SHAFT_HALF + 1.0) * sx, (h + PIT_Y) * 0.5, 0.0), _rock)
	_box(Vector3(9.0, h - 5.0, 1.6), Vector3(0.0, 5.0 + (h - 5.0) * 0.5, -SHAFT_HALF - 0.8), rock_dark)      # over the cavern mouth
	_box(Vector3(9.0, 1.6, 10.0), Vector3(0.0, ROOF_Y + 0.8, 0.0), rock_dark)
	_box(Vector3(9.0, TOP_Y, 1.4), Vector3(0.0, TOP_Y * 0.5, SHAFT_HALF + 0.7), _rock)
	for sx in [-1.0, 1.0]:
		_box(Vector3(2.9, 8.0, 1.4), Vector3(3.05 * sx, TOP_Y + 4.0, SHAFT_HALF + 0.7), _rock)
	_box(Vector3(3.2, h - TOP_Y - 5.0, 1.4), Vector3(0.0, TOP_Y + 5.0 + (h - TOP_Y - 5.0) * 0.5, SHAFT_HALF + 0.7), rock_dark)
	_box(Vector3(9.0, 0.6, 9.0), Vector3(0.0, -0.33, 0.0), gravel)                                          # under the landing
	var bz: float = -3.5
	while bz < 4.0:
		_boulder(Vector3(-SHAFT_HALF + 0.1, 0.0, bz), 1.3 + 0.4 * absf(sin(bz * 1.7)))
		bz += 2.6
	for lx in [-3.0, 0.0, 3.0]:                                                                                # planks over the whole base
		for lz in [-3.0, -1.0, 1.0, 3.0]:
			_kit("Deck2m", Vector3(lx, 0.0, lz), Vector3.ZERO, Vector3(1.25, 1.0, 1.0))
	for cx in [-1.0, 1.0]:                                                                                     # guide timbers in the corners
		for cz in [-1.0, 1.0]:
			_kit("Beam4m", Vector3(4.05 * cx, ROOF_Y * 0.5, 4.05 * cz), Vector3(0.0, 0.0, PI * 0.5), Vector3(ROOF_Y / 4.0, 1.1, 1.1))
	var by: float = 6.0                                                                                        # above the cage's roof gears (art review: a beam sliced its silhouette)
	while by < ROOF_Y:                                                                                         # cross beams every 5 m
		_kit("Beam4m", Vector3(0.0, by, -4.05), Vector3.ZERO, Vector3(2.0, 0.9, 0.9))
		var front_beam: Node3D = _kit("Beam4m", Vector3(0.0, by, 4.05), Vector3.ZERO, Vector3(2.0, 0.9, 0.9))
		if front_beam != null and absf(by - (TOP_Y + 1.0)) < 0.1:
			_exit_crossbeam = front_beam
			_exit_crossbeam.name = "SurfaceExitCrossbeam"
		_kit("Beam4m", Vector3(-4.05, by, 0.0), Vector3(0.0, PI * 0.5, 0.0), Vector3(2.0, 0.9, 0.9))
		_kit("Beam4m", Vector3(4.05, by, 0.0), Vector3(0.0, PI * 0.5, 0.0), Vector3(2.0, 0.9, 0.9))
		by += 5.0
	for ly in [3.0, 10.5, 18.0]:
		_lantern(Vector3(-3.7, ly, 3.7), 3.0, 10.0)
		_lantern(Vector3(3.7, ly + 1.4, -3.7), 3.0, 10.0)
	_skull(Vector3(0.0, 4.6, -SHAFT_HALF + 0.1), 0.0)
	_banner(Vector3(SHAFT_HALF - 0.1, 3.2, -1.5), -PI * 0.5, 1.0)
	# the first floor (MID_Y): a plank gallery on the east side with a door, so the climb has a landmark
	for gz in [-1.0, 1.0]:
		_kit("Deck2m", Vector3(3.4, MID_Y, gz), Vector3.ZERO, Vector3(0.75, 1.0, 1.0))
	for gz in [-2.0, 0.0, 2.0]:
		_kit("Post", Vector3(2.55, MID_Y, gz))
	for gz in [-2.0, 0.0]:
		_kit("Rail2m", Vector3(2.55, MID_Y, gz))
		_kit("Chain2m", Vector3(2.55, MID_Y, gz))
	_box(Vector3(0.12, 2.6, 2.2), Vector3(4.44, MID_Y + 1.3, 0.0), timber)
	_box(Vector3(0.16, 0.12, 0.5), Vector3(4.36, MID_Y + 1.2, 0.7), iron)
	_lantern(Vector3(4.2, MID_Y + 2.2, -1.6), 2.6, 8.0)
	_skull(Vector3(4.4, MID_Y + 3.2, 0.0), -PI * 0.5)


## THE TOP: a plank walkway out of the shaft through a timbered mine mouth into the daylight.
func _build_top(gravel: StandardMaterial3D) -> void:
	_walkway(Vector3(0.0, TOP_Y, 2.0), 2, true, true)
	_box(Vector3(3.0, 0.1, 0.5), Vector3(0.0, TOP_Y - 0.05, 2.0), _kit_mats["Planks"])                      # threshold: no gap to the shaft at the cage door
	_box(Vector3(9.0, 0.5, 14.0), Vector3(0.0, TOP_Y - 0.6, 11.5), gravel)                                  # ground under the walkway
	for sx in [-1.0, 1.0]:                                                                                   # the mine-mouth timber frame
		_kit("Beam4m", Vector3(1.75 * sx, TOP_Y + 2.1, SHAFT_HALF + 1.5), Vector3(0.0, 0.0, PI * 0.5), Vector3(1.1, 1.0, 1.0))
	_kit("Beam4m", Vector3(0.0, TOP_Y + 4.25, SHAFT_HALF + 1.5), Vector3.ZERO, Vector3(1.05, 1.0, 1.0))
	_skull(Vector3(0.0, TOP_Y + 4.85, SHAFT_HALF + 1.25), PI)
	_lantern(Vector3(1.42, TOP_Y + 1.45, 4.0), 2.4, 8.0)
	if Ep2Slice.due(): await Ep2Slice.next()
	await _surface_outside()


## A run of plank walkway from `start` along +z: `n` 2 m deck sections, 3 m wide, posts every 2 m with a top rail and a sagging chain.
func _walkway(start: Vector3, n: int, rail_left: bool, rail_right: bool) -> void:
	for i in n:
		var z: float = start.z + 2.0 * i
		_kit("Deck2m", Vector3(start.x, start.y, z + 1.0), Vector3.ZERO, Vector3(1.25, 1.0, 1.0))
		for sx in [-1.0, 1.0]:
			if (sx < 0.0 and not rail_left) or (sx > 0.0 and not rail_right):
				continue
			var px: float = start.x + 1.42 * sx
			_kit("Post", Vector3(px, start.y, z))
			_kit("Rail2m", Vector3(px, start.y, z))
			_kit("Chain2m", Vector3(px, start.y, z))
			if i == n - 1:
				_kit("Post", Vector3(px, start.y, z + 2.0))


## A lantern with a soft additive HALO card around it: the Compatibility renderer has no volumetric fog, and the target's lanterns glow
## in the smoke. The card is a camera-facing radial gradient, unshaded and additive, so it never darkens and costs one quad.
func _haze_lantern(pos: Vector3, energy: float = 4.2, rng: float = 16.0, halo: float = 1.6) -> void:
	_lantern(pos, energy, rng)
	_halo(pos, halo, Color(1.0, 0.62, 0.30, 0.55))


func _halo(pos: Vector3, size: float, c: Color) -> void:
	if _halo_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.35))
		_halo_tex = GradientTexture2D.new()
		_halo_tex.gradient = g
		_halo_tex.fill = GradientTexture2D.FILL_RADIAL
		_halo_tex.fill_from = Vector2(0.5, 0.5)
		_halo_tex.fill_to = Vector2(1.0, 0.5)
		_halo_tex.width = 64
		_halo_tex.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = false
	m.albedo_color = c
	m.albedo_texture = _halo_tex
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visuals.add_child(mi)


## An iron fire basket on a post (the target's braziers on the right walkway): glowing coals, a flame halo and a warm light.
func _brazier(pos: Vector3) -> void:
	var iron: StandardMaterial3D = _kit_mats["RustIron"]
	_cyl(0.05, 0.07, 0.9, pos + Vector3(0.0, 0.45, 0.0), iron, null, 6)
	_cyl(0.32, 0.22, 0.3, pos + Vector3(0.0, 1.05, 0.0), iron, null, 10)
	_sphere(0.26, pos + Vector3(0.0, 1.18, 0.0), _glow(Color(1.0, 0.45, 0.12), 3.5), null, 0.45)
	_halo(pos + Vector3(0.0, 1.55, 0.0), 1.5, Color(1.0, 0.55, 0.2, 0.9))
	_halo(pos + Vector3(0.0, 1.35, 0.0), 0.8, Color(1.0, 0.8, 0.45, 0.9))
	var o := OmniLight3D.new()
	o.light_color = Color(1.0, 0.55, 0.25)
	o.light_energy = 3.0
	o.omni_range = 9.0
	o.position = pos + Vector3(0.0, 1.6, 0.0)
	_visuals.add_child(o)


## One piece of the modular kit (mine_lift_kit.glb), textured with the shared triplanar materials. Deck2m: centred, top at 0, 2 m along z;
## Post: its foot; Rail2m / Chain2m: start at a post and run 2 m along +z; Beam4m: centred, 4 m along x.
func _kit(piece: String, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, parent: Node3D = null) -> Node3D:
	if _kit_root == null:
		if not ResourceLoader.exists(KIT_MODEL):
			return null
		_kit_root = (load(KIT_MODEL) as PackedScene).instantiate() as Node3D
		for mi in _kit_root.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for i in m.mesh.get_surface_count():
				var src: Material = m.mesh.surface_get_material(i)
				var key: String = String(src.resource_name) if src != null else ""
				if _kit_mats.has(key):
					m.mesh.surface_set_material(i, _kit_mats[key])
	var src_node: Node3D = _kit_root.find_child(piece, true, false) as Node3D
	if src_node == null:
		return null
	var n: Node3D = src_node.duplicate() as Node3D
	n.transform = Transform3D(Basis.from_euler(rot) * Basis.from_scale(scl), pos)      # LOCAL scale (Basis.scaled() scales world axes: an upright beam went 1.3 m thick)
	(parent if parent != null else _visuals).add_child(n)
	return n


func _tex_mat(path: String, tint: Color, uv_scale: float, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = _tex(path, tint, uv_scale)
	m.roughness = rough
	m.metallic = metal
	return m


## A bleached longhorn skull (Tripo model from the Muapi still), facing +z of `yaw`; a bone-white stand-in if it is not in the build.
func _skull(pos: Vector3, yaw: float, parent: Node3D = null) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	(parent if parent != null else _visuals).add_child(holder)
	if ResourceLoader.exists(SKULL_MODEL):
		holder.add_child((load(SKULL_MODEL) as PackedScene).instantiate())
		return
	var bone := _plain(Color(0.78, 0.72, 0.62), 0.8)
	_sphere(0.16, Vector3.ZERO, bone, holder, 1.3)
	for sx in [-1.0, 1.0]:
		var horn := _cyl(0.015, 0.05, 0.55, Vector3(0.3 * sx, 0.08, 0.0), bone, holder, 6)
		horn.rotation = Vector3(0.0, 0.0, -1.1 * sx)


## A Tripo prop (barrel / crate), standing on `pos` (its base at y = pos.y), turned `yaw`; `rot` tips it over (a barrel on its side
## lies with its axis level, raised by `lift` so it rests on its staves); `scl` scales it. Nothing is placed if the model is not in the build.
func _prop(path: String, pos: Vector3, yaw: float, rot: Vector3 = Vector3.ZERO, lift: float = 0.0, scl: float = 1.0) -> void:
	if not ResourceLoader.exists(path):
		return
	var n: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	n.position = pos + Vector3(0.0, lift, 0.0)
	n.rotation = Vector3(rot.x, yaw, rot.z)
	n.scale = Vector3.ONE * scl
	_visuals.add_child(n)


## A tattered bull banner (the Muapi still keyed to alpha), hung flat on a wall facing +z of `yaw`.
func _banner(pos: Vector3, yaw: float, size: float) -> void:
	if not ResourceLoader.exists(BANNER_TEX):
		return
	var qm := QuadMesh.new()
	qm.size = Vector2(1.15, 1.8) * size
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(BANNER_TEX)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.95
	m.albedo_color = Color(0.78, 0.66, 0.58)            # 40 % toward a dirty ochre (art review: the bright red fought the lanterns)
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.material_override = m
	mi.position = pos
	mi.rotation = Vector3(0.0, yaw, 0.0)
	_visuals.add_child(mi)


func _boulder(pos: Vector3, size: float) -> void:
	if not ResourceLoader.exists(RunnerView.BOULDER_ROCK_MODEL):
		return
	var b: Node3D = (load(RunnerView.BOULDER_ROCK_MODEL) as PackedScene).instantiate()
	b.scale = Vector3.ONE * size
	b.position = pos - Vector3(0.0, 0.1 * size, 0.0)
	b.rotation.y = pos.x * 1.3 + pos.z * 0.7
	RunnerView.self_light(b, 0.05, Color(1.0, 0.75, 0.5))
	for mesh in b.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _rock
	_visuals.add_child(b)


func _apply_light() -> void:
	var env: Environment = Ep2Palette.make_environment()
	env.ambient_light_energy = 0.75
	env.fog_density = 0.011
	env.tonemap_exposure = 1.55
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.78
	env.adjustment_contrast = 1.12
	_env_node.environment = env
	# daylight from the surface mouth (+z) travelling into the shaft and down: it only reaches the top landing
	_sun.rotation_degrees = Vector3(-38.0, 0.0, 0.0)
	_sun.light_color = Color(1.0, 0.90, 0.74)
	_sun.light_energy = 1.0
	_sun.shadow_enabled = true


func _surface_outside() -> void:
	# Use the playable wood's builder, meshes, deterministic placement and materials.
	# Three near slices only: no town, bears, quad, player or second running chamber.
	var source: Ep2Interlude = load("res://src/episode2/chamber/woods_quad.gd").new()
	await source.call("grow_surface_vista")
	var vista: Node3D = source._visuals
	vista.name = "SurfaceWoods"
	vista.position = SURFACE_OFFSET
	_visuals.add_child(vista)
	_vista = vista
	_vista_trees = vista.find_children("*", "MultiMeshInstance3D", true, false).filter(
		func(t: Node) -> bool: return (t as MultiMeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	for tree in _vista_trees.filter(func(t: Node) -> bool: return not _shades_the_mouth(t)):
		(tree as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vista_trees = _vista_trees.filter(_shades_the_mouth)
	_surface_environment = source._env_node.environment
	_surface_sun = source._sun
	source.remove_child(_surface_sun)
	_surface_sun.visible = false
	# Beside the shaft's sun and added after it: the two enter every world in the order they were added, and in another order the engine
	# compiles other shaders than the warm-up made.
	add_child(_surface_sun)
	source.free()
	_mine_environment = _env_node.environment


## Trees further than this from the mine mouth throw no shadow that can be seen from the lift or its walkway.
const TREE_SHADOW_REACH := 60.0

func _shades_the_mouth(tree: MultiMeshInstance3D) -> bool:
	var box: AABB = vista_xform(tree) * tree.get_aabb()
	var mouth := Vector3(0.0, TOP_Y, 10.0)
	var near: Vector3 = mouth.clamp(box.position, box.end)
	return Vector2(near.x - mouth.x, near.z - mouth.z).length() < TREE_SHADOW_REACH


## A piece of the wood in this room's own frame, in or out of the scene tree.
func vista_xform(piece: Node3D) -> Transform3D:
	var at: Transform3D = piece.transform
	var up: Node = piece.get_parent()
	while up is Node3D and up != _visuals:
		at = (up as Node3D).transform * at
		up = up.get_parent()
	return at


const SURFACE_BLEND_M := 7.0
const _ENV_BLEND_COLORS := ["ambient_light_color", "fog_light_color"]
const _ENV_BLEND_FLOATS := ["ambient_light_energy", "fog_light_energy", "fog_density", "fog_sun_scatter", "fog_sky_affect", "tonemap_exposure",
	"tonemap_white", "glow_intensity", "glow_bloom", "glow_hdr_threshold", "adjustment_saturation", "adjustment_contrast", "adjustment_brightness"]
var _blend_env: Environment = null
var _surface_k: float = -1.0
var _mine_sun_energy: float = 1.0
var _surface_sun_energy: float = 1.0

## 0 in the shaft's own light, 1 in the wood's daylight (the gate reads this; tests read it too).
func surface_light_k() -> float:
	return maxf(_surface_k, 0.0)

## The blend at which the wood's sun has taken over from the shaft's.
const SURFACE_TAKEN := 0.9

## The wood's trees cast shadows only near the top (and while warming up): from down the shaft they are millions of unseen triangles.
func _tree_shadows(cast: bool) -> void:
	if cast == _trees_cast:
		return
	_trees_cast = cast
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for tree in _vista_trees:
		(tree as MultiMeshInstance3D).cast_shadow = mode


## Below this height the shaft's walls hide the whole wood from every place in the cage, so it is not drawn.
const WOOD_SEEN_Y := 10.0

func _surface_light() -> void:
	if _surface_environment == null:
		return
	if _vista != null:
		_vista.visible = _cage_y >= WOOD_SEEN_Y or is_prebuilding()
	var k: float = smoothstep(TOP_Y - SURFACE_BLEND_M, TOP_Y - 0.25, _cage_y)
	_tree_shadows((k >= SURFACE_TAKEN and not _sun.visible) or is_prebuilding())      # never under both suns at once
	# skip negligible steps, but always land exactly on either end (the shaft's own light, the wood's own daylight)
	if _surface_k >= 0.0 and absf(k - _surface_k) < 0.002 and not ((k == 1.0 or k == 0.0) and k != _surface_k):
		return
	if _blend_env == null:
		_blend_env = _surface_environment.duplicate()
		_mine_sun_energy = _sun.light_energy
		_surface_sun_energy = _surface_sun.light_energy
	_surface_k = k
	if k <= 0.0:
		_env_node.environment = _mine_environment
	else:
		for prop in _ENV_BLEND_COLORS:
			_blend_env.set(prop, (_mine_environment.get(prop) as Color).lerp(_surface_environment.get(prop), k))
		for prop in _ENV_BLEND_FLOATS:
			_blend_env.set(prop, lerpf(float(_mine_environment.get(prop)), float(_surface_environment.get(prop)), k))
		# the blend already uses the wood's sky as its background: it comes up from black with the rest, never pops in
		_blend_env.background_energy_multiplier = _surface_environment.background_energy_multiplier * k
		_env_node.environment = _surface_environment if k >= 1.0 else _blend_env
	var mine: float = maxf(0.0, 1.0 - k / SURFACE_TAKEN)       # out just before the trees' shadows begin
	_sun.visible = mine > 0.0
	_sun.light_energy = _mine_sun_energy * mine
	_sun.shadow_opacity = mine
	_tree_shadows(not _sun.visible or is_prebuilding())
	_surface_sun.visible = k > 0.0
	_surface_sun.light_energy = _surface_sun_energy * k
	_surface_sun.shadow_opacity = k * Ep2SunShadows.WOODS_SHADE
	if _vm != null:
		_vm.set_exposure(lerpf(viewmodel_exposure, 0.82, k))
		var daylight: bool = k >= 0.5
		if daylight != _surface_daylight:
			_surface_daylight = daylight
			_vm.keeps_both_looks = true
			_vm.set_world_shadows(not daylight)
			if daylight: _vm.set_own_light(Ep2SharedFacts.VM_KEY_ENERGY, _surface_sun)


func _build_cage(timber: StandardMaterial3D, iron: StandardMaterial3D) -> void:
	_cage = Node3D.new()
	_cage.name = "Cage"
	_visuals.add_child(_cage)
	if ResourceLoader.exists(CAGE_MODEL):
		# THE TRIPO CAGE (Muapi stills -> Tripo H3.1 multiview -> ai_prop_to_game.py): rusted riveted iron, plank panels, gears on the roof.
		# Its two doorways (the walkway side -z, the gate side +z) are cut out of the mesh in the clean-up.
		var model: Node3D = (load(CAGE_MODEL) as PackedScene).instantiate() as Node3D
		model.name = "CageModel"
		_cage.add_child(model)
		for mi in model.find_children("*", "MeshInstance3D", true, false):       # darker, rougher iron than Tripo's bronze bake (art review)
			var mm := mi as MeshInstance3D
			for si in mm.mesh.get_surface_count():
				var src := mm.mesh.surface_get_material(si) as StandardMaterial3D
				if src != null:
					var d: StandardMaterial3D = src.duplicate()
					d.albedo_color = Color(0.62, 0.55, 0.52)
					d.roughness = 0.8
					mm.set_surface_override_material(si, d)
		_box(Vector3(CAGE_HALF * 2.0 - 0.2, 0.08, CAGE_HALF * 2.0 - 0.2), Vector3(0.0, 0.03, 0.0), _kit_mats["Planks"], _cage)   # the floor he stands on
	else:
		_box(Vector3(CAGE_HALF * 2.0, 0.25, CAGE_HALF * 2.0), Vector3(0.0, -0.125, 0.0), timber, _cage)
		for cx in [-1.0, 1.0]:
			for cz in [-1.0, 1.0]:
				_box(Vector3(0.1, CAGE_TOP, 0.1), Vector3((CAGE_HALF - 0.07) * cx, CAGE_TOP * 0.5, (CAGE_HALF - 0.07) * cz), iron, _cage)
		for tz in [-1.0, 1.0]:
			_box(Vector3(CAGE_HALF * 2.0, 0.1, 0.1), Vector3(0.0, CAGE_TOP, (CAGE_HALF - 0.07) * tz), iron, _cage)
			_box(Vector3(0.1, 0.1, CAGE_HALF * 2.0), Vector3((CAGE_HALF - 0.07) * tz, CAGE_TOP, 0.0), iron, _cage)
	_gate = Node3D.new()
	_gate.position = Vector3(0.0, 0.0, CAGE_HALF - 0.05)                                             # the surface side: a sliding gate of rusted bars
	_cage.add_child(_gate)
	for gy in [0.25, 1.4, 3.2]:
		_box(Vector3(CAGE_DOOR_HALF * 2.0 + 0.1, 0.09, 0.07), Vector3(0.0, gy, 0.0), iron, _gate)
	var gx: float = -CAGE_DOOR_HALF + 0.1
	while gx < CAGE_DOOR_HALF - 0.05:
		_box(Vector3(0.05, 3.1, 0.05), Vector3(gx, 1.7, 0.0), iron, _gate)
		gx += 0.3
	# the walkway-side gate (-z): a drop gate of the same rusted bars, RAISED (open) while they board, dropped shut behind them
	_gate_in = Node3D.new()
	_gate_in.name = "WalkwayGate"
	_gate_in.position = Vector3(0.0, 0.0, -CAGE_HALF + 0.05)
	_cage.add_child(_gate_in)
	for gy in [0.25, 1.4, 3.2]:
		_box(Vector3(CAGE_DOOR_HALF * 2.0 + 0.1, 0.09, 0.07), Vector3(0.0, gy, 0.0), iron, _gate_in)
	var gx2: float = -CAGE_DOOR_HALF + 0.1
	while gx2 < CAGE_DOOR_HALF - 0.05:
		_box(Vector3(0.05, 3.1, 0.05), Vector3(gx2, 1.7, 0.0), iron, _gate_in)
		gx2 += 0.3
	for cx in [-1.0, 1.0]:                                                                           # two heavy chains from the roof gears to the pulley
		var ch := _cyl(0.05, 0.05, 16.0, Vector3(0.9 * cx, CAGE_TOP + 9.5, 0.0), iron, _cage, 6)
		ch.name = "Chain"
	_cage.add_child(_cage_lantern())
	_cage.position = Vector3(0.0, 0.0, 0.0)


func _cage_lantern() -> Node3D:
	var holder := Node3D.new()
	holder.position = Vector3(0.0, CAGE_TOP - 0.5, 0.0)
	if ResourceLoader.exists(LANTERN_MODEL):
		var l: Node3D = (load(LANTERN_MODEL) as PackedScene).instantiate() as Node3D
		if l:
			l.scale = Vector3.ONE * 0.5
			holder.add_child(l)
	var o := Ep2Palette.make_lantern_light()
	o.light_energy = 3.2
	o.omni_range = 9.0
	holder.add_child(o)
	return holder


## THE LEVER, INSIDE THE CAGE: a short iron handle on a bracket on the cage's left wall, the same rusted iron as the cage's struts,
## no colour, no glow - it reads as part of the frame until Inferno's hand closes on it. A child of the cage, so it rides up.
func _build_lever() -> void:
	_lever = Node3D.new()
	_lever.name = "CageLever"
	_lever.position = LEVER_POS
	_cage.add_child(_lever)
	var iron: StandardMaterial3D = _iron
	var arm := _cyl(0.025, 0.03, 0.5, Vector3(0.0, 0.0, 0.0), iron, _lever, 7)       # pivots at the bracket, swings in the y-z plane
	arm.rotation = Vector3(deg_to_rad(-35.0), 0.0, 0.0)
	var grip := _cyl(0.04, 0.04, 0.14, Vector3(0.0, 0.25, 0.0), iron, arm, 7)
	grip.rotation = Vector3(0.0, 0.0, PI * 0.5)
	grip.name = "Grip"
	var bracket := _box(Vector3(0.06, 0.18, 0.18), Vector3(-0.04, 0.0, 0.0), iron, _lever)
	bracket.name = "Bracket"
	# the stand-off arm back to the bars, and a wall plate where it is riveted on
	var reach: float = LEVER_POS.x - LEVER_WALL_X
	var standoff := _box(Vector3(reach, 0.07, 0.07), Vector3(-reach * 0.5, 0.0, 0.0), iron, _lever)
	standoff.name = "LeverStandoff"
	var plate := _box(Vector3(0.03, 0.26, 0.22), Vector3(-reach + 0.015, 0.0, 0.0), iron, _lever)
	plate.name = "LeverWallPlate"


func get_lever_position() -> Vector3:
	return _lever.global_position if _lever != null and _lever.is_inside_tree() else LEVER_POS


func get_lever_node() -> Node3D:
	return _lever


func get_rock_material() -> StandardMaterial3D:
	return _rock


func get_cage_y() -> float:
	return _cage_y


func is_gate_open() -> bool:
	return _gate_open > 0.9


# --- the story --------------------------------------------------------------------------------------------------------

func _wants_handoff() -> bool:
	return _beat == Beat.SURFACE and _player_pos.z >= EXIT_Z


func get_handoff() -> Dictionary:
	var data: Dictionary = super.get_handoff()
	data["surface_player"] = _player_pos - SURFACE_OFFSET
	if _bull != null:
		data["surface_bull"] = _bull.position - SURFACE_OFFSET
		data["surface_bull_facing"] = _bull.facing
		data["surface_bull_motion"] = _bull.capture_motion()
	return data


## Keep the walkway and boarding clear of woods construction. The ascent lasts at least 22 seconds.
func prebuild_quiet() -> bool:
	return not _world_revisit and _beat < Beat.RISE


func _on_setup() -> void:
	_arrive_hurried = false
	prebuild_requested.emit(NEXT_CHAMBER)      # the bear woods build behind the shaft while the cage is boarded and rises
	_beat = Beat.ARRIVE
	_player_pos = START_POS
	if handoff.has("lift_player"):            # walked in through the open doorway: exactly where the doorway showed him
		var lp: Vector3 = handoff["lift_player"]
		_player_pos = Vector3(lp.x, maxf(0.0,lp.y), maxf(lp.z, MOUTH_MIN_Z))
		_vel_y = float(handoff.get("vertical_velocity",0.0))
		_air_jumps = int(handoff.get("air_jumps",0))
	_ground_y = 0.0
	_player_yaw = 0.0
	_apply_handoff_gaze(0.0, -0.04)           # first person, eyes level (keeps the gaze he had at the previous chamber's exit)
	if handoff.has("lift_player"):
		# This is a physical doorway, not a directed spawn. Keep side/backward
		# looks and steep gaze exactly as they appeared through the portal.
		_look_yaw = float(handoff.get("yaw", _look_yaw))
		_look_pitch = float(handoff.get("pitch", _look_pitch))
	if _bull == null:
		_bull = _build_bull(START_POS + Vector3(-1.2, 0.0, 4.0), 0.0)
	if handoff.has("lift_bull"):              # Inferno walked through ahead of him: keep him where he was, facing the way he faced
		_bull.position = handoff["lift_bull"]
		_bull.facing = float(handoff.get("lift_bull_facing", _bull.facing))
		_bull.take_motion(handoff.get("lift_bull_motion", {}))
		if handoff.has("lift_bull_walk_time") and _bull.anim != null and _bull.anim.has_animation(_bull.walk_clip):
			_bull.play(_bull.walk_clip, 1.0, 0.0)
			_bull.anim.seek(float(handoff["lift_bull_walk_time"]), true)
	if _bull != null:
		_bull.visible = true
	_loop = _loop_player(LOOP_SFX, -8.0)
	_on_beat_entered(Beat.ARRIVE)
	# Starting the arrival show may select another clip. Its first visible frame
	# must still be the exact pose that was visible through the doorway.
	if _bull!=null and handoff.has("lift_bull"):
		_bull.rotation.y=float(handoff.get("lift_bull_rotation",_bull.facing))
		if handoff.get("lift_bull_pose") is Array:_bull.apply_skeletal_pose(handoff.lift_bull_pose)


func _on_beat_entered(b: int) -> void:
	if _hud:
		_hud.objective = ["Follow Inferno onto the lift", "", "", "", "Head out into the wood", ""][clampi(b, 0, 5)]
	match b:
		Beat.ARRIVE:
			if _on_cage and not _arrive_hurried:
				_arrive_hurried = true
				if _bull != null:
					_bull.walk_to(CORNER_STEP, 4.2)
			# he walks in through the DOORWAY (centre of the walkway-side opening), never through the bars, and waits by the lever
			_start_show([
				# after the hideout's "made it", which he may still be saying as they come through the door
				{"do": "call", "fn": func() -> void: _begin_carry_line_after(float(handoff.get("voice_left", 0.0)), "vo_bull_lift1")},
				{"do": "walk", "to": Vector3(0.0, 0.0, -3.4), "speed": 3.0},
				{"do": "walk", "to": Vector3(0.0, 0.0, -1.0), "speed": 2.4},
				{"do": "walk", "to": CORNER_STEP, "speed": 2.0},
				# he turns where there is room for him and his rifle, then steps back into the corner: never nose first into the bars
				{"do": "face", "at": Vector3(0.0, 0.0, -4.0)},
				{"do": "back", "to": CAGE_STAND_BULL, "speed": 1.6}])
		Beat.LEVER:
			# both aboard: the walkway gate drops shut behind them, Inferno turns to the lever on the cage wall and pulls it. He never
			# leaves the cage. Not control-locking (one motion): Lil Blunt keeps the rifle and can look around.
			_bull_on_cage = true
			_gate_in_goal = 0.0
			_sfx("ep2_lift_start")
			_start_show([
				{"do": "call", "fn": func() -> void: look_toward(get_lever_position() + Vector3(0.0, 0.1, 0.0), 2.6)},
				{"do": "back", "to": CAGE_STAND_BULL, "speed": 1.6},
				{"do": "face", "at": Vector3(0.0, 0.0, -4.0)},
				{"do": "reach", "side": "Left", "at": _lever_wrist_target(), "ramp": 0.35, "hold": 0.15, "lean": 0.25},
				{"do": "call", "fn": _pull_lever},
				{"do": "until", "pred": func() -> bool: return _lever_t >= 1.0, "timeout": 2.5},    # his hand stays on it to the end of the arc
				# the cage starts as his hand comes off the lever: the RISE show turns him to Lil Blunt, so no separate turn is waited
				# out here with the lift standing still
				{"do": "release", "side": "Left", "ramp": 0.45, "t": 0.2}])
		Beat.RISE:
			release_look()
			_rise_t = 0.0
			_rise_len = _plan_rise_seconds()
			_reply_started = false
			_bull_on_cage = true
			if _loop and not _loop.playing:
				_loop.play()
			_start_show([
				{"do": "face", "at": _player_pos},
				{"do": "until", "pred": func() -> bool: return _hold <= 0.0},
				FacilityShow._say("vo_bull_plan1", 0.25),
				FacilityShow._say("vo_bull_plan2", 0.25),
				FacilityShow._say("vo_bull_plan3", 0.3),
				# flagged from INSIDE the reply (an event once it is playing), so reaching the top can never skip the line itself
				{"do": "say", "id": "vo_lb_plan_reply", "gap": 0.3, "events": [[0.0, func() -> void: _reply_started = true]]}])
		Beat.SURFACE:
			# This shaft brace lies at chest height across the only exit. Clear it before
			# the gate slides open; neither character may walk through solid timber.
			if _exit_crossbeam != null:
				_exit_crossbeam.visible = false
			_sfx("ep2_lift_arrive")
			if _loop:
				_loop.stop()
			camera_max = Vector3(4.1, 40.0, 16.0)
			_bull_on_cage = false
			_start_show([
				# out of his corner once the gate has slid clear of him, and square through it, clear of its post
				{"do": "until", "pred": func() -> bool: return _gate_open >= 0.75, "timeout": 2.0},
				{"do": "walk", "to": GATE_LINE[0], "speed": 2.8},
				{"do": "walk", "to": GATE_LINE[1], "speed": 2.8},
				# he leads out right of the middle, clear of the view - but inside the woods bridge's rails (x +-1.12, narrower than this
				# walkway's): at x 0.75 his shoulder was in the woods' right rail the moment the cut handed him over
				{"do": "walk", "to": Vector3(0.4, TOP_Y, 12.8), "speed": 2.8},
				{"do": "face", "at": Vector3(0.0, TOP_Y, 0.0)}])


func _pull_lever() -> void:
	_lever_t = 0.0
	_lever_wait = 0.0


## How close the fist must be to its press point on the grip for the lever to move (metres).
const LEVER_CONTACT_M := 0.07
## The fist is closed round his rifle, so it cannot enclose the grip: it presses on it from his side. Fist centre -> grip at contact (metres,
## native 2.4 m; the painted fist is about 0.2 m across).
const FIST_RADIUS_M := 0.11
var _lever_wait: float = 0.0
var _lever_wrist: Vector3 = Vector3.INF


## The lever's grip, world.
func lever_grip_position() -> Vector3:
	var g: Node3D = _lever.find_child("Grip", true, false) as Node3D if _lever != null else null
	return g.global_position if g != null and g.is_inside_tree() else LEVER_POS + Vector3(0.0, 0.25, 0.0)


const GATE_LINE: Array[Vector3] = [Vector3(-0.45, TOP_Y, 1.3), Vector3(-0.3, TOP_Y, 2.6)]    # his way from the corner through the surface gate


## Where his LEFT wrist goes for his fist (the painted fist round the rifle sits a hand's length past the wrist, Ep2BullHero.LEFT_PALM_M) to
## close on the grip: short of it along his reach.
func _lever_wrist_target() -> Vector3:
	if _bull == null:
		return lever_grip_position()
	return Ep2BullHero.wrist_for_fist_at(_bull, _lever_press_point())


## Where the fist's centre sits when it presses the grip: on his side of it, a fist's radius away.
func _lever_press_point() -> Vector3:
	var grip: Vector3 = lever_grip_position()
	if _bull == null:
		return grip
	var toward: Vector3 = (_bull.global_position + Vector3.UP * _bull.height_m * 0.6) - grip
	return grip + toward.normalized() * FIST_RADIUS_M * _bull.height_m / 2.4


## His fist to the lever's grip (metres): how far contact is from true (proofs and the lever's contact gate).
func lever_contact_error() -> float:
	if _bull == null or _bull.skeleton == null:
		return INF
	return Ep2BullHero.final_grip_world(_bull).distance_to(_lever_press_point())


## The climb lasts as long as Inferno's plan: the line he may still be carrying, his turn to face Lil Blunt, then plan 1-3 with their
## gaps (the RISE show below). The cage tops out as Lil Blunt's reply begins.
func _plan_rise_seconds() -> float:
	var t: float = _hold + 0.5
	for line in [["vo_bull_plan1", 0.25], ["vo_bull_plan2", 0.25], ["vo_bull_plan3", 0.3]]:
		t += _vo_len(str(line[0])) + float(line[1])
	return clampf(t, RISE_SECONDS, 40.0)


func _show_finished() -> void:
	match _beat:
		Beat.ARRIVE:
			pass          # BOARD is entered by the player stepping onto the cage (see _tick)
		Beat.LEVER:
			_advance_to(Beat.RISE)
		Beat.RISE:
			pass          # SURFACE follows the cage reaching the top (see _tick)
		Beat.SURFACE:
			pass


func _tick(delta: float) -> void:
	if _world_revisit:
		if _player_on_cage():
			_cage_y=move_toward(_cage_y,0.0 if _return_down else TOP_Y,delta*2.5)
			_set_ground(_cage_y)
		else:
			_return_down = _cage_y>TOP_Y*0.5
		_cage.position.y=_cage_y
		if _counter: _counter.position.y=TOP_Y-_cage_y+0.6
		_gate_open=1.0
		_gate_in_goal=1.0
		_gate_in_k=1.0
		if _gate: _gate.position.x=2.3
		if _gate_in: _gate_in.position.y=4.2
		_surface_light()
		return
	if _mouth_open and _running and _player_pos.z > CAVE_Z0 + 1.6 and (_bull == null or _bull.position.z > CAVE_Z0 + 1.6):
		_set_mouth_open(false)          # both are in: the tunnel behind them is the dark tunnel again (never close it on Inferno)
	_surface_light()
	_light_face()
	# lever animation: the iron handle swings from back (-35 deg) to forward (+35 deg) as Inferno pulls it
	if _lever_t >= 0.0 and _lever_t < 1.0 and _lever:
		# contact first: the handle only travels while his fist is on it (a short grace so a miss can never stall the beat)
		_lever_wait += delta
		if lever_contact_error() <= LEVER_CONTACT_M or _lever_wait > 0.6:
			_lever_t = minf(1.0, _lever_t + delta / 0.6)
		var arm: Node3D = _lever.get_child(0) as Node3D
		if arm:
			arm.rotation.x = deg_to_rad(-35.0 + 70.0 * _lever_t)

	# his fist on the grip: re-aimed every frame of the reach (the fist's offset from the wrist settles) and round the arc as it swings
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero") as Ep2BullHero if _bull else null
	if hero != null and hero.hip != null:
		hero.hip.rifle_up = 0.6 * _bull.reach_weight("Left") if _beat == Beat.LEVER else 0.0     # the rifle stays upright in that fist
	if _beat == Beat.LEVER and _bull and _bull.reach_weight("Left") > 0.05:
		# damped: the fist's offset from the wrist moves with the target, so an undamped feedback rings
		_lever_wrist = _lever_wrist.lerp(_lever_wrist_target(), 0.25) if _lever_wrist.is_finite() else _lever_wrist_target()
		_bull.retarget_reach("Left", _lever_wrist)
	# the walkway gate: raised (open) while they board, it drops shut when the lever beat starts
	_gate_in_k = move_toward(_gate_in_k, _gate_in_goal, delta / 0.6)
	if _gate_in:
		_gate_in.position.y = 3.3 * _gate_in_k
	_on_cage = _player_on_cage()
	_make_room(delta)
	match _beat:
		Beat.ARRIVE:
			_bull_keeps_up()
			if _on_cage and not _show_active:
				_advance_to(Beat.BOARD)
		Beat.BOARD:
			# a short breath, then the Bull pulls the hidden lever
			if _elapsed > 0.0 and _on_cage:
				_advance_to(Beat.LEVER)
		Beat.RISE:
			_rise_t += delta
			var k: float = clampf(_rise_t / _rise_len, 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
			_cage_y = TOP_Y * k
			if _loop:
				_loop.volume_db = -8.0 + 3.0 * sin(_anim_t * 3.0)
			if _rise_t >= _rise_len and (_reply_started or not _show_active):
				_cage_y = TOP_Y
				_advance_to(Beat.SURFACE)          # Lil Blunt's reply plays on while the gate slides open and they walk out
		Beat.SURFACE:
			_cage_y = TOP_Y
			_gate_open = minf(1.0, _gate_open + delta / 1.2)
			if _player_pos.z >= EXIT_Z and _handoff_ok():
				_advance_to(Beat.DONE)
				_resolve({"next_chamber": NEXT_CHAMBER, "next_mode": "stealth"})
	if _cage:
		_cage.position.y = _cage_y
		if _gate:
			_gate.position.x = 2.3 * _gate_open             # slid a full gate-width aside along the cage face, clear of the doorway
	if _counter:
		_counter.position.y = TOP_Y - _cage_y + 0.6
	# the cage carries whoever stands on it
	if _beat >= Beat.RISE and _on_cage_xz(_player_pos):
		_set_ground(_cage_y)
	elif _beat >= Beat.SURFACE:
		_set_ground(TOP_Y)
	if Ep2BullHipFire.of(_bull) != null:
		Ep2BullHipFire.of(_bull).close = _bull_on_cage
	if _bull_on_cage and _bull != null:
		_bull.position.y = _cage_y


const FACE_FILL := 0.5
var _face_fill := 0.0
## The cage lantern hangs over his helmet and leaves his face black: its light off the planks, from the bridge's end until the daylight.
## A lamp cannot do it: the web renderer lights an object with eight at most, and the lanterns here use them up.
func _light_face() -> void:
	if _bull == null:
		return
	var k: float = FACE_FILL * smoothstep(-6.0, -1.5, _bull.position.z) * (1.0 - surface_light_k())
	if is_equal_approx(k, _face_fill):
		return
	_face_fill = k
	Ep2BullHero.fill_light(_bull.model, k)


## Lil Blunt got to the cage first, or is past him on the walkway: Inferno runs the rest of the way to his corner (re-applied every
## tick, because each walk step of the arrival show sets its own strolling speed).
func _bull_keeps_up() -> void:
	if _bull == null or not _show_active or not _bull.is_walking():
		return
	if _on_cage or _player_pos.z > _bull.position.z + 0.5:
		_bull.hurry(BULL_HUSTLE)


## The line Inferno still has to walk through the cage (x, z); empty when he stands in his place or is not near the cage.
func _bull_lane() -> PackedVector2Array:
	var me := Vector2(_bull.position.x, _bull.position.z)
	var lane := PackedVector2Array()
	if not _bull.is_walking():
		return lane
	if _beat <= Beat.LEVER and me.y > -4.5:
		lane.append(me)
		if me.y < -1.0:
			lane.append(Vector2(0.0, -1.0))
		lane.append(Vector2(CAGE_STAND_BULL.x, CAGE_STAND_BULL.z))
	elif _beat == Beat.SURFACE and me.y < GATE_LINE[1].z:
		lane.append(me)
		if me.y < GATE_LINE[0].z:
			lane.append(Vector2(GATE_LINE[0].x, GATE_LINE[0].z))
		lane.append(Vector2(GATE_LINE[1].x, GATE_LINE[1].z))
	return lane


## Inferno is in his corner or on his way to it, so the corner is taken.
func _corner_taken() -> bool:
	return _bull != null and is_instance_valid(_bull) and not _world_revisit and _beat < Beat.SURFACE and _bull.position.z > -4.5


func _leaves_room(p: Vector2, lane: PackedVector2Array) -> bool:
	if _corner_taken() and p.distance_to(Vector2(CAGE_STAND_BULL.x, CAGE_STAND_BULL.z)) < BULL_ROOM:
		return false
	# while he turns round with his rifle, one step out of the corner
	if _beat <= Beat.BOARD and _bull.position.z > -1.0 and p.distance_to(Vector2(CORNER_STEP.x, CORNER_STEP.z)) < BULL_ROOM:
		return false
	for i in range(1, lane.size()):
		if Geometry2D.get_closest_point_to_segment(p, lane[i - 1], lane[i]).distance_to(p) < BULL_LANE:
			return false
	return true


## Lil Blunt standing in Inferno's way or in his corner steps aside to the nearest free place in the cage, at a walk.
func _make_room(delta: float) -> void:
	if not _on_cage or _bull == null or not is_instance_valid(_bull) or not _bull.visible or not has_player_control():
		return
	var me := Vector2(_player_pos.x, _player_pos.z)
	var lane: PackedVector2Array = _bull_lane()
	if _leaves_room(me, lane):
		return
	var best := Vector2.INF
	for ix in 16:
		for iz in 16:
			var c := Vector2(ix, iz) / 15.0 * CAGE_EYE_HALF * 2.0 - Vector2.ONE * CAGE_EYE_HALF
			if c.distance_squared_to(me) < best.distance_squared_to(me) and _leaves_room(c, lane):
				best = c
	if not best.is_finite():
		return
	var to: Vector2 = me.move_toward(best, MAKE_ROOM_MPS * delta)
	_player_pos.x = to.x
	_player_pos.z = to.y


## His own steps never take Lil Blunt nearer to Inferno's corner than BULL_ROOM: they carry him round it instead.
func _keep_off_corner(q: Vector3) -> Vector3:
	if not _on_cage or not _corner_taken():
		return q
	var c := Vector2(CAGE_STAND_BULL.x, CAGE_STAND_BULL.z)
	var me := Vector2(_player_pos.x, _player_pos.z)
	var least: float = minf(BULL_ROOM, me.distance_to(c))
	if Vector2(q.x, q.z).distance_to(c) >= least or me.distance_squared_to(c) < 1e-6:
		return q
	var stride: Vector2 = Vector2(q.x, q.z) - me
	var round_him: Vector2 = (me - c).normalized().orthogonal()
	var along: float = stride.dot(round_him)
	if absf(along) < stride.length() * 0.1:          # walking straight at him: he stops
		return Vector3(me.x, q.y, me.y)
	var to: Vector2 = c + (me + round_him * signf(along) * stride.length() - c).normalized() * least
	return Vector3(to.x, q.y, to.y)


func _cage_bars(old: Vector3, new: Vector3) -> Vector3:
	if absf(new.y - _cage_y) > 1.2 and absf(old.y - _cage_y) > 1.2:
		return new
	var outer: float = CAGE_HALF + BODY_R
	var inner: float = CAGE_HALF - BODY_R
	var door: float = CAGE_DOOR_HALF - BODY_R
	var walk_open: bool = _gate_in_k > 0.8
	var top_open: bool = _gate_open > 0.9
	var was_in: bool = absf(old.x) < CAGE_HALF and absf(old.z) < CAGE_HALF
	var q := new
	if was_in:
		var walk_ok: bool = walk_open and absf(q.x) <= door
		var top_ok: bool = top_open and absf(q.x) <= door
		if q.z < -inner and not walk_ok:
			q.z = -inner
		if q.z > inner and not top_ok:
			q.z = inner
		q.x = clampf(q.x, -door, door) if absf(q.z) > inner else clampf(q.x, -inner, inner)
		return q
	if absf(q.x) < outer and absf(q.z) < outer:
		# Inferno can push a following player just outside the opening.
		# Spend forward travel sliding along the jamb until the body fits.
		if walk_open and old.z <= -CAGE_HALF and q.z > old.z and absf(old.x) <= 1.2 and absf(q.x) > door:
			if absf(q.x) <= absf(old.x) + 0.001:
				q.x = move_toward(q.x, 0.0, q.z - old.z)
				if absf(q.x) > door:
					return Vector3(q.x, q.y, old.z)
		var via_walk: bool = walk_open and old.z <= -CAGE_HALF and absf(q.x) <= door
		var via_top: bool = top_open and old.z >= CAGE_HALF and absf(q.x) <= door
		if via_walk or via_top:
			return q
		return Vector3(old.x, q.y, old.z)        # blocked by the bars: stay outside
	return q


func _on_cage_xz(p: Vector3) -> bool:
	return absf(p.x) < CAGE_HALF - 0.15 and absf(p.z) < CAGE_HALF - 0.15


func _foot_surface() -> String:
	return "wood"


func _player_on_cage() -> bool:
	return _on_cage_xz(_player_pos) and absf(_player_pos.y - _cage_y) < 0.6


# --- walking limits ---------------------------------------------------------------------------------------------------

func _collide(p: Vector3) -> Vector3:
	var q := _cage_bars(_player_pos, p)
	if _world_revisit:
		return _collide_revisit(q)
	if _beat >= Beat.LEVER and _beat < Beat.SURFACE:
		# on the rising cage: the railings (the surface side is the gate, shut until the top)
		q = _keep_off_corner(q)
		q.x = clampf(q.x, -CAGE_EYE_HALF, CAGE_EYE_HALF)
		q.z = clampf(q.z, -CAGE_EYE_HALF, CAGE_EYE_HALF)
		return q
	if _beat >= Beat.SURFACE:
		q = _keep_off_bull(q)                  # he follows Inferno out, never through him
		if q.z > CAGE_HALF:
			q.x = clampf(q.x, -1.2, 1.2)       # along the walkway, between its rails, through the surface mouth
		else:
			q.x = clampf(q.x, -(CAGE_HALF - 0.3), CAGE_HALF - 0.3)
		q.z = clampf(q.z, -(CAGE_HALF - 0.3), 14.0)
		return q
	# ground floor: the tunnel then the shaft base
	q = _keep_off_corner(_keep_off_bull(q))
	if q.z < -SHAFT_HALF:
		q.x = clampf(q.x, -1.2, 1.2)        # between the bridge rails (a 7 m drop beyond them)
		q.z = maxf(q.z, MOUTH_MIN_Z if _mouth_open else CAVE_Z0 + 0.6)
	else:
		q.x = clampf(q.x, -(SHAFT_HALF - 0.5), SHAFT_HALF - 0.5)
		q.z = clampf(q.z, -SHAFT_HALF - 5.0, SHAFT_HALF - 0.6)
	return q


## A visit after the ride: the limits follow the height he is at, because the cage goes both ways.
func _collide_revisit(q: Vector3) -> Vector3:
	var lim: float = CAGE_HALF - 0.45
	if _player_on_cage() and _cage_y > 0.3 and _cage_y < TOP_Y - 0.3:
		return Vector3(clampf(q.x, -lim, lim), q.y, clampf(q.z, -lim, lim))
	if _player_pos.y > TOP_Y * 0.5:
		q.x = clampf(q.x, -1.2, 1.2) if q.z > CAGE_HALF else clampf(q.x, -(CAGE_HALF - 0.3), CAGE_HALF - 0.3)
		q.z = clampf(q.z, -(CAGE_HALF - 0.3), 14.0)
		return q
	if q.z < -SHAFT_HALF:
		q.x = clampf(q.x, -1.2, 1.2)
		q.z = maxf(q.z, MOUTH_MIN_Z if _mouth_open else CAVE_Z0 + 0.6)
	else:
		q.x = clampf(q.x, -(SHAFT_HALF - 0.5), SHAFT_HALF - 0.5)
		q.z = clampf(q.z, -SHAFT_HALF - 5.0, SHAFT_HALF - 0.6)
	return q


## The attempt in the wood failed: he starts again on the walkway with the cage down, and Inferno waits outside at the top.
func restart_at_bottom(bull_waits: bool) -> void:
	_cage_y = 0.0
	_return_down = false
	_player_pos = START_POS
	_ground_y = 0.0
	_vel_y = 0.0
	_look_yaw = 0.0
	_look_pitch = 0.0
	_player_yaw = 0.0
	eye_height = FPS_EYE_HEIGHT
	hit_reaction.reset()
	if _cage != null:
		_cage.position.y = 0.0
	if _bull != null:
		_bull.visible = bull_waits
		if bull_waits:
			_bull_on_cage = false
			_bull.stop()
			_bull.position = Ep2SharedFacts.BULL_RESUME + SURFACE_OFFSET
			_bull.facing = PI
			_bull.rotation.y = PI
	_surface_light()
	if _hud != null:
		_hud.objective = "Ride the elevator back up to the woods."
		_hud.fade = 1.0
		_hud.fade_to(0.0, 0.9)
		_hud.toast("BACK AT THE BOTTOM OF THE ELEVATOR", 2.2)
	_update_camera(0.0)
	_sync_visuals()


const BULL_KEEP_OFF := 0.75      ## his body (0.45) + Lil Blunt's (0.3), centre to centre on the ground
func _keep_off_bull(q: Vector3) -> Vector3:
	if _bull == null or not is_instance_valid(_bull) or _bull_on_cage:
		return q
	var d := Vector2(q.x - _bull.position.x, q.z - _bull.position.z)
	if d.length() >= BULL_KEEP_OFF:
		return q
	var away: Vector2 = d.normalized() if d.length_squared() > 1e-6 else Vector2(_player_pos.x - _bull.position.x, _player_pos.z - _bull.position.z).normalized()
	if away == Vector2.ZERO: away = Vector2(1.0, 0.0)
	q.x = _bull.position.x + away.x * BULL_KEEP_OFF
	q.z = _bull.position.z + away.y * BULL_KEEP_OFF
	return q


func _can_jump() -> bool:
	return true
