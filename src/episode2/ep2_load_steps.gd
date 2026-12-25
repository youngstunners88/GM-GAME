extends RefCounted
## Episode 2's scripts in load order: each step compiles only what the steps before it did not.
## Written by tools/freeze_sweep/script_order.py.

const STEPS: Array[String] = [
	"res://src/episode2/runner/runner_view.gd",
	"res://src/episode2/chamber/range_dressing.gd",
	"res://src/episode2/chamber/ep2_armory_shop.gd",
	"res://src/episode2/chamber/ep2_fps_hud.gd",
	"res://src/episode2/chamber/smelting_facility.gd",
	"res://src/episode2/chamber/mine_lift.gd",
	"res://src/episode2/actors/ep2_protected_retaliation.gd",
	"res://src/episode2/chamber/ep2_saloon_ladder.gd",
	"res://src/episode2/chamber/ep2_town_law.gd",
	"res://src/episode2/chamber/ep2_woods_rim.gd",
	"res://src/episode2/chamber/gold_town.gd",
	"res://src/episode2/chamber/river_cover.gd",
	"res://src/episode2/chamber/ep2_heist_aftermath.gd",
	"res://src/episode2/session/world_routes.gd",
]
