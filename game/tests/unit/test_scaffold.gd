extends GutTest

## Smoke tests proving the scaffold and test pipeline work end-to-end.
## These validate: project config, directory layout, docs presence, addon presence,
## and signal wiring under GUT.

signal _ping(value: int)

func test_project_config_loads() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load("res://project.godot")
	assert_eq(err, OK, "project.godot must load without error")
	assert_eq(cfg.get_value("application", "config/name"),
				"The Epic of Little Babak — The Ledger of Kings")

func test_required_directories_exist() -> void:
	for dir_path in ["res://scenes", "res://scripts", "res://resources", "res://tests", "res://docs", "res://ui", "res://assets"]:
		assert_true(DirAccess.dir_exists_absolute(dir_path), "Missing directory: %s" % dir_path)

func test_documentation_files_exist() -> void:
	for doc_path in [
			"res://AGENTS.md", "res://docs/GAME_DESIGN.md", "res://docs/ARCHITECTURE.md",
			"res://docs/CODING_STANDARDS.md", "res://docs/TASKS.md",
			"res://docs/TESTING.md", "res://docs/CHANGELOG.md",
	]:
		assert_true(FileAccess.file_exists(doc_path), "Missing doc: %s" % doc_path)

func test_gut_addon_is_present() -> void:
	assert_true(FileAccess.file_exists("res://addons/gut/plugin.cfg"), "GUT addon missing")
	assert_true(FileAccess.file_exists("res://addons/gut/gut_cmdln.gd"), "GUT command-line runner missing")

func test_signal_wiring_works() -> void:
	watch_signals(self)
	_ping.emit(42)
	assert_signal_emitted(self, "_ping")
	assert_signal_emitted_with_parameters(self, "_ping", [42])
