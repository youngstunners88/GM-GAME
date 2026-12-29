class_name Ep2SharedFacts
extends RefCounted
## Numbers and names that several Episode 2 places share. It uses no other script, so a place can read one of these without loading
## the whole room that owns it (gate: tools/freeze_sweep/script_order.py --check).

const RIDE_TRAIL: Array = [Vector2(-11.5, 219.0), Vector2(-6.0, 229.0), Vector2(2.0, 243.0), Vector2(10.0, 263.0), Vector2(14.0, 290.0),
	Vector2(8.0, 320.0), Vector2(-6.0, 348.0), Vector2(-16.0, 378.0), Vector2(-14.0, 410.0), Vector2(-2.0, 440.0), Vector2(12.0, 470.0),
	Vector2(20.0, 505.0), Vector2(14.0, 540.0), Vector2(0.0, 570.0), Vector2(-14.0, 600.0), Vector2(-20.0, 635.0), Vector2(-12.0, 668.0),
	Vector2(2.0, 698.0), Vector2(14.0, 730.0), Vector2(16.0, 765.0), Vector2(6.0, 798.0), Vector2(-8.0, 828.0), Vector2(-12.0, 860.0),
	Vector2(-5.0, 890.0), Vector2(3.0, 918.0), Vector2(2.0, 942.0), Vector2(1.0, 957.0),
	Vector2(-4.0, 990.0), Vector2(-10.0, 1040.0), Vector2(-7.0, 1100.0), Vector2(3.0, 1160.0), Vector2(9.0, 1220.0), Vector2(6.0, 1285.0),
	Vector2(1.0, 1345.0), Vector2(0.0, 1385.0), Vector2(0.0, 1403.0)]
const QUAD_MODEL := "res://src/episode2/assets/vehicles/flame_quad_ai.glb"
const QUAD_WHEEL_R := 0.5
const SEAT_TOP_DRIVER := 1.38                       # the bench Inferno sits on, at his hips
const BULL_SIT_CLIP := "Chair_Sit_Idle_M"
const BULL_HIPS := Vector3(0.35, 1.10, -0.49)       # his hips in actor space in that pose
const BULL_SEAT_F := -0.50                          # his hips along the seat (+ = toward the nose)
const VM_KEY_ENERGY := 2.1                         # the held gun's own light outdoors: glove R 80-160 of 255 and steel 90+ in every direction (tests/ep2_gun_light_test)
const BULL_RESUME := Vector3(0.4, 0.0, 12.4)        # Inferno waits here while the elevator brings Lil Blunt back up
const ROAD_HALF := 3.0
const AUCTION_PORCH_S := 395.0                      # metres down the auction road from its fork to the auction house's porch

## The exposure of every outdoor room around the lake.
const LAKE_EXPOSURE := 1.6

## GL Compatibility draws an environment without glow or an adjustment about 1.6x brighter or not, depending on what the viewport drew before
## (a resize resets it). A neutral adjustment keeps the picture on the post pass, where the same light always looks the same.
static func hold_light_path(env: Environment) -> void:
	env.adjustment_enabled = true
	env.tonemap_exposure = LAKE_EXPOSURE
