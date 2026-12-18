extends GutTest

## Unit tests for HealthComponent (clay-jug hearts).

const HealthComponentScript := preload("res://scripts/components/health_component.gd")

var _hp: HealthComponent


func before_each() -> void:
	_hp = add_child_autofree(HealthComponentScript.new())


func test_initializes_full() -> void:
	assert_eq(_hp.health, 4.0)
	assert_false(_hp.is_dead())


func test_damage_reduces_and_emits() -> void:
	watch_signals(_hp)
	_hp.apply_damage(1.5)
	assert_eq(_hp.health, 2.5)
	assert_signal_emitted_with_parameters(_hp, "damaged", [1.5, 2.5])


func test_overkill_clamps_and_dies_once() -> void:
	watch_signals(_hp)
	_hp.apply_damage(99.0)
	assert_eq(_hp.health, 0.0)
	assert_true(_hp.is_dead())
	assert_signal_emit_count(_hp, "died", 1)
	_hp.apply_damage(5.0)  # hitting a dead jug does nothing
	assert_signal_emit_count(_hp, "died", 1)


func test_heal_clamps_at_max() -> void:
	watch_signals(_hp)
	_hp.apply_damage(2.0)
	_hp.heal(1.0)
	assert_eq(_hp.health, 3.0)
	_hp.heal(10.0)
	assert_eq(_hp.health, 4.0, "healing must clamp at max_health")


func test_heal_rejected_when_dead() -> void:
	watch_signals(_hp)
	_hp.apply_damage(4.0)
	_hp.heal(2.0)
	assert_eq(_hp.health, 0.0, "dead jugs stay dead; revive is patron/item logic")


func test_repair_full_and_set_max() -> void:
	_hp.apply_damage(3.0)
	_hp.repair_full()
	assert_eq(_hp.health, 4.0)
	watch_signals(_hp)
	_hp.set_max_health(6.0)
	assert_eq(_hp.max_health, 6.0)
	assert_eq(_hp.health, 6.0)
	assert_signal_emitted(_hp, "max_health_changed")


func test_non_positive_amounts_are_ignored() -> void:
	watch_signals(_hp)
	_hp.apply_damage(-2.0)
	_hp.apply_damage(0.0)
	assert_eq(_hp.health, 4.0)
	assert_signal_emit_count(_hp, "damaged", 0)
