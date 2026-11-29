extends Node
## Founder "New Fixes" 2026-11-29, session A (docs/founder-feedback/2026-11-29_new_fixes.md). Each section names its item.
## Run: godot --headless res://tests/ep2_new_fixes_1129_test.tscn
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("[PASS] " if ok else "[FAIL] ", label)


func _ready() -> void:
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(town)
	town.setup(0, [], 0)
	await get_tree().process_frame
	test_rich_trade_lines_once_per_visit_and_session(town)
	test_verb_prompt_clears_on_beat_change(town)
	town.queue_free()
	await get_tree().process_frame
	print("EP2_NEW_FIXES_1129: %d checks, %d failed" % [checks, failures])
	get_tree().quit(failures)


## A4: Rich says one line per counter visit, "It never comes cheap" (town_trade_06) at most once per town session, and a
## reaction that cannot be spoken within LINE_TTL is dropped (it used to wait out the Gatling intro and play afterwards).
func test_rich_trade_lines_once_per_visit_and_session(town: GoldTownChamber) -> void:
	var audio: Ep2TownSoundscape = town._town_audio
	check("A4 town soundscape built", audio != null)
	if audio == null:
		return
	audio._queued.clear()
	audio._queued_at.clear()
	# visit 1: two boxes of lead and a box of buckshot -> one line, as the counter closes
	town._shop_open = true
	town._shop_bought = false
	town._visit_reaction = ""
	town._note("rifle_ammo", true)
	town._note("revolver_ammo", true)
	town._note("shotgun_ammo", true)
	check("A4 nothing is said while the counter is open", audio._queued.is_empty())
	town._close_shop()
	check("A4 one reaction per visit: never comes cheap", audio._queued == ["town_trade_06"])
	audio.take_line()
	# visit 2: more lead -> Rich does not say it again
	town._shop_open = true
	town._shop_bought = false
	town._visit_reaction = ""
	town._note("rifle_ammo", true)
	town._close_shop()
	check("A4 never comes cheap is not repeated on a later visit", not audio._queued.has("town_trade_06"))
	# a gun outranks lead within a visit
	audio._queued.clear()
	audio._queued_at.clear()
	audio._said.clear()
	town._shop_open = true
	town._shop_bought = false
	town._visit_reaction = ""
	town._note("rifle_ammo", true)
	town._note(Ep2ArmoryState.SHOT, true)
	town._close_shop()
	check("A4 a gun bought in the same visit gives the gun line, not both", audio._queued == ["town_trade_04"])
	# a reaction that waits past LINE_TTL (the Gatling intro, a show) is dropped, not replayed afterwards
	audio.step(Ep2TownSoundscape.LINE_TTL + 0.5, town._people, Vector3.ZERO, true, false)
	check("A4 a stale reaction is dropped after LINE_TTL", not audio.has_queued())
	audio.queue_line("town_trade_09")
	audio.queue_line("town_trade_09")
	check("A4 the same line is never queued twice", audio._queued.count("town_trade_09") == 1)


## A10: a verb prompt belongs to the beat that showed it ("Take the crank [E]" stayed on screen after the Armory, image13).
func test_verb_prompt_clears_on_beat_change(town: GoldTownChamber) -> void:
	var hud: Ep2FpsHud = town._hud
	check("A10 HUD built", hud != null and hud._search != null)
	if hud == null or hud._search == null:
		return
	hud.set_search_prompt("Take the crank [E]")
	town._advance_to(town._beat)
	check("A10 a beat change clears the previous beat's verb prompt", hud._search.text == "")
