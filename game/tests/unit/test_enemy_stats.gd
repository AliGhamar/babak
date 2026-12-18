extends GutTest

## Unit tests for EnemyStats resources: proof that archetypes are data-driven.

const STATS_SCRIPT := preload("res://scripts/resources/enemy_stats.gd")
const DIV := preload("res://resources/enemies/div.tres")
const IMP := preload("res://resources/enemies/bureaucratic_imp.tres")


func test_div_stats_load() -> void:
	assert_eq(DIV.get_script(), STATS_SCRIPT)
	assert_eq(DIV.display_name, "Div")
	assert_eq(DIV.max_health, 3.0)
	assert_eq(DIV.speed, 60.0)
	assert_eq(DIV.touch_damage, 0.5)
	assert_eq(DIV.score_value, 10)


func test_imp_stats_load_and_differ_from_div() -> void:
	assert_eq(IMP.get_script(), STATS_SCRIPT)
	assert_eq(IMP.display_name, "Bureaucratic Imp")
	assert_eq(IMP.max_health, 1.0)
	assert_lt(IMP.max_health, DIV.max_health, "imp is weaker than div")
	assert_gt(IMP.speed, DIV.speed, "imp is faster than div")
	assert_eq(IMP.score_value, 5)


func test_default_stats_resource_is_valid() -> void:
	var fresh := STATS_SCRIPT.new()
	assert_gt(fresh.max_health, 0.0)
	assert_gt(fresh.speed, 0.0)
	assert_gt(fresh.aggro_range, 0.0)
