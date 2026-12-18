extends GutTest

## Integration tests: autoloads registered in project.godot exist and respond.

const GameStateManagerScript := preload("res://scripts/managers/game_state_manager.gd")
const SaveManagerScript := preload("res://scripts/managers/save_manager.gd")


func test_game_state_autoload_exists() -> void:
	var gs := get_node_or_null("/root/GameState")
	assert_not_null(gs, "GameState autoload missing from /root")
	assert_is(gs, GameStateManagerScript)


func test_save_manager_autoload_exists() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	assert_not_null(sm, "SaveManager autoload missing from /root")
	assert_is(sm, SaveManagerScript)


func test_autoloads_are_operational() -> void:
	var gs: GameStateManager = get_node("/root/GameState")
	var sm: Node = get_node("/root/SaveManager")
	gs.add_score(7)
	assert_eq(gs.score, 7, "autoload must be the live, functional instance")
	gs.reset_run()
	assert_eq(sm.SCHEMA_VERSION, 1)
