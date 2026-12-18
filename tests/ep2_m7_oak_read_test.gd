extends Node3D
## FIX THE SHIT 7 M7 gate (founder 2026-12-18, 4th ask: "huge rounded and have fucking red apples"). Earlier gates counted apples in code
## and passed while he saw none (F9, L8). This one measures HIS frame: both landmark oaks as Ep2AuctionHouse places them, rendered from the
## road at the mounted eye 45 m out from the gate (his image m7_auction_oaks_apples.jpg), at dusk and at noon, through
## tools/ep2_shots/m7_oak_read_shot.gd's `measure` - the same code the board capture uses. Needs a real renderer:
##   xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 \
##     res://tests/ep2_m7_oak_read_test.tscn
## Mutation (2026-12-18): the 12-17 oak (L8) fails fill/aspect/red on every row (aspect 2.2-2.3, red blobs 0-3).
const SHOT := "res://tools/ep2_shots/m7_oak_read_shot.gd"
const OAK := "res://src/episode2/extras/auction/oak/auction_oak.gd"
var _n := 0
var _fail := 0


func _check(label: String, ok: bool) -> void:
	_n += 1
	if not ok:
		_fail += 1
	print("[%s] %s" % ["PASS" if ok else "FAIL", label])


func _ready() -> void:
	# the model itself: huge (a 20 m+ crown, the tree 20 m+ tall)
	for row in Ep2AuctionHouse.OAKS:
		var oak: Node3D = (load(OAK) as GDScript).new()
		add_child(oak)
		oak.call("build", int(row[1]), float(row[2]))
		var span: float = float(oak.get("canopy_radius")) * 2.0
		_check("M7 oak %d: huge crown (%.1f m across >= 19)" % [int(row[1]), span], span >= 19.0)
		_check("M7 oak %d: huge tree (%.1f m tall >= 19)" % [int(row[1]), float(oak.get("height"))], float(oak.get("height")) >= 19.0)
		_check("M7 oak %d: crown budget (%d triangles <= 6000)" % [int(row[1]), int(oak.get("triangles"))], int(oak.get("triangles")) <= 6000)
		oak.queue_free()
	# his frame
	var shot: GDScript = load(SHOT)
	for light in ["dusk", "noon"]:
		var r: Dictionary = await shot.measure(self, 45.0, light)
		var trees: Array = r.trees
		_check("M7 %s: both oaks measured (%d)" % [light, trees.size()], trees.size() == 2)
		for i in trees.size():
			var t: Dictionary = trees[i]
			_check("M7 %s oak %d: rounded - fills its box's ellipse (%.3f >= 0.90)" % [light, i, t.fill], float(t.fill) >= 0.90)
			_check("M7 %s oak %d: rounded - not a flat slab (aspect %.2f in 0.8..1.65)" % [light, i, t.aspect], float(t.aspect) >= 0.8 and float(t.aspect) <= 1.65)
			_check("M7 %s oak %d: huge from the road (%d px wide >= 230 at 45 m)" % [light, i, t.width_px], int(t.width_px) >= 230)
			_check("M7 %s oak %d: red apples read from the road (%d blobs >= 40)" % [light, i, t.red_blobs], int(t.red_blobs) >= 40)
	print("EP2_M7_OAK_READ: %d checks, %d failed" % [_n, _fail])
	get_tree().quit(1 if _fail > 0 else 0)
