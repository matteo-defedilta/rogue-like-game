extends SceneTree
## Esegue tutti i test in res://tests/unit/.
## Uso: godot --headless --path . -s res://tests/run_tests.gd
## Esce con codice 1 se almeno un test fallisce (utile per la CI).

const UNIT_DIR := "res://tests/unit"


func _init() -> void:
	var passed := 0
	var failed := 0
	for file in DirAccess.get_files_at(UNIT_DIR):
		if not file.begins_with("test_") or file.get_extension() != "gd":
			continue
		var script: GDScript = load(UNIT_DIR.path_join(file))
		for method in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			var test: TestCase = script.new()
			test.call(method_name)
			if test.failures.is_empty():
				passed += 1
			else:
				failed += 1
				print("FAIL %s::%s" % [file, method_name])
				for failure in test.failures:
					print("     - " + failure)
	print("\n%d test passati, %d falliti" % [passed, failed])
	quit(1 if failed > 0 else 0)
