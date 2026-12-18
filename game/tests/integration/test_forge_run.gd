extends GutTest

## End-to-end Floor 2 run (GAME_DESIGN.md §2 floor 2) against the real
## `kavehs_forge.tres` content: room clears, physical door-walk navigation
## to the boss dead end, the Brain-Tax Collector fight bookkeeping (the
## collector plus any summoned assessors must all fall), floor completion,
## the run-ending empty next page, and the Kaveh's Apron unlock per the
## design table.

const FLOOR_SCENE := preload("res://scenes/levels/floor.tscn")
const PLAYER_SCENE := preload("res://scenes/actors/player.tscn")
const FORGE := preload("res://resources/floors/kavehs_forge.tres")

const TEST_SEED := 11
const WALK_TIMEOUT_FRAMES := 240

var _player: Player
var _controller: FloorController


func before_each() -> void:
        _player = add_child_autofree(PLAYER_SCENE.instantiate()) as Player
        var gs: GameStateManager = get_node("/root/GameState")
        gs.clear_unlocks()


func after_each() -> void:
        for action in ["move_left", "move_right", "move_up", "move_down"]:
                if InputMap.has_action(action):
                        Input.action_release(action)
        var gs: GameStateManager = get_node("/root/GameState")
        gs.clear_unlocks()


func _frames(n: int) -> void:
        for i in range(n):
                await get_tree().physics_frame


func test_forge_layout_matches_design_bounds() -> void:
        _controller = FLOOR_SCENE.instantiate() as FloorController
        add_child_autofree(_controller)
        assert_true(_controller.start_floor(FORGE, _player, TEST_SEED))
        assert_between(_controller.map.room_count(), FORGE.min_total_rooms(),
                        FORGE.max_total_rooms(),
                        "the forge must generate 6-8 rooms")
        assert_true(_controller.map.treasure_index != -1, "treasure vault must exist")
        var boss_cell := _controller.map.cell_of(_controller.map.boss_index)
        var treasure_cell := _controller.map.cell_of(_controller.map.treasure_index)
        assert_ne(boss_cell, treasure_cell, "boss and treasure must be distinct dead ends")


func test_full_forge_run_unlocks_kavehs_apron_and_ends_the_run() -> void:
        var gs: GameStateManager = get_node("/root/GameState")
        var completed := [false]
        var offered := [[]]
        var page_offer_fired := [false]
        var applied := [[null, null]]
        _controller = FLOOR_SCENE.instantiate() as FloorController
        add_child_autofree(_controller)
        var applier := UnlockApplier.new()
        add_child_autofree(applier)
        applier.attach(_controller)
        applier.unlock_applied.connect(func(verses: Array[String], ability: String) -> void:
                applied[0] = [verses, ability])
        _controller.floor_completed.connect(func() -> void: completed[0] = true)
        _controller.next_page_offered.connect(func(options: Array[FloorData]) -> void:
                offered[0] = options
                page_offer_fired[0] = true)
        assert_true(_controller.start_floor(FORGE, _player, TEST_SEED))
        await _frames(3)

        var path := _bfs_path(_controller.map, _controller.map.start_index,
                        _controller.map.boss_index)
        assert_gt(path.size(), 0, "a path from start to boss must exist")
        for step in range(path.size() - 1):
                await _clear_current_room()
                var side := _side_of_step(_controller.map, path[step], path[step + 1])
                assert_true(side != -1, "path step must be a connected side")
                assert_true(await _walk_through_door(side),
                                "must reach room %d by walking" % path[step + 1])
        await _frames(2)
        assert_eq(_controller.current_index, _controller.map.boss_index,
                        "the walk must end in the boss room")

        # The boss dead end must host the Brain-Tax Collector and his anvil.
        var collectors: Array[BrainTaxCollector] = []
        for enemy in get_tree().get_nodes_in_group("enemies"):
                if enemy is BrainTaxCollector:
                        collectors.append(enemy)
        assert_eq(collectors.size(), 1, "the forge boss fight is the collector")
        var has_anvil := false
        for child in _controller.current_room.get_children():
                if child is ForgeAnvil:
                        has_anvil = true
        assert_true(has_anvil, "the assessment anvil must be running")

        # Kill the collector and every assessor he summons; sparks in flight
        # must not hold the doors shut.
        await _clear_current_room()
        await _frames(5)
        assert_true(completed[0], "the collector's fall must complete the forge")
        assert_false(page_offer_fired[0],
                        "the forge offers no next page until T3.3")
        assert_eq(offered[0].size(), 0,
                        "the options list stays empty on floor 2")

        # Floor 2 unlocks Kaveh's Apron (GAME_DESIGN.md §2: the skill line).
        assert_eq(applied[0][0] as Array[String], ["kavehs_apron"],
                        "the forge must record Kaveh's Apron")
        assert_eq(applied[0][1] as String, "", "no ability unlocks here")
        assert_true(gs.has_unlocked_verse("kavehs_apron"),
                        "the unlock must land in the GameState bookkeeping")


# --- helpers (same contract as test_kitchens_run.gd) --------------------------

## Repeated damage sweeps until the current room reports clear; in-flight
## sparks and bills are ignored — they are not enemies.
func _clear_current_room() -> void:
        for attempt in range(8):
                if _controller.current_room != null \
                                and is_instance_valid(_controller.current_room) \
                                and _controller.current_room.is_cleared():
                        return
                for enemy in get_tree().get_nodes_in_group("enemies"):
                        if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
                                enemy.take_damage(9999.0)
                for projectile in get_tree().get_nodes_in_group("forms"):
                        if is_instance_valid(projectile):
                                projectile.queue_free()
                for spark in get_tree().get_nodes_in_group("sparks"):
                        if is_instance_valid(spark):
                                spark.queue_free()
                await _frames(4)
        assert_true(_controller.current_room.is_cleared(), "room must clear")


func _bfs_path(map: FloorMap, from_index: int, to_index: int) -> Array[int]:
        var prev := {}
        var queue: Array[int] = [from_index]
        var visited := {from_index: true}
        while queue.size() > 0:
                var cur: int = queue.pop_front()
                if cur == to_index:
                        break
                for side in Dir.all_sides():
                        var nb := map.neighbor_of(cur, side)
                        if nb != -1 and not visited.has(nb):
                                visited[nb] = true
                                prev[nb] = cur
                                queue.append(nb)
        if not visited.has(to_index):
                return []
        var path: Array[int] = [to_index]
        var cursor := to_index
        while cursor != from_index:
                cursor = prev[cursor]
                path.push_front(cursor)
        return path


func _side_of_step(map: FloorMap, from_index: int, to_index: int) -> int:
        for side in Dir.all_sides():
                if map.neighbor_of(from_index, side) == to_index:
                        return side
        return -1


func _side_action(side: int) -> String:
        match side:
                Dir.Side.EAST:
                        return "move_right"
                Dir.Side.WEST:
                        return "move_left"
                Dir.Side.NORTH:
                        return "move_up"
                Dir.Side.SOUTH:
                        return "move_down"
        return ""


func _walk_through_door(side: int) -> bool:
        var half: Vector2 = _controller.current_room.room_data.room_size / 2.0
        var inward := Vector2(half.x - 40.0, half.y - 40.0)
        _player.global_position = Vector2(
                        inward.x * Dir.VECTORS[side].x,
                        inward.y * Dir.VECTORS[side].y)
        var target := _controller.map.neighbor_of(_controller.current_index, side)
        var action := _side_action(side)
        Input.action_press(action)
        var entered := false
        for i in range(WALK_TIMEOUT_FRAMES):
                await get_tree().physics_frame
                if _controller.current_index == target:
                        entered = true
                        break
        Input.action_release(action)
        return entered
