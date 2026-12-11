extends Node

signal score_changed(new_score: int)
signal health_changed(new_health: int)
signal power_up_changed(type: String, duration: float)
## Fires the moment a weed-leaf / Blaze pickup lands, so the player can run its
## eccentric celebration. Separate from power_up_changed because that also
## fires on expiry and for every other power-up type.
signal blaze_celebration
signal coins_changed(new_count: int)
signal rings_changed(new_count: int)
signal smoke_changed(new_count: int)
## $TITANX — the 4th protocol token (founder: "TitanX is a fourth protocol,
## not previously listed in CLAUDE.md's ecosystem section"). Lives here, not
## in GoldMineSystem: it is not a GoldMine mechanic, it is a peer token the
## same way DIAMONDS and GOLD are, so it gets its own counter rather than
## being misfiled under a thematically unrelated system.
signal titanx_changed(new_count: int)
signal player_died
signal lives_changed(new_lives: int)
## Systems architecture v3.0 §3.3 — signal-driven, never polled.
signal progression_unlocked(content: String)
signal crypto_price_updated(token: String, price: float)
signal crypto_balance_updated(token: String, balance: float)
signal wallet_address_changed(address: String)

# Persistent player data only — no state booleans (those live in StateMachine).
## Visible build identity — shown on the HUD (bottom-left) and printed once at
## boot, so a founder hard-refresh can PROVE it is running the new build and not
## a stale itch/browser cache (the merged 2026-08-26 residual's Phase 0:
## "Without this, every other step is invalid").
##
## DO NOT hand-edit this to date a ship. CI rewrites it to "<UTC date>-<short
## SHA>" in the "Stamp the build tag" step immediately before the export, so the
## string on screen is always the commit that produced the running build.
##
## It used to be a hand-bumped constant, and it rotted exactly the way such
## things do: it read "2026-08-26e" through a month of daily ships. On
## 2026-09-22 the founder sent a screenshot of a defect stamped "BUILD
## 2026-08-26e" — the stamp looked like proof of a month-old build and was
## worth nothing, because it was the same string on every build ever shipped.
## A freshness signal nobody updates is not a weak signal, it is a false one.
## The value below is only the local-run fallback; CI overwrites it.
const BUILD_TAG := "dev-local"

var total_score: int = 0
var coins_collected: int = 0
var ethereum_rings_collected: int = 0
var smoke_collected: int = 0
## $TITANX collected. NOT reset by boss_contact_restart() — a protocol token
## allocation, same persistence class as GoldMineSystem's gold/diamonds/wBTC/
## XAUT (none of which a boss touch wipes either), unlike coins/rings/smoke
## which ARE run currency and ARE forfeit on a boss kill. See
## boss_contact_restart()'s own note on why that distinction exists.
var titanx_collected: int = 0
# Blaze Rush (secret dash mode) bookkeeping.
var blaze_rush_completed: Dictionary = {}   # level_index -> true once one-time bonuses paid
var dash_return: Dictionary = {}            # transient: scene_path/position/level_index for the return trip
var secret_return: Dictionary = {}          # transient: scene_path/position to return from a secret realm
## transient: {kind, level} set by a side mode (Blaze Rush) when it hands the player BACK to its level.
## The level's _start_stage_audio() reads and clears it, so a return neither restarts a random music
## track nor replays the stage-intro voice line. Empty = an ordinary level load.
var side_return: Dictionary = {}
var player_health: int = 3
var max_health: int = 3
## Lives — a hard fail (falling into a pit) costs one. Out of lives = game over.
var lives: int = 3
var max_lives: int = 3
var current_power_up: String = ""
var power_up_timer: float = 0.0
var current_level: int = 1
var level_checkpoints: Dictionary = {}
var player_position: Vector2 = Vector2.ZERO
## Analytics attribution (task #23): the last thing that hurt the player
## ("tax", "boulder", "vine", "fly", "pit", boss ids). Written by enemies/
## hazards on contact, read by player death reporting. Display-only data.
var last_damage_source: String = ""

const SAVE_PATH: String = "user://save.json"
# Manual checkpoint is independent of rolling autosaves. Never nest it in its own snapshot.
var manual_resume: Dictionary = {}
var pending_episode2_resume: Dictionary = {}
var _resume_requested: bool = false
var _stage_checkpoint: Dictionary = {}
var _manual_status: int = 1

func checkpoint_label() -> String:
    if _stage_checkpoint.is_empty(): return "Stage %d start" % current_level
    return str(_stage_checkpoint.get("label", "Stage checkpoint"))

func capture_stage_checkpoint() -> void:
    var cp: Dictionary = level_checkpoints.get(current_level, {})
    _stage_checkpoint = {"version": 1, "episode": 1, "level": current_level,
        "label": "Stage %d — checkpoint %d" % [current_level, int(cp.get("id", -1)) + 1] if not cp.is_empty() else "Stage %d start" % current_level,
        "state": session_data().duplicate(true)}

func save_manual_checkpoint(record: Dictionary = {}) -> bool:
    var candidate: Dictionary = record if not record.is_empty() else _stage_checkpoint
    if not valid_resume(candidate): return false
    var previous: Dictionary = manual_resume
    manual_resume = candidate.duplicate(true)
    if OS.has_feature("web"):
        # Explicit saves use an atomic, synchronous Web Storage record. The engine's
        # larger rolling filesystem cache must not delay or overwrite this checkpoint.
        var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
        win.set("__gmCheckpointPayload", JSON.stringify(manual_resume))
        var confirmed: Variant = JavaScriptBridge.eval("(function(){try{window.localStorage.setItem('smokerealm_manual_checkpoint_v1',window.__gmCheckpointPayload);return true;}catch(e){return false;}finally{delete window.__gmCheckpointPayload;}})();", true)
        _manual_status = 1 if _browser_write_confirmed(confirmed) else -1
        if _manual_status == 1:
            save_session() # compatibility copy; the confirmed explicit record is authoritative
            return true
    elif save_session():
        _manual_status = 1
        return true
    manual_resume = previous
    _manual_status = -1
    return false

static func _browser_write_confirmed(result: Variant) -> bool:
    # Godot 4.3's JavaScriptBridge returns JS booleans via uint32_t, so its
    # Variant is integer 1/0. Accept only true/1, never generic truthiness.
    return (result is bool and result == true) or (result is int and result == 1)

func manual_save_status() -> int:
    return _manual_status

func _browser_checkpoint() -> Dictionary:
    if not OS.has_feature("web"): return {}
    var text: Variant = JavaScriptBridge.eval("(function(){try{return window.localStorage.getItem('smokerealm_manual_checkpoint_v1') || '';}catch(e){return '';}})();", true)
    if not text is String or text.length() > 262144: return {}
    var candidate: Dictionary = SaveSafe.to_dict(JSON.parse_string(text)) if text != "" else {}
    return candidate if valid_resume(candidate) else {}

func valid_resume(record: Dictionary) -> bool:
    if record.get("version") != 1 or not record.get("state") is Dictionary: return false
    if JSON.stringify(record).length() > 262144: return false
    var episode: int = SaveSafe.to_int(record.get("episode"), 0)
    if episode == 1: return SaveSafe.to_int(record.get("level"), 0) in [1, 2, 3]
    if episode != 2 or not record.get("section") is Dictionary: return false
    var section: Dictionary = record.section
    var room: String = SaveSafe.to_str(section.get("room", ""))
    return SaveSafe.to_int(section.get("segment"), -1) in range(8) and SaveSafe.to_int(section.get("mode"), -1) in [1, 2] and room in ["", "smelting_facility", "miner_shaft", "mine_lift", "woods_quad", "gold_town", "lake_trail", "logans_lake", "river_cover", "auction_road"]

func take_episode2_resume() -> Dictionary:
    var record: Dictionary = pending_episode2_resume
    pending_episode2_resume = {}
    return record


## Level progression registry (brief correction G): the ordered campaign.
## Beating a level's boss advances to the next; the last completes the game.
## Single source of truth — bosses/victory screen route through here instead
## of each hardcoding "back to menu" (which made L2/L3 unreachable).
const LEVEL_SEQUENCE: Array[String] = [
    "res://src/level/level_01_smoke_realm.tscn",
    "res://src/level/level_02_crystal_caverns.tscn",
    "res://src/level/level_03_gold_rush.tscn",
]
const MENU_SCENE := "res://src/ui/main_menu.tscn"
## Set (in memory only, never saved) when the player EARNS Episode 2 by beating boss 3. Episode 2's access-code
## screen is skipped for that session so the story hand-off is seamless; entering from the menu still asks for the
## code. One switch to revert: EP2_STORY_BYPASSES_CODE.
const EP2_STORY_BYPASSES_CODE := true
var ep2_story_unlocked: bool = false
## Episode 2 (3D Gold Mine runner + Protocol Chambers) — the destination after
## the Episode 1 campaign is cleared. Deliberately NOT an entry in
## LEVEL_SEQUENCE: that array means "the Episode 1 levels" and is also used for
## highest_unlocked_level clamping and the campaign-complete check
## (completed.size() >= LEVEL_SEQUENCE.size()), so appending to it would quietly
## change all three. The hand-off is explicit instead.
const EPISODE2_SCENE := "res://src/episode2/ep2_entry.tscn"

## Scene path to advance to after clearing `level_index` (1-based). Returns the
## menu when the campaign is complete. Also unlocks the level for continue.
func next_level_scene(cleared_level_index: int) -> String:
    var next_idx := cleared_level_index  # 1-based cleared → 0-based next
    if next_idx >= 0 and next_idx < LEVEL_SEQUENCE.size():
        highest_unlocked_level = maxi(highest_unlocked_level, next_idx + 1)
        current_level = next_idx + 1
        return LEVEL_SEQUENCE[next_idx]
    # Episode 1 campaign cleared (boss 3 down) -> hand off to Episode 2 rather
    # than dumping the player back at the menu. Before this, Episode 2 existed
    # in the build but NOTHING could reach it: LEVEL_SEQUENCE had three entries,
    # this returned MENU_SCENE, and no other script referenced the Episode 2
    # scenes at all — which is why it could not be playtested.
    if next_idx >= LEVEL_SEQUENCE.size():
        return EPISODE2_SCENE
    return MENU_SCENE

func level_scene(level_index: int) -> String:
    # The existing Continue handler calls load_session then level_scene. Keep title art/code locked.
    if _resume_requested and get_tree().current_scene != null and get_tree().current_scene.scene_file_path == MENU_SCENE:
        _resume_requested = false
        if valid_resume(manual_resume):
            if int(manual_resume.episode) == 2:
                pending_episode2_resume = manual_resume.duplicate(true)
                return EPISODE2_SCENE
            level_index = int(manual_resume.level)
    var i := level_index - 1
    return LEVEL_SEQUENCE[i] if i >= 0 and i < LEVEL_SEQUENCE.size() else LEVEL_SEQUENCE[0]

## Highest level the player has reached (1-based). Persisted so Continue and a
## level-select can offer already-unlocked realms.
var highest_unlocked_level: int = 1

# ---------------------------------------------------------------------------
# STRUCTURED STATE (systems architecture v3.0 §3.1)
#
# Two dictionaries with fixed key sets, mutated ONLY through the methods below
# so every change emits a signal (§3.2: "Write global state — only via
# GameManager methods with signals"). They are Dictionaries rather than typed
# objects because they serialise straight to JSON with no adapter layer, which
# is what the existing save file already is.
# ---------------------------------------------------------------------------

## Campaign progress. `highest_unlocked_level` stays the authoritative int for
## level routing (LEVEL_SEQUENCE indexes it); this records the richer history
## that unlock gating and completion stats need.
var progression_state: Dictionary = {
    "levels_completed": [],     # Array[int] — 1-based level indices
    "bosses_defeated": [],      # Array[String] — boss ids
    "shooter_unlocked": false,  # v1.2 Blunt Force
    "space_unlocked": false,    # v1.3 Cosmic Blunt
    "total_play_time": 0.0,
}

## Live market data + the player's balances.
##
## NOT PERSISTED, deliberately. Prices go stale in seconds, and a saved balance
## is a stale balance that could make the game claim a player holds tokens they
## have since sold. This is a runtime cache fed by Web3Bridge/IcpBackend, and
## it must always be re-read from a live source. The one persisted crypto field
## is `wallet_address`, below, because that IS stable identity.
var crypto_state: Dictionary = {
    "smoke_balance": 0.0,
    "diamonds_balance": 0.0,
    "gold_balance": 0.0,
    "eth_price": 0.0,
    "btc_price": 0.0,
    "titanx_price": 0.0,
}

## Connected wallet, or "" when not connected. Persisted so a returning player
## keeps their identity without reconnecting. Never a key or seed — an address
## is public data (see docs/security/GAME_SECURITY_CHECKLIST.md).
var wallet_address: String = ""

# ---- progression API ------------------------------------------------------

## Record a cleared level. Idempotent: replaying level 2 must not append twice.
func mark_level_completed(level_index: int) -> void:
    var completed: Array = progression_state["levels_completed"]
    if level_index in completed:
        return
    completed.append(level_index)
    completed.sort()
    # Clearing the final level is what opens the shooter — the GDD's rule that
    # v1.2 unlocks from campaign completion, never from a wallet.
    if completed.size() >= LEVEL_SEQUENCE.size():
        unlock_content("shooter")
    save_session()

## Record a boss kill by id ("auditor", "distributor", "claim_jumper", ...).
func mark_boss_defeated(boss_id: String) -> void:
    # Every real victory presents the reward, including replays and older saves
    # whose progression survived without the separate NFT ledger.
    NftIssuer.on_boss_defeated(boss_id)
    var defeated: Array = progression_state["bosses_defeated"]
    if boss_id in defeated:
        return
    defeated.append(boss_id)
    save_session()

## Unlock a content tier. Emits so menus can reveal entries without polling.
func unlock_content(content: String) -> void:
    var key := "%s_unlocked" % content
    if not progression_state.has(key) or progression_state[key]:
        return
    progression_state[key] = true
    progression_unlocked.emit(content)
    save_session()

func is_unlocked(content: String) -> bool:
    return bool(progression_state.get("%s_unlocked" % content, false))

func add_play_time(seconds: float) -> void:
    progression_state["total_play_time"] = float(
        progression_state.get("total_play_time", 0.0)) + maxf(seconds, 0.0)

# ---- crypto API -----------------------------------------------------------

## Update one cached price. Ignores non-positive values so a failed fetch
## returning 0 can't blank a good price already on screen.
func set_crypto_price(token: String, price: float) -> void:
    var key := "%s_price" % token.to_lower()
    if not crypto_state.has(key) or price <= 0.0:
        return
    crypto_state[key] = price
    crypto_price_updated.emit(token.to_lower(), price)

## Update one cached balance. 0.0 IS meaningful here (a real empty wallet), so
## unlike prices it is accepted.
func set_crypto_balance(token: String, balance: float) -> void:
    var key := "%s_balance" % token.to_lower()
    if not crypto_state.has(key) or balance < 0.0:
        return
    crypto_state[key] = balance
    crypto_balance_updated.emit(token.to_lower(), balance)

func get_crypto(key: String) -> float:
    return float(crypto_state.get(key, 0.0))

func set_wallet_address(address: String) -> void:
    if address == wallet_address:
        return
    wallet_address = address
    wallet_address_changed.emit(address)
    save_session()

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    print("[BUILD] Lil Blunt Adventure — build %s" % BUILD_TAG)
    # F1 (2026-12-06): no missing-glyph boxes ("numbers") on the web build.
    preload("res://src/ui/ui_glyph_fallback.gd").install()
    load_session()
    _resume_requested = false

func add_score(points: int) -> void:
    total_score += points
    score_changed.emit(total_score)

func add_coin() -> void:
    coins_collected += 1
    coins_changed.emit(coins_collected)
    add_score(10)

## Spend collected crypto coins (the Armory's tender: Episode 1 BTC/ETH/SOL coin faces).
## Returns false and debits nothing when the purse cannot cover `count`, so a caller can
## never go negative. Score is untouched - a purchase is not a scoring event, and the
## Episode 2 Armory refuses to invent a soft currency (founder lock
## PROMPT_EPISODE2_RICH_ARMORY_UTAH_RIVER.md).
func spend_coins(count: int) -> bool:
    if count <= 0:
        return false
    if coins_collected < count:
        return false
    coins_collected -= count
    coins_changed.emit(coins_collected)
    return true

func add_ethereum_ring() -> void:
    ethereum_rings_collected += 1
    rings_changed.emit(ethereum_rings_collected)
    add_score(50)
    purse_add("eth", 1)          # an Ethereum ring is ETH in the purse (founder 2026-10-24)

## Credit $TITANX. Founder: "$TITANX... are tokens and not coins" — a
## separate counter from add_coin() so a TitanX pickup is never counted, on
## screen or in code, as a coin.
##
## NO bonus add_score() here (Fable-5 review caught an earlier version that
## had one). Its sibling stage-branded pickups don't get a uniform bonus
## either: GoldMineSystem.collect_diamonds() adds no extra GameManager score
## at all, mine_gold() adds its own pre-existing +25 as part of a whitepaper
## mechanic this function has no business touching. Inventing a THIRD, unrelated
## number here (the previous version used 15) made three visually-parallel
## pickups score three unrelated amounts for no reason a player could ever
## learn. coin.gd's own ComboSystem.add_score(10), which fires for every
## stage-branded pickup identically, is the uniform per-pickup signal; this
## function should only ever touch the counter that's actually its job.
func add_titanx(amount: int = 1) -> void:
    titanx_collected += amount
    titanx_changed.emit(titanx_collected)
    purse_changed.emit("titanx", titanx_collected)

# ---- the crypto purse (founder 2026-10-24) ---------------------------------
## "Throughout the game Lil Blunt has been collecting ETH, BTC, WBTC, Solana and
## TitanX. These need to be reflected in the tab when he is selecting his
## weapon so that when he is making a purchase at Rich or anywhere he can use
## his coins and tokens."
##
## One purse, five tokens, each a whole-face count:
##   eth / btc / sol - the Episode 1 crypto coins (and an Ethereum ring is ETH),
##                     kept here in token_purse;
##   wbtc            - GoldMineSystem.wbtc_balance (the protocol counter it
##                     always was, so nothing reads two copies);
##   titanx          - titanx_collected (likewise).
## Like WBTC and TitanX, the purse is a holding, not run currency: a boss touch
## does not empty it (see boss_contact_restart); only a new game does. The
## plain coin tally (coins_collected) stays the Episode 1 HUD/score counter.
const PURSE_TOKENS := ["eth", "btc", "wbtc", "sol", "titanx"]
const PURSE_NAMES := {"eth": "ETH", "btc": "BTC", "wbtc": "WBTC", "sol": "SOL", "titanx": "TITANX"}
signal purse_changed(token: String, balance: int)
signal town_standing_changed(standing: String)
signal town_debt_changed(amount: int)
var token_purse: Dictionary = {"eth": 0, "btc": 0, "sol": 0}
var town_standing: String = "warm"
var town_debt_btc: int = 0

## Whole faces of `token` Lil Blunt holds (0 for an unknown token).
func purse_balance(token: String) -> int:
    match token:
        "wbtc":
            return GoldMineSystem.wbtc_balance
        "titanx":
            return titanx_collected
    return int(token_purse.get(token, 0))

## Exact BTC in the existing purse, including fractional Episode 2 rewards.
func purse_btc_balance() -> float:
    return float(token_purse.get("btc", 0))

## Keep whole BTC balances in the legacy integer save format.
func _set_purse_btc(amount: float) -> void:
    token_purse["btc"] = int(amount) if amount == floorf(amount) else amount

func purse_add_btc(amount: float) -> void:
    if amount <= 0.0:
        return
    _set_purse_btc(purse_btc_balance() + amount)
    purse_changed.emit("btc", purse_balance("btc"))

func purse_spend_btc(amount: float) -> bool:
    if amount <= 0.0 or purse_btc_balance() < amount:
        return false
    _set_purse_btc(purse_btc_balance() - amount)
    purse_changed.emit("btc", purse_balance("btc"))
    return true

## Credit `amount` faces of an Episode 1 coin token (eth / btc / sol). WBTC and
## TitanX keep their own award paths (GoldMineSystem.award_wbtc, add_titanx);
## for those this is the refund path of a refused sale.
func purse_add(token: String, amount: int = 1) -> void:
    if amount <= 0 or not PURSE_TOKENS.has(token):
        return
    if token == "btc":
        purse_add_btc(amount)
        return
    match token:
        "wbtc":
            GoldMineSystem.wbtc_balance += amount
            GoldMineSystem.wbtc_changed.emit(GoldMineSystem.wbtc_balance)
        "titanx":
            titanx_collected += amount
            titanx_changed.emit(titanx_collected)
        _:
            token_purse[token] = int(token_purse.get(token, 0)) + amount
    purse_changed.emit(token, purse_balance(token))

## Pay `amount` faces of `token`. False (and nothing debited) when the purse
## cannot cover it, so a caller can never go negative and never invents money.
func purse_spend(token: String, amount: int) -> bool:
    if amount <= 0 or not PURSE_TOKENS.has(token) or purse_balance(token) < amount:
        return false
    if token == "btc":
        return purse_spend_btc(amount)
    match token:
        "wbtc":
            GoldMineSystem.wbtc_balance -= amount
            GoldMineSystem.wbtc_changed.emit(GoldMineSystem.wbtc_balance)
        "titanx":
            titanx_collected -= amount
            titanx_changed.emit(titanx_collected)
        _:
            token_purse[token] = int(token_purse.get(token, 0)) - amount
    purse_changed.emit(token, purse_balance(token))
    return true

## Set how the town treats Lil Blunt after his conduct there. Only the two
## authored standings are meaningful; an unchanged standing does not re-save.
## A town or yard horse died: remembered for the save (idempotent).
func note_dead_horse(key: String) -> void:
    if key != "" and key not in ep2_dead_horses:
        ep2_dead_horses.append(key)


func set_town_standing(standing: String) -> void:
    if standing not in ["warm", "cold"] or standing == town_standing:
        return
    town_standing = standing
    town_standing_changed.emit(town_standing)
    save_session()

## Add an unpaid part of a sheriff's fine. The purse itself is never overdrawn.
func add_town_debt_btc(amount: int) -> void:
    if amount <= 0:
        return
    town_debt_btc += amount
    town_debt_changed.emit(town_debt_btc)
    save_session()

# ---- Lil Blunt's Episode 2 ledger ------------------------------------------
## BTC banked from the runner leg most recently completed. This is a per-run
## marker, not a balance and not persistent: the session root clears it when a
## fresh leg starts, and a non-zero value prevents a re-entered completion
## handler from paying that leg again.
var runner_btc_credited: int = 0

## Every bear Lil Blunt personally put down, grouped by its role/kind.
signal bear_tallied(kind: String, total: int)
var bear_tally: Dictionary = {}
## Hits Lil Blunt landed on a bear that did NOT kill it (founder 2026-11-08: "Bears wounded" on the Tabs). Bull's never count.
signal bear_wounded(total: int)
var bears_wounded: int = 0

## Dude's Chill Buds are stored, positive health items: one bud restores one
## heart when an Episode 2 room can use it. They are holdings, not run currency.
signal chill_buds_changed(n: int)
var chill_buds: int = 0
## Dude's ranch ledger. The one-time welcome bud and any horse credit are
## persistent holdings, saved alongside the purse rather than run currency.
var dude_free_bud_claimed: bool = false
## Founder 2026-11-22: Chill Buds stay OUT of Tabs (no row, no locked preview) until
## the first real grant from Dude (gift, ranch sale or his patch). Set once, saved.
var chill_buds_unlocked: bool = false
## The lake trail's buffalo stampede happens ONCE per save (founder 2026-11-01 "Guns Buff" §5): set when the herd has passed or fallen.
var ep2_stampede_done: bool = false
## The cow taken by the UFO on his first walk to Dude happens ONCE per save (founder 2026-12-11; Ep2UfoAbduction): set when it starts.
var ep2_ufo_cow_done: bool = false
## Town and stable-yard horses shot dead stay dead across a reload ("town:Horse2", "yard:StableHorse1"): STATUS 2026-11-05 open gap.
var ep2_dead_horses: Array = []
var dude_credit_btc: int = 0
var has_region_map: bool = false
var map_active_destination: String = ""

## Total number of bears Lil Blunt has personally put down.
func bear_total() -> int:
    var total: int = 0
    for kind in bear_tally:
        total += maxi(0, int(bear_tally[kind]))
    return total

## Add one bear to Lil Blunt's personal tally. Bull's kills never come through
## here. `total` in the signal is the all-kind total after this kill.
func tally_bear(kind: String) -> void:
    var key: String = kind.strip_edges().to_lower()
    if key == "":
        key = "bear"
    bear_tally[key] = int(bear_tally.get(key, 0)) + 1
    bear_tallied.emit(key, bear_total())

## One non-lethal hit Lil Blunt landed on a living bear. The killing hit goes through tally_bear() instead.
func tally_bear_wound() -> void:
    bears_wounded += 1
    bear_wounded.emit(bears_wounded)

## ---- the checkpoint ledger (founder 2026-11-29, skill checkpoint-rollback) --------------------------------------
## "Whatever points and BTC the player may have incurred needs to be revoked or reset to whatever it was when they were
## at the check point initially. This is the case for any part of the game whether episode 2 or 1."
## A death that sends Lil Blunt back to a checkpoint restores EVERYTHING he earned or spent since: score, coins, rings,
## SMOKE, the BTC/ETH/SOL purse (BTC with its fractional kill rewards), bear tallies and wounds, and Chill Buds. The rooms
## put their own bodies and blood back (attempt_fx_root, their encounter rebuild). Take it when the checkpoint is reached;
## restore it on the retry. One shape for both episodes, so no room keeps its own partial copy.
## NOT in it: the protocol holdings (WBTC, TITANX, GOLD, DIAMONDS, XAUT). They are holdings, not run currency (the same
## rule as boss_contact_restart), and their lifetime counters may never decrease (goldmine-economy-invariants I4). Nor the
## once-per-save world facts: a passed stampede never returns, a town horse shot dead stays dead (founder 2026-11-01/11-05).
func checkpoint_ledger() -> Dictionary:
    return {
        "score": total_score, "coins": coins_collected, "rings": ethereum_rings_collected, "smoke": smoke_collected,
        "purse": token_purse.duplicate(true),
        "bear_tally": bear_tally.duplicate(true), "bears_wounded": bears_wounded,
        "chill_buds": chill_buds,
    }

## Put the ledger back exactly as `ledger` (from checkpoint_ledger()) recorded it, and tell every listener (HUD, Tabs).
## An empty ledger changes nothing.
func restore_checkpoint_ledger(ledger: Dictionary) -> void:
    if ledger.is_empty():
        return
    total_score = int(ledger.get("score", total_score))
    score_changed.emit(total_score)
    coins_collected = int(ledger.get("coins", coins_collected))
    coins_changed.emit(coins_collected)
    ethereum_rings_collected = int(ledger.get("rings", ethereum_rings_collected))
    rings_changed.emit(ethereum_rings_collected)
    smoke_collected = int(ledger.get("smoke", smoke_collected))
    smoke_changed.emit(smoke_collected)
    token_purse = (ledger.get("purse", token_purse) as Dictionary).duplicate(true)
    for t in PURSE_TOKENS:
        purse_changed.emit(t, purse_balance(t))
    bear_tally = (ledger.get("bear_tally", bear_tally) as Dictionary).duplicate(true)
    bear_tallied.emit("", bear_total())
    bears_wounded = int(ledger.get("bears_wounded", bears_wounded))
    bear_wounded.emit(bears_wounded)
    chill_buds = int(ledger.get("chill_buds", chill_buds))
    chill_buds_changed.emit(chill_buds)

## Store `n` of Dude's Chill Buds. Non-positive grants are ignored.
func add_chill_buds(n: int) -> void:
    if n <= 0:
        return
    chill_buds += n
    chill_buds_unlocked = true
    chill_buds_changed.emit(chill_buds)

## Take one stored bud, or return false without changing the count when empty.
func take_chill_bud() -> bool:
    if chill_buds <= 0:
        return false
    chill_buds -= 1
    chill_buds_changed.emit(chill_buds)
    return true

## Grant Dude's welcome bud once in this game. False on every later attempt.
func claim_dude_free_bud() -> bool:
    if dude_free_bud_claimed:
        return false
    dude_free_bud_claimed = true
    add_chill_buds(1)
    return true

## Record the BTC owed for Dude's horse on the no-soft-lock credit path.
func record_dude_credit(amount: int) -> void:
    dude_credit_btc = maxi(0, amount)

## The purse from a save. A save written before the purse existed carries only
## the shared coin pool that Rich used to take; that pool moves into the purse
## ONCE, split evenly over ETH / BTC / SOL (remainder to BTC), so no player
## loses buying power and no face is created or destroyed.
func _load_purse(data: Dictionary) -> void:
    token_purse = {"eth": 0, "btc": 0, "sol": 0}
    if data.has("token_purse"):
        var raw: Dictionary = SaveSafe.to_dict(data.get("token_purse", {}))
        for t in ["eth", "sol"]:
            token_purse[t] = maxi(0, SaveSafe.to_int(raw.get(t, 0), 0))
        _set_purse_btc(maxf(0.0, SaveSafe.to_float(raw.get("btc", 0))))
        return
    var legacy: int = coins_collected
    var share: int = legacy / 3
    token_purse = {"eth": share, "btc": legacy - 2 * share, "sol": share}

## Load the persistent parts of Lil Blunt's ledger alongside the purse. Older
## saves simply start with an empty tally and no buds. The runner credit is a
## transient per-run guard and is deliberately never restored from disk.
func _load_ledger(data: Dictionary) -> void:
    bear_tally.clear()
    var raw: Dictionary = SaveSafe.to_dict(data.get("bear_tally", {}))
    for kind in raw:
        var key: String = SaveSafe.to_str(kind).strip_edges().to_lower()
        var count: int = clampi(SaveSafe.to_int(raw[kind], 0), 0, 1000000)
        if key != "" and count > 0:
            bear_tally[key] = count
    bears_wounded = clampi(SaveSafe.to_int(data.get("bears_wounded", 0), 0), 0, 1000000)
    chill_buds = maxi(0, SaveSafe.to_int(data.get("chill_buds", 0), 0))
    dude_free_bud_claimed = SaveSafe.to_int(data.get("dude_free_bud_claimed", 0), 0) != 0
    # Older saves have no flag: holding buds or the claimed gift proves the Dude beat happened.
    chill_buds_unlocked = SaveSafe.to_int(data.get("chill_buds_unlocked", 0), 0) != 0 or chill_buds > 0 or dude_free_bud_claimed
    ep2_stampede_done = SaveSafe.to_int(data.get("ep2_stampede_done", 0), 0) != 0
    ep2_ufo_cow_done = SaveSafe.to_int(data.get("ep2_ufo_cow_done", 0), 0) != 0
    ep2_dead_horses = []
    var dead_raw: Variant = data.get("ep2_dead_horses", [])
    if dead_raw is Array:
        for key in dead_raw:
            var k: String = SaveSafe.to_str(key).strip_edges()
            if k.length() <= 48 and (k.begins_with("town:") or k.begins_with("yard:")) and k not in ep2_dead_horses and ep2_dead_horses.size() < 64:
                ep2_dead_horses.append(k)
    has_region_map = SaveSafe.to_int(data.get("has_region_map", 0), 0) != 0
    map_active_destination = SaveSafe.to_str(data.get("map_active_destination", ""))
    if map_active_destination not in ["", "auction", "logans_lake"]: map_active_destination = ""
    dude_credit_btc = clampi(SaveSafe.to_int(data.get("dude_credit_btc", 0), 0), 0, 1000000)
    runner_btc_credited = 0
    chill_buds_changed.emit(chill_buds)

## Bank $SMOKE tokens earned in Blaze Rush runs.
func add_smoke(amount: int) -> void:
    if amount <= 0:
        return
    smoke_collected += amount
    smoke_changed.emit(smoke_collected)

func take_damage(amount: int) -> void:
    if current_power_up == "diamond":
        deactivate_power_up()
        return
    player_health -= amount
    if player_health < 0:
        player_health = 0
    health_changed.emit(player_health)
    if player_health <= 0:
        GoldMineSystem.on_player_death()
        player_died.emit()
        StateMachine.change_state(StateMachine.State.GAME_OVER)

func heal(amount: int) -> void:
    player_health = min(player_health + amount, max_health)
    health_changed.emit(player_health)

## Spend a life (pit fall). Returns true if that was the LAST life (game over).
## On a surviving loss, health refills so the checkpoint respawn is fair.
func lose_life() -> bool:
    lives -= 1
    if lives < 0:
        lives = 0
    lives_changed.emit(lives)
    if lives <= 0:
        GoldMineSystem.on_player_death()
        player_died.emit()
        full_wipe_restart()
        return true
    player_health = max_health
    health_changed.emit(player_health)
    return false

## FULL WIPE on running out of lives.
##
## Founder: "Lil Blunt should not be limited to 3 lives" AND, when they do run
## out, the run must RESTART rather than dead-end on a Game Over screen.
##
## "Wipe" means the progress earned during the failed run is genuinely
## discarded — the crucial part being the CHECKPOINTS. Refilling lives while
## leaving a mid-level checkpoint standing would drop the player straight back
## at the point they kept dying at, with a full life bar and no way to start
## the stage over: a restart in name only, and a softer loop than the founder
## asked for. The level is reloaded from its own start.
##
## Deliberately NOT a route to the menu: the whole point is that the player
## keeps playing.
## Pure run-state refill: restore lives + health and clear any active power-up,
## then persist. Deliberately does NOT clear checkpoints and does NOT load a
## scene — the CALLER owns the transition.
##
## This exists because player.gd's full-wipe path (_respawn_or_game_over, when
## lives hit 0) called `GameManager.refill_run()` — a function that never
## existed. On EVERY genuine out-of-lives wipe that line threw
## "Invalid call. Nonexistent function 'refill_run'", aborting the rest of
## _respawn_or_game_over so its own fade + SceneRouter.load_scene never ran: the
## run neither refilled nor restarted. Isolated boss/headless tests never
## exercised the real death path, so it stayed invisible until a real-level
## chase sim drove the player out of lives (dual_real_level_boss_chase_test).
## player.gd clears the checkpoint and drives its own fade+load around this
## call, so refilling here must stay load-free or the two loads race.
func refill_run() -> void:
    lives = max_lives
    lives_changed.emit(lives)
    player_health = max_health
    health_changed.emit(player_health)
    current_power_up = ""
    power_up_timer = 0.0
    big_axe_timer = 0.0
    power_up_changed.emit("", 0.0)
    save_session()

func full_wipe_restart() -> void:
    level_checkpoints.clear()
    # A full wipe is a brand-new attempt: the Blaze portal and secret door on
    # this level become available again (see reopen_side_entrances).
    reopen_side_entrances(current_level)
    # Shared refill (lives/health/power-up/save) — ONE implementation, so the
    # wipe path and player.gd's out-of-lives path can never drift apart.
    refill_run()
    # SceneRouter owns transitions; reload the level the player is on.
    SceneRouter.load_scene(level_scene(current_level), SceneRouter.Transition.FADE)

## BOSS CONTACT = BACK TO THE START OF THE LEVEL (founder's new stakes rule):
## "In level one when Lil Blunt is touched by the tax auditor he gets hurt,
##  but then the tax auditor dies. Lil Blunt is supposed to return to the
##  beginning if the tax auditor touches him. The same is true for ALL the
##  bosses REGARDLESS of his lives. This raises the stakes."
##
## So this is deliberately NOT a life loss and NOT ordinary damage — touching a
## boss costs the whole run of that level. The checkpoint for the level is
## cleared first, otherwise LevelBase would respawn him at the mid-level
## checkpoint and "return to the beginning" would quietly mean "return to
## wherever he last was", which is the softer outcome the rule exists to remove.
##
## Guarded because several bosses can land contact on the same frame as a
## projectile or a second hitbox, and two concurrent scene loads would race.
var _boss_restart_pending: bool = false

func boss_contact_restart() -> void:
    if _boss_restart_pending:
        return
    _boss_restart_pending = true
    # THIS IS A DEATH, NOT A SETBACK.
    #
    # Founder, repeatedly: "the moment he touches Lil Blunt the stage needs to
    # restart as Lil Blunt has DIED and the player has LOST ALL OF THEIR
    # POINTS." My previous version reloaded the level but carried the score,
    # coins, rings and SMOKE straight through — so a boss touch cost the
    # player nothing but a walk back, which is exactly the missing stakes he
    # kept reporting. Everything earned in the run is now forfeit.
    #
    # titanx_collected is DELIBERATELY absent from this list, exactly like
    # GoldMineSystem's gold/diamonds/wBTC/XAUT (also untouched here) — those
    # are protocol token holdings, not run currency, and a boss touch does
    # not liquidate a player's tokens any more than it liquidates their
    # DIAMONDS or GOLD.
    total_score = 0
    score_changed.emit(total_score)
    coins_collected = 0
    coins_changed.emit(coins_collected)
    ethereum_rings_collected = 0
    rings_changed.emit(ethereum_rings_collected)
    smoke_collected = 0
    smoke_changed.emit(smoke_collected)
    ComboSystem.break_combo()
    level_checkpoints.erase(current_level)
    # Boss contact is a death, so it is a fresh attempt too.
    reopen_side_entrances(current_level)
    player_health = max_health
    health_changed.emit(player_health)
    current_power_up = ""
    power_up_timer = 0.0
    power_up_changed.emit("", 0.0)
    big_axe_timer = 0.0
    last_damage_source = "boss_contact"
    # Read as a death: the same signal + audio any other fatal hit raises, so
    # HUD/analytics/VO all treat it identically.
    player_died.emit()
    AudioManager.play_sfx("damage")
    AudioManager.play_bark("vo_death", 0.0)
    save_session()
    SceneRouter.load_scene(level_scene(current_level), SceneRouter.Transition.FADE)
    # Cleared on the next level's _ready via reset_boss_restart_flag(); a bare
    # timer here would fire on a freed tree if the load is slow.
    get_tree().create_timer(3.0, true, false, true).timeout.connect(
        reset_boss_restart_flag)

func reset_boss_restart_flag() -> void:
    _boss_restart_pending = false

## ONE-SHOT SIDE ENTRANCES (founder, verbatim):
## "a player should only be able to enter once and once entered in that
##  particular stage they shouldn't be able to enter again as it interferes
##  with the gameplay when the player is running away from the tax collector
##  and entering the Smoke Lounge by accident. Therefore remove the big
##  diamond of the smoke lounge once someone exits."
##
## Keyed by level index. This MUST live here rather than on the portal node:
## the portals already had a `_used` bool, but it is per-INSTANCE, and coming
## back from the Lounge reloads the level and builds a brand-new portal with
## `_used` false again. That is precisely how he kept falling back in while
## fleeing the Tax Collector.
var secret_door_used: Dictionary = {}   # level_index -> true
var blaze_portal_used: Dictionary = {}  # level_index -> true
var vault_door_used: Dictionary = {}    # level_index -> true (Diamond Vault / Fort Knox)

func mark_side_entrance_used(kind: String, level: int) -> void:
    if kind == "secret":
        secret_door_used[level] = true
    elif kind == "vault":
        vault_door_used[level] = true
    else:
        blaze_portal_used[level] = true
    save_session()

func is_side_entrance_used(kind: String, level: int) -> bool:
    if kind == "secret":
        return bool(secret_door_used.get(level, false))
    elif kind == "vault":
        return bool(vault_door_used.get(level, false))
    return bool(blaze_portal_used.get(level, false))

## Reopen a level's side entrances (Blaze portal + secret door) for a FRESH
## ATTEMPT at that level.
##
## Founder: "player collects first diamond, then the game/section resets, but
## the diamond stays already claimed... claim state must not persist across a
## Blaze run restart."
##
## `blaze_portal_used` / `secret_door_used` were written by
## mark_side_entrance_used() and then cleared NOWHERE in the entire codebase —
## not on death, not on a full wipe, not even in reset_progress(). So the first
## time a player took the Blaze entrance on a level it was consumed for good:
## every later restart of that level rebuilt the portal, found the flag still
## true, and queue_free()d it on the spot.
##
## The once-per-visit rule still holds — this does NOT let the portal be
## re-entered inside a single attempt, which is what stopped the founder
## falling back in while fleeing the Tax Collector. It only says that dying and
## restarting the level is a NEW attempt, so the entrance is available again.
func reopen_side_entrances(level: int) -> void:
    secret_door_used.erase(level)
    blaze_portal_used.erase(level)
    vault_door_used.erase(level)

## Grant an extra life. No upper cap — the owner wants unlimited lives.
func add_life(amount: int = 1) -> void:
    if amount <= 0:
        return
    lives += amount
    lives_changed.emit(lives)

## Blaze/Purple own an exclusive music override; token guards its release
## against stale expiry (brief correction A).
var _blaze_music_token: int = -1

## INDEPENDENT TIMER FOR THE BIG-AXE WEAPON MODIFIER.
##
## Founder: "when Lil Blunt colllects it it doesnt let him throw the huge axe,
## its just the same sized axe as before."
##
## `current_power_up` is a SINGLE SLOT — activate_power_up overwrites it every
## time. The big axe is a WEAPON modifier, not a body state, but it was sharing
## that one slot with blaze / big / diamond / pickaxe / torch / bong / purple.
## So picking up literally any other power-up after the axe — a mushroom, a
## weed leaf, a shard — silently reverted the throw to a normal axe, which in a
## stage as pickup-dense as the Gold Rush happens within seconds. The axe kept
## its own 25s duration in name only.
##
## Tracked separately so the two cannot clobber each other. current_power_up is
## still set as well, so the HUD's power-up bar behaves exactly as before.
var big_axe_timer: float = 0.0

func activate_power_up(type: String, duration: float) -> void:
    if type == "bigaxe":
        big_axe_timer = duration
    current_power_up = type
    power_up_timer = duration
    power_up_changed.emit(type, duration)
    # Blaze / Purple Weed (the weed-leaf family) DELIBERATELY does not touch the
    # music. A previous session made these pickups push a music override
    # ("fresh_boost.ogg"), which re-broke a fix the founder had already asked
    # for and signed off: "You corrected the music from not changing when Lil
    # Blunt takes the weed leaf and now there's fucking music changes."
    # The level track keeps playing straight through the pickup. Do not
    # reintroduce a push_music_override here — the celebration below is what
    # sells the pickup, not a track swap.
    if type == "blaze" or type == "purple":
        _celebrate_blaze()
    else:
        AudioManager.play_sfx("powerup")
    # Analytics (task #23): which power-ups actually get used feeds the
    # founder digest + future tuning. Fire-and-forget, no-op offline.
    Web3Bridge.report_metric("powerup_used", {"type": type})

## Founder: "We need a really eccentric celebration from Lil Blunt for taking
## this leaf and a unique sound that is stoner based."
##
## Audio half lives here so it fires no matter which scene the leaf sits in;
## the visual half (spin + smoke burst + shout) is player-side, driven off the
## power_up_changed signal already emitted above. Deliberately NO music change.
func _celebrate_blaze() -> void:
    # Unique stoner-based pickup sound — a bong-rip/exhale swell, distinct from
    # the generic "powerup" chime every other pickup uses.
    AudioManager.play_sfx("blaze_leaf")
    # Lil Blunt shouts about it. 0.0 cooldown: this is a rare, deliberate beat,
    # it must never be swallowed by an unrelated bark's cooldown window.
    AudioManager.play_bark("vo_blaze_hype", 0.0)
    ScreenShake.shake(0.25, 4.0)
    blaze_celebration.emit()

func deactivate_power_up() -> void:
    # Release the Blaze music override (token-guarded — stale releases no-op,
    # so a scene change or second pickup can't restore an old track).
    if _blaze_music_token != -1:
        AudioManager.release_music_override(_blaze_music_token)
        _blaze_music_token = -1
    current_power_up = ""
    big_axe_timer = 0.0
    power_up_timer = 0.0
    power_up_changed.emit("", 0.0)

func has_power_up(type: String) -> bool:
    # The big axe survives other pickups — see big_axe_timer.
    if type == "bigaxe":
        return big_axe_timer > 0.0
    return current_power_up == type

func _process(delta: float) -> void:
    # This autoload is PROCESS_MODE_ALWAYS (it must keep the session alive across
    # scene changes), so it kept ticking through the pause menu and drained Blaze /
    # the Diamond shield / the big axe while the player was reading the menu.
    if get_tree().paused:
        return
    if power_up_timer > 0:
        power_up_timer -= delta
        if power_up_timer <= 0:
            deactivate_power_up()
    # Ticks on its own clock so another pickup cannot cut the axe short.
    if big_axe_timer > 0.0:
        big_axe_timer = maxf(0.0, big_axe_timer - delta)

func reset_level() -> void:
    player_health = max_health
    _clear_blaze_music_override()
    current_power_up = ""
    power_up_timer = 0.0
    big_axe_timer = 0.0
    # The HUD in the incoming level _ready()s BEFORE the player spawns and
    # reads these values — without this emit it keeps showing the previous
    # level's damaged heart count until the next hit.
    health_changed.emit(player_health)

func reset_session() -> void:
    _resume_requested = false
    pending_episode2_resume = {}
    _stage_checkpoint = {}
    _ep1_cp_ledger = {}
    _forget_since_checkpoint()
    personal_armory = {}
    player_health = max_health
    lives = max_lives
    lives_changed.emit(lives)
    _clear_blaze_music_override()
    current_power_up = ""
    power_up_timer = 0.0
    big_axe_timer = 0.0
    health_changed.emit(player_health)
    total_score = 0
    coins_collected = 0
    ethereum_rings_collected = 0
    smoke_collected = 0
    smoke_changed.emit(0)
    titanx_collected = 0
    titanx_changed.emit(0)
    token_purse = {"eth": 0, "btc": 0, "sol": 0}
    town_standing = "warm"
    town_debt_btc = 0
    town_standing_changed.emit(town_standing)
    town_debt_changed.emit(0)
    runner_btc_credited = 0
    bear_tally.clear()
    bears_wounded = 0
    chill_buds = 0
    dude_free_bud_claimed = false
    chill_buds_unlocked = false
    ep2_stampede_done = false
    ep2_ufo_cow_done = false
    ep2_dead_horses = []
    dude_credit_btc = 0
    has_region_map = false
    map_active_destination = ""
    chill_buds_changed.emit(0)
    blaze_rush_completed.clear()
    secret_door_used.clear()
    blaze_portal_used.clear()
    vault_door_used.clear()
    dash_return = {}
    side_return = {}
    level_checkpoints.clear()
    GoldMineSystem.reset_session()

## Release a Blaze override if one is live (level reset / new session). The
## AudioManager token guard makes a double-release harmless.
func _clear_blaze_music_override() -> void:
    if _blaze_music_token != -1:
        AudioManager.release_music_override(_blaze_music_token)
        _blaze_music_token = -1

func save_checkpoint(level: int, checkpoint_id: int, pos: Vector2) -> void:
    level_checkpoints[level] = {"id": checkpoint_id, "pos": pos}
    capture_stage_checkpoint()
    _ep1_cp_ledger = checkpoint_ledger()
    _ep1_cp_ledger["level"] = level
    _forget_since_checkpoint()

## ---- Episode 1 checkpoint rollback (founder 2026-11-29; skill checkpoint-rollback) --------------------------------
## Respawning AT a checkpoint puts the ledger back as it was there (score, coins, rings, SMOKE, BTC/ETH/SOL) and puts back
## every coin and ring collected since, so nothing is lost for good: the level is not reloaded on a respawn, the pickups
## were freed, so each one leaves a copy here when it is collected after a checkpoint. A respawn near the death spot (no
## checkpoint yet) rewinds nothing. Protocol pickups (GOLD, DIAMONDS, WBTC) never come back and are never taken back.
var _ep1_cp_ledger: Dictionary = {}
var _ep1_since_cp: Array = []   # [WeakRef parent, Node copy] per pickup collected since the checkpoint

## A pickup calls this as it is collected (before its exit tween changes it).
func note_pickup(pickup: Node) -> void:
    if pickup == null or pickup.get_parent() == null or not level_checkpoints.has(current_level):
        return
    var copy: Node = pickup.duplicate()
    _ep1_since_cp.append([weakref(pickup.get_parent()), copy])

## Back to the checkpoint: restore the ledger and put the pickups back. Returns how many pickups came back.
func rollback_to_checkpoint() -> int:
    if _ep1_cp_ledger.is_empty() or int(_ep1_cp_ledger.get("level", -1)) != current_level:
        _forget_since_checkpoint()
        return 0
    restore_checkpoint_ledger(_ep1_cp_ledger)
    var back: int = 0
    for entry in _ep1_since_cp:
        var parent: Node = (entry[0] as WeakRef).get_ref()
        var copy: Node = entry[1]
        if parent != null and is_instance_valid(parent) and is_instance_valid(copy):
            parent.add_child(copy)
            back += 1
        elif is_instance_valid(copy):
            copy.free()
    _ep1_since_cp.clear()
    return back

func _forget_since_checkpoint() -> void:
    for entry in _ep1_since_cp:
        if is_instance_valid(entry[1]):
            (entry[1] as Node).free()
    _ep1_since_cp.clear()

func get_checkpoint(level: int) -> Vector2:
    if level in level_checkpoints:
        return level_checkpoints[level].pos
    return Vector2.ZERO

## Forget `level`'s mid-level checkpoint so its next load starts at the level's
## own spawn marker.
##
## THIS DID NOT EXIST, and player.gd called it anyway. The full-life-wipe path
## (`_respawn_or_game_over`, lives == 0) is supposed to restart the CURRENT
## level from its START — the founder's rule — and it opens by clearing the
## checkpoint so `_spawn_player` falls back to the spawn marker. Instead the
## call threw "Invalid call. Nonexistent function 'clear_checkpoint'", which
## ABORTS the rest of that function: the health/lives refill never ran and the
## `SceneRouter.load_scene` on the next line never ran either. A full wipe
## therefore left the game sitting in GAME_OVER with no reload at all.
##
## Nothing caught it because a GDScript call to a missing method is a runtime
## error, not a compile error — the script battery loads this file happily.
func clear_checkpoint(level: int) -> void:
    level_checkpoints.erase(level)
    _ep1_cp_ledger = {}
    _forget_since_checkpoint()

var personal_armory: Dictionary = {}
## Ambient town memory only; never grants progress or access to Episode 2.
var town_people_state: Dictionary = {}

func session_data() -> Dictionary:
    return {
        "total_score": total_score,
        "coins": coins_collected,
        "rings": ethereum_rings_collected,
        "smoke": smoke_collected,
        "titanx": titanx_collected,
        "token_purse": token_purse,
        "town_standing": town_standing,
        "town_debt_btc": town_debt_btc,
        "bear_tally": bear_tally,
        "bears_wounded": bears_wounded,
        "chill_buds": chill_buds,
        "dude_free_bud_claimed": dude_free_bud_claimed,
        "chill_buds_unlocked": chill_buds_unlocked,
        "ep2_stampede_done": ep2_stampede_done,
        "ep2_ufo_cow_done": ep2_ufo_cow_done,
        "ep2_dead_horses": ep2_dead_horses.duplicate(),
        "dude_credit_btc": dude_credit_btc,
        "has_region_map": has_region_map,
        "map_active_destination": map_active_destination,
        "blaze_rush": _serialize_blaze_completions(),
        "health": player_health,
        "max_health": max_health,
        "lives": lives,
        "current_level": current_level,
        "highest_unlocked_level": highest_unlocked_level,
        "checkpoints": _serialize_checkpoints(),
        "goldmine": GoldMineSystem.get_save_data(),
        # v3.0 structured state. crypto_state is intentionally absent — prices
        # and balances are a live cache, never persisted (see its declaration).
        "progression_state": progression_state,
        "wallet_address": wallet_address,
        "personal_armory": personal_armory,
        "town_people_state": town_people_state,
    }
func save_session() -> bool:
    var data: Dictionary = session_data()
    data["manual_resume"] = manual_resume
    return write_session(data)

func write_session(data: Dictionary, path: String = SAVE_PATH) -> bool:
    var temporary: String = path + ".tmp"
    var f := FileAccess.open(temporary, FileAccess.WRITE)
    if f == null: return false
    f.store_string(JSON.stringify(data))
    f.flush()
    var result: Error = f.get_error()
    f.close()
    if result != OK: return false
    return DirAccess.rename_absolute(temporary, path) == OK

func load_session() -> bool:
    var data: Dictionary = {}
    var valid_file: bool = false
    if FileAccess.file_exists(SAVE_PATH):
        var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
        if f != null:
            var parsed: Variant = JSON.parse_string(f.get_as_text())
            if parsed is Dictionary:
                data = parsed
                valid_file = true
            f.close()
    var browser_record: Dictionary = _browser_checkpoint()
    manual_resume = browser_record if not browser_record.is_empty() else SaveSafe.to_dict(data.get("manual_resume", {}))
    if not valid_resume(manual_resume): manual_resume = {}
    if not valid_file and manual_resume.is_empty(): return false
    _resume_requested = not manual_resume.is_empty()
    if _resume_requested: data = manual_resume.state.duplicate(true)
    restore_session_data(data)
    # Keep the existing, founder-locked menu's file-presence check working even
    # when a browser restored the explicit record before its rolling IDB cache.
    if not browser_record.is_empty() and not FileAccess.file_exists(SAVE_PATH): save_session()
    return true

func restore_session_data(data: Dictionary) -> void:
    # Clamp everything from disk: user://save.json is player-editable, and
    # unclamped values (9999 health, level 42) corrupt the session state.
    # max_health loads FIRST so the health clamp uses the loaded ceiling
    # (the old order clamped against the previous session's value).
    total_score = maxi(0, SaveSafe.to_int(data.get("total_score", 0), 0))
    coins_collected = maxi(0, SaveSafe.to_int(data.get("coins", 0), 0))
    ethereum_rings_collected = maxi(0, SaveSafe.to_int(data.get("rings", 0), 0))
    smoke_collected = maxi(0, SaveSafe.to_int(data.get("smoke", 0), 0))
    titanx_collected = maxi(0, SaveSafe.to_int(data.get("titanx", 0), 0))
    _load_purse(data)
    town_standing = SaveSafe.to_str(data.get("town_standing", "warm"))
    if town_standing not in ["warm", "cold"]:
        town_standing = "warm"
    town_debt_btc = maxi(0, SaveSafe.to_int(data.get("town_debt_btc", 0), 0))
    town_standing_changed.emit(town_standing)
    town_debt_changed.emit(town_debt_btc)
    _load_ledger(data)
    _deserialize_blaze_completions(SaveSafe.to_dict(data.get("blaze_rush", {})))
    max_health = clampi(SaveSafe.to_int(data.get("max_health", 3), 3), 1, 10)
    player_health = clampi(SaveSafe.to_int(data.get("health", max_health), max_health), 1, max_health)
    # Lives persist; no upper cap — add_life() is uncapped, so saves may
    # carry more lives than max_lives.
    lives = maxi(0, SaveSafe.to_int(data.get("lives", max_lives), max_lives))
    lives_changed.emit(lives)
    current_level = clampi(SaveSafe.to_int(data.get("current_level", 1), 1), 1, 3)
    highest_unlocked_level = clampi(SaveSafe.to_int(data.get("highest_unlocked_level", 1), 1), 1, LEVEL_SEQUENCE.size())
    var armory := Ep2ArmoryState.new()
    armory.restore(SaveSafe.to_dict(data.get("personal_armory", {})), highest_unlocked_level >= 3 or current_level >= 3)
    personal_armory = armory.snapshot()
    town_people_state = SaveSafe.to_dict(data.get("town_people_state", {}))
    # Full semantic validation is performed against the loaded town's geometry/roster.
    if JSON.stringify(town_people_state).length() > 65536:
        town_people_state = {}
    _deserialize_checkpoints(SaveSafe.to_dict(data.get("checkpoints", {})))
    if data.has("goldmine"):
        GoldMineSystem.load_save_data(SaveSafe.to_dict(data.get("goldmine", {})))
    _deserialize_progression(data.get("progression_state", {}))
    wallet_address = SaveSafe.to_str(data.get("wallet_address", ""))

## Merge saved progression over the defaults, key by key.
##
## BACKWARD COMPATIBILITY: a v1.0 save has no "progression_state" key at all,
## so this receives {} and every field keeps its default — the save still
## loads and the player keeps score, level, lives and checkpoints. Merging
## key-by-key (rather than assigning the dictionary wholesale) also means a
## save written by a NEWER build with extra keys degrades safely instead of
## replacing our dictionary with a foreign shape.
func _deserialize_progression(raw: Variant) -> void:
    if typeof(raw) != TYPE_DICTIONARY:
        return
    var data: Dictionary = raw

    var completed: Array = []
    for v in _as_array(data.get("levels_completed", [])):
        var idx: int = SaveSafe.to_int(v)
        # Clamp to the real campaign: a hand-edited save must not inject
        # level 99 and trick the unlock logic into thinking it's finished.
        if idx >= 1 and idx <= LEVEL_SEQUENCE.size() and not idx in completed:
            completed.append(idx)
    completed.sort()
    progression_state["levels_completed"] = completed

    var bosses: Array = []
    for v in _as_array(data.get("bosses_defeated", [])):
        var boss_id: String = SaveSafe.to_str(v)
        if boss_id != "" and not boss_id in bosses:
            bosses.append(boss_id)
    progression_state["bosses_defeated"] = bosses

    progression_state["shooter_unlocked"] = bool(data.get("shooter_unlocked", false))
    progression_state["space_unlocked"] = bool(data.get("space_unlocked", false))
    progression_state["total_play_time"] = maxf(
        SaveSafe.to_float(data.get("total_play_time", 0.0)), 0.0)

    # Self-heal for v1.0 saves: they have no levels_completed but they DO have
    # highest_unlocked_level. Reconstruct the history from it so a long-time
    # player isn't told they've completed nothing.
    if completed.is_empty() and highest_unlocked_level > 1:
        for i in range(1, highest_unlocked_level):
            progression_state["levels_completed"].append(i)

func _as_array(v: Variant) -> Array:
    return v if typeof(v) == TYPE_ARRAY else []

func _serialize_checkpoints() -> Dictionary:
    var out: Dictionary = {}
    for level in level_checkpoints.keys():
        var cp: Dictionary = level_checkpoints[level]
        out[str(level)] = {
            "id": cp.id,
            "x": cp.pos.x,
            "y": cp.pos.y,
        }
    return out

func _serialize_blaze_completions() -> Dictionary:
    var out: Dictionary = {}
    for level in blaze_rush_completed.keys():
        out[str(level)] = bool(blaze_rush_completed[level])
    return out

func _deserialize_blaze_completions(raw: Dictionary) -> void:
    blaze_rush_completed.clear()
    for k in raw.keys():
        blaze_rush_completed[SaveSafe.to_int(k)] = bool(raw[k])

func _deserialize_checkpoints(raw: Dictionary) -> void:
    level_checkpoints.clear()
    for k in raw.keys():
        var entry: Dictionary = SaveSafe.to_dict(raw[k])
        level_checkpoints[SaveSafe.to_int(k)] = {
            "id": SaveSafe.to_int(entry.get("id", 0)),
            "pos": Vector2(SaveSafe.to_float(entry.get("x", 0.0)), SaveSafe.to_float(entry.get("y", 0.0))),
        }

# ---- Offline mode (task: offline-mode skill, Video-Game Layer) -------------
# The game adapts to network state without breaking: a banner appears when the
# backend is unreachable, disappears on silent reconnect+sync (Web3Bridge owns
# probing, queueing, and cache; this owns the player-facing flag + banner).

## Global flag other systems may consult (oracle panel, menu wallet button).
var offline_mode: bool = false
var _offline_banner: CanvasLayer

func _enter_tree() -> void:
    # Deferred: Web3Bridge loads after GameManager in autoload order.
    call_deferred("_wire_offline_mode")

func _wire_offline_mode() -> void:
    if not has_node("/root/Web3Bridge"):
        return
    Web3Bridge.connectivity_changed.connect(_on_connectivity_changed)

func _on_connectivity_changed(online: bool) -> void:
    offline_mode = not online
    if offline_mode:
        _show_offline_banner()
    else:
        _hide_offline_banner()

func _show_offline_banner() -> void:
    if _offline_banner != null and is_instance_valid(_offline_banner):
        return
    _offline_banner = CanvasLayer.new()
    _offline_banner.layer = 99
    var lbl := Label.new()
    lbl.name = "Banner"
    lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
    lbl.text = "OFFLINE MODE — scores saved locally, will sync when reconnected"
    lbl.add_theme_font_size_override("font_size", 14)
    lbl.modulate = Color(1.0, 0.85, 0.5, 0.95)
    lbl.position = Vector2(12, 6)
    var bg := ColorRect.new()
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bg.color = Color(0.1, 0.08, 0.02, 0.75)
    bg.size = Vector2(520, 26)
    bg.position = Vector2(6, 4)
    _offline_banner.add_child(bg)
    _offline_banner.add_child(lbl)
    get_tree().root.add_child.call_deferred(_offline_banner)

func _hide_offline_banner() -> void:
    if _offline_banner != null and is_instance_valid(_offline_banner):
        _offline_banner.queue_free()
    _offline_banner = null

# ---- Shareable taglines (content engine feeds this list weekly) ------------
# Rotated into snapshot-moment X shares. PRIMARY source: the 50-seed
# res://src/autoload/share_taglines.json (Kimi K3, human-reviewed, packed into
# the export). The const below is the guaranteed fallback if the JSON is
# missing/corrupt. Weekly refreshes: content_engine/score_card_taglines.js.

var _loaded_taglines: Array = []

func _load_share_taglines() -> void:
    const PATH := "res://src/autoload/share_taglines.json"
    if not FileAccess.file_exists(PATH):
        return
    var f := FileAccess.open(PATH, FileAccess.READ)
    if f == null:
        return
    var parsed: Variant = JSON.parse_string(f.get_as_text())
    if typeof(parsed) == TYPE_DICTIONARY:
        var arr: Variant = (parsed as Dictionary).get("taglines", [])
        if typeof(arr) == TYPE_ARRAY and (arr as Array).size() >= 5:
            _loaded_taglines = arr

const SHARE_TAGLINES: Array[String] = [
    "Diamond hands, cloud feet.",
    "HODL my bong, I'm going in.",
    "Gas fees can't tax a double-jump.",
    "Bear market? My vibes are up only.",
    "Chill is the ultimate utility.",
    "Rug pulls fear the double-jump.",
    "Proof of Chill > Proof of Work.",
    "Staked, baked, and never shaked.",
    "My portfolio dips, Lil Blunt don't.",
    "Smoke Realm: where floors are lava, not prices.",
]

func random_tagline() -> String:
    if _loaded_taglines.is_empty():
        _load_share_taglines()
    if not _loaded_taglines.is_empty():
        return str(_loaded_taglines[randi() % _loaded_taglines.size()])
    return SHARE_TAGLINES[randi() % SHARE_TAGLINES.size()]
