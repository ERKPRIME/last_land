extends Node

signal player_died
signal score_updated(score)
signal distance_updated(distance)
signal item_collected(item_id, display_name, duration) # <- NUEVA
signal item_stored(item_id, display_name)
signal item_used(item_id)
signal effect_started(item_id, duration)
signal effect_ended(item_id)
signal checkpoint_reached(checkpoint_id)
signal camera_shake(intensity)
signal shield_changed(active)

signal game_started
signal game_paused
signal game_resumed
signal game_over
signal game_won
signal game_state_changed(state)
