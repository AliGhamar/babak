extends GutTest

## Unit tests for the forge-anvil hazard (TASKS.md T3.2): cadence math,
## telegraph windows, radial spark bursts with data-driven properties,
## room integration, and the neutral-hurt collision contract.

const SPARK_SCENE := preload("res://scenes/actors/spark.tscn")
const ROOM_SCENE := preload("res://scenes/levels/room.tscn")


func _frames(n: int) -> void:
        for i in range(n):
                await get_tree().physics_frame


func _make_anvil(pos := Vector2.ZERO, interval := 2.0, delay := 0.0,
                telegraph := 0.5, sparks := 8, speed := 190.0,
                damage := 1.0, range_ := 130.0) -> ForgeAnvil:
        var data := ForgeAnvilData.new()
        data.position = pos
        data.strike_interval = interval
        data.first_strike_delay = delay
        data.telegraph_seconds = telegraph
        data.spark_count = sparks
        data.spark_speed = speed
        data.spark_damage = damage
        data.spark_range = range_
        var anvil := ForgeAnvil.new()
        anvil.setup(data)
        add_child_autofree(anvil)
        return anvil


func _clean_sparks() -> void:
        for node in get_tree().get_nodes_in_group("sparks"):
                node.queue_free()


func after_each() -> void:
        _clean_sparks()


func test_anvil_registers_in_the_shared_group_and_builds_visuals() -> void:
        var anvil := _make_anvil(Vector2(20, 30))
        await _frames(2)
        assert_true(anvil.is_in_group("forge_anvils"),
                        "the collector/tests find anvils through the group")
        assert_eq(anvil.position, Vector2(20, 30), "anvil honours its data position")
        assert_false(anvil.is_telegraphing(), "a fresh anvil is calm")
        var has_visuals := false
        for child in anvil.get_children():
                if child is Polygon2D:
                        var poly := child as Polygon2D
                        var area := _shoelace_area(poly.polygon)
                        if area > 10.0:
                                has_visuals = true
        assert_true(has_visuals, "the anvil must draw with a real polygon area")


func _shoelace_area(points: PackedVector2Array) -> float:
        var area := 0.0
        for i in range(points.size()):
                var a := points[i]
                var b := points[(i + 1) % points.size()]
                area += a.x * b.y - b.x * a.y
        return absf(area) / 2.0


func test_anvil_holds_fire_until_the_interval() -> void:
        var anvil := _make_anvil(Vector2.ZERO, 2.0, 0.0, 0.5)
        await _frames(2)
        var telegraphs := [0]
        anvil.telegraph_started.connect(func() -> void: telegraphs[0] += 1)
        anvil.tick(1.5)
        assert_eq(telegraphs[0], 0, "no telegraph before strike_interval")
        anvil.tick(0.6)
        assert_eq(telegraphs[0], 1, "the telegraph starts at the interval")
        assert_true(anvil.is_telegraphing(), "the glow is up during the window")


func test_first_strike_delay_pulls_the_first_telegraph_early() -> void:
        var anvil := _make_anvil(Vector2.ZERO, 2.0, 1.6, 0.5)
        await _frames(2)
        # The strike clock starts at first_strike_delay (1.6 of interval 2.0),
        # so the first telegraph needs only 0.4 s of ticking.
        anvil.tick(0.3)
        assert_false(anvil.is_telegraphing(), "1.6 + 0.3 < 2.0: still calm")
        anvil.tick(0.2)
        assert_true(anvil.is_telegraphing(),
                        "1.6 + 0.5 >= 2.0: the delay pulled the first telegraph early")


func test_sparks_only_fly_after_the_telegraph_window() -> void:
        var anvil := _make_anvil(Vector2.ZERO, 2.0, 0.0, 0.5)
        await _frames(2)
        var strikes := [0]
        anvil.struck.connect(func(count: int) -> void: strikes[0] += count)
        anvil.tick(2.1)  # telegraph starts
        await _frames(1)
        assert_eq(anvil.live_spark_count(), 0, "no sparks while telegraphing")
        anvil.tick(0.6)  # telegraph expires
        await _frames(1)
        assert_eq(strikes[0], 8, "the burst carries spark_count sparks")
        assert_eq(anvil.live_spark_count(), 8, "sparks live as anvil children")
        assert_false(anvil.is_telegraphing(), "the glow drops on strike")


func test_sparks_fly_radially_with_the_data_properties() -> void:
        var anvil := _make_anvil(Vector2.ZERO, 2.0, 0.0, 0.5, 8, 190.0, 1.0, 130.0)
        await _frames(2)
        anvil.tick(2.1)
        anvil.tick(0.6)
        await _frames(1)
        var sparks := get_tree().get_nodes_in_group("sparks")
        assert_eq(sparks.size(), 8)
        var angles := {}
        for node in sparks:
                var spark := node as SparkProjectile
                assert_almost_eq(spark.damage, 1.0, 0.001, "spark damage from data")
                assert_almost_eq(spark.speed, 190.0, 0.001, "spark speed from data")
                assert_almost_eq(spark.max_range, 130.0, 0.001, "spark range from data")
                angles[snappedf(spark.direction.angle(), 0.01)] = true
                var dist: float = (spark.global_position - anvil.global_position).length()
                assert_lt(dist, 10.0, "sparks are born at the anvil")
        assert_eq(angles.size(), 8, "the burst fans out in 8 distinct directions")


func test_spark_hits_both_player_and_enemy_hurtboxes_but_not_walls_pass() -> void:
        # Neutral-hurt contract (ARCHITECTURE.md §8): sparks mask world +
        # player + enemies (1|2|4 = 7) and carry no layer of their own.
        var spark := SPARK_SCENE.instantiate() as SparkProjectile
        assert_eq(spark.collision_mask, 1 | 2 | 4,
                        "sparks burn Babak, enemies, and crumple on walls")
        assert_eq(spark.collision_layer, 0, "nothing needs to detect a spark")
        spark.free()


func test_spark_steps_and_expires_at_max_range() -> void:
        var spark := SPARK_SCENE.instantiate() as SparkProjectile
        spark.setup(Vector2.RIGHT, 1.0, 200.0, 60.0)
        var start := Vector2.ZERO
        spark.position = start
        add_child_autofree(spark)
        var steps := 0
        while steps < 100:
                steps += 1
                if not spark.step(0.1):
                        break
        var moved := spark.position.x - start.x
        assert_almost_eq(moved, 60.0, 0.01, "the spark stops dead at max_range")
        assert_lt(steps, 10, "6.0 range / 0.1s at 200 px/s = ~3 steps")


func test_room_builds_anvils_from_room_data() -> void:
        var room := ROOM_SCENE.instantiate() as Room
        var data := RoomData.new()
        data.display_name = "AnvilRoom"
        data.room_size = Vector2(480, 270)
        var anvil_data := ForgeAnvilData.new()
        anvil_data.position = Vector2(0, 20)
        data.forge_anvils.append(anvil_data)
        room.room_data = data
        room.auto_start = false
        add_child_autofree(room)
        await _frames(3)
        var anvils: Array[ForgeAnvil] = []
        for child in room.get_children():
                if child is ForgeAnvil:
                        anvils.append(child)
        assert_eq(anvils.size(), 1, "Room must instantiate one anvil per data entry")
        assert_eq(anvils[0].position, Vector2(0, 20))
        assert_true(anvils[0].is_in_group("forge_anvils"))


func test_anvilless_rooms_build_no_anvils() -> void:
        var room := ROOM_SCENE.instantiate() as Room
        var data := RoomData.new()
        data.room_size = Vector2(480, 270)
        room.room_data = data
        room.auto_start = false
        add_child_autofree(room)
        await _frames(3)
        for child in room.get_children():
                assert_false(child is ForgeAnvil, "no data, no anvils")
