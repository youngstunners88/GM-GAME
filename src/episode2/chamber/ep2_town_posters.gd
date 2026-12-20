class_name Ep2TownPosters
extends RefCounted

const DIR := "res://src/episode2/extras/town/posters/"
## The painted hand-bills are 640 x 880 (height / width), for callers that size a frame before the image is loaded.
const ASPECT_PAINTED := 880.0 / 640.0
const IDS := ["crypto_queen", "rh", "jack_hammer", "accomplice", "masked_riders", "horse_thieves"]
const NOTICE_BOARD := false
const BOARD_POS := Vector3(-7.0, 0.0, 1405.6)
const BOARD_YAW := PI * 0.5             # its face looks across the street (+x)

## [building, local position of the poster centre, width (m), poster id, roll (rad)]. Kit fronts: wall face z = 0, porch floor y = 0.44,
## ground windows centred at x = +-(w/2 - 1.3), y = 1.6 (0.95 wide) - every poster sits on bare boards between door and window.
const WALL: Array = [
	["Bldg_Certificates", Vector3(1.48, 1.90, 0.03), 0.56, "crypto_queen", -0.03],
	["Bldg_Certificates", Vector3(-1.48, 1.92, 0.03), 0.46, "masked_riders", 0.04],
	["Bldg_Saloon", Vector3(2.35, 1.95, 0.03), 0.62, "jack_hammer", 0.02],
	["Bldg_Saloon", Vector3(-1.65, 1.95, 0.03), 0.56, "crypto_queen", -0.02],
	["Bldg_Saloon", Vector3(3.05, 1.80, 0.03), 0.40, "horse_thieves", -0.06],
	["Bldg_Saloon", Vector3(-2.75, 2.0, 0.03), 0.44, "jack_hammer", -0.03],
	["Bldg_A", Vector3(1.25, 1.92, 0.03), 0.44, "horse_thieves", 0.05],
	["Bldg_A", Vector3(-1.25, 1.92, 0.03), 0.52, "rh", -0.02],
	["Bldg_B", Vector3(-1.48, 1.94, 0.03), 0.44, "jack_hammer", 0.03],
	["Bldg_C", Vector3(-1.55, 1.92, 0.03), 0.46, "masked_riders", -0.04],
	["Bldg_C", Vector3(1.50, 1.96, 0.03), 0.44, "jack_hammer", 0.02],
	["Bldg_D", Vector3(1.70, 1.92, 0.03), 0.54, "crypto_queen", -0.03],
	["Bldg_E", Vector3(-1.25, 1.92, 0.03), 0.44, "horse_thieves", 0.04],
	["Bldg_F", Vector3(1.48, 1.94, 0.03), 0.44, "masked_riders", 0.02],
	# Square official bills on timber backing over the three baked rectangular placeholders (backing face z = 0.030, bills BILL_CLEAR out).
	["Bldg_Armory", Vector3(-1.75, 1.60, 0.05), 0.42, "jack_hammer", 0.07],
	["Bldg_Armory", Vector3(1.80, 1.45, 0.05), 0.42, "jack_hammer", -0.072],
	["Bldg_Armory", Vector3(-4.60, 1.50, 0.05), 0.42, "jack_hammer", 0.184],
	# the jailhouse front: exactly over the three blank papers build_jailhouse.py nails up (0.40 x 0.55 at z = 0.006), BILL_CLEAR out
	["Bldg_Jail", Vector3(-1.45, 1.55, 0.026), 0.40, "jack_hammer", 0.05],
	["Bldg_Jail", Vector3(1.55, 1.45, 0.026), 0.40, "accomplice", -0.04],
	["Bldg_Jail", Vector3(-3.3, 1.40, 0.026), 0.40, "masked_riders", 0.03],
]
## The jail's wanted board inside (right wall, x = HX - T - 0.075 = 3.445, papers 0.26 wide): each faces into the office (-x).
const JAIL_BOARD: Array = [
	[Vector3(3.425, 2.10, -1.80), "jack_hammer", 0.0], [Vector3(3.425, 1.65, -1.80), "accomplice", 0.05],
	[Vector3(3.425, 2.15, -2.35), "masked_riders", 0.10], [Vector3(3.425, 1.70, -2.35), "horse_thieves", 0.15],
]
const BILL_CLEAR := 0.02
## The notice board's plank face (board-local +z): the plank box is centred at z = 0.04 and 0.06 deep (town_posters_builder.gd).
const BOARD_FACE_Z := 0.07
## The street notice board's four bills (board-local: x across its face, y up, +z out of the face). None overlap each other.
const BOARD_BILLS: Array = [
	[Vector3(-0.56, 1.95, BOARD_FACE_Z + BILL_CLEAR), 0.56, "crypto_queen", -0.02], [Vector3(0.02, 1.86, BOARD_FACE_Z + BILL_CLEAR), 0.40, "rh", 0.03],
	[Vector3(0.58, 1.95, BOARD_FACE_Z + BILL_CLEAR), 0.56, "jack_hammer", -0.03],
	[Vector3(-0.30, 1.38, BOARD_FACE_Z + BILL_CLEAR), 0.26, "masked_riders", 0.06], [Vector3(0.32, 1.37, BOARD_FACE_Z + BILL_CLEAR), 0.26, "horse_thieves", -0.05],
]


static func board_materials() -> Dictionary:
	return {
		"wood": Ep2GoldTown._tex_mat("", Color(0.62, 0.48, 0.34), 0.9, Ep2GoldTown.TIMBER_TEX),
		"plank": Ep2GoldTown._tex_mat("", Color(0.78, 0.66, 0.52), 0.7, Ep2GoldTown.PLANK_TEX),
		"roof": Ep2GoldTown._tex_mat("tex_roof.jpg", Color(0.70, 0.62, 0.56), 0.35, ""),
	}


## Optional poster art and its construction stream together. Missing extras leave the town playable.
static func build(root: Node3D, props: Array) -> int:
	var path: String = DIR + "town_posters_builder.gd"
	if not Ep2Extras.has(path):
		return 0
	var builder: RefCounted = load(path).new()
	return builder.build(root, props)
