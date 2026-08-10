extends ItemBase

@export var speed_bonus := 8.0

func collect(player: PlayerControllerBase) -> void:
	var display := nombre if not nombre.is_empty() else item_id.capitalize()
	player.store_item(item_id, display, duracion, speed_bonus)
	emit_item_collected()
	queue_free()
