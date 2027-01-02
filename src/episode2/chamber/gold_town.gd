class_name GoldTownChamber
extends Ep2Interlude
enum Beat { STREET, OFFICE, TO_BAR, BAR, SQUARE_UP, DRAW, WON, LOOT, JOB, JAIL_TIP, JAIL, TIP, ARMORY, BULL_BACK, BODY, DRINKS, MINISTER2,
	STABLES, GEARED, DONE }

## Explicit load as well as class_name: the headless gates do not rescan the global class cache for a newly added script.
const TOWN_BUMPS = preload("res://src/episode2/actors/ep2_town_bumps.gd")

const BLOOD_FX = preload("res://src/episode2/fx/ep2_blood_fx.gd")

const PANIC_LINES: Array = [
	["MIKE DEAN", "Lord have mercy! What in heaven's name happened out here?"],
	["SHERIFF", "A fair draw, Minister. The stranger called it. The little fella was faster."],
	["MIKE DEAN", "Then somebody had better pray for that poor soul. I'll see to him."],
]
const JOB_LINES: Array = [
	["SHERIFF", "That was some fine shooting, son. Haven't seen a draw that clean in years."],
	["SHERIFF", "I could use a hand like yours. Somebody let the bears hold Fort Knox."],
	["SHERIFF", "Find out who. My prisoner in the jailhouse knows more than he's telling."],
]
const JOB_TO_JAIL_LINES: Array = [
	["SHERIFF", "Come on. I'll walk you over, and you can hear it from him yourself."],
	["LIL BLUNT", "Lead the way, Sheriff."],
]
const ARMORY_SEND_LINES: Array = [
	["SHERIFF", "But get yourself properly armed first. Go see Rich and Utah, down the side lane."],
	["LIL BLUNT", "Rich and Utah. I'm on it, Sheriff."],
]
const LOOT_LINES: Array = [
	["LIL BLUNT", "A Borchardt pistol. And the map to the auction - that's what he wanted a Bitcoin for."],
]
const BULL_BACK_LINES: Array = [
	["INFERNO", "Heard that Gatling clear across town. Figured it had to be you, little man."],
	["INFERNO", "Come on. First whiskey's on me."],
]
const BODY_LINES: Array = [
	["INFERNO", "Evening, Minister."],
	["MIKE DEAN", "Evening, Inferno. Just saying a few words for him."],
	["INFERNO", "So who put a hole in his head?"],
	["LIL BLUNT", "Must've been a bird that had to get rid of the heavy load."],
	["INFERNO", "A bird. Sure it was."],
]
const DRINK_LINES: Array = [
	["BARTENDER", "Two whiskeys, coming right up."],
	["INFERNO", "To the quickest little hand in GoldMine."],
	["LIL BLUNT", "Cheers."],
]
const FLUX_LINES: Array = [
	["INFERNO", "Listen, my cousin Flux needs a hand with his new kettle."],
	["INFERNO", "We'll lie low a little while and meet up later. Stay out of trouble."],
]
const INFERNO_LICENSE_LINES: Array = [
	["INFERNO", "You already got the map off that fool. That'll get you in the door at the auction."],
	["INFERNO", "If you want real weight - lower fees, Builder share, something that actually sits on the vault - go back to Mike Dean. Get a proper Miner's License. Or bond if you've got the ETH. I ain't carrying paper for you."],
]
const MINISTER1_LINES: Array = [
	["MIKE DEAN", "Bull sent you. Looking for a claim."],
	["MIKE DEAN", "We don't hand out paper for free. What you're looking at on the wall are the three licenses that actually sit on the wBTC vault."],
	["MIKE DEAN", "Prospector's is the floor. Then Miner's, then Goldsmith's at the top. Each one carries a bigger floor claim and better perks - pre-order queue, lower trade tax, Builder pool weight."],
	["MIKE DEAN", "You can start with a Prospector's when you're ready, or go the bond route if you want the discount and a real share of the gold. Flip bond gets you NOTE cheaper. Builder bond puts you in the longer pool."],
	["MIKE DEAN", "Sheriff's the one who can walk you through the process once you've got skin in it. Right now you're just a man who walked in with Bull's name. That's not enough for a license."],
]
const MINISTER_WALL_LINE := 1
const MINISTER2_LINES: Array = [
	["MIKE DEAN", "You're back. And you walked out of a street draw with a map and a dead man behind you."],
	["MIKE DEAN", "The map is useful. The license is weight."],
	["MIKE DEAN", "Prospector's gets you on the board. Higher licenses unlock the pre-order queue, cut the trade tax, and put real Builder pool weight behind your name. Everything is backed by the same wBTC vault - floor is real."],
	["MIKE DEAN", "If you've got ETH and want the bigger share, look at a Builder bond. If you just want NOTE at a discount, the Flip bond is open when the round is live."],
	["MIKE DEAN", "Decide what you actually want. Then we can talk numbers. In the meantime, if you need a horse that won't die in the heat, talk to my good friend Dude at the stables. Tell him I sent you."],
	["LIL BLUNT", "Much obliged, Minister."],
]
const LICENSE_TIERS: Array = [
	["PROSPECTOR'S LICENSE", Color(0.72, 0.45, 0.25), "res://src/episode2/extras/town/licenses/tex_license_prospector.jpg"],
	["MINER'S LICENSE", Color(0.75, 0.76, 0.78), "res://src/episode2/extras/town/licenses/tex_license_miner.jpg"],
	["GOLDSMITH'S LICENSE", Color(0.93, 0.74, 0.25), "res://src/episode2/extras/town/licenses/tex_license_goldsmith.jpg"],
]
## The drink itself: Inferno's Stand_and_Drink (the hideout's clip) and Lil Blunt's glass up to the camera, then down.
const FP_DRINK_S := 2.4
const FP_GLASS_DOWN := Vector3(0.16, -0.34, -0.46)          # camera space: the middle of the glass's rim, held low at the bar
const FP_GLASS_LIP := Vector3(0.02, -0.150, -0.290)        # ...at his lips, the lower edge of the view
const FP_GLASS_TILT := deg_to_rad(56.0)                    # the most it tips toward him while he swallows (the base lifts away)
const FP_GLASS_H := 0.10
const FP_SWALLOW_AT := 0.34                                # of FP_DRINK_S: the rim is at his lips
const FP_GLOVE_SIZE := 0.40
const BULL_AT_BAR := Vector3(1.3, 0.0, -7.8)               # Inferno's place at the bar, Lil Blunt on his left (saloon-local)
const BULL_RIFLE_ON_BAR := Vector3(1.75, BAR_TOP_Y, -8.55)
const BULL_GLASS_AT := Vector3(0.62, BAR_TOP_Y, -8.62)
const LOOT_R := 2.4                                         # how close to the body [E] takes the gun and the map
## The stranger's Borchardt: in its holster on his gun-hand hip until the bell (his own frame, metres; the gun side is -x, as in
## COWBOY_HAND_DRAW), barrel down.
const OPP_HOLSTER := Vector3(-0.21, 0.93, 0.04)
const OPP_HOLSTER_ROT := Vector3(PI * 0.5 - 0.12, 0.0, 0.0)
const QUAD_RETURN: Array = [Vector3(96.0, 0.0, 1660.0), Vector3(96.0, 0.0, 1600.0), Vector3(96.0, 0.25, 1597.0), Vector3(96.0, Ep2TownBridge.DECK_TOP, 1556.0),
	Vector3(96.0, Ep2TownBridge.DECK_TOP, 1538.0), Vector3(96.0, 0.25, 1497.0), Vector3(96.0, 0.0, 1494.0), Vector3(60.0, 0.0, 1496.0), Vector3(16.0, 0.0, 1496.0),
	Vector3(16.0, 0.0, 1478.0), Vector3(2.0, 0.0, 1466.0), Vector3(0.0, 0.0, 1452.0), Vector3(-12.0, 0.0, 1453.2)]
const QUAD_PARK_LOCAL := Vector3(-7.8, 0.0, 6.2)           # in the Armory's frame (x along the front, +z out of the door) = world (-12.2, 1461.8)
const MEET_DETOUR := 1.3
const MEET_NEAR := 3.6                                      # m: walking up, this close to Lil Blunt is arrived
const CALL_RANGE := 20.0                                   # the Gatling stand is ~19 m from where he swings off: he calls across the yard
const MINISTER_RUN := 3.1                                  # m/s: his panic run (the CMU run's own stride, 2.44 m/s, plays a little quick)
const MINISTER_RUN_STRIDE := 2.44
const MINISTER_WALK := 1.15
const KNEEL_AT := Vector3(0.95, 0.0, -0.45)                # where the Minister kneels, from the fallen stranger
const BODY_NEAR := 7.5                                     # how close Lil Blunt comes to the body before Inferno speaks
const GATLING_TESTED_HOLD := 1.4                           # seconds after he steps off the crank before Inferno is heard coming

const SHERIFF_MODEL := "res://src/episode2/extras/people/previous_sheriff/sheriff_walk.glb"
const SHERIFF_WALK_STRIDE := 0.81                         # m/s: his Walk clip's own ground speed (stride matching)
const MINISTER_MODEL := "res://src/episode2/assets/town/minister.glb"
const COWBOY_MODEL := "res://src/episode2/assets/town/cowboy.glb"        # the stranger: a HUMAN cowboy (child meshes "Idle" and "Draw")
const COWBOY_DUEL_MODEL := "res://src/episode2/assets/town/cowboy_duel.glb"
const OPP_GRIP_T := 0.1                                    # s into Draw: his hand closes on the holstered gun; from then it carries it
const BARTENDER_MODEL := "res://src/episode2/assets/town/bartender.glb"  # the barman: a human too - the town has no bears
const COWBOY_HEIGHT := 1.84
## His comedy (clips and times from tools/ep2_motion/rig_duel_cowboy.py): the strut to his mark, the neck stretch before the first bell,
## and the gloat when he wins - doubled up laughing, then a jig with the Bitcoin held high.
const OPP_STRUT_SPEED := 1.5
const OPP_STRETCH_S := 3.6
const OPP_CRACK_S := 1.95
const OPP_COIN_S := 2.95                                   # s into Gloat: the Bitcoin comes out of his waistcoat
const OPP_COIN_SIZE := 0.13
const OPP_COIN_AT := Vector3(0.0, 0.066, 0.0)              # in his left hand bone's frame (model units): held in the fingers
const GLOAT_S := 5.5                                       # what Lil Blunt sees of it before the screen fades
const GLOAT_AGAIN_FROM := 1.65                             # a later loss starts here: the roar, then the Bitcoin
const OPP_CLOSE_FOV := 15.0                                # the look at him across the street while he stretches or gloats
const FALLEN_EYE := 0.6                                    # Lil Blunt's eye, knocked down in the dust
const OPP_CRACK := ["res://src/assets/sounds/ep2_film_trestle_snap.mp3", 1.7, -8.0]
const OPP_LAUGHS := [                                      # [s into Gloat, recording, pitch, dB]
	[0.30, "res://src/episode2/extras/audio/town/man_laugh_a.wav", 1.04, 2.0],
	[1.65, "res://src/episode2/extras/audio/town/man_laugh_b.wav", 1.12, 2.0],
	[3.40, "res://src/episode2/extras/audio/town/celebration/cel_yeehaw_m_1.wav", 1.0, 0.0],
	[4.35, "res://src/episode2/extras/audio/town/man_laugh_a.wav", 1.14, 2.0],
]
const COWBOY_HAND_DRAW := Vector3(-0.122, 0.734, 0.315)
const OPP_GUN_GRIP := Vector3(0.0, -0.095, -0.012)
const OPP_DRAW_S := 0.3                                    # the Draw clip: hover -> grip (OPP_GRIP_T) -> clear -> aimed
const BARTENDER_HEIGHT := 1.76
const WHISKEY_MODEL := "res://src/episode2/assets/whiskey_glass.glb"
const COIN_MODEL := "res://src/episode2/assets/btc_coin.glb"
const COIN_FLICK_FROM := Vector3(0.12, -0.22, -0.35)          # camera space: the coin on his thumb, low right
const COIN_FLICK_TURNS := 5.0                                 # end-over-end turns in flight
const SHERIFF_HEIGHT := 1.78
const DUDE_TREATS_WITHIN := 7.0
const ACCOMPLICE_HEIGHT := 1.74
const MINISTER_HEIGHT := 1.65
const MINISTER_STEP := 0.5                               # the low wooden step he stands on behind the counter, so the counter does not hide him
const SHERIFF_MOUTH := Vector3(0.03, 0.855, 0.095)
const MINISTER_STEP_SIZE := Vector2(1.1, 1.16)          # its front edge 0.45 in front of his mark; the back carries his chair
const LICENSE_WALL_AT := Vector3(3.86, 1.55, -6.9)       # the FRONT-most frame (the top tier); lower tiers step towards the back
const LICENSE_WALL_STEP := 0.58                           # along the wall
const LICENSE_WALL_RISE := 0.08                           # the slight diagonal, rising to the top tier
const MINISTER_DESK := Vector3(0.6, 0.0, -5.7)          # Minister Mike Dean behind the certificate counter, the certificate book open
const SHERIFF_OFFICE_AT := Vector3(-2.3, 0.0, -2.9)     # the Sheriff by the stove, where he greets whoever walks in
const OFFICE_LOOK_Z := 1.2                              # office frame, + = street: from here in the Sheriff turns to him, silently
const OFFICE_GREET_HALF := 3.6
const OFFICE_ENTER_Z := -1.6                            # clear of the door and in talking distance: only from here in may an office talk start
const OFFICE_KEEP_Z := -0.5                             # no step takes him further out than this while an office talk runs
const TALK_R := 2.6                                     # m: while a line holds his feet he may still walk up to the speaker, to here
const OFFICE_SPOT := Vector3(0.6, 0.0, -3.4)          # where Lil Blunt stands at the counter
const BAR_SPOT := Vector3(-0.6, 0.0, -7.7)            # at the saloon bar
const BARTENDER_AT := Vector3(-0.8, 0.0, -9.75)
const BAR_BACK_Z := -9.425
const BAR_TOP_Y := 1.2
const OPP_AT_BAR := Vector3(2.5, 0.0, -7.6)
const SHERIFF_SALOON := Vector3(1.4, 0.0, -2.2)           # just inside the saloon door
## The duel in the street (world).
const DUEL_MARK := Vector3(0.0, 0.0, 1417.0)
const OPP_MARK := Vector3(0.0, 0.0, 1432.0)
const WITNESS_MARK := Vector3(-5.4, 0.0, 1424.5)
const DRAW_WAIT_MIN := 1.8
const DRAW_WAIT_MAX := 4.2
const OPP_REACTION := 1.45                            # seconds from the bell to his shot on the first try (the rifle must come up)
const OPP_REACTION_STEP := 0.3                        # ...a little more each time he wins (never a wall)
const OPP_HIT_R := 0.5
const MEET_PATIENCE := 12.0
const RICH_MODEL := "res://src/episode2/assets/town/rich_armory.glb"
const UTAH_MODEL := "res://src/episode2/assets/town/utah_armory.glb"
const RICH_HEIGHT := 1.86
const UTAH_HEIGHT := 1.74
const RICH2_HEIGHT := 1.80
const UTAH2_HEIGHT := 1.85
const RICH2_WALK := 0.76
const UTAH2_WALK := 1.3
const ARMORY_STEP := Ep2ArmoryUpstairs.STEP               # going, rise of the Armory's treads
## In the Armory's local frame (x along the front, -z inside). Rich behind the counter (the sales side), Utah
## working the crates and racks behind him.
const RICH_AT := Vector3(-0.7, 0.0, -5.7)
const UTAH_AT := Vector3(1.3, 0.0, -6.4)
const ARMORY_SPOT := Vector3(0.4, 0.0, -3.1)          # where Lil Blunt stands at the counter
const ARMORY_TRADE_R := 2.4                           # how close he must be for [E] to open the trade
## The lane he is pointed down (world) and the door mouth of the shop.
const LANE_MARK := Vector3(-12.0, 0.0, 1452.0)
## Feel-value prices in Episode 1 crypto coins (F - free to hunt/tune, never a protocol fact).
const PRICE_SNIPER := 3
const PRICE_RIVER_GEAR := 2
const SNIPER_BOX := 10
const RIFLE_BOX := 24
const REVOLVER_BOX := 18

const HOLD_RICH := "hand_l"                            # the bone each man carries the rifle on (Ep2TownFolk.attach_prop matches loosely)
const HOLD_UTAH := "RightHand"
const SHARPS_HOLD_POS := Vector3(0.0, 0.10, 0.02)
const SHARPS_HOLD_ROT := Vector3(0.0, 0.0, 90.0)
const MOUNT_R := 2.6                                   # how close to the post's stand he must be to take the crank
const MOUNT_FOV := 66.0

var _town_col: Dictionary = {}
var _ladder = null
var _ladder_prompt: String = ""
var _hotel: Ep2GrandHotel = null
var _hotel_prompt: String = ""
var _hotel_owns_ground: bool = false
var _night: Ep2HotelNight = null                # the blackout of a night with company
var _assay: Ep2AssayOffice = null
var _upstairs: Ep2ArmoryUpstairs = null               # the Armory's stair and showroom
var _upstairs_owns_ground: bool = false
var _sheriff: Ep2TownFolk = null
var _minister: Ep2TownFolk = null
var _minister_seat: Ep2SeatedSpeaker = null          # his chair behind the counter; null when his rig cannot sit
var _sheriff_delay: float = 0.0
var _sheriff_goes: Array = []                            # where the Sheriff walks once his delay has run out
var _sheriff_smoke: CPUParticles3D = null
var _rich_joint: Ep2RichJoint = null
var _bartender: Ep2TownFolk = null
var _opp: Ep2TownFolk = null
var _revolver: Node3D = null
var _darts: Ep2SaloonDarts = null                     # the BONDS dart board on the saloon's right wall
var _darts_box: Node3D = null                         # his new darts, on their way along the bar to him
var _darts_prompt: String = ""
var _darts_view_k: float = 0.0                        # 0 = his own view, 1 = the throwing view
var _darts_view: Transform3D = Transform3D()
var _darts_fov: float = 40.0
var _barman: Ep2BarmanArms = null                     # B7: the bartender's wipe / lean / pour / slide
var _opp_hand: BoneAttachment3D = null                # B7: the stranger's gun hand (RightHand); the Borchardt rides it from the grip on
var _opp_hold: Transform3D = Transform3D()
var _opp_thigh: int = -1                              # the bone his holster hangs on: the holstered Borchardt rides it
var _opp_thigh_hold: Transform3D = Transform3D()
var _stretch_left: float = 0.0                        # seconds of the neck stretch still to go; the bell waits for it
var _stretched: bool = false                          # once: a redone round goes straight to the wait for the bell
var _gloat_t: float = -1.0                            # seconds into Gloat; below 0 when he is not gloating
var _won_coin: Node3D = null                          # the Bitcoin he holds up
var _opp_voice: AudioStreamPlayer3D = null
var _retaliation_entry: Dictionary = {}
var _glass: Node3D = null
var _coin: Node3D = null
var _coin_flicks: int = 0                             # coins Lil Blunt has flicked at the barman
var _rng := RandomNumberGenerator.new()
var _player_drawn: bool = false
var _draw_state: String = ""                          # "" | "wait" | "go" | "won" | "lost" | "foul"
var _opp_pool: Node3D = null                         # made only after the winning fall has finished
var _draw_t: float = 0.0
var _draw_wait: float = 0.0
var _losses: int = 0
var _fouls: int = 0
var _got_map: bool = false
var _bull_arrived: bool = false
var _end_t: float = -1.0
var _duel_ready: bool = false
var _flash_t: float = 0.0
var _flash: OmniLight3D = null
var _rich: Ep2TownFolk = null
var _utah: Ep2TownFolk = null
var _people: Ep2TownPeople = null                # the townsmen and townswomen on Main Street (streamed extras)
var _rich_brain: Ep2ArmoryBrain = null          # the two-storey Armory only
var _utah_brain: Ep2ArmoryBrain = null
var _shop: Ep2ArmoryShop = null
var _shop_layer: CanvasLayer = null
var _patch_shop: Ep2BudPatchShop = null
var _shop_open: bool = false
var _shop_bought: bool = false
## Rich's line letting Lil Blunt in on the Grand Hotel girls' favour (assets/town-audio.json), and the extra rounds this visit's guns got.
const RICH_COMPANY_LINE := "town_rich_hotel_favour"
const RICH_COMPANY_TEXT := "Well, I'll be. The Grand Hotel girls sent word ahead: whoever keeps them company gets an extra box with every gun, on the house. Must've been some night, partner. Don't tell Utah, he's still waiting on his invitation."
var _company_visit_rounds: int = 0
var _visit_reaction: String = ""                # Rich's one reaction to this visit's trade, spoken when the counter closes
var _town_audio: Ep2TownSoundscape = null
var _bumps: TOWN_BUMPS = null
var _law: Ep2TownLaw = null
var _miners: Ep2BackLotMiners = null
var _stockpile: Node3D = null              # the Stockpile's workers + the Reserve's inspect (streamed: Ep2Extras.STOCKPILE_WORKERS)
const TRAIN_SHOUT_DELAY := 0.55                      # s: his shout comes after the gun's report, not under it
var _train_shout_t: float = 0.0
var _sheriff_says_t: float = 0.0       # seconds left of the Sheriff's line: a passer-by keeps his cold remark until he is done
var _fine_toast_t: float = 0.0
var _fine_toast_text: String = ""
var _stable_yard: Ep2StableYard = null
var _stable_prompt_shown: bool = false
signal stable_voice_requested(line_id: String, voice_id: String)
signal draw_bell_rung
## A post-draw caption was shown (speaker, text) - test evidence for the section 4 lines.
signal captioned(who: String, text: String)
var _geared: bool = false                             # rifle + river gear in hand
var _gear_t: float = -1.0
var _armory_visited: bool = false                     # he found the lane and walked in
var _accomplice: Ep2TownFolk = null
var _jail_visited: bool = false
var _jail_done_t: float = -1.0
var _investigation_open: bool = false                 # the hunt is on: lake -> river -> trains -> Fort Knox
var _spent: int = 0                                   # crypto spent at the counter (test evidence)
## The two hero guns (ep2-armory-guns).
var _gatling: Ep2GatlingPost = null                   # the Colt on its post in the yard (streamed extras; null when they are not mounted)
var _ufo: Ep2UfoAbduction = null                     # the cow and the UFO on the way to Dude (once per save)
var _mounted: bool = false                            # he is at the crank: the bore is his view and his mouse
var _sharps_case: Node3D = null                       # the Sharps in the lit case
var _case: Ep2SharpsCase = null
var _sharps_hand: Node3D = null                       # ...and the same rifle once Rich has lifted it out
var _intro: Ep2ArmoryIntro = null                     # Rich and Utah introduce the two guns
var _intro_asked: bool = false
var _mount_bursts: int = 0                            # bursts fired from the post (test evidence)
var _mouse_before: int = Input.MOUSE_MODE_CAPTURED
## The post-draw (section 4).
var _minister_rigged: bool = false                    # the rigged Mike Dean (streamed): runs, kneels, prays; else the static fallback
var _minister_task: String = ""                       # "" | "panic" (running out) | "asked" | "to_body" | "kneeling"
var _minister_t: float = 0.0
var _panic_done: bool = false
var _won_t: float = 0.0
var _job_said: bool = false
var _gat_tested_t: float = -1.0                       # >= 0 once he has fired the Gatling and stepped off: Inferno's cue
var _armory_t: float = 0.0
var _armory_return: bool = false                      # back at Rich's after the jail, only to gear up for the river
var _quad: Ep2TownQuad = null
var _bull_riding: bool = false
var _bull_task: String = ""
var _meet_wait_t: float = 0.0
var _body_said: bool = false
var _drinks_said: bool = false
var _glass2: Node3D = null
var _got_peacemaker: bool = false
var _opp_gun_real: bool = false                        # the streamed Borchardt is in his holder (not the stand-in)
var _opp_draw_k: float = -1.0                          # the draw's progress, hip to hand; below 0 when not drawing
var _loot_prompt: bool = false
var _jail_sent: bool = false                          # the Sheriff has sent him on to Rich & Utah after the jail
var _fp_glass: Node3D = null                          # Lil Blunt's own glass, on the camera while he drinks
var _drink_due: bool = false                             # his weapon is going down so he can take the glass
var _fp_drink_t: float = -1.0                         # >= 0 while that glass is up
signal bar_sound_played(id: String, at: Vector3)
var _bull_laid: bool = false                          # Inferno has laid his rifle on the bar this visit
var _bull_drank: bool = false
var _fp_gulped: bool = false
var _drinks_done: int = 0                             # drinks taken at the bar (test evidence)
var _license_talk: bool = false                       # the second visit's license / bond close has been heard (no paper changes hands)
var _minister2_said: bool = false
var _talking: String = ""                               # whose line was last begun
var _player_aim: Marker3D = null
var _prisoner_scene: Ep2PrisonerAtBars = null
var _gestures: Dictionary = {}                          # speaker -> Ep2NpcGesture
var _horse_bought: bool = false
var _depart_mounted: bool = false
var _depart_from := Vector3.ZERO
var _depart_by: Vector3 = Vector3.ZERO           # beside the horse, where he throws the saddle on
var _depart_to := Vector3.ZERO
var _depart_index: int = -1
const DEPART_HORSE := Ep2LakeRoad.ORIGIN
## The town -> wood hand-over line (Ep2WorldRoutes: below it the woods room takes him) and how far the town lets him walk toward it.
const WOODS_LINE_Z := 1150.0
const WOODS_RETURN_MIN_Z := 1146.0
## The town room's east edge (x), and the step out round the Reserve's lot (Ep2 stockpile_site: plinth x 34.1..41.9, z 1481.1..1489.9)
## so Lil Blunt can walk right round its back (New Fixes C3). Open desert out there; the scrub keeps clear of it (STOCKPILE_CLEAR).
const EAST_EDGE := 40.0
const RESERVE_LOT_EAST := 44.5
const RESERVE_LOT_Z := Vector2(1477.0, 1494.0)
var _woods_return_open: bool = false

## The wood he rode out of is kept (parked by Ep2WorldRoutes): draw its road and forest north of the ranch and let him walk or ride
## back into it. The town and the wood share world coordinates (Ep2GoldTown.build draws the same street in both).
func open_woods_return(woods: Node3D) -> void:
	if woods == null or not is_instance_valid(woods):
		return
	Ep2WoodsHorizon.adopt(_visuals, woods, Vector3.ZERO, ["ForestFloor"])
	_woods_return_open = true

func woods_return_open() -> bool:
	return _woods_return_open
const PLAYTEST_AT_DUDE := Vector3(2.0, 0.0, 1.5)     # beside his 3 m walk, within talk range of both ends

func _init() -> void:
	title_card = "GOLDMINE"
	music_path = ""                                   # the ride's song carries on into the street (one motion)
	walk_speed = 3.0
	viewmodel_exposure = 0.8                          # desert daylight: the rifle's metal would read cream
	camera_min = Vector3(-300.0, 0.4, 1000.0)
	camera_max = Vector3(300.0, 80.0, 1800.0)

func _chamber_id() -> String:
	return "gold_town"

func _beat_label(b: int) -> String:
	return Beat.keys()[clampi(b, 0, Beat.size() - 1)]

# --- the set ----------------------------------------------------------------------------------------------------------

func _build_room() -> void:
	for s in _build_steps():
		(s as Callable).call()

func _build_steps() -> Array:
	return [_step_light, _step_ground, _step_town, _decode_dart_sound.bind(0), _decode_dart_sound.bind(1), _decode_dart_sound.bind(2),
		_decode_dart_sound.bind(3), _step_desert, _step_auction_far, _step_people_core, _step_people_armory, _step_people_space,
		_step_people_crowd, _step_people_after, _build_back_lot_miners, _step_town_audio, _decode_opening_sound.bind(0), _decode_opening_sound.bind(1),
		_decode_opening_sound.bind(2), _decode_opening_sound.bind(3), _step_ufo_cow, _step_entry_cart]

var _opening_song: AudioStream = null

## A browser decodes a whole recording the first time it is played: the song and the loops he arrives to are decoded here, one a step.
func _decode_opening_sound(i: int) -> void:
	if not OS.has_feature("web"):
		return
	if i == 0 and ResourceLoader.exists(WoodsQuadChamber.TOWN_MUSIC):
		_opening_song = load(WoodsQuadChamber.TOWN_MUSIC)
	var sounds: Array = [_opening_song] + _town_audio.opening_loops()
	var sound: AudioStream = sounds[i] if i < sounds.size() else null
	if sound != null and not AudioServer.is_stream_registered_as_sample(sound):
		AudioServer.register_stream_as_sample(sound)

## The darts' own sounds and the barman's cheer, decoded with the room and not on the first throw.
func _decode_dart_sound(i: int) -> void:
	if not OS.has_feature("web"):
		return
	var sound: AudioStream = null
	if i < 3:
		var path: String = Ep2TownSoundscape.file(["dart_throw", "dart_thunk", "dart_pull"][i])
		sound = load(path) if ResourceLoader.exists(path) else null
	else:
		sound = Ep2TownVoiceBank.stream("town_darts_bull")
	if sound != null and not AudioServer.is_stream_registered_as_sample(sound):
		AudioServer.register_stream_as_sample(sound)
		_dart_sounds.append(sound)

var _dart_sounds: Array[AudioStream] = []

## Set when he starts in the town, with no ride in to bring the farmer's cart: it is built and warmed with the room.
var wants_entry_cart: bool = false
var _entry_cart: Ep2RoadCart = null

func _step_entry_cart() -> void:
	if not wants_entry_cart:
		return
	_entry_cart = Ep2RoadCart.new()
	_visuals.add_child(_entry_cart)
	await _entry_cart.build(WoodsQuadChamber.CART_MODEL, WoodsQuadChamber.CART_SCALE)

## Hands that cart to the farmer's trip; null when the room built none.
func take_entry_cart() -> Ep2RoadCart:
	var cart: Ep2RoadCart = _entry_cart
	_entry_cart = null
	return cart

func _gun_in_the_sun() -> bool:
	return true

func _step_town_audio() -> void:
	_town_audio = Ep2TownSoundscape.new()
	_town_audio.name = "TownSoundscape"
	add_child(_town_audio)
	if _people != null:
		_people.greeted.connect(func(id: String, actor: Ep2TownFolk, count: int) -> void: _town_audio.greet(id, actor, count))
		_people.cold_greeted.connect(_on_person_cold)

func _step_ufo_cow() -> void:
	_ufo = Ep2UfoAbduction.new()
	_visuals.add_child(_ufo)
	await _ufo.build()
	if _town_col.get("props") is Array:
		(_town_col["props"] as Array).append_array(Ep2UfoAbduction.pasture_solids())   # R2: the friend and the hay, solid for good
	if _ufo.cow == null or not (_town_col.get("props") is Array):
		return
	# she is solid while she stands there (the road back into the wood opens her field to him); the solid goes with her
	var solid: Array = [Vector2(Ep2UfoAbduction.COW_AT.x, Ep2UfoAbduction.COW_AT.z), Ep2UfoAbduction.COW_SOLID_R]
	(_town_col["props"] as Array).append(solid)
	_ufo.finished.connect(func() -> void: (_town_col.get("props", []) as Array).erase(solid))

## On his way to Dude: the Minister has sent him (STABLES) or he is at the stables geared up and not yet riding - his first visit only.
func _ufo_on_the_way() -> bool:
	return _beat in [Beat.STABLES, Beat.GEARED] and not _world_revisit and not _depart_mounted

func _tick_ufo(delta: float) -> void:
	if _ufo == null or _ufo.state != "grazing":
		return
	_ufo.step(delta, _player_pos)
	if _ufo.wants_to_start(_camera, _player_pos + Vector3(0.0, eye_height, 0.0), _ufo_on_the_way()):
		_ufo.begin()

func _town_speaker(who: String) -> String:
	return {"RICH": "rich", "UTAH": "utah", "SHERIFF": "sheriff", "ACCOMPLICE": "prisoner", "LIL BLUNT": "lil_blunt",
		"MIKE DEAN": "minister", "DUDE": "dude", "BAM": "bam"}.get(who, who.to_lower())

func _town_line(who: String, text: String) -> void:
	var id: String = Ep2TownVoiceBank.id_for(_town_speaker(who), text)
	if id == "": _keeps(_town_speaker(who), Ep2Speech.read_seconds(text))
	if _hud != null:
		_hud.speech("%s: %s" % [who, text], Ep2Speech.pace(id, text), Ep2Speech.hide_caption(id))
	if id != "": _speak(id)

func _vo_len(id: String) -> float:
	if Ep2TownVoiceBank.LINES.has(id):
		return maxf(0.5, Ep2TownVoiceBank.seconds(id) - 0.25)
	return super._vo_len(id)

## Who keeps Lil Blunt while he speaks to him (Ep2Interlude._kept_by), and until when (`_elapsed`). His answers belong to the talk.
const KEEPERS := ["sheriff", "minister", "dude", "rich"]
const KEEP_BREATH := 0.45                               # s between two lines of one talk
var _keeper: String = ""
var _keep_until: float = 0.0


func _keeps(speaker: String, seconds: float) -> void:
	if speaker in KEEPERS or (speaker == "inferno" and _bull_task == "at_bar"):
		_keeper = speaker
		# Only the speaker's line holds the feet. Replies retain the usual conversation radius.
		if not _beat in [Beat.SQUARE_UP, Beat.DRAW] and (_law == null or not (_law.retaliation.active or _law.blocks_control())):
			_listen_until = _elapsed + seconds
	elif speaker != "lil_blunt" or _elapsed >= _keep_until:
		return
	_keep_until = _elapsed + seconds + KEEP_BREATH


func _kept_by() -> Vector3:
	if _beat in [Beat.SQUARE_UP, Beat.DRAW] or (_law != null and (_law.retaliation.active or _law.blocks_control())):
		return Vector3.INF
	if _assay != null and _assay.keeps_him():
		return _assay.folk.global_position
	if _stable_yard != null and _stable_yard.conversation_active():
		return _stable_yard.dude_position()
	if _elapsed >= _keep_until:
		return Vector3.INF
	var who: Node3D = {"sheriff": _sheriff, "minister": _minister, "rich": _rich, "inferno": _bull}.get(_keeper)
	return who.global_position if who != null and who.visible else Vector3.INF


func _may_walk_up() -> bool:
	var who: Vector3 = _kept_by()
	var gap: float = Vector2(who.x - _player_pos.x, who.z - _player_pos.z).length()
	return who != Vector3.INF and gap > TALK_R


## The Sheriff's or Mike Dean's exchange in the certificate office is under way, and no fight has broken it.
func _office_talk() -> bool:
	return _show_active and (_beat == Beat.OFFICE or (_beat == Beat.MINISTER2 and _minister2_said)) \
		and (_law == null or not (_law.retaliation.active or _law.blocks_control()))


func _kept_near(from: Vector3, to: Vector3) -> Vector3:
	var next: Vector3 = super._kept_near(from, to)
	if _elapsed < _listen_until:
		var who: Vector3 = _kept_by()
		var at := Vector2(who.x, who.z)
		var was: float = at.distance_to(Vector2(from.x, from.z))
		if was <= PRESENCE_R and at.distance_to(Vector2(next.x, next.z)) >= was:
			return from
	if _office_talk() and _office_z(from) <= OFFICE_KEEP_Z and _office_z(next) > OFFICE_KEEP_Z:
		return from
	return next


## How far `p` is out of the certificate office's door plane (negative = inside).
func _office_z(p: Vector3) -> float:
	return (Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Certificates")).affine_inverse() * p).z


func _speak(id: String) -> void:
	_gesture_to(id)
	if not Ep2TownVoiceBank.LINES.has(id):
		_keeps(str(Ep2NpcGesture.line(id).get("speaker", "")), _vo_len(id))
		super._speak(id)
		return
	var line: Dictionary = Ep2TownVoiceBank.LINES[id]
	_keeps(line["speaker"], Ep2Speech.pace(id, line["text"]))
	_give_dialogue_the_floor()
	line_spoken.emit(id)
	if str(Ep2TownVoiceBank.LINES[id].get("speaker", "")) == "inferno": _bull_speaks(id)
	if _minister_seat != null and str(Ep2TownVoiceBank.LINES[id].get("speaker", "")) == "minister":
		_minister_seat.speak(Ep2TownVoiceBank.seconds(id))
	var recording: AudioStream = Ep2TownVoiceBank.stream(id)
	if recording == null: return  # A missing new cast take must not play the retired sheriff instead.
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null: am.play_voice(id, recording)

## The speaker's hands go with his words, and a man the line stings answers with his.
func _gesture_to(id: String) -> void:
	_talking = str(Ep2NpcGesture.line(id).get("speaker", ""))
	if _player_aim != null: _player_aim.position = _player_pos + Vector3.UP
	var gesture: Ep2NpcGesture = _gestures.get(_talking)
	if gesture != null: gesture.play_line(id)
	var hears: Ep2NpcGesture = _gestures.get(Ep2NpcGesture.REACTIONS[id][0]) if Ep2NpcGesture.REACTIONS.has(id) else null
	if hears != null: hears.play_reaction(id)

## Inferno's hands go with his words.
func _bull_speaks(id: String) -> void:
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero") as Ep2BullHero if _bull != null else null
	if hero == null or hero.speak == null: return
	hero.speak.aims = {"Gatling": (_gatling.global_position + Vector3.UP * 1.2) if _gatling != null else Ep2GoldTown.door_world("Bldg_Armory", 1.0),
		"Fallen": _opp.global_position + Vector3.UP * 0.2 if _opp != null else _player_pos, "Office": Ep2GoldTown.door_world("Bldg_Certificates", 0.0) + Vector3.UP * 1.6}
	hero.speak.play_line(id)

func _warm_views() -> Array:
	var eye: Vector3 = Ep2GoldTown.DROP_POINT + Vector3(-2.0, 1.55, 0.0)
	var first: Array = []
	if handoff.has("playtest"):
		first = [{"eye": Ep2StableYard.DUDE_PATH[0] + PLAYTEST_AT_DUDE + Vector3(0.0, eye_height, 0.0),
			"yaw": atan2(-PLAYTEST_AT_DUDE.x, -PLAYTEST_AT_DUDE.z), "pitch": -0.03}]
	return first + [{"eye": eye, "yaw": 0.0, "pitch": -0.03}, {"eye": eye, "yaw": -1.4, "pitch": -0.03}, {"eye": eye, "yaw": 1.4, "pitch": -0.03},
		{"eye": eye, "yaw": PI, "pitch": -0.03}, {"eye": Ep2GoldTown.local_to_world("Bldg_Certificates", Vector3(0.6, 1.55, -2.0)), "yaw": -PI * 0.5, "pitch": 0.0},
		{"eye": Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(0.0, 1.55, -3.0)), "yaw": PI * 0.5, "pitch": 0.0}]

func _step_light() -> void:
	var env := Environment.new()
	_env_node.environment = env
	Ep2GoldTown.apply_desert_grade(env, _sun, 1.0)
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

func _step_ground() -> void:
	var dg := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400.0, 1300.0)
	dg.mesh = pm
	dg.material_override = Ep2GoldTown.desert_ground_mat()
	dg.position = Vector3(0.0, -0.012, 1450.0)
	dg.name = "DesertFloor"
	_visuals.add_child(dg)

func _step_town() -> void:
	_town_col = {}
	for step in Ep2GoldTown.build_steps(_visuals, true, true, _town_col):
		await step.call()
		if Ep2Slice.due(): await Ep2Slice.next()
	_ladder = _town_col.get("ladder")
	_hotel = _town_col.get("hotel")
	if _hotel != null:
		_hotel.town = self
		_hotel.street = _street_way
		_night = Ep2HotelNight.new()
		_night.name = "HotelNight"
		add_child(_night)
	if Ep2Slice.due(): await Ep2Slice.next()
	_darts = Ep2SaloonDarts.build(_visuals)
	_darts.sfx = _town_sfx
	_darts.landed.connect(_on_dart_landed)
	if _camera != null and Ep2Extras.has(Ep2Extras.GUN_HAND):
		# his bar hands are cut and grown while the town loads, so the first sip and the first throw do not stutter
		_build_fp_glass()
		_fp_glass.visible = false
		if Ep2Slice.due(): await Ep2Slice.next()
		_darts.ready_hand(_camera)
		if Ep2Slice.due(): await Ep2Slice.next()
	_upstairs = Ep2ArmoryUpstairs.build(_visuals)
	if _hotel != null:
		_hotel.start_people()
		while _hotel.spawn_pending():
			if Ep2Slice.due(): await Ep2Slice.next()
		_hotel.foreground_call_started.connect(_give_dialogue_the_floor)
	# the counter and the bar are solid (Lil Blunt stands at them, the sheriff and the barman behind)
	var walls: Array = _town_col.get("walls", [])
	for seg in [["Bldg_Certificates", Vector3(-1.45, 0, -4.2), Vector3(2.65, 0, -4.2)], ["Bldg_Saloon", Vector3(-5.1, 0, -8.55), Vector3(3.1, 0, -8.55)]]:
		var a: Vector3 = Ep2GoldTown.local_to_world(str(seg[0]), seg[1])
		var b: Vector3 = Ep2GoldTown.local_to_world(str(seg[0]), seg[2])
		walls.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])
	_town_col["walls"] = walls

func _step_desert() -> void:
	build_town_desert(_visuals)

func _step_auction_far() -> void:
	var far: Node3D = load("res://src/episode2/chamber/ep2_auction_far.gd").new()      # by path: its class would tie the auction road's scripts to the town's
	_visuals.add_child(far)
	await far.build()

## The desert round the town and the lake trail, in the town's frame. The trail builds it too when no live town stands behind it.
static func build_town_desert(parent: Node3D) -> void:
	var m: Array = Ep2GoldTown.desert_meshes()
	var branch: Array = []
	for q in Ep2LakeRoad.branch_points():                  # C7: the auction fork's branch (drawn here too) stays clear, in world terms
		branch.append(Vector2(q.x + Ep2LakeRoad.ORIGIN.x, q.z + Ep2LakeRoad.ORIGIN.z))
	Ep2GoldTown.build_desert(parent, WoodsQuadChamber.RIDE_TRAIL, WoodsQuadChamber.FOREST_END_Z, WoodsQuadChamber.WORLD_END_Z, m[0], m[1],
		Ep2GoldTown.scrub_mat(), Ep2GoldTown.desert_rock_mat(), Ep2GoldTown.TOWN_Z - 260.0, [branch])

## The whole cast in one call (the prebuild runs the five parts on separate frames instead).
func _step_people() -> void:
	_step_people_core()
	_step_people_armory()
	_step_people_space()
	_step_people_crowd()
	_step_people_after()
	_build_back_lot_miners()

## The draw's cast: the Sheriff, the barman, the stranger with his Borchardt, the glass, the coin and the muzzle light.
func _step_people_core() -> void:
	await Ep2Slice.warm(SHERIFF_MODEL)
	await Ep2Slice.warm(Ep2Extras.MINISTER if Ep2Extras.has(Ep2Extras.MINISTER) else MINISTER_MODEL)
	await _build_sheriff()
	if Ep2Slice.due(): await Ep2Slice.next()
	_build_license_wall()
	await Ep2Slice.warm(BARTENDER_MODEL)
	_bartender = Ep2TownFolk.new()
	_bartender.name = "Bartender"
	_visuals.add_child(_bartender)
	_bartender.looping_clips = ["Idle"]
	_bartender.setup(BARTENDER_MODEL, BARTENDER_HEIGHT, Color(0.85, 0.82, 0.74))
	_bartender.position = Ep2GoldTown.local_to_world("Bldg_Saloon", BARTENDER_AT)
	# he faces straight across the bar
	_face_folk(_bartender, Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(BARTENDER_AT.x, 0.0, BAR_SPOT.z)))
	_barman = Ep2BarmanArms.new()
	await _barman.install_sliced(_bartender, BAR_BACK_Z - BARTENDER_AT.z, BAR_TOP_Y)
	if not _barman.installed:
		_barman = null
	await Ep2Slice.warm(COWBOY_DUEL_MODEL if ResourceLoader.exists(COWBOY_DUEL_MODEL) else COWBOY_MODEL)
	_opp = Ep2TownFolk.new()
	_opp.name = "Stranger"
	_visuals.add_child(_opp)
	_opp.ground_fn = Ep2GoldTown.ground_y
	_opp.looping_clips = ["Idle", "Strut", "Hover"]
	_opp.walk_clip = "Strut"
	_opp.walk_clip_speed = OPP_STRUT_SPEED
	_opp.procedural_bob = false
	_opp.floor_true_clips = ["strut", "neckstretch", "gloat"]
	_opp.clip_blend = 0.12
	_opp.setup(COWBOY_DUEL_MODEL if ResourceLoader.exists(COWBOY_DUEL_MODEL) else COWBOY_MODEL, COWBOY_HEIGHT, Color(0.2, 0.17, 0.15), false)
	_dress_duel_cowboy()
	_opp.position = Ep2GoldTown.local_to_world("Bldg_Saloon", OPP_AT_BAR)
	_face_folk(_opp, Ep2GoldTown.local_to_world("Bldg_Saloon", BAR_SPOT + Vector3(0.0, 0.0, -1.5)))
	var temper: Ep2NpcGesture = Ep2NpcGesture.install(_opp, {"Player": _player_aim})
	if temper != null: _gestures["stranger"] = temper
	_revolver = Node3D.new()
	_revolver.name = "Revolver"
	_opp.add_child(_revolver)
	_arm_stranger()
	_holster_revolver()
	if Ep2Slice.due(): await Ep2Slice.next()
	_glass = _prop(WHISKEY_MODEL, 0.11)
	_whiskey_look(_glass)
	_coin = _prop(COIN_MODEL, 0.06)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.8, 0.45)
	_flash.omni_range = 6.0
	_flash.light_energy = 0.0
	_visuals.add_child(_flash)

func _step_people_armory() -> void:
	await Ep2Slice.warm(Ep2Extras.RICH)
	await Ep2Slice.warm(Ep2Extras.UTAH)
	await Ep2Slice.warm(Ep2Extras.GATLING)
	await _build_armory_folk()

## The townspeople's street graph (Ep2TownNavigation, now bucketed: ~0.3 s instead of ~9 s).
func _step_people_space() -> void:
	_people = Ep2TownPeople.new()
	await _people.configure_space(_town_col)

func _step_people_crowd() -> void:
	_people.begin_build(_visuals)
	await _people.add_roster(_visuals, 0, Ep2TownPeople.ROSTER.size())
	_people.finish_build()

## The jail, the shopkeepers, Inferno (hidden until he rides back) and the town law.
func _step_people_after() -> void:
	await Ep2Slice.warm(Ep2Extras.PRISONER)
	_build_jail_folk()
	if Ep2Slice.due(): await Ep2Slice.next()
	await _build_shopkeepers()
	await Ep2Slice.warm(Ep2AssayOffice.MODEL)
	_assay = Ep2AssayOffice.build(_visuals, self)
	if Ep2Slice.due(): await Ep2Slice.next()
	if _bull == null:
		_bull = _build_bull(Ep2GoldTown.door_world("Bldg_B", 0.8), PI * 0.5)
		_bull.visible = false
	if _bull != null and _town_col.get("props") is Array:
		_bull.obstacles = _town_col["props"]
		_bull.walls = _town_col.get("walls", [])
	if Ep2Slice.due(): await Ep2Slice.next()
	_law = Ep2TownLaw.new()
	_law.name = "TownLaw"
	add_child(_law)
	await _law.setup(self)

func _build_back_lot_miners() -> void:
	if _miners != null and is_instance_valid(_miners): _miners.queue_free()
	_miners = Ep2BackLotMiners.new()
	_miners.name = "BackLotMiners"
	_visuals.add_child(_miners)
	_miners.speech_walls = _town_col.get("walls", [])
	_miners.set_process(false)          # nobody works before the whole crew stands
	await _miners.build_sliced()
	_miners.set_process(true)
	if _town_col.has("props"):
		(_town_col["props"] as Array).append_array(_miners.circles)
	if _stockpile != null and is_instance_valid(_stockpile): _stockpile.queue_free()
	_stockpile = null
	if Ep2Extras.has(Ep2Extras.STOCKPILE_WORKERS) and _town_col.has("props"):
		_stockpile = load(Ep2Extras.STOCKPILE_WORKERS).new()
		_stockpile.name = "StockpileWorkers"
		_visuals.add_child(_stockpile)
		_stockpile.set_process(false)          # nobody works before the whole crew stands
		await _stockpile.build_sliced(_town_col["props"], self)
		_stockpile.set_process(true)

const SHOPKEEPERS: Array = [["Bldg_A", Ep2Extras.SHOPKEEPER_GENERAL, 1.66], ["Bldg_B", Ep2Extras.SHOPKEEPER_HOTEL, 1.68]]
var _shopkeepers: Array = []                          # [piece, Ep2TownFolk]

func _build_shopkeepers() -> void:
	_shopkeepers.clear()
	for row in SHOPKEEPERS:
		var piece: String = str(row[0])
		var spots: Dictionary = Ep2GoldTown.shop_spots(piece)
		if spots.is_empty() or not Ep2Extras.has(str(row[1])):
			continue
		await Ep2Slice.warm(str(row[1]))
		var k := Ep2TownFolk.new()
		k.name = "Shopkeeper_" + piece
		k.looping_clips.assign(["Idle"])
		k.clip_blend = 0.25
		_visuals.add_child(k)
		if not k.setup(str(row[1]), float(row[2]), Color(0.3, 0.25, 0.2)) or not k.has_clips():
			k.queue_free()
			continue
		k.procedural_bob = false
		k.use_height = true                            # the shop's plank floor
		k.ground_fn = Ep2GoldTown.ground_y
		var at: Vector3 = spots["face"]
		k.place(Vector3(at.x, Ep2GoldTown.shop_floor_y(piece, at), at.z))
		k.face_point(spots["counter"])
		k.rotation.y = k.facing
		k.hold_clip("Idle")
		_shopkeepers.append([piece, k])
		if piece == JAM_SHOP:
			_build_jam_shop(k)
		if piece == BATH_HOUSE.PIECE and Ep2ShopFit.ready():
			_bath = BATH_HOUSE.new()
			_bath.setup(self, k, _visuals)

const BATH_HOUSE := preload("res://src/episode2/chamber/ep2_bath_house.gd")
var _bath: BATH_HOUSE = null

const JAM_SHOP := "Bldg_A"
const JAM_COUNTER := preload("res://src/episode2/chamber/ep2_jam_counter.gd")
const JAM_LINES := ["town_store_jam_0", "town_store_jam_1"]
const JAM_COUNTER_R := 1.7                            # how near the counter's customer spot he must be for her second line
var _jam_display = null
var _jam_voice: AudioStreamPlayer3D = null
var _jam_keeper: Ep2TownFolk = null
var _jam_said: Array = []                             # line ids she has said (evidence for tests)
var _jam_wait: float = 0.0

const SERVICE := preload("res://src/episode2/chamber/ep2_service.gd")
const JAM_JAR := "Jar_PEACH_9"                        # the jar she sells: the one nearest the customer
const JAM_STEP := Vector3(-0.27, 0.0, 0.0)            # counter frame: her step toward the jar, her hips stay behind the counter's edge
const JAM_LEAN := 0.32                                # rad: how far she leans over the counter to reach it
const JAM_HOP := 3.6                                  # m/s: the leap for joy, 0.43 m high (a jump is JUMP_VELOCITY)
const JAM_LEAP_AT := 3.3                              # seconds into the sale: he savours it, then leaps
const JAM_YUM := ["jam_lb_yum_0", "jam_lb_yum_1"]     # what he says of it, turn about
var _jam_eaten := 0
var _jam_order := SERVICE.new()                       # one jar per visit to the counter
var _jam_t := -1.0                                    # >= 0: seconds into the sale (reach, hand over, eat, hop); he has no controls
var _jam_prompt := false
var _jam_stock: Node3D                                # the jar on the counter, hidden while its copy is handed over
var _jam_jar: Node3D
var _jam_ik: SkeletonIK3D
var _jam_home: Vector3
var _jam_focus := false                               # he is in her shop and nobody else has the floor

func _at_jam_counter() -> bool:
	if not is_instance_valid(_jam_keeper) or not _in_room(JAM_SHOP, -0.4):
		return false
	var p := Ep2GoldTown.world_to_local(JAM_SHOP, _player_pos) - JAM_COUNTER.COUNTER
	return p.z > 0.25 and Vector2(p.x, p.z - 0.95).length() < JAM_COUNTER_R

func _jam_offer() -> bool:
	return _jam_focus and _at_jam_counter() and _free_to_act() and not _jam_order.committed \
		and _player_pos.y <= _ground_y + 0.01 and _vel_y == 0.0 and not _at_darts() and not _climbing()

func _jam_price() -> String:
	return "1/888 BTC (~%s BTC)" % GameManager.coin_text(SERVICE.JAM_PRICE)

## [E] / INTERACT at her counter. True when the press was hers (sold, refused, or already serving).
func _jam_try() -> bool:
	if _jam_t >= 0.0:
		return true
	if not _jam_prompt or not _jam_offer():
		return false
	if GameManager.purse_btc_balance() < SERVICE.JAM_PRICE:
		_hud.toast("Not enough BTC for jam - " + _jam_price(), 2.0)
		return true
	if not _prepare_jam():
		_hud.toast("Jam unavailable", 1.5)
		return true
	_jam_t = 0.0
	if not _jam_order.charge(GameManager, SERVICE.JAM_PRICE, is_instance_valid(_jam_jar)):
		_hud.toast("Could not save purchase - no BTC spent", 2.0)
		_finish_jam()
		return true
	_jam_hush()
	_jam_stock.hide()
	_jam_jar.show()
	_jam_ik.start()
	set_aim(false)
	look_toward(to_local(_jam_stock.global_position) + Vector3.UP * 0.18, 5.0)
	_hud.toast("Homemade jam - " + _jam_price(), 2.0)
	return true

## She breaks off to serve him: her line fades, so it never runs under his own.
func _jam_hush() -> void:
	if _jam_wait <= 0.0:
		return
	_jam_wait = 0.0
	var level: float = _jam_voice.volume_db
	var fade := create_tween()
	fade.tween_property(_jam_voice, "volume_db", -40.0, 0.3)
	fade.tween_callback(func() -> void:
		_jam_voice.stop()
		_jam_voice.volume_db = level)

func _prepare_jam() -> bool:
	if not is_instance_valid(_jam_display) or not is_instance_valid(_camera) or not Ep2Extras.has(Ep2Extras.GUN_HAND):
		return false
	_jam_stock = _jam_display.get_node_or_null(JAM_JAR) as Node3D
	var rigs := _jam_keeper.find_children("*", "Skeleton3D", true, false)
	if rigs.is_empty() or _jam_stock == null:
		return false
	var skel := rigs[0] as Skeleton3D
	var wrist: int = Ep2BackLotMiners._bone(skel, ["righthand", "hand_r", "r_hand", "handr"])
	if wrist < 0:
		return false
	var root: int = wrist
	for i in 3:
		root = skel.get_bone_parent(root)
		if root < 0:
			return false
	var glove: Node3D = Ep2LilBluntArms.glove(false)
	if glove == null:
		return false
	_jam_home = _jam_keeper.position
	_jam_ik = SkeletonIK3D.new()
	_jam_ik.root_bone = skel.get_bone_name(root)
	_jam_ik.tip_bone = skel.get_bone_name(wrist)
	_jam_ik.override_tip_basis = false
	_jam_ik.interpolation = 0.0
	skel.add_child(_jam_ik)
	_jam_jar = _jam_stock.duplicate() as Node3D
	_jam_jar.top_level = true
	_camera.add_child(_jam_jar)
	_jam_jar.global_transform = _jam_stock.global_transform
	_jam_jar.hide()
	glove.name = "JamGrip"
	glove.scale = Vector3.ONE * FP_GLOVE_SIZE
	var radius := (JAM_COUNTER.JAR_R + 0.002) / FP_GLOVE_SIZE
	Ep2LilBluntArms.mend_finger(glove, false)
	Ep2LilBluntArms.open_round(glove, false, radius)
	Ep2LilBluntArms.line_fist(glove, false, radius)
	_jam_jar.add_child(glove)
	Ep2ArmoryGunView._regrip(glove, Vector3.ZERO, Vector3(0.62, -0.52, 0.58), Vector3.UP)
	var eye: Vector3 = (Transform3D(Basis(), FP_GLASS_LIP) * glove.transform).affine_inverse() * Vector3.ZERO
	Ep2LilBluntArms.grow_forearm(glove, false, eye - Ep2LilBluntArms.mouth(false), 1.8, Ep2ArmoryGunView.HAND_FOREARM)
	glove.hide()
	return true

func _finish_jam() -> void:
	if is_instance_valid(_jam_ik):
		_jam_ik.stop()
		_jam_ik.queue_free()
	if is_instance_valid(_jam_jar):
		_jam_jar.queue_free()
	if is_instance_valid(_jam_stock):
		_jam_stock.show()
	if is_instance_valid(_jam_keeper):
		_jam_keeper.position = _jam_home
		_jam_keeper.rotation.x = 0.0
	_jam_t = -1.0
	release_look()

func _step_jam_order(delta: float) -> void:
	if _jam_t < 0.0:
		if _jam_order.committed and not _at_jam_counter():
			_jam_order = SERVICE.new()
		return
	if not _jam_focus or not is_instance_valid(_jam_ik) or not is_instance_valid(_jam_jar):
		_finish_jam()
		return
	var before := _jam_t
	_jam_t += delta
	var t := _jam_t
	var reach := smoothstep(0.0, 0.55, t) * (1.0 - smoothstep(1.06, 1.56, t))
	var xf := _jam_stock.global_transform
	_jam_keeper.position = _jam_home + xf.basis * JAM_STEP * reach
	_jam_keeper.rotation.x = JAM_LEAN * reach
	var offer := xf.origin + xf.basis * Vector3(0.10, 0.23, 0.10) * smoothstep(0.55, 1.03, t)
	_jam_ik.target = Transform3D(Basis(), offer + xf.basis * Vector3(-0.035, 0.0, -0.09))
	_jam_ik.interpolation = reach
	var lift := smoothstep(1.10, 1.83, t)
	var swallow := smoothstep(1.8, 2.06, t) * (1.0 - smoothstep(2.18, 2.42, t))
	var down := smoothstep(2.27, 2.66, t)
	var lip := FP_GLASS_LIP + Vector3(0.23, -0.36, -0.12) * down
	var taste: Transform3D = _camera.global_transform * Transform3D(Basis(Vector3.RIGHT, FP_GLASS_TILT * swallow), lip)
	_jam_jar.global_transform = Transform3D(xf.basis, offer).interpolate_with(taste, lift)
	_jam_jar.get_node("JamGrip").visible = t >= 1.04
	_jam_jar.get_node("Cloth").visible = t < 1.48
	_jam_jar.get_node("Jam").scale.y = 1.0 - 0.4 * smoothstep(1.85, 2.18, t)
	if before < 2.0 and t >= 2.0:
		_town_sfx("whiskey_gulp")
	if before < 2.3 and t >= 2.3:
		Ep2LbSays.say(self, JAM_YUM[_jam_eaten % JAM_YUM.size()])
		_jam_eaten += 1
	if before < 2.64 and t >= 2.64:
		_jam_jar.hide()
	if before < JAM_LEAP_AT and t >= JAM_LEAP_AT:
		_vel_y = JAM_HOP
	if t >= JAM_LEAP_AT + 0.3 and _player_pos.y <= _ground_y + 0.001 and _vel_y <= 0.0:
		_finish_jam()

func _build_jam_shop(keeper: Ep2TownFolk) -> void:
	_jam_keeper = keeper
	_jam_order = SERVICE.new()
	_jam_said.clear()
	_jam_wait = 0.0
	if _jam_display != null and is_instance_valid(_jam_display):
		_jam_display.queue_free()
	_jam_display = JAM_COUNTER.build(_visuals)
	_jam_voice = AudioStreamPlayer3D.new()
	_jam_voice.name = "Voice"
	_jam_voice.bus = "SFX"
	_jam_voice.unit_size = 6.0
	_jam_voice.max_distance = 30.0
	_jam_voice.position = Vector3(0.0, 1.5, 0.0)
	keeper.add_child(_jam_voice)

func _tick_jam_shop(delta: float) -> void:
	if _jam_keeper == null or not is_instance_valid(_jam_keeper):
		return
	_jam_wait = maxf(0.0, _jam_wait - delta)
	if not _jam_focus or _jam_wait > 0.0 or _jam_t >= 0.0 or Ep2LbSays.busy(self):
		return
	var id: String = ""
	if not _jam_said.has(JAM_LINES[0]):
		id = JAM_LINES[0]                              # walk-in
	elif not _jam_said.has(JAM_LINES[1]):
		var at: Vector3 = Ep2GoldTown.shop_spots(JAM_SHOP).get("counter", Vector3.INF)
		if Vector2(_player_pos.x - at.x, _player_pos.z - at.z).length() < JAM_COUNTER_R:
			id = JAM_LINES[1]                          # at her counter, looking at the jars
	if id == "":
		return
	_jam_said.append(id)
	var take: AudioStream = Ep2TownVoiceBank.stream(id)
	_jam_wait = Ep2Speech.pace(id, str(Ep2TownVoiceBank.LINES.get(id, {}).get("text", "")))
	if take != null:
		Ep2Speech.play_3d(_jam_voice, take, _jam_keeper.position.distance_to(_player_pos))
	if _hud != null:
		var text: String = str(Ep2TownVoiceBank.LINES.get(id, {}).get("text", ""))
		_hud.speech("Storekeeper: %s" % text, _jam_wait, Ep2Speech.hide_caption(id))

func get_jam_shop() -> Dictionary:
	return {"display": _jam_display, "keeper": _jam_keeper, "said": _jam_said, "voice": _jam_voice}

## Behind the counter: she turns to Lil Blunt while he is in her shop, else back to the counter (a customer's place).
func _tick_shopkeepers(delta: float) -> void:
	for row in _shopkeepers:
		var piece: String = row[0]
		var k: Ep2TownFolk = row[1]
		k.face_point(_player_pos if _in_room(piece, -0.4) else Ep2GoldTown.shop_spots(piece).get("counter", k.position))
		k.step(delta)
	_tick_jam_shop(delta)

func get_shopkeepers() -> Array:
	return _shopkeepers.map(func(r: Array) -> Ep2TownFolk: return r[1])

func _build_armory_folk() -> void:
	if Ep2GoldTown.armory_v2 and Ep2Extras.has(Ep2Extras.RICH) and Ep2Extras.has(Ep2Extras.UTAH):
		await _build_armory_folk_v2()
		return
	_rich = Ep2TownFolk.new()
	_rich.name = "Rich"
	_visuals.add_child(_rich)
	_rich.setup(RICH_MODEL, RICH_HEIGHT, Color(0.30, 0.20, 0.13))
	_rich.position = Ep2GoldTown.local_to_world("Bldg_Armory", RICH_AT)
	_face_folk(_rich, Ep2GoldTown.local_to_world("Bldg_Armory", ARMORY_SPOT))
	_utah = Ep2TownFolk.new()
	_utah.name = "Utah"
	_visuals.add_child(_utah)
	_utah.setup(UTAH_MODEL, UTAH_HEIGHT, Color(0.28, 0.33, 0.34))
	_utah.position = Ep2GoldTown.local_to_world("Bldg_Armory", UTAH_AT)
	_face_folk(_utah, Ep2GoldTown.local_to_world("Bldg_Armory", Vector3(1.6, 0.0, -3.0)))
	# Rich works the claim book at the counter, Utah stands loose beside the racks (authored clips).
	_rich.hold_clip("Counter")
	_utah.hold_clip("Idle")
	_build_shop()

func _build_armory_folk_v2() -> void:
	var xf: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Armory"))
	_rich = Ep2TownFolk.new()
	_rich.name = "Rich"
	_visuals.add_child(_rich)
	_rich.setup(Ep2Extras.RICH, RICH2_HEIGHT, Color(0.30, 0.20, 0.13))
	if Ep2Slice.due(): await Ep2Slice.next()
	_utah = Ep2TownFolk.new()
	_utah.name = "Utah"
	_visuals.add_child(_utah)
	_utah.setup(Ep2Extras.UTAH, UTAH2_HEIGHT, Color(0.28, 0.33, 0.34))
	if Ep2Slice.due(): await Ep2Slice.next()
	preload("res://src/episode2/actors/ep2_armory_pose.gd").install(_rich)
	if Ep2Slice.due(): await Ep2Slice.next()
	preload("res://src/episode2/actors/ep2_armory_pose.gd").install(_utah)
	if Ep2Slice.due(): await Ep2Slice.next()
	Ep2StrideWalk.install(_rich, RICH2_WALK, ARMORY_STEP)
	if Ep2Slice.due(): await Ep2Slice.next()
	Ep2StrideWalk.install(_utah, UTAH2_WALK, ARMORY_STEP)
	if Ep2Slice.due(): await Ep2Slice.next()
	for man in [_rich, _utah]: man.ease_m = 0.35
	_utah.max_turn_deg_s = 300.0
	preload("res://src/episode2/actors/ep2_armory_pose.gd").install_rifle(_rich)
	if Ep2Slice.due(): await Ep2Slice.next()
	_rich_joint = Ep2RichJoint.light(_rich)
	_rich.ground_fn = Ep2GoldTown.ground_y          # boots on the porch boards, the steps and the shop floor
	_utah.ground_fn = Ep2GoldTown.ground_y
	_rich_brain = Ep2ArmoryBrain.new()
	_rich_brain.walk_speed = RICH2_WALK
	_rich_brain.setup("rich", _rich, xf, _brain_spots(), "counter_rich", 7101)
	_utah_brain = Ep2ArmoryBrain.new()
	_utah_brain.walk_speed = UTAH2_WALK
	_utah_brain.setup("utah", _utah, xf, _brain_spots(), "bench", 7202)
	_rich_brain.other = _utah_brain
	_utah_brain.other = _rich_brain
	for man in [_rich, _utah]:
		_minds_the_others(man, func(p: Vector3) -> bool: return Ep2ArmoryBrain.clear_at(xf.affine_inverse() * p))
	if Ep2Slice.due(): await Ep2Slice.next()
	_build_shop()
	if Ep2Slice.due(): await Ep2Slice.next()
	_build_guns()

## The trade counter itself: hidden until [E] at the counter (or a touch of BUY). Leather and brass,
## the same cabinet as the personal armory, and it only ever raises `buy_requested`.
func _build_shop() -> void:
	_shop = Ep2ArmoryShop.new()
	_shop.name = "ArmoryShop"
	_shop_layer = CanvasLayer.new()
	_shop_layer.name = "ArmoryShopLayer"
	_shop_layer.layer = 24
	add_child(_shop_layer)
	_shop_layer.add_child(_shop)
	_shop_layer.process_mode = Node.PROCESS_MODE_ALWAYS       # the tree pauses while the trade is up
	_shop.process_mode = Node.PROCESS_MODE_ALWAYS
	_shop.buy_requested.connect(_on_buy_requested)
	_shop.closed.connect(_close_shop)
	_shop.hide()

# --- the two hero guns (Sharps 1874, Colt Gatling) --------------------------------------------------------------------------

## The spots the two men walk between: the building's own Spot_ empties plus the Gatling post in the yard (building-local frame).
func _brain_spots() -> Dictionary:
	var sp: Dictionary = Ep2GoldTown.armory_spots.duplicate()
	sp["gatling_stand"] = Ep2GoldTown.GATLING_POST + Vector3(-Ep2GoldTown.GATLING_STAND_BACK, 0.0, 0.0)
	sp["gatling_look"] = Ep2GoldTown.GATLING_POST + Vector3(-1.1, 0.0, -2.0)
	sp["case_reach"] = Ep2SharpsCase.REACH_SPOT                     # beside the lit case, where his arm reaches the rifle's grip
	return sp

## The Sharps in the lit case (and a second instance for Rich's hand), the Gatling on its post in the yard with its plates, and the introduction that
## ties them to Rich and Utah. All of it is streamed art (Ep2Extras): where it is not mounted the Armory simply plays as before.
func _build_guns() -> void:
	var xf: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Armory"))
	_sharps_case = _visuals.find_child("Arm2_Sharps_Bldg_Armory", true, false) as Node3D
	# the rifle he lifts IS the case rifle (the scoped showcase Sharps), under a glass lid that opens; without the stream the kit rifle stays
	_case = Ep2SharpsCase.new()
	_case.name = "SharpsCase"
	_visuals.add_child(_case)
	if _case.setup(xf, _rich, _visuals.find_child("Arm2_CaseLid_Bldg_Armory", true, false) as Node3D, _sharps_case):
		_sharps_case = _case.rifle
	else:
		_case.queue_free()
		_case = null
	if Ep2Extras.has(Ep2Extras.GATLING):
		var post_w: Vector3 = xf * Ep2GoldTown.GATLING_POST
		var fwd: Vector3 = xf.basis * Vector3.RIGHT
		_gatling = Ep2GatlingPost.new()
		_gatling.name = "GatlingPost"
		_visuals.add_child(_gatling)
		_gatling.position = post_w
		if _gatling.build(Ep2Extras.GATLING, atan2(fwd.x, fwd.z)):
			_gatling.round_fired.connect(_on_gatling_round)
			_gatling.round_traced.connect(_on_gatling_trace)
			var face: Vector3 = post_w + Vector3(0.0, 1.2, 0.0)
			for pl in Ep2GoldTown.GATLING_PLATES:
				_gatling.add_plate(xf * (pl as Vector3), face)
			for bl in Ep2GoldTown.GATLING_BALES:
				_gatling.add_bale(xf * (bl as Vector3), face)
			var bill_path: String = Ep2TownPosters.DIR + "poster_jack_hammer.png"
			if Ep2Extras.has(bill_path):
				var at: Vector3 = xf * Ep2GoldTown.GATLING_BILLBOARD
				var bi: int = _gatling.add_billboard(at, post_w, Ep2GoldTown.GATLING_BILLBOARD_SIZE, load(bill_path) as Texture2D)
				if bi >= 0 and _town_col.has("props"):
					var board: Node3D = _gatling.targets[bi]["node"]
					for x in [-2.0, 2.0]:
						var foot: Vector3 = board.to_global(Vector3(x, -at.y, -0.08))
						(_town_col["props"] as Array).append([Vector2(foot.x, foot.z), 0.22])
			if _town_col.has("props"):
				(_town_col["props"] as Array).append([Vector2(post_w.x, post_w.z), 0.85])
		else:
			_visuals.remove_child(_gatling)
			_gatling.free()
			_gatling = null
	if _rich_brain == null or _utah_brain == null:
		return
	_intro = Ep2ArmoryIntro.new()
	_intro.rich = _rich_brain
	_intro.utah = _utah_brain
	_intro.gatling = _gatling
	_intro.sharps_price = int(Ep2ArmoryState.shop_item("sniper").get("price", PRICE_SNIPER))
	if _case != null:
		_intro.case_point = _case.face_point()
		_intro.reach_spot = "case_reach"
	_intro.voice_seconds = func(who: String, text: String) -> float: return Ep2Speech.pace(Ep2TownVoiceBank.id_for(_town_speaker(who), text), text)
	if _gatling != null and _gatling.plate_count() > 0:
		var first: Dictionary = _gatling.targets[0]
		_intro.demo_target = (first["node"] as Node3D).position + _gatling.position + Vector3(0.0, 1.22, 0.0)
	_intro.said.connect(func(who: String, text: String, _secs: float) -> void: _town_line(who, text))
	_intro.objective_changed.connect(_on_intro_objective)
	_intro.sharps_lifted.connect(_on_sharps_lifted)
	_intro.finished.connect(_on_intro_finished)

func _on_intro_objective(text: String) -> void:
	if _hud != null and _beat == Beat.ARMORY:
		var fallback: String = "Trade with Rich at the counter [E]." if TouchUi.keys_shown() else "Trade with Rich at the counter."
		_hud.objective = text if text != "" else fallback

func _on_intro_finished() -> void:
	_on_intro_objective("")

## Rich lifts the Sharps out of the lit case into his hand (the case rifle hides), or locks it back. Without a hand bone the rifle simply stays in the case.
func _on_sharps_lifted(in_hand: bool) -> void:
	if _case != null:
		if in_hand:
			_case.give_to_hand()
		else:
			_case.take_from_hand()
		return
	if not in_hand:
		if _rich != null:
			_rich.drop_prop("Sharps")
		if _sharps_case != null:
			_sharps_case.visible = true
		return
	if _rich == null:
		return
	var rifle: Node3D = preload("res://src/episode2/actors/ep2_armory_pose.gd").attach_rifle(_rich)
	if rifle != null:
		if _sharps_case != null:
			_sharps_case.visible = false

## The introduction starts when he walks up to the counter, and ends (guns put away, both men back at work) if the beat moves on.
func _tick_armory_guns(delta: float) -> void:
	if _intro == null:
		return
	if _show_active: return
	# A completed purchase may skip the rest of the demonstration, after the current
	# recorded sentence finishes, rather than cutting a man off mid-word.
	if _gear_t >= 0.0 and _intro.is_busy() and _intro._line_t <= delta:
		_intro.cancel()
	if _hold > 0.0 and not _intro.is_busy(): return
	if not _intro_asked and _at_armory_counter() and _gear_t < 0.0:
		_intro_asked = true
		_intro.begin()
	_intro.mounted = _mounted
	_intro.player_bursts = _mount_bursts
	_intro.customer_in_shop = _in_room("Bldg_Armory", 0.0)
	_intro.trading = _shop_open or _hold > 0.0 or (_town_audio != null and _town_audio.has_queued())
	_intro.at_counter = _before_rich()
	_intro.step(delta, _player_pos)
	if _case != null:
		_case.update(_intro.stage, _intro.stage_time())

func skip_armory_intro() -> void:
	_intro_asked = true
	if _intro != null:
		_intro.skip()

## Step away from the crank and put the guns away (the beat moved on, or the room is being left).
func _end_guns() -> void:
	if _mounted:
		_dismount()
	if _intro != null:
		_intro.cancel()

func _can_mount() -> bool:
	if _gatling == null or _mounted or _beat != Beat.ARMORY or has_player_control() == false:
		return false
	if _intro != null and not _intro.mount_allowed():
		return false
	return _player_pos.distance_to(_gatling.stand_position()) < MOUNT_R

func _mount() -> void:
	_mounted = true
	_move_input = Vector2.ZERO
	_run_input = false
	_moving = false
	set_aim(false)
	var st: Vector3 = _gatling.stand_position()
	_player_pos = Vector3(st.x, _ground_y, st.z)
	_gatling.clear_sight_ray()
	_look_yaw = _gatling.aim_yaw                    # he takes the crank with the bore where it points (the arc is the gun's, not his old view)
	_look_pitch = _gatling.aim_pitch
	if _hud != null:
		_hud.set_search_prompt("")
		_hud.toast("THE COLT GATLING - click to fire, [E] to step away", 3.2)

func _dismount() -> void:
	_mounted = false
	if _gatling != null:
		_gatling.cease()
		_gatling.clear_sight_ray()
		_look_yaw = _gatling.aim_yaw
		_look_pitch = clampf(_gatling.aim_pitch, FPS_PITCH_MIN, FPS_PITCH_MAX)

func is_mounted() -> bool: return _mounted
func get_gatling() -> Ep2GatlingPost: return _gatling
func get_intro() -> Ep2ArmoryIntro: return _intro

## Keep the player's approach frames clear of unrelated world-building and saving.
func armory_approach_in_progress() -> bool:
	return _intro != null and _intro.stage in [Ep2ArmoryIntro.Stage.GATLING_WALK,
		Ep2ArmoryIntro.Stage.GATLING_WAIT, Ep2ArmoryIntro.Stage.GATLING_DEMO]
func mount_bursts() -> int: return _mount_bursts

# --- mounted mode: the crank is his view, his mouse and his trigger; everything else about walking and the rifle waits -------------

func look(relative: Vector2) -> void:
	if has_player_control():
		_yield_glance(relative)
	if _mounted and has_player_control() and _gatling != null:
		_gatling.aim_delta(relative)
		_look_yaw = _gatling.aim_yaw
		_look_pitch = _gatling.aim_pitch
		return
	if _climbing() and has_player_control():
		# on the rungs he faces the ladder (the climb turns him); the mouse still tilts his head up the ladder or down at the street
		_look_pitch = clampf(_look_pitch - relative.y * LOOK_SENSITIVITY, FPS_PITCH_MIN, FPS_PITCH_MAX)
		return
	if _at_darts():
		if has_player_control():
			_darts.aim_by(relative, LOOK_SENSITIVITY * 0.4)
		return
	super(relative)

func _move_player(delta: float) -> void:
	if _mounted or _depart_mounted or _climbing():
		_moving = false
		return
	if _at_darts():
		var at: Vector3 = _darts.stand_at()
		_player_pos = Vector3(at.x, _player_pos.y, at.z)
		_moving = _darts.walking()
		if _move_input.length() > 0.5 and _darts.phase == Ep2SaloonDarts.Phase.AIM:
			_darts.leave()                                 # walking off ends the game
		return
	super(delta)

func _can_jump() -> bool:
	return not _mounted and not _climbing() and not _at_darts()

func _on_foot() -> bool:
	return not _mounted and not _depart_mounted and not _climbing()

func _foot_surface() -> String:
	return "wood" if _ground_y > 0.03 or Ep2GoldTown.ground_y(_player_pos) > 0.03 else "dirt"

func set_aim(on: bool) -> void:
	if _mounted or (on and _climbing()):
		return
	if _at_darts():
		_darts.hold_steady(on)
		return
	super(on)

func reload() -> bool:
	if _climbing() or _at_darts():
		return false
	if _mounted:
		if _hud != null:
			_hud.toast("THE DRUM IS ALL THERE IS", 1.4)
		return false
	return super()

func select_weapon(id: String) -> bool:
	if _mounted or _climbing() or _at_darts():
		return false
	return super(id)

func _fps_camera(delta: float) -> void:
	if _mounted and _gatling != null:
		_camera.position = _gatling.eye_position()
		# The Winchester's existing recoil hook gives each crank-fired round a short kick; it never moves the bore or its clamp.
		var kick: float = _vm.cam_kick if _vm != null else 0.0
		var pitch: float = clampf(_gatling.aim_pitch + kick, -1.4, 1.4)
		var cp: float = cos(pitch)
		var dir := Vector3(sin(_gatling.aim_yaw) * cp, sin(pitch), cos(_gatling.aim_yaw) * cp)
		_camera.look_at(_camera.position + dir, Vector3.UP)
		_camera.fov = MOUNT_FOV
		# Rounds converge on what this actual crosshair ray meets; the muzzle is not the eye and must not fire a parallel miss.
		_gatling.set_sight_ray(_camera.global_position, -_camera.global_transform.basis.z)
		return
	super(delta)
	_darts_camera(delta)

## One round left the Colt. Utah's demonstration has no camera kick; only the mounted player feels it.
func _on_gatling_round() -> void:
	if _mounted and _vm != null:
		_vm.cam_kick = maxf(_vm.cam_kick, 0.007)

func _on_gatling_trace(origin: Vector3, direction: Vector3, hit: Dictionary) -> void:
	if _law != null:
		_law.gatling_round(origin, direction, hit)
	if _mounted and not hit.has("index"):
		shoot_train(origin, direction.normalized())

func _train_covered(eye: Vector3, dir: Vector3, t: float) -> bool:
	if _law == null:
		return false
	var first: Dictionary = _law.trace(eye, dir)
	return first.has("protected") or (str(first.get("kind", "miss")) != "miss" and float(first.get("t", INF)) < t)

## The Sheriff calls the train's fine; the banner carries the sum and what is left or owed.
func _train_fined() -> void:
	super()
	_train_shout_t = TRAIN_SHOUT_DELAY

func _set_eye_view(on: bool) -> void:
	super(on)
	if (_mounted or _climbing() or _at_darts() or (_beat == Beat.DRAW and not _player_drawn)) and _vm != null:
		_vm.set_shown(false)                                 # the Winchester stays out of the picture while his hands are on the crank

## The saddle he was handed is on his left arm, or he is throwing it on: the gun is his right hand's.
func _saddle_in_hand() -> bool:
	return _stable_yard != null and _stable_yard.sale != null and (_stable_yard.sale.in_his_hands() or _stable_yard.sale.throwing())

func _tick_viewmodel(delta: float) -> void:
	if _vm != null and _vm.one_handed != (_saddle_in_hand() or _depart_mounted): _vm.one_handed = _saddle_in_hand() or _depart_mounted
	super(delta)
	if _mounted and _gatling != null and _hud != null:
		_hud.mounted_gun = true
		_hud.set_ammo(_gatling.rounds, 0, Ep2GatlingPost.DRUM)
		_hud.spread_deg = 1.4
	if _at_darts() and _hud != null:
		_hud.spread_deg = lerpf(1.6, 0.3, _darts.steady)
		_hud.ads = 0.0
		_hud.on_target = false

func start_rig(_payment: String = "") -> bool:
	if _jam_try() or _bath != null and _bath.try_buy():
		return true
	if can_mount_departure():
		_depart_mounted = true
		_depart_from = _player_pos
		_depart_to = DEPART_HORSE
		_depart_index = Ep2StableYard.RAIL
		if _stable_yard != null:
			var i: int = _stable_yard.mount_candidate(_player_pos)
			_stable_yard.mount_here(i)                       # that horse, where it stands: nothing is led, nothing swaps
			_depart_index = i
			_depart_to = Ep2ShotLine.relative(_stable_yard.horses[i], self).origin
			_depart_to.y = 0.0
		preload("res://src/episode2/art/ep2_mount_whistle.gd").play(self)
		_end_t = 1.2
		if _stable_yard != null and _stable_yard.sale != null:
			_end_t += _stable_yard.sale.throw_on(_stable_yard.horses[_depart_index])
			if _stable_yard.sale.throwing():
				_depart_by = Ep2ShotLine.relative(_stable_yard, self) * _stable_yard.sale.stand_by(_stable_yard.horses[_depart_index])
				look_toward(Ep2ShotLine.relative(_stable_yard.horses[_depart_index], self) * Vector3(0.0, 1.35, 0.05), 3.0)
		return true
	if _can_loot():
		_loot()
		return true
	if _darts_try():
		return true
	if _ladder_try():
		return true
	if _hotel_try():
		return true
	if _stats_try():
		return true
	if _mounted:
		_dismount()
		return true
	if _can_mount():
		_mount()
		return true
	if _stable_yard != null and _stable_interaction_allowed() and _stable_yard.try_talk(_player_pos):
		return true
	if can_use_bud_patch():
		_open_patch()
		return true
	if _shop_open or _shop == null:
		return false
	if not _at_armory_counter():
		return false
	_open_shop()
	return true

## Rich's counter is open: during the visit itself, and for good once he has been there (never in the middle of the draw or a scene).
func _rich_sells() -> bool:
	return _beat == Beat.ARMORY or _world_revisit \
		or (_armory_visited and _beat in [Beat.BULL_BACK, Beat.BODY, Beat.DRINKS, Beat.MINISTER2, Beat.STABLES, Beat.GEARED, Beat.DONE] and _free_to_act())

## True when Lil Blunt is close enough to the counter to trade.
func _at_armory_counter() -> bool:
	return _rich_sells() and _before_rich()

## True when Lil Blunt stands on the shop floor in front of Rich's counter: never outside the walls, behind the building or upstairs.
func _before_rich() -> bool:
	return _in_room("Bldg_Armory", -0.3) and _player_pos.y < Ep2ArmoryUpstairs.FLOOR_UP * 0.5 \
		and _player_pos.distance_to(Ep2GoldTown.local_to_world("Bldg_Armory", ARMORY_SPOT)) < ARMORY_TRADE_R

var _counter_shown: bool = false

## After the visit itself: the offer to trade at Rich's counter, and Rich called back behind it from wherever he was working.
func _tick_rich_counter() -> void:
	var here: bool = _beat != Beat.ARMORY and _shop != null and not _shop_open and _rich_sells() and _free_to_act() and _before_rich()
	if _hud != null and (here or _counter_shown):
		_hud.set_search_prompt(("Trade with Rich [E]" if TouchUi.keys_shown() else "Trade with Rich") if here else "")
	_counter_shown = here
	if _rich_brain == null or _beat == Beat.ARMORY:
		return
	if here and not _rich_brain.directed and _rich_brain.spot != "counter_rich":
		_rich_brain.direct("counter_rich", "Counter", _player_pos, true)
		_rich_called = true
	elif _rich_called and not _before_rich():
		_rich_called = false
		_rich_brain.release()

var _rich_called: bool = false

## The purse: the tokens Lil Blunt has collected all game (ETH, BTC, WBTC, SOL, TitanX; GameManager.purse_balance), one balance per
## tender. Never the score, never a soft currency.
func _purse(tender: String = "") -> int:
	if tender == "":
		tender = _shop.tender if _shop != null else "btc"
	return GameManager.purse_balance(tender)

func _open_shop() -> void:
	if _shop == null:
		return
	_shop.purse_of = func(t: String) -> int: return GameManager.purse_balance(t)
	_shop.open_shop(armory, _purse())
	_shop_open = true
	_shop_bought = false
	_visit_reaction = ""
	_move_input = Vector2.ZERO
	_run_input = false
	set_aim(false)
	_mouse_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = not (_intro != null and _intro.is_busy())

func can_use_bud_patch() -> bool:
	return _stable_yard != null and not _shop_open and not _mounted and not _depart_mounted and not _show_active \
		and has_player_control() and Ep2BudPatch.in_reach(_player_pos)

func _open_patch() -> void:
	if _patch_shop == null:
		_patch_shop = Ep2BudPatchShop.new()
		_patch_shop.name = "BudPatchShop"
		_patch_shop.process_mode = Node.PROCESS_MODE_ALWAYS
		_patch_shop.buy_requested.connect(func(item_id: String, _price: int, tender: String) -> void: buy_buds_at_patch(item_id, tender))
		_patch_shop.closed.connect(_close_patch)
		if _shop_layer == null:
			_build_shop()
		_shop_layer.add_child(_patch_shop)
	_patch_shop.purse_of = func(t: String) -> int: return GameManager.purse_balance(t)
	_patch_shop.open_patch(GameManager.purse_balance(_patch_shop.tender))
	_shop_open = true
	_move_input = Vector2.ZERO
	_run_input = false
	set_aim(false)
	_mouse_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func _close_patch() -> void:
	if _patch_shop == null or not _patch_shop.visible:
		return
	_patch_shop.hide()
	_shop_open = false
	Input.mouse_mode = _mouse_before
	if not StateMachine.is_paused():
		get_tree().paused = false

## The patch sale: debit the tender first, then store the buds in Tabs (the same Chill Bud Dude sells). Never free, never twice for one
## payment. True when the buds were stored.
func buy_buds_at_patch(item_id: String, tender: String = "btc") -> bool:
	var row: Dictionary = Ep2BudPatch.item(item_id)
	var ok: bool = false
	if not row.is_empty() and Ep2ArmoryState.ARMORY_TENDER.has(tender) \
			and GameManager.purse_spend(tender, Ep2ArmoryState.price_in(int(row["price"]), tender)):
		GameManager.add_chill_buds(int(row["buds"]))
		ok = true
	if _patch_shop != null:
		_patch_shop.set_purse(GameManager.purse_balance(tender))
		_patch_shop.purchase_result(item_id, ok)
	if ok and _hud != null:
		_hud.toast("CHILL BUDS +%d  ·  IN YOUR TABS" % int(row["buds"]), 1.6)
	return ok

func _close_shop() -> void:
	if not _shop_open:
		return
	_shop_open = false
	if _shop != null:
		_shop.close_shop()                       # hidden AND stopped: a hidden counter kept laying itself out every frame (24 ms)
	Input.mouse_mode = _mouse_before
	if not StateMachine.is_paused():
		get_tree().paused = false
	if _town_audio == null:
		return
	if armory.company_deal and not armory.company_after_rich and not armory.company_revealed:
		armory.company_revealed = true
		_caption_line("RICH", RICH_COMPANY_TEXT)        # his recorded take once it exists (town_rich_hotel_favour), else a caption
		if _hud != null:
			_hud.toast("THE GRAND HOTEL GIRLS' FAVOUR: AN EXTRA BOX WITH EVERY GUN" + (" (+%d ROUNDS)" % _company_visit_rounds if _company_visit_rounds > 0 else ""), 3.2)
		_company_visit_rounds = 0
		return
	_company_visit_rounds = 0
	if _shop_bought:
		if _visit_reaction in ["town_trade_04", "town_trade_06"]:
			_town_audio.queue_line(_visit_reaction, true)
	elif _visit_reaction == "town_trade_09":
		_town_audio.queue_line("town_trade_09")
	else:
		_town_audio.queue_line("town_trade_10")

func _on_buy_requested(item_id: String, price: int, tender: String) -> void:
	buy(item_id, price, tender)

func buy(item_id: String, _price: int, tender: String = "btc") -> bool:
	var item: Dictionary = Ep2ArmoryState.shop_item(item_id)
	if item.is_empty():
		_note(item_id, false)
		return false
	if not Ep2ArmoryState.unlocks_stock(armory, item_id):
		_note(item_id, false)
		return false
	var btc_price: int = int(item["price"])
	var cost: int = Ep2ArmoryState.price_in(btc_price, tender)
	if btc_price <= 0 or not Ep2ArmoryState.ARMORY_TENDER.has(tender):
		_note(item_id, false)
		return false
	if not _spend(cost, tender):
		_note(item_id, false)
		return false
	if not _deliver(item_id, int(item["rounds"]), tender):
		_refund(cost, tender)
		_note(item_id, false)
		return false
	_spent += btc_price                                  # the counter's takings in BTC worth, whatever the tender
	_note(item_id, true)
	if _hud != null:
		_hud.toast(str(item["name"]), 1.4)
	_check_geared()
	return true

## Debit the tender's own balance (`GameManager.purse_spend`, which refuses to go negative).
func _spend(cost: int, tender: String) -> bool:
	if not GameManager.purse_spend(tender, cost):
		return false
	if _shop != null:
		_shop.set_purse(_purse(tender))
	return true

## Hand the faces back when the state refuses the sale (never a silent debit).
func _refund(cost: int, tender: String) -> void:
	GameManager.purse_add(tender, cost)
	if _shop != null:
		_shop.set_purse(_purse(tender))

func _deliver(item_id: String, rounds: int, tender: String) -> bool:
	match item_id:
		"sniper":
			return armory.purchase_sniper(tender)
		"sniper_ammo":
			return armory.purchase_sniper_ammo(rounds, tender)
		"river_gear":
			return armory.purchase_river_gear(tender)
		"rifle_ammo":
			return armory.purchase_ammo(Ep2ArmoryState.WIN, rounds, tender)
		"revolver_ammo":
			return armory.purchase_ammo(Ep2ArmoryState.REM, rounds, tender)
	if Ep2ArmoryState.SHOP_GUNS.has(item_id):
		return armory.purchase_firearm(item_id, tender)
	if Ep2ArmoryState.SHOP_AMMO.has(item_id):
		return armory.purchase_ammo(str(Ep2ArmoryState.SHOP_AMMO[item_id]), rounds, tender)
	return false

func _note(item_id: String, ok: bool) -> void:
	if _shop != null:
		_shop.purchase_result(item_id, ok)
	if ok and armory.last_company_bonus > 0:
		if armory.company_revealed:
			if _hud != null:
				_hud.toast("+%d ROUNDS - THE GRAND HOTEL GIRLS' FAVOUR" % armory.last_company_bonus, 2.4)
		else:
			_company_visit_rounds += armory.last_company_bonus      # Rich tells him as the counter closes
		armory.last_company_bonus = 0
	if _shop_open:
		if ok:
			_shop_bought = true
			if item_id != Ep2ArmoryState.GATE_ITEM:
				var line: String = "town_trade_04" if item_id == "sniper" or Ep2ArmoryState.SHOP_GUNS.has(item_id) else "town_trade_06"
				if _visit_reaction != "town_trade_04":          # a gun outranks a box of lead
					_visit_reaction = line
		elif not _shop_bought:
			_visit_reaction = "town_trade_09"

## The long rifle and the river gear both in hand: the river shipment is on (the day-88 set-piece).
func _check_geared() -> void:
	if _geared or _gear_t >= 0.0:
		return
	# section 4: the first visit to Rich's goes on to the Gatling and Inferno's return; geared shows only once the story has been to
	# the bar (and the jail): already geared then -> straight on (_after_story), else this return visit is the one that gears him
	if armory.river_gear and _armory_return:
		_gear_t = 1.0

func _build_sheriff() -> void:
	_sheriff = Ep2TownFolk.new()
	_sheriff.name = "Sheriff"
	_sheriff.looping_clips.assign(["Idle", "Walk", "Talk", "Counter"])
	_sheriff.clip_blend = 0.2
	_visuals.add_child(_sheriff)
	_sheriff.ground_fn = Ep2GoldTown.ground_y          # his boots on the porch boards and the steps, not through them
	_sheriff.setup(SHERIFF_MODEL, SHERIFF_HEIGHT, Color(0.42, 0.30, 0.18))
	Ep2GroundedWalk.install(_sheriff)
	if _sheriff.has_clips():
		_sheriff.procedural_bob = false                # mocap carries its own bob
		_sheriff.walk_clip_speed = float(Ep2GroundedWalk.config.reference_speed)
		_sheriff.hold_clip("Idle")
	_sheriff_smoke = _particles(18, 2.6, Color(0.86, 0.86, 0.84, 0.33), 0.06)
	_sheriff_smoke.name = "CigSmoke"
	_sheriff_smoke.position = SHERIFF_MOUTH * SHERIFF_HEIGHT
	_sheriff_smoke.direction = Vector3.UP
	_sheriff_smoke.spread = 12.0
	_sheriff_smoke.initial_velocity_min = 0.05
	_sheriff_smoke.initial_velocity_max = 0.12
	_sheriff_smoke.gravity = Vector3(0.02, 0.06, 0.0)
	_sheriff_smoke.scale_amount_min = 0.6
	_sheriff_smoke.scale_amount_max = 2.6
	_sheriff.add_child(_sheriff_smoke)
	_sheriff.position = Ep2GoldTown.local_to_world("Bldg_Certificates", SHERIFF_OFFICE_AT)
	_face_folk(_sheriff, Ep2GoldTown.local_to_world("Bldg_Certificates", OFFICE_SPOT))
	if Ep2Slice.due(): await Ep2Slice.next()
	_minds_the_others(_sheriff)
	_minister = _build_minister_corner(_visuals, "MinisterMikeDean", "MinisterStep")
	_minds_the_others(_minister)
	_minister_rigged = _minister.has_clips()
	_build_gestures()
	_minister_seat = Ep2SeatedSpeaker.new()
	if _minister_seat.setup(_minister, Ep2GoldTown.local_to_world("Bldg_Certificates", MINISTER_DESK + Vector3(0.0, 0.0, 3.0))):
		_minister_seat.gesture = _gestures.get("minister")
	else:
		_minister_seat = null
	if _town_col.get("props") is Array:
		var chair: Vector3 = Ep2GoldTown.local_to_world("Bldg_Certificates", MINISTER_DESK - Vector3(0.0, 0.0, Ep2SeatPose.CHAIR_BACK))
		(_town_col["props"] as Array).append([Vector2(chair.x, chair.z), 0.28])

## Minister Mike Dean's place behind the certificates counter: his step, his chair on it, and him in front of the chair. Every copy of
## the town builds it here, so the hand-over between rooms changes nothing Lil Blunt can see.
static func _build_minister_corner(parent: Node3D, who: String, step_name: String) -> Ep2TownFolk:
	var at: Vector3 = Ep2GoldTown.local_to_world("Bldg_Certificates", MINISTER_DESK) + Vector3(0.0, MINISTER_STEP, 0.0)
	var minister := Ep2TownFolk.new()
	minister.name = who
	minister.looping_clips.assign(["Idle", "Walk", "Run", "Kneel"])
	minister.clip_blend = 0.2
	parent.add_child(minister)
	minister.setup(Ep2Extras.MINISTER if Ep2Extras.has(Ep2Extras.MINISTER) else MINISTER_MODEL, MINISTER_HEIGHT, Color(0.1, 0.1, 0.12))
	if minister.has_clips():
		minister.use_height = true                    # he stands on his step behind the counter, and steps down off it
		minister.ground_fn = minister_floor           # the office's planks, the porch boards and its steps
		minister.procedural_bob = false
		minister.place(at)
		minister.hold_clip("Idle")
	else:
		minister.position = at
	minister.face_point(Ep2GoldTown.local_to_world("Bldg_Certificates", OFFICE_SPOT) if not minister.has_clips()
		else Ep2GoldTown.local_to_world("Bldg_Certificates", MINISTER_DESK + Vector3(0.0, 0.0, 3.0)))
	minister.rotation.y = minister.facing
	var office: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Certificates"))
	var step := MeshInstance3D.new()
	step.name = step_name
	var box := BoxMesh.new()
	box.size = Vector3(MINISTER_STEP_SIZE.x, MINISTER_STEP, MINISTER_STEP_SIZE.y)
	step.mesh = box
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32, 0.2, 0.11)
	wood.roughness = 0.9
	step.material_override = wood
	step.transform = office * Transform3D(Basis.IDENTITY, MINISTER_DESK + Vector3(0.0, MINISTER_STEP * 0.5, 0.45 - MINISTER_STEP_SIZE.y * 0.5))
	parent.add_child(step)
	var chair: Node3D = Ep2KitProps.place(parent, "Twn_Chair",
		office * Transform3D(Basis.IDENTITY, MINISTER_DESK + Vector3(0.0, MINISTER_STEP, -Ep2SeatPose.CHAIR_BACK)), Transform3D.IDENTITY, Callable(), false, Ep2GoldTown.TOWN_TONE)
	chair.name = step_name.replace("Step", "Chair")
	return minister

## What Mike Dean's boots stand on: his own step behind the counter, else the town's floor. Within a stride of a higher board (his step,
## the porch at the office door, a stair) he is already on his way up or down it.
static func minister_floor(p: Vector3) -> float:
	var g: float = Ep2GoldTown.ground_y(p)
	var office: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Certificates"))
	for k in range(-6, 7):
		g = maxf(g, Ep2GoldTown.ground_y(p + office.basis.z.normalized() * 0.05 * k) - 0.05 * absi(k) * MINISTER_CLIMB)
	var l: Vector3 = office.affine_inverse() * p - MINISTER_DESK
	var out := Vector2(maxf(absf(l.x) - MINISTER_STEP_SIZE.x * 0.5, 0.0), maxf(maxf(l.z - 0.45, 0.45 - MINISTER_STEP_SIZE.y - l.z), 0.0)).length()
	return maxf(g, lerpf(MINISTER_STEP, g, smoothstep(0.0, MINISTER_STRIDE, out)))

const MINISTER_CLIMB := 1.4                              # m up for each m along
const MINISTER_STRIDE := 0.4

## The Sheriff and Mike Dean as the street sees them through the open door, for a copy of the town that is not the running story (the woods'
## drop-off): the same models, at the same marks, facing the same spot, so the hand-over to this room changes nothing he can see.
static func build_office_stand_ins(parent: Node3D) -> Array:
	var out: Array = []
	if Ep2GoldTown.entry("Bldg_Certificates").is_empty():
		return out
	var spot: Vector3 = Ep2GoldTown.local_to_world("Bldg_Certificates", OFFICE_SPOT)
	var sheriff := Ep2TownFolk.new()
	sheriff.name = "OfficeSheriff"
	parent.add_child(sheriff)
	sheriff.setup(SHERIFF_MODEL, SHERIFF_HEIGHT, Color(0.42, 0.30, 0.18))
	sheriff.place(Ep2GoldTown.local_to_world("Bldg_Certificates", SHERIFF_OFFICE_AT))
	sheriff.hold_clip("Idle")
	out.append(sheriff)
	var minister: Ep2TownFolk = _build_minister_corner(parent, "OfficeMikeDean", "OfficeMinisterStep")
	sheriff.face_point(spot)
	sheriff.rotation.y = sheriff.facing
	Ep2SeatedSpeaker.new().setup(minister, Ep2GoldTown.local_to_world("Bldg_Certificates", MINISTER_DESK + Vector3(0.0, 0.0, 3.0)))
	out.append(minister)
	return out

static func _whiskey_look(holder: Node3D) -> void:
	Ep2GlassHold.whiskey_look(holder)

static func _aabb_of(n: Node3D) -> AABB:
	return Ep2GlassHold.aabb_of(n)


func _make_revolver() -> Node3D:
	var g := Node3D.new()
	g.name = "Revolver"
	var steel := _plain(Color(0.22, 0.22, 0.24), 0.35, 0.85)
	var grip := _plain(Color(0.35, 0.22, 0.12), 0.7)
	_box(Vector3(0.03, 0.03, 0.2), Vector3(0.0, 0.0, 0.1), steel, g)
	_cyl(0.022, 0.022, 0.045, Vector3(0.0, -0.006, 0.0), steel, g).rotation = Vector3(PI * 0.5, 0.0, 0.0)
	var gp := _box(Vector3(0.028, 0.1, 0.04), Vector3(0.0, -0.06, -0.04), grip, g)
	gp.rotation = Vector3(-0.35, 0.0, 0.0)
	var muzzle := Node3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0.0, 0.0, 0.21)
	g.add_child(muzzle)
	return g

func _prop(path: String, size: float) -> Node3D:
	var n := Node3D.new()
	_visuals.add_child(n)
	n.visible = false
	if ResourceLoader.exists(path):
		var m: Node3D = (load(path) as PackedScene).instantiate() as Node3D
		n.add_child(m)
		var bx: AABB = _aabb_of(m)
		var s: float = size / maxf(maxf(bx.size.x, bx.size.y), maxf(bx.size.z, 0.001))
		m.scale = Vector3.ONE * s
		m.position = Vector3(-(bx.position.x + bx.size.x * 0.5) * s, -bx.position.y * s, -(bx.position.z + bx.size.z * 0.5) * s)
	else:
		_cyl(size * 0.4, size * 0.35, size, Vector3(0.0, size * 0.5, 0.0), _plain(Color(0.8, 0.55, 0.2), 0.2, 0.6), n)
	return n

static func _yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)

func _face_folk(a: Ep2TownFolk, p: Vector3) -> void:
	a.face_point(p)
	a.rotation.y = a.facing

# --- setup + beats -----------------------------------------------------------------------------------------------------

func _on_setup() -> void:
	Ep2DrawMusic.begin_town(self)
	_player_pos = handoff.get("pos", Ep2GoldTown.DROP_POINT + Vector3(-2.2, 0.0, 0.6))
	_player_pos.y = 0.0
	_ground_y = 0.0
	_apply_handoff_gaze(0.0, -0.03, PI)
	_player_yaw = _look_yaw
	# the townsfolk carry on exactly where they were during the ride in (same people, same places, same errands)
	if _people != null and handoff.get("town_people") is Dictionary:
		_people.restore(handoff["town_people"], true)    # the ride crowd walked on lighter collision: replan a clipped path
	if handoff.get("bull_rideoff") is Dictionary:
		continue_bull_ride_off(handoff["bull_rideoff"])
	_stable_yard = _visuals.find_child("StableYard", true, false) as Ep2StableYard
	if _stable_yard != null:
		if handoff.get("stable_yard") is Dictionary:
			_stable_yard.restore(handoff["stable_yard"])
		_stable_yard.voice_line_requested.connect(func(id: String, voice: String) -> void:
			stable_voice_requested.emit(id, voice))
		_stable_yard.conversation_line.connect(_on_stable_line)
		_stable_yard.horse_bought.connect(_on_stable_horse_bought)
	if _law != null:
		_law.refresh_targets()
	_rng.seed = 1886
	if _hud:
		_hud.show_health = false
	if _town_audio != null: _town_audio.start()
	var town_life: Ep2TownLife = _visuals.find_child("TownLife", true, false) as Ep2TownLife
	_town_life = town_life
	if town_life != null:
		town_life.town_ambient = true
		town_life.quad_fn = func() -> Array: return [_quad.position, _quad.yaw] if _quad != null and _quad.visible else []
	_bumps = TOWN_BUMPS.new()
	_bumps.build(_people, town_life, _town_audio)
	if handoff.has("playtest"):
		_player_pos = Ep2StableYard.DUDE_PATH[0] + PLAYTEST_AT_DUDE
		_look_yaw = atan2(-PLAYTEST_AT_DUDE.x, -PLAYTEST_AT_DUDE.z)
		_player_yaw = _look_yaw
	_advance_to(Beat.STABLES if handoff.has("playtest") else Beat.STREET)

func _on_beat_entered(b: int) -> void:
	if b != Beat.DRINKS and not _bull_has_rifle():
		_bull_bar().reset()
	match b:
		Beat.STREET:
			if _hud:
				_hud.objective = "Go to the CERTIFICATES office. Ask about a Miner's License."
		Beat.OFFICE:
			if _hud:
				_hud.objective = ""
			look_toward(_sheriff.position + Vector3(0.0, SHERIFF_HEIGHT * 0.9, 0.0), 2.6)
			_sheriff_look_at_player()
			_start_show([
				FacilityShow._say("vo_sheriff_1", 0.35),
				FacilityShow._say("vo_lb_cert1", 0.25),
				FacilityShow._say("vo_sheriff_2", 0.3),
				{"do": "call", "fn": func() -> void: look_toward(_minister.position + Vector3(0.0, MINISTER_HEIGHT * 0.85, 0.0), 2.4)},
			] + _minister_steps(MINISTER1_LINES, MINISTER_WALL_LINE) + [
				{"do": "call", "fn": func() -> void: look_toward(_sheriff.position + Vector3(0.0, SHERIFF_HEIGHT * 0.9, 0.0), 2.4)},
				FacilityShow._say("vo_sheriff_3", 0.3),
				{"do": "call", "fn": release_look}], false)   # K4: he greets him in the doorway and Lil Blunt walks on in while he talks
		Beat.TO_BAR:
			if _hud:
				_hud.objective = "Cross the street to the SALOON."
			# the sheriff finishes his smoke at the counter, then strolls over behind you (he has a feeling about that saloon)
			_sheriff_delay = 6.0
			_sheriff_goes = [Ep2GoldTown.local_to_world("Bldg_Certificates", Vector3(0.6, 0.0, -2.0)), Ep2GoldTown.door_world("Bldg_Certificates", 1.6),
				Ep2GoldTown.door_world("Bldg_Saloon", 2.2)]
		Beat.BAR:
			if _hud:
				_hud.objective = ""
			var bar_top: Vector3 = Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(-0.6, 1.2, -8.7))
			look_toward(_bartender.position + Vector3(0.0, 1.7, 0.0), 2.6)
			_start_show([
				FacilityShow._say("vo_bar_1", 0.3),
				FacilityShow._say("vo_lb_bar1", 0.2),
				{"do": "call", "fn": func() -> void: _serve(_glass, bar_top)},
				{"do": "wait", "t": 0.6},
				{"do": "call", "fn": func() -> void: _flick_coin(_coin, bar_top + Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(0.35, 0, 0)) - Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3.ZERO))},
				FacilityShow._say("vo_lb_bar2", 0.2),
				FacilityShow._say("vo_bar_2", 0.3),
				{"do": "call", "fn": func() -> void: look_toward(_opp.position + Vector3(0.0, 1.9, 0.0), 2.4)},
				{"do": "call", "fn": func() -> void: _face_folk(_opp, _player_pos)},
				FacilityShow._say("vo_opp_1", 0.3),
				FacilityShow._say("vo_opp_2", 0.35),
				FacilityShow._say("vo_lb_draw1", 0.3),
				FacilityShow._say("vo_opp_3", 0.4),
				{"do": "call", "fn": _sheriff_enters_saloon},
				{"do": "call", "fn": func() -> void: look_toward(Ep2GoldTown.local_to_world("Bldg_Saloon", SHERIFF_SALOON) + Vector3(0.0, SHERIFF_HEIGHT * 0.9, 0.0), 2.0)},
				{"do": "wait", "t": 2.6},
				{"do": "until", "pred": func() -> bool: return not _sheriff.is_walking(), "timeout": 3.5},
				FacilityShow._say("vo_sheriff_witness", 0.3),
				{"do": "call", "fn": release_look}], true)
		Beat.SQUARE_UP:
			if _hud:
				_hud.objective = "Step out into the street and face him."
			var sd: Vector3 = Ep2GoldTown.door_world("Bldg_Saloon", 1.5)
			_opp.walk_path([Ep2GoldTown.door_world("Bldg_Saloon", -1.0), sd, Vector3(3.0, 0.0, 1426.0), OPP_MARK], OPP_STRUT_SPEED)
			_sheriff.walk_path([sd + Vector3(0.0, 0.0, 1.0), WITNESS_MARK], 1.4)
		Beat.DRAW:
			if _hud:
				_hud.objective = "Listen for the town bell. Keep your hands still until it rings."
				_hud.show_health = true
			_start_round()
		Beat.WON:
			Ep2DrawMusic.finish(self)
			_won_t = 0.0
			_minister_runs_out()
			if _hud:
				_hud.objective = ""
			if _people != null:
				_people.celebrate(_player_pos, _opp.position)
			if _town_audio != null:
				_town_audio.play_celebration()
			_start_show([
				FacilityShow._say("vo_sheriff_win", 0.4),
				{"do": "wait", "t": 0.4}], false)
		Beat.LOOT:
			if _hud:
				_hud.objective = "Search the stranger: his BORCHARDT and the map to the auction."
				_hud.toast("HE DROPPED HIS BORCHARDT", 2.6)
		Beat.JOB:
			if _hud:
				_hud.objective = ""
			_job_said = false
			_sheriff.walk_to(_stand_off(_sheriff.position, _player_pos, 1.8), 1.4)
		Beat.JAIL_TIP:
			_investigation_open = false
			if _hud:
				_hud.objective = "Follow the Sheriff to the jailhouse, out the south road west of the street."
				_hud.toast("THE SHERIFF'S PRISONER KNOWS ABOUT THE BEARS", 3.8)
			if _sheriff != null:
				_sheriff.walk_path([Vector3(0.0, 0.0, _sheriff.position.z), Vector3(0.0, 0.0, 1399.0),
                    Ep2GoldTown.door_world("Bldg_Jail", 3.0), Ep2GoldTown.door_world("Bldg_Jail", -1.0),
                    _jail_spot("sheriff")], 1.6)
			look_toward(Ep2GoldTown.door_world("Bldg_Jail", 1.0) + Vector3(0.0, 1.5, 0.0), 2.0)
			_start_show([{"do": "wait", "t": 3.0}, {"do": "call", "fn": release_look}], false)
		Beat.JAIL:
			_jail_visited = true
			if _hud:
				_hud.objective = ""
			if _sheriff != null:
				_sheriff.face_point(_player_pos)
			if _accomplice != null:
				_prisoner_scene.come_forward()
			_start_show(_jail_show_steps(), false)
			_jail_done_t = -1.0
		Beat.TIP:
			if _hud:
				_hud.objective = "Rich keeps an armory down the side lane off the left row. Find it."
				_hud.toast("AN ARMORY DOWN THE SIDE LANE", 3.4)
			if _sheriff != null:
				_sheriff.face_point(Ep2GoldTown.door_world("Bldg_Armory", 1.0))
			look_toward(Ep2GoldTown.door_world("Bldg_Armory", 1.0) + Vector3(0.0, 1.4, 0.0), 2.0)
			_start_show([{"do": "wait", "t": 3.0}, {"do": "call", "fn": release_look}], false)
		Beat.ARMORY:
			_armory_t = 0.0
			if _armory_return:
				# back from the jail only to gear up for the river: no second welcome
				if _hud:
					_hud.objective = ("Buy the water & river gear at Rich's counter [E] - it is the top row."
						if TouchUi.keys_shown() else "Buy the water & river gear at Rich's counter - it is the top row.")
				_check_geared()
			else:
				if _hud:
					_hud.objective = "Trade with Rich at the counter [E]." if TouchUi.keys_shown() else "Trade with Rich at the counter."
				if _rich != null:
					_rich.face_point(_player_pos)
					look_toward(_rich.position + Vector3(0.0, RICH_HEIGHT * 0.85, 0.0), 2.2)
				# once he is at the counter the line being said is the last of the welcome: the Sharps talk takes over
				_start_show([FacilityShow._say("town_trade_00")] + ["town_trade_01", "town_trade_02", "town_trade_03"].map(func(id: String) -> Dictionary:
					return {"do": "say", "id": id, "gap": 0.18,
						"skip_if": func() -> bool: return _at_armory_counter() or not _in_room("Bldg_Armory", 0.0)}) + [{"do": "call", "fn": release_look}], false)
		Beat.BULL_BACK:
			# section 4.3: after the Gatling, Inferno rides back in on his quad and parks outside Rich's
			_end_guns()
			if _hud:
				_hud.objective = ""
			_quad_comes_back()
		Beat.BODY:
			# section 4.4: on the way to the bar, the man Lil Blunt shot - and Mike Dean praying by him
			if _hud:
				_hud.objective = "Walk with Inferno to the saloon."
			if _body_at_meet:
				# the body talk already happened where they met: straight on to the bar
				_body_said = true
				_bull_task = "at_body"
			elif _opp != null and _bull != null and _bull.position.distance_to(_body_stand()) <= BODY_NEAR:
				_body_said = false
				_bull_task = "at_body"
				_bull.face_point(_opp.position)
			else:
				_body_said = false
				_bull_task = "to_body"
				_bull_route(_bull_way_to(_body_stand()), 1.5)
		Beat.DRINKS:
			if _hud:
				_hud.objective = "Inferno's buying. Into the saloon, up to the bar."
			_drinks_said = false
			_bull_laid = false
			_bull_drank = false
			_bull_task = "to_bar"
			_bull_route([Ep2GoldTown.door_world("Bldg_Saloon", 2.4), Ep2GoldTown.door_world("Bldg_Saloon", -1.0),
				Ep2GoldTown.local_to_world("Bldg_Saloon", BULL_AT_BAR)], 1.4)
		Beat.MINISTER2:
			prebuild_requested.emit("lake_trail")           # built by the time he has his answer: the walk to Dude is clear of it
			_minister2_said = false
			if _hud:
				_hud.objective = "Go back to Minister Mike Dean at the CERTIFICATES office: ask about a Miner's License."
		Beat.STABLES:
			prebuild_requested.emit("lake_trail")
			if _stable_yard != null:
				_stable_yard.set_referred(true)
			if _hud:
				_hud.objective = "Mike Dean's friend Dude keeps the horse stables. Tell him the Minister sent you."
		Beat.GEARED:
			_end_guns()
			_geared = true
			# the law's hook (Ep2TownLaw): irons held by the Sheriff come back as Lil Blunt leaves his town - never into the bandits' trail
			# with only the pickaxe
			if armory.firearms_confiscated:
				return_firearms()
				if _hud:
					_hud.toast("THE SHERIFF HANDS BACK YOUR IRONS AT THE TOWN LIMITS", 3.4)
			prebuild_requested.emit("lake_trail")
			if _stable_yard != null:
				_stable_yard.announce_patch()
			if _hud:
				_hud.objective = "Mount your horse at Dude's stables. Logan's Lake is marked on your map."
				_hud.toast("TO LOGAN'S LAKE", 3.4)
			# Wait here for the player to mount at the actual stables.
		Beat.DONE:
			_resolve({"next_chamber": "lake_trail", "horse": _horse_bought, "horse_coat": (_stable_yard.chosen_coat() if _stable_yard != null else "brown"), "horse_index": (_stable_yard.chosen_index() if _stable_yard != null else Ep2StableYard.RAIL), "mount_at": _depart_to, "got_map": _got_map, "peacemaker": _got_peacemaker,
				"license_talk": _license_talk, "draw_losses": _losses,
				"draw_fouls": _fouls, "armory_visited": _armory_visited, "sniper": armory.sniper_owned,
				"sniper_rounds": armory.sniper_rounds, "river_gear": armory.river_gear,
				"jail_visited": _jail_visited, "investigation": _investigation_open})

const JAIL_LINES: Array = [
	["SHERIFF", "Here he is. Caught him holding the gate open for the bears."],
	["ACCOMPLICE", "All I did was open a gate. Somebody paid me to bring them in."],
	["LIL BLUNT", "Who paid you?"],
	["ACCOMPLICE", "Never saw a face. Coin, and an order: soften the claims before the vault locks."],
	["ACCOMPLICE", "They want Fort Knox first. Watch the lake outflow, the river... the trains."],
	["SHERIFF", "Find who brought the bears, Lil Blunt. I'll keep this one where he is."],
]

func _jail_show_steps() -> Array:
	var steps: Array = []
	for ln in JAIL_LINES:
		var who: String = str(ln[0])
		var text: String = str(ln[1])
		steps.append({"do": "call", "fn": func() -> void: _jail_line(who, text)})
		steps.append(FacilityShow._say(Ep2TownVoiceBank.id_for(_town_speaker(who), text), Ep2Speech.GAP))
	return steps

func _jail_line(who: String, text: String) -> void:
	if _hud != null:
		var jail_id: String = Ep2TownVoiceBank.id_for(_town_speaker(who), text)
		_hud.speech("%s: %s" % [who, text], Ep2Speech.pace(jail_id, text), Ep2Speech.hide_caption(jail_id))
	if _accomplice != null:
		_accomplice.hold_clip("Talk" if who == "ACCOMPLICE" else "Observe")
	if who == "SHERIFF" and _sheriff != null:
		_sheriff.face_point(_player_pos)

## Build the accomplice into cell A (jail extras only): hatless, rough, standing at the bars. Silent if the jail is not loaded.
func _build_jail_folk() -> void:
	if not Ep2GoldTown.jail_v1:
		return
	_accomplice = Ep2TownFolk.new()
	_accomplice.name = "Accomplice"
	_accomplice.looping_clips.assign(["Idle", "Observe", "Talk", "Walk"])
	_accomplice.clip_blend = .18
	_visuals.add_child(_accomplice)
	_accomplice.setup(Ep2Extras.PRISONER, ACCOMPLICE_HEIGHT, Color(0.40, 0.30, 0.22))
	_accomplice.hold_clip("Observe")
	_accomplice.position = Ep2GoldTown.local_to_world("Bldg_Jail", Ep2GoldTown.jail_spots.get("accomplice", Vector3(-1.85, 0.0, -5.7)))
	_face_folk(_accomplice, Ep2GoldTown.local_to_world("Bldg_Jail", Ep2GoldTown.jail_spots.get("visit", Vector3(-1.85, 0.0, -4.05))))
	var hands: Ep2NpcGesture = Ep2NpcGesture.install(_accomplice, {})
	if hands != null: _gestures["prisoner"] = hands
	_prisoner_scene = Ep2PrisonerAtBars.new()
	_prisoner_scene.setup(_accomplice, hands)

func _jail_spot(name: String) -> Vector3:
	return Ep2GoldTown.local_to_world("Bldg_Jail", Ep2GoldTown.jail_spots.get(name, Vector3.ZERO))

func _caption_steps(lines: Array) -> Array:
	var steps: Array = []
	for ln in lines:
		var who: String = str(ln[0])
		var text: String = str(ln[1])
		steps.append({"do": "call", "fn": func() -> void: _caption_line(who, text)})
		steps.append({"do": "wait", "t": _caption_seconds(who, text)})
	return steps

static func _read_seconds(text: String) -> float:
	return Ep2Speech.read_seconds(text)

func _caption_seconds(who: String, text: String) -> float:
	return Ep2Speech.pace(Ep2TownVoiceBank.id_for(_town_speaker(who), text), text)

func _caption_line(who: String, text: String) -> void:
	var id: String = Ep2TownVoiceBank.id_for(_town_speaker(who), text)
	if id == "": _keeps(_town_speaker(who), Ep2Speech.read_seconds(text))
	if _hud != null:
		_hud.speech("%s: %s" % [who, text], _caption_seconds(who, text), Ep2Speech.hide_caption(id))
	if id != "":
		_speak(id)
	captioned.emit(who, text)
	match who:
		"SHERIFF":
			_sheriff_says_t = _caption_seconds(who, text)
			if _people != null: _people.hold_remarks = true
			if _sheriff != null:
				_sheriff.face_point(_player_pos)
				_talk_clip(_sheriff, _caption_seconds(who, text))
		"MIKE DEAN":
			_minister_faces_him()
		"INFERNO":
			if _bull != null and _bull_task not in ["riding", "leaving", "at_bar"]: _bull.face_point(_player_pos)
		"BARTENDER":
			if _bartender != null: _bartender.face_point(_player_pos)
		"BAM":
			if _law != null and _law.get_bam() != null: _law.get_bam().face_point(_player_pos)

## A rigged speaker who is standing plays Talk for as long as his line lasts, then goes back to Idle - unless something else (a walk,
## another clip) took over in the meantime.
func _talk_clip(folk: Ep2TownFolk, seconds: float) -> void:
	if folk == null or not folk.has_clips() or folk.is_walking():
		return
	folk.hold_clip("Talk")
	get_tree().create_timer(maxf(seconds, 0.5)).timeout.connect(func() -> void:
		if is_instance_valid(folk) and folk._base_clip == "Talk":     # even if he set off walking meanwhile: he must not stop and keep talking
			folk.hold_clip("Idle"))

## `to`, moved `gap` metres toward `from` on the ground: where someone stops to talk to whoever stands at `to`.
static func _stand_off(from: Vector3, to: Vector3, gap: float) -> Vector3:
	var d := Vector3(from.x - to.x, 0.0, from.z - to.z)
	if d.length() < 0.01:
		d = Vector3(0.0, 0.0, 1.0)
	return Vector3(to.x, 0.0, to.z) + d.normalized() * gap

func _people_cheer_s() -> float:
	return Ep2TownPeople.CHEER_S if _people != null and not _people.people.is_empty() else 3.0

func _update_keep_clear() -> void:
	var talking: bool = _show_active
	for entry in [["minister", _minister], ["sheriff", _sheriff], ["inferno", _bull], ["rich", _rich], ["utah", _utah]]:
		var id: String = entry[0]
		var who: Node3D = entry[1]
		if who == null or not who.visible or (id == "inferno" and _bull_task in ["riding", "riding_off"]):
			_people.clear_keep_clear(id)
			_people.clear_keep_clear(id + "_talk")
			continue
		var busy: bool = id == "minister" and _minister_task in ["kneeling", "asking"]
		var walking: bool = bool(who.call("is_walking"))
		var near_lb: bool = Vector2(who.position.x - _player_pos.x, who.position.z - _player_pos.z).length() < 4.0
		var in_talk: bool = talking and near_lb and not walking
		_people.set_keep_clear(id, who.position, Ep2TownPeople.KEEP_BUSY if busy or in_talk else Ep2TownPeople.KEEP_BODY)
		if in_talk:
			var mid: Vector3 = (who.position + _player_pos) * 0.5
			_people.set_keep_clear(id + "_talk", mid, Vector2(who.position.x - mid.x, who.position.z - mid.z).length())
		else:
			_people.clear_keep_clear(id + "_talk")
	if _opp != null and _opp.dead and _opp.visible:
		# he fell backwards from where he stood: his body lies along the line behind him
		var back: Vector3 = Vector3(-sin(_opp.rotation.y), 0.0, -cos(_opp.rotation.y))
		_people.set_keep_clear("fallen", _opp.position + back * 0.85, 1.0)
	else:
		_people.clear_keep_clear("fallen")
	if _quad != null and _quad.visible and _quad.is_parked:
		_people.set_keep_clear("quad", _quad.position, 1.25)
	else:
		_people.clear_keep_clear("quad")
	if _gatling != null:
		_people.set_keep_clear("gatling", _gatling.position, 0.85)

## The town's swinging doors (Ep2SwingDoor: the saloon's batwings) pushed by everyone who goes through: Lil Blunt, the townspeople and
## the story cast alike.
func _step_doors(delta: float) -> void:
	if _town_col.get("doors", []).is_empty():
		return
	var bodies: Array = [_player_pos]
	if _people != null:
		for q in _people.people:
			bodies.append(q.folk.position)
	for who in [_minister, _sheriff, _bull, _bartender, _accomplice, _opp, _rich, _utah]:
		if who != null and who.visible:
			bodies.append(who.position)
	Ep2GoldTown.step_doors(_town_col, delta, bodies)

## Section 4.1: Mike Dean leaves his counter in a panic - round the end of it, out through the door - and runs to Lil Blunt (his rigged
## body on its Run clip; the statue simply hurries). _tick_minister carries on: his question, then the walk to the fallen stranger to pray.
func _minister_runs_out() -> void:
	if _minister == null:
		_panic_done = true
		return
	_minister_task = "panic"
	if _minister_seat != null:
		_minister_seat.leave(_minister_runs)
	else:
		_minister_runs()

func _minister_runs() -> void:
	_minister_t = 0.0
	var stop: Vector3 = _stand_off(Ep2GoldTown.door_world("Bldg_Certificates", 2.0), _player_pos, 2.3)
	var pts: Array = [Ep2GoldTown.local_to_world("Bldg_Certificates", Vector3(3.2, 0.0, -5.4)),
		Ep2GoldTown.local_to_world("Bldg_Certificates", Vector3(3.2, 0.0, -3.4)), Ep2GoldTown.local_to_world("Bldg_Certificates", Vector3(0.6, 0.0, -2.0)),
		Ep2GoldTown.door_world("Bldg_Certificates", -0.6), Ep2GoldTown.door_world("Bldg_Certificates", 1.6), stop]
	if _minister_rigged:
		_minister.walk_clip = "Run"
		_minister.walk_clip_speed = MINISTER_RUN_STRIDE
	_minister.walk_path(pts, MINISTER_RUN)

## What the Sheriff and Mike Dean point at while they talk (Ep2NpcGesture.CUES): real places, read from the town's own layout.
func _build_gestures() -> void:
	var at: Dictionary = {
		"AcrossStreet": Ep2GoldTown.door_world("Bldg_Saloon", 0.0) + Vector3(0.0, 1.8, 0.0),
		"Armory": Ep2GoldTown.door_world("Bldg_Armory", 0.0) + Vector3(0.0, 1.8, 0.0),
		"Jail": Ep2GoldTown.door_world("Bldg_Jail", 0.0) + Vector3(0.0, 1.8, 0.0),
		"Street": Ep2GoldTown.door_world("Bldg_Certificates", 3.0) + Vector3(0.0, 1.6, 0.0),
		"SheriffDesk": Ep2GoldTown.local_to_world("Bldg_Certificates", SHERIFF_OFFICE_AT) + Vector3(0.0, 1.4, 0.0),
		"Stables": Ep2StableYard.STABLE_POS + Vector3(0.0, 1.8, 0.0)}
	for tier in LICENSE_TIERS.size():                  # the lowest license hangs furthest back
		at["License%d" % tier] = Ep2GoldTown.local_to_world("Bldg_Certificates",
			LICENSE_WALL_AT - Vector3(0.0, LICENSE_WALL_RISE, LICENSE_WALL_STEP) * (LICENSE_TIERS.size() - 1 - tier))
	var aims: Dictionary = {}
	for aim in at:
		aims[aim] = Ep2NpcGesture.marker(_visuals, aim, at[aim])
	_player_aim = Ep2NpcGesture.marker(_visuals, "Player", _player_pos + Vector3.UP)
	aims["Player"] = _player_aim
	for row in [["sheriff", _sheriff], ["minister", _minister]]:
		var gesture: Ep2NpcGesture = Ep2NpcGesture.install(row[1], aims)
		if gesture != null: _gestures[row[0]] = gesture

## Out of his office and there is a dead man in the street: both hands to his head until his first words are out (the line's own cue
## carries the hold on), then the walk over and the prayer.
func _minister_shock() -> void:
	var gesture: Ep2NpcGesture = _gestures.get("minister")
	if gesture == null or _opp == null: return
	gesture.aims["Fallen"] = _opp
	if not gesture.is_gesturing(): gesture.play_gesture("head", _opp, 6.0)

## He turns to Lil Blunt to speak - unless he is praying, or still on his chair (Ep2SeatedSpeaker turns him once he is up).
func _minister_faces_him() -> void:
	if _minister != null and _minister_task != "kneeling" and (_minister_seat == null or _minister_seat.is_away()):
		_minister.face_point(_player_pos)

## Somebody of the town at his counter (world), INF when nobody is: Mike Dean looks to them while Lil Blunt has no business with him.
var minister_caller: Vector3 = Vector3.INF

func _tick_minister(delta: float) -> void:
	if _minister != null and _minister_seat != null and not _minister_seat.is_away() and _minister_task in ["", "panic", "at_desk"]:
		_minister_seat.tick(delta, minister_caller if minister_caller != Vector3.INF and not _show_active else _player_pos)
		if not _minister_seat.is_away() and _minister_task == "panic":
			return                                      # still getting up off his chair
	if _minister == null or _minister_task == "":
		return
	_minister_t += delta
	match _minister_task:
		"panic":
			if not _minister.is_walking(): _minister_shock()
			if not _minister.is_walking() and not _show_active and _beat != Beat.WON:
				_minister_task = "asking"
				if _minister_rigged:
					_minister.walk_clip = "Walk"
					_minister.walk_clip_speed = 0.0
				_minister.face_point(_player_pos)
				look_toward(_minister.position + Vector3(0.0, MINISTER_HEIGHT * 0.85, 0.0), 2.4)
				_start_show(_caption_steps(PANIC_LINES) + [{"do": "call", "fn": _after_panic}], false)
		"to_body":
			if not _minister.is_walking():
				_minister_task = "kneeling"
				_minister_t = 0.0
				_minister.face_point(_opp.position)
				if _minister_rigged:
					_minister.hold_clip("KneelDown")
		"kneeling":
			_minister.face_point(_opp.position)
			if _minister_rigged and _minister_t > 1.95 and _minister.current_clip() != "kneel":
				_minister.hold_clip("Kneel")
		"home":
			# back behind his counter for the second visit (DRINKS): facing the door, his book open
			if not _minister.is_walking():
				_minister_task = "at_desk"
				if _minister_seat != null:
					_minister_seat.arrive()
				else:
					_minister.face_point(Ep2GoldTown.local_to_world("Bldg_Certificates", OFFICE_SPOT))

func _after_panic() -> void:
	release_look()
	_panic_done = true
	_minister_task = "to_body"
	_minister.walk_path([_opp.position + KNEEL_AT], MINISTER_WALK)

## Section 4.3: the quad (the woods ride's model) rolls back up the road and the lane with Inferno in the saddle and parks outside Rich's.
func _quad_comes_back() -> void:
	if _quad == null:
		_quad = Ep2TownQuad.new()
		_quad.name = "InfernoQuad"
		_visuals.add_child(_quad)
		_quad.build()
	_quad.drive(QUAD_RETURN + [Ep2GoldTown.local_to_world("Bldg_Armory", QUAD_PARK_LOCAL)])
	_quad_points_behind = QUAD_RETURN.size()
	_quad_lb_wait = 0.0
	_quad_road.reset()
	_bull.visible = true
	if _bull.anim != null and not _bull.anim.has_animation(WoodsQuadChamber.BULL_SIT_CLIP):
		_bull.add_all_clips(SmeltingFacilityChamber.BULL_SIT_CLIPS)
	if _bull.anim != null and _bull.anim.has_animation(WoodsQuadChamber.BULL_SIT_CLIP):
		_bull.play(WoodsQuadChamber.BULL_SIT_CLIP, 0.0, 0.0)            # seated, frozen (the woods ride's pose)
		_bull.anim.seek(Ep2TownQuad.sit_at(Ep2TownQuad.QuadPosture.CRUISE), true)   # M1: sat up in town
	_bull.clear_face_goal()
	_bull_task = "riding"
	_seat_bull()

func _seat_bull() -> void:
	_bull.position = _quad.seat_position()
	_bull.facing = _quad.yaw
	_bull.rotation.y = _quad.yaw
	_bull.rotation.x = _quad.rotation.x          # he leans with the quad on the bridge ramps (C5); 0 on the flat
	Ep2TownQuad.hands_on_bars(_bull, _quad)       # B2: both palms on the handlebar grips while he rides

func _tick_bull_back(delta: float) -> void:
	match _bull_task:
		"riding":
			_quad_step_minding(delta)
			_seat_bull()
			# townspeople in the road step aside to the verge as he comes (the ride into town does the same)
			_make_way_t -= delta
			if _people != null and _make_way_t <= 0.0:
				_make_way_t = 0.25
				_people.make_way(_quad.position, Vector2(sin(_quad.yaw), cos(_quad.yaw)), 14.0, 2.0)
			if _quad.is_parked:
				# the parked quad is solid: nobody walks through it (from the moment it stops, while he still sits on it)
				if _town_col.has("props") and not _quad.has_meta("solid"):
					_quad.set_meta("solid", true)
					(_town_col["props"] as Array).append([Vector2(_quad.position.x, _quad.position.z), 1.25])
				var hero: Ep2BullHero = _bull.get_node_or_null("BullHero") as Ep2BullHero
				if hero != null and not hero.ride_in_hands() and (hero.ride_busy() or hero.ride_unstow()):
					return
				if hero != null:
					hero.ride_hand_over()
				_bull_task = "to_lb"
				_bull.position = _quad.dismount_spot()
				Ep2TownQuad.hands_on_bars(_bull, null, 0.0)
				_bull.play(BULL_IDLE, 1.0, 0.25)
				var meet: Vector3
				_bull_calls = false
				if _lb_at_body():
					meet = _bull_body_spot()
				else:
					meet = _stand_off(_bull.position, _player_pos, 2.3)
					if _body_on_way(_bull_way_to(meet)):
						meet = _body_stand()
					elif _in_room("Bldg_Armory", -0.5) or _meet_turns_back(_bull.position, meet):
						_bull_calls = true
						_bull.face_point(_player_pos)
						return
				_bull_route(_bull_way_to(meet), 1.5)
		"to_lb":
			if _meets_on_the_way():
				_bull_path.clear()
				_bull_wait_t = 0.0
				_bull.stop()
				_bull.play(BULL_IDLE, 1.0, 0.25)
			if not _bull.is_walking() and _bull_path.is_empty() and not _show_active:
				var by_body: bool = _opp != null and _bull.position.distance_to(_opp.position) < 4.5
				# stopped by the fallen stranger, he waits for Lil Blunt to come to the body; anywhere else, to come to him
				var met: bool = _lb_at_body() if by_body else _player_pos.distance_to(_bull.position) <= 6.5
				var indoors: bool = _in_room("Bldg_Armory", -0.5) or _in_room("Bldg_Saloon", -0.5)
				if _bull_calls and not by_body:
					met = not indoors and _player_pos.distance_to(_bull.position) <= CALL_RANGE
				if not met and _bull_calls and indoors and _player_pos.distance_to(_bull.position) <= CALL_RANGE:
					# he is outside Rich's and Lil Blunt is inside: no walk to the door and back, he waits by the quad
					_meet_wait_t = 0.0
					_bull.face_point(_player_pos)
					if _hud != null: _hud.objective = "Inferno's back - he's outside Rich's."
					return
				if not met:
					_meet_wait_t += delta
					if _meet_wait_t >= MEET_PATIENCE:
						_meet_wait_t = 0.0
						_bull_calls = false
						_bull_route(_bull_way_to(_stand_off(_bull.position, _player_pos, 2.3)), 1.6)
						return
					_bull.face_point(_player_pos)
					if _hud != null:
						if by_body:
							_hud.objective = "Inferno's back - he's in the street with Mike Dean."
						else:
							_hud.objective = "Inferno's back - he's outside Rich's." if _bull.position.distance_to(_quad.position) < 8.0 else "Inferno's back."
					return
				_meet_wait_t = 0.0
				_bull_task = "greeted"
				_bull.face_point(_player_pos)
				look_toward(_bull.head_world(), 2.4)
				if by_body:
					# met at the body (Lil Blunt was already standing with Mike Dean): the same lines, in the order a person would say them
					# where he stands - hello, what happened here, THEN the whiskey - and no walk back to the quad and down again
					_body_at_meet = true
					_bull.face_point(_minister.position if _minister != null else _opp.position)
					_start_show(_caption_steps([BULL_BACK_LINES[0]]) + [{"do": "call", "fn": _bull_face_minister}]
						+ _caption_steps(BODY_LINES) + [{"do": "call", "fn": func() -> void: _bull.face_point(_player_pos)}]
						+ _caption_steps([BULL_BACK_LINES[1]]) + [{"do": "call", "fn": release_look}], false)
				else:
					_body_at_meet = false
					_start_show(_caption_steps(BULL_BACK_LINES) + [{"do": "call", "fn": release_look}], false)
		"greeted":
			if not _show_active:
				_advance_to(Beat.BODY)

var _bull_calls: bool = false                        # Inferno waits by his quad and calls Lil Blunt over instead of walking there and back

## Lil Blunt is right beside Inferno as he walks: he stops and speaks there, never walks on past him.
func _meets_on_the_way() -> bool:
	if _show_active or _lb_at_body() or not (_bull.is_walking() or not _bull_path.is_empty()):
		return false
	if _player_pos.distance_to(_bull.position) > MEET_NEAR or _in_room("Bldg_Armory", -0.5) or _in_room("Bldg_Saloon", -0.5):
		return false
	return Ep2LocalPath.clear(Vector2(_bull.position.x, _bull.position.z), Vector2(_player_pos.x, _player_pos.z),
		[], _bull.walls, _bull.body_radius)

## Would walking from `from` to `meet` and then on to where he goes next (the body, else the saloon) turn him back on himself?
func _meet_turns_back(from: Vector3, meet: Vector3) -> bool:
	var next: Vector3 = _body_stand() if _opp != null else Ep2GoldTown.door_world("Bldg_Saloon", 3.0)
	var straight: float = Vector2(next.x - from.x, next.z - from.z).length()
	if straight < 1.0:
		return false
	var via: float = Vector2(meet.x - from.x, meet.z - from.z).length() + Vector2(next.x - meet.x, next.z - meet.z).length()
	return via > straight * MEET_DETOUR

## Lil Blunt is standing with the fallen stranger (and Mike Dean praying by him): where Inferno's "what happened" belongs.
func _lb_at_body() -> bool:
	return _opp != null and _player_pos.distance_to(_opp.position) < BODY_NEAR and not _in_room("Bldg_Armory", -0.5)

## Does Inferno's walk along `way` (from where he stands) pass the fallen stranger well before it ends? Then the body is on his way to
## Lil Blunt, and a person stops there first instead of walking past it and coming back.
const BODY_PASS := 5.0             # m: a route this close to the body passes it
const BODY_PASS_BEFORE_END := 4.0
func _body_on_way(way: Array) -> bool:
	if _opp == null or way.is_empty():
		return false
	var body := Vector2(_opp.position.x, _opp.position.z)
	var pts: Array = [Vector2(_bull.position.x, _bull.position.z)]
	for p in way:
		pts.append(Vector2((p as Vector3).x, (p as Vector3).z))
	var total: float = 0.0
	for i in pts.size() - 1:
		total += (pts[i] as Vector2).distance_to(pts[i + 1])
	var best_d: float = INF
	var best_s: float = 0.0
	var s: float = 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(body, a, b)
		if near.distance_to(body) < best_d:
			best_d = near.distance_to(body)
			best_s = s + a.distance_to(near)
		s += a.distance_to(b)
	return best_d < BODY_PASS and total - best_s > BODY_PASS_BEFORE_END

## Where Inferno stops by the fallen stranger when Lil Blunt is already standing there: by the body, a talking distance from Lil Blunt
## (never on top of him - Inferno is 2.9 m tall), clear of Mike Dean praying and of the body itself.
func _bull_body_spot() -> Vector3:
	var o: Vector3 = _opp.position
	var best: Vector3 = _body_stand()
	var best_score: float = -INF
	for off in [Vector3(-1.5, 0.0, 2.3), Vector3(1.5, 0.0, 2.3), Vector3(-2.4, 0.0, 0.9), Vector3(2.4, 0.0, 0.9), Vector3(0.0, 0.0, 3.0),
			Vector3(-2.2, 0.0, -1.4), Vector3(2.2, 0.0, -1.4), Vector3(0.0, 0.0, -3.0)]:
		var spot: Vector3 = o + off
		var to_lb: float = spot.distance_to(_player_pos)
		var to_mike: float = spot.distance_to(_minister.position) if _minister != null else 9.0
		if to_lb < 2.0 or to_mike < 1.8 or to_lb > 5.0:
			continue
		var score: float = -absf(to_lb - 2.6) + minf(to_mike, 3.0) * 0.3
		if score > best_score:
			best_score = score
			best = spot
	return best if best_score > -INF else _stand_off(_body_stand(), _player_pos, 2.4)

func _bull_face_minister() -> void:
	_bull.face_point(_minister.position if _minister != null else _opp.position)
	look_toward(_opp.position + Vector3(0.0, 0.5, 0.0), 2.2)

func _bull_way_to(goal: Vector3, from: Vector3 = Vector3.INF) -> Array:
	var at: Vector3 = _bull.position if from == Vector3.INF else from
	var way: Array = []
	var shop: Vector3 = Ep2GoldTown.door_world("Bldg_Armory", 6.0)
	var in_lane: bool = at.distance_to(shop) < 9.0 or at.distance_to(LANE_MARK) < 4.0
	var goal_in_lane: bool = goal.distance_to(shop) < 9.0
	if in_lane and not goal_in_lane:
		if at.distance_to(LANE_MARK) > 4.0:
			way.append(shop)
		way.append(LANE_MARK)
		way.append(Vector3(-2.2, 0.0, 1450.0))
	elif goal_in_lane and not in_lane:
		way.append(Vector3(-2.2, 0.0, 1450.0))
		way.append(LANE_MARK)
		if goal.distance_to(LANE_MARK) > 4.0:
			way.append(shop)
	way.append(goal)
	return way

## Where Inferno stops by the fallen stranger: on the lane side of him, the Minister kneeling on the other.
func _body_stand() -> Vector3:
	return _opp.position + Vector3(-1.5, 0.0, 2.3)

var _bull_path: Array = []
var _body_at_meet: bool = false                      # Inferno met Lil Blunt at the body: the body talk was part of his greeting
var _bull_speed: float = 1.5
var _make_way_t: float = 0.0
var _duck: Ep2DuckModifier = null

## Inferno walks the points in order (Ep2Actor walks one point at a time).
func _bull_route(points: Array, speed: float) -> void:
	_bull_path = points.duplicate()
	_bull_speed = speed
	_bull_wait_t = 0.0
	if not _bull_path.is_empty():
		_bull_walk(_bull_path.pop_front())

## One leg of Inferno's route; remembered so he can stop for someone in his way and carry on afterwards.
func _bull_walk(p: Vector3) -> void:
	_bull_goal = Vector3(p.x, 0.0, p.z)
	_bull.walk_to(p, _bull_speed)

func _tick_bull_route() -> void:
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero") as Ep2BullHero if _bull != null else null
	if hero != null:
		# the rifle is upright in his left hand; both hands go to it just before he lays it on the bar for his drink or climbs onto the quad
		var mounting: bool = _bull_task == "leaving" and _bull_path.is_empty() and _bull.position.distance_to(_bull_goal) < 1.6
		hero.at_ease = not mounting and not (_bull_task == "at_bar" and _drinks_said and not _bull_drank)
		if hero.speak != null: hero.speak.listener = _player_pos
	if _bull == null or _bull_task not in ["to_lb", "to_body", "to_bar", "leaving"]:
		return
	_bull.bodies = [[Vector2(_player_pos.x, _player_pos.z), 0.35]]     # K2: never through Lil Blunt either
	_duck_bull()
	_bull_round_t = maxf(0.0, _bull_round_t - get_process_delta_time())
	if _bull.is_walking() or _bull_wait_t > 0.0:
		if _bull_round_t <= 0.0:
			_bull_mind_the_way()
		return
	if not _bull_path.is_empty():
		_bull_walk(_bull_path.pop_front())
		return
	match _bull_task:
		"to_body":
			_bull_task = "at_body"
			_bull.face_point(_minister.position if _minister != null else _opp.position)
		"to_bar":
			_bull_task = "at_bar"
			_bull.face_point(_bull_bar_front())
		"leaving":
			_set_duck(0.0)
			_ensure_quad_parked()
			_bull.position = _quad.dismount_spot()
			_ride_off()

## Inferno's soles on the porch boards and their steps, never down through them.
func _stand_bull_on_boards(delta: float) -> void:
	if _bull == null or _bull_task not in ["to_lb", "greeted", "to_body", "at_body", "to_bar", "at_bar", "leaving"]:
		return
	var ground: float = Ep2GoldTown.ground_y(_bull.position)
	var want: float = ground if ground > 0.1 else 0.0
	_bull.position.y = move_toward(_bull.position.y, want, (8.0 if want > _bull.position.y else 2.5) * delta)

const BULL_BLOCK_REACH := 1.3      # m ahead of Inferno on foot that must be clear of bodies
const BULL_BLOCK_HALF := 0.6       # m either side of his line
const BULL_WAIT_S := 1.6           # he waits this long for someone to move, then steps round them
const BULL_STEP_ROUND := 1.3       # m beside the person he steps round
const QUAD_BLOCK_REACH := 5.0      # m ahead of the quad's centre that must be clear before it rolls
const QUAD_BLOCK_HALF := 1.6
const QUAD_LB_WAIT := 1.2          # s the quad idles in front of Lil Blunt before Inferno parks it right there

var _quad_lb_wait: float = 0.0
var _quad_points_behind: int = QUAD_RETURN.size()    # QUAD_RETURN points behind the parked quad (fewer when it parked short)

var _bull_goal: Vector3 = Vector3.ZERO
var _bull_wait_t: float = 0.0
var _bull_round_t: float = 0.0
const BULL_ROUND_GRACE := 2.5      # s after stepping round someone before he stops for anyone again

## `folk` goes round everybody else in town, or waits for them (Ep2TownFolk.bodies_fn). `way`: the ground he may be turned onto.
func _minds_the_others(folk: Ep2TownFolk, way: Callable = Callable()) -> void:
	folk.bodies_fn = func() -> Array:
		# under arrest the Sheriff and Lil Blunt walk as one party, moved by Ep2TownLaw
		var led: bool = folk == _sheriff and _law != null and _law.law_state != "idle"
		return _town_bodies(folk, not led, false).map(func(p: Vector3) -> Array: return [p, Ep2TownFolk.BODY_R])
	folk.way_fn = way if way.is_valid() else _open_to_walkers


## Clear of every wall and of the furniture on the ground.
func _open_to_walkers(p: Vector3) -> bool:
	var at := Vector2(p.x, p.z)
	return Ep2GoldTown.collide(at, 0.24, _town_col.get("walls", []), _town_col.get("props", []), false).distance_to(at) < 0.005


const GIVE_WAY_S := 1.2            # s somebody waits for Lil Blunt before Lil Blunt is eased out of the way
const GIVE_WAY_MPS := 0.9

## Somebody has been waiting on Lil Blunt with no way round him: he is eased aside, so nobody walks through him and nobody is stuck.
func _give_way(delta: float) -> void:
	for who in [_minister, _sheriff, _rich, _utah]:
		if who == null or not who.visible or not who.is_walking() or who.held_s < GIVE_WAY_S or absf(who.floor_y() - _player_pos.y) > 1.0:
			continue
		var off := Vector3(_player_pos.x - who.position.x, 0.0, _player_pos.z - who.position.z)
		if off.length() > 0.9 or off.length() < 0.001:
			continue
		var side := Vector3(cos(who.facing), 0.0, -sin(who.facing))              # across his way, to the side Lil Blunt already stands on
		if side.dot(off) < 0.0:
			side = -side
		var before: Vector3 = _player_pos
		for dir in [side, -side, off.normalized()]:                              # a wall beside him: the other side, else back the way he goes
			var to: Vector3 = before + (dir as Vector3) * GIVE_WAY_MPS * delta
			_player_pos = _collide(Vector3(to.x, before.y, to.z))
			if _player_pos.distance_to(before) > GIVE_WAY_MPS * delta * 0.5:
				break
		return

## Every body in town that can stand in someone's way: Lil Blunt, the townspeople and the story cast (ep2-world-common-sense), minus `skip`.
func _town_bodies(skip: Node3D, with_player: bool = true, with_fallen: bool = true) -> Array:
	var out: Array = []
	if with_player:
		out.append(_player_pos)
	if _people != null:
		for q in _people.people:
			if q.folk != null and q.folk.visible:
				out.append(q.folk.position)
	for who in [_minister, _sheriff, _bull, _bartender, _accomplice, _rich, _utah, _opp]:
		if who != null and who != skip and (who as Node3D).visible and (with_fallen or who.get("dead") != true):
			out.append((who as Node3D).position)
	if _stockpile != null and _stockpile.hands != null:
		out.append_array(_stockpile.hands.out_and_about())       # the depot's men on an errand in town
	return out

## The nearest body in a box `reach` long and `half` wide either side, ahead of `from` along unit `fwd`; Vector3.INF when clear.
static func _first_ahead(bodies: Array, from: Vector3, fwd: Vector3, reach: float, half: float) -> Vector3:
	var best: Vector3 = Vector3.INF
	var best_d: float = INF
	var side := Vector3(fwd.z, 0.0, -fwd.x)
	for b in bodies:
		var d: Vector3 = (b as Vector3) - from
		d.y = 0.0
		var along: float = d.dot(fwd)
		if along > 0.05 and along < reach and absf(d.dot(side)) < half and along < best_d:
			best_d = along
			best = b
	return best

func _bull_mind_the_way() -> void:
	var to_goal: Vector3 = (_bull.next_point() if _bull.is_walking() else _bull_goal) - _bull.position
	to_goal.y = 0.0
	var dist: float = to_goal.length()
	if dist < 0.35:
		if _bull_wait_t > 0.0:
			_bull_wait_t = 0.0
			_bull.walk_to(_bull_goal, _bull_speed)
		return
	var fwd: Vector3 = to_goal / dist
	# walking up to Lil Blunt (or to a spot beside him), Lil Blunt is where he is going, not in his way
	var with_lb: bool = _bull_task != "to_lb" and _player_pos.distance_to(_bull_goal) > 1.8
	var blocker: Vector3 = _first_ahead(_town_bodies(_bull, with_lb), _bull.position, fwd, minf(BULL_BLOCK_REACH, dist - 0.3), BULL_BLOCK_HALF)
	if blocker == Vector3.INF:
		if _bull_wait_t > 0.0:
			_bull_wait_t = 0.0
			_bull.walk_to(_bull_goal, _bull_speed)
		return
	if _bull_wait_t == 0.0:
		_bull.stop()
		_bull.play(BULL_IDLE, 1.0, 0.25)
		_bull.face_point(blocker)
	_bull_wait_t += get_process_delta_time()
	if _bull_wait_t >= BULL_WAIT_S:
		var side := Vector3(fwd.z, 0.0, -fwd.x)
		var off: float = (blocker - _bull.position).dot(side)
		var around: Vector3 = blocker - side * (signf(off) if off != 0.0 else -1.0) * BULL_STEP_ROUND
		_bull_path.push_front(_bull_goal)
		_bull_wait_t = 0.0
		_bull_walk(around)
		_bull_round_t = BULL_ROUND_GRACE

func _quad_step_minding(delta: float) -> void:
	var fwd := Vector3(sin(_quad.yaw), 0.0, cos(_quad.yaw))
	var from: Vector3 = _quad.position - fwd * 0.5
	var blocker: Vector3 = _first_ahead(_town_bodies(_bull), from, fwd, QUAD_BLOCK_REACH, QUAD_BLOCK_HALF)
	if blocker == Vector3.INF:
		_quad_lb_wait = 0.0
		_quad_past_horses(delta)
		return
	if _bull_task == "riding" and blocker.is_equal_approx(_player_pos):
		_quad_lb_wait += delta
		if _quad_lb_wait >= QUAD_LB_WAIT:
			_quad_parks_short()
	else:
		_quad_lb_wait = 0.0

func _quad_parks_short() -> void:
	_quad_points_behind = _quad.points_behind()
	_quad.park_here()

var _town_life: Ep2TownLife = null
var _quad_road := preload("res://src/episode2/actors/ep2_quad_road.gd").new()

## A horse in its road: it eases off, waits a little, then goes round; riding in with no way round, Inferno parks there and walks.
func _quad_past_horses(delta: float) -> void:
	var horses: Array = _town_life.horse_bodies() if is_instance_valid(_town_life) else []
	var ground: Array = []
	var fits := func(at: Vector3, yaw: float) -> bool:
		if ground.is_empty():
			ground.append(_quad_road.open_ground(_quad.position, _town_col.get("walls", []), _town_col.get("props", []), _town_bodies(_bull), Ep2GoldTown.kit_v2))
		return (ground[0] as Callable).call(at, yaw)
	var room: float = _quad_road.look(delta, _quad.path, _quad.travelled(), _quad.yaw, horses, fits)
	if not _quad_road.bent.is_empty():
		_quad.take_road(_quad_road.bent)
	elif _quad_road.stuck and _bull_task == "riding":
		_quad_parks_short()
		return
	_quad.step(delta, room)

## The quad parked outside Rich's, built if this run never saw it ride in (a warp, a skipped Gatling beat): the ride-out needs it.
func _ensure_quad_parked() -> void:
	if _quad == null:
		_quad = Ep2TownQuad.new()
		_quad.name = "InfernoQuad"
		_visuals.add_child(_quad)
		_quad.build()
	if not _quad.visible or not _quad.is_parked:
		var park: Vector3 = Ep2GoldTown.local_to_world("Bldg_Armory", QUAD_PARK_LOCAL)
		var last: Vector3 = QUAD_RETURN[QUAD_RETURN.size() - 1]
		_quad.drive([park])
		_quad_points_behind = QUAD_RETURN.size()
		_quad.position = Vector3(park.x, 0.0, park.z)
		_quad.yaw = atan2(park.x - last.x, park.z - last.z)
		_quad.rotation = Vector3(0.0, _quad.yaw, 0.0)

## Inferno back in the saddle and away: the ride in, reversed (the lane, the street's end, the road out of town). The quad stops being
## a solid thing in the lane, and he is gone once it is out of sight up the road.
func _ride_off() -> void:
	_bull_task = "riding_off"
	if _quad != null:
		_quad.remove_meta("solid")
	if _town_col.has("props"):
		var props: Array = _town_col["props"]
		for i in range(props.size() - 1, -1, -1):
			if (props[i][0] as Vector2).distance_to(Vector2(_quad.position.x, _quad.position.z)) < 0.05:
				props.remove_at(i)
	var back: Array = [_quad.position]
	for i in range(mini(_quad_points_behind, QUAD_RETURN.size()) - 1, -1, -1):      # only the road behind it: never on to Rich's first
		back.append(QUAD_RETURN[i])
	_quad.drive(back)
	_quad_road.reset()
	if _bull.anim != null and _bull.anim.has_animation(WoodsQuadChamber.BULL_SIT_CLIP):
		_bull.play(WoodsQuadChamber.BULL_SIT_CLIP, 0.0, 0.0)
		_bull.anim.seek(Ep2TownQuad.sit_at(Ep2TownQuad.QuadPosture.CRUISE), true)   # M1: sat up in town
	_bull.clear_face_goal()
	_seat_bull()
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero") as Ep2BullHero
	if hero != null:
		hero.ride_stow_from_hands()                 # back in the saddle with the rifle in his hands: onto its handlebar mount it goes

func continue_bull_ride_off(ride: Dictionary) -> void:
	var pts: Array = ride.get("pts", [])
	if pts.size() < 2 or _bull == null:
		return
	if _quad == null:
		_quad = Ep2TownQuad.new()
		_quad.name = "InfernoQuad"
		_visuals.add_child(_quad)
		_quad.build()
	_quad.drive(pts)
	_quad_road.reset()
	_quad.speed = float(ride.get("v", _quad.speed))
	_quad.yaw = float(ride.get("yaw", _quad.yaw))
	_quad.rotation = Vector3(0.0, _quad.yaw, 0.0)
	_bull.visible = true
	if _bull.anim != null and not _bull.anim.has_animation(WoodsQuadChamber.BULL_SIT_CLIP):
		_bull.add_all_clips(SmeltingFacilityChamber.BULL_SIT_CLIPS)
	if _bull.anim != null and _bull.anim.has_animation(WoodsQuadChamber.BULL_SIT_CLIP):
		_bull.play(WoodsQuadChamber.BULL_SIT_CLIP, 0.0, 0.0)
		_bull.anim.seek(Ep2TownQuad.sit_at(Ep2TownQuad.QuadPosture.CRUISE), true)   # M1: sat up in town
	_bull.clear_face_goal()
	_bull_task = "riding_off"
	_seat_bull()

## The ride out: nobody is run down - he waits while Lil Blunt stands in front of the quad, and the street makes way as it did coming in.
func _tick_ride_off(delta: float) -> void:
	if _bull_task != "riding_off" or _quad == null:
		return
	_quad_step_minding(delta)
	_seat_bull()
	_make_way_t -= delta
	if _people != null and _make_way_t <= 0.0:
		_make_way_t = 0.25
		_people.make_way(_quad.position, Vector2(sin(_quad.yaw), cos(_quad.yaw)), 14.0, 2.0)
	if _quad.is_parked:
		_quad.visible = false
		_bull.visible = false
		_bull_task = ""
		Ep2TownQuad.hands_on_bars(_bull, null, 0.0)

## Section 4.5: a 2.9 m man through the saloon's 2.5 m batwing door - he stoops (Ep2DuckModifier) as he nears the door plane and straightens
## once through, and drops a hand's breadth, so the lintel never cuts his hat.
func _duck_bull() -> void:
	var lp: Vector3 = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Saloon")).affine_inverse() * _bull.position
	var near: float = 0.0
	if absf(lp.x) < 2.2:
		near = clampf((2.0 - absf(lp.z)) / 1.3, 0.0, 1.0)
	_set_duck(near)

func _set_duck(amount: float) -> void:
	if _duck == null:
		if amount <= 0.0 or _bull.skeleton == null:
			return
		_duck = Ep2DuckModifier.new()
		_duck.name = "DoorDuck"
		_bull.skeleton.add_child(_duck)
		_bull_model_y = _bull.model.position.y if _bull.model != null else 0.0
	_duck.amount = amount
	_max_duck = maxf(_max_duck, amount)
	_duck.forward = Vector3(sin(_bull.rotation.y), 0.0, cos(_bull.rotation.y))
	if _bull.model != null:
		_bull.model.position.y = _bull_model_y - 0.12 * amount

var _bull_model_y: float = 0.0
var _max_duck: float = 0.0                            # the deepest stoop so far (test evidence)

## Two whiskeys on the bar: the one from the draw's round and a second for Inferno beside it.
func _pour_two() -> void:
	var bar_top: Vector3 = Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(-0.6, 1.2, -8.7))
	_serve(_glass, bar_top)
	if _glass2 == null:
		_glass2 = _prop(WHISKEY_MODEL, 0.11)
		_whiskey_look(_glass2)
	_serve(_glass2, Ep2GoldTown.local_to_world("Bldg_Saloon", BULL_GLASS_AT))

func _after_story() -> void:
	if armory.river_gear:
		_advance_to(Beat.GEARED)
	else:
		_armory_return = true
		_advance_to(Beat.ARMORY)

func _can_loot() -> bool:
	if _beat != Beat.LOOT or _got_peacemaker or _show_active or _opp == null:
		return false
	var near: float = _player_pos.distance_to(_opp.position)
	if _revolver != null and _revolver.get_parent() == _visuals:
		near = minf(near, _player_pos.distance_to(_revolver.position))
	return near < LOOT_R

## E at the body: his Borchardt and the map to the auction are Lil Blunt's. Then Minister Mike Dean comes running (step 3).
func _loot() -> void:
	_got_peacemaker = true
	_got_map = true
	armory.take_found(Ep2ArmoryState.BORCH)
	GameManager.has_region_map = true
	GameManager.map_active_destination = "auction"
	GameManager.save_session()
	_town_sfx("gun_pickup")
	if _revolver != null:
		_revolver.visible = false
	if _hud != null:
		_hud.set_search_prompt("")
		_hud.objective = ""
		_hud.toast("YOU TOOK HIS BORCHARDT AND THE MAP TO THE AUCTION", 3.4)
	look_toward(_opp.position + Vector3(0.0, 0.3, 0.0), 2.0)
	_start_show(_caption_steps(LOOT_LINES) + [{"do": "call", "fn": release_look}], false)

## After the body (BODY) Mike Dean walks back to his counter, so the second visit finds him there.
func _minister_goes_home() -> void:
	if _minister == null or (_minister_seat != null and not _minister_seat.is_away() and _minister_task != "kneeling"):
		return                                          # he never left his office
	_minister_task = "home"
	if _minister_rigged:
		_minister.hold_clip("Idle")
	var desk: Vector3 = Ep2GoldTown.local_to_world("Bldg_Certificates", MINISTER_DESK) + Vector3(0.0, MINISTER_STEP if _minister_rigged else 0.0, 0.0)
	_minister.walk_path([Ep2GoldTown.door_world("Bldg_Certificates", 1.6), Ep2GoldTown.door_world("Bldg_Certificates", -0.6),
		Ep2GoldTown.local_to_world("Bldg_Certificates", Vector3(0.6, 0.0, -2.0)), Ep2GoldTown.local_to_world("Bldg_Certificates", Vector3(3.2, 0.0, -3.4)),
		Ep2GoldTown.local_to_world("Bldg_Certificates", Vector3(3.2, 0.0, -5.4)), desk], MINISTER_WALK)

func _bull_bar_front() -> Vector3:
	return Ep2GoldTown.local_to_world("Bldg_Saloon", BULL_AT_BAR + Vector3(0.0, 0.0, -3.0))

## Inferno's bar scene (Ep2BullBar), or null when he has no rig or no rifle.
func _bull_bar() -> Ep2BullBar:
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero") as Ep2BullHero if _bull != null else null
	if hero == null:
		return null
	if hero.bar == null and hero.at_bar() != null:
		hero.bar.rifle_set_down.connect(func() -> void: _bar_sound("rifle_on_bar", hero.rifle.global_position))
		hero.bar.glass_set_down.connect(func() -> void: _bar_sound("glass_on_bar", _glass2.global_position))
		hero.bar.swallowed.connect(func() -> void: _whiskey_level(_glass2, 0.25))
	return hero.bar

func _bull_has_rifle() -> bool:
	var bar: Ep2BullBar = _bull_bar()
	return bar == null or bar.rifle_state == Ep2BullBar.BarRifle.HELD

## He waits and talks turned to Lil Blunt, rifle upright. For the drink he squares up to the bar and lays the rifle on it; his hand goes to the
## glass once the barman has let it go.
func _tick_bull_at_bar() -> void:
	var bar: Ep2BullBar = _bull_bar() if _bull_task == "at_bar" else null
	if bar == null:
		return
	bar.look_at_point = _player_pos
	var front: Vector3 = (_bull_bar_front() - Ep2GoldTown.local_to_world("Bldg_Saloon", BULL_AT_BAR)).normalized()
	var drinking: bool = _drinks_said and not (_bull_drank and _bull_has_rifle())
	_bull.face_point(_bull_bar_front() if drinking else _bull_talks_to())
	if drinking and not _bull_laid and _bull.is_facing(_bull_bar_front(), 0.06) and _bull_both_hands():
		_bull_laid = bar.lay(bar.rest_on(Ep2GoldTown.local_to_world("Bldg_Saloon", BULL_RIFLE_ON_BAR), front))
	if _drinks_said and not _bull_drank and _glass2 != null and _glass2.visible and (_barman == null or not _barman.is_serving()):
		_bull_drank = bar.take_glass(_glass2, _aabb_of(_glass2).size.y)
		if _bull_drank and _drinks_done > 0:
			bar.sip()

## Turned from the bar toward Lil Blunt, as far as his shoulders go without the rifle meeting the bar.
func _bull_talks_to() -> Vector3:
	var front: Vector3 = _bull_bar_front() - _bull.position
	var to: Vector3 = _player_pos - _bull.position
	var turn: float = clampf(wrapf(atan2(to.x, to.z) - atan2(front.x, front.z), -PI, PI), -BULL_TALK_TURN, BULL_TALK_TURN)
	return _bull.position + front.rotated(Vector3.UP, turn)

const BULL_TALK_TURN := deg_to_rad(80.0)

func _bull_both_hands() -> bool:
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero") as Ep2BullHero
	return hero == null or hero.hip == null or hero.hip.easy <= 0.0

## His rifle is up again and he stands the way he talks.
func _bull_stands_easy() -> bool:
	var hero: Ep2BullHero = _bull.get_node_or_null("BullHero") as Ep2BullHero if _bull != null else null
	return hero == null or hero.hip == null or (_bull_has_rifle() and hero.hip.easy >= 0.95)

## Inferno has his glass raised (or there is nothing to wait for): they drink together.
func _bull_glass_up() -> bool:
	var bar: Ep2BullBar = _bull_bar()
	return bar == null or not _bull_laid or bar.glass_state == Ep2BullBar.Glass.TOAST

func _bull_lifts_rifle() -> void:
	var bar: Ep2BullBar = _bull_bar()
	if bar != null:
		bar.lift()

## They drink as soon as Lil Blunt's weapon is down: his hand is free before it takes the glass.
func _drink_together() -> void:
	_drink_due = _in_room("Bldg_Saloon", -5.5) and _vm != null and _vm.rifle != null and not _vm.is_down()
	if not _drink_due:
		_start_drinking()

func _start_drinking() -> void:
	_drinks_done += 1
	if _in_room("Bldg_Saloon", -5.5):
		_fp_drink_t = 0.0
		_fp_gulped = false
		if _glass != null:
			_glass.visible = false                         # it is in his hand now
		_build_fp_glass()
	var bar: Ep2BullBar = _bull_bar()
	if bar != null:
		bar.sip()
		if _bull.anim != null and _bull.anim.has_animation(SmeltingFacilityChamber.BULL_SIP):
			_bull.play(SmeltingFacilityChamber.BULL_SIP, 1.0, 0.25)

## Lil Blunt's own gloved hand round his glass, on the camera. The node's origin is the middle of the rim, so it tips about his lips.
func _build_fp_glass() -> void:
	if _camera == null:
		return
	if _fp_glass == null:
		_fp_glass = Node3D.new()
		_fp_glass.name = "LilBluntGlass"
		_camera.add_child(_fp_glass)
		var tumbler: Node3D = _prop(WHISKEY_MODEL, FP_GLASS_H)
		_whiskey_look(tumbler)
		tumbler.name = "Tumbler"
		tumbler.reparent(_fp_glass, false)
		tumbler.transform = Transform3D(Basis(), Vector3(0.0, -FP_GLASS_H, 0.0))
		tumbler.visible = true
		var drink: MeshInstance3D = tumbler.find_child("Whiskey", true, false) as MeshInstance3D
		if drink != null:
			# this close to the eye the sun bleaches it: its own amber, unlit
			var amber: StandardMaterial3D = (drink.material_override as StandardMaterial3D).duplicate()
			amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			amber.albedo_color = Color(0.48, 0.18, 0.025, 0.95)
			drink.material_override = amber
			for n in tumbler.find_children("*", "MeshInstance3D", true, false):
				if n != drink:
					var clear: StandardMaterial3D = ((n as MeshInstance3D).material_override as StandardMaterial3D).duplicate()
					clear.albedo_color.a = 0.13
					clear.metallic_specular = 0.35
					clear.roughness = 0.25
					clear.rim = 0.2
					(n as MeshInstance3D).material_override = clear
		if Ep2Extras.has(Ep2Extras.GUN_HAND):
			var glove: Node3D = Ep2LilBluntArms.glove(false)
			glove.scale = Vector3.ONE * FP_GLOVE_SIZE
			var wide: Vector3 = _aabb_of(tumbler).size
			var round_glass: float = (maxf(wide.x, wide.z) * 0.5 + 0.001) / FP_GLOVE_SIZE
			Ep2LilBluntArms.mend_finger(glove, false)
			Ep2LilBluntArms.open_round(glove, false, round_glass)
			Ep2LilBluntArms.line_fist(glove, false, round_glass)
			_fp_glass.add_child(glove)
			Ep2ArmoryGunView._regrip(glove, Vector3(0.0, -FP_GLASS_H * 0.95, 0.0), Vector3(0.62, -0.52, 0.58), Vector3.UP)
			var eye: Vector3 = (Transform3D(Basis(), FP_GLASS_LIP) * glove.transform).affine_inverse() * Vector3.ZERO
			Ep2LilBluntArms.grow_forearm(glove, false, eye - Ep2LilBluntArms.mouth(false), 1.8, Ep2ArmoryGunView.HAND_FOREARM)
	_whiskey_level(_fp_glass.get_node("Tumbler") as Node3D, 1.0)
	_fp_glass.visible = true
	_fp_glass.position = FP_GLASS_DOWN
	_fp_glass.rotation = Vector3.ZERO

## How full a whiskey glass is (1 = as poured): the drink sinks toward the bottom of the glass.
func _whiskey_level(holder: Node3D, k: float) -> void:
	var drink: MeshInstance3D = holder.find_child("Whiskey", true, false) as MeshInstance3D if holder != null else null
	if drink == null:
		return
	if not drink.has_meta("full_y"):
		drink.set_meta("full_y", drink.position.y)
	var tall: float = (drink.mesh as CylinderMesh).height
	drink.scale.y = maxf(k, 0.05)
	drink.position.y = float(drink.get_meta("full_y")) - tall * 0.5 * (1.0 - drink.scale.y)

## Lil Blunt's glass: up to his lips nearly level, the base tips up and away while he swallows, level again, and back down to the bar.
func _tick_drink(delta: float) -> void:
	if _drink_due and _vm.is_down():
		_drink_due = false
		_start_drinking()
	if _fp_drink_t >= 0.0 and _fp_glass != null:
		_fp_drink_t += delta
		var k: float = clampf(_fp_drink_t / FP_DRINK_S, 0.0, 1.0)
		var lift: float = smoothstep(0.0, FP_SWALLOW_AT, k) * (1.0 - smoothstep(0.76, 1.0, k))
		var swallow: float = smoothstep(FP_SWALLOW_AT, 0.56, k) * (1.0 - smoothstep(0.66, 0.8, k))
		_fp_glass.position = FP_GLASS_DOWN.lerp(FP_GLASS_LIP, lift)
		_fp_glass.rotation = Vector3(lerpf(0.12 * lift, FP_GLASS_TILT, swallow), 0.0, 0.0)
		_whiskey_level(_fp_glass.get_node("Tumbler") as Node3D, 1.0 - 0.75 * smoothstep(0.42, 0.68, k))
		if not _fp_gulped and k >= FP_SWALLOW_AT:
			_fp_gulped = true
			_town_sfx("whiskey_gulp")
		if k >= 1.0:
			_fp_drink_t = -1.0
			_fp_glass.visible = false
			if _glass != null:
				_glass.visible = true
				_whiskey_level(_glass, 0.25)
			_bar_sound("glass_on_bar", _glass.global_position if _glass != null else _player_pos)
	if _bull != null and _bull.current_clip() == SmeltingFacilityChamber.BULL_SIP and not _bull_drinking() and _bull_drank:
		_bull.play(BULL_IDLE, 1.0, 0.3)

func _bull_drinking() -> bool:
	var bar: Ep2BullBar = _bull_bar()
	return bar != null and bar.glass_state != Ep2BullBar.Glass.NONE

## A set-down on the bar, heard from where it happened.
func _bar_sound(id: String, at: Vector3) -> void:
	bar_sound_played.emit(id, at)
	var path: String = Ep2TownSoundscape.file(id)
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.stream = load(path)
	p.unit_size = 6.0
	p.max_distance = 40.0
	_visuals.add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)

## True while either of them has the glass up (the rifle stays low then).
func is_drinking() -> bool:
	return _reaching_for_glass() or _fp_drink_t >= 0.0 or _bull_drinking()

func _reaching_for_glass() -> bool:
	return _drink_due and _beat == Beat.DRINKS

## A recorded town effect (Ep2TownSoundscape.ROOT, generated by scripts/generate-town-audio.mjs --sfx): the stamp, the Colt picked
## up off the street, the gulp of whiskey - all at Lil Blunt, so not spatial. Silent when the streamed pack lacks the file.
func _town_sfx(id: String) -> void:
	var path: String = Ep2TownSoundscape.file(id)
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = load(path)
	p.volume_db = -4.0
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func _hear_license_talk() -> void:
	_license_talk = true

## Turn Lil Blunt's eye to the three licenses on the left wall for one line, then back to Mike Dean.
func _look_at_license_wall() -> void:
	look_toward(Ep2GoldTown.local_to_world("Bldg_Certificates", LICENSE_WALL_AT + Vector3(0.0, 0.15, -LICENSE_WALL_STEP * 1.5)), 2.4)

func _look_at_minister() -> void:
	if _minister != null:
		look_toward(_minister.position + Vector3(0.0, MINISTER_HEIGHT * 0.85, 0.0), 2.4)

## Mike Dean's lines with a glance at the license wall on `wall_line` (the doc: "gesture or glance toward the left-wall display").
func _minister_steps(lines: Array, wall_line: int) -> Array:
	return (_caption_steps(lines.slice(0, wall_line)) + [{"do": "call", "fn": _look_at_license_wall}]
		+ _caption_steps(lines.slice(wall_line, wall_line + 1)) + [{"do": "call", "fn": _look_at_minister}]
		+ _caption_steps(lines.slice(wall_line + 1)))

func _build_license_wall() -> void:
	if _visuals != null:
		build_license_wall(_visuals)

## Static so every copy of the town hangs the same wall: the woods' copy is what he sees first from the street (skill ep2-interior-visible-on-approach).
static func build_license_wall(parent: Node3D) -> void:
	var e: Array = Ep2GoldTown.entry("Bldg_Certificates")
	if e.is_empty():
		return
	var wall := Node3D.new()
	wall.name = "LicenseWall"
	parent.add_child(wall)
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.24, 0.14, 0.07)
	frame_mat.roughness = 0.8
	var paper_mat := StandardMaterial3D.new()
	paper_mat.albedo_color = Color(0.93, 0.87, 0.72)
	paper_mat.roughness = 0.95
	for i in LICENSE_TIERS.size():
		var rank: int = LICENSE_TIERS.size() - 1 - i                    # 0 = Goldsmith's (front, highest) ... 2 = Prospector's (back)
		var local: Vector3 = LICENSE_WALL_AT + Vector3(0.0, -rank * LICENSE_WALL_RISE, -rank * LICENSE_WALL_STEP)
		var cert := Node3D.new()
		cert.name = "License%d" % (i + 1)
		cert.transform = Ep2GoldTown.building_xform(e) * Transform3D(Basis(Vector3.UP, -PI * 0.5), local)  # faces -x: into the room
		cert.set_meta("tier", str(LICENSE_TIERS[i][0]))
		wall.add_child(cert)
		var frame := MeshInstance3D.new()
		var fb := BoxMesh.new()
		fb.size = Vector3(0.52, 0.66, 0.03)
		frame.mesh = fb
		frame.material_override = frame_mat
		cert.add_child(frame)
		var paper := MeshInstance3D.new()
		var pq := QuadMesh.new()
		pq.size = Vector2(0.44, 0.58)
		paper.mesh = pq
		paper.material_override = paper_mat
		paper.position.z = 0.017
		paper.name = "Paper"
		cert.add_child(paper)
		var seal := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.055
		sm.bottom_radius = 0.055
		sm.height = 0.01
		seal.mesh = sm
		var seal_mat := StandardMaterial3D.new()
		seal_mat.albedo_color = LICENSE_TIERS[i][1]
		seal_mat.metallic = 0.7
		seal_mat.roughness = 0.35
		seal.material_override = seal_mat
		seal.rotation.x = PI * 0.5
		seal.position = Vector3(0.0, -0.17, 0.022)
		seal.name = "Seal"
		cert.add_child(seal)
		for t in [[str(LICENSE_TIERS[i][0]), 0.15, 34], ["BACKED BY THE wBTC VAULT", 0.04, 18], ["TIER %d OF 3" % (i + 1), -0.03, 18]]:
			var label := Label3D.new()
			label.text = str(t[0])
			label.font_size = int(t[2])
			label.pixel_size = 0.001
			label.modulate = Color(0.22, 0.13, 0.06)
			label.outline_size = 0
			label.width = 400.0
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.position = Vector3(0.0, float(t[1]), 0.02)
			label.double_sided = false
			cert.add_child(label)
	if not upgrade_license_wall(wall):
		# the printed certificates arrive with the streamed extras pack: look again twice a second until they are in
		var t := Timer.new()
		t.name = "LicenseArtWait"
		t.wait_time = 0.5
		t.autostart = true
		t.timeout.connect(func() -> void:
			if upgrade_license_wall(wall): t.queue_free())
		wall.add_child(t)

## Swap each placard for its printed certificate once every texture can load. True when the wall shows the printed art.
static func upgrade_license_wall(wall: Node3D) -> bool:
	if wall == null:
		return false
	if bool(wall.get_meta("printed", false)):
		return true
	for tier in LICENSE_TIERS:
		if not Ep2Extras.has(str(tier[2])):
			return false
	for i in LICENSE_TIERS.size():
		var cert: Node3D = wall.get_node_or_null("License%d" % (i + 1)) as Node3D
		if cert == null:
			continue
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load(str(LICENSE_TIERS[i][2])) as Texture2D
		mat.roughness = 0.9
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		(cert.get_node("Paper") as MeshInstance3D).material_override = mat
		for n in cert.get_children():
			if n is Label3D or n.name == "Seal":
				(n as Node3D).visible = false                   # the print carries its own title, lettering and seal
	wall.set_meta("printed", true)
	return true

const DUDE_SWAP_BTC := 1
func _dude_treats_horse() -> void:
	if armory.horse_is_sound() or _player_pos.distance_to(_stable_yard.dude_position()) > DUDE_TREATS_WITHIN:
		return
	var paid: bool = GameManager.purse_spend("btc", DUDE_SWAP_BTC)
	if not paid:
		GameManager.record_dude_credit(DUDE_SWAP_BTC)
	armory.take_horse(armory.horse_coat, Ep2ArmoryState.FROM_DUDE)
	if _hud != null:
		_hud.toast(("DUDE SWAPS THE WRECKED HORSE FOR A FRESH ONE · -1 BTC" if paid
			else "DUDE SWAPS THE WRECKED HORSE FOR A FRESH ONE · 1 BTC ON CREDIT TILL THE AUCTION"), 3.0)

func _show_finished() -> void:
	match _beat:
		Beat.OFFICE:
			_advance_to(Beat.TO_BAR)
		Beat.BAR:
			_advance_to(Beat.SQUARE_UP)

func _place(n: Node3D, p: Vector3) -> void:
	n.position = p
	n.visible = true

## Lil Blunt flicks the coin off his thumb at the barman: it leaves from low right of the camera, tumbles end over end in an arc
## and drops onto the bar at `p` with a ring and a few bounces. Without a camera it is just placed.
func _flick_coin(n: Node3D, p: Vector3) -> void:
	if _camera == null or not is_inside_tree():
		_place(n, p)
		return
	var from: Vector3 = _camera.global_transform * COIN_FLICK_FROM
	var parent: Node3D = n.get_parent() as Node3D
	if parent != null:
		from = parent.global_transform.affine_inverse() * from
	n.position = from
	n.rotation = Vector3.ZERO
	n.visible = true
	_coin_flicks += 1
	_town_sfx("coin_flick")
	var dist: float = from.distance_to(p)
	var dur: float = clampf(dist / 3.2, 0.45, 0.9)
	var peak: float = maxf(0.35, dist * 0.35)
	var axis: Vector3 = (p - from).cross(Vector3.UP).normalized()
	if axis.length_squared() < 0.5:
		axis = Vector3.RIGHT
	var tw: Tween = create_tween()
	tw.tween_method(func(k: float) -> void:
		n.position = from.lerp(p, k) + Vector3.UP * (4.0 * peak * k * (1.0 - k))
		n.basis = Basis(axis, k * COIN_FLICK_TURNS * TAU), 0.0, 1.0, dur)
	tw.tween_callback(func() -> void:
		_place(n, p)
		n.rotation = Vector3.ZERO
		_town_sfx("coin_land"))

## B7: a fresh whiskey goes on the bar the way a barman puts one there - up from under the bar, poured, slid along to `p`. A glass
## already standing on the bar is just set in its place; without his rig every glass is placed at once as before.
func _serve(glass: Node3D, p: Vector3) -> void:
	if _barman == null:
		_place(glass, p)
		return
	_barman.serve(glass, p)

## The sheriff pushes in through the saloon doors (if Lil Blunt outran him, he is already at the door) and walks up to the bar.
func _sheriff_enters_saloon() -> void:
	Ep2DrawMusic.begin(self)
	var outside: Vector3 = Ep2GoldTown.door_world("Bldg_Saloon", 1.2)
	if _sheriff.position.distance_to(outside) > 4.0:
		_sheriff.position = outside
	_sheriff.walk_path([Ep2GoldTown.door_world("Bldg_Saloon", -0.6), Ep2GoldTown.local_to_world("Bldg_Saloon", SHERIFF_SALOON)], 1.4)

func _sheriff_look_at_player() -> void:
	_sheriff.face_point(_player_pos)

func _tick(delta: float) -> void:
	if _jam_prompt and not _jam_offer():
		_hud.set_search_prompt("")
		_jam_prompt = false
	if _bath != null and _bath.prompt and not _bath.offer():
		_hud.set_search_prompt("")
		_bath.prompt = false
	_tick_ladder(delta)
	_tick_darts(delta)
	var indoors_or_script: bool = _show_active or _hold > 0.0 or _at_claim_office()
	var bath_room: bool = _bath != null and _in_room(BATH_HOUSE.PIECE, -0.4)
	_tick_hotel(delta, indoors_or_script or bath_room)      # no woman calls him from a window while he is in the bathhouse
	_tick_upstairs()
	if _assay != null:
		_assay.tick(delta, _player_pos, _in_room("Bldg_C", -0.4), indoors_or_script or _shop_open or _beat in [Beat.SQUARE_UP, Beat.DRAW])
	var hotel_focus: bool = _hotel != null and _hotel.owns_dialogue_space(_player_pos) or _assay != null and _assay.owns_dialogue_space()
	var story_scene: bool = indoors_or_script or _shop_open \
		or _beat in [Beat.BAR, Beat.SQUARE_UP, Beat.DRAW, Beat.OFFICE, Beat.WON, Beat.JOB, Beat.BODY, Beat.JAIL]
	var scene_speaks: bool = story_scene or hotel_focus
	var jam_room := is_instance_valid(_jam_keeper) and _in_room(JAM_SHOP, -0.4)
	_jam_focus = jam_room and not scene_speaks and not (_intro != null and _intro.has_the_floor())
	if not _jam_focus and _jam_wait > 0.0 and is_instance_valid(_jam_voice):
		_jam_voice.stop()
		_jam_wait = 0.0
		_jam_said.pop_back()
	if _bath != null:
		var story_calls: bool = story_scene or _intro != null and _intro.has_the_floor() or _law != null and _law.suspends_story()
		_bath.tick(delta, bath_room, not story_calls and not hotel_focus, story_calls)
	var shop_room: bool = jam_room or bath_room
	scene_speaks = scene_speaks or shop_room
	if _miners != null: _miners.set_foreground_speech(scene_speaks)
	if shop_room:
		_give_dialogue_the_floor()
	_step_jam_order(delta)
	if _stockpile != null and _stockpile.voice != null: _stockpile.voice.quiet = scene_speaks
	_sheriff_says_t = maxf(0.0, _sheriff_says_t - delta)
	if _people != null:
		_people.hold_remarks = shop_room or _sheriff_says_t > 0.0
		_people.brawl.aloud = not scene_speaks and _sheriff_says_t <= 0.0
		_people.quarrels = _people.brawl.aloud and not _mounted and not (_law != null and _law.is_arrest_active()) \
			and not (_intro != null and _intro.has_the_floor())
	if _train_shout_t > 0.0:
		_train_shout_t -= delta
		if _train_shout_t <= 0.0:
			_caption_line("SHERIFF", Ep2TownLaw.TRAIN_LINE)
	if _fine_toast_t > 0.0:
		_fine_toast_t = maxf(0.0, _fine_toast_t - delta)
		if _fine_toast_t == 0.0 and _hud != null:
			_hud.toast(_fine_toast_text, 3.4)
	if _law != null:
		_law.step(delta)
		if _law.retaliation.active: return
		if _law.suspends_story():
			_tick_people(delta)
			return
	var intro_busy: bool = _intro != null and _intro.has_the_floor()
	var duel: bool = _beat in [Beat.BAR, Beat.SQUARE_UP, Beat.DRAW]
	if _stable_yard != null:
		if _stable_yard.sale != null and not _depart_mounted: _stable_yard.sale.step_his(delta)
		_stable_yard.step(delta, _player_pos, duel or _hold > 0.0 or _show_active or intro_busy or _shop_open)
		if _stable_interaction_allowed():
			_stable_yard.try_auto_greet(_player_pos)         # Dude speaks the moment he sees Lil Blunt
		_dude_treats_horse()
	_tick_ufo(delta)
	if _town_audio != null:
		var speech_focus: bool = shop_room or indoors_or_script or hotel_focus or intro_busy or _shop_open
		_town_audio.step(delta, _people, _player_pos, speech_focus, duel)
		if not speech_focus and not duel and _town_audio.has_queued():
			_begin_carry_line(_town_audio.take_line())
	if _bumps != null and not _climbing() and not _on_balcony() and not _bathing():
		var shove: Vector3 = _bumps.step(delta, _player_pos)
		if shove.length_squared() > 0.0001:
			# Several ordinary collision moves, never a teleport through a wall. The town has no damage/hearts.
			var parts: int = maxi(1, ceili(shove.length() / 0.15))
			for i in parts:
				var next: Vector3 = _collide(_player_pos + shove / float(parts))
				_player_pos.x = next.x
				_player_pos.z = next.z
			if _vm != null:
				_vm.cam_kick = maxf(_vm.cam_kick, 0.045)
	_tick_people(delta)
	_tick_minister(delta)
	_tick_bull_route()
	_stand_bull_on_boards(delta)
	_tick_ride_off(delta)
	if _gatling != null:
		_gatling.step(delta)
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
		_flash.light_energy = 6.0 * _flash_t / 0.08
	match _beat:
		Beat.STREET:
			var office: Vector3 = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Certificates")).affine_inverse() * _player_pos
			if _sheriff != null and office.z < OFFICE_LOOK_Z and absf(office.x) < OFFICE_GREET_HALF:
				_sheriff_look_at_player()
			if _in_room("Bldg_Certificates", OFFICE_ENTER_Z):
				_advance_to(Beat.OFFICE)
		Beat.TO_BAR:
			if _in_room("Bldg_Saloon", -5.5):
				_advance_to(Beat.BAR)
		Beat.SQUARE_UP:
			_duel_ready = _player_pos.distance_to(DUEL_MARK) < 2.0 and not _opp.is_walking() and not _sheriff.is_walking()
			if _duel_ready and (_people == null or _people.duel_lane_clear()):
				_advance_to(Beat.DRAW)
		Beat.DRAW:
			_tick_draw(delta)
		Beat.WON:
			Ep2DrawMusic.finish(self)
			_won_t += delta
			# the Sheriff has called it; the body is there to be searched (the street cheers and dances meanwhile)
			if not _show_active and _won_t > 0.8:
				_advance_to(Beat.LOOT)
		Beat.LOOT:
			_won_t += delta
			var can: bool = _can_loot()
			if _hud != null and can != _loot_prompt:
				_hud.set_search_prompt(("Search him [E]" if TouchUi.keys_shown() else "Search him") if can else "")
			_loot_prompt = can
			# the Minister's panic and his prayer play out after the loot; the job follows once the street has had its cheer
			if _got_peacemaker and _panic_done and not _show_active and _won_t > _people_cheer_s():
				_advance_to(Beat.JOB)
		Beat.JOB:
			if not _job_said and not _sheriff.is_walking() and not _show_active:
				_job_said = true
				_sheriff.face_point(_player_pos)
				look_toward(_sheriff.position + Vector3(0.0, SHERIFF_HEIGHT * 0.9, 0.0), 2.4)
				# with the jailhouse streamed in he leads the way there; without it he sends him straight to Rich & Utah
				var lines: Array = JOB_LINES + (JOB_TO_JAIL_LINES if Ep2GoldTown.jail_v1 else ARMORY_SEND_LINES)
				_start_show(_caption_steps(lines) + [{"do": "call", "fn": release_look}], false)
			elif _job_said and not _show_active:
				_advance_to(Beat.JAIL_TIP if Ep2GoldTown.jail_v1 else Beat.TIP)
		Beat.JAIL_TIP:
			# the Sheriff leads: if Lil Blunt outruns him, the prisoner talks once the Sheriff is in too
			if _in_room("Bldg_Jail", -1.2) and (_sheriff == null or not _sheriff.is_walking()):
				_advance_to(Beat.JAIL)
		Beat.JAIL:
			# the exchange over, the hunt (lake -> river -> trains -> Fort Knox) is on; THEN the Sheriff sends him to Rich & Utah (step 4)
			if not _show_active:
				if _jail_done_t < 0.0:
					_jail_done_t = 0.0
					_investigation_open = true
					if _hud:
						_hud.toast("THE HUNT IS ON: WHO BROUGHT THE BEARS?", 3.8)
					if _sheriff != null:
						_sheriff.face_point(_player_pos)
					look_toward(_sheriff.position + Vector3(0.0, SHERIFF_HEIGHT * 0.9, 0.0), 2.4)
					_jail_sent = true
					_start_show(_caption_steps(ARMORY_SEND_LINES) + [{"do": "call", "fn": release_look}], false)
				else:
					_jail_done_t += delta
					if _jail_done_t > 0.6:
						_advance_to(Beat.TIP)
		Beat.TIP:
			if _before_rich():
				_armory_visited = true
				_advance_to(Beat.ARMORY)
		Beat.ARMORY:
			_armory_visited = true
			_tick_armory_guns(delta)
			if _hud != null:
				if _mounted:
					_hud.set_search_prompt("")
				elif _can_mount():
					_hud.set_search_prompt("Take the crank [E]")
				else:
					_hud.set_search_prompt(("Trade with Rich [E]" if TouchUi.keys_shown() else "Trade with Rich") if _at_armory_counter() else _ladder_prompt_text())
			_check_geared()
			_armory_t += delta
			if _gear_t >= 0.0 and not _show_active and not _mounted and _hold <= 0.0 and (_town_audio == null or not _town_audio.has_queued()) and not (_intro != null and _intro.is_busy()):
				_gear_t -= delta
				if _gear_t < 0.0:
					_advance_to(Beat.GEARED)
			elif not _armory_return:
				# section 4.3: the Gatling tested (a burst fired from the crank, then stepped off, Utah's intro wound up) is Inferno's cue.
				# With no Gatling streamed in (the pack is not mounted), he still comes once the visit has had its time.
				if _gat_tested_t < 0.0 and _mount_bursts > 0 and not _mounted:
					_gat_tested_t = 0.0
				var free: bool = not _show_active and not _shop_open and not _mounted and not (_intro != null and _intro.is_busy())
				if _gat_tested_t >= 0.0 and free:
					_gat_tested_t += delta
					if _gat_tested_t >= GATLING_TESTED_HOLD:
						_advance_to(Beat.BULL_BACK)
				elif _gatling == null and free and _armory_t > 25.0:
					_advance_to(Beat.BULL_BACK)
		Beat.BULL_BACK:
			_tick_bull_back(delta)
		Beat.BODY:
			if not _body_said and _bull_task == "at_body" and not _show_active and _player_pos.distance_to(_opp.position) < BODY_NEAR:
				_body_said = true
				_bull.face_point(_minister.position if _minister != null else _opp.position)
				look_toward(_opp.position + Vector3(0.0, 0.5, 0.0), 2.2)
				_start_show(_caption_steps(BODY_LINES) + [{"do": "call", "fn": release_look}], false)
			elif _body_said and not _show_active:
				_advance_to(Beat.DRINKS)
		Beat.DRINKS:
			_tick_drink(delta)
			_tick_bull_at_bar()
			if not _drinks_said and _bull_task == "at_bar" and not _show_active and _in_room("Bldg_Saloon", -5.5):
				_drinks_said = true
				_minister_goes_home()                 # while they drink, Mike Dean gets up and goes back behind his counter
				_pour_two()
				look_toward(_bull.head_world(), 2.0)
				# the toast, then they really drink (step 7), then Inferno points him back to Mike Dean (no paper) and Flux's kettle (step 8)
				_start_show(_caption_steps(DRINK_LINES)
					+ [{"do": "until", "pred": _bull_glass_up, "timeout": 6.0}, {"do": "call", "fn": _drink_together}, {"do": "wait", "t": FP_DRINK_S + 0.2},
					{"do": "until", "pred": func() -> bool: return not is_drinking(), "timeout": 5.0}, {"do": "call", "fn": _bull_lifts_rifle}, {"do": "until", "pred": _bull_stands_easy, "timeout": 4.0}]
					+ _caption_steps(INFERNO_LICENSE_LINES) + _caption_steps(FLUX_LINES) + [
					{"do": "call", "fn": release_look}], false)
			elif _drinks_said and not _show_active and not is_drinking() and _bull_has_rifle():
				# Inferno heads off to his cousin's; the story's next thread is the second visit to Mike Dean. He rode in, so he rides out:
				# back to his quad outside Rich's and away up the road he came in on
				_bull_task = "leaving"
				var out_door: Vector3 = Ep2GoldTown.door_world("Bldg_Saloon", 3.0)
				_ensure_quad_parked()
				_bull_route([Ep2GoldTown.door_world("Bldg_Saloon", -1.0), out_door] + _bull_way_to(_quad.dismount_spot(), out_door), 1.6)
				_advance_to(Beat.MINISTER2)
		Beat.MINISTER2:
			# the second visit: in at the counter - the license / bond close, then the referral to Dude (steps 9-10)
			# Mike Dean speaks once Lil Blunt is inside, as the Sheriff does
			if not _minister2_said and not _show_active and _in_room("Bldg_Certificates", OFFICE_ENTER_Z) \
					and (_minister == null or not _minister.is_walking()):
				_minister2_said = true
				if _minister != null:
					_minister_faces_him()
					look_toward(_minister.position + Vector3(0.0, MINISTER_HEIGHT * 0.85, 0.0), 2.4)
				_start_show(_minister_steps(MINISTER2_LINES, MINISTER_WALL_LINE) + [{"do": "call", "fn": _hear_license_talk},
					{"do": "call", "fn": release_look}], false)
			elif _minister2_said and not _show_active:
				_advance_to(Beat.STABLES)
		Beat.STABLES:
			if _horse_bought and not _show_active:
				_after_story()
		Beat.GEARED:
			if _hud != null:
				_hud.set_search_prompt(("Mount horse [E]" if TouchUi.keys_shown() else "Mount horse") if can_mount_departure() \
					else "Let Dude finish" if mount_waits_for_dude() else "")
			if _depart_mounted:
				_end_t = maxf(0.0,_end_t-delta)
				var mount_k: float = smoothstep(0.0,1.0,1.0-_end_t/1.2)
				if _stable_yard != null and _stable_yard.sale != null:
					_stable_yard.sale.step_his(delta)
					if _stable_yard.sale.throwing():                      # he steps up to its side and throws the saddle on
						var near: Vector3 = _depart_from.lerp(_depart_by, smoothstep(0.0, 0.45, _stable_yard.sale.throw_t))
						_player_pos = Vector3(near.x, _player_pos.y, near.z)
						if _stable_yard.sale.throw_t >= 0.45: _depart_from = _player_pos
				if _stable_yard == null or _stable_yard.sale == null or not _stable_yard.sale.throwing(): _player_pos = _depart_from.lerp(_depart_to,mount_k)
				eye_height = lerpf(1.55,2.18,mount_k)
				if _end_t == 0.0 and _handoff_ok(): _advance_to(Beat.DONE)

	_tick_rich_counter()
	if _stable_yard != null and _hud != null:
		var show_prompt: bool = _stable_interaction_allowed() and _stable_yard.can_talk(_player_pos)
		if can_mount_departure():
			return                                            # "Mount horse [E]" (GEARED above) is the only verb beside a horse
		var patch_prompt: bool = not show_prompt and can_use_bud_patch()
		if patch_prompt:
			_hud.set_search_prompt("Buy Chill Buds [E]" if TouchUi.keys_shown() else "Buy Chill Buds")
			show_prompt = true
		elif show_prompt:
			_hud.set_search_prompt("Talk to Dude [E]" if TouchUi.keys_shown() else "Talk to Dude")
		elif _stable_prompt_shown and _beat != Beat.ARMORY:
			_hud.set_search_prompt("")
		_stable_prompt_shown = show_prompt
	if _hud != null and _jam_offer():
		if not _jam_prompt and not TouchUi.keys_shown():
			_hud.toast("Homemade jam - " + _jam_price(), 3.0)      # a phone draws no key prompt: the price still comes before the press
		_jam_prompt = true
		_hud.set_search_prompt("Buy homemade jam - " + _jam_price() + (" [E]" if TouchUi.keys_shown() else ""))
	if _hud != null and _bath != null and _bath.offer():
		if not _bath.prompt and not TouchUi.keys_shown():
			_hud.toast("Hot bath - " + BATH_HOUSE.price(), 3.0)
		_bath.prompt = true
		_hud.set_search_prompt(("Take the bath you paid for" if _bath.owed else "Take a hot bath - " + BATH_HOUSE.price()) + (" [E]" if TouchUi.keys_shown() else ""))

func _bathing() -> bool:
	return _bath != null and _bath.busy()

func _stable_interaction_allowed() -> bool:
	return (_world_revisit or _beat not in [Beat.BAR, Beat.SQUARE_UP, Beat.DRAW, Beat.GEARED, Beat.DONE]) and _hold <= 0.0 and not _show_active and not _shop_open and not (_intro != null and _intro.has_the_floor())

func _on_stable_line(who: String, text: String, id: String, _voice: String) -> void:
	var seconds: float = Ep2Speech.pace(id, text)
	_keeps(_town_speaker(who), seconds)
	if _hud != null:
		_hud.speech("%s: %s" % [who, text], seconds, Ep2Speech.hide_caption(id))
	if id != "":
		line_spoken.emit(id)
		if Ep2TownVoiceBank.LINES.has(id):
			if _town_audio != null: _town_audio.silence_greeting()
			var recording: AudioStream = Ep2TownVoiceBank.stream(id)
			if recording != null:
				var am: Node = get_node_or_null("/root/AudioManager")
				if am != null: am.play_voice(id, recording)
		if id == "dude_ranch_16" and _hud != null:     # the hint goes with his one telling: where the buds are, never a caption of his words
			_hud.toast("BUY CHILL BUDS AT DUDE'S PATCH  ·  OUTSIDE THE EAST FENCE", 4.2)
	captioned.emit(who, text)

func _on_stable_horse_bought(_paid: int, _credit: int) -> void:
	_horse_bought = true
	GameManager.map_active_destination = "logans_lake"
	GameManager.save_session()
	if _hud != null:
		_hud.objective = "Take your horse to Logan's Lake first so she can drink and cool down. It's on the map."

func can_mount_departure() -> bool:
	if not (_beat == Beat.GEARED and _horse_bought and not _world_revisit and not _mounted_transport and not _depart_mounted and not _show_active):
		return false
	if _stable_yard == null:
		return _player_pos.distance_to(DEPART_HORSE) < 3.0
	return not _stable_yard.conversation_active() and _stable_yard.mount_candidate(_player_pos) >= 0

## Beside a horse he may take, while Dude still has something to say: the mount waits for his last word.
func mount_waits_for_dude() -> bool:
	if _beat == Beat.GEARED and _horse_bought and not _world_revisit and not _depart_mounted and _stable_yard != null \
			and _stable_yard.sale != null and _stable_yard.sale.coming() and _stable_yard.nearest_horse(_player_pos) > 0: return true
	return _beat == Beat.GEARED and _horse_bought and not _world_revisit and not _depart_mounted and _stable_yard != null \
		and _stable_yard.conversation_active() and _stable_yard.mount_candidate(_player_pos) >= 0

## He is swinging up onto the horse at Dude's, or up and waiting for the trail.
func is_mounting_departure() -> bool:
	return _depart_mounted

func _wants_handoff() -> bool:
	return _beat == Beat.GEARED and _depart_mounted and not _show_active

## True when Lil Blunt is inside `piece` deeper than `depth` (local z, negative = inside), between its front and its back wall.
func _in_room(piece: String, depth: float) -> bool:
	var e: Array = Ep2GoldTown.entry(piece)
	var lp: Vector3 = Ep2GoldTown.building_xform(e).affine_inverse() * _player_pos
	var fp: Array = Ep2GoldTown.FOOTPRINT["Bldg_Armory2" if piece == "Bldg_Armory" and Ep2GoldTown.armory_v2 else piece]
	return lp.z < depth and lp.z > -float(fp[1]) and absf(lp.x) < float(fp[0]) * 0.5

## A bounded room check: walking behind the office must not mute the back-lot miners.
func _at_claim_office() -> bool:
	var b: String = "Bldg_Certificates"
	var p: Vector3 = Ep2GoldTown.building_xform(Ep2GoldTown.entry(b)).affine_inverse() * _player_pos
	var fp: Array = Ep2GoldTown.FOOTPRINT[b]
	return absf(p.x) < float(fp[0]) * 0.5 and p.z < 0.05 and p.z > -float(fp[1])

func _give_dialogue_the_floor() -> void:
	if _miners != null:
		_miners.set_foreground_speech(true)
	if _town_audio != null:
		_town_audio.silence_greeting()

## The cast: the Sheriff strolls where he is sent (after his delay) and turns to whoever he is talking to; the stranger walks and squares up.
func _tick_people(delta: float) -> void:
	_tick_shopkeepers(delta)
	if _sheriff_delay > 0.0:
		_sheriff_delay -= delta
		if _sheriff_delay <= 0.0 and not _sheriff_goes.is_empty():
			_sheriff.walk_path(_sheriff_goes, 1.35)
			_sheriff_goes = []
	if not _sheriff.is_walking():
		if _beat == Beat.DRAW:
			_sheriff.face_point((DUEL_MARK + OPP_MARK) * 0.5)
		elif _beat in [Beat.OFFICE, Beat.BAR, Beat.WON, Beat.JOB]:
			_sheriff_look_at_player()
	if _beat == Beat.SQUARE_UP and not _opp.is_walking():
		_opp.face_point(DUEL_MARK)
		_opp.hold_clip("Hover")
	# the Armory's two turn to whoever comes in the door of the shop
	if _people != null:
		_people.set_context("duel" if _beat in [Beat.BAR, Beat.SQUARE_UP, Beat.DRAW] else ("quiet" if _beat in [Beat.OFFICE, Beat.WON, Beat.JOB, Beat.BODY, Beat.JAIL] else "normal"))
		_update_keep_clear()
		_people.step(delta, _player_pos)
	if _miners != null:
		# the back-lot miners talk only when Lil Blunt is in earshot and no story scene is speaking (never over the draw or a briefing)
		var free_talk: bool = not (_beat in [Beat.BAR, Beat.SQUARE_UP, Beat.DRAW, Beat.OFFICE, Beat.WON, Beat.JOB, Beat.BODY, Beat.JAIL])
		_miners.player_pos = _player_pos if free_talk else Vector3(0.0, 0.0, -9999.0)
	_step_doors(delta)
	if _player_aim != null:
		_player_aim.position = _player_pos + Vector3.UP
	if _accomplice != null:
		_prisoner_scene.step(_player_pos, _sheriff.position, _talking, _beat == Beat.JAIL)
		_accomplice.step(delta)
	if _rich_brain != null:
		_rich_brain.step(delta, _player_pos)
		_utah_brain.step(delta, _player_pos)
	elif _rich != null and _beat in [Beat.TIP, Beat.ARMORY, Beat.GEARED] and _in_room("Bldg_Armory", -2.0):
		_rich.face_point(_player_pos)
		if _utah != null:
			_utah.face_point(_player_pos)
	_sheriff.step(delta)
	_minister.step(delta)
	_give_way(delta)
	_opp.step(delta)
	_tick_opp_draw(delta)
	_tick_opp_close_look(delta)
	if not _opp_gun_real and _revolver != null and Ep2Extras.state() == "ready":
		_arm_stranger()
	_bartender.step(delta)
	if _barman != null:
		_barman.step(delta)

# --- the draw ---------------------------------------------------------------------------------------------------------

func _start_round() -> void:
	_player_drawn = false
	_draw_state = "wait"
	_draw_t = 0.0
	_opp_pool = null
	_draw_wait = _rng.randf_range(DRAW_WAIT_MIN, DRAW_WAIT_MAX)
	_opp.position = OPP_MARK
	_face_folk(_opp, DUEL_MARK)
	_opp.set_pose("idle")
	_opp.hold_clip("Hover")                   # B7: his gun hand hangs over the holster, fingers ready, until the bell
	_opp.dead = false
	_opp.rotation = Vector3(0.0, _opp.rotation.y, 0.0)
	_holster_revolver()
	_end_gloat()
	if not _stretched:
		_begin_stretch()
	_sheriff.position = WITNESS_MARK
	look_toward(OPP_MARK + Vector3(0.0, 1.6, 0.0), 3.0)

## Seconds the stranger takes from the bell to his shot this round.
func opp_reaction() -> float:
	return OPP_REACTION + OPP_REACTION_STEP * float(mini(_losses, 3))

func _tick_draw(delta: float) -> void:
	_draw_t += delta
	match _draw_state:
		"wait":
			if _stretch_left > 0.0:
				_draw_t = 0.0
				_tick_stretch(delta)
				return
			if _draw_t > 0.6:
				release_look()
			if _draw_t >= _draw_wait and _hold <= 0.0:
				if _town_audio == null or not _town_audio.ring_bell(): return
				_draw_state = "go"
				_draw_t = 0.0
				draw_bell_rung.emit()
				_opp_draws()
				if _hud:
					_hud.objective = "Enter to draw, then shoot!" if TouchUi.keys_shown() else "DRAW!"
		"go":
			if _draw_t >= opp_reaction():
				_opp_fires()
		"won":
			if _opp_pool == null and _draw_t > 0.55:
				var back: Vector3 = -Vector3(sin(_opp.rotation.y), 0.0, cos(_opp.rotation.y))
				var at: Vector3 = _opp.position + back * 0.75
				at.y = 0.0
				_opp_pool = BLOOD_FX.pool(_visuals, at, 0.55)
			if _draw_t > 0.8 and not _show_active:
				_advance_to(Beat.WON)
		"lost":
			_tick_gloat(delta)
			var shown: float = _gloat_shown_s()
			if _hud:
				_hud.fade = clampf((_draw_t - shown) / 0.5, 0.0, 1.0)
			if _draw_t > shown + 0.6 and not _show_active and _hold <= 0.0:
				_restage()
				_begin_carry_line("vo_sheriff_lose")
				_draw_state = "relost"
				_draw_t = 1.6
		"relost", "foul":
			if _hud and _draw_state == "relost":
				_hud.fade = clampf(1.0 - (_draw_t - 1.6) / 0.7, 0.0, 1.0)
			if _hold <= 0.0 and _draw_t > 2.4:
				if _hud:
					_hud.fade = 0.0
					_hud.objective = "Listen for the bell. Hands still until it rings."
				_start_round()

func _restage() -> void:
	_player_pos = DUEL_MARK
	_look_yaw = _yaw_to(DUEL_MARK, OPP_MARK)
	_look_pitch = -0.02
	eye_height = FPS_EYE_HEIGHT
	release_look()
	_end_gloat()
	_holster_revolver()
	_opp_cut_to("Hover")

## He loosens up on his mark: the neck stretch once, the eye drawn in on him, and the wait for the bell starts when he is done.
func _begin_stretch() -> void:
	if not _opp_has("NeckStretch"):
		return
	_stretched = true
	_stretch_left = OPP_STRETCH_S
	_opp_cut_to("NeckStretch")

func _tick_stretch(delta: float) -> void:
	var was: float = OPP_STRETCH_S - _stretch_left
	_stretch_left = maxf(0.0, _stretch_left - delta)
	if was < OPP_CRACK_S and OPP_STRETCH_S - _stretch_left >= OPP_CRACK_S:
		_opp_sound(OPP_CRACK[0], OPP_CRACK[1], OPP_CRACK[2])
	if _stretch_left <= 0.0:
		_end_stretch()

func _end_stretch() -> void:
	_stretch_left = 0.0
	if _opp.current_clip() == "neckstretch":
		_opp.hold_clip("Hover")

func is_opp_stretching() -> bool:
	return _stretch_left > 0.0

## How long this loss shows him gloating before the fade: all of it the first time, the roar and the Bitcoin after that.
func _gloat_shown_s() -> float:
	return GLOAT_S if _losses <= 1 else GLOAT_S - GLOAT_AGAIN_FROM

## He won: once his gun is back down from the shot he laughs himself silly, and Lil Blunt watches it from the dust.
func _tick_gloat(delta: float) -> void:
	eye_height = lerpf(FPS_EYE_HEIGHT, FALLEN_EYE, smoothstep(0.0, 0.5, _draw_t))
	look_toward(_opp.position + Vector3(0.0, 1.05, 0.0), 4.0)
	if not _opp_has("Gloat"):
		return
	var from: float = _gloat_t
	if _gloat_t < 0.0:
		if _draw_t < 0.35:
			return
		from = 0.0 if _losses <= 1 else GLOAT_AGAIN_FROM
		_gloat_t = from
		_opp.hold_clip("Gloat")
		_opp.anim_player().seek(from, false)
	_gloat_t += delta
	for cue in OPP_LAUGHS:
		if float(cue[0]) >= from and float(cue[0]) < _gloat_t:
			_opp_sound(cue[1], cue[2], cue[3])
	if _won_coin != null:
		_won_coin.visible = _gloat_t >= OPP_COIN_S

func _end_gloat() -> void:
	_gloat_t = -1.0
	if _won_coin != null:
		_won_coin.visible = false

func is_opp_gloating() -> bool:
	return _gloat_t >= 0.0

func won_coin() -> Node3D:
	return _won_coin

func _opp_has(clip: String) -> bool:
	return _opp != null and _opp.anim_player() != null and _opp.anim_player().has_animation(clip)

## His own voice and bones, heard clearly across the street.
func _opp_sound(path: String, pitch: float, db: float) -> void:
	if not ResourceLoader.exists(path):
		return
	if _opp_voice == null:
		_opp_voice = AudioStreamPlayer3D.new()
		_opp_voice.name = "StrangerVoice"
		_opp_voice.bus = "SFX"
		_opp_voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		_opp_voice.position = Vector3(0.0, 1.6, 0.0)
		_opp.add_child(_opp_voice)
	_opp_voice.stream = load(path)
	_opp_voice.pitch_scale = pitch
	_opp_voice.volume_db = db
	_opp_voice.play()
	Ep2Mouth.hear(_opp_voice)

## The eye drawn in on him while he stretches or gloats, and let out again in time for the bell.
func _tick_opp_close_look(delta: float) -> void:
	var on: bool = _beat == Beat.DRAW and ((_draw_state == "wait" and _stretch_left > 0.45) or (_draw_state == "lost" and _gloat_t >= 0.0))
	if not on and _scope_k <= 0.0:
		return
	_scope_fov = OPP_CLOSE_FOV
	_scope_k = move_toward(_scope_k, 1.0 if on else 0.0, delta / 0.45)
	if _draw_state in ["relost", "won"]:
		_scope_k = 0.0
	if _hud != null:
		_hud.show_crosshair = _scope_k <= 0.0          # never drawn over his face

## The weapon stays completely out of frame until the player draws after the bell.
func _viewmodel_lowered() -> bool:
	if _saddle_in_hand() and (_stable_yard.sale.needs_both_hands() or not Ep2OneHand.can(armory.equipped)): return true
	return _jam_t >= 0.0 or _bathing() or (_beat == Beat.DRAW and not _player_drawn) or _reaching_for_glass() or _fp_drink_t >= 0.0   # the glass is up

## Feet stay planted in the duel: he may look and aim, not walk.
func _current_speed() -> float:
	return 0.0 if _beat == Beat.DRAW else super._current_speed()

## A shot before the word is a FOUL (the round is redone); after it, the round is real.
func draw_weapon() -> bool:
	if _beat != Beat.DRAW or _draw_state != "go" or _player_drawn or not has_player_control():
		return false
	_player_drawn = true
	return true

func shoot() -> bool:
	if _climbing():
		return false                                   # both hands are on the rungs (no shot, reload or swap until he is off the ladder)
	if _at_darts():
		return has_player_control() and _darts.draw_back()
	if _beat == Beat.DRAW and _draw_state == "go" and not _player_drawn:
		if not TouchUi.is_touch():
			return false
		if not draw_weapon():
			return false
	if _mounted:
		if not has_player_control() or _gatling == null:
			return false
		if _gatling.fire_burst(0.7):
			_mount_bursts += 1
			if _people != null: _people.notify_danger(_player_pos, 32.0)
			if _miners != null: _miners.notify_danger(_player_pos)
			if _stockpile != null: _stockpile.hear_shot(_camera.global_position, -_camera.global_transform.basis.z)
			return true
		if _hud != null:
			_hud.toast("THE DRUM IS EMPTY", 1.4)
		return false
	if _beat == Beat.DRAW and _draw_state == "wait" and has_player_control():
		_fouls += 1
		_end_stretch()
		_draw_state = "foul"
		_draw_t = 0.0
		_begin_carry_line("vo_sheriff_foul")
		if _hud:
			_hud.objective = "FOUL - wait for the word."
		return false
	if _beat == Beat.DRAW and _draw_state != "go":
		return false
	return super.shoot()

func _on_player_shot() -> void:
	if _people != null: _people.notify_danger(_player_pos)
	if _miners != null: _miners.notify_danger(_player_pos)
	var eye: Vector3 = _camera.global_position if _camera != null else _player_pos + Vector3(0.0, eye_height, 0.0)
	var dir: Vector3 = -_camera.global_transform.basis.z if _camera != null else Vector3(sin(_look_yaw), 0.0, cos(_look_yaw))
	if _stockpile != null: _stockpile.hear_shot(eye, dir)
	var in_draw: bool = _beat == Beat.DRAW and _draw_state == "go"
	if in_draw and aim_hits_opponent(eye, dir):
		_draw_state = "won"
		_draw_t = 0.0
		var axis_hit: Vector3 = opponent_hit_point(eye, dir)
		var outward: Vector3 = eye - axis_hit
		if outward.length_squared() < 0.0001:
			outward = -dir
		outward = outward.normalized()
		var wound: Vector3 = axis_hit + outward * 0.18
		BLOOD_FX.wound(_visuals, _opp, wound, dir, 1.0, _blow_kind())
		_opp.corpse_pool = false                  # the draw pours its own pool (_opp_pool)
		_opp.fall_dead()
		_opp.hold_clip("Fall")                    # B7: his arms fly up as he goes over; the Borchardt leaves his hand
		_drop_revolver()
		person_died.emit("town_stranger", _opp, false)
		if _hud:
			_hud.objective = ""
		return
	var stop: float = INF
	if _law != null:
		var hit: Dictionary = _law.player_shot(eye, dir, in_draw)
		if str(hit.get("kind", "miss")) != "miss":
			stop = float(hit.get("t", INF))
	if _gatling != null and armory.equipped != Ep2ArmoryState.BOW:
		_gatling.gunshot(eye, dir, stop)

## A landed pickaxe swing in town: whatever the pick reaches takes it (Ep2TownLaw.melee_swing - glass, timber, the street, people).
func _on_pickaxe_hit() -> void:
	if _law == null:
		return
	var eye: Vector3 = _camera.global_position if _camera != null else _player_pos + Vector3(0.0, eye_height, 0.0)
	var dir: Vector3 = -_camera.global_transform.basis.z if _camera != null else Vector3(sin(_look_yaw), 0.0, cos(_look_yaw))
	_law.melee_swing(eye, dir, shot_reach(160.0))

## The draw's stranger is the town's one hostile in the sights (townsfolk never turn the sight red: shooting them is a crime).
func aim_on_target(eye: Vector3, dir: Vector3) -> bool:
	return _beat == Beat.DRAW and _draw_state == "go" and _opp != null and aim_hits_opponent(eye, dir)

## True when a ray from `eye` along `dir` passes within OPP_HIT_R of the stranger's body (feet to hat).
func aim_hits_opponent(eye: Vector3, dir: Vector3) -> bool:
	var points: Array = _opp_ray_points(eye, dir)
	return (points[0] as Vector3).distance_to(points[1] as Vector3) < OPP_HIT_R

## The point on the stranger's body axis closest to this aim ray (the winning wound).
func opponent_hit_point(eye: Vector3, dir: Vector3) -> Vector3:
	return _opp_ray_points(eye, dir)[1]

func _opp_ray_points(eye: Vector3, dir: Vector3) -> Array:
	var a: Vector3 = _opp.position + Vector3(0.0, 0.3, 0.0)
	var b: Vector3 = _opp.position + Vector3(0.0, _opp.height_m, 0.0)
	var d: Vector3 = dir.normalized()
	# closest points between the ray and the body's axis
	var u: Vector3 = b - a
	var w0: Vector3 = eye - a
	var aa: float = d.dot(d)
	var bb: float = d.dot(u)
	var cc: float = u.dot(u)
	var dd: float = d.dot(w0)
	var ee: float = u.dot(w0)
	var den: float = aa * cc - bb * bb
	var sc: float = 0.0
	var tc: float = 0.0
	if den > 1e-6:
		sc = (bb * ee - cc * dd) / den
		tc = clampf((aa * ee - bb * dd) / den, 0.0, 1.0)
	sc = maxf(sc, 0.0)
	return [eye + d * sc, a + u * tc]

## Put the Borchardt in the holder once it can be loaded; the primitive holds its place until then.
func _arm_stranger() -> void:
	if not Ep2Extras.has(Ep2Extras.BORCHARDT_GUN):
		if _revolver.get_child_count() == 0:
			var stand_in: Node3D = _make_revolver()
			stand_in.name = "BorchardtStandIn"
			_revolver.add_child(stand_in)
		return
	for old in _revolver.get_children():
		old.queue_free()
	var gun: Node3D = (load(Ep2Extras.BORCHARDT_GUN) as PackedScene).instantiate() as Node3D
	gun.name = "Borchardt"
	_revolver.add_child(gun)
	_opp_gun_real = true

## Where the holder goes for his fist to close on the grip.
static func opp_gun_in_hand() -> Vector3:
	return COWBOY_HAND_DRAW * COWBOY_HEIGHT - OPP_GUN_GRIP

## The bell: the baked "Draw" arm comes up and the pistol travels from the hip into his fist (a short, readable move; he fires well after it lands).
func _opp_draws() -> void:
	_opp.set_pose("draw")
	_opp_cut_to("Draw")                           # the Draw clip opens on the Hover pose: no cross-fade (it would lift the hand off the grip)
	if _revolver.get_parent() != _opp:
		_revolver.reparent(_opp, false)
	_revolver.visible = true
	_opp_draw_k = 0.0
	if _opp_hand == null:
		_opp.kick()                               # the unrigged two-mesh cowboy: no arm to see, so the body jerks

## The draw. Rigged: the Borchardt stays in the holster while his hand comes down onto it, and from the grip (OPP_GRIP_T) it is
## carried by the hand - out of the leather, up, aimed - never ahead of it. The unrigged two-mesh cowboy keeps the hip-to-fist glide.
func _tick_opp_draw(delta: float) -> void:
	if _opp_draw_k < 0.0:
		return
	if _opp_hand != null:
		_opp_draw_k += delta
		if _opp_draw_k >= OPP_GRIP_T:
			_revolver.reparent(_opp_hand, false)
			_revolver.transform = _opp_hold
			_opp_draw_k = -1.0
		return
	_opp_draw_k = minf(_opp_draw_k + delta / OPP_DRAW_S, 1.0)
	var k: float = smoothstep(0.0, 1.0, _opp_draw_k)
	_revolver.position = OPP_HOLSTER.lerp(opp_gun_in_hand(), k)
	_revolver.rotation = OPP_HOLSTER_ROT.lerp(Vector3.ZERO, k)
	if _opp_draw_k >= 1.0:
		_opp_draw_k = -1.0

func _dress_duel_cowboy() -> void:
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(_opp)
	if sk == null or _opp.anim_player() == null or not _opp.anim_player().has_animation("Draw"):
		return
	if ResourceLoader.exists(COWBOY_MODEL):
		var src: Node3D = (load(COWBOY_MODEL) as PackedScene).instantiate() as Node3D
		var mat: Material = null
		for mi in src.find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = mi
			if m.mesh != null and m.mesh.get_surface_count() > 0:
				mat = m.get_active_material(0)
				break
		src.free()
		if mat != null:
			for mi in sk.find_children("*", "MeshInstance3D", true, false):
				if str(mi.name) != "MouthInside":
					(mi as MeshInstance3D).material_override = mat
	var rel: Transform3D = Ep2SpatialFit.to_actor(sk, _opp)
	var ap: AnimationPlayer = _opp.anim_player()
	var hand: int = sk.find_bone("RightHand")
	ap.play("Draw")
	ap.seek(ap.current_animation_length, true)
	# gun (his frame) = hand (his frame) * hold  ->  hold = hand^-1 * gun
	_opp_hold = (rel * sk.get_bone_global_pose(hand)).affine_inverse() * Transform3D(Basis(), opp_gun_in_hand())
	ap.stop()
	_opp.play_clip("Idle")
	_opp_hand = BoneAttachment3D.new()
	_opp_hand.name = "Hold_Revolver"
	sk.add_child(_opp_hand)
	_opp_hand.bone_name = "RightHand"
	_opp_thigh = sk.find_bone("RightUpLeg")
	if _opp_thigh >= 0:
		_opp_thigh_hold = (rel * sk.get_bone_global_rest(_opp_thigh)).affine_inverse() * Transform3D(Basis.from_euler(OPP_HOLSTER_ROT), OPP_HOLSTER)
		sk.skeleton_updated.connect(_carry_holstered.bind(sk))
	_won_coin = _prop(COIN_MODEL, OPP_COIN_SIZE / _opp.model.scale.x)
	var palm := BoneAttachment3D.new()
	palm.name = "Hold_Bitcoin"
	sk.add_child(palm)
	palm.bone_name = "LeftHand"
	_won_coin.name = "WonBitcoin"
	_won_coin.reparent(palm, false)
	_won_coin.position = OPP_COIN_AT

## The holstered Borchardt moves with the leather on his thigh (the strut, the jig); drawn or dropped, it is left alone.
func _carry_holstered(sk: Skeleton3D) -> void:
	if _revolver == null or _revolver.get_parent() != _opp or _opp_draw_k >= 0.0:
		return
	_revolver.transform = Ep2SpatialFit.to_actor(sk, _opp) * sk.get_bone_global_pose(_opp_thigh) * _opp_thigh_hold

## Hold `clip` on the stranger from its first frame, without a cross-fade: Draw opens on the Hover pose and Recoil on the aim, so the
## arm carries on from exactly where it is.
func _opp_cut_to(clip: String) -> void:
	var blend: float = _opp.clip_blend
	_opp.clip_blend = 0.0
	_opp.hold_clip(clip)
	_opp.clip_blend = blend
	var ap: AnimationPlayer = _opp.anim_player()
	if ap != null and ap.has_animation(clip):
		ap.play(clip, 0.0)
		ap.seek(0.0, true)

## The stranger's Borchardt in his hand's frame (identity when he is the unrigged two-mesh cowboy).
func opp_gun_hold() -> Transform3D:
	return _opp_hold

func get_opp_hand() -> BoneAttachment3D:
	return _opp_hand

func get_barman() -> Ep2BarmanArms:
	return _barman

## The Borchardt back in its holster on his hip, barrel down (a new round, a restage).
func _holster_revolver() -> void:
	if _revolver == null:
		return
	if _revolver.get_parent() != _opp:
		_revolver.reparent(_opp, false)
	_opp_draw_k = -1.0
	_revolver.visible = true
	_revolver.position = OPP_HOLSTER
	_revolver.rotation = OPP_HOLSTER_ROT

## He falls: the Borchardt leaves his hand and lies in the dirt by him, on its side - E there takes it (and the map) in Beat.LOOT.
func _drop_revolver() -> void:
	if _revolver == null:
		return
	_opp_draw_k = -1.0
	var at: Vector3 = _opp.to_global(Vector3(-0.42, 0.0, 0.38)) if _opp.is_inside_tree() else _opp.position + Vector3(-0.42, 0.0, 0.38)
	_revolver.reparent(_visuals, false)
	_revolver.position = Vector3(at.x, 0.045, at.z)
	_revolver.rotation = Vector3(0.0, _opp.rotation.y + 0.9, PI * 0.5)
	_revolver.visible = true

## Where the round leaves the Borchardt's barrel (the origin is on the bore; the barrel runs +z).
func _opp_muzzle() -> Vector3:
	if _revolver != null and _revolver.is_inside_tree():
		return _revolver.to_global(Vector3(0.0, 0.0, 0.223))
	return _opp.position + Vector3(0.3, 1.2, 0.4)

func _opp_fires() -> void:
	if _opp_hand != null:
		_opp_cut_to("Recoil")                     # B7: the shot kicks his forearm and the gun up, and he brings it back down
	else:
		_opp.kick()
	_losses += 1
	_player_drawn = false                         # knocked down: the gun is out of the fight
	_draw_state = "lost"
	_draw_t = 0.0
	_sfx("ep2_revolver_blast_1")
	_sfx("damage")
	_flash.position = _opp_muzzle()
	if _law != null:                     # P3-B: the stranger's round breaks any glass between him and Lil Blunt
		var eye: Vector3 = _player_pos + Vector3(0.0, eye_height, 0.0)
		_law.stray_round(_opp_muzzle(), eye - _opp_muzzle(), _opp_muzzle().distance_to(eye))
	_flash_t = 0.08
	if _hud:
		_hud.objective = ""

func has_player_control() -> bool:
	return _jam_t < 0.0 and not _bathing() and super.has_player_control() and (_law == null or not _law.blocks_control()) and (_night == null or not _night.busy())

## A checkpoint rollback frees the attempt's marks; the back-lot heaps the miners dug since go back to their first size too (F3).
func clear_attempt_fx() -> void:
	if _jam_t >= 0.0:
		_finish_jam()
	if _bath != null:
		_bath.cancel()
	super.clear_attempt_fx()
	if _miners != null and is_instance_valid(_miners): _miners.reset_ground()
	_roll_back_stockpile()

## The Stockpile's men who were shot stay shot; the yard round them is made whole.
func _roll_back_stockpile() -> void:
	if _stockpile != null and is_instance_valid(_stockpile) and _stockpile.loss != null: _stockpile.loss.roll_back()

func remember_retaliation_entry() -> void:
	_retaliation_entry = {"position": _player_pos, "yaw": _look_yaw, "pitch": _look_pitch}

func retry_protected_npc() -> void:
	if _law == null or not _law.retaliation.active: return
	_law.retaliation.reset()
	if _miners != null and is_instance_valid(_miners): _miners.reset_ground()   # the dug heaps as they were (F3)
	_roll_back_stockpile()
	if _mounted: _dismount()
	if not _retaliation_entry.is_empty():
		_player_pos = _retaliation_entry.position
		_look_yaw = _retaliation_entry.yaw
		_look_pitch = _retaliation_entry.pitch
	_move_input = Vector2.ZERO
	_vel_y = 0.0
	_running = true
	_resolved = false
	remove_meta("protected_npc_defeat")
	_hud.fade_to(0.0, 0.3)
	_update_camera(0.0)
	_sync_visuals()

func _law_arrest_started() -> void:
	_sheriff_delay = 0.0
	_sheriff_goes = []
	_move_input = Vector2.ZERO
	_run_input = false
	_end_guns()
	set_aim(false)
	release_look()
	if _hud != null:
		_hud.set_search_prompt("")

func _law_line(who: String, text: String) -> void:
	_caption_line(who, text)

func _law_fine(amount: int, debt: int) -> void:
	_caption_line("SHERIFF", Ep2TownLaw.FINE_LINE)
	_fine_toast_text = "SHERIFF'S FINE: %d BTC" % amount
	if debt > 0:
		_fine_toast_text += " - %d BTC ON THE BOOKS" % debt
	_fine_toast_t = 2.0

func _law_cow_fine(amount: int, tender: String, debt: int) -> void:
	var bill: String = "7 BTC" if tender == "btc" else "%d ETH" % amount
	if debt > 0:
		bill += " (%d BTC ON THE BOOKS)" % debt
	_law_shout(Ep2TownLaw.COW_LINE, Ep2TownLaw.FINE_LINE, "YOU SHOT A COW!  FINE: %s" % bill, true)

## The banner beside a line the Sheriff shouts: always for a bill. A line with no recording also gets its words on the banner and his
## nearest recorded take as his voice.
func _law_shout(line: String, stand_in: String, banner: String, bill: bool = false) -> void:
	var recorded: bool = Ep2TownVoiceBank.id_for("sheriff", line) != ""
	if recorded and not bill:
		return
	if stand_in != "" and not recorded:
		_speak(Ep2TownVoiceBank.id_for("sheriff", stand_in))
	if _hud != null:
		_hud.toast(banner, 4.0)

## True until the bell: shooting the stranger now is a crime, not a duel.
func _duel_pending() -> bool:
	return _beat < Beat.DRAW

func _law_sentenced() -> void:
	_opp.stop()
	_law_shout(Ep2TownLaw.BACKSHOT_LINE, Ep2TownLaw.ARREST_LINE, "SHERIFF: IN THE BACK?! YOU'RE GOING TO JAIL!")
	_show_active = false
	_show_blocks_control = false
	_hold = 0.0
	if _hud:
		_hud.objective = "Serve your time."
		_hud.fade = 1.0
		_hud.fade_to(0.0, 1.6)

## Time served: the stranger is patched up, the irons come back for the draw and the story picks up where it was.
func _law_sentence_served() -> void:
	return_firearms()
	_law_shout(Ep2TownLaw.PATCHED_LINE, "", "SHERIFF: DOC PATCHED HIM UP. FACE HIM LIKE A MAN.")
	_opp.revive()
	_opp.place(Ep2GoldTown.local_to_world("Bldg_Saloon", OPP_AT_BAR))
	_opp.set_pose("idle")
	_opp.hold_clip("Idle")
	if _beat in [Beat.BAR, Beat.SQUARE_UP]:
		_advance_to(Beat.SQUARE_UP)
	else:
		_advance_to(_beat)

func _law_cold_cast(who: String, lines: Array) -> void:
	if not _show_active:
		_start_show(_caption_steps(lines), false)

func _on_person_cold(id: String, _actor: Ep2TownFolk) -> void:
	if _law != null and _law.suspends_story():
		return
	var line: Array = Ep2TownLaw.cold_line_for(id)
	if not line.is_empty():
		_caption_line(str(line[0]), str(line[1]))

## The chamber exposes the law for evidence and for the later story hand-off.
func get_town_law() -> Ep2TownLaw: return _law

## Called by the story when Lil Blunt leaves town; ownership was never erased.
func return_firearms() -> void:
	armory.return_firearms()

func get_draw_state() -> String: return _draw_state
func get_draw_wait() -> float: return _draw_wait
func get_losses() -> int: return _losses
func get_fouls() -> int: return _fouls
func has_map() -> bool: return _got_map
func has_peacemaker() -> bool: return _got_peacemaker
func can_loot() -> bool: return _can_loot()
func get_revolver() -> Node3D: return _revolver
func license_talk_heard() -> bool: return _license_talk
func license_wall() -> Node3D: return _visuals.get_node_or_null("LicenseWall") as Node3D if _visuals != null else null
func drinks_done() -> int: return _drinks_done
func horse_bought() -> bool: return _horse_bought
func jail_sent_to_armory() -> bool: return _jail_sent
func get_sheriff() -> Ep2TownFolk: return _sheriff
func get_minister() -> Ep2TownFolk: return _minister
func get_opponent() -> Ep2TownFolk: return _opp
func get_bartender() -> Ep2TownFolk: return _bartender
func get_people() -> Ep2TownPeople: return _people
func get_accomplice() -> Ep2TownFolk: return _accomplice
func is_investigation_open() -> bool: return _investigation_open
func jail_visited() -> bool: return _jail_visited
func get_rich() -> Ep2TownFolk: return _rich
func get_utah() -> Ep2TownFolk: return _utah
func get_shop() -> Ep2ArmoryShop: return _shop
func is_shop_open() -> bool: return _shop_open
func armory_visited() -> bool: return _armory_visited
func has_sniper() -> bool: return armory.sniper_owned
func has_river_gear() -> bool: return armory.river_gear
func coins_spent() -> int: return _spent
## The personal armory's key stays out of the trade: while Rich has the counter up, the loadout
## selector (and the trade's own E) must not fight over the same key.
func toggle_armory() -> void:
	if _shop_open or _mounted or _at_darts() or not _running or _resolved or _show_blocks_control:
		return
	super()
func armory_open() -> bool:
	return _shop_open or super()
func is_bull_here() -> bool: return _bull != null and _bull.visible
## Section 4 (post-draw) evidence.
func get_bull() -> Ep2Actor: return _bull
func get_quad() -> Ep2TownQuad: return _quad
func bull_task() -> String: return _bull_task
func minister_rigged() -> bool: return _minister_rigged
func minister_task() -> String: return _minister_task
func is_armory_return() -> bool: return _armory_return
func max_duck() -> float: return _max_duck
func is_second_glass_on_bar() -> bool: return _glass2 != null and _glass2.visible
func coin_flicks() -> int: return _coin_flicks
func is_coin_on_bar() -> bool: return _coin != null and _coin.visible
func is_glass_on_bar() -> bool: return _glass != null and _glass.visible

## Hearts are restored after a lost draw (a retry, never a death); the duel is the only place the HUD shows them.
func _shows_health() -> bool:
	return _beat == Beat.DRAW

## The street and the two rooms: the building walls (door gaps open into the office and the saloon), the counter, the bar, the props.
## The room's walls, props and people round a walking body.
func collide_walker(p: Vector3, berths: bool = true) -> Vector3:
	if _law != null and _law.cell_locked():
		return _law.confine_cell(p)
	if _on_balcony():
		# up on the saloon's balcony: its boards, end rails, front rail and wall, round the chairs and the two old men
		var up: Array = []
		if _people != null:
			for person in _people.people:
				if absf(person.folk.position.y - Ep2GoldTown.BALCONY_Y) < 1.0:
					up.append(person.folk.position)
		return _ladder.collide_deck(p, up)
	if _hotel != null and _hotel.upstairs():
		return _hotel.collide_up(p)                    # the Grand Hotel's upper floor: its own walls, rail, rooms and furniture
	if _upstairs != null and _upstairs.owns(p):
		return _upstairs.collide(p)
	var c: Vector2 = Ep2GoldTown.collide(Vector2(p.x, p.z), 0.3, _town_col.get("walls", []), _town_col.get("props", []), berths)
	if _upstairs != null and _upstairs.inside(p):
		var ug: Vector3 = _upstairs.collide(Vector3(c.x, p.y, c.y))
		c = Vector2(ug.x, ug.z)
	if _hotel != null:
		var hg: Vector3 = _hotel.collide_ground(Vector3(c.x, p.y, c.y))
		c = Vector2(hg.x, hg.z)
	if _people != null and p.y < 2.0:
		for person in _people.people:
			if absf(person.folk.position.y - p.y) > 1.5:
				continue                     # the saloon's balcony drinkers are 4 m up: they do not stand in the street under them
			var dv: Vector2 = c - Vector2(person.folk.position.x, person.folk.position.z)
			if dv.length() < 0.64:
				c = Vector2(person.folk.position.x, person.folk.position.z) + (dv.normalized() if dv.length() > 0.001 else Vector2.RIGHT) * 0.64
				c = Ep2GoldTown.collide(c, 0.3, _town_col.get("walls", []), _town_col.get("props", []), berths)
	var north: float = WOODS_RETURN_MIN_Z if _woods_return_open else Ep2StableYard.PADDOCK.position.y - 2.0
	# The room's east edge steps out round the Reserve's lot so its plinth (to x 41.9) is walkable all the way round.
	var east: float = RESERVE_LOT_EAST if c.y > RESERVE_LOT_Z.x and c.y < RESERVE_LOT_Z.y else EAST_EDGE
	return Vector3(clampf(c.x, -40.0, east), p.y, clampf(c.y, north, Ep2GoldTown.TOWN_Z + 95.0))

const UTAH_GAP := Ep2TownFolk.BODY_R * 2.0          # m between their middles: as near as Utah himself walks up to Lil Blunt

## Where Lil Blunt may stand: clear of the room (_collide_room) and of Utah wherever he is now.
func _collide(p: Vector3) -> Vector3:
	var to: Vector3 = _collide_room(p)
	if _utah == null or not _utah.visible or _utah.dead or absf(_utah.floor_y() - _ground_y) > 1.2:
		return to
	var utah := Vector2(_utah.position.x, _utah.position.z)
	var here := Vector2(_player_pos.x, _player_pos.z)
	var go: Vector2 = Vector2(to.x, to.z) - here
	var gap: float = UTAH_GAP
	if go.length() < 2.0:                              # a walk, not a placement: along the way, and out of him is always open
		gap = minf(UTAH_GAP, here.distance_to(utah))
		if Geometry2D.get_closest_point_to_segment(utah, here, here + go).distance_to(utah) >= gap:
			return to
	elif utah.distance_to(here + go) >= gap:
		return to
	else:
		here += go
		go = Vector2.ZERO
	var parts: int = maxi(1, ceili(go.length() / 0.1))
	for i in parts:
		here += go / float(parts)
		if here.distance_to(utah) < gap:
			here = utah + ((here - utah).normalized() if not here.is_equal_approx(utah) else Vector2.RIGHT) * gap
	var past: Vector3 = _collide_room(Vector3(here.x, p.y, here.y))
	if Vector2(past.x, past.z).distance_to(utah) < gap - 0.01:
		return Vector3(_player_pos.x, p.y, _player_pos.z)      # between Utah and a wall: he stays where he is
	return past

## Clear of the room's walls and people (collide_walker), and the drawn shape of everything fixed on the ground floor.
func _collide_room(p: Vector3) -> Vector3:
	if (_law != null and _law.cell_locked()) or p.y > SOLIDS_BELOW or not Ep2GoldTown.kit_v2 \
			or (_upstairs != null and _upstairs.owns(p)) or (_hotel != null and _hotel.on_stair(p)):
		return collide_walker(p)
	var q: Vector3 = _clear_of_solids(p)
	var here := Vector2(_player_pos.x, _player_pos.z)
	if Ep2TownSolids.depth(Vector2(q.x, q.z)) <= SOLIDS_SLACK or Ep2TownSolids.depth(here) > SOLIDS_SLACK:
		return q
	# wedged between two of them: the nearest way past that still takes him forward, or he stays where he is
	var wish: Vector2 = Vector2(p.x, p.z) - here
	if wish.length() < 1.0:
		for turn in SLIDE_TURNS:
			var to: Vector2 = here + wish.rotated(turn)
			var r: Vector3 = _clear_of_solids(Vector3(to.x, p.y, to.y))
			var went := Vector2(r.x, r.z) - here
			if Ep2TownSolids.depth(Vector2(r.x, r.z)) <= SOLIDS_SLACK and went.dot(wish) > 0.0:
				return r
	return Vector3(_player_pos.x, p.y, _player_pos.z)

const SLIDE_TURNS := [0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4]

## `p` pushed out of the walls and the solids in turn.
func _clear_of_solids(p: Vector3) -> Vector3:
	var q: Vector3 = collide_walker(p, false)
	for i in 4:
		var c: Vector2 = Ep2TownSolids.push(Vector2(q.x, q.z))
		if c.is_equal_approx(Vector2(q.x, q.z)):
			break
		q = collide_walker(Vector3(c.x, q.y, c.y), false)
	return q

const SOLIDS_SLACK := 0.03

const SOLIDS_BELOW := 1.2

func _tick_hotel(delta: float, story_busy: bool = false) -> void:
	if _hotel == null:
		return
	if _hotel.armory != armory:
		_hotel.armory = armory                     # the girls' deal is written to the run's armory state (saved with it)
		if not _hotel.company_revealed_here.is_connected(_on_company_revealed):
			_hotel.company_revealed_here.connect(_on_company_revealed)
	_hotel.tick(delta, _player_pos, _look_yaw, story_busy)
	_night.step(delta)
	if _night.watching_door():
		_watch_night_door(delta)
	if has_player_control() and not _mounted and _hotel.night_begins(_player_pos):
		_hotel_try()
	if not _climbing() and not _on_balcony() and not _mounted and not _depart_mounted:
		var inside: bool = _hotel.inside(_player_pos) or _hotel.on_stair(_player_pos)
		if inside or _hotel_owns_ground:
			var y: float = _hotel.floor_y(_player_pos) if inside else 0.0
			if absf(y - _ground_y) > 0.0005:
				_set_ground(y)
			_hotel_owns_ground = inside
	if _hud == null:
		return
	var text: String = _hotel.prompt(_player_pos) if has_player_control() and not _mounted else ""
	if text != "" or _hotel_prompt != "":
		_hud.set_search_prompt(text)
	_hotel_prompt = text

## The Armory's stair and upper floor under his boots.
func _tick_upstairs() -> void:
	if _upstairs == null or _climbing() or _on_balcony() or _mounted or _depart_mounted:
		return
	var there: bool = _upstairs.inside(_player_pos)
	if there: _upstairs.refresh(armory)
	if there or _upstairs_owns_ground:
		var y: float = _upstairs.floor_y(_player_pos) if there else 0.0
		if not there: _upstairs.level = 0
		if absf(y - _ground_y) > 0.0005:
			_set_ground(y)
		_upstairs_owns_ground = there

func _hotel_try() -> bool:
	if _hotel == null or not has_player_control() or _mounted or _show_active or _hold > 0.0 or _shop_open:
		return false
	match _hotel.try_rent(_player_pos):
		"paid":
			Ep2LbSays.say(self, "hotel_lb_rent", _hotel._clerk_talk + 0.2, true)
			if _hud != null:
				_hud.toast("ROOM 2 - UPSTAIRS. PAID %d BTC" % Ep2GrandHotel.ROOM_BTC, 2.2)
			return true
		"short":
			Ep2LbSays.say(self, "hotel_lb_short", _hotel._clerk_talk + 0.2, true)
			if _hud != null:
				_hud.toast("A ROOM IS %d BTC A NIGHT - YOU HAVE %s BTC" % [Ep2GrandHotel.ROOM_BTC, GameManager.purse_btc_text()], 2.6)
			return true
		"already":
			return true
	var invitation := _hotel.try_invite(_player_pos)
	if invitation != "":
		if _hud != null:
			_hud.toast(invitation, 2.4)
		return true
	match _hotel.try_company(_player_pos, _armory_visited):
		"paid":
			_hotel_company_night()
			return true
		"short":
			if _hud != null:
				_hud.toast("THEIR COMPANY IS 0.5 BTC - YOU HAVE %s BTC" % GameManager.purse_btc_text(), 2.6)
			return true
		"done":
			return true
	var guests := _hotel.guest_names()
	if guests.is_empty():
		if _hotel.try_sleep(_player_pos):
			_hotel_rest(guests)
			return true
		return false
	if _hotel.at_bed(_player_pos) and _hotel.nights_paid > 0:
		var facing: float = _look_yaw
		return _night.start(_hotel.night_room("B"), func() -> void:
			_look_yaw = facing
			_look_pitch = 0.0
			_hotel.try_sleep(_player_pos)
			_hotel_rest(guests), func() -> void:
			_hotel_morning(guests)
			_hotel.chosen_go_to_wash())
	return false

const MORNING_BREATH := 0.6                      # s of quiet before each voice of the morning

## The light is back after Room 2: the door opens and he says what he thinks of it.
func _hotel_morning(guests: String = "") -> void:
	var id: String = ["hotel_lb_morning", "hotel_lb_morning_2"][(_night.nights - 1) % 2]
	_hotel_after("hotel_lb_all_three" if guests == "all three" else id)

## The door opens, he says `id`, and nobody in the house speaks until he has.
func _hotel_after(id: String) -> void:
	_hotel.night_over()
	if Ep2LbSays.say(self, id, MORNING_BREATH, true):
		_hotel.hold_talk(MORNING_BREATH * 2.0 + Ep2TownVoiceBank.stream(id).get_length())

## Before the dark he steps clear of the doorway and watches the door shut.
func _watch_night_door(delta: float) -> void:
	if _hotel.in_parlour(_player_pos) or _hotel.at_parlour(_player_pos):
		var to: Vector3 = _hotel.world_of(Ep2GrandHotel.NIGHT_STAND)
		_player_pos = _player_pos.move_toward(Vector3(to.x, _player_pos.y, to.z), 1.1 * delta)
	var d: Vector3 = _hotel.night_door() - (_player_pos + Vector3.UP * eye_height)
	var k: float = 1.0 - exp(-3.6 * delta)
	_look_yaw = lerp_angle(_look_yaw, atan2(d.x, d.z), k)
	_player_yaw = _look_yaw
	_look_pitch = lerpf(_look_pitch, atan2(d.y, Vector2(d.x, d.z).length()), k)

## The way over the street between two doors, round whatever stands in it.
func _street_way(from: Vector2, to: Vector2) -> Array:
	return _people.navigation.path(from, to) if _people != null and _people.navigation != null else []

## A moment with Scarlett and Daisy: black, and when the light is back both go over to the bathhouse to freshen up.
func _hotel_company_night() -> void:
	_night.start(_hotel.night_room("A"), func() -> void:
		_player_pos = _hotel.world_of(Ep2GrandHotel.WAKE_AT)
		_hotel.wake_girls()
		look_at_now(_hotel.world_of(Ep2GrandHotel.DAISY_WAKES + Vector3(0.0, 1.35, 0.0)))
		_company_saved(), func() -> void:
		_hotel_after("hotel_lb_alive")
		_hotel.girls_go_to_wash())

func look_at_now(at: Vector3) -> void:
	var d: Vector3 = at - (_player_pos + Vector3.UP * eye_height)
	_look_yaw = atan2(d.x, d.z)
	_look_pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.4)

func _company_saved() -> void:
	var saved: bool = false
	var n: Node = self
	while n != null:
		if n.has_method("_save_checkpoint"):
			saved = bool(n.call("_save_checkpoint"))
			break
		n = n.get_parent()
	if not saved:
		saved = GameManager.save_session()
	if _hud != null:
		_hud.toast("A MOMENT WITH SCARLETT & DAISY" + (" - GAME SAVED" if saved else ""), 2.8)

## The receptionist told him the girls' secret on his way out (deal made after Rich's): their box for the guns he carries.
func _on_company_revealed(rounds: int) -> void:
	if _hud != null and rounds > 0:
		_hud.toast("+%d ROUNDS - THE GRAND HOTEL GIRLS' FAVOUR" % rounds, 3.0)

## A night in the Grand Hotel: a full heal and a save. Alone it is done at once; with company it happens in the dark (Ep2HotelNight).
func _hotel_rest(guests: String) -> void:
	GameManager.heal(GameManager.max_health)
	var saved: bool = false
	var n: Node = self
	while n != null:
		if n.has_method("capture_section_checkpoint"):
			n.call("capture_section_checkpoint")
		if n.has_method("_save_checkpoint"):
			saved = bool(n.call("_save_checkpoint"))
			break
		n = n.get_parent()
	if not saved:
		saved = GameManager.save_session()
	if _hud != null:
		var morning := "A GOOD NIGHT'S SLEEP" if guests.is_empty() else "DAWN IN ROOM 2 WITH " + guests.to_upper()
		_hud.toast(morning + " - HEALTH FULL" + (", GAME SAVED" if saved else ""), 2.6)

func _climbing() -> bool:
	return _ladder != null and _ladder.busy()

func _on_balcony() -> bool:
	return _ladder != null and _ladder.on_top()

## Not while a story beat has him (the draw, a show, a held line, the shop or the trade, the crank, the law): then [E] means that.
func _ladder_allowed() -> bool:
	return _ladder != null and not _at_darts() and _free_to_act()

func _free_to_act() -> bool:
	if not has_player_control() or _show_active or _hold > 0.0 or _shop_open or _mounted or _depart_mounted:
		return false
	if _beat in [Beat.BAR, Beat.SQUARE_UP, Beat.DRAW]:
		return false
	if _intro != null and _intro.is_busy():
		return false
	return _law == null or (not _law.cell_locked() and not _law.retaliation.active)

## [E] / INTERACT at the foot (up) or at the gap in the balcony's end rail (down). True when a climb started.
func _ladder_try() -> bool:
	if not _ladder_allowed() or _player_pos.y > _ground_y + 0.05:
		return false                                   # not in mid-jump
	if _ladder.start_up(_player_pos) or _ladder.start_down(_player_pos):
		_moving = false
		set_aim(false)                                 # no sights up on a ladder
		return true
	return false

# --- the BONDS dart board in the saloon -----------------------------------------------------------------------------------------------

func _at_darts() -> bool:
	return _darts != null and _darts.active()

## He may buy at the bar when the barman is free and no whiskey is owed there.
func _can_buy_darts() -> bool:
	return _darts != null and _darts.is_ready() and not GameManager.darts_owned and _free_to_act() and not _at_darts() \
		and not _beat in [Beat.TO_BAR, Beat.DRINKS] and _bartender != null and not _bartender.dead \
		and (_barman == null or not _barman.is_serving()) \
		and _player_pos.distance_to(Ep2GoldTown.local_to_world("Bldg_Saloon", BAR_SPOT)) < DARTS_BUY_R

const DARTS_BUY_R := 1.7
const DARTS_TAKE_R := 2.6
const DARTS_BAR_AT := Vector3(-0.35, BAR_TOP_Y, -8.72)   # where the box of darts stops on the bar

func _darts_try() -> bool:
	if _at_darts():
		_darts.leave()
		return true
	if _can_buy_darts():
		_buy_darts()
		return true
	return _can_play_darts() and _darts.step_up(_player_pos) and _start_darts()

func _can_play_darts() -> bool:
	return GameManager.darts_owned and _darts_box == null and _darts != null and _free_to_act() and _darts.in_reach(_player_pos) \
		and _player_pos.y <= _ground_y + 0.05

func _start_darts() -> bool:
	if _vm != null:
		_vm.set_aim(false)
	_moving = false
	if _hud != null:
		_hud.toast("", 0.0)
	return true

func _buy_darts() -> void:
	if not GameManager.buy_darts(Ep2SaloonDarts.PRICE_BTC):
		_begin_carry_line("town_darts_short")
		if _hud != null:
			_hud.toast("DARTS ARE %s - YOU HAVE %s BTC" % [Ep2SaloonDarts.PRICE_TEXT, GameManager.purse_btc_text()], 2.6)
		return
	GameManager.save_session()
	_town_sfx("coin_land")
	_begin_carry_line("town_darts_sold")
	_darts_box = Ep2SaloonDarts.box_model()
	_darts_box.name = "BoxOfDarts"
	_visuals.add_child(_darts_box)
	var at: Vector3 = Ep2GoldTown.local_to_world("Bldg_Saloon", DARTS_BAR_AT)
	if _barman != null:
		_barman.hand_over(_darts_box, at)
	else:
		_darts_box.position = at

## His box of darts is picked up once it has stopped in front of him.
func _tick_darts_box() -> void:
	if _darts_box == null or (_barman != null and _barman.is_serving()) \
			or _player_pos.distance_to(Ep2GoldTown.local_to_world("Bldg_Saloon", BAR_SPOT)) > DARTS_TAKE_R:
		return
	_darts_box.queue_free()
	_darts_box = null
	_town_sfx("dart_pull")
	if _hud != null:
		_hud.toast("THREE DARTS - THE BONDS BOARD IS ON THE RIGHT WALL", 3.0)

func _darts_prompt_text() -> String:
	var text: String = ""
	if _at_darts():
		if _darts.phase == Ep2SaloonDarts.Phase.AIM and _darts.turns == 0 and TouchUi.keys_shown():
			return "Hold the click to draw back, let go when the dot is on your mark   -   [E] Put the darts down"
		text = "Put the darts down" if _darts.phase == Ep2SaloonDarts.Phase.AIM else ""
	elif _can_buy_darts():
		text = "Buy darts - %s" % Ep2SaloonDarts.PRICE_TEXT
	elif _can_play_darts():
		text = "Throw darts"
	elif _darts != null and not GameManager.darts_owned and _free_to_act() and _darts.in_reach(_player_pos):
		if _hud != null and TouchUi.keys_shown():
			return "The barman sells darts"
	return text + (" [E]" if text != "" and TouchUi.keys_shown() else "")

## The trigger is up: a drawn dart goes.
func release_trigger() -> void:
	if _at_darts():
		_darts.release()

## He is drawing a dart back, so letting go of the trigger matters.
func wants_release() -> bool:
	return _at_darts() and _darts.drawing()

## Nothing else is built while he plays: a hitch would spoil his timing.
func in_a_game_of_skill() -> bool:
	return _at_darts()

func _tick_darts(delta: float) -> void:
	if _darts == null:
		return
	if _at_darts() and (not has_player_control() or (_law != null and (_law.cell_locked() or _law.retaliation.active)) or _beat == Beat.DRAW):
		_darts.abort()
	var was: bool = _at_darts()
	_darts.step(delta, _camera)
	if was and not _at_darts():
		GameManager.save_session()
	_tick_darts_box()
	if _hud == null:
		return
	_hud.clear_view = _at_darts()
	_hud.drop_mark = NAN
	if wants_release():
		_hud.drop_mark = tan(_darts.drop_now()) / tan(deg_to_rad(_darts_fov * 0.5))
		_hud.drop_true = absf(_darts.draw - 1.0) <= Ep2SaloonDarts.TRUE_DRAW
	if _at_darts():
		_hud.show_ammo = false
	elif not _hud.show_ammo and _darts_view_k > 0.0:
		_hud.show_ammo = true
	var text: String = _darts_prompt_text()
	if text != "" or _darts_prompt != "":
		_hud.set_search_prompt(text)
	_darts_prompt = text

## The throwing view: eased into from wherever he was looking, and back out to his own view facing the board.
func _darts_camera(delta: float) -> void:
	if _at_darts():
		var eye := Vector3(_player_pos.x, _player_pos.y + eye_height, _player_pos.z)
		if _darts.walking():
			eye.y += sin(_walk_phase) * 0.012
		_walk_phase += delta * (7.0 if _darts.walking() else 0.0)
		_darts_view = _darts.view_xform(eye)
		var size: Vector2 = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9)
		_darts_fov = _darts.fov_now(size.x / maxf(size.y, 1.0))
		_darts_view_k = maxf(_darts_view_k, _darts.view_k()) if _darts.phase == Ep2SaloonDarts.Phase.STEP_UP else 1.0
		if _darts_view_k >= 1.0:
			var d: Vector3 = -_darts_view.basis.z
			_look_yaw = atan2(d.x, d.z)
			_player_yaw = _look_yaw
			_look_pitch = clampf(asin(clampf(d.y, -1.0, 1.0)), FPS_PITCH_MIN, FPS_PITCH_MAX)
	elif _darts_view_k > 0.0:
		_darts_view_k = maxf(0.0, _darts_view_k - delta / 0.35)
	if _darts_view_k <= 0.0:
		return
	var k: float = smoothstep(0.0, 1.0, _darts_view_k) if not _at_darts() else _darts_view_k
	if _at_darts():
		_camera.transform = Transform3D(Basis(_camera.basis.get_rotation_quaternion().slerp(_darts_view.basis.get_rotation_quaternion(), k)), _darts_view.origin)
	_camera.fov = lerpf(_camera.fov, _darts_fov, k)

func _on_dart_landed(hit: Dictionary) -> void:
	if _hud != null:
		var note: String = _darts.draw_note(hit)
		_hud.toast(Ep2SaloonDarts.call_out(hit) + ("\n" + note if note != "" else ""), 1.6 if note == "" else 2.2, Ep2FpsHud.Token.NONE, true)
	if hit["new_bond"] and GameManager.darts_bonds.size() == Ep2SaloonDarts.BOND_COUNT:
		_town_sfx("crowd_cheer")
		if _hud != null:
			_hud.toast("EVERY BOND ON THE BOARD!", 3.4, Ep2FpsHud.Token.NONE, true)
	elif hit["kind"] == "bull" and _hold <= 0.0 and _free_to_act() and not _bartender.dead:
		_begin_carry_line("town_darts_bull")

func get_darts() -> Ep2SaloonDarts:
	return _darts

func get_darts_box() -> Node3D:
	return _darts_box

## Every frame: drive a climb (his feet on the rungs, his eye with them, facing the ladder), keep him on the balcony's boards while
## he is up there, and offer "Climb [E]" / "Climb down [E]" in reach.
func _tick_ladder(delta: float) -> void:
	if _ladder == null:
		return
	if _ladder.busy():
		var s: Dictionary = _ladder.step(delta)
		var at: Vector3 = s["pos"]
		_player_pos = at
		_set_ground(at.y)
		_vel_y = 0.0
		_look_yaw = lerp_angle(_look_yaw, float(s["yaw"]), clampf(7.0 * delta, 0.0, 1.0))
		_player_yaw = _look_yaw
		if s["done"]:
			_look_yaw = lerp_angle(_look_yaw, float(s["yaw"]), 0.5)
	elif _ladder.on_top():
		if not _ladder.over_deck(_player_pos):
			# a scripted beat moved him off the balcony (no climb): he is on the ground where it put him
			_ladder.reset()
			_ground_y = 0.0
			_player_pos.y = 0.0
			_vel_y = 0.0
		elif _ground_y != Ep2GoldTown.BALCONY_Y:
			_set_ground(Ep2GoldTown.BALCONY_Y)
	if _hud == null:
		return
	var text: String = _ladder_prompt_text()
	if text != "" or _ladder_prompt != "":               # in reach: every frame (other verbs write the same line); out of reach: once
		_hud.set_search_prompt(text)
	_ladder_prompt = text

## "Climb [E]" / "Climb down [E]" (the phone's INTERACT button lights instead of naming a key), or "" out of reach.
func _ladder_prompt_text() -> String:
	if _ladder == null or not _ladder_allowed() or _ladder.busy():
		return ""
	var text: String = _ladder.prompt(_player_pos)
	if text == "" and _ladder.stats_board != null:
		text = _ladder.stats_board.prompt(_player_pos)   # the stats board beside the ladder's foot
	if text != "" and TouchUi.keys_shown():
		text += " [E]"
	return text

## [E] / INTERACT at the Gold Mine stats board beside the ladder: opens the live site (called from the key handler: the web build
## only opens a tab from a key or click). Same gating as the ladder (not during a beat that owns [E]).
func _stats_try() -> bool:
	if not _ladder_allowed() or _ladder.stats_board == null or _ladder.busy() or _ladder.on_top():
		return false
	return _ladder.stats_board.view(_player_pos)

## The stats board (evidence for tests and captures); null without the saloon.
func get_stats_board():
	return null if _ladder == null else _ladder.stats_board

## Evidence for tests and captures.
func get_ladder():
	return _ladder

const TRAIL_ROCKS_NAME := "TrailRocksAhead"
func preview_trail_rocks(trail: Node) -> void:
	if _visuals == null or _visuals.get_node_or_null(TRAIL_ROCKS_NAME) != null:
		return
	var src: Node = trail.get("_visuals")
	if src == null:
		return
	var root := Node3D.new()
	root.name = TRAIL_ROCKS_NAME
	root.position = DEPART_HORSE
	for child in src.get_children():
		if child is Node3D and str(child.name).begins_with("Ambush"):
			var copy: Node = child.duplicate(0)        # visual only: no scripts run twice
			copy.process_mode = Node.PROCESS_MODE_DISABLED
			root.add_child(copy)
	if root.get_child_count() == 0:
		root.free()
		return
	_visuals.add_child(root)
