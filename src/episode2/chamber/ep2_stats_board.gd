extends Node3D
## THE GOLD MINE STATS BOARD (founder 2026-11-25, PROMPT_EPISODE2_STOCKPILE_CAD_WHEELBARROW_RIG_STOREFRONT_STATS_2026-11-25 section 6):
## a Western notice board at the street side of the saloon's side ladder. Its labels name the protocol's blocks (supply, locked,
## liquidity) and point at the live page - no numbers, rates or fees are painted on it (those live on the site and change).
## "View live stats [E]" in reach opens the real site. mine4gold.app is a single-page app with its live figures (ROI, day count, the
## Diamond ratio) on the root page and no separate stats route (checked 2026-11-25), so the board links the root.
## Untyped like the ladder (no class_name, no class-cache step): built by ep2_saloon_ladder.gd, reached through GoldTownChamber.
const URL := "https://mine4gold.app/"
const PROMPT := "View live stats"
## Founder 2026-11-29 (image04): "I want the stats page to be placed against the wall of the building. It is also looking too cheap
## and not consistent with the design of the world ... The stats board should have the same material design as the wanted board."
## It now hangs flat on the saloon's left side wall, ~1.9 m back from the ladder (clear of the climb), built like the wanted board:
## a plank face in a timber frame under a shingle cap (Ep2TownPosters.board_materials), its painted boards on that face.
const WALL_X := -6.09                        # saloon local: the side wall's outer face (measured from the kit mesh, 2026-11-29)
const BACK_CLEAR := 0.02                     # the backing stands this far off the wall: never coplanar with the siding
const BACK_D := 0.04                         # backing panel depth
const AT := Vector3(WALL_X - BACK_CLEAR - BACK_D - 0.02, 0.0, -1.6)   # board-local z = 0 is the backing's front face + 0.02
const YAW := -PI * 0.5                       # local: its face turned out from the wall (-x), toward the side lane where he comes from
const WIDTH := 1.4
const PROMPT_R := 1.5                        # how near the board's centre he must stand
const TITLE := "GOLD MINE STATS"
const LINES := "SUPPLY . . . see live\nLOCKED . . . see live\nLIQUIDITY . . . see live"
const FOOTER := "VIEW LIVE STATS\nmine4gold.app"

var opened: int = 0                          # evidence for tests and captures
var last_url: String = ""
## Test seam: when valid it is called with the URL instead of OS.shell_open (tests must never open a browser).
var opener: Callable = Callable()
var _xf: Transform3D                         # saloon local -> world


## Hang the board on the saloon's side wall. `xf` is the saloon's transform; `_wood` (the ladder's timber) is no longer used: the board
## takes the wanted board's materials. `props` gets nothing: it is flush on the wall, there is nothing to walk round.
static func build(parent: Node3D, xf: Transform3D, _wood: Material, _props: Array) -> Node3D:
	var n = (load("res://src/episode2/chamber/ep2_stats_board.gd") as GDScript).new()
	n.name = "StatsBoard"
	n._xf = xf
	n.transform = xf * Transform3D(Basis(Vector3.UP, YAW), AT)
	parent.add_child(n)
	n._dress(Ep2TownPosters.board_materials())
	return n


func _dress(looks: Dictionary) -> void:
	var wood: Material = looks["wood"]
	var plank: Material = looks["plank"]
	var roof: Material = looks["roof"]
	var back_z: float = -0.02 - BACK_D * 0.5                     # backing: front face at z = -0.02, back face BACK_CLEAR off the wall
	_box("Backing", Vector3(WIDTH + 0.10, 1.56, BACK_D), Vector3(0.0, 1.67, back_z), plank)
	for x in [-(WIDTH * 0.5 + 0.10), WIDTH * 0.5 + 0.10]:            # the timber frame's stiles
		_box("Stile", Vector3(0.09, 1.70, 0.08), Vector3(x, 1.67, -0.02), wood)
	_box("HeadRail", Vector3(WIDTH + 0.38, 0.08, 0.10), Vector3(0.0, 2.48, -0.01), wood)
	_box("FootRail", Vector3(WIDTH + 0.38, 0.08, 0.10), Vector3(0.0, 0.86, -0.01), wood)
	var cap := _box("Cap", Vector3(WIDTH + 0.6, 0.05, 0.40), Vector3(0.0, 2.66, 0.10), roof)   # shingle cap, tipped forward
	cap.rotation.x = 0.28
	# three painted boards on the plank face, one sided (the back is against the wall)
	Ep2Signpost.board(self, Vector3(WIDTH, 0.30, 0.04), Vector3(0.0, 2.22, 0.0), plank, TITLE, Ep2Signpost.INK, false)
	Ep2Signpost.board(self, Vector3(WIDTH, 0.66, 0.04), Vector3(0.0, 1.66, 0.0), plank, LINES, Ep2Signpost.INK, false)
	Ep2Signpost.board(self, Vector3(WIDTH * 0.8, 0.30, 0.04), Vector3(0.0, 1.13, 0.0), plank, FOOTER, Ep2Signpost.INK, false)


func _box(label: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


## Where the board stands (world, on the ground).
func center_world() -> Vector3:
	return global_transform.origin if is_inside_tree() else transform.origin


## He is on the ground in front of it, within reach.
func can_view(player: Vector3) -> bool:
	var c: Vector3 = center_world()
	return absf(player.y - c.y) < 0.5 and Vector2(player.x - c.x, player.z - c.z).length() < PROMPT_R


func prompt(player: Vector3) -> String:
	return PROMPT if can_view(player) else ""


## [E] in reach: open the live site. Must be called from the key/button handler (the web build only lets a click or key open a tab).
func view(player: Vector3) -> bool:
	if not can_view(player):
		return false
	open_url()
	return true


func open_url() -> void:
	opened += 1
	last_url = URL
	if opener.is_valid():
		opener.call(URL)
	else:
		OS.shell_open(URL)
