extends Node
## The lake trail is built while he walks back to Mike Dean and listens to him, a slice at a time, so nothing heavy is left for the moment
## the talk ends. The real session, its frames driven here: the shares scale with the machine, so a slow runner reads the same.
## godot --headless --path . res://tests/ep2_after_minister_test.tscn   -> EP2_AFTER_MINISTER: N checks, 0 FAIL
const DT := 1.0 / 60.0
var checks := 0
var fails := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	GameManager.personal_armory = {}
	var s: Ep2SessionRoot = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(s)
	s.configure([{"chamber": "gold_town"}, {"chamber": "lake_trail"}], false)
	s._enter_chamber()
	s.set_process(false)
	var town: GoldTownChamber = s.get_active() as GoldTownChamber
	town.set_physics_process(false)
	town.set_process(false)
	town._advance_to(GoldTownChamber.Beat.MINISTER2)
	check("the trail is asked for on the walk back to Mike Dean", s._pb_id == "lake_trail" and is_instance_valid(s._pb_node))
	var talk := 0.0
	for row in GoldTownChamber.MINISTER2_LINES:
		talk += town._caption_seconds(row[0], row[1])
	var work: PackedFloat32Array = []          # ms the session spent building, frame by frame (0 in a frame of rest, however busy the machine is)
	while not s.is_prebuilt("lake_trail") and work.size() < 60 * 120:
		var rests: bool = s._ride_rest - DT > 0.0
		var from: int = Time.get_ticks_usec()
		s._process(DT)
		work.append(0.0 if rests else float(Time.get_ticks_usec() - from) / 1000.0)
		if work.size() % 4 == 0: await get_tree().process_frame
	var took: float = work.size() * DT
	check("it is ready before he has said his last word", s.is_prebuilt("lake_trail") and took < talk, "%.1f s of a %.1f s talk" % [took, talk])
	var busy := 0
	var streak := 0
	var worst := 0
	for ms in work:
		streak = streak + 1 if ms > 1.5 else 0
		busy += 1 if ms > 1.5 else 0
		worst = maxi(worst, streak)
	# without the rests 2 frames in 3 build, 80 in a row; a busy machine alone makes up to 6 in a row look like it
	check("a slice is followed by frames without one", busy < work.size() / 3 and worst <= 15, "%d of %d frames, %d in a row" % [busy, work.size(), worst])
	town._advance_to(GoldTownChamber.Beat.STABLES)
	check("his last word starts no build", s.is_prebuilt("lake_trail") and s._pb_id == "lake_trail")
	print("EP2_AFTER_MINISTER: %d checks, %d FAIL" % [checks, fails])
	get_tree().quit(1 if fails else 0)
