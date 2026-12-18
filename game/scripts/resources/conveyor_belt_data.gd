class_name ConveyorBeltData
extends Resource

## Data for one conveyor-belt hazard (GAME_DESIGN.md §2 floor 1, Zahhak's
## Kitchens): a rectangular strip of floor that drags any body on it along
## `direction` at `speed`. `size.x` is the belt length along its direction,
## `size.y` the belt width. All numbers live here per ARCHITECTURE.md —
## the belt scene/script stays generic.

@export var position: Vector2 = Vector2.ZERO
@export var size: Vector2 = Vector2(220.0, 44.0)
@export var direction: Vector2 = Vector2.RIGHT
@export var speed: float = 60.0


## Zero direction or zero speed make an inert strip (still walkable
## decoration, still a valid loaf rest point).
func belt_velocity() -> Vector2:
	if speed <= 0.0 or direction == Vector2.ZERO:
		return Vector2.ZERO
	return direction.normalized() * speed
