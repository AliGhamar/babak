extends GutTest

## Unit tests for RoomData/SpawnEntry resources and the example room .tres files.

const RoomDataScript := preload("res://scripts/resources/room_data.gd")
const SPAWN_ENTRY := preload("res://scripts/resources/spawn_entry.gd")
const REWARD_TABLE := preload("res://scripts/resources/reward_table.gd")
const DIV_AMBUSH := preload("res://resources/rooms/div_ambush.tres")
const VESTIBULE := preload("res://resources/rooms/quiet_vestibule.tres")
const DIV := preload("res://resources/enemies/div.tres")
const IMP := preload("res://resources/enemies/bureaucratic_imp.tres")


func test_div_ambush_loads() -> void:
	assert_eq(DIV_AMBUSH.get_script(), RoomDataScript)
	assert_eq(DIV_AMBUSH.display_name, "Div Ambush")
	assert_eq(DIV_AMBUSH.room_size, Vector2(480, 270))
	assert_eq(DIV_AMBUSH.total_enemy_count(), 3)
	assert_eq(DIV_AMBUSH.spawns.size(), 2)
	assert_eq(DIV_AMBUSH.spawns[0].stats, DIV)
	assert_eq(DIV_AMBUSH.spawns[1].stats, IMP)


func test_div_ambush_reward_table() -> void:
	var table: RewardTable = DIV_AMBUSH.reward_table
	assert_is(table, REWARD_TABLE)
	assert_eq(table.entries.size(), 4)
	var types := []
	for entry in table.entries:
		types.append(entry.type)
	assert_has(types, "coin")
	assert_has(types, "seed")
	assert_has(types, "verse")
	assert_has(types, "footnote")


func test_vestibule_has_no_enemies() -> void:
	assert_eq(VESTIBULE.display_name, "Quiet Vestibule")
	assert_eq(VESTIBULE.total_enemy_count(), 0)
	assert_null(VESTIBULE.reward_table)


func test_total_enemy_count_counts_entries() -> void:
	var data: RoomData = RoomDataScript.new()
	assert_eq(data.total_enemy_count(), 0, "empty room data has zero enemies")
