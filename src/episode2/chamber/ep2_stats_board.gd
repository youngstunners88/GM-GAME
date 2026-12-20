extends Node3D
const URL := "https://mine4gold.app/"
const PROMPT := "View live stats"
const WALL_X := -6.09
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
