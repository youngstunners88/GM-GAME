extends Node
## A clip may never leave an AnimationPlayer's library while the player is on it: the engine keeps a raw pointer to it and reads freed
## memory on the next frame. The lake's background build pauses between frames, so it swapped Logan's clips and then let a frame pass.
## A: the lake built with a pause at every pause point; B: Ep2TownFolk.put_clips; C: no other code in Episode 2 takes clips out of a player that still runs.
## Prints EP2_CLIP_SWAP: N checks, M FAIL.
var checks := 0
var failed := 0
var swapped: Array[StringName] = []
var under_him: Array[StringName] = []


func check(label: String, ok: bool) -> void:
	checks += 1
	if not ok: failed += 1
	print(("[PASS] " if ok else "[FAIL] ") + label)


func _ready() -> void:
	await _lake_build()
	await _put_clips()
	_sources()
	print("EP2_CLIP_SWAP: %d checks, %d FAIL" % [checks, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _on_removed(clip: StringName, player: AnimationPlayer) -> void:
	swapped.append(clip)
	if player.is_playing() and player.current_animation == clip:
		under_him.append(clip)
		player.stop(true)                        # let go here, so the run reports the fault instead of crashing on it


func _lake_build() -> void:
	var lake: LogansLakeChamber = Ep2SessionRoot.CHAMBER_SCENES["logans_lake"].instantiate()
	lake.bind_armory(Ep2ArmoryState.new())
	add_child(lake)
	lake.prebuild_begin()
	var player: AnimationPlayer = null
	for i in 6000:
		if lake.prebuild_step(0.0): break
		if player == null and lake._logan != null and lake._logan.anim_player() != null:
			player = lake._logan.anim_player()
			Ep2TownFolk.own_default_library(player).animation_removed.connect(_on_removed.bind(player))
		await get_tree().process_frame
	check("the lake is built, a pause at every pause point", lake.is_prebuilt())
	check("Logan learns his whole-body clips in that build (%d swapped)" % swapped.size(), swapped.has(&"Idle"))
	check("no clip is taken away while he plays it (%s)" % ", ".join(under_him), under_him.is_empty())
	check("he still plays Idle afterwards", player != null and player.is_playing() and player.current_animation == "Idle")
	lake.queue_free()
	await get_tree().process_frame


func _clip(length: float) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR
	return a


func _put_clips() -> void:
	var lib := AnimationLibrary.new()
	lib.add_animation("A", _clip(2.0))
	lib.add_animation("B", _clip(3.0))
	var players: Array[AnimationPlayer] = []
	for i in 3:
		var p := AnimationPlayer.new()
		add_child(p)
		p.add_animation_library("", lib)
		players.append(p)
	players[0].play("A", -1.0, 0.5)
	players[0].seek(0.7, true)
	players[1].play("B")
	players[1].play("A", 5.0)                    # B is still fading out
	var fresh: Animation = _clip(2.0)
	Ep2TownFolk.put_clips(lib, {"A": fresh, "B": _clip(3.0), "C": _clip(1.0)})
	check("the new clips are in the library", lib.get_animation("A") == fresh and lib.has_animation("C"))
	check("a playing player goes on from the same moment at the same pace", players[0].current_animation == "A" \
		and absf(players[0].current_animation_position - 0.7) < 0.001 and is_equal_approx(players[0].get_playing_speed(), 0.5))
	check("every player that shares the library goes on, and an idle one stays idle", players[1].current_animation == "A" and not players[2].is_playing())
	for i in 5: await get_tree().process_frame
	check("they play on over the next frames", players[0].is_playing() and players[0].current_animation_position > 0.7)


func _scripts(dir: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"): out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir): out.append_array(_scripts(dir.path_join(d)))
	return out


func _sources() -> void:
	var loose: PackedStringArray = []
	var files: PackedStringArray = _scripts("res://src/episode2")
	for path in files:
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			var code: String = lines[i].get_slice("#", 0)
			if path.ends_with("/ep2_town_folk.gd") or not (code.contains(".remove_animation(") or code.contains(".remove_animation_library(")): continue
			var stopped: bool = false
			for before in range(maxi(0, i - 6), i): stopped = stopped or lines[before].get_slice("#", 0).contains(".stop(")
			if not stopped: loose.append("%s:%d" % [path.get_file(), i + 1])
	check("clips leave a library only through Ep2TownFolk.put_clips, or just after the player's stop() (%d scripts) %s" % [files.size(), ", ".join(loose)],
		files.size() > 100 and loose.is_empty())
