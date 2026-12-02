class_name MinigameBase
extends RefCounted
## Abstrakte Basisklasse für Minispiele in der Party-Suite.
## Headless-fähig, deterministisch und unabhängig vom SceneTree für Unit-Tests.

enum State { READY, RUNNING, FINISHED }

var state: State = State.READY
var time_limit_s: float = 45.0
var time_elapsed_s: float = 0.0


func start_round() -> void:
	state = State.RUNNING
	time_elapsed_s = 0.0


func update(_dt: float) -> void:
	pass


func is_round_over() -> bool:
	return state == State.FINISHED


func time_remaining_s() -> float:
	return maxf(0.0, time_limit_s - time_elapsed_s)


func get_scores() -> Dictionary:
	return {}


func get_winner_ids() -> Array[int]:
	return []


func winners() -> Array[int]:
	return get_winner_ids()


func set_player_input(_player_id: int, _move: Vector2, _action_a: bool = false, _action_a_just: bool = false, _action_b_just: bool = false) -> void:
	pass


func get_player_alive(_player_id: int) -> bool:
	return true


func get_player_score(player_id: int) -> int:
	return int(get_scores().get(player_id, 0))


func get_player_meter(player_id: int) -> float:
	return 1.0 if get_player_alive(player_id) else 0.0


func get_announcement_text() -> String:
	return ""


func get_stat_key() -> String:
	return ""
