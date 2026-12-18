class_name FloorData
extends Resource

## Data-driven floor configuration (GAME_DESIGN.md §2-§3): room template
## pools plus the "next page" options offered once the boss falls.
## A generated floor holds 1 start + N normal + 1 treasure (when set)
## + 1 boss room, so N between 3 and 5 yields the designed 6-8 rooms.

@export var display_name: String = "Floor"
@export var min_normal_rooms: int = 3
@export var max_normal_rooms: int = 5
@export var start_room: RoomData
@export var normal_rooms: Array[RoomData] = []
@export var treasure_room: RoomData
@export var boss_room: RoomData
@export var next_floor_options: Array[FloorData] = []
## Meta-unlocks granted when this floor's boss room clears (GAME_DESIGN.md
## §2 "Unlocks" column). Verse ids point at resources/verses/*.tres;
## `unlock_ability` names one ability ("dash" for the prologue).
## A consumer (UnlockApplier) applies them via GameStateManager.
@export var unlocks: Array[String] = []
@export var unlock_ability: String = ""


## Structural sanity used by FloorMap.generate before touching the rng.
func is_valid() -> bool:
	if boss_room == null:
		return false
	if min_normal_rooms < 0 or max_normal_rooms < min_normal_rooms:
		return false
	if min_normal_rooms > 0 and normal_rooms.is_empty():
		return false
	return true


func min_total_rooms() -> int:
	return 1 + maxi(min_normal_rooms, 0) + (1 if treasure_room != null else 0) + 1


func max_total_rooms() -> int:
	return 1 + maxi(max_normal_rooms, 0) + (1 if treasure_room != null else 0) + 1
