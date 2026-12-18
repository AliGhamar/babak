extends GutTest

## Unit tests for the Kaveh's Forge content set (GAME_DESIGN.md §2 floor 2):
## floor wiring, the Brain-Tax Collector boss room, the assessment anvil,
## the forge rooms, the Floor 1 -> Floor 2 next-page handoff, and the
## Kaveh's Apron unlock per the design table.

const KITCHENS := preload("res://resources/floors/zahhaks_kitchens.tres")
const FORGE := preload("res://resources/floors/kavehs_forge.tres")
const BOSS_ROOM := preload("res://resources/rooms/boss_brain_tax.tres")
const ANVIL_ALLEY := preload("res://resources/rooms/anvil_alley.tres")
const ENTRANCE := preload("res://resources/rooms/forge_entrance.tres")
const COLLECTOR := preload("res://resources/enemies/brain_tax_collector.tres")
const COLLECTOR_SCENE := preload("res://scenes/actors/brain_tax_collector.tscn")
const SPARK_SCENE := preload("res://scenes/actors/spark.tscn")


func test_forge_floor_is_wired_as_floor_two() -> void:
        assert_eq(FORGE.display_name, "Kaveh's Forge")
        assert_true(FORGE.is_valid(), "floor 2 must generate")
        assert_eq(KITCHENS.next_floor_options[0], FORGE,
                        "floor 1 must hand off to this exact floor")
        assert_eq(FORGE.start_room, ENTRANCE, "the forge gate opens the run")
        assert_eq(FORGE.boss_room, BOSS_ROOM, "the assessment floor is the boss")


func test_floor_two_unlocks_kavehs_apron_per_design() -> void:
        # GAME_DESIGN.md §2 table: Floor 2's Unlocks column is the
        # "Kaveh's Apron skill line" (trap-banners, temporary maces,
        # unionize gag — the patron line itself lands in T4.5).
        assert_eq(FORGE.unlocks, ["kavehs_apron"] as Array[String],
                        "the forge must unlock Kaveh's Apron")
        assert_eq(FORGE.unlock_ability, "", "the forge grants no ability")


func test_boss_room_spawns_the_collector_at_its_post() -> void:
        assert_true(BOSS_ROOM.display_name.contains("Assessment"),
                        "the boss room frames the assessment fight")
        assert_eq(BOSS_ROOM.spawns.size(), 1, "exactly one collector")
        var entry: SpawnEntry = BOSS_ROOM.spawns[0]
        assert_not_null(entry.scene, "the spawn points at the collector scene")
        assert_ne(entry.at, Vector2.INF, "the collector must be pinned to its post")
        assert_is(entry.scene.instantiate(), BrainTaxCollector,
                        "the boss scene is BrainTaxCollector")
        assert_is(entry.stats, BrainTaxStats, "the collector is driven by BrainTaxStats")
        assert_eq(entry.stats.display_name, "The Brain-Tax Collector")


func test_boss_room_carries_the_assessment_anvil() -> void:
        assert_eq(BOSS_ROOM.forge_anvils.size(), 1, "one forge anvil")
        var anvil: ForgeAnvilData = BOSS_ROOM.forge_anvils[0]
        assert_eq(anvil.position, Vector2.ZERO, "the anvil holds the room centre")
        assert_gt(anvil.strike_interval, anvil.telegraph_seconds,
                        "the telegraph must fit inside the cadence")
        assert_false(BOSS_ROOM.tutorial_text.is_empty(),
                        "the boss room must frame the bait-the-sparks fight")


func test_collector_post_starts_clear_of_the_spark_blast() -> void:
        # The fight's opening state must not wound the boss for free: the
        # collector starts outside the anvil's blast radius and must be
        # BAITED into it during a channel.
        var anvil: ForgeAnvilData = BOSS_ROOM.forge_anvils[0]
        var entry: SpawnEntry = BOSS_ROOM.spawns[0]
        var reach := entry.at.distance_to(anvil.position)
        assert_gt(reach, anvil.spark_range + 10.0,
                        "the collector must start outside the blast radius")


func test_anvil_fits_inside_the_boss_room() -> void:
        var anvil: ForgeAnvilData = BOSS_ROOM.forge_anvils[0]
        var half: Vector2 = BOSS_ROOM.room_size / 2.0
        var margin := 34.0
        assert_lt(absf(anvil.position.x) + anvil.spark_range, half.x - margin,
                        "the blast must leave walkable room beside the walls")
        assert_lt(absf(anvil.position.y) + anvil.spark_range, half.y - margin,
                        "the blast must not swallow the doorways")


func test_forge_rooms() -> void:
        assert_eq(ENTRANCE.spawns.size(), 0, "the entrance is a safe start")
        assert_false(ENTRANCE.tutorial_text.is_empty(),
                        "the entrance sets the Act I scene")
        var anvil_rooms := 0
        for normal in FORGE.normal_rooms:
                if not normal.forge_anvils.is_empty():
                        anvil_rooms += 1
        assert_gt(anvil_rooms, 0, "at least one normal room must carry an anvil")
        assert_eq(ANVIL_ALLEY.forge_anvils.size(), 1,
                        "Anvil Alley carries an anvil")
        assert_gt(ANVIL_ALLEY.total_enemy_count(), 0,
                        "Anvil Alley is guarded")
        assert_false(ANVIL_ALLEY.tutorial_text.is_empty())


func test_collector_and_spark_scenes_instantiate_their_scripts() -> void:
        var collector := COLLECTOR_SCENE.instantiate() as BrainTaxCollector
        assert_not_null(collector, "collector scene root is BrainTaxCollector")
        assert_eq(collector.collision_layer, 4, "the collector lives on the enemy layer")
        var ledger: Polygon2D = collector.get_node("LedgerBanner")
        assert_false(ledger.visible, "the ledger starts lowered")
        collector.free()
        var spark := SPARK_SCENE.instantiate() as SparkProjectile
        assert_not_null(spark, "spark scene root is SparkProjectile")
        assert_eq(spark.collision_mask, 1 | 2 | 4,
                        "sparks are neutral: world + player + enemies")
        spark.free()


func test_forge_chains_nothing_until_t33() -> void:
        assert_true(FORGE.next_floor_options.is_empty(),
                        "floor 3 (Mount Damavand) is not authored yet")
