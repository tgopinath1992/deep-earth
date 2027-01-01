extends SceneTree
func _initialize() -> void:
	BTTest.run_suites(self, ["res://tests/test_game.gd", "res://tests/test_content.gd", "res://tests/test_pacing.gd"])
