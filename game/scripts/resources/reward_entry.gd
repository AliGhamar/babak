class_name RewardEntry
extends Resource

## One possible room-clear reward and how likely it is.
## `type` is one of: "verse", "coin", "seed", "footnote" (GAME_DESIGN.md §3).

@export var type: String = "coin"
@export var weight: float = 1.0
@export var min_amount: int = 1
@export var max_amount: int = 1
