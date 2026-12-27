class_name Ep2ArmoryShop
extends Control

signal buy_requested(item_id: String, price: int, tender: String)
signal closed

const FONT := preload("res://src/episode2/assets/weapons/armory/western_bookman.otf")
const BRASS := Color("c7a267")
const PAPER := Color("eddbb2")
const LEATHER := Color("38261b")
const LEATHER_DIM := Color("231b15")
const CLOSED := Color("5d4a38")
const TENDER_NAMES := {"btc": "BTC", "eth": "ETH", "wbtc": "WBTC", "sol": "SOL", "titanx": "TITANX"}
const TENDERS := ["btc", "eth", "wbtc", "sol", "titanx"]
const PAY_BUTTONS := ["btc", "wbtc"]
const MORE_TENDERS := ["eth", "sol", "titanx"]
const OPEN_ORDER := ["btc", "wbtc", "eth", "sol", "titanx"]

var state: Ep2ArmoryState = null
var purse: int = 0
var tender: String = "btc"
## The host's balance lookup for a tender (GameManager.purse_balance); when unset the shop keeps the purse it was opened with.
var purse_of: Callable = Callable()
var index: int = 0
var grace: float = 0.25
var flash: String = ""
var _flash_t: float = 0.0
var _rows: Array[Button] = []
var _tender_btn: Button = null
var _pay_btns: Dictionary = {}                 # "btc" / "wbtc" -> Button
## The panel's words (the Chill Bud patch reuses this cabinet with its own).
var heading_small: String = "RICH & UTAH"
var heading: String = "ARMS"
var footer_a: String = "RICH KEEPS THE BOOK  ·  UTAH HAULS THE CRATES"
var footer_b: String = "NO FREE IRON IN THIS TOWN"

const SHOWCASE_SPEED := 0.55                 # rad/s
const SHOWCASE_TILT := 0.16
const REMINGTON_MODEL := "res://src/episode2/assets/weapons/armory/remington_1875_gold.glb"
var showcase_key: String = ""                # which model is in the case now ("" = empty case); tests read it
var showcase_spin: float = 0.0               # radians the current piece has turned
var _case_box: SubViewportContainer = null
var _case_vp: SubViewport = null
var _case_turn: Node3D = null
var _case_piece: Node3D = null
var _case_cam: Camera3D = null
const BOW_ROLL := 0.8                        # radians
const BOW_MIN_Z := 1.12                      # its limbs reach a long way forward as it turns: nearer than this they leave a low case
var _case_min_z: float = 0.72                # the nearest the camera may come and still show the whole piece
const TAB_DIR := Ep2Extras.SHOWCASE_DIR
const SHIPMENT_ICON := TAB_DIR + "shipment_icon.png"
## The cards' pictures: the gun alone, nobody's hands on it (tools/ep2_shots/counter_card_shot.gd draws them from the case's models).
const CARD_ART := {
	Ep2ArmoryState.WIN: TAB_DIR + "card_winchester.png",
	Ep2ArmoryState.REM: TAB_DIR + "card_remington.png",
	Ep2ArmoryState.BOW: TAB_DIR + "card_bow.png",
	Ep2ArmoryState.BORCH: TAB_DIR + "card_borchardt.png",
	Ep2ArmoryState.SHOT: TAB_DIR + "card_coach_shotgun.png",
	Ep2ArmoryState.MP18: TAB_DIR + "card_mp18.png",
	Ep2ArmoryState.TOMMY: TAB_DIR + "card_thompson.png",
}
const WEAPON_TABS: Array = [
	{"key": Ep2ArmoryState.BUFF, "label": "SHARPS", "row": Ep2ArmoryState.SHARPS_ITEM, "model": Ep2Extras.SHARPS_SCOPED, "yaw": 0.0},
	{"key": Ep2ArmoryState.WIN, "label": "WINCHESTER", "row": Ep2ArmoryState.WIN, "model": TAB_DIR + "winchester_1886.glb", "yaw": PI * 0.5},
	{"key": Ep2ArmoryState.REM, "label": "REMINGTON", "row": Ep2ArmoryState.REM, "model": TAB_DIR + "gold_remington.glb", "yaw": PI * 0.5},
	{"key": Ep2ArmoryState.BORCH, "label": "BORCHARDT", "row": Ep2ArmoryState.BORCH, "model": TAB_DIR + "borchardt.glb", "yaw": PI * 0.5},
	{"key": Ep2ArmoryState.SHOT, "label": "W. 1887", "row": Ep2ArmoryState.SHOT, "model": TAB_DIR + "coach_shotgun.glb", "yaw": PI * 0.5},
	{"key": Ep2ArmoryState.MP18, "label": "MP18", "row": Ep2ArmoryState.MP18, "model": TAB_DIR + "machine_gun.glb", "yaw": PI * 0.5},
	{"key": Ep2ArmoryState.TOMMY, "label": "GOLD TOMMY", "row": Ep2ArmoryState.TOMMY, "model": TAB_DIR + "golden_tommy.glb", "yaw": PI * 0.5},
	{"key": Ep2ArmoryState.PICK, "label": "PICKAXE", "row": "", "model": TAB_DIR + "war_pick_held.glb", "yaw": 0.0},
]
const TAB_WIDE_MIN := 600.0                  # from this width the tabs are one strip; narrower they stack three across
const TAB_GAP := 4.0
var _tab_btns: Array[Button] = []
var _tab_key: String = ""                    # the tab chosen by hand, while the highlight stays on its row
var _tab_index: int = -1                     # the row that was highlighted when a row-less tab (the pickaxe) was chosen
const CASE_CAPTION := 20.0                   # the strip under the turning gun where its name is written
## Everything Rich sells is on the counter at once: one card a weapon (picture, name, price), its cartridges on the strip under it.
const SIDE_CASE_MIN_W := 700.0               # from this width the turning case sits beside the cards; on a phone the cards' pictures do
const CARD_GAP := 8.0
const AMMO_GAP := 3.0
const AMMO_H := Vector2(34.0, 44.0)
const CARD_MAX := Vector2(300.0, 240.0)
var _art: Dictionary = {}                    # path -> Texture2D
var _groups: Array = []                      # [row of the weapon, row of its cartridges or -1], in the catalogue's order


func _catalogue() -> Array:
	return Ep2ArmoryState.SHOP


## This panel's weapon tabs as the player sees them now: only the ones he owns (the Chill Bud patch has none).
func _tabs() -> Array:
	var out: Array = []
	for tab in WEAPON_TABS:
		if tab_owned(state, tab) and _model_ready(str(tab["model"])):
			out.append(tab)
	return out


static var _models_seen: Dictionary = {}
static func _model_ready(path: String) -> bool:
	if _models_seen.has(path):
		return true
	if Ep2Extras.has(path):
		_models_seen[path] = true
		return true
	return false


## Does Lil Blunt have this tab's weapon in hand now? The pickaxe always (his own tool: never bought, never kept by the Sheriff, who hands
## it back with "Take your pick"); a gun only while he owns it and the Sheriff is not holding it.
static func tab_owned(armory_state: Ep2ArmoryState, tab: Dictionary) -> bool:
	var id: String = str(tab["key"])
	if id == Ep2ArmoryState.PICK:
		return true
	return armory_state != null and armory_state.owns(id) and not armory_state.is_held(id)


## Why a row is locked, in the counter's words ("" = it is not).
func _lock_note(id: String) -> String:
	return Ep2ArmoryState.lock_note(state, id)


func _tab_for_key(key: String) -> Dictionary:
	for tab in _tabs():
		if str(tab["key"]) == key:
			return tab
	return {}


## Choose a tab: its model goes in the case and the highlight moves to the row that sells it. Looking is free, so this never buys.
func show_tab(i: int) -> void:
	var tabs: Array = _tabs()
	if i < 0 or i >= tabs.size():
		return
	if str(tabs[i]["row"]) == "":
		_tab_key = str(tabs[i]["key"])             # no row sells it (the pickaxe): the case shows it while the highlight stays put
		_tab_index = index
		_sync_showcase()
		return
	var rows: Array = _catalogue()
	for r in rows.size():
		if str(rows[r]["id"]) == str(tabs[i]["row"]):
			index = r
			_tab_key = str(tabs[i]["key"])
			_sync_showcase()
			return


## The tab whose model is in the case now (-1 = none).
func active_tab() -> int:
	var tabs: Array = _tabs()
	for i in tabs.size():
		if str(tabs[i]["key"]) == showcase_key:
			return i
	return -1


## One row of this panel's stock by id ({} when it is not sold here).
func _item(id: String) -> Dictionary:
	return Ep2ArmoryState.shop_item(id)


## The showcase key for a row: the gun itself, the gun its ammunition feeds, or "" for gear with no gun.
func _showcase_key_for(item: Dictionary) -> String:
	var id: String = str(item["id"])
	if Ep2ArmoryState.SHOP_GUNS.has(id):
		return id
	if Ep2ArmoryState.SHOP_AMMO.has(id):
		return str(Ep2ArmoryState.SHOP_AMMO[id])
	if id == Ep2ArmoryState.GATE_ITEM:
		return Ep2ArmoryState.GATE_ITEM                    # the water gear has its own piece in the case (`_water_gear_model`)
	if id == "sniper" or id == "sniper_ammo":
		return Ep2ArmoryState.BUFF if Ep2ArmoryGunView.meshy(Ep2ArmoryState.BUFF) else "sniper"
	return ""


## The case's own model of `key`, owned or not ({} = it has none).
static func _case_entry(key: String) -> Dictionary:
	for tab in WEAPON_TABS:
		if str(tab["key"]) == key:
			return tab
	return {}


## A fresh instance of the showcase model for `key`, never with hands on it (null = nothing to show).
func _showcase_model(key: String) -> Node3D:
	if key == Ep2ArmoryState.PICK:
		return Ep2PickDisplay.make()
	var tab: Dictionary = _case_entry(key)
	if not tab.is_empty() and Ep2Extras.has(str(tab["model"])):
		var laid := Node3D.new()                     # the streamed gun-only model, turned so it comes in broadside like the rest
		var gun: Node3D = (load(str(tab["model"])) as PackedScene).instantiate() as Node3D
		gun.rotation.y = float(tab["yaw"])
		laid.add_child(gun)
		return laid
	if Ep2ArmoryGunView.has_view(key):
		return Ep2ArmoryGunView.model(key)
	if key == Ep2ArmoryState.GATE_ITEM:
		return Ep2ShipmentCrate.model()                    # the same hero crate Tabs spins and the day-88 river carries
	var path: String = ""
	match key:
		Ep2ArmoryState.REM:
			return Ep2RemingtonView.make_held()
		Ep2ArmoryState.BOW:
			var bow: Node3D = Ep2BowView.make_display()
			if bow == null:
				return null
			# lying lengthways like the guns, its string underneath, rolled so the GM medallion on the riser faces the customer
			bow.basis = Basis(Vector3.BACK, BOW_ROLL) * Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP)
			var pegs := Node3D.new()
			pegs.add_child(bow)
			return pegs
		"sniper":
			path = Ep2Extras.SHARPS if Ep2Extras.has(Ep2Extras.SHARPS) else ""
	if path == "" or not ResourceLoader.exists(path):
		return null
	return (load(path) as PackedScene).instantiate() as Node3D


## The water & river gear as one readable display piece (no asset needed, so it always shows): a little plank skiff with an
## oar, two sealed crates lashed in it and a canteen with its strap - about a metre long, which the case fits anyway.
static func _water_gear_model() -> Node3D:
	var root := Node3D.new()
	root.name = "WaterGear"
	var wood := _mat(Color(0.46, 0.30, 0.17), 0.85)
	var dark := _mat(Color(0.28, 0.18, 0.10), 0.9)
	var tin := _mat(Color(0.62, 0.64, 0.62), 0.35, 0.8)
	var rope := _mat(Color(0.72, 0.62, 0.42), 0.95)
	_box(root, Vector3(1.0, 0.05, 0.36), Vector3(0.0, 0.0, 0.0), wood)                       # skiff floor
	_box(root, Vector3(1.0, 0.16, 0.04), Vector3(0.0, 0.08, 0.18), wood)                     # port side
	_box(root, Vector3(1.0, 0.16, 0.04), Vector3(0.0, 0.08, -0.18), wood)                    # starboard side
	_box(root, Vector3(0.04, 0.16, 0.36), Vector3(-0.5, 0.08, 0.0), dark)                    # transom
	var bow := _box(root, Vector3(0.22, 0.16, 0.26), Vector3(0.56, 0.08, 0.0), wood)        # pointed bow block
	bow.rotation.y = PI * 0.25
	_box(root, Vector3(0.05, 0.03, 0.36), Vector3(0.05, 0.15, 0.0), dark)                    # thwart
	_box(root, Vector3(0.24, 0.18, 0.2), Vector3(-0.26, 0.12, 0.0), dark)                    # sealed crate 1
	_box(root, Vector3(0.2, 0.15, 0.18), Vector3(0.28, 0.1, 0.02), dark)                     # sealed crate 2
	_box(root, Vector3(0.25, 0.02, 0.21), Vector3(-0.26, 0.215, 0.0), rope)                  # lashing
	var oar := _box(root, Vector3(0.9, 0.025, 0.035), Vector3(0.0, 0.2, 0.24), wood)
	oar.rotation.z = 0.08
	_box(root, Vector3(0.16, 0.015, 0.08), Vector3(0.48, 0.24, 0.24), wood)                 # oar blade
	var canteen := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.075
	cyl.bottom_radius = 0.075
	cyl.height = 0.05
	canteen.mesh = cyl
	canteen.material_override = tin
	canteen.rotation.x = PI * 0.5
	canteen.position = Vector3(0.05, 0.27, 0.0)
	root.add_child(canteen)
	_box(root, Vector3(0.02, 0.16, 0.012), Vector3(0.05, 0.37, 0.0), rope)                   # canteen strap
	return root


static func _mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


static func _box(parent: Node3D, box_size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box_size
	mi.mesh = bm
	mi.material_override = material
	mi.position = at
	parent.add_child(mi)
	return mi


## What stands on the counter, card by card.
func cards() -> Array:
	if _groups.is_empty():
		var rows: Array = _catalogue()
		var of_gun: Dictionary = {}
		for i in rows.size():
			var id: String = str(rows[i]["id"])
			var gun: String = Ep2ArmoryState.SHARPS_ITEM if id == "sniper_ammo" else str(Ep2ArmoryState.SHOP_AMMO.get(id, ""))
			if gun != "" and of_gun.has(gun):
				_groups[of_gun[gun]][1] = i
			else:
				of_gun[id] = _groups.size()
				_groups.append([i, -1])
	return _groups


## A streamed picture, held for as long as the panel lives: a drawn texture nobody holds comes out white.
func _kept(path: String) -> Texture2D:
	if not _art.has(path) and Ep2Extras.has(path):
		_art[path] = load(path) as Texture2D
	return _art.get(path)


## The picture on a card (null = the name alone).
func _card_art(id: String) -> Texture2D:
	if id == Ep2ArmoryState.GATE_ITEM:
		return _kept(SHIPMENT_ICON)
	if CARD_ART.has(id):
		return _kept(str(CARD_ART[id]))
	return Ep2WeaponSelector.ICONS[Ep2ArmoryState.BUFF] as Texture2D if id == Ep2ArmoryState.SHARPS_ITEM else null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	for i in _catalogue().size():
		var row := Button.new()
		row.flat = true
		row.focus_mode = Control.FOCUS_NONE
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		for style in ["normal", "hover", "pressed", "focus", "disabled"]:
			row.add_theme_stylebox_override(style, StyleBoxEmpty.new())
		row.mouse_entered.connect(func() -> void: index = i)
		row.pressed.connect(func() -> void: _choose(i))
		add_child(row)
		_rows.append(row)
	for t in PAY_BUTTONS:
		var pay := _pay_button("Pay" + str(t).to_upper())
		pay.pressed.connect(func() -> void: pick_tender(str(t)))
		_pay_btns[t] = pay
	_tender_btn = _pay_button("Tender")
	_tender_btn.pressed.connect(func() -> void: _more_tender())
	_ensure_tab_buttons()
	preload("res://src/ui/panel_close.gd").install(self, func() -> void: closed.emit())
	_build_showcase()
	set_process(visible)                         # the counter only lays itself out while it is up (see close_shop)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		set_process(visible)


func close_shop() -> void:
	hide()
	set_process(false)
	if _case_vp != null:
		_case_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _case_box != null:
		_case_box.visible = false
	if _case_piece != null:
		_case_piece.queue_free()
		_case_piece = null
	showcase_key = ""


## One button per tab he can see now. The list grows when a purchase reveals a tab (a button is never made for a tab that is not shown,
## so the Chill Bud patch has none); a button past the end of the list hides.
func _ensure_tab_buttons() -> void:
	for t in range(_tab_btns.size(), _tabs().size()):
		var tab_btn := Button.new()
		tab_btn.name = "WeaponTab%d" % t
		tab_btn.flat = true
		tab_btn.focus_mode = Control.FOCUS_NONE
		tab_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		for style in ["normal", "hover", "pressed", "focus", "disabled"]:
			tab_btn.add_theme_stylebox_override(style, StyleBoxEmpty.new())
		tab_btn.pressed.connect(func() -> void: show_tab(t))
		add_child(tab_btn)
		_tab_btns.append(tab_btn)


func _build_showcase() -> void:
	_case_box = SubViewportContainer.new()
	_case_box.name = "Showcase"
	_case_box.stretch = true
	_case_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_case_box)
	_case_vp = SubViewport.new()
	_case_vp.own_world_3d = true
	_case_vp.size = Vector2i(480, 360)
	_case_vp.msaa_3d = Viewport.MSAA_4X          # a bowstring is about a pixel wide here: without this it breaks up
	_case_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_case_box.add_child(_case_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.16, 0.10, 0.06)
	sky_mat.sky_horizon_color = Color(0.36, 0.25, 0.15)
	sky_mat.ground_horizon_color = Color(0.30, 0.20, 0.12)
	sky_mat.ground_bottom_color = Color(0.07, 0.045, 0.03)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.66, 0.52)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_case_vp.add_child(world_env)
	var cam := Camera3D.new()
	_case_cam = cam
	cam.fov = 38.0
	cam.position = Vector3(0.0, 0.12, 1.55)
	cam.rotation.x = -0.075
	cam.current = true
	_case_vp.add_child(cam)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.86, 0.66)
	key.light_energy = 1.6
	key.rotation = Vector3(-0.7, 0.55, 0.0)
	_case_vp.add_child(key)
	var rim := OmniLight3D.new()
	rim.light_color = Color(1.0, 0.78, 0.48)
	rim.light_energy = 1.3
	rim.omni_range = 4.0
	rim.position = Vector3(-0.9, 0.7, -0.8)
	_case_vp.add_child(rim)
	var tilt := Node3D.new()
	tilt.rotation.x = SHOWCASE_TILT
	_case_vp.add_child(tilt)
	_case_turn = Node3D.new()
	_case_turn.name = "Turntable"
	tilt.add_child(_case_turn)


## Put the highlighted row's piece in the case (only when it changes), fitted to about a metre and centred on the turntable.
func _sync_showcase() -> void:
	var rows: Array = _catalogue()
	var key: String = _showcase_key_for(rows[index]) if index >= 0 and index < rows.size() else ""
	if _tab_key != "":
		var chosen: Dictionary = _tab_for_key(_tab_key)
		if not chosen.is_empty() and str(chosen["row"]) == "" and index == _tab_index:
			key = _tab_key
		elif not chosen.is_empty() and index >= 0 and index < rows.size() and str(chosen["row"]) == str(rows[index]["id"]):
			key = _tab_key
		else:
			_tab_key = ""                            # the highlight moved on to another row
	if key == showcase_key and (_case_piece != null or key == ""):
		return
	showcase_key = key
	showcase_spin = 0.0
	if _case_turn == null:
		return
	_case_turn.rotation.y = PI * 0.5           # it comes in broadside (muzzle to the left), then turns
	if _case_piece != null:
		_case_piece.queue_free()
		_case_piece = null
	var piece: Node3D = _showcase_model(key) if key != "" else null
	if piece == null:
		return
	Ep2ArmoryRacks.make_solid(piece)
	var holder := Node3D.new()
	holder.add_child(piece)
	var bb: AABB = _bounds(piece)
	# fitted by its diagonal: a long gun is about the size it always was, and a bulky piece (the crate, a bush) still clears the case as it turns
	var s: float = 1.0 / maxf(bb.size.length(), 0.01)
	holder.scale = Vector3.ONE * s
	_case_min_z = maxf(0.72, bb.size.y * s * 0.5 / tan(deg_to_rad(_case_cam.fov * 0.5)) * 1.15 + 0.25)
	if key == Ep2ArmoryState.BOW:
		_case_min_z = maxf(_case_min_z, BOW_MIN_Z)
	piece.position = -bb.get_center()
	_case_turn.add_child(holder)
	_case_piece = holder


static func _bounds(root: Node3D) -> AABB:
	var out := AABB()
	var first: bool = true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var c: Node = m
		while c != null and c != root:
			if c is Node3D:
				xf = (c as Node3D).transform * xf
			c = c.get_parent()
		var b: AABB = xf * m.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out if not first else AABB(Vector3(-0.5, -0.1, -0.5), Vector3(1, 0.2, 1))


## The turning case is up only where there is room beside the cards.
func case_shown() -> bool:
	return size.x >= SIDE_CASE_MIN_W and not _short()


## Where the display case sits: right of the cards (an empty rect on a phone).
func showcase_rect() -> Rect2:
	if not case_shown():
		return Rect2()
	var case_w: float = _case_width()
	var case_h: float = minf(case_w * 0.86, _list_available())
	return Rect2(Vector2(_grid_left() + _list_width() + 18.0, _list_top()), Vector2(case_w, case_h))


## Host calls this before showing the panel.
func open_shop(armory_state: Ep2ArmoryState, coin_purse: int) -> void:
	state = armory_state
	purse = coin_purse
	if purse_of.is_valid():
		purse = int(purse_of.call(tender))
		# Open on a token he actually carries, including Episode 1 WBTC. Keep
		# his selected tender whenever it still has a balance; never convert coins.
		if purse == 0:
			for token in OPEN_ORDER:
				var balance: int = int(purse_of.call(token))
				if balance > purse:
					tender = token
					purse = balance
	index = 0
	grace = 0.25
	flash = ""
	_ensure_tab_buttons()                       # his tabs are touchable the frame the counter opens
	show()
	set_process(true)
	if _case_vp != null:
		_case_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sync_showcase()


func set_purse(coin_purse: int) -> void:
	purse = coin_purse
	queue_redraw()


## Re-read the balance of the tender now selected (each token is its own purse).
func _refresh_purse() -> void:
	if purse_of.is_valid():
		purse = int(purse_of.call(tender))
	queue_redraw()


func _choose(i: int) -> void:
	if i < 0 or i >= _catalogue().size():
		return
	index = i
	if grace <= 0.0:
		_buy()


func _buy() -> void:
	var item: Dictionary = _catalogue()[index]
	if not _available(item):
		purchase_result(str(item["id"]), false)
		return
	buy_requested.emit(str(item["id"]), _price(item), tender)


## The host reports the purchase outcome back so the panel can answer with leather and brass.
func purchase_result(item_id: String, ok: bool) -> void:
	var item: Dictionary = _item(item_id)
	if ok:
		flash = "UTAH: Our day-88 run. Cover it from the ridge." if item_id == Ep2ArmoryState.GATE_ITEM else "SOLD"
	elif not item.is_empty() and _lock_note(item_id) != "":
		flash = "BUY " + _lock_note(item_id).replace(" FIRST", "") + " FIRST"
	elif not item.is_empty() and purse < _price(item):
		flash = "NOT ENOUGH %s - IT TAKES %d" % [TENDER_NAMES.get(tender, tender.to_upper()), _price(item)]
	else:
		flash = "NOT FOR SALE"
	_flash_t = 5.0 if ok and item_id == Ep2ArmoryState.GATE_ITEM else 1.4
	queue_redraw()


func _owned(item: Dictionary) -> bool:
	var id: String = str(item["id"])
	match id:
		"sniper":
			return state != null and state.sniper_owned and not state.is_held(Ep2ArmoryState.BUFF)
		"river_gear":
			return state != null and state.river_gear
		"sniper_ammo":
			return state != null and state.sniper_rounds >= Ep2ArmoryState.RESERVE_CAP
	if Ep2ArmoryState.SHOP_GUNS.has(id):
		return state != null and state.owns(id) and not state.is_held(id)     # held by the Sheriff -> for sale again
	if Ep2ArmoryState.SHOP_AMMO.has(id):
		var gun_id: String = str(Ep2ArmoryState.SHOP_AMMO[id])
		return state != null and state.owns(gun_id) and (state.firearm(gun_id) as Ep2Winchester).reserve >= Ep2ArmoryState.RESERVE_CAP
	return false


func _available(item: Dictionary) -> bool:
	var id: String = str(item["id"])
	if state == null:
		return false
	if _owned(item):
		return false
	if _lock_note(id) != "":
		return false
	if id == "sniper_ammo" and not state.sniper_owned:
		return false
	if Ep2ArmoryState.SHOP_AMMO.has(id) and not state.owns(str(Ep2ArmoryState.SHOP_AMMO[id])):
		return false
	return purse >= _price(item)


func _process(delta: float) -> void:
	grace = maxf(0.0, grace - delta)
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
		if _flash_t == 0.0:
			flash = ""
	var view: Vector2 = get_viewport_rect().size
	var ui: float = view.x / 390.0 if view.x / view.y < 1.1 else 1.0
	scale = Vector2.ONE * ui
	size = view / ui
	if _tender_btn != null:
		var pr: Array = pay_rects()
		for k in PAY_BUTTONS.size():
			var pb: Button = _pay_btns[PAY_BUTTONS[k]]
			pb.position = (pr[k] as Rect2).position
			pb.size = (pr[k] as Rect2).size
		_tender_btn.position = (pr[2] as Rect2).position
		_tender_btn.size = (pr[2] as Rect2).size
	_ensure_tab_buttons()
	var shown_tabs: int = _tabs().size() if case_shown() else 0
	for t in _tab_btns.size():
		_tab_btns[t].visible = t < shown_tabs
		var tab_r: Rect2 = tab_rect(t)
		_tab_btns[t].position = tab_r.position
		_tab_btns[t].size = tab_r.size
	for i in _rows.size():
		_rows[i].position = row_rect(i).position
		_rows[i].size = row_rect(i).size
	if _case_box != null:
		var live: bool = is_visible_in_tree()
		_case_box.visible = live and showcase_key != "" and case_shown()
		if _case_vp != null:
			_case_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _case_box.visible else SubViewport.UPDATE_DISABLED
		if live:
			_sync_showcase()
			var r: Rect2 = showcase_rect().grow(-8.0) if case_shown() else Rect2(0.0, 0.0, 64.0, 64.0)
			r.size.y = maxf(24.0, r.size.y - CASE_CAPTION)
			_case_box.position = r.position
			_case_box.size = r.size
			if _case_cam != null:
				# frame a metre-long gun in any case shape: far enough that it spans the width, never closer than its height allows
				var aspect: float = r.size.x / maxf(r.size.y, 1.0)
				_case_cam.position.z = maxf(1.75 / maxf(aspect, 0.1), _case_min_z)
			if _case_turn != null and _case_piece != null:
				showcase_spin += SHOWCASE_SPEED * delta
				_case_turn.rotation.y += SHOWCASE_SPEED * delta
	queue_redraw()


func _case_width() -> float:
	return minf(400.0, size.x * 0.30)


## The cards' own width: all of a phone, or what the case leaves.
func _list_width() -> float:
	var room: float = size.x - 24.0 - (_case_width() + 34.0 if case_shown() else 0.0)
	var cols: float = float(_card_columns())
	return minf(room, cols * CARD_MAX.x + (cols - 1.0) * CARD_GAP)


func _grid_left() -> float:
	return (size.x - _list_width() - (_case_width() + 18.0 if case_shown() else 0.0)) * 0.5


func _card_columns() -> int:
	return mini(5 if _short() else 3, cards().size())


func _short() -> bool:
	return size.y < 520.0


## The top of the tabs: the heading and the purse line end here.
func _tabs_top() -> float:
	if _short():
		return size.y * 0.075 + 44.0 + 38.0          # the compact heading + the purse line, then the list
	return size.y * 0.075 + (44.0 if size.x < 650.0 else 58.0) + 42.0


## Columns are sized for the whole set (one strip on a wide screen), so a tab keeps its width as purchases add tabs beside it.
func _tab_columns() -> int:
	return WEAPON_TABS.size() if size.x >= TAB_WIDE_MIN else 3


func _tab_height() -> float:
	return 26.0 if _short() or _tab_columns() < WEAPON_TABS.size() else 32.0


## The height the tabs take, with the gap under them (0 when this panel has none).
func tabs_height() -> float:
	var n: int = _tabs().size()
	if n == 0 or not case_shown():
		return 0.0
	var rows: int = int(ceil(float(n) / float(_tab_columns())))
	return float(rows) * _tab_height() + float(rows - 1) * TAB_GAP + 8.0


func tab_rect(i: int) -> Rect2:
	var total: float = minf(1000.0, size.x - 40.0)
	var cols: int = maxi(1, _tab_columns())
	var w: float = (total - TAB_GAP * float(cols - 1)) / float(cols)
	var in_row: int = mini(cols, _tabs().size() - (i / cols) * cols)        # a short row (few owned) sits centred
	var x: float = (size.x - total) * 0.5 + float(cols - maxi(in_row, 1)) * (w + TAB_GAP) * 0.5 + float(i % cols) * (w + TAB_GAP)
	var y: float = _tabs_top() + float(i / cols) * (_tab_height() + TAB_GAP)
	return Rect2(Vector2(x, y), Vector2(w, _tab_height()))


func _list_top() -> float:
	return _tabs_top() + tabs_height()


func _list_available() -> float:
	return size.y * (0.95 if _short() else 0.93) - _list_top() - (30.0 if _short() else 64.0)


## A whole card: the weapon and the strip of its cartridges.
func card_rect(card: int) -> Rect2:
	var cols: int = _card_columns()
	var lines: int = ceili(float(cards().size()) / float(cols))
	var w: float = (_list_width() - CARD_GAP * float(cols - 1)) / float(cols)
	var h: float = minf((_list_available() - CARD_GAP * float(lines - 1)) / float(lines), CARD_MAX.y)
	return Rect2(_grid_left() + float(card % cols) * (w + CARD_GAP), _list_top() + float(card / cols) * (h + CARD_GAP), w, h)


## Where row `i` of the catalogue is tapped.
func row_rect(i: int) -> Rect2:
	var all: Array = cards()
	for card in all.size():
		if not (all[card] as Array).has(i):
			continue
		var r: Rect2 = card_rect(card)
		if int(all[card][1]) < 0:
			return r
		var strip: float = clampf(r.size.y * 0.28, AMMO_H.x, AMMO_H.y)
		if int(all[card][0]) == i:
			return Rect2(r.position, Vector2(r.size.x, r.size.y - strip - AMMO_GAP))
		return Rect2(Vector2(r.position.x, r.end.y - strip), Vector2(r.size.x, strip))
	return Rect2()


## The highlight to the nearest card or strip on that side of it.
func move_highlight(dir: Vector2) -> void:
	var from: Vector2 = row_rect(index).get_center()
	var best: int = index
	var best_d: float = INF
	for i in _catalogue().size():
		var to: Vector2 = row_rect(i).get_center() - from
		var along: float = to.dot(dir)
		if i == index or along < 4.0:
			continue
		var d: float = along + absf(to.dot(Vector2(dir.y, dir.x))) * 3.0
		if d < best_d:
			best_d = d
			best = i
	index = best


func _text(text: String, p: Vector2, font_size: int, color: Color = PAPER, centered: bool = false) -> void:
	if centered:
		p.x -= FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5
	draw_string(FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _leather(rect: Rect2, color: Color, selected: bool = false, studs: bool = true) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = BRASS if selected else Color("765839")
	style.set_border_width_all(2 if selected else 1)
	style.set_corner_radius_all(9)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 12
	draw_style_box(style, rect)
	if not studs:
		return
	var inner := rect.grow(-9)
	draw_rect(inner, Color(0.7, 0.5, 0.29, 0.28), false, 1)
	for p in [rect.position + Vector2(16, 16), Vector2(rect.end.x - 16, rect.position.y + 16), rect.end - Vector2(16, 16), Vector2(rect.position.x + 16, rect.end.y - 16)]:
		draw_circle(p, 3, BRASS)
		draw_circle(p + Vector2(-0.7, -0.7), 1, PAPER)


func _draw() -> void:
	if state == null:
		return
	var rows: Array = _catalogue()
	var compact: bool = size.x < 650.0 or _short()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.024, 0.016, 0.86))
	var mid: float = size.x * 0.5
	var top: float = size.y * 0.075
	_text(heading_small, Vector2(mid, top - 12), 14 if compact else 18, BRASS, true)
	_text(heading, Vector2(mid, top + (22 if compact else 34)), 25 if compact else 40, PAPER, true)
	var line_y: float = top + (44 if compact else 58)
	draw_line(Vector2(mid - minf(220, size.x * 0.34), line_y), Vector2(mid - 14, line_y), BRASS, 1)
	draw_line(Vector2(mid + 14, line_y), Vector2(mid + minf(220, size.x * 0.34), line_y), BRASS, 1)
	draw_colored_polygon(PackedVector2Array([Vector2(mid, line_y - 5), Vector2(mid + 5, line_y), Vector2(mid, line_y + 5), Vector2(mid - 5, line_y)]), BRASS)
	var pr: Array = pay_rects()
	var pill_h: float = 26.0 if compact else 30.0
	for k in 3:
		var t: String = str(PAY_BUTTONS[k]) if k < 2 else (tender if MORE_TENDERS.has(tender) else "")
		var on: bool = t != "" and t == tender
		var pill := Rect2((pr[k] as Rect2).position, Vector2((pr[k] as Rect2).size.x, pill_h))
		_leather(pill, LEATHER if on else LEATHER_DIM, on)
		var words: String = ("%s  %d" % [TENDER_NAMES[t], _balance(t)]) if t != "" else "MORE"
		if k == 2: words += "  ▸"
		_text(words, pill.position + Vector2(pill.size.x * 0.5, pill_h * 0.5 + (4.0 if compact else 5.0)), 12 if compact else 15, BRASS if on else PAPER, true)
	var picked_tab: int = active_tab()
	var tabs: Array = _tabs() if case_shown() else []
	for t in tabs.size():
		var tab_r: Rect2 = tab_rect(t)
		var box := StyleBoxFlat.new()
		box.bg_color = LEATHER if t == picked_tab else LEATHER_DIM
		box.border_color = BRASS if t == picked_tab else Color("765839")
		box.set_border_width_all(2 if t == picked_tab else 1)
		box.set_corner_radius_all(6)
		draw_style_box(box, tab_r)
		var tab_font: int = 9 if tab_r.size.x < 80.0 else (10 if compact else 12)
		while tab_font > 8 and FONT.get_string_size(str(tabs[t]["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, tab_font).x > tab_r.size.x - 8.0:
			tab_font -= 1
		# every tab is a weapon he has (the mystery rule), so none is drawn as locked, whatever the counter's chain says about its row
		_text(str(tabs[t]["label"]), Vector2(tab_r.get_center().x, tab_r.get_center().y + float(tab_font) * 0.36), tab_font, PAPER, true)
	if showcase_key != "" and case_shown():
		var case_rect: Rect2 = showcase_rect()
		_leather(case_rect, LEATHER_DIM, true)
		var shown: String = ""
		var shown_tab: Dictionary = _tab_for_key(showcase_key)
		if not shown_tab.is_empty() and str(shown_tab["row"]) == "":
			shown = str(shown_tab["label"]) + "  ·  IN HAND"           # sold nowhere: named by its tab, never by the highlighted row
		elif index >= 0 and index < rows.size():
			shown = str(rows[index]["name"])
		_text(shown, Vector2(case_rect.get_center().x, case_rect.end.y - 9.0), 11 if compact else 13, BRASS, true)
	for i in rows.size():
		_draw_item(i, rows[i], compact)
	var grid_end: float = card_rect(cards().size() - 1).end.y
	var footer: float = grid_end + (17.0 if _short() else 24.0)
	if _short():
		# a short screen keeps only what matters under the list: the sale's answer (the hint line stays at the bottom)
		if flash != "":
			_text(flash, Vector2(mid, footer), 11 if compact else 14, BRASS, true)
	else:
		# few cards end beside the case: these lines sit under the cards, not behind the case
		var foot_x: float = _grid_left() + _list_width() * 0.5 if case_shown() and footer < showcase_rect().end.y else mid
		_text(footer_a, Vector2(foot_x, footer), 11, BRASS, true)
		_text(footer_b, Vector2(foot_x, footer + 19), 11, PAPER, true)
		if flash != "":
			_text(flash, Vector2(foot_x, footer + 44), 11 if compact else 14, BRASS, true)
	_text("Click what you want  ·  or arrows and E  ·  Esc leaves" if TouchUi.keys_shown() else "Tap what you want to buy",
		Vector2(mid, size.y - (8.0 if _short() else 24.0)), 10 if compact else 12, BRASS, true)


## One thing for sale: a weapon's card (name, picture, price) or the strip of its cartridges.
func _draw_item(i: int, item: Dictionary, compact: bool) -> void:
	var rect: Rect2 = row_rect(i)
	var id: String = str(item["id"])
	var picked: bool = i == index
	var owned: bool = _owned(item)
	var can: bool = _available(item)
	var strip: bool = cards().any(func(c: Array) -> bool: return int(c[1]) == i)
	_leather(rect, LEATHER if picked else LEATHER_DIM, picked, false)
	var ink: Color = PAPER if can or owned else CLOSED.lightened(0.25)
	var left: float = rect.position.x + 9.0
	var wide: float = rect.size.x - 18.0
	var price: String = "OWNED" if owned else "%d %s" % [_price(item), TENDER_NAMES.get(tender, tender.to_upper())]
	if owned and strip:
		price = "FULL"
	var price_fs: int = 12 if compact else 15
	var price_w: float = FONT.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, price_fs).x
	var why: String = "" if owned else _lock_note(id)
	if strip:
		var cy: float = rect.get_center().y
		_fit(str(item["note"]) if rect.size.x > 170.0 else "+%d" % int(item["rounds"]), Vector2(left, cy + 4.0), 11 if compact else 13, wide - price_w - 8.0, ink)
		_text(price, Vector2(rect.end.x - 9.0 - price_w, cy + 5.0), price_fs, BRASS if can else ink)
		return
	_fit(str(item["name"]), Vector2(left, rect.position.y + (15.0 if compact else 20.0)), 13 if compact else 16, wide, ink)
	var foot: float = rect.end.y - (7.0 if compact else 9.0)
	_text(price, Vector2(left, foot), price_fs, BRASS if can or owned else ink)
	if why != "":
		var room: float = wide - price_w - 6.0
		var fs: int = _fitting(why, 9 if compact else 11, room)
		_text(why, Vector2(rect.end.x - 9.0 - FONT.get_string_size(why, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, foot), fs, ink)
	var art: Texture2D = _card_art(id)
	if art == null:
		return
	var top: float = rect.position.y + (19.0 if compact else 26.0)
	var box := Rect2(left, top, wide, foot - float(price_fs) - 2.0 - top)
	if rect.size.x > 200.0:                          # a wide card: the picture stands beside the price
		var low: float = foot - 13.0 if why != "" else rect.end.y - 5.0
		box = Rect2(left + price_w + 8.0, top - 6.0, wide - price_w - 8.0, low - top + 6.0)
	if box.size.y < 12.0:
		return
	var k: float = minf(box.size.x / art.get_width(), box.size.y / art.get_height())
	var drawn: Vector2 = Vector2(art.get_width(), art.get_height()) * k
	draw_texture_rect(art, Rect2(box.get_center() - drawn * 0.5, drawn), false, Color.WHITE if can or owned else Color(1, 1, 1, 0.55))


func _fitting(words: String, font_size: int, wide: float) -> int:
	while font_size > 7 and FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > wide:
		font_size -= 1
	return font_size


func _fit(words: String, p: Vector2, font_size: int, wide: float, color: Color) -> void:
	_text(words, p, _fitting(words, font_size, wide), color)


## One step through the tender ring. The keyboard's Tab and the tappable purse
## strip both land here, so there is exactly one place that decides what a step means.
func pick_tender(t: String) -> void:
	tender = t
	_refresh_purse()


## MORE: the next of the other tokens (ETH -> SOL -> TITANX -> ETH); from BTC or WBTC it starts at ETH.
func _more_tender() -> void:
	var i: int = MORE_TENDERS.find(tender)
	pick_tender(str(MORE_TENDERS[(i + 1) % MORE_TENDERS.size()]))


func _pay_button(node_name: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for style in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	add_child(b)
	move_child(b, 0)                               # finger-sized, reaching under the first rows: a row or a tab wins where they overlap
	return b


## The three pay buttons' rects (BTC, WBTC, MORE), centred under the heading.
func pay_rects() -> Array:
	var compact: bool = size.x < 650.0 or _short()
	var line_y: float = size.y * 0.075 + (44.0 if compact else 58.0)
	var w_pay: float = 118.0 if compact else 170.0
	var w_more: float = 92.0 if compact else 130.0
	var gap: float = 8.0 if compact else 12.0
	var x: float = (size.x - (w_pay * 2.0 + w_more + gap * 2.0)) * 0.5
	var y: float = line_y + 4.0
	return [Rect2(x, y, w_pay, 64.0), Rect2(x + w_pay + gap, y, w_pay, 64.0), Rect2(x + (w_pay + gap) * 2.0, y, w_more, 64.0)]


func _balance(t: String) -> int:
	return int(purse_of.call(t)) if purse_of.is_valid() else (purse if t == tender else 0)


func _cycle_tender(k: int) -> void:
	tender = TENDERS[(TENDERS.find(tender) + k + TENDERS.size()) % TENDERS.size()]
	_refresh_purse()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	for way in [["ui_down", "move_down", Vector2.DOWN], ["ui_up", "move_up", Vector2.UP], ["ui_left", "move_left", Vector2.LEFT],
			["ui_right", "move_right", Vector2.RIGHT]]:
		if event.is_action_pressed(way[0]) or (InputMap.has_action(way[1]) and event.is_action_pressed(way[1])):
			move_highlight(way[2])
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_focus_next"):
		_cycle_tender(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		if grace <= 0.0:
			_buy()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		for i in _rows.size():
			if _rows[i].get_global_rect().has_point((event as InputEventMouseMotion).position):
				index = i


## The item's price in the selected tender (its BTC price at Ep2ArmoryState.TOKENS_PER_BTC).
func _price(item: Dictionary) -> int:
	return Ep2ArmoryState.price_in(int(item.get("price", 0)), tender)
