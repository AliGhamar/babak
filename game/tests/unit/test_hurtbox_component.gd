extends GutTest

## Unit tests for HurtboxComponent forwarding damage to HealthComponent.

const HurtboxScript := preload("res://scripts/components/hurtbox_component.gd")
const HealthScript := preload("res://scripts/components/health_component.gd")

var _health: HealthComponent
var _hurtbox: HurtboxComponent


func before_each() -> void:
	_health = add_child_autofree(HealthScript.new())
	_hurtbox = add_child_autofree(HurtboxScript.new())
	_hurtbox.health_component = _health


func test_take_hit_forwards_to_health() -> void:
	watch_signals(_health)
	_hurtbox.take_hit(2.0)
	assert_eq(_health.health, 2.0)
	assert_signal_emitted(_health, "damaged")


func test_take_hit_without_health_component_is_safe() -> void:
	_hurtbox.health_component = null
	_hurtbox.take_hit(2.0)  # must not crash
	pass_test("take_hit without health component did not crash")


func test_hit_received_signal_carries_amount_and_source() -> void:
	watch_signals(_hurtbox)
	var src := Node.new()
	autofree(src)
	_hurtbox.take_hit(1.5, src)
	assert_signal_emitted_with_parameters(_hurtbox, "hit_received", [1.5, src])
