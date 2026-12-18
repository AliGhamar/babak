class_name MovementComponent
extends Node

## Pure movement math for top-down actors: accelerate toward the input
## direction at `acceleration`, decay toward zero at `friction`.
## Deliberately physics-free so it is unit-testable headlessly.

signal moved(velocity: Vector2)

@export var max_speed: float = 220.0
@export var acceleration: float = 1400.0
@export var friction: float = 1800.0


func apply_movement(current_velocity: Vector2, direction: Vector2, delta: float) -> Vector2:
	var desired := direction.limit_length(1.0) * max_speed
	var rate := acceleration if desired.length() > 0.0 else friction
	var result := current_velocity.move_toward(desired, rate * delta)
	moved.emit(result)
	return result
