class_name EnemyStats
extends Resource

## Data-driven stats for one enemy archetype (Div, ghoul, imp, ...).
## All tunable numbers live here per ARCHITECTURE.md — never in enemy scripts.

@export var display_name: String = "Div"
@export var max_health: float = 3.0
@export var speed: float = 60.0
@export var touch_damage: float = 0.5
@export var aggro_range: float = 420.0
@export var score_value: int = 10
## Soft-push weight vs Babak (TASKS.md T5.8): how much this enemy yields
## when the player pushes through it, and how hard it crowds him in return.
## 1.0 is Babak's own weight; light enemies (<1) get shoved aside easily,
## heavy ones (>1) crowd him harder and barely budge.
@export var weight: float = 1.0
