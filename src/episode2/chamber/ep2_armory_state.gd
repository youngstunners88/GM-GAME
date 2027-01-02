class_name Ep2ArmoryState
extends RefCounted
signal changed
signal firearms_returned

const WIN := "winchester_1886"
const REM := "remington_1875_gold"
const BOW := "bear_longbow"
const PICK := "pickaxe"
const PICK_NAME := "Pickaxe"
const PICK_ACTION := "ep2_weapon_pick"
## How far a swing reaches from his eye, metres.
const PICK_REACH := 2.8
const PICK_HITS_BEAR := 4
const PICK_HITS_PERSON := 2
## A swing forgives aim a little (degrees off the crosshair) - it is an arm's-length chop, not a rifle shot.
const PICK_AIM_SLACK_DEG := 7.0
const SHOT := "coach_shotgun"
const MP18 := "bergmann_mp18"
const TOMMY := "thompson_gold"
const BORCH := "borchardt_c93"
const BUFF := "sharps_buffalo"
const IDS := [WIN, REM, BOW, SHOT, MP18, TOMMY, BORCH, BUFF]
const NAMES := {WIN: "Winchester 1886", REM: "Golden Remington 1875", BOW: "Recovered Bear Bow",
	SHOT: "Winchester 1887", MP18: "Bergmann MP18", TOMMY: "Golden Thompson", BORCH: "Borchardt C-93", BUFF: "Sharps 1874"}
const AMMO_TYPES := {WIN: "rifle_round", REM: "revolver_round", BOW: "bear_arrow", SHOT: "buckshot_shell", MP18: "nine_mm", TOMMY: "forty_five",
	BORCH: "seven_six_five", BUFF: "sharps_round"}
## Rounds that come with a gun when it is acquired (loaded + reserve; never refilled for free afterwards).
const START_RESERVE := {WIN: 24, REM: 18, BOW: 0, SHOT: 10, MP18: 64, TOMMY: 100, BORCH: 16, BUFF: 10}
## The Sharps' telescopic sight, fully aimed: about 2.1x the normal aimed view (58) and 2.8x the hip (78).
const SCOPE_FOV := 28.0
## The guns' game profiles. Feel-values (F - free to tune): the coach gun is two barrels of buckshot (wide hit cone, a heavy kick,
## shell-by-shell reload); the two submachine guns fire while the trigger is HELD and change a whole drum at once.
const PROFILES := {
	SHOT: {"capacity": 5, "cycle": 0.62, "reload": 0.55, "kick": 4.6, "pellets": 8, "hit_scale": 2.4},
	BORCH: {"capacity": 8, "cycle": 0.24, "reload": 1.6, "kick": 2.0, "drum": true},
	BUFF: {"capacity": 1, "cycle": 1.1, "reload": 1.35, "kick": 6.5, "scope_fov": SCOPE_FOV},
	MP18: {"capacity": 32, "cycle": 0.1, "reload": 2.3, "kick": 0.75, "automatic": true, "drum": true},
	TOMMY: {"capacity": 50, "cycle": 0.085, "reload": 2.7, "kick": 0.85, "automatic": true, "drum": true},
}
const SWITCH_TIME := 0.18
const VERSION := 1
const CONTROL_FILE := "user://ep2_armory_controls.cfg"
const ACTIONS := ["ep2_weapon_1", "ep2_weapon_2", "ep2_weapon_3", "ep2_weapon_previous", "ep2_armory",
	"ep2_weapon_4", "ep2_weapon_5", "ep2_weapon_6", "ep2_weapon_7", "ep2_weapon_8", PICK_ACTION]
## The quick-switch key for each slot in IDS order (1-8).
const SLOT_ACTIONS := ["ep2_weapon_1", "ep2_weapon_2", "ep2_weapon_3", "ep2_weapon_4", "ep2_weapon_5", "ep2_weapon_6",
	"ep2_weapon_7", "ep2_weapon_8"]
## The Armory (Rich & Utah, off Main Street) is the one PAID acquisition source.
## It sells firearms and ammunition for Episode 1 crypto; it never awards anything
## for free and respects the same finite reserve cap as earned ammunition.
const ARMORY_TENDER := ["btc", "eth", "wbtc", "sol", "titanx"]
const TOKENS_PER_BTC := {"btc": 1, "wbtc": 1, "eth": 30, "sol": 500, "titanx": 1}


## What a `btc_price` costs when paid in `tender` (whole faces, rounded up so a sale never undercharges).
static func price_in(btc_price: int, tender: String) -> int:
	return int(ceil(float(btc_price) * float(TOKENS_PER_BTC.get(tender, 1))))
const RESERVE_CAP := 2000
## The Armory's stock (single source of truth for the trade panel AND the chamber that debits it).
## Prices are feel-values in Episode 1 crypto coins (F - free to tune; never a protocol fact).
const SHOP: Array = [
	{"id": "river_gear", "name": "THE SHIPMENT", "note": "WATER - SKIFF - SEALED CRATES", "price": 2, "rounds": 0},
	{"id": "sniper", "name": "SHARPS 1874", "note": "SHARPS 1874 - TELESCOPIC SIGHT", "price": 3, "rounds": 0},
	{"id": "sniper_ammo", "name": "SHARPS CARTRIDGES", "note": "A BOX OF TEN", "price": 2, "rounds": 10},
	{"id": WIN, "name": "WINCHESTER 1886", "note": "WINCHESTER 1886 - GM RECEIVER", "price": 3, "rounds": 0},
	{"id": "rifle_ammo", "name": "REPEATER CARTRIDGES", "note": "A BOX OF TWENTY-FOUR", "price": 1, "rounds": 24},
	{"id": REM, "name": "GOLDEN REMINGTON 1875", "note": "SINGLE ACTION - BITCOIN CYLINDER", "price": 4, "rounds": 0},
	{"id": "revolver_ammo", "name": "SIXGUN CARTRIDGES", "note": "A BOX OF EIGHTEEN", "price": 1, "rounds": 18},
	{"id": BOW, "name": "RECOVERED BEAR BOW", "note": "RECURVE - GM MEDALLION", "price": 2, "rounds": 0},
	{"id": "arrows", "name": "GM ARROWS", "note": "A QUIVER OF TWELVE", "price": 1, "rounds": 12},
	{"id": BORCH, "name": "BORCHARDT C-93", "note": "C-93 TOGGLE LOCK - EIGHT ROUNDS", "price": 3, "rounds": 0},
	{"id": "borchardt_ammo", "name": "7.65 BORCHARDT", "note": "TWO MAGAZINES - SIXTEEN", "price": 1, "rounds": 16},
	{"id": SHOT, "name": "WINCHESTER 1887", "note": "WINCHESTER 1887 - FIVE SHELLS", "price": 3, "rounds": 0},
	{"id": "shotgun_ammo", "name": "BUCKSHOT SHELLS", "note": "A BOX OF TEN", "price": 1, "rounds": 10},
	{"id": MP18, "name": "BERGMANN MP18", "note": "BERGMANN MP18 - SNAIL DRUM", "price": 4, "rounds": 0},
	{"id": "mp18_ammo", "name": "9MM SNAIL DRUMS", "note": "TWO DRUMS - SIXTY-FOUR", "price": 1, "rounds": 64},
	{"id": TOMMY, "name": "GOLDEN THOMPSON", "note": "1928 - FIFTY-ROUND DRUM", "price": 6, "rounds": 0},
	{"id": "tommy_ammo", "name": ".45 DRUMS", "note": "TWO DRUMS - ONE HUNDRED", "price": 2, "rounds": 100},
]
## Shop rows that sell a firearm of the quick-switch armory, and the ammunition row that belongs to each gun. The buffalo gun keeps its
## story row id "sniper" (the day-88 overlook checks `sniper_owned`); buying it also puts the Sharps in the quick-switch armory (BUFF).
const SHOP_GUNS := [REM, BOW, WIN, BORCH, SHOT, MP18, TOMMY]
const SHOP_AMMO := {"rifle_ammo": WIN, "revolver_ammo": REM, "arrows": BOW, "borchardt_ammo": BORCH, "shotgun_ammo": SHOT,
	"mp18_ammo": MP18, "tommy_ammo": TOMMY}


const GATE_ITEM := "river_gear"
const SHARPS_ITEM := "sniper"


static func unlocks_stock(armory_state: Ep2ArmoryState, id: String) -> bool:
	return lock_note(armory_state, id) == ""


## Why `id` is locked, in the counter's words ("" when it is not).
static func lock_note(armory_state: Ep2ArmoryState, id: String) -> String:
	if id == GATE_ITEM:
		return ""
	if armory_state == null or not armory_state.river_gear:
		return "SHIPMENT FIRST"
	if SHOP_GUNS.has(id) and not armory_state.sniper_owned and not armory_state.owns(id):
		return "SHARPS FIRST"
	return ""


static func shop_item(id: String) -> Dictionary:
	for item in SHOP:
		if str(item["id"]) == id:
			return item
	return {}


const SNIPER := "armory_sniper"
var owned: Dictionary = {}
var equipped: String = WIN
var previous: String = REM
var firearms_confiscated: bool = false
var arrows: int = 0
var corpses: Dictionary = {}
var sniper_owned: bool = false
var sniper_rounds: int = 0
var river_gear: bool = false
var trail_board_owned: bool = false          # Rich's trail board, bought from the ridge over the day-88 dock
var trail_board_below: bool = false          # paid for, and still down on the dock: he has not hauled it up yet
var trail_board_traded: bool = false         # sold on to Logan: it lies in his skiff
var day88_outflow_started: bool = false
## The river battle is behind him, whichever room he is in or resumes in: the auction road is open.
var river_won: bool = false
## Renegade's golden coat is on his back. It takes most of the force out of a bullet.
var gold_coat: bool = false
## Rich and Utah ride with him after Jack Hammer.
var partners_joined: bool = false
const HORSE_WOUNDS_MAX := 3
var horse_wounds: int = 0
## Where each of its wounds is, [along, height, side] on the resting horse (nose +x; side -1 left, +1 right). Empty when nobody saw.
var horse_spots: Array = []
var horse_dressed: int = 0                   # wounds Logan mended on this horse: his linen stays on it
var horse_care_paid: bool = false            # Logan has his half Bitcoin and has not finished the work yet
## The one horse that is his: its coat (Ep2HorseCoat.COATS) and whose it was. Every room paints the horse under him from here.
var horse_coat: String = "brown"
var horse_from: String = FROM_DUDE
const FROM_DUDE := "dude"
const FROM_HAMMER := "hammer"
var btc_half_change: bool = false
const COMPANY_BTC := 0.5
var company_deal: bool = false
var company_after_rich: bool = false              # the deal was made after he had already been to Rich's
var company_revealed: bool = false                # Rich or the receptionist has told him
var hotel_heard: Dictionary = {}                  # first line of each Grand Hotel line pool -> how many of the pool he has heard
var company_given: Dictionary = {}                # gun id -> true once its extra box was handed over
## Rounds the last purchase_firearm / purchase_sniper / grant_company_owned added as the girls' extra (0 when none): the room's toast reads it.
var last_company_bonus: int = 0
var held: Dictionary = {}
var _guns: Dictionary = {}
var _switch_t: float = 0.0


func _init() -> void:
	for id in IDS:
		var gun: Ep2Winchester = Ep2Bow.new() if id == BOW else Ep2Winchester.new()
		gun.reserve = 0
		if id == REM:
			gun.capacity = 6           # existing runner's six-round game convention
			gun.cycle_time = 0.35      # existing runner's hammer cadence
		_apply_profile(id, gun)
		_guns[id] = gun
		_watch(gun)


## Give a new-stock gun its capacity, cadence, reload, kick and fire mode (PROFILES); the three original guns keep their defaults.
static func _apply_profile(id: String, gun: Ep2Winchester) -> void:
	if not PROFILES.has(id):
		return
	var p: Dictionary = PROFILES[id]
	gun.capacity = int(p["capacity"])
	gun.cycle_time = float(p["cycle"])
	gun.reload_interval = float(p["reload"])
	gun.kick_deg = float(p["kick"])
	gun.automatic = bool(p.get("automatic", false))
	gun.drum_reload = bool(p.get("drum", false))
	gun.pellets = int(p.get("pellets", 1))
	gun.hit_scale = float(p.get("hit_scale", 1.0))
	gun.scope_fov = float(p.get("scope_fov", 0.0))


func _watch(gun: Ep2Winchester) -> void:
	gun.fired.connect(func() -> void:
		if gun is Ep2Bow:
			arrows = gun.rounds
		_notify())
	gun.shell_loaded.connect(func(_rounds: int) -> void: changed.emit())


func _notify() -> void:
	changed.emit()


func firearm(id: String) -> Ep2Winchester:
	return _guns.get(id)


func active_gun() -> Ep2Winchester:
	if equipped == PICK:
		return firearm(previous if IDS.has(previous) else WIN)
	return firearm(equipped)


func owns(id: String) -> bool:
	return bool(owned.get(id, false))


func acquire(id: String, source: Ep2Winchester = null) -> bool:
	if not IDS.has(id) or owns(id):
		return false
	owned[id] = true
	var gun: Ep2Winchester = firearm(id)
	if source != null:
		_guns[id] = source
		_watch(source)
	else:
		gun.rounds = arrows if id == BOW else gun.capacity
		gun.reserve = int(START_RESERVE.get(id, 18))
		gun.locked = false
		gun.reload_locked = false
	if not firearms_confiscated and not can_select(equipped):
		equipped = id
	changed.emit()
	return true


## Puts `id` back in his hands with no switch animation: a set piece that lent him another gun is over (the cart's Remington), or a
## checkpoint restored his ammunition but not his hands. False when he cannot hold it now.
func hand_back(id: String) -> bool:
	if not can_select(id):
		return false
	if equipped != id:
		if IDS.has(equipped) or equipped == PICK:
			previous = equipped
		equipped = id
		_switch_t = 0.0
		changed.emit()
	return true


## A checkpoint's guns, rounds and gear come back; the gun in his hands does not change (H6: whatever he chose since the checkpoint
## stays up, if he still owns it there).
func restore_keep_hands(data: Dictionary, earned_remington: bool = false) -> void:
	var hands: String = equipped
	restore(data, earned_remington)
	hand_back(hands)


## A gun taken in the world, not bought: grants it, or tops it back up when he has it already. Never changes what is in his hands.
func take_found(id: String) -> void:
	if acquire(id):
		return
	var gun: Ep2Winchester = firearm(id)
	gun.rounds = gun.capacity
	gun.reserve = maxi(gun.reserve, int(START_RESERVE.get(id, 18)))
	changed.emit()


func purchase_firearm(id: String, tender: String) -> bool:
	last_company_bonus = 0
	if not IDS.has(id) or not ARMORY_TENDER.has(tender):
		return false
	if owns(id):
		if not is_held(id):
			return false
		# re-bought after jail: a fresh gun off Rich's rack, loaded, with its starting box
		held.erase(id)
		var gun: Ep2Winchester = firearm(id)
		gun.cancel_reload()
		gun.locked = false
		gun.reload_locked = false
		if id == BOW:
			arrows = maxi(arrows, 12)
			(gun as Ep2Bow).rounds = arrows
		else:
			gun.rounds = gun.capacity
			gun.reserve = maxi(gun.reserve, int(START_RESERVE.get(id, 18)))
		_take_up(id)
		_company_extra(id)
		changed.emit()
		return true
	if not acquire(id):
		return false
	if id == BOW and arrows < 12:
		arrows = 12
		(firearm(BOW) as Ep2Bow).rounds = arrows
	if firearms_confiscated:
		_take_up(id)
	_company_extra(id)
	changed.emit()
	return true


## Pay Scarlett and Daisy for the night (COMPANY_BTC, through pay_half_btc: the banked half first, else a face with half kept as change).
## `seen_rich`: he has already been to Rich & Utah's. False, and nothing taken, when he cannot pay or the deal is already made.
func make_company_deal(seen_rich: bool) -> bool:
	if company_deal or not pay_half_btc():
		return false
	company_deal = true
	company_after_rich = seen_rich
	changed.emit()
	return true


## The girls' extra for one gun: one more starting box (arrows for the bow), once per gun, only once the deal is made.
func _company_extra(id: String) -> void:
	if not company_deal or company_given.has(id) or not owns(id):
		return
	company_given[id] = true
	if id == BOW:
		arrows = mini(arrows + 12, 999)
		(firearm(BOW) as Ep2Bow).rounds = arrows
		last_company_bonus += 12
		return
	var box: int = int(START_RESERVE.get(id, 18))
	if id == BUFF:
		box = maxi(box, 10)
		sniper_rounds = mini(sniper_rounds + box, RESERVE_CAP)
	var gun: Ep2Winchester = firearm(id)
	gun.reserve = mini(gun.reserve + box, RESERVE_CAP)
	last_company_bonus += box


## The receptionist's reveal (deal made after Rich): the girls have sent a box over for every gun he already carries. Returns the rounds.
func grant_company_owned() -> int:
	last_company_bonus = 0
	for id in IDS:
		if owns(id) and not is_held(id):
			_company_extra(id)
	changed.emit()
	return last_company_bonus


## A gun bought while the Sheriff holds the rest goes straight into Lil Blunt's hands (no pickaxe-only walk out of Rich's).
func _take_up(id: String) -> void:
	if equipped == id:
		return
	if IDS.has(equipped) and not is_held(equipped):
		previous = equipped
	equipped = id
	_switch_t = SWITCH_TIME


func is_held(id: String) -> bool:
	return bool(held.get(id, false))


func purchase_ammo(id: String, rounds: int, tender: String) -> bool:
	if not owns(id) or rounds <= 0 or not ARMORY_TENDER.has(tender):
		return false
	if id == BOW:
		var room: int = 999 - arrows
		if room <= 0:
			return false
		arrows += mini(rounds, room)
		(firearm(BOW) as Ep2Bow).rounds = arrows
	else:
		var gun: Ep2Winchester = firearm(id)
		gun.reserve = mini(gun.reserve + rounds, RESERVE_CAP)
	changed.emit()
	return true


## The day-88 long rifle: a one-time Armory purchase (Episode 1 crypto only).
func purchase_sniper(tender: String) -> bool:
	if not ARMORY_TENDER.has(tender):
		return false
	if sniper_owned and owns(BUFF) and not is_held(BUFF):
		return false
	sniper_owned = true
	if owns(BUFF):
		return purchase_firearm(BUFF, tender) or true
	last_company_bonus = 0
	acquire(BUFF)
	firearm(BUFF).reserve = maxi(firearm(BUFF).reserve, sniper_rounds)
	if firearms_confiscated:
		_take_up(BUFF)
	_company_extra(BUFF)
	changed.emit()
	return true


## Long-rifle cartridges for the day-88 set-piece (sold by the box, finite like the rest).
func purchase_sniper_ammo(rounds: int, tender: String) -> bool:
	if not sniper_owned or rounds <= 0 or sniper_rounds >= RESERVE_CAP or not ARMORY_TENDER.has(tender):
		return false
	sniper_rounds = mini(sniper_rounds + rounds, RESERVE_CAP)
	if owns(BUFF):
		firearm(BUFF).reserve = mini(firearm(BUFF).reserve + rounds, RESERVE_CAP)
	changed.emit()
	return true


## The river gear (skiff / sealed buoyant crates) that carries the day-88 shipment.
func purchase_river_gear(tender: String) -> bool:
	if river_gear or not ARMORY_TENDER.has(tender):
		return false
	river_gear = true
	changed.emit()
	return true


func purchase_trail_board() -> bool:
	if trail_board_owned or trail_board_traded or not GameManager.purse_spend_btc(Ep2TrailBoard.PRICE_BTC):
		return false
	trail_board_owned = true
	trail_board_below = true
	changed.emit()
	return true


## It stands on the ridge top: he can ride it.
func land_trail_board() -> void:
	if trail_board_below:
		trail_board_below = false
		changed.emit()


## Logan takes the board for what it cost: 2 BTC into the purse, and it is out of his things for good.
func trade_trail_board() -> bool:
	if not trail_board_owned or trail_board_below:
		return false
	trail_board_owned = false
	trail_board_traded = true
	GameManager.purse_add_btc(Ep2TrailBoard.PRICE_BTC)
	changed.emit()
	return true


## Record the lake handoff once the owned crate reaches the outflow.
func mark_day88_outflow_started() -> void:
	if river_gear and not day88_outflow_started:
		day88_outflow_started = true
		changed.emit()


func mark_river_won() -> void:
	if not river_won:
		river_won = true
		changed.emit()


## What one bullet costs Lil Blunt, in hearts.
func bullet_cost() -> float:
	return 0.05 if gold_coat else 1.0


func put_on_gold_coat() -> void:
	if not gold_coat:
		gold_coat = true
		changed.emit()


func mark_partners_joined() -> void:
	if not partners_joined:
		partners_joined = true
		changed.emit()


## Standalone post-hideout scenes declare their story entry, separate from rendering.
## THE ONE AIMING RULE for every first-person room: the view's fov at aim blend `ads_k`. A scoped gun in the hands narrows to its own fov, every other gun to the room's `ads_fov`.
static func aimed_fov(state: Ep2ArmoryState, ads_k: float, hip_fov: float, ads_fov: float) -> float:
	var aimed: float = ads_fov
	if state != null and PROFILES.has(state.equipped):
		aimed = float(PROFILES[state.equipped].get("scope_fov", ads_fov))
	return lerpf(hip_fov, aimed, ads_k)


## Mouse look through a scope scales with the zoom, so it is no more twitchy on the target than the normal aimed view. 1.0 for every other gun.
static func aimed_look_scale(state: Ep2ArmoryState, ads: float, ads_fov: float) -> float:
	if state == null or not PROFILES.has(state.equipped) or not PROFILES[state.equipped].has("scope_fov"):
		return 1.0
	return lerpf(1.0, float(PROFILES[state.equipped]["scope_fov"]) / ads_fov, ads)


static func post_hideout() -> Ep2ArmoryState:
	var state := Ep2ArmoryState.new()
	state.acquire(WIN)
	return state


## Take the Winchester, Remington and Bow out of circulation at the jailhouse.
## Ownership, ammunition and purchases are preserved; only selection changes.
func confiscate_firearms() -> void:
	if firearms_confiscated:
		equipped = PICK
		return
	var current: Ep2Winchester = active_gun()
	if current != null:
		current.cancel_reload()
		current.set_aim(false)
	if IDS.has(equipped):
		previous = equipped
	held.clear()
	for id in IDS:
		if owns(id):
			held[id] = true
	firearms_confiscated = true
	equipped = PICK
	_switch_t = 0.0
	changed.emit()


## Return the held irons when the story says Lil Blunt leaves town. No weapon
## is granted that he did not already own, and the pick remains a safe fallback.
func return_firearms() -> void:
	if not firearms_confiscated:
		return
	firearms_confiscated = false
	held.clear()
	if IDS.has(equipped) and owns(equipped):
		changed.emit()                 # he already bought a gun back at Rich's: keep it in his hands
		firearms_returned.emit()
		return
	var choice: String = previous if IDS.has(previous) and owns(previous) else ""
	if choice == "":
		for id in IDS:
			if owns(id):
				choice = id
				if id == WIN:
					break
	if choice == "":
		equipped = PICK
		previous = WIN
	else:
		equipped = choice
		previous = REM if choice == WIN else WIN
	_switch_t = 0.0
	changed.emit()
	firearms_returned.emit()


## The name to show for anything that can be in his hands (the eight guns and the pickaxe).
static func display_name(id: String) -> String:
	return PICK_NAME if id == PICK else str(NAMES.get(id, id))


## True when `id` can be taken up now: the pickaxe always, a gun while he owns it and the Sheriff is not holding it.
func can_select(id: String) -> bool:
	return id == PICK or (owns(id) and not is_held(id))


func select(id: String) -> bool:
	if id == equipped or not can_select(id):
		return false
	active_gun().cancel_reload()
	active_gun().set_aim(false)
	previous = equipped
	equipped = id
	active_gun().set_aim(false)
	_switch_t = SWITCH_TIME
	changed.emit()
	return true


func select_previous() -> bool:
	return select(previous)


func ready() -> bool:
	if equipped == PICK:
		return _switch_t <= 0.0
	return owns(equipped) and not is_held(equipped) and _switch_t <= 0.0


func step(delta: float) -> void:
	_switch_t = maxf(0.0, _switch_t - delta)
	for gun in _guns.values():
		(gun as Ep2Winchester).step(delta)   # holstered cooldowns continue; switching never resets one


func record_corpse(id: String, arrow_count: int, has_bow: bool = false) -> void:
	if not corpses.has(id):
		corpses[id] = {"arrows": clampi(arrow_count, 0, 100), "searched": false, "bow": has_bow}
		changed.emit()


func claim_corpse(id: String) -> int:
	if not corpses.has(id) or bool(corpses[id]["searched"]):
		return -1
	if bool(corpses[id].get("bow", false)):
		acquire(BOW)
	var count: int = mini(int(corpses[id]["arrows"]), 999 - arrows)
	# Leave excess arrows on the body rather than destroy them at the storage cap.
	arrows += count
	(firearm(BOW) as Ep2Bow).rounds = arrows
	corpses[id]["arrows"] -= count
	corpses[id]["searched"] = int(corpses[id]["arrows"]) == 0
	changed.emit()
	return count


## A dead gunman's gun + rounds (Ep2WeaponDrop), kept with the searched bodies. False once taken or for an unknown gun.
func record_drop(id: String, gun_id: String, rounds: int) -> bool:
	if not IDS.has(gun_id) or gun_id == BOW or id == "":
		return false
	if not corpses.has(id):
		corpses[id] = {"arrows": 0, "searched": false, "bow": false, "gun": gun_id, "rounds": clampi(rounds, 0, RESERVE_CAP)}
		changed.emit()
	return not bool(corpses[id]["searched"])


## A new gun comes loaded (acquire) with only the dead man's rounds as reserve; an owned gun still takes the rounds. Capped at RESERVE_CAP,
## the rest stays on the ground. {} when nothing was taken, else {"gun", "new", "rounds"}.
func claim_drop(id: String) -> Dictionary:
	if not corpses.has(id) or bool(corpses[id]["searched"]) or not IDS.has(str(corpses[id].get("gun", ""))):
		return {}
	var gun_id: String = str(corpses[id]["gun"])
	var fresh: bool = not owns(gun_id) and acquire(gun_id)
	var gun: Ep2Winchester = firearm(gun_id)
	if fresh:
		gun.reserve = 0
	var count: int = mini(int(corpses[id]["rounds"]), RESERVE_CAP - gun.reserve)
	if not fresh and count <= 0:
		return {}
	gun.reserve += count
	corpses[id]["rounds"] = int(corpses[id]["rounds"]) - count
	corpses[id]["searched"] = int(corpses[id]["rounds"]) == 0
	changed.emit()
	return {"gun": gun_id, "new": fresh, "rounds": count}


func wound_horse(spot: Array = []) -> void:
	if horse_wounds == 0:
		horse_spots = []
	if spot.size() == 3 and horse_spots.size() == horse_wounds and horse_wounds < HORSE_WOUNDS_MAX:
		horse_spots.append(spot)
	horse_wounds = mini(horse_wounds + 1, HORSE_WOUNDS_MAX)
	horse_dressed = 0
	changed.emit()


## Another horse is his from now on, with the wounds it already has.
func take_horse(coat: String, from: String, wounds: int = 0, dressed: int = 0, spots: Array = []) -> void:
	horse_coat = coat if Ep2HorseCoat.COATS.has(coat) else "brown"
	horse_from = from
	horse_wounds = clampi(wounds, 0, HORSE_WOUNDS_MAX)
	horse_dressed = dressed if horse_wounds == 0 else 0
	horse_spots = spots.duplicate() if spots.size() == maxi(horse_wounds, horse_dressed) else []
	Ep2HorseCoat.ridden = horse_coat
	changed.emit()


func treat_horse() -> void:
	horse_wounds = 0
	horse_spots = []
	horse_dressed = 0
	changed.emit()


## Logan's last dressing is on: every wound is healed at once, and the linen stays.
func patch_horse() -> void:
	if horse_wounds > 0: horse_dressed = horse_wounds
	horse_wounds = 0
	horse_care_paid = false
	changed.emit()


## What the last half was paid in, for the receipt: "btc" or "wbtc".
var half_paid_in: String = "btc"
## Pay half a Bitcoin (Logan's care for the horse): the banked half first, then BTC, then one whole WBTC. Whatever is left over from a
## whole coin is kept as change. False, and nothing taken, when he holds none of them.
func pay_half_btc() -> bool:
	half_paid_in = "btc"
	if btc_half_change:
		btc_half_change = false
		changed.emit()
		return true
	var held: float = GameManager.purse_btc_balance()
	if held >= 0.5 and held < 1.0:
		return GameManager.purse_spend_btc(0.5)
	if not GameManager.purse_spend("btc", 1):
		if not GameManager.purse_spend("wbtc", 1):
			return false
		half_paid_in = "wbtc"
	btc_half_change = true
	changed.emit()
	return true


func can_pay_half_btc() -> bool:
	return btc_half_change or GameManager.purse_btc_balance() >= 0.5 or GameManager.purse_balance("wbtc") >= 1


func horse_is_sound() -> bool: return horse_wounds == 0
func horse_is_down() -> bool: return horse_wounds >= HORSE_WOUNDS_MAX


func snapshot() -> Dictionary:
	var weapons: Dictionary = {}
	for id in IDS:
		var gun: Ep2Winchester = firearm(id)
		weapons[id] = {"owned": owns(id), "loaded": gun.rounds, "reserve": gun.reserve,
			"cycle": gun._cycle, "reload_t": gun._reload_t, "reloading": gun.reloading,
			"locked": gun.locked, "reload_locked": gun.reload_locked, "training_complete": gun.training_complete}
	return {"version": VERSION, "weapons": weapons, "equipped": equipped, "previous": previous,
		"arrows": arrows, "corpses": corpses.duplicate(true), "switch_t": _switch_t,
		"sniper": sniper_owned, "sniper_rounds": sniper_rounds, "river_gear": river_gear, "horse_wounds": horse_wounds, "horse_coat": horse_coat, "horse_from": horse_from, "btc_half_change": btc_half_change,
		"company": {"deal": company_deal, "after_rich": company_after_rich, "revealed": company_revealed, "given": company_given.keys(), "heard": hotel_heard.duplicate()},
		"trail_board": trail_board_owned, "trail_board_below": trail_board_below, "trail_board_traded": trail_board_traded,
		"day88_outflow_started": river_gear and day88_outflow_started, "river_won": river_won, "gold_coat": gold_coat, "partners_joined": partners_joined,
		"confiscated": firearms_confiscated, "horse_dressed": horse_dressed, "horse_spots": horse_spots.duplicate(true), "horse_care_paid": horse_care_paid, "held": held.keys()}


func restore(data: Dictionary, earned_remington: bool = false) -> void:
	owned.clear()
	corpses.clear()
	arrows = 0
	firearms_confiscated = false
	var valid: bool = SaveSafe.to_int(data.get("version", 0)) == VERSION and data.get("weapons") is Dictionary
	for id in IDS:
		var gun: Ep2Winchester = firearm(id)
		gun.cancel_reload()
		var entry: Dictionary = data["weapons"].get(id, {}) if valid and data["weapons"].get(id, {}) is Dictionary else {}
		var acquired: bool = bool(entry.get("owned", false))
		owned[id] = acquired
		gun.rounds = clampi(SaveSafe.to_int(entry.get("loaded", 0)), 0, gun.capacity) if acquired else 0
		gun.reserve = clampi(SaveSafe.to_int(entry.get("reserve", 0)), 0, 2000) if acquired else 0
		gun._cycle = clampf(SaveSafe.to_float(entry.get("cycle", 0)), 0, gun.cycle_time)
		gun._reload_t = clampf(SaveSafe.to_float(entry.get("reload_t", 0)), 0, gun.reload_interval)
		gun.reloading = acquired and bool(entry.get("reloading", false)) and gun.reserve > 0 and not gun.is_full()
		gun.locked = bool(entry.get("locked", not acquired))
		gun.reload_locked = bool(entry.get("reload_locked", not acquired))
		gun.training_complete = acquired and bool(entry.get("training_complete", false))
		gun.set_aim(false)
		gun.ads = 0.0
	if earned_remington and not owns(REM):
		acquire(REM)     # old campaign saves prove acquisition by Stage 3 progress
	if valid:
		arrows = clampi(SaveSafe.to_int(data.get("arrows", 0)), 0, 999)
		var records: Variant = data.get("corpses", {})
		if records is Dictionary:
			for id in records:
				if records[id] is Dictionary:
					corpses[str(id)] = {"arrows": clampi(SaveSafe.to_int(records[id].get("arrows", 0)), 0, 100), "searched": bool(records[id].get("searched", false)), "bow": bool(records[id].get("bow", false))}
					if IDS.has(str(records[id].get("gun", ""))):
						corpses[str(id)]["gun"] = str(records[id]["gun"])
						corpses[str(id)]["rounds"] = clampi(SaveSafe.to_int(records[id].get("rounds", 0)), 0, RESERVE_CAP)
	(firearm(BOW) as Ep2Bow).rounds = arrows
	firearms_confiscated = valid and bool(data.get("confiscated", false))
	held.clear()
	if firearms_confiscated:
		var kept: Variant = data.get("held", null)
		for id in IDS:
			if owns(id) and (not kept is Array or (kept as Array).has(id)):
				held[id] = true          # a save from before per-gun holds: everything he owned is held
	var wanted: String = str(data.get("equipped", REM if owns(REM) else WIN))
	if firearms_confiscated and (not IDS.has(wanted) or is_held(wanted) or not owns(wanted)):
		equipped = PICK
	elif valid and wanted == PICK:
		equipped = PICK                # he chose the pick himself: it stays up through a room hand-over and a save
	else:
		equipped = wanted
		if equipped == PICK or not owns(equipped):
			equipped = WIN if owns(WIN) else REM if owns(REM) else WIN
	previous = REM if equipped in [WIN, PICK] else WIN
	if (firearms_confiscated or equipped == PICK) and IDS.has(str(data.get("previous", ""))):
		previous = str(data["previous"])
	sniper_owned = valid and bool(data.get("sniper", false))
	sniper_rounds = clampi(SaveSafe.to_int(data.get("sniper_rounds", 0)), 0, RESERVE_CAP) if sniper_owned else 0
	if sniper_owned and not owns(BUFF):
		# a save from before the buffalo gun joined the quick-switch armory: the Sharps he paid for is in it
		owned[BUFF] = true
		var sharps: Ep2Winchester = firearm(BUFF)
		sharps.rounds = sharps.capacity
		sharps.reserve = sniper_rounds
		sharps.locked = false
		sharps.reload_locked = false
	trail_board_owned = valid and bool(data.get("trail_board", false))
	trail_board_below = trail_board_owned and bool(data.get("trail_board_below", false))       # a save without it: hauled up already
	trail_board_traded = valid and bool(data.get("trail_board_traded", false)) and not trail_board_owned
	river_gear = valid and bool(data.get("river_gear", false))
	day88_outflow_started = river_gear and bool(data.get("day88_outflow_started", false))
	# Rich sells the board only after the battle: a save that holds it but not the fact is from before the fact was kept
	river_won = valid and (bool(data.get("river_won", false)) or trail_board_owned or trail_board_traded)
	gold_coat = valid and bool(data.get("gold_coat", false))
	partners_joined = valid and bool(data.get("partners_joined", false))
	horse_wounds = clampi(SaveSafe.to_int(data.get("horse_wounds", 0)), 0, HORSE_WOUNDS_MAX) if valid else 0
	horse_dressed = clampi(SaveSafe.to_int(data.get("horse_dressed", 0)), 0, HORSE_WOUNDS_MAX) if valid and horse_wounds == 0 else 0
	horse_care_paid = valid and bool(data.get("horse_care_paid", false))
	horse_spots = Ep2HorseWound.read_spots(data.get("horse_spots", []), maxi(horse_wounds, horse_dressed)) if valid else []
	var coat: String = str(data.get("horse_coat", "brown"))
	horse_coat = coat if valid and Ep2HorseCoat.COATS.has(coat) else "brown"
	horse_from = FROM_HAMMER if valid and str(data.get("horse_from", FROM_DUDE)) == FROM_HAMMER else FROM_DUDE
	btc_half_change = bool(data.get("btc_half_change", false)) if valid else false
	var co: Variant = data.get("company", {}) if valid else {}
	company_given.clear()
	hotel_heard.clear()
	if co is Dictionary:
		company_deal = bool(co.get("deal", false))
		company_after_rich = company_deal and bool(co.get("after_rich", false))
		company_revealed = company_deal and bool(co.get("revealed", false))
		if co.get("given") is Array:
			for gid in co["given"]:
				if IDS.has(str(gid)):
					company_given[str(gid)] = true
		if co.get("heard") is Dictionary:
			for pool in (co["heard"] as Dictionary).keys().slice(0, 32):
				if str(pool).begins_with("hotel_"):
					hotel_heard[str(pool)] = clampi(SaveSafe.to_int(co["heard"][pool]), 0, 9999)
	else:
		company_deal = false
		company_after_rich = false
		company_revealed = false
	_switch_t = clampf(SaveSafe.to_float(data.get("switch_t", 0)), 0.0, SWITCH_TIME) if valid else 0.0
	changed.emit()


func detached_copy() -> Ep2ArmoryState:
	var copy := Ep2ArmoryState.new()
	copy.restore(snapshot())
	return copy


static func install_actions() -> void:
	var config := ConfigFile.new()
	config.load(CONTROL_FILE)
	var bindings: Dictionary = {"ep2_weapon_1": [KEY_1, JOY_BUTTON_LEFT_SHOULDER], "ep2_weapon_2": [KEY_2, JOY_BUTTON_RIGHT_SHOULDER],
		"ep2_weapon_3": [KEY_3, JOY_BUTTON_DPAD_UP], "ep2_weapon_previous": [KEY_Q, JOY_BUTTON_Y], "ep2_armory": [KEY_TAB, JOY_BUTTON_BACK],
		"ep2_weapon_4": [KEY_4, JOY_BUTTON_DPAD_RIGHT], "ep2_weapon_5": [KEY_5, JOY_BUTTON_DPAD_DOWN], "ep2_weapon_6": [KEY_6, JOY_BUTTON_DPAD_LEFT],
		"ep2_weapon_7": [KEY_7, JOY_BUTTON_LEFT_STICK], "ep2_weapon_8": [KEY_8, JOY_BUTTON_RIGHT_STICK],
		PICK_ACTION: [KEY_9, JOY_BUTTON_MISC1]}
	for action in bindings:
		if InputMap.has_action(action):
			continue             # existing custom/rebound controls take precedence
		InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = bindings[action][0]
		InputMap.action_add_event(action, key)
		var button := InputEventJoypadButton.new()
		button.button_index = bindings[action][1]
		InputMap.action_add_event(action, button)
		if config.has_section_key("keyboard", action):
			rebind_key(action, SaveSafe.to_int(config.get_value("keyboard", action)), false)


static func key_label(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return OS.get_keycode_string(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
	return "Unbound"


static func rebind_key(action: String, code: int, persist: bool = true) -> bool:
	if not ACTIONS.has(action) or code <= 0 or code in [KEY_R, KEY_SPACE, KEY_ESCAPE, KEY_K, KEY_X]:
		return false
	# Keep movement, interaction and existing menu shortcuts usable.
	for other in InputMap.get_actions():
		if other == action:
			continue
		for event in InputMap.action_get_events(other):
			if event is InputEventKey and (event.physical_keycode == code or event.keycode == code):
				return false
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	var key := InputEventKey.new()
	key.physical_keycode = code
	InputMap.action_add_event(action, key)
	if persist:
		var config := ConfigFile.new()
		config.load(CONTROL_FILE)
		config.set_value("keyboard", action, code)
		config.save(CONTROL_FILE)
	return true
