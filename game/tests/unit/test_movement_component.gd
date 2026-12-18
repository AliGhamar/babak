extends GutTest

## Unit tests for MovementComponent (pure velocity math, no physics needed).

const MovementComponentScript := preload("res://scripts/components/movement_component.gd")

var _m: MovementComponent


func before_each() -> void:
	_m = add_child_autofree(MovementComponentScript.new())


func test_accelerates_toward_direction() -> void:
	var v := _m.apply_movement(Vector2.ZERO, Vector2.RIGHT, 0.1)
	assert_gt(v.x, 0.0)
	assert_eq(v.y, 0.0)


func test_caps_at_max_speed() -> void:
	var v := Vector2.ZERO
	for i in range(600):  # plenty of time at 1/60 delta
		v = _m.apply_movement(v, Vector2.RIGHT, 1.0 / 60.0)
	assert_almost_eq(v.length(), _m.max_speed, 0.01)


func test_friction_decays_velocity() -> void:
	var v := Vector2.RIGHT * _m.max_speed
	v = _m.apply_movement(v, Vector2.ZERO, 0.1)
	assert_lt(v.length(), _m.max_speed)
	var v2 := Vector2.ZERO
	for i in range(600):
		v2 = _m.apply_movement(v2, Vector2.ZERO, 1.0 / 60.0)
	assert_almost_eq(v2.length(), 0.0, 0.01)


func test_diagonal_direction_is_normalized() -> void:
	var v := Vector2.ZERO
	for i in range(600):
		v = _m.apply_movement(v, Vector2(1, 1), 1.0 / 60.0)
	assert_almost_eq(v.length(), _m.max_speed, 0.01, "diagonal speed must not exceed max_speed")


func test_moved_signal_emitted() -> void:
	watch_signals(_m)
	_m.apply_movement(Vector2.ZERO, Vector2.RIGHT, 0.1)
	assert_signal_emitted(_m, "moved")
