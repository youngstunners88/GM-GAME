class_name Ep2BudPatchShop
extends Ep2ArmoryShop


func _init() -> void:
	heading_small = "DUDE'S PATCH"
	heading = "CHILL BUDS"
	footer_a = "GROWN RIGHT HERE ON THE RANCH  ·  STORED IN YOUR TABS"
	footer_b = "ONE BUD BRINGS BACK ALL THREE HEARTS"


func _catalogue() -> Array:
	return Ep2BudPatch.STOCK


func _item(id: String) -> Dictionary:
	return Ep2BudPatch.item(id)


func _owned(_item_row: Dictionary) -> bool:
	return false


func _available(item: Dictionary) -> bool:
	return purse >= int(item["price"])


## The patch has no weapon tabs and nothing in it waits on the Armory's chain.
func _tabs() -> Array:
	return []


func _lock_note(_id: String) -> String:
	return ""


func _card_art(_id: String) -> Texture2D:
	var bud: Texture2D = _kept(Ep2Extras.PATCH_BUD_ICON)
	return bud if bud != null else Ep2WeaponSelector.BUD_ICON


func _showcase_key_for(_item_row: Dictionary) -> String:
	return "chill_bud"


func _showcase_model(_key: String) -> Node3D:
	if Ep2Extras.has(Ep2Extras.PATCH_FROST):
		var frost: Node3D = (load(Ep2Extras.PATCH_FROST) as PackedScene).instantiate() as Node3D
		for mi in frost.find_children("*", "MeshInstance3D", true, false):
			Ep2BudPatch._dress_plant(mi as MeshInstance3D, false)
		return frost
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.30, 0.58, 0.22)
	leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bud_mat := StandardMaterial3D.new()
	bud_mat.albedo_color = Color(0.52, 0.70, 0.30)
	return Ep2BudPatch._plant(Ep2BudPatch._leaflet(), leaf_mat, bud_mat, 0.6, 0.0)


## Drawn without an armory state (the base panel draws nothing until one is bound).
func open_patch(coin_purse: int) -> void:
	open_shop(Ep2ArmoryState.new(), coin_purse)
