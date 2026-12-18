extends GutTest

## Unit tests for TearProjectile (pomegranate-seed tears).

const TearScript := preload("res://scripts/actors/tear.gd")
const TearScene := preload("res://scenes/actors/tear.tscn")

var _tear: TearProjectile


func before_each() -> void:
	_tear = add_child_autofree(TearScript.new())


func test_setup_normalizes_direction() -> void:
	_tear.setup(Vector2(0, -5))
	assert_almost_eq(_tear.direction.length(), 1.0, 0.001)
	assert_almost_eq(_tear.direction.y, -1.0, 0.001)


func test_setup_zero_direction_falls_back_to_right() -> void:
	_tear.setup(Vector2.ZERO)
	assert_eq(_tear.direction, Vector2.RIGHT)


func test_setup_overrides_damage_and_speed() -> void:
	_tear.setup(Vector2.RIGHT, 3.0, 500.0)
	assert_eq(_tear.damage, 3.0)
	assert_eq(_tear.speed, 500.0)


func test_step_moves_along_direction() -> void:
	_tear.setup(Vector2.RIGHT)
	var alive := _tear.step(0.5)
	assert_true(alive)
	assert_almost_eq(_tear.position.x, 160.0, 0.01, "320 speed * 0.5s = 160px")
	assert_almost_eq(_tear.position.y, 0.0, 0.01)


func test_step_expires_after_max_range_and_emits_once() -> void:
	watch_signals(_tear)
	_tear.setup(Vector2.RIGHT)  # max_range 320
	assert_true(_tear.step(0.5))    # 160px
	assert_true(_tear.step(0.4))    # 288px
	var alive := _tear.step(0.2)    # 352px -> expired
	assert_false(alive)
	assert_signal_emitted(_tear, "expired")
	assert_signal_emit_count(_tear, "expired", 1)
	assert_false(_tear.step(0.2), "expired tear stays expired")


func test_scene_instantiates_as_tear() -> void:
	var tear := TearScene.instantiate() as TearProjectile
	assert_not_null(tear, "tear.tscn must instantiate")
	assert_is(tear, TearProjectile)
	tear.free()
