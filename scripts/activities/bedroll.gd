extends RigidBody3D
## A bedroll from Nell's shop. Hold it and press F at night to sleep wherever
## you are (not in water). Sleeping out in the open has its own reward.


func on_use(player: Player) -> void:
	if not TimeManager.is_between(19.0, 6.0):
		EventBus.notify.emit("It's not bedtime yet. You give the bedroll a hopeful pat anyway.")
		return
	if player.water_depth() > 0.3:
		EventBus.notify.emit("Not here. Everything would get soggy.")
		return
	# Out under the open sky? (Nothing overhead for ten metres.)
	var from := player.global_position + Vector3(0, 2.0, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 12, 0), 1, [player.get_rid()])
	var outdoors := player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	EventBus.fade_transition.emit(func() -> void:
		TimeManager.skip_to_hour(7.0)
		SaveGame.save_game())
	if outdoors:
		EventBus.notify.emit("You roll out the bedroll, count the stars until you lose count, and wake to birdsong. Day %d." % (TimeManager.day + 1))
		DiscoveryManager.find_secret("under_stars")
	else:
		EventBus.notify.emit("You curl up on the bedroll. Not the comfiest night, but a night. Day %d." % (TimeManager.day + 1))
