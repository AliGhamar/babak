extends GutTest

## Unit tests for BrainTaxStats and ForgeAnvilData (TASKS.md T3.2): sane
## defaults and the configured Brain-Tax Collector resource — thresholds
## ordered, assessor summons wired, the collector heavy and slow.

const COLLECTOR := preload("res://resources/enemies/brain_tax_collector.tres")


func test_brain_tax_stats_defaults_are_sane() -> void:
        var stats := BrainTaxStats.new()
        assert_is(stats, EnemyStats, "BrainTaxStats extends EnemyStats")
        assert_gt(stats.levy_interval, 0.0, "assessments need a positive interval")
        assert_gt(stats.assessment_channel, 0.0, "the channel is a real dodge window")
        assert_gt(stats.bills_per_bracket, 0, "fans need bills")
        assert_gt(stats.bill_speed, 0.0)
        assert_gt(stats.bill_damage, 0.0)
        assert_gt(stats.bill_spread_degrees, 0.0)
        assert_gt(stats.bill_range, 0.0)
        assert_gte(stats.max_live_assessors, 0)


func test_collector_resource_loads_as_brain_tax_stats() -> void:
        assert_is(COLLECTOR, BrainTaxStats)
        assert_eq(COLLECTOR.display_name, "The Brain-Tax Collector")
        assert_eq(COLLECTOR.max_health, 26.0)
        assert_gt(COLLECTOR.speed, 0.0)
        assert_gt(COLLECTOR.aggro_range, 0.0)
        assert_gt(COLLECTOR.weight, 1.0,
                        "the collector must crowd Babak (heavy per T5.8)")


func test_collector_bracket_thresholds_are_ordered_and_escalate() -> void:
        var thresholds: Array = COLLECTOR.phase_thresholds
        assert_eq(thresholds.size(), 2, "the collector has two bracket steps")
        for i in range(thresholds.size() - 1):
                assert_gt(thresholds[i], thresholds[i + 1],
                                "thresholds must descend toward death")
        assert_between(thresholds[thresholds.size() - 1], 0.01, 0.99,
                        "last threshold must leave a real final bracket")
        assert_gte(COLLECTOR.extra_bills_per_bracket, 1,
                        "brackets must thicken the fan")
        assert_gt(COLLECTOR.extra_spread_per_bracket, 0.0,
                        "brackets must widen the fan")


func test_collector_assessors_reference_the_imp_archetype() -> void:
        assert_not_null(COLLECTOR.assessor_stats, "the collector must know who to summon")
        assert_eq(COLLECTOR.assessor_stats.display_name, "Bureaucratic Imp")
        assert_gte(COLLECTOR.assessors_per_assessment, 1)
        assert_gt(COLLECTOR.max_live_assessors, 0)
        assert_between(COLLECTOR.audit_bracket, 0, COLLECTOR.phase_thresholds.size(),
                        "the audit bracket must be a real bracket index")


func test_collector_has_intro_text() -> void:
        assert_false(COLLECTOR.intro_text.is_empty(),
                        "the collector must assess the rebellion in writing")


func test_forge_anvil_data_defaults_are_sane() -> void:
        var data := ForgeAnvilData.new()
        assert_gt(data.strike_interval, 0.0, "strikes need a positive interval")
        assert_gte(data.first_strike_delay, 0.0)
        assert_gt(data.telegraph_seconds, 0.0, "the telegraph is the dodge window")
        assert_gt(data.spark_count, 0, "bursts need sparks")
        assert_gt(data.spark_speed, 0.0)
        assert_gt(data.spark_damage, 0.0)
        assert_gt(data.spark_range, 0.0)


func test_collector_is_slower_than_the_auditor_but_tankier() -> void:
        # The forge fight is a bait fight, not a chase fight: the collector
        # must lumber, and survive long enough to telegraph several fans.
        var auditor := preload("res://resources/enemies/auditor_form_7b.tres") as BossStats
        assert_lt(COLLECTOR.speed, auditor.speed,
                        "the heavy taxman must be slower than the clerk")
        assert_gt(COLLECTOR.max_health, auditor.max_health,
                        "the heavy taxman must outlast the clerk")
