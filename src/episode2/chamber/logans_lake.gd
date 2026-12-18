class_name LogansLakeChamber
extends Ep2Interlude
## Founder lock 2026-10-18: investigate / stage depth, player investigates; Logan may fish as background lake life.
## The surface route continues here after Rich & Utah's gear. No currency writes or rewards.
signal shipment_staged

enum Beat { ARRIVE, INVESTIGATE, STAGE, HANDOFF, OVERLOOK, ROAD }
const LOGAN := "res://src/episode2/extras/lake/logan.glb"
const DOCK := "res://src/episode2/assets/lake/staging_dock.glb"
const SPAWN := Vector3(-8, 0, -13)
const LOGAN_MARK := Vector3(-3.4, 0, 8)
const ARRIVAL_SIGN := Vector3(-12, 0, -4) # opposite the water; leave the rider-to-Logan sightline open
const STAGING_MARK := Vector3(-4.5, 0, 17)
const CARGO_LOAD := Vector3(-2.18, 0.58, 17.15)
const CARGO_RAMP_TOP := Vector3(-1.35, 0.58, 17.15)
const CARGO_RAMP_END := Vector3(3.65, -0.42, 17.15)
const CARGO_WATER := Vector3(5.4, -0.23, 17.15)
const CARGO_START_Z := 57.0
const CARGO_END_Z := 76.0
const CARGO_SPLASH_X := 2.70
const CARGO_HANDOFF_LINE := "LOGAN: Cargo checked. The depth holds. Follow the outflow to the high ground—the day-88 shipment leaves from here."   # = his recorded take logan_handoff (F2)
const OVERLOOK := Vector3(-8, 6, 61)
## The talk at the shore (FIX THE SHIT 3, H5, founder 2026-12-12: "Why isnt Lil Blunt saying anything to Logan. The ideas around Liquidity
## providing should be inferred with the conversation."). A real two-way talk, both voiced: Lil Blunt asks and reacts in his own easy voice,
## Logan answers in his own terms (deep still water, pouring his coins in, a fee off every trade, never emptying the lake), and the word
## "liquidity" is said once, in the last line, after the player has already worked the idea out. Was three Logan-only lecture lines.
const LINES := [
	"LIL BLUNT: Hey, you must be Logan. Real quiet spot you got here.",
	"LOGAN: Quiet on top. Folks trade across this water all day long. It only works because it's deep.",
	"LIL BLUNT: Deep? Who fills it?",
	"LOGAN: Fellas like me. We pour our own coins in and leave 'em sitting, so whoever rides up always has something to trade against.",
	"LIL BLUNT: Whoa. You just leave your coins in the water? What's in it for you?",
	"LOGAN: A little fee off every trade that crosses it. Every single one. Busier the town, the more it pays.",
	"LIL BLUNT: Nice. And the deeper it is, the calmer it stays, huh?",
	"LOGAN: That's it. Drop a big trade in a puddle and you make a wave. In a deep, still lake it barely leaves a ripple.",
	"LIL BLUNT: So the one rule is... never empty the lake.",
	"LOGAN: Never. Keep it deep and it keeps paying. That's all liquidity is, kid. Now go check the cargo at that staging marker.",
]
## Logan starts talking when he sees Lil Blunt come down to the shore - [E] is no longer how you meet him (founder 2026-11-15).
const GREET_R := 6.5
var _logan: Ep2TownFolk
var _cargo: Node3D
var _cargo_hands: Node3D           # Ep2PushArms while his hands are on (or coming off) the crate
var _cargo_push_back: float = 0.75
var _cargo_wake: MeshInstance3D
var _cargo_splash: CPUParticles3D
var _line: int = 0
var _talk_t: float = 0.0
var _gesture_t: float = 0.0
var _staged: bool = false
var _sharps_told: bool = false                     # the overlook has told him the ridge needs the Sharps (once per climb)
var _dialogue: Label
var _dialogue_panel: PanelContainer
var _marker_label: TextMesh
var _stage_calls: int = 0
var _landscape := Ep2LakeLandscape.new()
var _skiff: Ep2LoganSkiff
## THE HUGE FISH (founder 2026-11-28): once per visit, when Lil Blunt has Logan fishing in clear view, an absurd fish jumps his skiff.
## Flavour only - the player never fishes, catches or carries a fish.
const FISH_GAG_RANGE := 42.0                       # metres from the eye to the boat: close enough to read the gag
const FISH_GAG_CONE := 0.86                        # cos of the half-angle (about 30 deg) the boat must sit inside the view
const FISH_GAG_LOOK := 0.6                         # seconds of steady view before it jumps (the camera has settled, not a wiggle)
var _fish_gag: Ep2LakeFishGag
var _fish_gag_seen: float = 0.0
var fish_gag_fired: bool = false                   # one-shot per visit; _on_setup re-arms it
var _cabin := Ep2LoganCabin.new()
## DUDE'S HORSE AT THE LAKE (founder 2026-11-01: "the horse needs to go to the lake and drink this whole time while Lil Blunt speaks
## with Logan ... Lil Blunt would be able to actually mount back on the horse ... as the horse just disappears at this point").
## The trail room that carried the horse is parked off screen when the lake takes over, so the lake keeps its own horse: it walks from
## where he dismounted to the water's edge, drinks through the whole of Logan's talk and after, and stays a mountable actor (E).
## It is a child of the room, not of `_visuals`, so the trail's horizon preview never shows a second horse while he is still riding.
const HORSE_MODEL := "res://src/episode2/assets/town/horse.glb"
## Founder 2026-11-29 (B8, image14): "The horse needs to go in the fucking water to drink!!!" The drink spot is now IN the lake: both forefeet
## stand in the shallows (the drawn bed is flat at y 0 to x ~2.5 and the water is at -0.18, so the forefeet at x 3.9 stand ~15 cm deep),
## the hind feet at the water's edge (x 2.75), the body pitched to the
## bed under them, and the muzzle lowered onto the surface (Ep2HorseDrinkNeck) with rings where hooves and muzzle meet the water.
const HORSE_DRINK := Vector3(3.75, 0, 5.0)
## Hoof stations along the horse's own +Z (horse.glb, rotated to face +Z): forefeet 0.15 m ahead of its origin, hind feet 1.0 m behind.
const HORSE_FORE_Z := 0.15
const HORSE_HIND_Z := -1.0
const HORSE_DRINK_YAW := PI * 0.5                 # facing +X: the water
const LOGAN_DRAW_TIME := 0.55                      # gun up to the shot: too fast to answer, long enough to see the gold
const LOGAN_DOWN_TIME := 1.15
const HORSE_SHOT_LINE := "LOGAN: That horse is shot. It won't drink like that. I've farrier salve for half a Bitcoin - or Dude swaps it for a whole one."
## AFTER DAY-88 (founder brief PROMPT_LAKE_HORSE_REPAIR_AUCTION_ROAD_2026-11-08): Utah has the Shipment, and the session comes back here with
## his horse already at the water. Logan keeps working stock on the far shore, patches a shot horse for half a Bitcoin (Dude's whole-Bitcoin
## swap stays the dear reset, back up the trail), and the signpost by the arrival path sends him on the short ride to the auction.
const LOGAN_SALVE_BTC := 0.5                      # half a Bitcoin; paid through Ep2ArmoryState.pay_half_btc (whole faces + banked change)
const SALVE_REACH := 4.2                          # beside the shot horse or beside Logan
const SALVE_LINE := "LOGAN: Hold him steady. Farrier salve on the cuts, legs are sound... There. He'll carry you to the auction."
const SALVE_SHORT_LINE := "LOGAN: Salve's half a Bitcoin and you're short. Come back with a coin, or walk him up to Dude's."
const AUCTION_SIGN := Vector3(-3.0, 0, -9.0)      # beside the arrival path, clear of Logan's sightline and the trail mouth
const AUCTION_REACH := 3.4
const STOCK_ANGLES := [-0.42, -0.14, 0.12, 0.38]  # radians around the lake centre: the far (east) shore, opposite Logan's landing
const STOCK_CLIPS := ["horse_graze", "horse_stand", "horse_graze", "horse_walk"]
var after_day88: bool = false
var _stock: Array[Node3D] = []
var _auction_sign: Node3D
var _salve_t: float = -1.0
const HORSE_GONE_LINE := "LOGAN: You walked in. They shot your horse out from under you, then. Dude can find you another."
var _logan_draw_t: float = -1.0
var _logan_fired: bool = false
var _horse_line_said: bool = false
const WALK_ON_Z := 63.4                            # the top of the overlook path (the bank clamps him at 64)
const HORSE_WALK := 2.2                           # m/s, a brisk walk to the water (about 9 s from the shore end of the trail)
const HORSE_CLIP_SPEED := 1.9                     # ground m/s of horse_walk at speed_scale 1 (same clip as the trail)
const HORSE_REACH := 8.4                          # how close E mounts him: he drinks in the shallows (x 3.75), the bank path ends at x = -4.1
## F7 (FIX THE SHIT, founder 2026-12-06: "the horse should gently walk to Lil Blunt and let him mount. Not fucking reverse!!!!"). E no
## longer slides the horse backwards out of the shallows (the old HORSE_BACK_SPEED step-back): it turns and walks FORWARD to stand beside
## him, side-on with the stirrup (its left flank) toward him, and he swings up from there.
const HORSE_TURN_RATE := 1.6                      # rad/s: a calm walking turn
const MOUNT_STAND_R := 1.15                       # where the horse stops: this far from him, on the side it came from
const MOUNT_SWING := 0.7                          # seconds for him to swing up once it stands beside him
const MOUNT_COME_MAX := 14.0                      # seconds: a horse that cannot reach him (blocked) lets him up where it stands
## J12 (FIX THE SHIT 4, founder 2026-12-14: "Lil Blunt should whistle when pressing E to mount so that its clear why the horse stops
## drinking"): [E] whistles; a horse with its muzzle in the water hears it and lifts its head out first (the "heed" step), standing,
## before it takes a step toward him. The head comes up at HEED_LIFT_RATE (neck weight per second) and it waits at most HEED_MAX.
const HEED_LIFT_RATE := 2.6
const HEED_MAX := 1.0
const MountWhistle := preload("res://src/episode2/art/ep2_mount_whistle.gd")
const MOUNTED_EYE := 2.18
const HORSE_HEAD_REACH := 1.25                    # m from the horse's origin to its muzzle along its heading (horse.glb, standing)
const HORSE_PERSON_CLEAR := 1.1                   # its muzzle keeps this far from his eye while it walks itself to the water
## H4 (FIX THE SHIT 3, founder 2026-12-12: "Theres a glitch when unmounting the horse and talking with Logan"). Filmed: getting down put him
## 1.2 m to the side in ONE frame (the camera jumped sideways while the eye was still at saddle height), and nothing kept the horse out of
## Logan - ridden up to him while he talks, its head and neck went through him, and the slide-off could land inside him. Now he slides off
## over DISMOUNT_TIME (side step and eye drop as one motion, like the trail's shore dismount) and Logan is solid: a man on foot stops
## LOGAN_CLEAR_FOOT from him, a rider keeps the horse's length (LOGAN_CLEAR_RIDING) off him.
const DISMOUNT_TIME := 0.6
const LOGAN_CLEAR_FOOT := 0.8
const LOGAN_CLEAR_RIDING := 2.4
var _dismount_t: float = -1.0
var _dismount_from: Vector3 = Vector3.ZERO
var _dismount_to: Vector3 = Vector3.ZERO
const MOUNTED_SPEED := 6.0
const SADDLE_HEIGHT := 1.28
var _horse: Node3D
var _horse_anim: AnimationPlayer
const DEAD_ROLL := -1.46                          # this actor's root faces +Z, so its roll is the Z axis
const DEAD_LYING_Y := 0.27
var _horse_state: String = "drink"                # lead -> drink; ridden; graze (left where he dismounted); hurt; gone (came down on the trail); dead (shot here)
var _horse_clip: String = ""
var _horse_sip_t: float = 2.0
var _horse_neck: Ep2HorseDrinkNeck = null
var _ripples: Ep2WaterRipples = null
var _hoof_ripple_t: float = 0.0
var _riding: bool = false
var _mount_t: float = -1.0
## FIX THE SHIT 7 M4 (founder 2026-12-18, "a pause when Lil Blunt mounts his horse again after the river battle"): back from the ridge,
## Logan's Day-88 line holds the auction road's background build (J11), so its heavy steps (100-430 ms each, one per frame) landed on the
## frames right after the line - his walk to the horse, the whistle, the swing up. Getting on is now quiet too: no build step runs from
## [E] until he has sat MOUNT_SETTLE seconds in the saddle (prebuild_quiet).
const MOUNT_SETTLE := 1.5
var _seated_t: float = -1.0
var _mount_from: Vector3 = Vector3.ZERO
var _mount_horse_from: Vector3 = Vector3.ZERO
var _mount_to: Vector3 = Vector3.ZERO
var _mount_phase: String = ""                     # "heed" (it lifts its head at his whistle), "come" (the horse walks to him), then "swing" (he gets up)
var _mount_next: String = ""                      # the phase that follows "heed"
var _mount_dur: float = 0.6
var _foot_speed: float = 3.4

func _init() -> void:
	title_card = "LOGAN'S LAKE"
	viewmodel_exposure = 0.82
	camera_min = Vector3(-150, -3, -150)
	camera_max = Vector3(200, 120, 200)

func _chamber_id() -> String: return "logans_lake"
func _beat_label(b: int) -> String: return Beat.keys()[clampi(b, 0, Beat.size() - 1)]
func _build_steps() -> Array: return [_light, _land, _water, _shore, _vegetation, _people, _build_skiff, _build_cabin, _build_ambience, _build_horse, _build_stock]

func _light() -> void:
	var env := Environment.new()
	_env_node.environment = env
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.48, 0.58)
	sky_mat.sky_horizon_color = Color(0.71, 0.77, 0.76)
	sky_mat.ground_horizon_color = Color(0.42, 0.48, 0.39)
	sky_mat.ground_bottom_color = Color(0.10, 0.14, 0.09)
	sky_mat.sun_angle_max = 4.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.53, 0.65, 0.63)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.60, 0.69, 0.65)
	env.fog_density = 0.0015
	_sun.rotation_degrees = Vector3(-31, -34, 0)
	_sun.light_color = Color(1.0, 0.88, 0.70)
	_sun.light_energy = 1.25
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 90.0

static func path_height(z: float) -> float:
	return Ep2LakeLandform.path_height(z)

static func terrain_height(x: float, z: float) -> float:
	return Ep2LakeLandform.terrain_height(x, z)

func _land() -> void:
	_landscape.build_ground(_visuals)
	Ep2LakeShorePath.build(_visuals)            # New Fixes C6: the shore trail worn into the ground, Logan to the overlook

func _water() -> void:
	_landscape.build_water(_sun)

## A signpost on the ground at (p.x, p.z): the words painted on both faces of its board (Ep2Signpost, founder 2026-11-22 "the words are
## floating in mid air"). The readable side faces the arrival (-Z), as the old label did.
func _sign(words: String, p: Vector3, width: float = 2.6) -> TextMesh:
	var wood: Material = _tex(TIMBER_TEX, Color(0.50, 0.33, 0.18), 0.5)
	var foot := Vector3(p.x, Ep2LakeLandform.drawn_height(p.x, p.z), p.z)
	_signs.append([foot, width])
	return Ep2Signpost.standard(_visuals, words, foot, PI, width, wood, 1.5, 0.7, 1.85)

var _signs: Array = []                   # [foot, width] of every signpost here (boards across the path, facing -z): he walks round them
const SIGN_BEND := 6.0                    # m along the path over which the bank's edge bends round a sign's board
const SIGN_HOLD := 0.5                    # m either side of the board where the edge stands fully clear of it
const SIGN_CLEAR := 0.35                  # his body's half width off the board's end
const PATH_MID_X := -7.8                  # the bank path's middle (its edges: x -11.5 cabin side, -4.1 water side): which edge a board is on

func _shore() -> void:
	var dock: Node3D = (load(DOCK) as PackedScene).instantiate()
	dock.name = "StagingDock"
	dock.position = Vector3(0, 0, 10)
	_visuals.add_child(dock)
	_landscape.register_dock(dock)
	_sign("LOGAN'S LAKE", ARRIVAL_SIGN, 3.2)
	_sign("RIVER OVERLOOK  >", Vector3(-4, path_height(34), 34), 3.3)
	_marker_label = _sign("RICH & UTAH FREIGHT", STAGING_MARK + Vector3(0.35, 0, 1.72), 2.7)
	_sign("DAY-88 RIVER", Vector3(-4.5, path_height(56), 56), 2.9)
	_build_cargo_ramp()
	_build_logan_camp()


## The freight cradle meets the bank path and the timber slipway dips below the waterline.
func _build_cargo_ramp() -> void:
	var timber: Material = _tex(TIMBER_TEX, Color(0.53, 0.34, 0.19), 0.65)
	var rail: Material = _tex(TIMBER_TEX, Color(0.36, 0.22, 0.12), 0.65)
	var ramp := Node3D.new()
	ramp.name = "ShipmentSlipway"
	ramp.position = CARGO_RAMP_TOP
	ramp.rotation.z = atan2(CARGO_RAMP_END.y - CARGO_RAMP_TOP.y, CARGO_RAMP_END.x - CARGO_RAMP_TOP.x)
	_visuals.add_child(ramp)
	var length: float = CARGO_RAMP_TOP.distance_to(CARGO_RAMP_END)
	for i in 16:
		_box(Vector3(length / 16.0 - 0.013, 0.12, 1.70), Vector3((i + 0.5) * length / 16.0, -0.06, 0), timber, ramp)
	for side in [-0.88, 0.88]:
		_box(Vector3(length, 0.14, 0.13), Vector3(length / 2.0, 0.02, side), rail, ramp)
		_box(Vector3(1.8, 0.14, 0.13), CARGO_RAMP_TOP + Vector3(-0.90, 0.02, side), rail)
		for x in [-3.02, -1.48, 0.85, 2.65]:
			var z: float = CARGO_RAMP_TOP.z + side
			var top: float = CARGO_RAMP_TOP.y - 0.20 * maxf(0.0, x - CARGO_RAMP_TOP.x)
			var foot: float = minf(top - 0.12, Ep2LakeLandform.drawn_height(x, z))
			_box(Vector3(0.20, top - foot, 0.20), Vector3(x, (top + foot) / 2.0, z), rail)
	for i in 6:
		_box(Vector3(0.29, 0.13, 1.70), CARGO_RAMP_TOP + Vector3(-1.65 + i * 0.30, -0.065, 0), timber)


## LOGAN'S CAMP, READABLE FROM THE TRAIL (founder 2026-11-01: "we cant anticipate that Logan is in the distance"). A small fire on the
## bank beside his landing, a tall pale smoke column and a lantern post at the dock: all under `_visuals`, so the trail copies them
## onto its horizon while he is still riding and the column says "someone is camped by the water" long before Logan is a figure.
const CAMP := Vector3(-2.3, 0, 13.2)
func _build_logan_camp() -> void:
	var camp := Node3D.new()
	camp.name = "LoganCamp"
	camp.position = CAMP
	_visuals.add_child(camp)
	var stone: Material = _plain(Color(0.36, 0.34, 0.31), 0.95)
	for i in 8:
		var a: float = float(i) / 8.0 * TAU
		_sphere(0.16, Vector3(cos(a) * 0.48, 0.07, sin(a) * 0.48), stone, camp, 0.6)
	var wood: Material = _plain(Color(0.27, 0.17, 0.09), 0.9)
	for i in 3:
		var stick := _cyl(0.05, 0.06, 0.7, Vector3(0, 0.12, 0), wood, camp, 7)
		stick.rotation = Vector3(PI * 0.5 - 0.35, float(i) * TAU / 3.0, 0)
	var embers := _sphere(0.2, Vector3(0, 0.14, 0), _glow(Color(1.0, 0.45, 0.12), 3.0), camp, 0.55)
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fire_light := OmniLight3D.new()
	fire_light.name = "CampFireLight"
	fire_light.light_color = Color(1.0, 0.6, 0.28)
	fire_light.light_energy = 0.9
	fire_light.omni_range = 4.5
	fire_light.position = Vector3(0, 0.5, 0)
	camp.add_child(fire_light)
	var smoke := MeshInstance3D.new()
	smoke.name = "CampSmokeColumn"
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	smoke.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/episode2/art/camp_smoke.gdshader")
	smoke.material_override = mat
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.scale = Vector3(10.0, 34.0, 1.0)            # wide and tall enough to read from 150 m down the trail
	smoke.position = Vector3(0, 17.2, 0)
	camp.add_child(smoke)
	# the landing lantern at the dock's shore end: a warm point where Logan stands
	var post := _box(Vector3(0.1, 2.4, 0.1), Vector3(-0.6, 1.2, 8.4) - CAMP, _plain(Color(0.25, 0.16, 0.08), 0.9), camp)
	post.name = "LandingLanternPost"
	var lamp := _sphere(0.13, Vector3(-0.6, 2.35, 8.4) - CAMP, _glow(Color(1.0, 0.78, 0.42), 4.0), camp)
	lamp.name = "LandingLantern"
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _vegetation() -> void:
	_landscape.build_vegetation(_visuals)

func _people() -> void:
	# Keep the supplied skin intact in the existing streamed pack. A slow download
	# leaves the shore playable and offers retry; never substitute a generic person.
	if _logan != null or not Ep2Extras.has(LOGAN): return
	_logan = Ep2TownFolk.new()
	_logan.name = "Logan"
	_visuals.add_child(_logan)
	_logan.setup(LOGAN, 1.82)
	_logan.clip_blend = 0.18
	_logan.position = LOGAN_MARK
	_logan.face_yaw(PI)
	var ap: AnimationPlayer = _logan.anim_player()
	if ap != null:
		for name in ap.get_animation_list():
			if str(name).to_lower().contains("idle"):
				ap.get_animation(name).loop_mode = Animation.LOOP_LINEAR

func _build_skiff() -> void:
	if _skiff == null and _logan != null and Ep2Extras.has(Ep2LoganSkiff.MODEL):
		_skiff = Ep2LoganSkiff.new()
		_skiff.build(_visuals, _logan, _landscape.water_material)
		_reset_skiff()
	if _fish_gag == null and _skiff != null and _skiff.ready_art:
		_fish_gag = Ep2LakeFishGag.new()
		_skiff.boat.add_child(_fish_gag)

## Moored at the dock for the first visit; already out fishing when he comes back from the ridge after day-88 (never reset to rowing).
func _reset_skiff() -> void:
	if _skiff == null: return
	if after_day88: _skiff.start_fishing_now()
	else: _skiff.reset_routine()

func _build_cabin() -> void:
	_cabin.build(_visuals)

## Hidden rooms do not tick; finish streamed destination art before copying it to the approach.
func prepare_approach() -> void:
	_landscape.refresh_streamed()
	_build_cabin()
	_cabin.refresh_materials()
	_people()
	_build_skiff()

func _on_setup() -> void:
	Ep2DrawMusic.begin_lake(self)
	print("[EP2] Logan lake started")
	_player_pos = handoff.get("lake_player",SPAWN)
	_look_yaw = float(handoff.get("lake_yaw",0.1))
	_look_pitch = float(handoff.get("lake_pitch",0.02))
	_set_ground(0)
	_line = 0
	_talk_t = 0
	_staged = false
	_stage_calls = 0
	_push = Push.NONE
	_hands_k = 0.0
	_slide_t = -1.0
	_handoff_t = -1.0
	release_camera()
	if _cargo != null:
		_cargo.queue_free()
		_cargo = null
	if _cargo_hands != null:
		_cargo_hands.queue_free()
		_cargo_hands = null
	if _cargo_wake != null:
		_cargo_wake.queue_free()
		_cargo_wake = null
	if _cargo_splash != null:
		_cargo_splash.queue_free()
		_cargo_splash = null
	_gesture_t = 0
	Ep2Signpost.retext(_marker_label, "RICH & UTAH FREIGHT")
	if _logan != null: _logan.hold_clip("Idle")
	Ep2Extras.start(self)
	_vm.set_world_shadows(false)
	# the same key on the held gun as on the trail he rides in from (and the town and woods): the gun does not darken at the shore
	_vm.set_own_light(WoodsQuadChamber.VM_KEY_ENERGY, _sun)
	if not _hud.search_requested.is_connected(start_rig):
		_hud.search_requested.connect(start_rig)
	_build_dialogue()
	_foot_speed = walk_speed
	_riding = false
	_mount_t = -1.0
	_dismount_t = -1.0
	eye_height = FPS_EYE_HEIGHT
	# Ridden in: he stops where Lil Blunt slid off (the trail's dismount stepped him 1.3 m to the right) and walks to the water.
	# On foot (UNHORSE on the trail): Dude's horse found the water first and is already drinking - never strand him at the lake.
	var slid_off_at: Vector3 = _player_pos - Vector3(1.3, 0, 0)
	var horse_yaw: float = float(handoff.get("lake_horse_yaw", _look_yaw))   # it keeps the heading it walked in on
	_logan_draw_t = -1.0
	after_day88 = bool(handoff.get("after_day88", false))
	_reset_skiff()
	fish_gag_fired = false
	_fish_gag_seen = 0.0
	_salve_t = -1.0
	if _auction_sign != null:
		_auction_sign.visible = after_day88
	if after_day88:
		# He comes back from Utah's dock and the horse is already at the water: never stranded at the river. Sound, it drinks;
		# shot (even shot down on the ridge), it limped back here and stands for Logan's salve.
		_horse.visible = true
		_place_horse(HORSE_DRINK, HORSE_DRINK_YAW)
		if armory.horse_is_sound():
			_horse_state = "drink"
		else:
			_horse_state = "hurt"
			_set_horse_clip("horse_stand", 0.6)
		_staged = true
		Ep2Signpost.retext(_marker_label, "CARGO CHECKED")
	elif armory.horse_is_down():
		_horse_state = "gone"                       # shot out from under him on the trail: there is no horse at the lake to water or ride
		_horse.visible = false
	elif not armory.horse_is_sound():
		_place_horse(slid_off_at, horse_yaw)        # it carried him here, shot, and stands where he got down: it will not drink, and it cannot be ridden
		_horse_state = "hurt"
		_set_horse_clip("horse_stand", 0.6)
	elif bool(handoff.get("arrived_mounted", false)) and slid_off_at.distance_to(HORSE_DRINK) < 40.0:
		_place_horse(slid_off_at, horse_yaw)
		_horse_state = "lead"
		# mid-stride in the first frame, at the trail's own step (not blended in from the build's grazing pose)
		_set_horse_clip("horse_walk", HORSE_WALK / HORSE_CLIP_SPEED)
		if _horse_anim != null and _horse_anim.has_animation("horse_walk"):
			_horse_anim.play("horse_walk", 0.0)
			_horse_anim.seek(float(handoff.get("horse_anim_pos", 0.0)), true)
	else:
		_place_horse(HORSE_DRINK, HORSE_DRINK_YAW)
		_horse_state = "drink"
	_clear_water()
	if after_day88:
		_advance_to(Beat.ROAD)
	elif armory.river_gear and armory.day88_outflow_started:
		_staged = true
		Ep2Signpost.retext(_marker_label, "SHIPMENT AWAY")
		_advance_to(Beat.HANDOFF)
	else:
		_advance_to(Beat.ARRIVE)

func _build_dialogue() -> void:
	if _dialogue_panel != null: return
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dialogue_panel.offset_left = -330
	_dialogue_panel.offset_right = 330
	_dialogue_panel.offset_top = -175
	_dialogue_panel.offset_bottom = -78
	_dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.065, 0.035, 0.94)
	style.border_color = Color(0.63, 0.46, 0.23)
	style.set_border_width_all(1)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	_dialogue_panel.add_theme_stylebox_override("panel", style)
	_hud_layer.add_child(_dialogue_panel)
	_dialogue = Label.new()
	_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue.add_theme_font_size_override("font_size", 21)
	_dialogue.add_theme_color_override("font_color", Color(1, 0.9, 0.7))
	_dialogue_panel.add_child(_dialogue)
	_dialogue_panel.hide()

## A spoken lake line. With its take it is heard and never boxed on screen, and the next line follows the take by a breath
## (founder 2026-11-01: no subtitles, no awkward delay). Without a take the old dialogue box carries the words for `seconds`.
func _say(text: String, seconds: float) -> void:
	_dialogue.text = text
	var parts: PackedStringArray = text.split(": ",true,1)
	var voiced: bool = false
	if parts.size() == 2:
		var speaker: String = "logan" if parts[0] == "LOGAN" else "lil_blunt"
		var id: String = Ep2TownVoiceBank.id_for(speaker,parts[1])
		var stream: AudioStream = Ep2TownVoiceBank.stream(id)
		if stream != null:
			AudioManager.play_voice(id,stream)
			seconds = stream.get_length()+Ep2Speech.GAP
			voiced = true
	_dialogue_panel.visible = not voiced and Ep2Speech.captions_for_missing_takes   # F2: no subtitle box, ever (dev switch only)
	if _hud != null: _hud.speech(text, seconds, voiced)
	_talk_t = seconds
	_talk_voiced = voiced

## J11: true while one of the lake's recorded lines is being heard (to its last word and the breath after) - the session holds the next room's background build until it ends
## (Logan's Day-88 line used to land on the frame the whole auction road began to build: a 1.6-1.9 s freeze mid-sentence).
var _talk_voiced: bool = false

## The first talk (INVESTIGATE, ten lines turn about) is held as one: the ridge (requested on its first word) builds after the last line,
## not in the breath between two of them.
func prebuild_quiet() -> bool:
	return (_talk_voiced and _talk_t > 0.0) or (_beat == Beat.INVESTIGATE and _line < LINES.size()) or _mount_t >= 0.0 or _seated_t >= 0.0

func _gesture(name: String, seconds: float) -> void:
	_logan.hold_clip(name)
	_gesture_t = seconds

func _on_beat_entered(b: int) -> void:
	match b:
		Beat.ARRIVE: _hud.objective = "Logan's Lake · Meet Logan at the shore."
		Beat.INVESTIGATE:
			prebuild_requested.emit("river_cover")          # the ridge builds off screen from the first word: ready long before he walks on
			_hud.objective = "Investigate the depth. Listen to Logan."
			_say(LINES[0], 6.5)
			_gesture("Greet", 2.5)
		Beat.STAGE:
			if armory.river_gear:
				_build_staged_shipment()
				_hud.objective = "Rich & Utah's Day-88 Shipment"
			else:
				_hud.objective = "Buy the Day-88 Shipment at Rich & Utah's counter, then return here."
			if not armory.horse_is_sound() and not _horse_line_said:
				_horse_line_said = true                    # Logan can see what came up that trail: he says so, and nobody offers it water
				_say(HORSE_GONE_LINE if armory.horse_is_down() else HORSE_SHOT_LINE, 5.0)
		Beat.HANDOFF:
			prebuild_requested.emit("river_cover")          # the ridge builds off screen while he walks the shore trail
			_hud.objective = "Follow the shore trail to the river overlook."
		Beat.OVERLOOK:
			_hud.objective = RiverCoverChamber.CLIMB_OBJECTIVE   # the ridge goes on with the same words (no change on the swap frame); F2: the objective says it; the old unvoiced narration box is gone
		Beat.ROAD:
			_road_objective()
			prebuild_requested.emit("auction_road")          # the road builds now; he takes it off the trail's fork (C7), one cut there
			_say("LOGAN: Day-eighty-eight's in, then. Your horse found the water before you did. The auction's back down the trail - take the fork south, you'll see their smoke. Go see who's taking numbers.", 10.0)

func start_rig(_payment: String = "") -> bool:
	if not has_player_control() or armory_open(): return false
	# NO [E] ARRIVALS (founder 2026-11-15: "it mustn't be something someone presses E to activate ... one world"): the ridge path and the road to
	# the auction both carry on by walking (the walk-on checks in _tick); [E] is only for doing things here.
	if _can_offer_salve():
		_buy_salve()
		return true
	if _riding:
		_dismount()
		return true
	if _logan == null:
		if can_mount_horse():
			_mount()
			return true
		if Ep2Extras.state() == "failed": Ep2Extras.retry(self)
		return false
	if _beat == Beat.ARRIVE and _player_pos.distance_to(LOGAN_MARK) < 3.2:
		_advance_to(Beat.INVESTIGATE)
		return true
	if pushing():
		return false                                    # his hands are already on it
	if _beat == Beat.STAGE and armory.river_gear and _player_pos.distance_to(STAGING_MARK) < 2.8 and (_cargo == null or _cargo_on_cradle()):
		_build_staged_shipment()
		_stage_calls += 1
		_hud.set_search_prompt("")
		_hud.objective = "Send the shipment to Rich & Utah's receiving dock."
		_grab_cargo()
		return true
	if can_mount_horse():
		_mount()
		return true
	return false

func _build_staged_shipment() -> void:
	if _cargo != null:
		return
	_cargo = Ep2ShipmentCrate.model(1.5)
	_cargo.position = CARGO_LOAD
	_cargo.rotation.y = PI * 0.5
	_visuals.add_child(_cargo)
	var piece := _cargo.get_child(0) as Node3D
	var bounds: AABB = piece.transform * Ep2ArmoryShop._bounds(piece)
	_cargo_push_back = bounds.end.z


# --- THE SHIPMENT PUSH (H11 + H6, FIX THE SHIT 3; founder 2026-12-12: "I want Lil Blunt's arms to be proper when he ... pushes the shipment
# into the river. The poles on his arms are unacceptable" and "no pause transitions") ----------------------------------------------------------
# Before: [E] took the camera for 7.5 s - two gloves trailing 2 m straight sleeves (the poles) shoved the crate in a scripted near-eye shot,
# then a cut-away to the outflow, with no control. Now it is all his own eye and his own legs:
#  - [E] at the freight sign: he steps up to the crate's back (PUSH_STEP_IN) and both hands go onto its rope; his gun goes down out of the
#    frame (the same gun comes back up after: no weapon change), look stays free the whole time;
#  - he leans in (forward on the keys or the stick): the crate goes along the cradle and he walks behind it to the cradle's back posts; then
#    his arms straighten (PUSH_REACH) and the last shove sends it on along the rollers by itself. Stepping back lets go early;
#  - it tips over the slipway, slides into the lake and splashes, Logan says his line, the shore trail opens (HANDOFF), and the crate is
#    taken by the lake's current to the outflow in the world, where he can watch it go (no cut-away).
# The arms are Ep2PushArms: the Remington glove + an elbow + an upper arm to his shoulder, solved every frame (no straight sleeve anywhere).
enum Push { NONE, STEP_IN, HANDS_ON, SHOVED, DRIFT }
## Chest to the crate's back face while his hands are on its rope (metres).
const PUSH_STAND_GAP := 0.55
## The cradle's back posts: he walks behind the crate up to here, no further (lake x).
const PUSH_STAND_MAX_X := -3.28
## The bay behind the cradle stands fully open this far south of the crate's line (z), then eases back to the bank's edge (_cargo_bay).
const PUSH_LANE_HALF := 0.45
## Crate speed while he leans in fully (m/s), and how long the step up to it and the hands coming off take (s).
const PUSH_SPEED := 0.45
const PUSH_STEP_IN := 0.45                 # at least; a longer step up to the crate is walked at PUSH_STEP_SPEED
const PUSH_STEP_SPEED := 2.2
const PUSH_HANDS_OFF := 0.32
## Shoulder to fist at which his arms are straight: the crate leaves his hands (metres, a little under the arm's full length).
const PUSH_REACH := 0.70
## The crate's two upright back ropes: the fists close round them at chest height (over the crate's base) either side of the middle (metres).
const PUSH_GRIP_UP := 0.70
const PUSH_GRIP_HALF := 0.20
## Holding back this long lets go (s): a tap of the stick backward does not drop the crate.
const PUSH_LET_GO := 0.12
## After the shove: the rollers carry it on at least this fast (m/s) to the slipway's top, then the slide to the water takes this long (s).
const CARGO_ROLL_SPEED := 0.85
const CARGO_SLIDE_SECONDS := 2.05
## From the splash: Logan's line and the trail opening (s), and the current's carry from the ramp foot to the outflow's end (s).
const CARGO_HANDOFF_DELAY := 0.6
const CARGO_DRIFT_SECONDS := 11.0
const PUSH_HINT := "Lean in to push · step back to let go"

var _push: int = Push.NONE
var _push_t: float = 0.0
var _push_from: Vector3 = Vector3.ZERO
var _step_time: float = PUSH_STEP_IN
var _hands_k: float = 0.0
var _back_t: float = 0.0
var _cargo_v: float = 0.0
var _slide_t: float = -1.0
var _drift_t: float = 0.0
var _handoff_t: float = -1.0


## True from [E] until the crate leaves his hands.
func pushing() -> bool:
	return _push == Push.STEP_IN or _push == Push.HANDS_ON


func push_state() -> int:
	return _push


## The crate still sits on the cradle, not yet shoved off.
func _cargo_on_cradle() -> bool:
	return _cargo != null and _push == Push.NONE and _slide_t < 0.0 and _cargo.position.x < CARGO_RAMP_TOP.x - 0.01


func _cargo_face_x() -> float:
	return _cargo.position.x - _cargo_push_back


## [E] at the freight sign: step up to the crate and take hold.
func _grab_cargo() -> void:
	if _cargo_hands == null:
		var arms := Ep2PushArms.new()
		arms.build()
		_visuals.add_child(arms)
		_cargo_hands = arms
	_push = Push.STEP_IN
	_push_t = 0.0
	_back_t = 0.0
	_push_from = _player_pos
	_step_time = maxf(PUSH_STEP_IN, Vector2(_stand_x() - _player_pos.x, CARGO_LOAD.z - _player_pos.z).length() / PUSH_STEP_SPEED)


func _stand_x() -> float:
	return minf(_cargo_face_x() - PUSH_STAND_GAP, PUSH_STAND_MAX_X)


## His body faces the crate while his hands are on it, however far he turns his head (a quarter-turn's worth of neck either way).
func _push_body_yaw() -> float:
	return PI * 0.5 + clampf(wrapf(_look_yaw - PI * 0.5, -PI, PI), -0.45, 0.45)


func _push_eye() -> Vector3:
	return Vector3(_player_pos.x, _player_pos.y + eye_height, _player_pos.z)


func _rope_grips() -> Array:
	var face: float = _cargo_face_x() - 0.05
	var y: float = _cargo.position.y + PUSH_GRIP_UP
	return [Vector3(face, y, _cargo.position.z - PUSH_GRIP_HALF), Vector3(face, y, _cargo.position.z + PUSH_GRIP_HALF)]


## The longer of his two shoulder-to-fist spans on the rope right now.
func push_reach() -> float:
	if _cargo == null:
		return 0.0
	var grips: Array = _rope_grips()
	var yaw: float = _push_body_yaw()
	return maxf(Ep2PushArms.shoulder(_push_eye(), yaw, -1.0).distance_to(grips[0]), Ep2PushArms.shoulder(_push_eye(), yaw, 1.0).distance_to(grips[1]))


## While his hands are on the crate, his legs push it: forward (toward the water) moves the crate and him behind it; back lets go.
func _move_player(delta: float) -> void:
	if not pushing():
		super._move_player(delta)
		return
	_moving = false
	if _push != Push.HANDS_ON:
		return
	var fwd := Vector3(sin(_look_yaw), 0.0, cos(_look_yaw))
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var wish: Vector3 = fwd * _move_input.y + right * _move_input.x
	var lean: float = clampf(wish.x, -1.0, 1.0)
	if lean < -0.3:
		_back_t += delta
		if _back_t >= PUSH_LET_GO:
			_let_go(false)
		return
	_back_t = 0.0
	if lean <= 0.15:
		return
	_cargo.position.x = minf(_cargo.position.x + PUSH_SPEED * lean * delta, CARGO_RAMP_TOP.x)
	var stand: float = _stand_x()
	if stand > _player_pos.x + 0.0005:
		_player_pos.x = stand
		_moving = true
		_walk_phase += delta * 6.0
	if push_reach() >= PUSH_REACH or _cargo.position.x >= CARGO_RAMP_TOP.x:
		_cargo_v = PUSH_SPEED * 1.5
		_let_go(true)


## His hands come off the crate. `shoved`: it has had its last push and rolls on by itself; otherwise it stays on the cradle.
func _let_go(shoved: bool) -> void:
	_push = Push.SHOVED if shoved else Push.NONE
	_back_t = 0.0
	if shoved:
		_slide_t = -1.0
		_hud.set_search_prompt("")


func _tick_push(delta: float) -> void:
	if _cargo == null:
		return
	match _push:
		Push.STEP_IN:
			_push_t += delta
			var k: float = smoothstep(0.0, _step_time, _push_t)
			var to := Vector3(_stand_x(), _push_from.y, CARGO_LOAD.z)
			_player_pos.x = lerpf(_push_from.x, to.x, k)
			_player_pos.z = lerpf(_push_from.z, to.z, k)
			if _push_t >= _step_time:
				_push = Push.HANDS_ON
		Push.SHOVED:
			_tick_shoved(delta)
		Push.DRIFT:
			_tick_drift(delta)
	if _handoff_t >= 0.0:
		_handoff_t += delta
		if _handoff_t >= CARGO_HANDOFF_DELAY:
			_handoff_t = -1.0
			_launched()
	_hands_k = move_toward(_hands_k, 1.0 if pushing() else 0.0, delta / (_step_time if pushing() else PUSH_HANDS_OFF))
	_pose_push_arms()


## Fists on the rope at `_hands_k` 1; at 0 down and in by his hips, out of the frame (they come up onto the crate and go back down).
func _pose_push_arms() -> void:
	if _cargo_hands == null:
		return
	var arms := _cargo_hands as Ep2PushArms
	var shown: bool = _hands_k > 0.01
	var yaw: float = _push_body_yaw()
	var eye: Vector3 = _push_eye()
	var grips: Array = _rope_grips()
	if shown and _hands_k < 1.0:
		var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
		var e: float = _hands_k * _hands_k * (3.0 - 2.0 * _hands_k)
		for i in 2:
			var low: Vector3 = Ep2PushArms.shoulder(eye, yaw, -1.0 if i == 0 else 1.0) + fwd * 0.22 + Vector3.DOWN * 0.42
			grips[i] = low.lerp(grips[i], e)
	arms.pose(eye, yaw, grips, Vector3.UP, shown)
	if not shown and not pushing():
		_cargo_hands.queue_free()
		_cargo_hands = null


## Rolling on from his shove to the slipway's top, then the slide into the water (the old shot's own slide, now seen from where he stands).
func _tick_shoved(delta: float) -> void:
	if _slide_t < 0.0:
		_cargo_v = maxf(_cargo_v, CARGO_ROLL_SPEED)
		_cargo.position.x = minf(_cargo.position.x + _cargo_v * delta, CARGO_RAMP_TOP.x)
		if _cargo.position.x >= CARGO_RAMP_TOP.x:
			_slide_t = 0.0
		return
	_slide_t += delta
	var slide: float = pow(clampf(_slide_t / CARGO_SLIDE_SECONDS, 0.0, 1.0), 1.34)
	var old_x: float = _cargo.position.x
	_cargo.position = CARGO_RAMP_TOP.lerp(CARGO_WATER, slide)
	var ramp_y: float = CARGO_RAMP_TOP.y - 0.20 * (_cargo.position.x - CARGO_RAMP_TOP.x)
	_cargo.position.y = maxf(CARGO_WATER.y, ramp_y)
	_cargo.rotation.z = -0.19 * smoothstep(0, 0.15, slide) * (1.0 - smoothstep(0.55, 0.80, slide))
	if old_x < CARGO_SPLASH_X and _cargo.position.x >= CARGO_SPLASH_X:
		_splash_at_entry(Vector3(CARGO_SPLASH_X, -0.13, CARGO_LOAD.z))
		_handoff_t = 0.0
	if slide >= 1.0:
		_push = Push.DRIFT
		_drift_t = 0.0


## The current takes it: across the lake's arm to the outflow, then down the outflow to where the ridge's river picks it up (CARGO_END_Z).
func _tick_drift(delta: float) -> void:
	_drift_t += delta
	var u: float = clampf(_drift_t / CARGO_DRIFT_SECONDS, 0.0, 1.0)
	var mouth: Vector3 = _cargo_at(CARGO_START_Z)
	var end: Vector3 = _cargo_at(CARGO_END_Z)
	var a: float = CARGO_WATER.distance_to(mouth)
	var total: float = a + mouth.distance_to(end)
	var s: float = total * (0.25 * u + 0.75 * u * u * (3.0 - 2.0 * u))     # eases off the ramp's foot, slows into the river's own pace
	var at: Vector3 = CARGO_WATER.lerp(mouth, s / a) if s < a else mouth.lerp(end, (s - a) / maxf(0.001, total - a))
	var heading: Vector3 = (mouth - CARGO_WATER).normalized() if s < a else (end - mouth).normalized()
	_cargo.position = at + Vector3(0, 0.045 * sin(_drift_t * 4.6), 0)
	_cargo.rotation = Vector3(0, 0.12, sin(_drift_t * 4.6) * 0.075)
	if _cargo_splash != null and _drift_t > 1.6:
		_cargo_splash.queue_free()
		_cargo_splash = null
	if _cargo_wake == null:
		var plane := PlaneMesh.new()
		plane.size = Vector2(2.2, 4.6)
		var foam := ShaderMaterial.new()
		foam.shader = preload("res://src/episode2/art/lake_wake.gdshader")
		foam.set_shader_parameter("foam_strength", 0.44)
		_cargo_wake = MeshInstance3D.new()
		_cargo_wake.mesh = plane
		_cargo_wake.material_override = foam
		_cargo_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visuals.add_child(_cargo_wake)
	_cargo_wake.position = Vector3(at.x, -0.13, at.z) - heading * 2.2
	_cargo_wake.rotation.y = atan2(heading.x, heading.z)
	if u >= 1.0:
		_end_drift()
		_cargo.position = end
		_cargo.rotation = Vector3.ZERO


func _end_drift() -> void:
	_push = Push.NONE
	if _cargo_wake != null:
		_cargo_wake.queue_free()
		_cargo_wake = null
	if _cargo_splash != null:
		_cargo_splash.queue_free()
		_cargo_splash = null


## In the water: Logan's line, the outflow run starts, the shore trail opens. Control never left him.
func _launched() -> void:
	_say(CARGO_HANDOFF_LINE, 3.2)
	armory.mark_day88_outflow_started()
	_staged = true
	Ep2Signpost.retext(_marker_label, "SHIPMENT AWAY")
	_advance_to(Beat.HANDOFF)
	shipment_staged.emit()


## His gun goes down out of the frame while both hands are on the crate, and comes back up (the same gun) as they come off.
func _viewmodel_lowered() -> bool:
	return pushing() or _hands_k > 0.05


## Both hands are on the crate: no shot.
func shoot() -> bool:
	if pushing():
		return false
	return super.shoot()


## A claw or a round does not shove him off the crate he is holding.
func _can_be_shoved() -> bool:
	return not pushing() and super._can_be_shoved()


func _splash_at_entry(at: Vector3) -> void:
	var wash := _particles(26, 0.55, Color(0.90, 0.98, 1.0, 0.94), 0.17)
	wash.name = "ShipmentEntrySplash"
	wash.emitting = false
	wash.one_shot = true
	wash.explosiveness = 0.96
	wash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wash.emission_box_extents = Vector3(0.20, 0.02, 0.36)
	wash.direction = Vector3(0.65, 1, -0.2)
	wash.spread = 40.0
	wash.initial_velocity_min = 1.4
	wash.initial_velocity_max = 3.4
	wash.position = at
	_cargo_splash = wash
	_visuals.add_child(wash)
	wash.emitting = true


func _cargo_at(z: float) -> Vector3:
	return Vector3(Ep2LakeLandform.flow_center(z), -0.23, z)


## The ridge takes the launched crate when it adopts this shoreline.
func take_staged_shipment() -> Node3D:
	if _push == Push.DRIFT:
		_end_drift()                                    # the ridge's river carries it on from here
	var shipment: Node3D = _cargo
	_cargo = null
	return shipment


func _tick(delta: float) -> void:
	if _seated_t >= 0.0:
		_seated_t += delta
		if _seated_t >= MOUNT_SETTLE or not _riding:
			_seated_t = -1.0
	_want_ridge_early()
	if _logan_draw_t >= 0.0:
		_tick_logan_draw(delta)
		return
	_tick_horse(delta)
	_tick_dismount(delta)
	_tick_salve(delta)
	_landscape.refresh_streamed()
	_build_cabin()
	_cabin.refresh_materials()
	_set_ground(_ground_at(_player_pos))   # the cabin floor, the shore path, or past its first point the ridge road (one ground at the hand-over)
	if _logan == null:
		_people()
		if _logan == null:
			_hud.objective = "Logan's Lake · Loading Logan…"
			_hud.set_search_prompt("Loading interrupted. Retry [E]" if Ep2Extras.state() == "failed" else "")
			return
		if _beat == Beat.ROAD:
			_road_objective()
		else:
			_on_beat_entered(_beat)
	_build_skiff()
	if not _staged and armory.river_gear and _cargo == null:
		_build_staged_shipment()
	# A Continue can arrive before the extras pack. Recreate the staged model once Logan's assets are ready.
	if _staged and not after_day88 and _cargo == null:
		_build_staged_shipment()
		_cargo.position = _cargo_at(CARGO_END_Z)
		_cargo.rotation = Vector3.ZERO
	_logan.step(delta)
	if _player_pos.distance_to(LOGAN_MARK) < 7:
		_logan.face_point(_player_pos)
	if _beat == Beat.ARRIVE and _player_pos.distance_to(LOGAN_MARK) < GREET_R and has_player_control():
		_advance_to(Beat.INVESTIGATE)                    # he sees him: the talk begins by itself
	if _gesture_t > 0:
		_gesture_t -= delta
		if _gesture_t <= 0: _logan.hold_clip("Idle")
	if _talk_t > 0:
		_talk_t -= delta
		if _talk_t <= 0:
			if _beat == Beat.INVESTIGATE:
				_line += 1
				if _line < LINES.size():
					_say(LINES[_line], 6.5)
				else:
					_dialogue_panel.hide()
					_advance_to(Beat.STAGE)
			else: _dialogue_panel.hide()
	_tick_push(delta)
	var prompt := ""
	if pushing():
		prompt = PUSH_HINT
	elif _push != Push.NONE:
		prompt = ""
	elif _beat == Beat.ARRIVE and _player_pos.distance_to(LOGAN_MARK) < 3.2:
		prompt = ""
	elif _beat == Beat.STAGE and armory.river_gear and _player_pos.distance_to(STAGING_MARK) < 2.8 and (_cargo == null or _cargo_on_cradle()):
		prompt = "Push shipment down ramp [E]"
	elif _beat == Beat.ROAD and _near_auction_sign() and not _can_leave_for_auction():
		prompt = "Patch the horse first: Logan's salve or Dude" if _horse_state == "hurt" else "Mount your horse first"
	elif _can_offer_salve():
		prompt = ("Logan's salve · 0.5 BTC [E]" if armory.can_pay_half_btc() else "Logan's salve · 0.5 BTC (short) · or Dude, 1 BTC")
	elif _riding:
		prompt = "Dismount [E]"
	elif can_mount_horse():
		prompt = "Mount the horse [E]"
	elif _horse_state == "hurt" and Vector2(_player_pos.x - _horse.position.x, _player_pos.z - _horse.position.z).length() < HORSE_REACH:
		prompt = "The horse is shot: Logan's salve (0.5 BTC) or Dude's swap (1 BTC)"
	if prompt != "" and not TouchUi.keys_shown():
		prompt = prompt.replace(" [E]", "")
	_hud.set_search_prompt(prompt)
	if _skiff != null:
		_skiff.advance(delta, _staged and _talk_t <= 0.0)
		_tick_fish_gag(delta)
	if _beat == Beat.HANDOFF and _player_pos.z > 59:
		_advance_to(Beat.OVERLOOK)
	# walking on up the path is enough: the ridge continues from here, [E] only says so sooner. Never waits on a line (founder
	# 2026-11-07 "no pause climbing the hill from the cargo check"): the ridge carries the caption on (RiverCoverChamber.adopt_lake)
	if _beat == Beat.OVERLOOK and _staged and armory.river_gear and armory.day88_outflow_started and _player_pos.z >= WALK_ON_Z and not _resolved and has_player_control() and _handoff_ok():
		if armory.sniper_owned:
			_resolve({"next_chamber": "river_cover", "lake_complete": true, "river_ready": true, "companion": ""})
		elif not _sharps_told:
			# The ridge cannot be covered without the long rifle, and there is no way back down from it: he is turned round HERE, where the
			# trail to Rich & Utah's counter is still open (audit 2026-11-17: the ridge's only answer was to end the run).
			_sharps_told = true
			_hud.objective = "The day-88 run needs the Sharps buffalo gun from Rich & Utah's counter. Ride back to town for it."
			_hud.toast("NO SHARPS  -  BACK TO RICH & UTAH'S", 3.4)
	elif _sharps_told and _player_pos.z < WALK_ON_Z - 4.0:
		_sharps_told = false                           # said again each time he climbs back up without it
	# the road to the auction is the same: riding (or walking, when the horse is gone) past the signpost IS leaving - no key
	if _beat == Beat.ROAD and _on_road_start() and _can_leave_for_auction() and not _resolved and has_player_control() and _handoff_ok():
		_leave_for_auction()

## The gag waits for Logan settled on his line and the boat held in view for a moment, then plays once: out of the water on one side,
## over his hat, belly-flop on the other. He flinches and stays fishing.
func _tick_fish_gag(delta: float) -> void:
	if _fish_gag == null: return
	_fish_gag.advance(delta)
	if fish_gag_fired or not _skiff.is_fishing_settled() or not has_player_control():
		return
	if fish_gag_in_view():
		_fish_gag_seen += delta
		if _fish_gag_seen >= FISH_GAG_LOOK:
			_fire_fish_gag()
	else:
		_fish_gag_seen = 0.0

## Is Logan's skiff in clear view of Lil Blunt's eye (in range, inside the view cone)?
func fish_gag_in_view() -> bool:
	var eye: Vector3 = _player_pos + Vector3(0, eye_height, 0)
	var to_boat: Vector3 = _skiff.boat.global_position + Vector3(0, 1.0, 0) - eye
	if to_boat.length() > FISH_GAG_RANGE or to_boat.length() < 1.0: return false
	var cp: float = cos(_look_pitch)
	var look := Vector3(sin(_look_yaw) * cp, sin(_look_pitch), cos(_look_yaw) * cp)
	return look.dot(to_boat.normalized()) >= FISH_GAG_CONE

func _fire_fish_gag() -> void:
	fish_gag_fired = true
	var head: Vector3 = _skiff.head_local()
	var water: float = Ep2LoganSkiff.WATER_Y - _skiff.boat.position.y
	# across the boat (its X), centred on his head: it clears his hat by a hand or two - "almost takes his head off"
	var from: Vector3 = Vector3(head.x - 2.7, water - 1.0, head.z + .55)
	var to: Vector3 = Vector3(head.x + 2.7, water - 1.0, head.z - .55)
	_fish_gag.play(from, to, head.y + 0.95, water)
	_skiff.flinch()

func _collide(p: Vector3) -> Vector3:
	return _keep_off_logan(_collide_bank(p))


## H4: Logan is solid. Whatever the bank allows, he (and, riding, the horse's head and neck) stops short of Logan, sliding round him.
func _keep_off_logan(q: Vector3) -> Vector3:
	if _logan == null or not is_instance_valid(_logan) or not _logan.visible or not _logan.is_inside_tree():
		return q
	var lp: Vector3 = to_local(_logan.global_position)
	var clear: float = LOGAN_CLEAR_RIDING if _riding else LOGAN_CLEAR_FOOT
	var d := Vector2(q.x - lp.x, q.z - lp.z)
	if d.length() >= clear:
		return q
	if d.length() < 0.001:
		d = Vector2(-1, 0)                               # straight onto him: out to the path side
	d = d.normalized() * clear
	return Vector3(lp.x + d.x, q.y, lp.z + d.y)


func logan_clearance() -> float:
	if _logan == null or not is_instance_valid(_logan): return INF
	var lp: Vector3 = to_local(_logan.global_position)
	return Vector2(_player_pos.x - lp.x, _player_pos.z - lp.z).length()


var _requested_x: float = 0.0

func _collide_bank(p: Vector3) -> Vector3:
	_requested_x = p.x
	if Ep2LoganCabin.YARD.has_point(Vector2(p.x, p.z)) or (_player_pos.x < -11.5 and p.x < -11.5):
		return Ep2LoganCabin.collide(p)
	if _on_road_band(p):
		return p                                       # off the path at the signpost onto the auction road (its cut, one world)
	var q := p
	q.z = clampf(q.z, -16, 64)
	# up the overlook path the bank narrows to the ridge trail's own width (RiverCoverChamber.RIDGE_HALF about its first point), so the
	# ridge takes him on where he stands instead of pushing him sideways in the frame it takes over
	var narrow: float = clampf((q.z - 50.0) / 10.0, 0.0, 1.0)
	q.x = clampf(q.x, lerpf(-11.5, -10.9, narrow), lerpf(-4.1, -5.2, narrow))
	# Walk onto the dock only through its landward end; water stays impassable (and no horse on the planks).
	if p.z > 8.85 and p.z < 11.15 and not _riding:
		q.x = clampf(p.x, -11.5, 3.65)
	if _beat < Beat.HANDOFF and q.z > 27:
		q.z = 27
	# the shore path's signposts are SOLID (founder 2026-12-10 "make sure": the walk up the bank went straight through both boards,
	# tools/ep2_shots/ridge_swap_film): near each sign the bank's edge bends round its board, so he slides past it a few cm a frame.
	# H8 (FIX THE SHIT 3, founder 2026-12-12 "Now I cant leave logan's lake after mounting"): the edge bends on the board's OWN side. The
	# LOGAN'S LAKE board stands on the cabin (left) edge at z -4, between the shore and the trail mouth; the old bend treated every board as
	# standing on the water edge and pushed him LEFT of it - off the path into the cabin yard, whose fence put him back at z 6. Nobody,
	# mounted or on foot, could pass it going south: the lake had no way out to the trail (tests/ep2_lake_exits_test).
	for sg in _signs:
		var foot: Vector3 = sg[0]
		var dz: float = absf(q.z - foot.z)
		if dz < SIGN_BEND:
			var reach: float = float(sg[1]) * 0.5 + SIGN_CLEAR
			var k: float = smoothstep(SIGN_BEND, SIGN_HOLD, dz)
			if foot.x < PATH_MID_X:
				q.x = maxf(q.x, lerpf(q.x, foot.x + reach, k))     # a board on the cabin edge: he passes on its water side
			else:
				q.x = minf(q.x, lerpf(q.x, foot.x - reach, k))     # a board on the water edge: he passes on its cabin side
	if not _riding:
		q = _cargo_bay(q)
	return q


## H11: THE BAY BEHIND THE FREIGHT CRADLE. Between the bank path's edge, the cradle's back posts and the freight board, open ground where he
## stands to push the crate. The board (z FREIGHT_BOARD_Z) is a wall on its north side; to the south the bay eases back into the bank's edge
## over PUSH_BAY_SOUTH metres (a slant he slides along, never a step). Applied after the path's own edges and its signposts' bends.
const FREIGHT_BOARD_FACE := STAGING_MARK.z + 1.72 - 0.35       # the freight board's south face, less his half width
const PUSH_BAY_SOUTH := 2.6

func _bay_k(z: float) -> float:
	if z > FREIGHT_BOARD_FACE + 0.001:                          # (q.z is a float32 clamped to this constant)
		return 0.0
	return 1.0 - smoothstep(CARGO_LOAD.z - PUSH_LANE_HALF, CARGO_LOAD.z - PUSH_BAY_SOUTH, z)


func _cargo_bay(q: Vector3) -> Vector3:
	var bay: float = PUSH_STAND_MAX_X
	if _cargo_on_cradle():
		bay = minf(bay, _cargo_face_x() - 0.40)
	# in the bay: east of the path's own edge (q.x is that edge here), between its south slant and the board
	var in_bay: bool = _player_pos.x > q.x + 0.01 and _player_pos.z > CARGO_LOAD.z - PUSH_BAY_SOUTH and _player_pos.z <= FREIGHT_BOARD_FACE + 0.01
	if in_bay and q.z > FREIGHT_BOARD_FACE:
		# the board: walking into it he slides along its face toward its west end (the way out), as the path's boards bend him round
		var over: float = q.z - FREIGHT_BOARD_FACE
		q.z = FREIGHT_BOARD_FACE
		_requested_x = minf(_requested_x, _player_pos.x - over)
	var k: float = _bay_k(q.z)
	if k > 0.0:
		var cap: float = lerpf(q.x, maxf(bay, q.x), k)
		q.x = minf(maxf(_requested_x, q.x), cap)
	return q

func _on_player_shot() -> void:
	if _logan != null and _logan_draw_t < 0.0 and _bullet_hits_logan():
		_logan_draws()
		return
	if _horse != null and _horse.visible and _horse_state != "dead" and _bullet_hits_horse():
		_wound_lake_horse()
		return
	if _player_pos.distance_to(LOGAN_MARK) < 35:
		if _talk_t <= 0.0:   # heard, not toasted (founder 2026-11-22 "no subtitles"); never cut a lesson line short
			_say("LOGAN: Easy. Keep the staging bank secure.", 2.5)


func _bullet_hits_horse() -> bool:
	var eye: Vector3 = _player_pos + Vector3(0, eye_height, 0)
	var cp: float = cos(_look_pitch)
	var dir := Vector3(sin(_look_yaw) * cp, sin(_look_pitch), cos(_look_yaw) * cp)
	# The actor faces +Z (the model inside it is turned), so that is the length of the body.
	var centre: Vector3 = _horse.global_position + Vector3(0, 1.05, 0)
	var axis: Vector3 = _horse.global_transform.basis.z.normalized()
	return WoodsQuadChamber._ray_capsule(eye, dir, centre - axis * 0.92, centre + axis * 0.92, 0.61) >= 0.0


## Dude's horse is a creature here too. A shot wounds it through the same travelling state as the trail, and the third puts it
## down: it falls and lies where it stood, and Lil Blunt simply walks. Dude patches it up on the road back, so this is never a dead
## end. A wound in the saddle puts him down at once: the "hurt" rule says nobody rides a shot horse.
func _wound_lake_horse() -> void:
	armory.wound_horse()
	_horse_whinny()
	if _riding:
		_dismount()
	if _hud != null:
		_hud.hit_marker(armory.horse_is_down())
	if armory.horse_is_down():
		_horse_state = "dead"
		if _horse_anim != null:
			_horse_anim.pause()
		Ep2CreatureHealth.topple(_horse, _horse.rotation.x, DEAD_ROLL, _horse.position.y + DEAD_LYING_Y)
	else:
		_horse_state = "hurt"
		_set_horse_clip("horse_stand", 0.6)


func _horse_whinny() -> void:
	var path := "res://src/episode2/extras/audio/town/horse_whinny.ogg"
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = load(path) as AudioStream
	p.volume_db = -3.0
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _bullet_hits_logan() -> bool:
	var eye: Vector3 = _player_pos + Vector3(0, eye_height, 0)
	var cp: float = cos(_look_pitch)
	var dir := Vector3(sin(_look_yaw) * cp, sin(_look_pitch), cos(_look_yaw) * cp)
	var feet: Vector3 = _logan.global_position
	return WoodsQuadChamber._ray_capsule(eye, dir, feet + Vector3(0, 0.3, 0), feet + Vector3(0, 1.7, 0), 0.42) >= 0.0


## FOUNDER'S RULE 2026-11-04: "if you try to shoot Logan. He pulls out a golden revolver, The same Remington that Lil Blunt has that Rich sells and shoots
## you dead and you start all over from Dude on the horse." No fight and no second chance: the story takes the controls, he turns, the gold gun comes up
## on the Point clip, one shot, and the session goes back to Dude's.
func _logan_draws() -> void:
	_logan_draw_t = 0.0
	_logan_fired = false
	_show_blocks_control = true
	_move_input = Vector2.ZERO
	set_aim(false)
	_logan.face_point(_player_pos)
	_logan.hold_clip("Point")
	var gun: Node3D = (load(Ep2ArmoryShop.REMINGTON_MODEL) as PackedScene).instantiate() as Node3D
	gun.name = "GoldenRemington"
	if not _logan.attach_prop(gun, "RightHand", Vector3(0.0, 0.08, 0.03), Vector3(0.0, 90.0, 0.0)):
		_logan.add_child(gun)
		gun.position = Vector3(-0.22, 1.42, 0.5)
	_say("LOGAN: Wrong water to start a fight.", 1.6)   # recorded take (logan_wrong_water); the box only shows if the take is missing


func _tick_logan_draw(delta: float) -> void:
	_logan_draw_t += delta
	var to_logan: Vector3 = _logan.global_position + Vector3(0, 1.5, 0) - (_player_pos + Vector3(0, eye_height, 0))
	_look_yaw = lerp_angle(_look_yaw, atan2(to_logan.x, to_logan.z), clampf(delta * 5.0, 0.0, 1.0))
	if not _logan_fired and _logan_draw_t >= LOGAN_DRAW_TIME:
		_logan_fired = true
		_sfx("ep2_revolver_blast_1")
		react_to_hit("bullet", _logan.global_position + Vector3(0, 1.4, 0))   # the first frames are his reaction; then he goes over
		_hud.fade_to(1.0, 0.5)
		_hud.toast("LOGAN DOES NOT MISS", 1.6)
	if _logan_fired:
		_look_pitch = move_toward(_look_pitch, 0.9, delta * 1.4)     # he goes over backwards, looking at the sky
		eye_height = move_toward(eye_height, 0.35, delta * 2.2)
	if _logan_draw_t >= LOGAN_DRAW_TIME + LOGAN_DOWN_TIME and not _resolved:
		_resolve({"respawn_at_dude": true, "logan_shot": true, "companion": ""})


func logan_is_drawing() -> bool: return _logan_draw_t >= 0.0

## The ridge goes on from exactly here (river_cover.gd adopt_lake): where he stands, the way he looks.
func get_handoff() -> Dictionary:
	var result: Dictionary = super.get_handoff()
	result["ridge_from"] = _player_pos
	if has_meta("to_trail_end"):                        # C7: walked back from a lake loaded without its trail (world_routes)
		result["lake_end"] = true
		result["lake_riding"] = is_riding_horse()
	result["eye"] = eye_height
	result["road_mounted"] = _riding
	return result

## At the top of the shore path with the ridge not yet built: the root spends more of each frame on it (never seen when built early).
func _wants_handoff() -> bool: return _beat == Beat.OVERLOOK and _staged and _player_pos.z > 59 and armory.river_gear and armory.day88_outflow_started and armory.sniper_owned   # (C7: no hand-over to the road at the lake)

func staging_complete() -> bool: return _staged
func staging_count() -> int: return _stage_calls
func river_ready() -> bool: return _beat == Beat.OVERLOOK and _staged

## Read-only release diagnostic: instantiate the shipped skin and verify its clips.
## No scene tree entry, unlock, rewards or progression changes.
static func probe_assets() -> bool:
	if not ResourceLoader.exists(LOGAN) or not ResourceLoader.exists(DOCK): return false
	var packed := load(LOGAN) as PackedScene
	if packed == null: return false
	var model := packed.instantiate()
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	var bones: int = skeletons[0].get_bone_count() if skeletons.size() == 1 else 0
	var clips: String = ""
	if not players.is_empty():
		clips = str(players[0].get_animation_list()).to_lower()
	var ok: bool = bones == 65
	for clip in ["idle", "greet", "point", "approve"]: ok = ok and clips.contains(clip)
	model.free()
	if ok: print("[EP2] Logan lake assets ready (bones=65 clips=Idle,Greet,Point,Approve)")
	return ok

func _build_ambience() -> void:
	var life := preload("res://src/episode2/art/ep2_lake_ambience.gd").new()
	life.name="LakeAmbience"
	_visuals.add_child(life)


# --- Dude's horse at the water ---------------------------------------------------------------------------------------

func _build_horse() -> void:
	if _horse != null:
		return
	_horse = Node3D.new()
	_horse.name = "LakeHorse"
	add_child(_horse)                     # not under _visuals: the trail preview copies _visuals onto its horizon
	var model: Node3D = null
	if ResourceLoader.exists(HORSE_MODEL):
		model = (load(HORSE_MODEL) as PackedScene).instantiate() as Node3D
	if model != null:
		model.rotation.y = -PI * 0.5      # the supplied horse faces +X; the actor faces local +Z (as on the trail)
		_horse.add_child(model)
		for node in model.find_children("*", "AnimationPlayer", true, false):
			_horse_anim = node as AnimationPlayer
			break
		var hsk: Array = model.find_children("*", "Skeleton3D", true, false)
		if not hsk.is_empty():
			_horse_neck = Ep2HorseDrinkNeck.new()
			_horse_neck.name = "DrinkNeck"
			_horse_neck.target_y = Ep2LoganSkiff.WATER_Y
			(hsk[0] as Skeleton3D).add_child(_horse_neck)
		_ripples = Ep2WaterRipples.new()
		_ripples.name = "HorseRipples"
		_ripples.water_y = Ep2LoganSkiff.WATER_Y
		add_child(_ripples)
		if _horse_anim != null:
			for clip in _horse_anim.get_animation_list():
				_horse_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	else:
		var coat: StandardMaterial3D = _plain(Color(0.30, 0.16, 0.075), 0.92)
		_box(Vector3(0.76, 0.82, 1.75), Vector3(0.0, 1.02, 0.0), coat, _horse)
		_box(Vector3(0.40, 0.42, 0.70), Vector3(0.0, 1.62, 1.0), coat, _horse)
	Ep2HorseCoat.apply(_horse, Ep2HorseCoat.ridden)     # founder 2026-11-17: the same horse he rode in on - same coat, no saddle appearing at the water
	_place_horse(HORSE_DRINK, HORSE_DRINK_YAW)
	_set_horse_clip("horse_graze", 0.55)


func _ground_at(p: Vector3) -> float:
	var g: float = Ep2LoganCabin.walk_height(p) if p.x < -11.5 else path_height(p.z)
	# ONE GROUND AT THE HAND-OVER (founder 2026-12-10 "glitching into reality"): from the ridge road's first point the road he sees and
	# walks is the ridge's (its copy stands here, RidgeAhead) - it climbs while the shore path stays level, so on the hand-over frame the
	# ground under him rose 12.6 cm and his eye came up after it over a sixth of a second (tools/ep2_shots/ridge_swap_probe). He walks on
	# that road here as well: the same height on both sides of the swap.
	var r: Vector3 = RiverCoverChamber.road_under(p + RiverCoverChamber.LAKE_OFFSET)
	if r.z > 0.0 and r.y <= RiverCoverChamber.RIDGE_HALF:
		g = maxf(g, r.x - RiverCoverChamber.LAKE_OFFSET.y)
	return g


## What a hoof stands on: the bank path, or past its edge the drawn lake bed (under the water where the horse wades in).
func _hoof_ground(p: Vector3) -> float:
	if p.x > -2.0:
		return minf(Ep2LakeLandform.drawn_height(p.x, p.z), path_height(p.z))
	return _ground_at(p)


func _place_horse(at: Vector3, yaw: float) -> void:
	if _horse == null:
		return
	# fore and hind hooves each on their own ground: wading in, the body pitches down toward the water
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var gf: float = _hoof_ground(at + fwd * HORSE_FORE_Z)
	var gh: float = _hoof_ground(at + fwd * HORSE_HIND_Z)
	var base: float = HORSE_FORE_Z - HORSE_HIND_Z
	_horse.position = Vector3(at.x, gh + (gf - gh) * (-HORSE_HIND_Z / base), at.z)
	_horse.rotation = Vector3(atan2(gh - gf, base), yaw, 0)


## The forefeet's world points (ripples, the spatial-fit probe).
func horse_forefeet() -> Vector3:
	return _horse.global_position + _horse.global_transform.basis.z.normalized() * HORSE_FORE_Z if _horse else Vector3.ZERO


func get_horse_neck() -> Ep2HorseDrinkNeck: return _horse_neck


func _set_horse_clip(clip: String, speed_scale: float) -> void:
	_horse_clip = clip
	if _horse_anim == null:
		return
	if (_horse_anim.current_animation != clip or not _horse_anim.is_playing()) and _horse_anim.has_animation(clip):
		_horse_anim.play(clip, 0.25)
	_horse_anim.speed_scale = speed_scale


func _tick_horse(delta: float) -> void:
	if _horse == null:
		return
	if _horse_neck:
		# the muzzle goes down onto the surface only while he drinks with his forefeet in the water
		var wading: bool = _hoof_ground(horse_forefeet()) < Ep2LoganSkiff.WATER_Y - 0.03
		var lift: float = HEED_LIFT_RATE if _mount_phase == "heed" else 1.5
		_horse_neck.weight = move_toward(_horse_neck.weight, 1.0 if (_horse_state == "drink" and wading) else 0.0, delta * lift)
	match _horse_state:
		"lead":
			if _walk_horse_to(HORSE_DRINK, delta, 0.08, true):
				_horse_state = "drink"
		"hurt", "gone", "dead":
			pass
		"drink":
			_place_horse(Vector3(_horse.position.x, 0, _horse.position.z), lerp_angle(_horse.rotation.y, HORSE_DRINK_YAW, clampf(delta * 2.5, 0.0, 1.0)))
			_set_horse_clip("horse_graze", 0.55)
			_horse_sip_t -= delta
			if _horse_sip_t <= 0.0:
				_horse_sip_t = 6.5
				_sip()
				if _ripples and _horse_neck and _horse_neck.weight > 0.5:
					_ripples.touch(_horse_neck.muzzle_world, 0.6)
			_hoof_ripple_t -= delta
			if _hoof_ripple_t <= 0.0 and _ripples:
				_hoof_ripple_t = 2.3
				var side: Vector3 = _horse.global_transform.basis.x.normalized() * 0.13
				_ripples.touch(horse_forefeet() + side, 0.45)
				_ripples.touch(horse_forefeet() - side, 0.35)
		"ridden":
			if _mount_t >= 0.0 and _mount_phase == "heed":
				# J12: it heard him. Head up out of the water where it stands, then it comes (or stands for him to swing up).
				_mount_t += delta
				_player_pos = Vector3(_mount_from.x, _player_pos.y, _mount_from.z)
				_set_horse_clip("horse_stand", 1.0)
				if (_horse_neck == null or _horse_neck.weight < 0.05) or _mount_t >= HEED_MAX:
					_mount_phase = _mount_next
					_mount_t = 0.0
			elif _mount_t >= 0.0 and _mount_phase == "come":
				# F7: he waits; the horse walks forward to the stand point beside him, then turns side-on, stirrup toward him
				_mount_t += delta
				_player_pos = Vector3(_mount_from.x, _player_pos.y, _mount_from.z)
				if _walk_horse_to(_mount_to, delta, 0.12) or _mount_t > MOUNT_COME_MAX:
					var u: Vector3 = Vector3(_mount_from.x - _horse.position.x, 0, _mount_from.z - _horse.position.z)
					var want: float = atan2(u.z, -u.x) if u.length() > 0.01 else _horse.rotation.y
					var diff: float = wrapf(want - _horse.rotation.y, -PI, PI)
					if absf(diff) > 0.06 and _mount_t <= MOUNT_COME_MAX:
						_place_horse(Vector3(_horse.position.x, 0, _horse.position.z), _horse.rotation.y + clampf(diff, -HORSE_TURN_RATE * delta, HORSE_TURN_RATE * delta))
						_set_horse_clip("horse_walk", 0.45)
					else:
						_mount_phase = "swing"
						_mount_t = 0.0
						_mount_to = Vector3(_horse.position.x, 0, _horse.position.z)
						_set_horse_clip("horse_stand", 1.0)
			elif _mount_t >= 0.0:
				# he swings up onto the standing horse
				_mount_t += delta
				var k: float = clampf(_mount_t / MOUNT_SWING, 0.0, 1.0)
				var e: float = k * k * (3.0 - 2.0 * k)
				_player_pos = Vector3(_mount_from.x, _player_pos.y, _mount_from.z).lerp(Vector3(_mount_to.x, _player_pos.y, _mount_to.z), e)
				_set_horse_clip("horse_stand", 1.0)
				eye_height = move_toward(eye_height, MOUNTED_EYE, delta * 2.4)
				if k >= 1.0:
					_mount_t = -1.0
					_mount_phase = ""
					_seated_t = 0.0
			else:
				var moved: Vector3 = Vector3(_player_pos.x - _horse.position.x, 0, _player_pos.z - _horse.position.z)
				var yaw: float = _horse.rotation.y
				if moved.length() > 0.002:
					yaw = lerp_angle(yaw, atan2(moved.x, moved.z), clampf(delta * 8.0, 0.0, 1.0))
				_place_horse(_player_pos, yaw)
				var speed: float = moved.length() / maxf(delta, 0.0001)
				if _moving and speed > 0.05:
					_set_horse_clip("horse_walk", clampf(speed / HORSE_CLIP_SPEED, 0.4, 3.8))
				else:
					_set_horse_clip("horse_stand", 1.0)
				eye_height = move_toward(eye_height, MOUNTED_EYE, delta * 2.4)
		_:
			_set_horse_clip("horse_graze", 0.55)
			if not _riding:
				eye_height = move_toward(eye_height, FPS_EYE_HEIGHT, delta * 2.4)


func _sip() -> void:
	var stream: AudioStream = load("res://src/episode2/extras/audio/town/water_trough.ogg") if Ep2Extras.has("res://src/episode2/extras/audio/town/water_trough.ogg") else null
	if stream == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = "SFX"
	player.volume_db = -20.0
	player.unit_size = 3.0
	player.max_distance = 18.0
	add_child(player)
	player.position = _horse.position + _horse.basis * Vector3(0, 0.3, 1.2)
	player.play()
	player.finished.connect(player.queue_free)


## E mounts him whenever Logan is not mid-explanation and the horse is beside Lil Blunt.
func can_mount_horse() -> bool:
	# not while he is still walking himself down to the water, nor while Logan is explaining
	if _horse == null or _riding or _dismount_t >= 0.0 or _horse_state in ["lead", "hurt", "gone", "dead"] or _beat == Beat.INVESTIGATE or not has_player_control():
		return false
	return Vector2(_player_pos.x - _horse.position.x, _player_pos.z - _horse.position.z).length() < HORSE_REACH


func _mount() -> void:
	_riding = true
	_horse_state = "ridden"
	_mount_from = _player_pos
	_mount_horse_from = _horse.position
	# F7: the horse comes to him. It stops MOUNT_STAND_R from him on the side it is coming from (never through him), on his ground.
	var side: Vector3 = Vector3(_horse.position.x - _player_pos.x, 0, _horse.position.z - _player_pos.z)
	if side.length() < 0.05:
		side = Vector3(1, 0, 0)
	_mount_to = _collide(Vector3(_player_pos.x, _player_pos.y, _player_pos.z) + side.normalized() * MOUNT_STAND_R)
	_mount_to.y = 0.0
	_mount_phase = "come" if side.length() > MOUNT_STAND_R + 0.3 else "swing"
	if _mount_phase == "swing":
		_mount_to = Vector3(_horse.position.x, 0, _horse.position.z)
	# J12: he whistles for it; a horse with its head down at the water lifts it first (it hears him), then does the rest
	MountWhistle.play(self)
	if _horse_neck != null and _horse_neck.weight > 0.05:
		_mount_next = _mount_phase
		_mount_phase = "heed"
	_mount_t = 0.0
	walk_speed = MOUNTED_SPEED


## Walks the horse FORWARD toward `target` on the ground (F6/F7): it turns as it goes, slows for a sharp turn and turns on the spot
## close in, and never travels backwards or sideways. Real walk gait (horse_walk at its stride speed). True once it is there.
func _walk_horse_to(target: Vector3, delta: float, arrive_r: float = 0.08, mind_him: bool = false) -> bool:
	var hp := Vector3(_horse.position.x, 0, _horse.position.z)
	var to := Vector3(target.x - hp.x, 0, target.z - hp.z)
	if to.length() < arrive_r:
		return true
	var yaw: float = _horse.rotation.y
	var aim: Vector3 = to.normalized()
	var wait: bool = false
	if mind_him:
		# H4 (FIX THE SHIT 3): filmed, the horse he had just slid off walked to the water THROUGH him - its head passed his eye from behind
		# within the first second at the lake. A horse goes round a man: it bends its line away from him and, with its head at him, waits.
		var head: Vector3 = hp + Vector3(sin(yaw), 0, cos(yaw)) * HORSE_HEAD_REACH
		var me := Vector3(_player_pos.x, 0, _player_pos.z)
		var away: Vector3 = head - me
		if away.length() < HORSE_PERSON_CLEAR * 2.0:
			aim = (aim + away.normalized() * (HORSE_PERSON_CLEAR * 2.0 - away.length()) * 1.5).normalized()
		wait = away.length() < HORSE_PERSON_CLEAR and (me - hp).dot(Vector3(sin(yaw), 0, cos(yaw))) > 0.0
	var diff: float = wrapf(atan2(aim.x, aim.z) - yaw, -PI, PI)
	yaw += clampf(diff, -HORSE_TURN_RATE * delta, HORSE_TURN_RATE * delta)
	var k: float = clampf(cos(diff), 0.25 if to.length() > 0.8 else 0.0, 1.0)
	if wait:
		k = 0.0
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var step: float = minf(HORSE_WALK * k * delta, to.length())
	if wait:
		_place_horse(hp, yaw)
		_set_horse_clip("horse_stand", 1.0)
		return false
	_place_horse(hp + fwd * step, yaw)
	_set_horse_clip("horse_walk", maxf(HORSE_WALK * k, 0.6) / HORSE_CLIP_SPEED)
	return false


func _dismount() -> void:
	_riding = false
	_mount_t = -1.0
	_seated_t = -1.0
	_horse_state = "graze"
	walk_speed = _foot_speed
	# He slides off on the left and the horse stays where it stands, grazing, ready to be mounted again. H4: one motion over
	# DISMOUNT_TIME (_tick_dismount), never a one-frame side jump; where he lands keeps clear of Logan (_collide).
	var left: Vector3 = _horse.basis * Vector3(-1.2, 0, 0)
	_dismount_from = _player_pos
	_dismount_to = _collide(_player_pos + Vector3(left.x, 0, left.z))
	_dismount_t = 0.0


## The slide off the saddle (H4): the side step and the eye's drop from saddle height to his own, eased together. Movement input waits
## the 0.6 s out (it runs before _tick, and this sets where he is).
func _tick_dismount(delta: float) -> void:
	if _dismount_t < 0.0:
		return
	_dismount_t += delta
	var k: float = clampf(_dismount_t / DISMOUNT_TIME, 0.0, 1.0)
	var e: float = k * k * (3.0 - 2.0 * k)
	var p: Vector3 = _dismount_from.lerp(_dismount_to, e)
	_player_pos = Vector3(p.x, _player_pos.y, p.z)
	eye_height = lerpf(MOUNTED_EYE, FPS_EYE_HEIGHT, e)
	if k >= 1.0:
		_dismount_t = -1.0


func is_dismounting() -> bool:
	return _dismount_t >= 0.0


## True while Lil Blunt rides Dude's horse at the lake (the return trail keeps him mounted).
func is_riding_horse() -> bool:
	return _riding


func get_horse_node() -> Node3D:
	return _horse


func get_horse_state() -> String:
	return _horse_state


func get_horse_clip() -> String:
	return _horse_clip


## A later visit from the trail (world routes, no fresh setup): ridden in, he is still in the saddle; on foot, the horse stays
## wherever he left it at the water.
func arrive_from_trail(mounted: bool) -> void:
	_clear_water()
	# K8 (founder 2026-12-15: "why does the game glitch pause at Logan"): the ridge used to start building on Logan's greeting, so its
	# 60-360 ms build steps landed inside the conversation. It starts here instead, as he rides in (its resources were read on the trail,
	# Ep2RidgeWarm), and is done long before he reaches Logan. INVESTIGATE's own request is then a no-op.
	_want_ridge_early()
	if _logan_draw_t >= 0.0:                        # he rides back in after Logan shot him: Logan has put the gun away, and this is a new visit
		_logan_draw_t = -1.0
		_show_blocks_control = false
		eye_height = FPS_EYE_HEIGHT
		_look_pitch = 0.02
		if _logan != null:
			_logan.drop_prop("GoldenRemington")
			_logan.hold_clip("Idle")
		_hud.fade_to(0.0, 0.3)
		_hud.objective = "Logan's Lake · Meet Logan at the shore."
	if _horse == null:
		return
	if armory.horse_is_sound() and _horse_state in ["hurt", "gone"]:     # Dude has seen to it since
		_horse.visible = true
		_horse_state = "lead"                   # F6: it walks to the water and drinks there, not where it stood
	_dismount_t = -1.0
	if mounted:
		_riding = true
		_horse_state = "ridden"
		_mount_t = -1.0
		walk_speed = MOUNTED_SPEED
		eye_height = MOUNTED_EYE
		_place_horse(_player_pos, _look_yaw)
	else:
		_riding = false
		walk_speed = _foot_speed
		eye_height = FPS_EYE_HEIGHT
	if _beat == Beat.ROAD:
		_road_objective()


## The trail clears this same water material by his distance to Logan as he rides in (LakeTrailChamber.water_clarity); at the shore it is
## clear, and it stays clear here whatever way he arrived.
func _clear_water() -> void:
	if _landscape.water_material != null:
		_landscape.water_material.set_shader_parameter("clarity", 1.0)


# --- After day-88: Logan's stock, his salve, and the road on to the auction (founder brief 2026-11-08) ----------------------------

## Background stock on the far (east) shore: Logan's working horses, the same supplied horse, each on its own idle/drink loop.
## Placements only - no ride AI, no herd logic. Also builds the auction signpost (shown only after day-88).
func _build_stock() -> void:
	if not _stock.is_empty():
		return
	var scene: PackedScene = load(HORSE_MODEL) if ResourceLoader.exists(HORSE_MODEL) else null
	for i in STOCK_ANGLES.size():
		var a: float = float(STOCK_ANGLES[i])
		var r: float = 1.07 * Ep2LakeLandform.rim_radius(a)
		var x: float = Ep2LakeLandform.CENTER_X + Ep2LakeLandform.RADIUS_X * r * cos(a)
		var z: float = 20.0 + Ep2LakeLandform.RADIUS_Z * r * sin(a)
		var actor := Node3D.new()
		actor.name = "LoganStock%d" % i
		_visuals.add_child(actor)
		actor.position = Vector3(x, terrain_height(x, z), z)
		actor.rotation.y = atan2(Ep2LakeLandform.CENTER_X - x, 20.0 - z)   # muzzle to the water
		var model: Node3D = scene.instantiate() as Node3D if scene != null else null
		if model != null:
			model.rotation.y = -PI * 0.5
			actor.add_child(model)
			var anim: AnimationPlayer = null
			for node in model.find_children("*", "AnimationPlayer", true, false):
				anim = node as AnimationPlayer
				break
			if anim != null:
				var clip: String = str(STOCK_CLIPS[i])
				if not anim.has_animation(clip):
					clip = "horse_graze"
				if anim.has_animation(clip):
					anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
					anim.play(clip)
					anim.speed_scale = 0.0 if clip == "horse_walk" else 0.5 + 0.08 * i   # a walk clip held mid-stride reads as standing
					anim.seek(1.3 * i, true)
		else:
			_box(Vector3(0.76, 0.82, 1.75), Vector3(0.0, 1.02, 0.0), _plain(Color(0.33, 0.2, 0.11)), actor)
		_stock.append(actor)
	_auction_sign = Node3D.new()
	_auction_sign.name = "AuctionSign"
	_visuals.add_child(_auction_sign)
	_auction_sign.position = Vector3(AUCTION_SIGN.x, Ep2LakeLandform.drawn_height(AUCTION_SIGN.x, AUCTION_SIGN.z), AUCTION_SIGN.z)
	var wood: StandardMaterial3D = _plain(Color(0.36, 0.24, 0.13), 0.9)
	# C7: the auction road forks off the TRAIL (the region map); this post points him back down it
	Ep2Signpost.standard(_auction_sign, "< AUCTION: TRAIL FORK", Vector3.ZERO, 0.0, 2.6, wood, 1.85, 0.46, 2.1, Color(0.95, 0.88, 0.7))
	_auction_sign.visible = after_day88


func get_stock_count() -> int:
	return _stock.size()


func _road_objective() -> void:
	if armory.horse_is_sound() or _horse_state == "dead":
		_hud.objective = "Ride back down the trail · the auction road forks off it, signposted."
	else:
		_hud.objective = "Your horse is shot · Logan's salve (0.5 BTC) here, or Dude's swap (1 BTC) back up the trail."


## The auction road leaves the path at its signpost (Ep2LakeLandform.ROAD_FROM, south-east through the lake's own cut). Once the signpost
## is up he may ride off the path onto the road's width; crossing its start line hands him to the road room, exactly where he is.
func _on_road_band(_p: Vector3) -> bool:
	return false                     # C7: no road leaves the lake any more (it forks off the trail)


## C7: the road no longer leaves the lake (it forks off the trail, world_routes); nothing at the lake hands him onto it.
func _on_road_start() -> bool:
	return false


## THE ROAD AHEAD: once the road room is built behind the lake, its visuals are copied here in their place (the road strip, the open
## ground past the lake's terrain, the claim wagon, the auction grounds far off), one root child per frame, as the trail shows the lake.
var _road_ahead: Node3D = null
var _road_copied: Dictionary = {}
func preview_road(room: Node) -> void:
	var visuals: Node3D = room.get("_visuals")
	if visuals == null:
		return
	if _road_ahead == null:
		_road_ahead = Node3D.new()
		_road_ahead.name = "RoadAhead"
		_road_ahead.transform = AuctionRoadChamber.lake_xform().affine_inverse()
		_visuals.add_child(_road_ahead)
	for child in visuals.get_children():
		if child.name in ["Desert", "LakeBehind", "Player"] or _road_copied.has(child.get_instance_id()):
			continue
		var copy: Node = child.duplicate(0)            # visual hierarchy only; never run duplicated constructors
		copy.process_mode = Node.PROCESS_MODE_DISABLED
		if child.name == "DesertBeyond":
			(copy as Node3D).visible = true
		_road_ahead.add_child(copy)
		_road_copied[child.get_instance_id()] = copy
		break


## THE RIDGE AHEAD (founder 2026-12-10: the ridge "glitching into reality"). Once the ridge room is built behind the lake, its visuals are
## copied here where they stand in the world (a ridge point = a lake point + RiverCoverChamber.LAKE_OFFSET), one root child per frame, and
## the lake's own hills are cut where the ridge's valley begins (RiverCoverChamber.prepare_lake_preview). Walking up the shore path he sees
## the real fence, rope, marker and valley long before the swap; the ridge frees this copy the frame it takes the lake's visuals.
var _ridge_ahead: Node3D = null
var _ridge_copied: Dictionary = {}
func preview_ridge(room: Node) -> void:
	var visuals: Node3D = room.get("_visuals")
	if visuals == null or not (room is RiverCoverChamber):
		return
	if not is_instance_valid(_ridge_ahead) or _ridge_ahead.get_parent() != _visuals:
		_ridge_ahead = Node3D.new()
		_ridge_ahead.name = "RidgeAhead"
		_ridge_ahead.position = -RiverCoverChamber.LAKE_OFFSET
		_visuals.add_child(_ridge_ahead)
		_ridge_copied.clear()
		(room as RiverCoverChamber).prepare_lake_preview(_visuals)
	for child in visuals.get_children():
		if child.name in ["LakeBehind", "Player"] or _ridge_copied.has(child.get_instance_id()):
			continue
		var copy: Node = child.duplicate(0)            # visual hierarchy only; never run duplicated constructors
		copy.process_mode = Node.PROCESS_MODE_DISABLED
		_ridge_ahead.add_child(copy)
		_ridge_copied[child.get_instance_id()] = copy
		break


## Every root of the ridge is shown here (tests, proof tools).
func ridge_preview_complete(room: Node) -> bool:
	var visuals: Node3D = room.get("_visuals")
	if visuals == null or not is_instance_valid(_ridge_ahead):
		return false
	for child in visuals.get_children():
		if not (child.name in ["LakeBehind", "Player"]) and not _ridge_copied.has(child.get_instance_id()):
			return false
	return true


func _near_auction_sign() -> bool:
	return Vector2(_player_pos.x - AUCTION_SIGN.x, _player_pos.z - AUCTION_SIGN.z).length() < AUCTION_REACH


## Mounted by default. On foot only when there is no horse left to ride (shot dead at the water); a shot horse is patched first.
## H8: whatever he did before (the auction road ridden and back, the ridge) - in the saddle the way out is open. An old early return on a
## "road_parked" flag made this false on every visit after the auction road, so the signpost told a rider "Mount your horse first".
func _can_leave_for_auction() -> bool:
	return _riding or _horse_state == "dead"


func _leave_for_auction() -> void:
	_resolve({"next_chamber": "auction_road", "road_mounted": _riding, "lake_return": true, "companion": ""})


## Logan's farrier salve: beside the shot horse or beside Logan, any visit, while Logan is not drawing on him.
func _can_offer_salve() -> bool:
	if _horse == null or _horse_state != "hurt" or _salve_t >= 0.0 or _logan_draw_t >= 0.0 or not has_player_control():
		return false
	var by_horse: bool = Vector2(_player_pos.x - _horse.position.x, _player_pos.z - _horse.position.z).length() < SALVE_REACH
	return by_horse or _player_pos.distance_to(LOGAN_MARK) < SALVE_REACH


## Pay half a Bitcoin, then a short beat of Logan working the salve in; short of coin is a clear line, never a lock.
func _buy_salve() -> bool:
	if not armory.pay_half_btc():
		_say(SALVE_SHORT_LINE, 5.0)
		return false
	_salve_t = 0.0
	_hud.toast("LOGAN'S SALVE · -0.5 BTC", 2.5)
	_say(SALVE_LINE, 5.5)
	if _logan != null:
		_gesture("Greet", 2.5)
	return true


func _tick_salve(delta: float) -> void:
	if _salve_t < 0.0:
		return
	_salve_t += delta
	if _logan != null and _horse != null:
		_logan.face_point(_horse.position)
	if _salve_t >= 3.0:
		_salve_t = -1.0
		armory.treat_horse()
		_horse_state = "lead"                       # F6: patched up, it WALKS to the water and drinks there (it used to lower its head where it stood)
		if _beat == Beat.ROAD:
			_road_objective()


func salve_running() -> bool:
	return _salve_t >= 0.0


# --- K8 (FIX THE SHIT 5, founder 2026-12-15, image6): "The path mustnt change behind Lil Blunt ... Why are you altering the convention
# of the world". Riding into the lake hid and parked the trail; this room drew nothing of it, so the road and the firs he had just ridden
# past were gone when he turned round. The REAL trail's visuals (its road, firs, desert, the bodies he left) stand behind him here, in
# the trail's own place (its lake_transform), exactly as the auction road already keeps the lake behind it. Its frozen copy of this lake
# and the horse it rode (this room's horse carries him now) are hidden while lent; everything goes home when he leaves the lake.
var _trail_lent_from: Node3D
var _trail_lent_root: Node3D
var _trail_lent_visuals: Node3D
var _trail_hidden: Array = []

## Lend the trail he rode in on (its visuals) to stand behind him at the shore. Idempotent.
func adopt_trail(trail: Node3D) -> void:
	if _trail_lent_root != null or trail == null or not trail.has_method("lake_transform"):
		return
	if trail.has_method("has_real_lake") and trail.has_real_lake():
		trail.return_lake()                     # this lake's own visuals may be lent to it (J13): home first, never a cycle
	var visuals: Node3D = trail.get("_visuals")
	if visuals == null or not is_instance_valid(visuals) or _visuals == null:
		return
	_trail_lent_from = trail
	_trail_lent_root = Node3D.new()
	_trail_lent_root.name = "TrailBehindReal"
	_trail_lent_root.transform = (trail.lake_transform() as Transform3D).affine_inverse()
	_visuals.add_child(_trail_lent_root)
	visuals.reparent(_trail_lent_root, false)
	visuals.transform = Transform3D.IDENTITY
	_trail_lent_visuals = visuals
	if trail.has_method("set_standing_at_lake"): trail.set_standing_at_lake(true)   # L5: its floor never lies over this lake's grass
	_trail_hidden.clear()
	for n in [trail.get("_lake_preview"), trail.get("_horse")]:
		if n is Node3D and is_instance_valid(n) and (n as Node3D).visible and visuals.is_ancestor_of(n):
			(n as Node3D).visible = false
			_trail_hidden.append(n)


## Back to the trail: its visuals go home before it is shown again, or before this lake's visuals are lent anywhere else.
func return_trail() -> void:
	if _trail_lent_root == null:
		return
	if is_instance_valid(_trail_lent_from) and is_instance_valid(_trail_lent_visuals):
		_trail_lent_visuals.reparent(_trail_lent_from, false)
		_trail_lent_visuals.transform = Transform3D.IDENTITY
		if _trail_lent_from.has_method("set_standing_at_lake"): _trail_lent_from.set_standing_at_lake(false)
		for n in _trail_hidden:
			if is_instance_valid(n): (n as Node3D).visible = true
		var lp: Variant = _trail_lent_from.get("_lake_preview")      # built while it stood here (hidden): it is the trail's own view again
		if lp is Node3D and is_instance_valid(lp) and not (_trail_lent_from.has_method("has_real_lake") and _trail_lent_from.has_real_lake()):
			(lp as Node3D).visible = true
	_trail_hidden.clear()
	_trail_lent_root.queue_free()
	_trail_lent_root = null
	_trail_lent_visuals = null
	_trail_lent_from = null


## True while the trail stands behind him here (tests).
func has_trail_behind() -> bool:
	return _trail_lent_root != null



## K8: once, on the first frame he is at the lake before Logan has greeted him (a ride in, a walk in, or the seamless hand-over).
var _ridge_asked: bool = false
func _want_ridge_early() -> void:
	if _ridge_asked or _beat != Beat.ARRIVE or after_day88:
		return
	_ridge_asked = true
	prebuild_requested.emit("river_cover")
