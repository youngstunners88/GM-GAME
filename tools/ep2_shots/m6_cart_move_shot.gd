extends Node
## FIX THE SHIT 7 M6: the claim cart on the auction road from the saddle (his frame, m6_claim_sign_wagon_glide.jpg). Frames: riding up
## (12 m out, the placard), held at the claim, the cart driving off mid-arc (donkey walking, wheels turning, the officer clear behind it)
## and parked on the verge. Real renderer:
##   xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 \
##     --path . res://tools/ep2_shots/m6_cart_move_shot.tscn -- out=docs/captures/fix-the-shit-7/m6
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const DT := 1.0 / 30.0
var _out := "docs/captures/fix-the-shit-7/m6"


func _snap(r: AuctionRoadChamber, tag: String) -> void:
	for k in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/m6_%s.png" % [_out, tag])
	print("M6_CART_SHOT %s state %d path %.2f" % [tag, r.cart_move, r.get("_cart_path")])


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
	r._player_pos = r.at(AuctionRoadChamber.CLAIM_S - 12.0)
	for i in 3:
		r.step(DT)
		await get_tree().process_frame
	await _snap(r, "approach_12m")
	r._player_pos = r.at(AuctionRoadChamber.CLAIM_S - 4.5)
	for i in 3:
		r.step(DT)
		await get_tree().process_frame
	await _snap(r, "held")
	r._finish_claim()
	var want := {"pulling": 0.45, "late": 0.8}
	var done := {}
	for f in 30 * 20:
		r.step(DT)
		await get_tree().process_frame
		for k in want:
			if not done.has(k) and r.cart_move == AuctionRoadChamber.CartMove.PULLING_OUT and float(r.get("_cart_path")) >= r.cart_path_length() * float(want[k]):
				done[k] = true
				await _snap(r, k)
		if r.cart_move == AuctionRoadChamber.CartMove.PARKED:
			break
	for i in 10:
		r.step(DT)
		await get_tree().process_frame
	await _snap(r, "parked")
	get_tree().quit(0)
