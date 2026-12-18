class_name RoomData
extends Resource

## Data-driven room configuration: display name, play-area size, enemy
## spawn table, and the room-clear reward table. Room scenes stay generic;
## everything tunable lives here.

@export var display_name: String = "Room"
@export var room_size: Vector2 = Vector2(480, 270)
@export var spawns: Array[SpawnEntry] = []
@export var reward_table: RewardTable
## Optional one-line hint shown inside the room (prologue tutorial,
## GAME_DESIGN.md §2 floor 0). Empty string = no label.
@export var tutorial_text: String = ""
## Conveyor-belt hazards built by the Room as children (GAME_DESIGN.md §2
## floor 1, Zahhak's Kitchens). Positions/sizes are room-local.
@export var conveyor_belts: Array[ConveyorBeltData] = []
## Forge-anvil hazards built by the Room as children (GAME_DESIGN.md §2
## floor 2, Kaveh's Forge). Positions are room-local.
@export var forge_anvils: Array[ForgeAnvilData] = []


func total_enemy_count() -> int:
        var total := 0
        for entry in spawns:
                total += entry.count
        return total
