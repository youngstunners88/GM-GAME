extends Node3D
## Two whole rides, start to finish: his root never hops, he faces the horse's head all the way round, and he ends on the ground at
## the stirrup he left from.
func _ready() -> void:
	var yard: Ep2StableYard = Ep2StableYard.build(self, [], [])
	var dude: Ep2TownFolk = yard.actors[0]
	var far := Vector3(6, 0, 1222)
	var failures := 0
	for cycle in 2:
		dude.place(yard.rider.stand())
		dude.rotation.y = yard.rider.stand_yaw()
		yard._begin_mount()
		var max_jump := 0.0
		var max_turn := 0.0
		var min_dot := 1.0
		var ridden := false
		for frame in 9000:
			var before: Vector3 = dude.position
			var yaw: float = dude.rotation.y
			yard.step(1.0 / 60.0, far)
			max_jump = maxf(max_jump, before.distance_to(dude.position))
			max_turn = maxf(max_turn, absf(wrapf(dude.rotation.y - yaw, -PI, PI)))
			if yard._ride_state == "ride":
				ridden = true
				min_dot = minf(min_dot, dude.basis.z.normalized().dot(yard.horses[0].basis.x.normalized()))
			elif yard._ride_state == "": break
		var home: float = dude.position.distance_to(yard.rider.stand())
		var ok: bool = ridden and yard._ride_state == "" and home < 0.02 and min_dot > 0.999 and max_jump < 0.03 and max_turn < 0.05
		print("MOUNT_CYCLE ", cycle, " ", ok, " max_step=", max_jump, " max_yaw=", max_turn, " forward=", min_dot, " home=", home)
		if not ok: failures += 1
	print("EP2_MOUNT_ALIGNMENT: ALL PASS" if failures == 0 else "EP2_MOUNT_ALIGNMENT: FAILED")
	get_tree().quit(failures)
