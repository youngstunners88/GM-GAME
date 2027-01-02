class_name Ep2Viewmodel
extends Node

## A round left the barrel (the host decides what a shot means: noise in the woods, nothing in the shaft).
signal fired
signal pickaxe_swung
## The swing's head arrives (PICK_LAND_AT of the way through): the moment a melee hit is tested.
signal pickaxe_landed
signal dry_fired
signal blocked(reason: String)
signal reload_finished

const RIFLE_BASE := "res://src/episode2/assets/winchester_1886.glb"
const VM_SCALE := 0.8
const VM_HIP_POS := Vector3(0.17, -0.16, -0.5)
const VM_HIP_ROT := Vector3(0.03, PI + 0.07, 0.0)
const VM_LOW_POS := Vector3(0.22, -0.64, -0.5)    # spyglass ONLY (woods): dropped below the frame so the rifle never lies across the spyglass view. The hideout carry pose lives in smelting_facility.gd and stays in frame.
const VM_LOW_ROT := Vector3(-0.28, PI + 0.10, 0.0)
const VM_SPRINT_POS := Vector3(0.19, -0.27, -0.48)
const VM_SPRINT_ROT := Vector3(-0.2, PI + 0.3, 0.12)
const VM_ADS_DEPTH := -0.46
const VM_ADS_SIGHT_DROP := 0.012
## A scoped gun: the lens fades in over this stretch of the aim, and past its end the rifle is away and only the lens is left (Ep2FpsHud), so nothing covers the target.
const SCOPE_FADE_FROM := 0.55
const SCOPE_FULL_AT := 0.92

## The Winchester report (skill ep2-winchester-sound): three layered rifle samples round-robin on their own pool so a
## quick follow-up never cuts the previous echo, then the lever racks after each shot.
const SHOTS := ["ep2_winchester_shot_1.wav", "ep2_winchester_shot_2.wav", "ep2_winchester_shot_3.wav"]
const LEVER := "ep2_winchester_lever.wav"
const SHOT_DB := 4.0
const LEVER_DB := 0.0
const LEVER_DELAY := 0.38
const SOUND_DIR := "res://src/assets/sounds/"
const PICKAXE_MODEL := "res://src/episode2/assets/weapons/pickaxe_fp.glb"
const PICKAXE_SWING := "res://src/assets/sounds/ep2_pickaxe_swing.mp3"
const PICK_SWING_TIME := 0.46
const PICK_LAND_AT := 0.42
const PICK_HOME_POS := Vector3(0.24, -0.30, -0.62)
const PICK_HOME_ROT := Vector3(-0.25, PI + 0.10, -0.45)
const PICK_HELD_MODEL := "res://src/episode2/extras/armory/showcase/war_pick_held.glb"
## The model's own shape (measured, slices up its height): the fist closes at PICK_FIST, the handle runs from there along PICK_HANDLE to the head
## (which lies in the model's XY plane), and the forearm leaves along PICK_ARM.
const PICK_FIST := Vector3(0.10, 0.28, 0.03)
const PICK_HANDLE := Vector3(-0.93, 0.33, 0.02)
const PICK_ARM := Vector3(0.76, -0.63, -0.17)
## The handle's true centre line in the model (a least-squares fit of the bare handle's vertices, radius 0.02) and the cut below which
## the mesh is the glove and forearm (the handle inside the fist is round about this line, so it turns invisibly with the glove).
const PICK_AXIS_AT := Vector3(-0.0836, 0.4294, 0.0449)
const PICK_AXIS_DIR := Vector3(-0.7287, 0.6839, 0.0341)
const PICK_GLOVE_BELOW := -0.2
const PICK_GRIP_ROLL := 5.0 * PI / 4.0
## Carry, camera space: the fist low right, the handle up and a little forward (PICK_HELD_UP), the head's points fore and aft, the arm running
## back out of the bottom of the frame.
const PICK_HELD_POS := Vector3(0.26, -0.24, -0.50)
const PICK_HELD_UP := Vector3(-0.20, 0.74, -0.64)
## The head's plane is turned this way round the handle, so its two points show as a pick and not edge-on as a spike.
const PICK_HELD_SIDE := Vector3(0.72, 0.0, 0.69)
const PICK_HELD_SCALE := 1.0
## How far the pick and its fist sink when it is lowered: the head's top is below the frame.
const PICK_LOW_DROP := 0.75
## The swing turns about his elbow, this far from the fist (camera space, behind and below it), so the forearm always stays behind the hand.
const PICK_ELBOW := Vector3(0.10, -0.26, 0.34)
const PICK_CHOP := 0.6
## The overhand chop (radians about the elbow; + cocks the head back, - drives it down): cocked to PICK_CHOP_HIGH, cut through to PICK_CHOP_LOW.
const PICK_CHOP_HIGH := 0.55
const PICK_CHOP_LOW := 0.22
const PICK_SWINGS: Array[Dictionary] = [
	{"name": "overhead", "lay": 0.0, "amp": 1.0, "bias": 0.0, "from": Vector3(0.02, 0.06, 0.02), "to": Vector3(-0.07, 0.03, -0.10), "pitch": 1.00},
	{"name": "diagonal", "lay": 0.78, "amp": 1.35, "bias": -0.15, "from": Vector3(-0.12, 0.04, 0.02), "to": Vector3(-0.16, -0.02, -0.08), "pitch": 1.07},
	{"name": "sweep", "lay": 1.15, "amp": 1.3, "bias": -0.3, "from": Vector3(0.02, 0.09, 0.0), "to": Vector3(-0.40, 0.08, -0.04), "pitch": 0.94},
	{"name": "backhand", "lay": -0.85, "amp": 1.3, "bias": -0.1, "from": Vector3(-0.20, 0.06, 0.02), "to": Vector3(0.04, -0.02, -0.08), "pitch": 1.12},
]
## Seconds after a swing ends in which the next press continues the combo instead of starting over at the overhead.
const PICK_COMBO_WINDOW := 0.6
## From this far through a swing (the recovery) a press is buffered and the next cut starts the moment this one is done; earlier presses
## (wind-up, cut, follow-through) are ignored so a swing is never cut short.
const PICK_BUFFER_FROM := 0.62
## The view dips with the blow as the head lands (radians, decays like the rifle kick), and the pose blends from wherever the last swing
## left it over PICK_BLEND seconds so a chained cut never pops.
const PICK_LAND_DIP := -0.014
const PICK_BLEND := 0.07

## The rifle logic: ammo, tube magazine, lever cycle, ADS blend, spread. Starts loaded and unlocked (Lil Blunt was taught
## in the hideout; nobody locks his trigger in the story rooms).
var gun: Ep2Winchester = Ep2Winchester.new()
var armory: Ep2ArmoryState = null
var _weapon_views: Dictionary = {}
var _shown: bool = true
var _active_id: String = ""
var rifle: Node3D = null
var camera: Camera3D = null
## Radians the host adds to the view pitch for the shot's kick; decays by itself.
var cam_kick: float = 0.0
## Low ready: the rifle drops down and away (the spyglass is up, a cutscene line is spoken...).
var lowered: bool = false
## His left hand has something else in it (reins, a saddle): the gun is worked with the right hand alone.
var one_handed: bool = false:
	set(on):
		one_handed = on
		_free_left_hand()
## Set by the room each step from Ep2HitReaction: the held weapon's jolt when Lil Blunt is hit (camera space metres / radians).
var hit_offset: Vector3 = Vector3.ZERO
var hit_twist: Vector3 = Vector3.ZERO
## The hip placement (defaults to VM_HIP_POS); a probe can sweep it.
var hip_pos: Vector3 = VM_HIP_POS
## In the gold coat he carries a weapon higher at the hip, so that its sleeve shows: how far (camera metres) by weapon. Aimed or with
## his left hand on the reins, nothing moves.
const COAT_CARRY := {
	Ep2ArmoryState.WIN: Vector3(-0.005, 0.048, -0.02), Ep2ArmoryState.SHOT: Vector3(-0.01, 0.062, -0.02),
	Ep2ArmoryState.MP18: Vector3(0.0, 0.045, -0.02), Ep2ArmoryState.TOMMY: Vector3(-0.01, 0.062, -0.02),
	Ep2ArmoryState.REM: Vector3(-0.025, 0.022, -0.02), Ep2ArmoryState.BORCH: Vector3(-0.025, 0.022, -0.02),
	Ep2ArmoryState.PICK: Vector3(-0.04, 0.06, -0.02),
}
var _coat_k: float = 0.0                     # 0 his old carry, 1 the coat's
var shots_played: int = 0
var levers_played: int = 0
var pickaxe_swings: int = 0
var pick_grip_roll: float = PICK_GRIP_ROLL
var _pick_swing: float = 0.0
var _pick_land_due: bool = false
## Which cut of PICK_SWINGS is (or was last) thrown, and seconds since the last swing ended (the combo window).
var pick_combo: int = 0
var _pick_idle: float = 999.0
var _pick_buffered: bool = false
var _pick_blend: float = 0.0
var _pick_from: Transform3D = Transform3D.IDENTITY
var _pick_audio: AudioStreamPlayer = null

var _recoil: float = 0.0
var _flash_t: float = 0.0
var _vm_low: float = 0.0
var _vm_lag: Vector2 = Vector2.ZERO
var _look_delta: Vector2 = Vector2.ZERO
var _sight_h: float = 0.0
var _anim_t: float = 0.0
var _muzzle_flash: MeshInstance3D = null
var _flash_light: OmniLight3D = null
var _soft_tex: GradientTexture2D = null
var _players: Array[AudioStreamPlayer] = []
var _report_pools: Dictionary = {}
var _lever_player: AudioStreamPlayer = null
var _next_player: int = 0
var _lever_due: float = -1.0
var _exposure: float = 1.0
var _scene_dim: float = 1.0
var _exp_mats: Array = []                       # [StandardMaterial3D copy, its original albedo]


## Build the rifle on `cam` (it must already be in the scene tree). Safe to call once; a second call is a no-op.
func attach(cam: Camera3D) -> void:
	if rifle != null or cam == null:
		return
	for i in ATTACH_STEPS:
		attach_step(cam, i)


## What the steps below instance; a room built in the background reads each on a frame of its own first.
const MODELS := [RIFLE_BASE, Ep2Extras.BOW, PICK_HELD_MODEL]
const ATTACH_STEPS := 6
var _pending_views: Dictionary = {}                 # the views built so far: no weapon can be selected until all are there
## Attach in parts, one per frame in a background build: call with i = 0 .. ATTACH_STEPS - 1, in order.
func attach_step(cam: Camera3D, i: int) -> void:
	if cam == null or not _weapon_views.is_empty():
		return
	match i:
		0: _attach_rifle(cam)
		1: Ep2ViewHands.attach(rifle)
		2: _attach_flash(cam)
		3: _add_view(cam, Ep2ArmoryState.REM, Ep2RemingtonView.make_founder())
		4:
			var bow := Ep2BowView.make(true)
			_add_view(cam, Ep2ArmoryState.BOW, bow, float(bow.get_meta("vm_scale", 1.0)))
		5:
			_add_view(cam, Ep2ArmoryState.PICK, _make_pickaxe_view())
			_pending_views[Ep2ArmoryState.WIN] = rifle
			_active_id = Ep2ArmoryState.WIN
			_weapon_views = _pending_views
			_pending_views = {}
			_sync_weapon()


func _add_view(cam: Camera3D, id: String, view: Node3D, size: float = 1.0) -> void:
	cam.add_child(view)
	view.scale = Vector3.ONE * VM_SCALE * size
	view.visible = false
	_pending_views[id] = view


func _attach_rifle(cam: Camera3D) -> void:
	camera = cam
	# Rendering never awards ownership or refills a gun. The host binds story state.
	_connect_active_gun()
	var packed: PackedScene = load(RIFLE_BASE) as PackedScene if ResourceLoader.exists(RIFLE_BASE) else null
	if packed != null:
		rifle = packed.instantiate() as Node3D
	if rifle == null:
		rifle = Node3D.new()                       # no model in the build: an empty frame still carries the flash + hands
		var stub := MeshInstance3D.new()           # ...and a thin stand-in so the hands can measure the sight line
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.1, 1.2)
		stub.mesh = bm
		stub.visible = false
		rifle.add_child(stub)
	rifle.name = "Viewmodel"
	cam.add_child(rifle)
	rifle.position = hip_pos
	rifle.rotation = VM_HIP_ROT
	rifle.scale = Vector3.ONE * VM_SCALE
	_build_muzzle_flash()
	_rifle_sight_height()                           # measure the sights BEFORE the hands are added (they must not count)


func _attach_flash(cam: Camera3D) -> void:
	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.8, 0.5)
	_flash_light.light_energy = 0.0
	_flash_light.omni_range = 7.0
	cam.add_child(_flash_light)
	_flash_light.position = Vector3(0.2, -0.15, -1.0)
	_build_audio()
	_apply_exposure()


## The first-person view of a new-stock gun, made on first use and kept.
func _ensure_armory_gun(id: String) -> void:
	if _weapon_views.has(id) or camera == null or not Ep2ArmoryGunView.has_view(id):
		return
	var view: Node3D = Ep2ArmoryGunView.make(id)
	camera.add_child(view)
	view.scale = Vector3.ONE * VM_SCALE * float(view.get_meta("vm_scale", 1.0))
	view.visible = false
	_weapon_views[id] = view
	_apply_world_shadows_to(view)
	_dim_view(view)


## Scale the rifle's albedo (and with it its metal reflections) for a very bright scene. In the hideout's lamplight the receiver
## plate is gunmetal; under the woods' low sun and bright sky the same metal read cream, so a daylight chamber sets ~0.7.
## Emission (the glowing GM badge) is untouched.
func set_exposure(k: float) -> void:
	_exposure = clampf(k, 0.2, 1.0)
	_apply_exposure()


## A room whose picture is exposed brighter than the desert's bleaches everything in his hands with it: every gun and glove gives back
## that much less light, its shine included.
const SCENE_EXPOSURE := 1.05
const SCENE_BASE := &"scene_base"            # on a dimmed material: its own [albedo, specular]

static func scene_dim(env: Environment) -> float:
	return clampf(SCENE_EXPOSURE / maxf(env.tonemap_exposure, 0.01), 0.4, 1.0)


func match_scene(env: Environment) -> void:
	var dim: float = scene_dim(env)
	if absf(dim - _scene_dim) < 0.008:
		return
	_scene_dim = dim
	_apply_exposure()
	for view in (_weapon_views.values() if not _weapon_views.is_empty() else [rifle]):
		if view != null: _dim_view(view)


func _dim_view(view: Node3D) -> void:
	if _scene_dim >= 1.0 and not view.has_meta(SCENE_BASE):
		return
	view.set_meta(SCENE_BASE, true)
	for node in view.find_children("*", "MeshInstance3D", true, false):
		var m := node as MeshInstance3D
		if m.material_override is BaseMaterial3D:
			if not m.material_override.has_meta(SCENE_BASE): m.material_override = m.material_override.duplicate()
			_dim_material(m.material_override, _scene_dim)
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat: Material = m.get_surface_override_material(i)
			if mat == null:
				mat = m.mesh.surface_get_material(i)
				if not mat is BaseMaterial3D: continue
				mat = mat.duplicate()
				m.set_surface_override_material(i, mat)
			if mat is BaseMaterial3D: _dim_material(mat, _scene_dim)


static func _dim_material(mat: BaseMaterial3D, dim: float) -> void:
	if mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return
	if not mat.has_meta(SCENE_BASE):
		mat.set_meta(SCENE_BASE, [mat.albedo_color, mat.metallic_specular])
	var base: Array = mat.get_meta(SCENE_BASE)
	var c: Color = base[0]
	mat.albedo_color = Color(c.r * dim, c.g * dim, c.b * dim, c.a)
	mat.metallic_specular = float(base[1]) * dim


func _apply_exposure() -> void:
	var winchester: Node3D = _weapon_views.get(Ep2ArmoryState.WIN, rifle)
	var model: Node = winchester.get_node_or_null("Hands/HandsModel") if winchester != null else null
	if model == null:
		return
	if _exp_mats.is_empty():
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null:
				continue
			for i in m.mesh.get_surface_count():
				var src: Material = m.get_surface_override_material(i)
				if src == null:
					src = m.mesh.surface_get_material(i)
				if src is StandardMaterial3D:
					var d: StandardMaterial3D = (src as StandardMaterial3D).duplicate()
					m.set_surface_override_material(i, d)
					_exp_mats.append([d, d.albedo_color])
	for pair in _exp_mats:
		var mat: StandardMaterial3D = pair[0]
		var base: Color = pair[1]
		var lit := Color(base.r * _exposure, base.g * _exposure, base.b * _exposure, base.a)
		if mat.has_meta(SCENE_BASE):
			mat.set_meta(SCENE_BASE, [lit, mat.get_meta(SCENE_BASE)[1]])
			_dim_material(mat, _scene_dim)
		else:
			mat.albedo_color = lit


## Render layer of the gun in your hands when it has its own light (outdoors): only the viewmodel key light lights this layer.
const VM_LIGHT_LAYER := 1 << 19
var _key_light: OmniLight3D = null
var _key_max: float = 0.0
## Where the key light stands in camera space: left of the gun, about as far from the glove as from the receiver, so both get the same light.
const KEY_AT := Vector3(-0.5, -0.1, 0.2)
## The view direction, off the sun, that the sun lights best (glove and receiver together): there the key is off.
const KEY_REST := -PI * 2.0 / 3.0
var _sun_toward_yaw: float = NAN


func set_own_light(energy: float, sun: DirectionalLight3D = null) -> void:
	if rifle == null or camera == null:
		return
	_key_max = energy
	if sun != null:
		var travel: Vector3 = -sun.global_transform.basis.z
		_sun_toward_yaw = atan2(-travel.x, -travel.z)
	for vi in rifle.find_children("*", "VisualInstance3D", true, false):
		if not (vi is Light3D):
			(vi as VisualInstance3D).layers = 1 | VM_LIGHT_LAYER
	if _key_light == null:
		_key_light = OmniLight3D.new()
		_key_light.name = "ViewmodelKey"
		_key_light.light_cull_mask = VM_LIGHT_LAYER
		_key_light.shadow_enabled = false
		_key_light.light_color = Color(1.0, 0.93, 0.82)
		_key_light.omni_range = 1.6
		_key_light.omni_attenuation = 0.6
		camera.add_child(_key_light)
	_update_key_light()


## His bare hands on a rope come nearer the key light than any gun: they need this much of it.
const BARE_KEY := 0.35

## The key light fills what the sun leaves out as he turns, so the glove keeps its olive and the steel stays readable all the way round.
func _update_key_light() -> void:
	if _key_light == null or camera == null or not camera.is_inside_tree():
		return
	var f: Vector3 = -camera.global_transform.basis.z
	var yaw: float = atan2(f.x, f.z)
	var s: float = sqrt(clampf(cos(yaw - (_sun_toward_yaw + KEY_REST)), 0.0, 1.0)) if not is_nan(_sun_toward_yaw) else 0.5
	_key_light.position = KEY_AT
	_key_light.light_energy = (_key_max * (1.0 - s) + 0.1) * (lerpf(1.0, BARE_KEY, clampf(_vm_low, 0.0, 1.0)) if put_away else 1.0)


## The key light has no layer cull in the web renderer (measured in Godot 4.3's GL Compatibility: with light_cull_mask 0 it still lit
## them): whatever rests within 1.6 m of his eye turns pale. A room that puts his bare hands on something near switches it off meanwhile.
func set_key_lit(on: bool) -> void:
	if _key_light != null:
		_key_light.visible = on


## Energy of the held gun's key light right now, 0 when it is off.
func key_energy() -> float:
	return _key_light.light_energy if _key_light != null and _key_light.visible else 0.0


## Both his bare hands are on something near: the key light comes down with the gun to what they need (BARE_KEY).
var put_away: bool = false


## The gun is all the way down, out of the frame.
func is_down() -> bool:
	return _vm_low >= 1.0


var _shadows_set: bool = false
var _shadows_on: bool = true


## A view built after set_world_shadows (the late-mounted bow) gets the same setting.
func _apply_world_shadows_to(view: Node3D) -> void:
	if not _shadows_set:
		return
	for mi in view.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if not _shadows_on else m.cast_shadow
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var src: Material = m.get_surface_override_material(i)
			if src == null:
				src = m.mesh.surface_get_material(i)
			if src is BaseMaterial3D:
				var bm: BaseMaterial3D = (src as BaseMaterial3D).duplicate() as BaseMaterial3D
				bm.disable_receive_shadows = not _shadows_on
				m.set_surface_override_material(i, bm)


## A room that changes `set_world_shadows` while it is played sets this: the engine drops a shader with the last material that uses it, so
## a copy of every material is held with and without shadows and neither look is ever compiled twice.
var keeps_both_looks: bool = false
var _held_looks: Dictionary = {}                  # mesh instance and surface -> [copy with shadows, copy without]

func _hold_looks(m: MeshInstance3D, surface: int, mat: BaseMaterial3D) -> void:
	var key: String = "%d/%d" % [m.get_instance_id(), surface]
	if not keeps_both_looks or _held_looks.has(key):
		return
	var pair: Array = []
	for off in [false, true]:
		var copy: BaseMaterial3D = mat.duplicate()
		copy.disable_receive_shadows = off
		pair.append(copy)
	_held_looks[key] = pair


func set_world_shadows(on: bool) -> void:
	_shadows_set = true
	_shadows_on = on
	if rifle == null:
		return
	_apply_exposure()                      # the hands' materials are already per-viewmodel duplicates; reuse them
	var views: Array = _weapon_views.values() if not _weapon_views.is_empty() else [rifle]
	for view in views:
		for mi in view.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if not on else m.cast_shadow
			if m.material_override is BaseMaterial3D:
				_hold_looks(m, -1, m.material_override)
				var override: BaseMaterial3D = m.material_override.duplicate()
				override.disable_receive_shadows = not on
				m.material_override = override
			if m.mesh == null:
				continue
			for i in m.mesh.get_surface_count():
				var src: Material = m.get_surface_override_material(i)
				var own: bool = src != null
				if src == null:
					src = m.mesh.surface_get_material(i)
				if src is BaseMaterial3D:
					_hold_looks(m, i, src)
					var bm: BaseMaterial3D = src as BaseMaterial3D
					if not own:
						bm = bm.duplicate() as BaseMaterial3D       # never touch the shared GLB material (the wall rifle uses it)
						m.set_surface_override_material(i, bm)
					bm.disable_receive_shadows = not on


func _free_left_hand() -> void:
	if rifle != null and is_instance_valid(rifle): Ep2OneHand.apply(rifle, _active_id, one_handed)


## Lower or raise the weapon by one step. All the way down nobody holds it, so none of it is drawn until it starts back up.
func _step_low(delta: float) -> void:
	var was_down: bool = is_down()
	_vm_low = move_toward(_vm_low, 1.0 if lowered else 0.0, delta * 2.6)
	if is_down() != was_down:
		set_shown(_shown)


## Show or hide the rifle (the host hides it while a director camera is on, when the body is seen instead).
func set_shown(on: bool) -> void:
	if not on and gun is Ep2Bow:
		gun.cancel_reload()
	_shown = on
	if rifle != null and is_instance_valid(rifle):
		var available: bool = armory == null or armory.equipped == Ep2ArmoryState.PICK or armory.owns(armory.equipped)
		rifle.visible = on and available and scope_k() < 1.0 and not is_down()


## The mouse delta in pixels: the rifle LAGS the mouse a little (sway).
func add_look(relative: Vector2) -> void:
	_look_delta += relative


func set_aim(on: bool) -> void:
	if armory != null and armory.equipped == Ep2ArmoryState.PICK:
		gun.set_aim(false)
		return
	gun.set_aim(on)


## Pull the trigger. True when a round went out.
func fire() -> bool:
	if armory != null and armory.equipped == Ep2ArmoryState.PICK:
		if _pick_swing > 0.001:
			# late in the recovery the press is remembered and the next cut follows straight on (see PICK_BUFFER_FROM)
			if 1.0 - _pick_swing / PICK_SWING_TIME >= PICK_BUFFER_FROM:
				_pick_buffered = true
			return false
		_start_pick_swing()
		return true
	if armory != null and not armory.ready():
		return false
	return gun.trigger() == Ep2Winchester.Shot.OK


## R: load shells one at a time. True when a reload started.
func reload() -> bool:
	if armory != null and armory.equipped == Ep2ArmoryState.PICK:
		return false
	if armory != null and not armory.ready():
		return false
	return gun.start_reload()


func is_ads() -> bool:
	return gun.ads > 0.5


## 0..1: how far up the telescopic sight is (0 for a gun without one). Ep2FpsHud draws the lens at this strength.
func scope_k() -> float:
	if rifle == null or not is_instance_valid(rifle) or not rifle.get_meta("scoped", false):
		return 0.0
	return clampf((gun.ads - SCOPE_FADE_FROM) / (SCOPE_FULL_AT - SCOPE_FADE_FROM), 0.0, 1.0)


## Advance everything one physics step. `moving` / `sprinting` / `walk_phase` come from the host's movement.
func step(delta: float, moving: bool, sprinting: bool, walk_phase: float) -> void:
	_anim_t += delta
	if _active_id == Ep2ArmoryState.REM and rifle != null:
		var trigger_anim: AnimationPlayer = rifle.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if trigger_anim != null:
			trigger_anim.advance(delta)
	_update_key_light()
	gun.sprinting = sprinting
	if armory != null:
		armory.step(delta)
	else:
		gun.step(delta)
	if armory != null and armory.equipped == Ep2ArmoryState.PICK:
		_step_pickaxe(delta, moving, walk_phase)
		return
	if gun is Ep2Bow and rifle != null:
		var bow := gun as Ep2Bow
		if rifle.has_meta("fb"):
			Ep2BowView.animate_founder(rifle, bow)
		else:
			Ep2BowView.update(rifle, bow.draw_amount(), bow.rounds > 0 and bow.release_time <= 0.0)
		_tick_bow_sound(bow)
	_tick_lever(delta)
	_recoil = maxf(0.0, _recoil - delta * 6.0)
	cam_kick = lerpf(cam_kick, 0.0, 1.0 - exp(-delta / 0.14))
	_flash_t = maxf(0.0, _flash_t - delta)
	if _muzzle_flash != null and is_instance_valid(_muzzle_flash):
		_muzzle_flash.visible = _flash_t > 0.0
		_muzzle_flash.scale = Vector3.ONE * (0.7 + 0.8 * (_flash_t / 0.06))
	if _flash_light != null:
		_flash_light.light_energy = maxf(0.0, _flash_light.light_energy - delta * 30.0)
	if rifle == null or not is_instance_valid(rifle) or rifle.get_parent() != camera:
		return
	var ads: float = gun.ads
	var ads_k: float = ads * ads * (3.0 - 2.0 * ads)
	_step_low(delta)
	var sprint: float = 1.0 if (sprinting and moving and ads < 0.1) else 0.0
	var pos: Vector3 = (hip_pos + Vector3(rifle.get_meta("hip_offset", Vector3.ZERO))).lerp(VM_LOW_POS, _vm_low).lerp(VM_SPRINT_POS, sprint * (1.0 - _vm_low))
	var rot: Vector3 = Vector3(rifle.get_meta("hip_rotation", VM_HIP_ROT)).lerp(VM_LOW_ROT, _vm_low).lerp(VM_SPRINT_ROT, sprint * (1.0 - _vm_low))
	# aimed: centred with the sight line on the screen centre
	var ads_pos := Vector3(0.0, -(VM_ADS_SIGHT_DROP + _rifle_sight_height() * VM_SCALE), float(rifle.get_meta("ads_depth", VM_ADS_DEPTH)))
	if rifle.has_meta("ads_cam"):
		var ec: Vector3 = rifle.get_meta("ads_cam")
		ads_pos = Vector3(-ec.x * rifle.scale.x, -ec.y * rifle.scale.x - VM_ADS_SIGHT_DROP, ec.z * rifle.scale.x)
	if rifle.has_meta("ads_pos"):
		ads_pos = Vector3(rifle.get_meta("ads_pos"))
	pos += _coat_carry(delta) * (1.0 - sprint) * (1.0 - _vm_low)
	pos = pos.lerp(ads_pos, ads_k)
	rot = rot.lerp(Vector3(rifle.get_meta("ads_rotation", Vector3(0.0, PI, 0.0))), ads_k)
	# breathing + walk bob (both nearly vanish aimed)
	var calm: float = lerpf(1.0, 0.18, ads_k)
	pos += Vector3(sin(_anim_t * 1.3) * 0.0035, sin(_anim_t * 1.9) * 0.004, 0.0) * calm
	if moving:
		pos += Vector3(sin(walk_phase) * 0.011, -absf(sin(walk_phase)) * 0.013, 0.0) * calm
	var lag_target := Vector2(clampf(-_look_delta.x * 0.00045, -0.05, 0.05), clampf(_look_delta.y * 0.00045, -0.05, 0.05))
	_look_delta = Vector2.ZERO
	_vm_lag = _vm_lag.lerp(lag_target, 1.0 - exp(-delta * 12.0))
	pos += Vector3(_vm_lag.x, _vm_lag.y, 0.0) * calm
	rot.y += _vm_lag.x * 1.6
	var rot_hold: Vector3 = rot          # the hold before the kick / lever / reload turns
	# hit: the weapon is knocked down and twisted away from the blow, about the same forearm pivot as the kick (it stays in his hands)
	pos += hit_offset
	rot += hit_twist
	# recoil: the rifle jumps back and its muzzle lifts, then settles
	if rifle.has_meta("push"):
		pos += Vector3(0.0, 0.0, -float(rifle.get_meta("push")))          # the bow arm: locking out under the draw, jumping forward at the loose
	pos += Vector3(0.0, 0.016, 0.085) * _recoil * lerpf(1.0, 0.55, ads_k)
	rot.x += 0.12 * _recoil * lerpf(1.0, 0.6, ads_k)
	# the lever cycle: after each shot the rifle dips and rolls as the lever is racked
	var cp: float = gun.cycle_progress()
	if cp < 1.0 and _active_id == Ep2ArmoryState.WIN:
		var k: float = sin(cp * PI)
		rot.z += 0.34 * k
		rot.x -= 0.2 * k
		pos.y -= 0.025 * k
	# the shell-by-shell reload: the rifle tilts to show the loading gate and taps once per shell
	if gun.reloading:
		var tap: float = absf(sin(_anim_t * PI / gun.reload_interval))
		rot.z += float(rifle.get_meta("reload_roll", -0.55))
		rot.x += 0.28
		pos += Vector3(-0.05, -0.05 - 0.02 * tap, 0.04)
	var piv: Vector3 = Vector3(rifle.get_meta("arm_pivot", Vector3.ZERO)) * rifle.scale.x
	pos += Basis.from_euler(rot_hold) * piv - Basis.from_euler(rot) * piv
	rifle.position = pos
	rifle.rotation = rot
	if rifle.has_meta("fb"):
		Ep2BowView.solve_arms(rifle)                                   # H11: both arms from the bow's hands to his shoulders, this frame
	if rifle.get_meta("scoped", false):
		set_shown(_shown)


const BOW_CREAK := "ep2_bow_creak.mp3"                  # 0.88 s: pitched to the draw's length so the creak ends as the string reaches full draw
var _creak: AudioStreamPlayer = null
var _was_drawing: bool = false


## The draw creaks (paired to the draw's length, stopped if the draw is cancelled by a switch or a sprint); the loose is `_on_fired`.
func _tick_bow_sound(bow: Ep2Bow) -> void:
	if bow.drawing and not _was_drawing:
		if _creak == null:
			_creak = AudioStreamPlayer.new()
			_creak.name = "BowCreak"
			_creak.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
			_creak.volume_db = -3.0
			if ResourceLoader.exists(SOUND_DIR + BOW_CREAK):
				_creak.stream = load(SOUND_DIR + BOW_CREAK) as AudioStream
			add_child(_creak)
		if _creak.stream != null:
			_creak.pitch_scale = 0.88 / Ep2Bow.DRAW_TIME
			_creak.play()
	elif _was_drawing and not bow.drawing and bow.release_time <= 0.0 and _creak != null:
		_creak.stop()                                    # cancelled: no creak without a draw
	_was_drawing = bow.drawing


func _ensure_founder_bow() -> void:
	var view: Node3D = _weapon_views.get(Ep2ArmoryState.BOW)
	if view == null or view.has_meta("fb") or not Ep2BowView.has_founder() or camera == null:
		return
	var fresh: Node3D = Ep2BowView.make(true)
	if not fresh.has_meta("fb"):
		fresh.free()
		return
	var was_active: bool = rifle == view
	camera.remove_child(view)
	view.queue_free()
	camera.add_child(fresh)
	fresh.scale = Vector3.ONE * VM_SCALE * float(fresh.get_meta("vm_scale", 1.0))
	fresh.visible = false
	_weapon_views[Ep2ArmoryState.BOW] = fresh
	if was_active:
		rifle = fresh
	_apply_world_shadows_to(fresh)
	_dim_view(fresh)


# --- shot reactions ---------------------------------------------------------------------------------------------------

func _on_fired() -> void:
	if gun is Ep2Bow:
		_recoil = 0.35
		cam_kick += gun.kick_rad()
		_sfx("ep2_bow_loose")
		fired.emit()
		return
	if _active_id == Ep2ArmoryState.REM:
		var anim: AnimationPlayer = rifle.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim != null:
			for clip in anim.get_animation_list():
				if "TriggerSqueeze" in clip:
					anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
					anim.play(clip)
	# the new stock scales the jump to its kick: a coach-gun barrel shoves, a submachine-gun round only shivers the view
	_recoil = clampf(gun.kick_deg / Ep2Winchester.KICK_DEG, 0.35, 1.6) if Ep2ArmoryGunView.has_view(_active_id) else 1.0
	_flash_t = 0.06
	cam_kick += gun.kick_rad()
	if _flash_light != null:
		_flash_light.light_energy = 4.0
	_play_shot()
	fired.emit()


func _on_dry_fired() -> void:
	_sfx("ep2_revolver_empty" if _active_id == Ep2ArmoryState.REM else "ep2_winchester_dry")
	dry_fired.emit()


func _on_shell_loaded(_n: int) -> void:
	_sfx("ep2_revolver_reload" if _active_id == Ep2ArmoryState.REM else "ep2_winchester_shell_load")


func _sfx(sound_name: String) -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.play_sfx(sound_name)


func _build_audio() -> void:
	if not _players.is_empty():
		return
	var bus: String = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	for i in SHOTS.size():
		var p := AudioStreamPlayer.new()
		p.name = "ShotPlayer%d" % i
		p.bus = bus
		p.volume_db = SHOT_DB
		var path: String = SOUND_DIR + str(SHOTS[i])
		if ResourceLoader.exists(path):
			p.stream = load(path) as AudioStream
		add_child(p)
		_players.append(p)
	_report_pools[Ep2ArmoryState.WIN] = _players
	_lever_player = AudioStreamPlayer.new()
	_lever_player.name = "LeverPlayer"
	_lever_player.bus = bus
	_lever_player.volume_db = LEVER_DB
	if ResourceLoader.exists(SOUND_DIR + LEVER):
		_lever_player.stream = load(SOUND_DIR + LEVER) as AudioStream
	add_child(_lever_player)


func _play_shot() -> void:
	_build_audio()
	var p: AudioStreamPlayer = _players[_next_player % _players.size()]
	_next_player += 1
	if p.stream != null:
		p.pitch_scale = randf_range(0.96, 1.03)
		p.play()
		shots_played += 1
	_lever_due = LEVER_DELAY if _active_id == Ep2ArmoryState.WIN else -1.0      # only the Winchester has a lever to rack


## Racks the lever LEVER_DELAY after the shot (driven by step(), so a headless test sees it too).
func _tick_lever(delta: float) -> void:
	if _lever_due < 0.0:
		return
	_lever_due -= delta
	if _lever_due <= 0.0:
		_lever_due = -1.0
		if _lever_player != null and _lever_player.stream != null:
			_lever_player.play()
			levers_played += 1


# --- the muzzle flash + the sight height ------------------------------------------------------------------------------------

func _blob() -> GradientTexture2D:
	if _soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = g
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(1.0, 0.5)
		_soft_tex.width = 64
		_soft_tex.height = 64
	return _soft_tex


func _build_muzzle_flash() -> void:
	if _muzzle_flash != null and is_instance_valid(_muzzle_flash):
		return
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.75, 0.35, 1.0)
	m.albedo_texture = _blob()
	m.no_depth_test = true
	q.material = m
	_muzzle_flash = MeshInstance3D.new()
	_muzzle_flash.name = "MuzzleFlash"             # Ep2ViewHands.attach keeps meshes named Muzzle* visible-capable
	_muzzle_flash.mesh = q
	_muzzle_flash.position = Vector3(0.0, 0.03, 0.66)
	_muzzle_flash.visible = false
	rifle.add_child(_muzzle_flash)


## Height of the rifle's highest point (the sights) in its own frame, measured from its meshes once.
func _rifle_sight_height() -> float:
	if _sight_h > 0.0:
		return _sight_h
	var top: float = 0.0
	if rifle != null and is_instance_valid(rifle) and rifle.is_inside_tree():
		var inv: Transform3D = rifle.global_transform.affine_inverse()
		var hands: Node = rifle.get_node_or_null("Hands")
		for mi in rifle.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m == _muzzle_flash or m.mesh == null or (hands != null and hands.is_ancestor_of(m)):
				continue
			var bb: AABB = (inv * m.global_transform) * m.get_aabb()
			top = maxf(top, bb.end.y)
	_sight_h = clampf(top, 0.03, 0.2) if top > 0.0 else 0.06
	return _sight_h


func bind_armory(state: Ep2ArmoryState) -> void:
	if armory != null and armory.changed.is_connected(_sync_weapon):
		armory.changed.disconnect(_sync_weapon)
	_disconnect_active_gun()
	armory = state
	gun = state.active_gun()
	_connect_active_gun()
	state.changed.connect(_sync_weapon)
	_sync_weapon()


func _connect_active_gun() -> void:
	for pair in [[gun.fired, _on_fired], [gun.dry_fired, _on_dry_fired], [gun.shell_loaded, _on_shell_loaded],
		[gun.reload_finished, _reload_done], [gun.blocked, _blocked]]:
		if not pair[0].is_connected(pair[1]):
			pair[0].connect(pair[1])


func _disconnect_active_gun() -> void:
	for pair in [[gun.fired, _on_fired], [gun.dry_fired, _on_dry_fired], [gun.shell_loaded, _on_shell_loaded],
		[gun.reload_finished, _reload_done], [gun.blocked, _blocked]]:
		if pair[0].is_connected(pair[1]):
			pair[0].disconnect(pair[1])


func _reload_done() -> void:
	reload_finished.emit()


func _blocked(reason: String) -> void:
	blocked.emit(reason)


func _sync_weapon() -> void:
	if armory == null:
		return
	var selected: Ep2Winchester = armory.active_gun()
	if gun != selected:
		_disconnect_active_gun()
		gun = selected
		_connect_active_gun()
	if camera == null or _weapon_views.is_empty():
		return
	if armory.equipped == Ep2ArmoryState.BOW:
		_ensure_founder_bow()
	if armory.equipped == Ep2ArmoryState.PICK:
		_ensure_held_pick()
	_ensure_armory_gun(armory.equipped)
	if _active_id != armory.equipped:
		for view in _weapon_views.values():
			(view as Node3D).visible = false
		_active_id = armory.equipped
		rifle = _weapon_views[_active_id]
		rifle.position = hip_pos + Vector3(rifle.get_meta("hip_offset", Vector3.ZERO))
		rifle.rotation = rifle.get_meta("hip_rotation", VM_HIP_ROT)  # correct carry even if rendering precedes the next physics tick
		if _active_id == Ep2ArmoryState.PICK:
			_muzzle_flash = null
			_recoil = 0.0
			_flash_t = 0.0
			_lever_due = -1.0
			_sight_h = 0.06
		else:
			_muzzle_flash = rifle.get_node_or_null("MuzzleFlash")
			if _muzzle_flash == null:
				_build_muzzle_flash()
				_muzzle_flash.position = Vector3(rifle.get_meta("muzzle", Vector3(0, 0.038, 0.35)))
			_muzzle_flash.visible = false
			_recoil = 0.0
			_flash_t = 0.0
			_lever_due = -1.0
			_sight_h = 0.0
			# Separate pools keep the outgoing report playing through a swap.
			if not _report_pools.has(_active_id):
				var pool: Array[AudioStreamPlayer] = []
				var names: Array = rifle.get_meta("shot_sounds", [])
				# a submachine gun fires faster than one report lasts: more voices so a burst never cuts itself off
				var voices: int = 6 if gun.automatic else 3
				for i in voices:
					var player := AudioStreamPlayer.new()
					player.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
					player.volume_db = SHOT_DB - (5.0 if gun.automatic else 0.0)
					var sound: String = (str(names[i % names.size()]) if not names.is_empty() else "ep2_revolver_blast_%d" % (i % 3 + 1)) + ".wav"
					if ResourceLoader.exists(SOUND_DIR + sound):
						player.stream = load(SOUND_DIR + sound)
					add_child(player)
					pool.append(player)
				_report_pools[_active_id] = pool
			_players = _report_pools[_active_id]
		if _key_light != null:
			set_own_light(_key_max)
	_free_left_hand()
	set_shown(_shown)


## Build the pickaxe view. The supplied CAD model wins when present; otherwise
## a tapered hickory handle and a curved, triangulated iron pick are generated.
func _make_pickaxe_view() -> Node3D:
	var root := Node3D.new()
	root.name = "PickaxeViewmodel"
	var held: PackedScene = load(PICK_HELD_MODEL) as PackedScene if Ep2Extras.has(PICK_HELD_MODEL) else null
	if held != null:
		var hand: Node3D = held.instantiate() as Node3D
		hand.name = "PickaxeHeld"
		# turn the model about its fist: the handle along PICK_HELD_UP, the head's plane fore and aft, and of the two ways round the one that
		# sends the forearm back toward the camera
		var h0: Vector3 = PICK_HANDLE.normalized()
		var n0: Vector3 = (Vector3.BACK - h0 * Vector3.BACK.dot(h0)).normalized()
		var h1: Vector3 = PICK_HELD_UP.normalized()
		var from_model: Basis = Basis(h0, n0, h0.cross(n0)).inverse()
		var turn := Basis.IDENTITY
		var best: float = -INF
		for side in [PICK_HELD_SIDE, -PICK_HELD_SIDE]:
			var n1: Vector3 = (side - h1 * (side as Vector3).dot(h1)).normalized()
			var candidate: Basis = Basis(h1, n1, h1.cross(n1)) * from_model
			var toward: float = (candidate * PICK_ARM.normalized()).z
			if toward > best:
				best = toward
				turn = candidate
		hand.transform = Transform3D(turn, -(turn * PICK_FIST))
		root.add_child(hand)
		Ep2LilBluntArms.drop_scan_arm(hand)
		var glove: Node3D = _regrip_pick(hand, pick_grip_roll)
		var wrist: Node3D = glove if glove != null else hand
		var carried := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * VM_SCALE * PICK_HELD_SCALE), PICK_HELD_POS) * hand.transform
		if glove != null:
			carried *= Ep2LilBluntArms._in_hand(hand, glove)
		Ep2LilBluntArms.grow_on_scan(wrist, Ep2ArmoryState.PICK, wrist, Transform3D.IDENTITY, carried.affine_inverse() * Vector3.ZERO)
		root.set_meta("held", true)
	elif ResourceLoader.exists(PICKAXE_MODEL):
		var packed: PackedScene = load(PICKAXE_MODEL) as PackedScene
		if packed != null:
			var model: Node3D = packed.instantiate() as Node3D
			if model != null:
				model.name = "PickaxeCAD"
				root.add_child(model)
	else:
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color(0.38, 0.19, 0.075)
		wood.roughness = 0.72
		var iron := StandardMaterial3D.new()
		iron.albedo_color = Color(0.20, 0.22, 0.23)
		iron.metallic = 0.82
		iron.roughness = 0.38
		iron.cull_mode = BaseMaterial3D.CULL_DISABLED
		_pick_cylinder(root, 0.018, 0.024, 0.90, Vector3(0.0, -0.03, 0.0), wood)
		_pick_cylinder(root, 0.041, 0.041, 0.115, Vector3(0.0, 0.36, 0.0), iron)
		for y in [-0.38, 0.08, 0.29]:
			_pick_cylinder(root, 0.0255, 0.0255, 0.018, Vector3(0.0, float(y), 0.0), iron)
		var head := MeshInstance3D.new()
		head.name = "CurvedIronPick"
		head.mesh = _pick_head_mesh()
		head.material_override = iron
		root.add_child(head)
	if _pick_audio == null:
		_pick_audio = AudioStreamPlayer.new()
		_pick_audio.name = "PickaxeSwing"
		_pick_audio.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		_pick_audio.volume_db = -3.0
		if ResourceLoader.exists(PICKAXE_SWING):
			_pick_audio.stream = load(PICKAXE_SWING) as AudioStream
		add_child(_pick_audio)
	return root


func _ensure_held_pick() -> void:
	var view: Node3D = _weapon_views.get(Ep2ArmoryState.PICK)
	if view == null or view.has_meta("held") or camera == null or not Ep2Extras.has(PICK_HELD_MODEL):
		return
	var fresh: Node3D = _make_pickaxe_view()
	if not fresh.has_meta("held"):
		fresh.free()
		return
	var was_active: bool = rifle == view
	camera.remove_child(view)
	view.queue_free()
	camera.add_child(fresh)
	fresh.scale = Vector3.ONE * VM_SCALE
	fresh.visible = false
	_weapon_views[Ep2ArmoryState.PICK] = fresh
	if was_active:
		rifle = fresh
		rifle.visible = _shown
	_apply_world_shadows_to(fresh)
	_dim_view(fresh)


## Split the held model's single mesh into glove (+ forearm) and pick, and roll only the glove about the handle's centre line by `roll`.
## Returns the glove node (his forearm hangs on it), or null when the model is not the expected single-surface mesh (then nothing changes).
func _regrip_pick(hand: Node3D, roll: float) -> Node3D:
	var found: Array = hand.find_children("*", "MeshInstance3D", true, false)
	if found.size() != 1:
		return null
	var mi: MeshInstance3D = found[0]
	if mi.mesh == null or mi.mesh.get_surface_count() != 1:
		return null
	var arrays: Array = mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if index.is_empty():
		return null
	var axis: Vector3 = PICK_AXIS_DIR.normalized()
	var glove_idx := PackedInt32Array()
	var pick_idx := PackedInt32Array()
	for t in range(0, index.size() - 2, 3):
		var centre: Vector3 = (verts[index[t]] + verts[index[t + 1]] + verts[index[t + 2]]) / 3.0
		if (centre - PICK_AXIS_AT).dot(axis) < PICK_GLOVE_BELOW:
			glove_idx.append_array([index[t], index[t + 1], index[t + 2]])
		else:
			pick_idx.append_array([index[t], index[t + 1], index[t + 2]])
	if glove_idx.is_empty() or pick_idx.is_empty():
		return null
	var mat: Material = mi.get_active_material(0)
	var parts: Array[ArrayMesh] = []
	for idx in [pick_idx, glove_idx]:
		var part_arrays: Array = arrays.duplicate()
		part_arrays[Mesh.ARRAY_INDEX] = idx
		var part := ArrayMesh.new()
		part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part_arrays)
		part.surface_set_material(0, mat)
		parts.append(part)
	mi.mesh = parts[0]
	var glove := MeshInstance3D.new()
	glove.name = "PickGlove"
	glove.mesh = parts[1]
	var spin := Basis(axis, roll)
	glove.transform = mi.transform * Transform3D(spin, PICK_AXIS_AT - spin * PICK_AXIS_AT)
	mi.get_parent().add_child(glove)
	return glove


func _pick_cylinder(parent: Node3D, top: float, bottom: float, height: float, at: Vector3, mat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 12
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = at
	parent.add_child(instance)


func _pick_head_mesh() -> ArrayMesh:
	var rings: Array = []
	for i in 10:
		var t: float = -1.0 + float(i) / 4.5
		var centre := Vector3(t * 0.34, 0.38 - 0.17 * pow(absf(t), 1.6), 0.0)
		var radius: float = 0.005 + 0.028 * (1.0 - absf(t))
		var ring: Array = []
		for j in 6:
			var a: float = TAU * float(j) / 6.0
			ring.append(centre + Vector3(0.0, cos(a) * radius, sin(a) * radius * 0.62))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		for j in 6:
			var k: int = (j + 1) % 6
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i + 1][j]
			var c: Vector3 = rings[i + 1][k]
			var d: Vector3 = rings[i][k]
			_pick_triangle(st, a, b, d)
			_pick_triangle(st, b, c, d)
	return st.commit()


func _pick_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	st.set_normal(normal)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


## The pick's forgiving aim: (yaw, pitch) offsets in radians, crosshair first, then a ring of Ep2ArmoryState.PICK_AIM_SLACK_DEG round it.
static func melee_fan() -> Array[Vector2]:
	var r: float = deg_to_rad(Ep2ArmoryState.PICK_AIM_SLACK_DEG)
	var out: Array[Vector2] = [Vector2.ZERO]
	for k in 8:
		var a: float = TAU * float(k) / 8.0
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


## The chop angle over the swing's 0..1: a quick cock up and back (0 .. 0.24), an ACCELERATING cut high to low that crosses the
## crosshair exactly as the hit is tested (PICK_LAND_AT), a short follow-through, then a calmer recovery to the carry. Continuous at every seam.
static func pick_chop_angle(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	if u < 0.24:
		return PICK_CHOP_HIGH * sin(u / 0.24 * PI * 0.5)
	if u < PICK_LAND_AT:
		var k: float = (u - 0.24) / (PICK_LAND_AT - 0.24)
		return lerpf(PICK_CHOP_HIGH, -PICK_CHOP_LOW, k * k)
	# a short follow-through past the hit, then back to the carry
	if u < PICK_LAND_AT + 0.10:
		return -PICK_CHOP_LOW - 0.35 * sin((u - PICK_LAND_AT) / 0.10 * PI * 0.5)
	return lerpf(-PICK_CHOP_LOW - 0.35, 0.0, smoothstep(0.0, 1.0, (u - PICK_LAND_AT - 0.10) / (0.90 - PICK_LAND_AT)))


## Throw the next cut of the combo (or the overhead again once the combo window has passed).
func pick_recovery() -> float:
	return clampf(1.0 - _pick_swing / PICK_SWING_TIME, 0.0, 1.0)


func _start_pick_swing() -> void:
	pick_combo = (pick_combo + 1) % PICK_SWINGS.size() if pickaxe_swings > 0 and _pick_idle <= PICK_COMBO_WINDOW else 0
	_pick_swing = PICK_SWING_TIME
	_pick_land_due = true
	_pick_buffered = false
	_pick_idle = 0.0
	pickaxe_swings += 1
	if rifle != null and is_instance_valid(rifle):
		_pick_from = rifle.transform
		_pick_blend = PICK_BLEND
	if _pick_audio != null and _pick_audio.stream != null:
		_pick_audio.pitch_scale = float(PICK_SWINGS[pick_combo]["pitch"]) * randf_range(0.97, 1.03)
		_pick_audio.play()
	pickaxe_swung.emit()


## The held pick's turn about the elbow for cut `kind` at `u` (0..1 through the swing): the chop laid over onto that cut's plane. The lay
## rises with the wind-up and is gone again by the end of the recovery, so every cut starts from and settles back to the carry.
static func pick_swing_angle(kind: int, u: float) -> float:
	var sw: Dictionary = PICK_SWINGS[posmod(kind, PICK_SWINGS.size())]
	u = clampf(u, 0.0, 1.0)
	return pick_chop_angle(u) * float(sw["amp"]) + float(sw["bias"]) * smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.66, 0.97, u))


static func pick_swing_basis(kind: int, u: float) -> Basis:
	var sw: Dictionary = PICK_SWINGS[posmod(kind, PICK_SWINGS.size())]
	u = clampf(u, 0.0, 1.0)
	var env: float = smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.66, 0.97, u))
	var lay: float = float(sw["lay"]) * env
	var a: float = pick_swing_angle(kind, u)
	var down: float = clampf(-a / PICK_CHOP_LOW, 0.0, 1.0)
	var up: float = clampf(a / PICK_CHOP_HIGH, 0.0, 1.0)
	# the wrist turns the head into the cut on the way down and lets it trail on the wind-up
	return Basis(Vector3.FORWARD, lay) * Basis(Vector3.RIGHT, a) * Basis(Vector3.UP, 0.22 * down - 0.10 * up)


## The way the head is travelling as cut `kind` lands: x to his right, y up, length 1.
static func swing_way(kind: int) -> Vector2:
	var lay: float = float(PICK_SWINGS[posmod(kind, PICK_SWINGS.size())]["lay"])
	return Vector2(-sin(lay), -cos(lay))


func _step_pickaxe(delta: float, moving: bool, walk_phase: float) -> void:
	var was_swinging: bool = _pick_swing > 0.0
	_pick_swing = maxf(0.0, _pick_swing - delta)
	if was_swinging and _pick_swing <= 0.0 and _pick_buffered:
		_start_pick_swing()
	elif _pick_swing <= 0.0:
		_pick_idle += delta
	_pick_blend = maxf(0.0, _pick_blend - delta)
	if _pick_land_due and _pick_swing <= PICK_SWING_TIME * (1.0 - PICK_LAND_AT):
		_pick_land_due = false
		cam_kick += PICK_LAND_DIP * float(PICK_SWINGS[pick_combo]["amp"])
		pickaxe_landed.emit()
	_recoil = 0.0
	_flash_t = 0.0
	cam_kick = lerpf(cam_kick, 0.0, 1.0 - exp(-delta / 0.14))
	if rifle == null or not is_instance_valid(rifle):
		return
	_step_low(delta)
	var swing: float = 0.0
	var chop_angle: float = 0.0
	if _pick_swing > 0.0:
		swing = sin((1.0 - _pick_swing / PICK_SWING_TIME) * PI)
		chop_angle = pick_chop_angle(1.0 - _pick_swing / PICK_SWING_TIME)
	var held: bool = rifle.has_meta("held")
	var pos: Vector3 = (PICK_HELD_POS if held else PICK_HOME_POS) + Vector3(0.0, sin(_anim_t * 1.8) * 0.004, 0.0)
	pos.y -= PICK_LOW_DROP * _vm_low
	if held:
		pos += _coat_carry(delta) * (1.0 - _vm_low)
	if moving:
		pos += Vector3(sin(walk_phase) * 0.009, -absf(sin(walk_phase)) * 0.011, 0.0)
	var rot: Vector3 = Vector3.ZERO if held else PICK_HOME_ROT
	if held:
		var u: float = 1.0 - _pick_swing / PICK_SWING_TIME if _pick_swing > 0.0 else 1.0
		var sw: Dictionary = PICK_SWINGS[pick_combo]
		var a: float = pick_swing_angle(pick_combo, u)
		var up: float = clampf(a / PICK_CHOP_HIGH, 0.0, 1.0)
		# the fist travels on across the frame through the follow-through, not only to the hit
		var across: float = clampf(-a / (PICK_CHOP_LOW + 0.35), 0.0, 1.0)
		var chop: Basis = pick_swing_basis(pick_combo, u)
		# the forearm turns about the elbow with the chop and only a third of the lay (a flat cut lifts the elbow, it does not throw the
		# fist out of the frame); the rest of the lay is the wrist, so the head and handle still lie fully in the cut's plane
		var lay_arm: float = float(sw["lay"]) * 0.35 * smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.66, 0.97, u))
		var elbow: Vector3 = pos + PICK_ELBOW
		pos = elbow + (Basis(Vector3.FORWARD, lay_arm) * Basis(Vector3.RIGHT, a)) * (pos - elbow) \
			+ (sw["from"] as Vector3) * up + (sw["to"] as Vector3) * across
		var xf := Transform3D(chop.scaled(Vector3.ONE * VM_SCALE * PICK_HELD_SCALE), pos)
		if _pick_blend > 0.0:
			var k: float = 1.0 - _pick_blend / PICK_BLEND
			xf = Transform3D(_pick_from.basis.orthonormalized().slerp(chop, k).scaled(Vector3.ONE * VM_SCALE * PICK_HELD_SCALE),
				_pick_from.origin.lerp(pos, k))
		rifle.transform = xf
		return
	else:
		pos += Vector3(-0.035, -0.025, -0.15) * swing
		rot += Vector3(-0.95, 0.12, 0.32) * swing
	rifle.position = pos
	rifle.rotation = rot


func _enter_tree() -> void:
	# Seamless room activation moves an already-built view out of its preview viewport.
	_connect_active_gun()
	if armory != null:
		if not armory.changed.is_connected(_sync_weapon):
			armory.changed.connect(_sync_weapon)
		_sync_weapon()


func _exit_tree() -> void:
	_disconnect_active_gun()
	if armory != null and armory.changed.is_connected(_sync_weapon):
		armory.changed.disconnect(_sync_weapon)


## The coat's carry for the weapon in his hands, eased in after he has put it on.
func _coat_carry(delta: float) -> Vector3:
	_coat_k = move_toward(_coat_k, 1.0 if Ep2GoldCoat.worn and not one_handed else 0.0, delta * 2.0)
	return Vector3(COAT_CARRY.get(_active_id, Vector3.ZERO)) * smoothstep(0.0, 1.0, _coat_k)
