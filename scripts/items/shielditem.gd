extends ItemBase

func collect(player: PlayerControllerBase) -> void:
	var display := nombre if not nombre.is_empty() else item_id.capitalize()
	player.store_item(item_id, display, duracion)
	emit_item_collected()
	queue_free()
