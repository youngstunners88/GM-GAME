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
	await test_quad_death_rolls_back_music_purse_and_blood()
	await test_ep1_checkpoint_respawn_takes_back_earnings_and_returns_pickups()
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


## A1 + A2 (Episode 2): dying on Inferno's quad brings the wood's song back (not Deep Mining 3), takes back the BTC and the bear
## tally earned since the mine exit, and leaves no blood pool; with a Chill Bud in Tabs the bud is used instead of dying.
func test_quad_death_rolls_back_music_purse_and_blood() -> void:
	# Arrange: the mine exit (the checkpoint) with 2 BTC, then a bear down and the chase song on
	GameManager.token_purse = {"eth": 0, "btc": 2, "sol": 0}
	GameManager.bear_tally = {}
	GameManager.chill_buds = 0
	var woods: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(woods)
	var st := Ep2ArmoryState.new()
	st.acquire(Ep2ArmoryState.WIN)
	woods.bind_armory(st)
	woods.setup()
	woods.set_physics_process(false)
	await get_tree().process_frame
	var bear: Ep2BearBrain = woods.get_bears()[0]
	bear.set_meta("killed_by", "player")
	woods._on_bear_died(bear)
	Ep2SectionMusic.enter(woods, WoodsQuadChamber.MUSIC, 0.1)
	var fx: Node3D = woods.attempt_fx_root()
	check("A1 the kill paid 0.5 BTC and tallied the bear", is_equal_approx(GameManager.purse_btc_balance(), 2.5) and GameManager.bear_total() == 1)
	check("A1 the bear's blood pool lies under the attempt node", fx.get_child_count() >= 1)
	check("A1 the chase song is playing before the death", Ep2SectionMusic.current_bed(woods) == WoodsQuadChamber.MUSIC)
	# Act: the death retry
	woods._retry_from_surface()
	await get_tree().process_frame
	# Assert
	check("A1 the BTC earned since the mine exit is taken back", is_equal_approx(GameManager.purse_btc_balance(), 2.0))
	check("A1 the bear tally is back to the checkpoint's", GameManager.bear_total() == 0)
	check("A1 no blood from the failed attempt is left", not is_instance_valid(fx) and woods._attempt_fx == null)
	check("A1 the wood's song (the lift's) comes back, not Deep Mining 3", Ep2SectionMusic.current_bed(woods) == MineLiftChamber.MUSIC)
	# A2: one Chill Bud in Tabs, the last heart goes -> the bud is used, hearts are full, no failure
	GameManager.chill_buds = 1
	woods._health = 1
	woods._invuln = 0.0
	woods._failing = false
	woods._hurt("claw")
	check("A2 the last heart lost with a bud in Tabs uses the bud (hearts full, no failure)",
		woods._health == WoodsQuadChamber.HEALTH_MAX and GameManager.chill_buds == 0 and not woods._failing and woods.auto_buds_used == 1)
	woods._health = 1
	woods._invuln = 0.0
	woods._hurt("claw")
	check("A2 with no bud left the same hit is a death", woods._failing)
	woods.queue_free()
	await get_tree().process_frame


## A1 (Episode 1): respawning AT a checkpoint takes back what was earned since it and puts the collected rings back in the level.
func test_ep1_checkpoint_respawn_takes_back_earnings_and_returns_pickups() -> void:
	# Arrange: a checkpoint in stage 1 with a ring ahead of it
	GameManager.current_level = 1
	var level := Node2D.new()
	add_child(level)
	var ring: Node2D = load("res://src/collectibles/ethereum_ring.tscn").instantiate()
	ring.position = Vector2(300, 100)
	level.add_child(ring)
	await get_tree().process_frame
	GameManager.save_checkpoint(1, 0, Vector2(100, 100))
	var score0: int = GameManager.total_score
	var rings0: int = GameManager.ethereum_rings_collected
	var eth0: int = GameManager.purse_balance("eth")
	# Act: collect the ring, let it vanish, then respawn at the checkpoint
	ring.collect()
	await get_tree().create_timer(0.5).timeout
	var gone: bool = not is_instance_valid(ring)
	var earned: bool = GameManager.ethereum_rings_collected == rings0 + 1 and GameManager.purse_balance("eth") == eth0 + 1
	var back: int = GameManager.rollback_to_checkpoint()
	await get_tree().process_frame
	# Assert
	check("A1 Ep1 the ring was collected and credited before the death", gone and earned)
	check("A1 Ep1 the respawn takes back the ring, its ETH and its score",
		GameManager.ethereum_rings_collected == rings0 and GameManager.purse_balance("eth") == eth0 and GameManager.total_score == score0)
	var rings_in_level: int = 0
	for c in level.get_children():
		if c is Area2D:
			rings_in_level += 1
	check("A1 Ep1 the ring is back where it was, collectable again", back == 1 and rings_in_level == 1
		and (level.get_child(level.get_child_count() - 1) as Node2D).position == Vector2(300, 100))
	GameManager.clear_checkpoint(1)
	level.queue_free()
	await get_tree().process_frame
