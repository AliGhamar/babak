extends GutTest

## Unit tests for the base Enemy scene composition and stats application.

const ENEMY_SCENE := preload("res://scenes/actors/enemy.tscn")
const DIV := preload("res://resources/enemies/div.tres")


func test_scene_composition_and_stats_applied() -> void:
	var enemy := add_child_autofree(ENEMY_SCENE.instantiate()) as Enemy
	assert_not_null(enemy.stats, "enemy scene must ship with a stats resource")
	assert_eq(enemy.stats.display_name, "Div")
	assert_eq(enemy.health.max_health, DIV.max_health, "stats.max_health must be applied")
	assert_eq(enemy.movement.max_speed, DIV.speed, "stats.speed must be applied")
	assert_true(enemy.is_in_group("enemies"))


func test_take_damage_reduces_health() -> void:
	var enemy := add_child_autofree(ENEMY_SCENE.instantiate()) as Enemy
	watch_signals(enemy.health)
	enemy.take_damage(1.0)
	assert_eq(enemy.health.health, 2.0)
	assert_signal_emitted(enemy.health, "damaged")


func test_dies_and_emits_died_signal() -> void:
	var enemy := add_child_autofree(ENEMY_SCENE.instantiate()) as Enemy
	watch_signals(enemy)
	enemy.take_damage(99.0)
	assert_signal_emitted_with_parameters(enemy, "died", [enemy])
	assert_true(enemy.is_queued_for_deletion(), "dead enemy must free itself")
