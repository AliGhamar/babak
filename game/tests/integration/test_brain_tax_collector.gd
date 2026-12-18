extends GutTest

## Integration tests for The Brain-Tax Collector (TASKS.md T3.2): stats
## application, the levy-assessment channel (raise ledger -> bill fan),
## bracket escalation, assessor summons with room-level bookkeeping, the
## neutral forge sparks (they burn Babak AND the taxman), movement while
## assessing vs between assessments, and headless-safe death.

const COLLECTOR_SCENE := preload("res://scenes/actors/brain_tax_collector.tscn")
const SPARK_SCENE := preload("res://scenes/actors/spark.tscn")
const ENEMY_SCENE := preload("res://scenes/actors/enemy.tscn")
const ROOM_SCENE := preload("res://scenes/levels/room.tscn")
const PLAYER_SCENE := preload("res://scenes/actors/player.tscn")
const BOSS_ROOM := preload("res://resources/rooms/boss_brain_tax.tres")
const COLLECTOR := preload("res://resources/enemies/brain_tax_collector.tres")
const IMP := preload("res://resources/enemies/bureaucratic_imp.tres")

var _player: Player


func before_each() -> void:
        _player = add_child_autofree(PLAYER_SCENE.instantiate()) as Player


func after_each() -> void:
        for node in get_tree().get_nodes_in_group("forms"):
                node.queue_free()
        for node in get_tree().get_nodes_in_group("sparks"):
                node.queue_free()


func _frames(n: int) -> void:
        for i in range(n):
                await get_tree().physics_frame


func _make_collector(stats: EnemyStats, pos := Vector2.ZERO,
                drive_manually := true) -> BrainTaxCollector:
        var collector := COLLECTOR_SCENE.instantiate() as BrainTaxCollector
        collector.stats = stats
        collector.global_position = pos
        add_child_autofree(collector)
        if drive_manually:
                collector.set_physics_process(false)  # tests drive tick_patterns() by hand
        return collector


func _make_spark(pos: Vector2, dir := Vector2.RIGHT) -> SparkProjectile:
        var spark := SPARK_SCENE.instantiate() as SparkProjectile
        spark.setup(dir, 1.0, 190.0, 260.0)
        spark.global_position = pos
        add_child_autofree(spark)
        return spark


## An assessment room built in code: central anvil plus one pinned collector.
func _make_assessment_room(collector_stats: BrainTaxStats,
                collector_pos: Vector2) -> Room:
        var room := ROOM_SCENE.instantiate() as Room
        var data := RoomData.new()
        data.display_name = "Assessment"
        data.room_size = Vector2(640, 360)
        var anvil := ForgeAnvilData.new()
        anvil.position = Vector2.ZERO
        data.forge_anvils.append(anvil)
        var entry := SpawnEntry.new()
        entry.stats = collector_stats
        entry.count = 1
        entry.scene = COLLECTOR_SCENE
        entry.at = collector_pos
        data.spawns.append(entry)
        room.room_data = data
        room.auto_start = true
        add_child_autofree(room)
        return room


func _find_collector() -> BrainTaxCollector:
        for enemy in get_tree().get_nodes_in_group("enemies"):
                if enemy is BrainTaxCollector:
                        return enemy
        return null


func test_collector_applies_its_stats_on_ready() -> void:
        var collector := _make_collector(COLLECTOR)
        await _frames(2)
        assert_eq(collector.health.max_health, 26.0, "the collector uses its stats")
        assert_false(collector.is_assessing(), "a fresh collector owes no assessment yet")
        assert_false(collector.ledger_is_raised(), "the ledger starts lowered")
        assert_eq(collector.current_bracket, 0, "the lowest bracket first")


func test_levy_cycle_raises_ledger_then_fires_a_fan() -> void:
        var collector := _make_collector(COLLECTOR)
        _player.global_position = Vector2(200, 0)
        await _frames(2)
        var started := [[-1]]
        collector.assessment_started.connect(
                        func(bracket: int) -> void: started[0].append(bracket))
        collector.tick_patterns(COLLECTOR.levy_interval + 0.01)
        assert_true(collector.is_assessing(), "the assessment channel is up")
        assert_true(collector.ledger_is_raised(), "the ledger banner telegraphs the fan")
        assert_eq(get_tree().get_nodes_in_group("forms").size(), 0,
                        "no bills fly during the channel")
        collector.tick_patterns(COLLECTOR.assessment_channel + 0.01)
        assert_false(collector.is_assessing(), "the channel ends with the fan")
        assert_false(collector.ledger_is_raised(), "the ledger drops after the fan")
        var forms := get_tree().get_nodes_in_group("forms")
        assert_eq(forms.size(), collector.next_fan_size(),
                        "the fan carries the bracket's bills")
        assert_eq(started[0], [-1, 0], "assessment_started fired with bracket 0")
        var spread := collector.next_fan_spread_rad()
        for node in forms:
                var form := node as FormProjectile
                assert_almost_eq(form.damage, COLLECTOR.bill_damage, 0.001)
                assert_almost_eq(form.speed, COLLECTOR.bill_speed, 0.001)
                assert_almost_eq(form.max_range, COLLECTOR.bill_range, 0.001)
                assert_lte(absf(form.direction.angle()), spread / 2.0 + 0.01,
                                "bills fan around the straight line to Babak")


func test_collector_is_immobile_while_assessing_and_hunts_between() -> void:
        var collector := _make_collector(COLLECTOR, Vector2.ZERO, false)
        _player.global_position = Vector2(250, 0)
        await _frames(2)
        collector.tick_patterns(COLLECTOR.levy_interval + 0.01)
        assert_true(collector.is_assessing())
        var pinned := collector.global_position
        await _frames(30)
        assert_almost_eq(collector.global_position.x, pinned.x, 0.5,
                        "the ledger demands stillness: no drift while assessing")
        collector.tick_patterns(COLLECTOR.assessment_channel + 0.01)
        assert_false(collector.is_assessing())
        await _frames(30)
        assert_gt(collector.global_position.distance_to(pinned), 10.0,
                        "between assessments the heavy taxman hunts Babak")


func test_damage_raises_the_bracket_and_thickens_the_fan() -> void:
        var collector := _make_collector(COLLECTOR)
        await _frames(2)
        assert_eq(collector.next_fan_size(), 6, "bracket 0 fan")
        collector.take_damage(11.0)  # 26 -> 15: fraction 0.577 <= 0.6
        assert_eq(collector.current_bracket, 1, "first threshold crossed")
        assert_eq(collector.next_fan_size(), 8, "bracket 1 thickens the fan")
        assert_gt(collector.next_fan_spread_rad(), deg_to_rad(COLLECTOR.bill_spread_degrees),
                        "bracket 1 widens the fan")
        collector.take_damage(11.0)  # 15 -> 4: fraction 0.154 <= 0.3
        assert_eq(collector.current_bracket, 2, "the full-audit bracket")
        assert_eq(collector.next_fan_size(), 10, "bracket 2 thickens again")


func test_audit_bracket_summons_assessors_through_the_minion_contract() -> void:
        var room := _make_assessment_room(COLLECTOR, Vector2(-150, -80))
        await _frames(3)
        var collector := _find_collector()
        assert_not_null(collector)
        collector.set_physics_process(false)
        collector.take_damage(22.0)  # into the full-audit bracket (2)
        assert_eq(collector.current_bracket, 2)
        collector.tick_patterns(COLLECTOR.levy_interval + 0.01)
        await _frames(1)
        var imps := collector.live_assessor_count()
        assert_eq(imps, 1, "the room spawns the requested assessor")
        assert_eq(get_tree().get_nodes_in_group("enemies").size(), 2,
                        "assessors join the clear bookkeeping as real enemies")
        assert_false(room.is_cleared(), "the assessment is not done")
        # Killing the collector alone never opens the doors.
        collector.take_damage(9999.0)
        await _frames(3)
        assert_false(room.is_cleared(), "the collector's death leaves assessors owing")
        for enemy in get_tree().get_nodes_in_group("enemies"):
                if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
                        enemy.take_damage(9999.0)
        await _frames(3)
        assert_true(room.is_cleared(), "collector + assessors down -> room clear")


func test_assessor_summons_respect_the_cap() -> void:
        var stats := COLLECTOR.duplicate() as BrainTaxStats
        stats.levy_interval = 0.02
        stats.assessors_per_assessment = 2
        stats.max_live_assessors = 2
        var collector := _make_collector(stats)
        await _frames(2)
        collector.take_damage(22.0)  # audit bracket: every assessment summons
        # A standalone collector has no Room; spawn the requested minions by
        # hand to observe the contract's payload.
        collector.minion_requested.connect(func(minion_stats: EnemyStats, at: Vector2) -> void:
                var imp := ENEMY_SCENE.instantiate() as Enemy
                imp.stats = minion_stats
                imp.global_position = at
                add_child_autofree(imp))
        collector.tick_patterns(0.03)  # assessment 1: 0 live -> request 2
        collector.tick_patterns(stats.assessment_channel + 0.01)  # fan + end
        collector.tick_patterns(0.03)  # assessment 2: cap reached -> request 0
        assert_eq(collector.live_assessor_count(), 2,
                        "the audit must never hold more assessors than the cap")


func test_bracket_0_and_1_assess_never_summon() -> void:
        var collector := _make_collector(COLLECTOR)
        await _frames(2)
        var summons := [0]
        collector.minion_requested.connect(
                        func(_s: EnemyStats, _at: Vector2) -> void: summons[0] += 1)
        collector.tick_patterns(COLLECTOR.levy_interval + 0.01)
        collector.tick_patterns(COLLECTOR.assessment_channel + 0.01)
        assert_eq(summons[0], 0, "below the audit bracket, no assessors")


func test_sparks_burn_babak() -> void:
        _player.global_position = Vector2(200, 0)
        await _frames(2)
        var spark := _make_spark(Vector2(120, 0))
        var hit := false
        for i in range(90):
                await get_tree().physics_frame
                if _player.health.health < 4.0:
                        hit = true
                        break
        assert_true(hit, "a neutral spark must stamp Babak")
        assert_almost_eq(_player.health.health, 3.0, 0.001,
                        "spark damage comes from the data")
        assert_true(not is_instance_valid(spark) or spark.is_queued_for_deletion(),
                        "the spark retires on its target")


func test_sparks_burn_the_collector() -> void:
        var collector := _make_collector(COLLECTOR, Vector2(300, 0))
        await _frames(2)
        var spark := _make_spark(Vector2(220, 0))
        var hit := false
        for i in range(90):
                await get_tree().physics_frame
                if collector.health.health < COLLECTOR.max_health:
                        hit = true
                        break
        assert_true(hit, "a neutral spark must burn the taxman too")
        assert_almost_eq(collector.health.health, COLLECTOR.max_health - 1.0, 0.001)
        assert_eq(get_tree().get_nodes_in_group("enemies").size(), 1,
                        "burning the boss does not touch clear bookkeeping")


func test_standing_in_the_blast_burns_the_taxman() -> void:
        # The fight's offensive trick: bait the immobile collector into the
        # anvil's blast. Parked inside the burst, every spark lands. Babak
        # waits OUTSIDE the room's blast so he cannot steal the sparks —
        # the hurtbox callbacks resolve in tree order, and he joined first.
        _player.global_position = Vector2(-250, -120)
        var room := _make_assessment_room(COLLECTOR, Vector2(10, 0))
        await _frames(3)
        var collector := _find_collector()
        assert_not_null(collector)
        var anvil: ForgeAnvil = null
        for child in room.get_children():
                if child is ForgeAnvil:
                        anvil = child
        assert_not_null(anvil)
        anvil.set_physics_process(false)
        anvil.tick(anvil.data.strike_interval + 0.01)  # telegraph
        anvil.tick(anvil.data.telegraph_seconds + 0.01)  # strike
        await _frames(3)
        assert_lt(collector.health.health, COLLECTOR.max_health,
                        "the blast must burn a boss standing in it")
        assert_between(collector.health.health, COLLECTOR.max_health - 8.0,
                        COLLECTOR.max_health - 1.0,
                        "an 8-spark burst cannot overkill through resistances")
        assert_false(room.is_cleared(), "burning the boss never clears the room")


func test_collector_death_is_headless_safe_and_lowers_the_ledger() -> void:
        var collector := _make_collector(COLLECTOR)
        await _frames(2)
        collector.tick_patterns(COLLECTOR.levy_interval + 0.01)
        assert_true(collector.ledger_is_raised(), "the ledger is up mid-channel")
        var died_flag := [false]
        collector.died.connect(func(_e: Enemy) -> void: died_flag[0] = true)
        collector.take_damage(9999.0)
        assert_true(died_flag[0], "the collector emits died like any enemy")
        assert_false(collector.ledger_is_raised(),
                        "no phantom assessments from a dying taxman")
        assert_false(collector.is_assessing())
        await _frames(3)
        assert_true(not is_instance_valid(collector) or collector.is_queued_for_deletion())


func test_boss_room_resource_runs_the_real_fight() -> void:
        var room := ROOM_SCENE.instantiate() as Room
        room.room_data = BOSS_ROOM
        room.auto_start = true
        var cleared_flag := [false]
        room.room_cleared.connect(func(_r: Room) -> void: cleared_flag[0] = true)
        add_child_autofree(room)
        _player.global_position = Vector2(-250, -120)
        await _frames(3)
        var collectors: Array[BrainTaxCollector] = []
        var anvils: Array[ForgeAnvil] = []
        for child in room.get_children():
                if child is BrainTaxCollector:
                        collectors.append(child)
                if child is ForgeAnvil:
                        anvils.append(child)
        assert_eq(collectors.size(), 1, "the real boss room hosts the collector")
        assert_eq(anvils.size(), 1, "the real boss room hosts the anvil")
        assert_eq(anvils[0].position, Vector2.ZERO)
        assert_gt(collectors[0].global_position.distance_to(Vector2.ZERO),
                        BOSS_ROOM.forge_anvils[0].spark_range,
                        "the collector starts outside the blast radius")
        # Let the fight breathe: the anvil's first strike lands harmlessly in
        # open space long before the collector's first assessment is due.
        for i in range(240):
                await get_tree().physics_frame
        assert_false(room.is_cleared(), "nobody died in the warm-up")
        for enemy in get_tree().get_nodes_in_group("enemies"):
                if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
                        enemy.take_damage(9999.0)
        await _frames(5)
        assert_true(cleared_flag[0], "collector down (assessors included) -> room clear")
