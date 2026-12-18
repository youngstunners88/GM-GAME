extends Node
## FIX THE SHIT 7 M8: Lil Blunt held at the AUCTION GROUNDS arch while the two guards talk (his frame, m8_gate_guards_voices.jpg).
## The auction road room ridden at mounted speed into the arch; frames at the slow-down, halted while the first and the last line play,
## and riding on after RELEASED. Real renderer:
##   xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 \
##     --path . res://tools/ep2_shots/m8_gate_hold_shot.tscn -- out=docs/captures/fix-the-shit-7/m8
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const DT := 1.0 / 30.0
var _out := "docs/captures/fix-the-shit-7/m8"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	var r := ROAD.instantiate() as AuctionRoadChamber
	r.handoff = {"road_mounted": true}
	add_child(r)
	r.set_physics_process(false)
	r.bind_armory(Ep2ArmoryState.post_hideout())
	r.setup(0, [], 0)
	r.step(DT)
	r._player_pos = r.at(AuctionRoadChamber.GATE_HALT_S - 30.0)
	var shots := {"approach": false, "talk_first": false, "talk_last": false, "released": false}
	var line_seen: int = -1
	for f in 30 * 40:
		r._player_pos += r._forward * r.walk_speed * DT
		r.step(DT)
		await get_tree().process_frame
		var s: float = r.road_s(r._player_pos)
		var tag := ""
		if not shots.approach and s >= AuctionRoadChamber.GATE_HALT_S - 8.0:
			tag = "approach"
		elif r.gate_talk == AuctionRoadChamber.GateTalk.TALKING and r.gate_said.size() == 1 and not shots.talk_first:
			tag = "talk_first"
		elif r.gate_talk == AuctionRoadChamber.GateTalk.TALKING and r.gate_said.size() == AuctionRoadChamber.GATE_LINES.size() and not shots.talk_last:
			tag = "talk_last"
		elif r.gate_talk == AuctionRoadChamber.GateTalk.RELEASED and s > AuctionRoadChamber.GATE_HALT_S + 3.0 and not shots.released:
			tag = "released"
		if tag != "":
			shots[tag] = true
			for k in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/m8_%s.png" % [_out, tag])
			print("M8_GATE_SHOT %s s-halt %.2f state %d said %s speed %.2f" % [tag, s - AuctionRoadChamber.GATE_HALT_S, r.gate_talk, str(r.gate_said), r.walk_speed])
		if shots.released:
			break
	get_tree().quit(0)
