class_name Ep2Playtest
extends RefCounted

const PRESET := "dude"
const AUCTION := "auction"
const RIDGE := "day88_ridge"
const PRESETS := {
	PRESET: ["gold_town", {"playtest": PRESET}],
	AUCTION: ["logans_lake", {"after_day88": true}],
	RIDGE: ["river_cover", {}],
}
const BTC_FLOOR := 64
const ARROWS := 999

## Set by `warp`; read once by the Episode 2 boot.
static var preset: String = ""


## The preset this Episode 2 boot asked for ("" in normal play), consumed: a retry, Quit + Continue or a later entry in the same page is
## a normal run. Refreshing the ?playtest=dude page warps again (DebugOverlay reads the query once per page load).
static func take() -> String:
	var asked: String = preset
	preset = ""
	return asked


## ?playtest=<name> at boot, or the DebugOverlay's keys / preset row: ask for the preset and (re)enter Episode 2. An unknown name is
## ignored (the game starts normally).
static func warp(name: String = PRESET) -> void:
	if not PRESETS.has(name):
		return
	preset = name
	SceneRouter.load_scene(GameManager.EPISODE2_SCENE, SceneRouter.Transition.FADE)


## The room a preset opens in, and the handoff it is given.
static func room(name: String) -> String:
	return str(PRESETS.get(name, PRESETS[PRESET])[0])


static func handoff(name: String) -> Dictionary:
	return (PRESETS.get(name, PRESETS[PRESET])[1] as Dictionary).duplicate()


## Every gun owned, loaded, 2000 in reserve; the Shipment and the Sharps bought; a sound horse; nothing held by the Sheriff. Every preset
## opens before the auction, so Renegade still has his coat.
static func grant(armory: Ep2ArmoryState, name: String = PRESET) -> void:
	var data: Dictionary = armory.snapshot()
	for id in Ep2ArmoryState.IDS:
		data.weapons[id] = {"owned": true, "loaded": 999, "reserve": Ep2ArmoryState.RESERVE_CAP, "locked": false,
			"reload_locked": false, "training_complete": true}
	data.merge({"arrows": ARROWS, "sniper": true, "sniper_rounds": Ep2ArmoryState.RESERVE_CAP, "river_gear": true,
		"horse_wounds": 0, "confiscated": false, "gold_coat": false, "partners_joined": false, "held": [], "equipped": Ep2ArmoryState.WIN}, true)
	data["day88_outflow_started"] = name in [RIDGE, AUCTION]
	armory.restore(data)
	GameManager.purse_add("btc", BTC_FLOOR - GameManager.purse_balance("btc"))
	GameManager.has_region_map = true
	print("[PLAYTEST] %s: %d guns, reserve %d, %d BTC" % [name, Ep2ArmoryState.IDS.size(), Ep2ArmoryState.RESERVE_CAP, GameManager.purse_balance("btc")])


## The town's handoff for the preset (GoldTownChamber opens on its STABLES beat, standing at Dude's). No town class is named here:
## DebugOverlay (an autoload) loads this script at boot, and the town must not load with the title screen.
static func town_handoff() -> Dictionary:
	return handoff(PRESET)
