class_name SpawnEntry
extends Resource

## One enemy group in a room: which archetype, how many, and which scene
## embodies it. `scene` stays null for regular enemies (Room falls back to
## the generic enemy scene); boss rooms point it at a boss scene whose root
## script extends Enemy, so room bookkeeping works unchanged. `at` optionally
## pins the spawn position in room-local coordinates (Vector2.INF, the
## default, lets the Room pick a random spot) — used to anchor bosses to
## their furniture, e.g. the Hungry Serpent beside the feed conveyor.

@export var stats: EnemyStats
@export var count: int = 1
@export var scene: PackedScene
@export var at: Vector2 = Vector2.INF
