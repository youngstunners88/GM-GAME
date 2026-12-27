extends SceneTree
## Starts heist_film_web_driver.gd inside the shipped web build. Run by scripts/ep2-heist-film-web-probe.mjs.

func _initialize() -> void:
	await process_frame
	root.add_child((load("/tmp/heist_driver.gd") as GDScript).new())
