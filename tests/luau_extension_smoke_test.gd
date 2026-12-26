extends SceneTree


func _initialize() -> void:
	if not ClassDB.class_exists("LuauRuntime"):
		push_error("LuauRuntime GDExtension class was not registered.")
		quit(1)
		return

	var runtime = ClassDB.instantiate("LuauRuntime")
	if runtime == null:
		push_error("Could not instantiate LuauRuntime.")
		quit(1)
		return

	var success_result: Dictionary = runtime.execute(
		'local answer = 40 + 2\nprint("answer", answer)',
		"smoke_success"
	)
	if not success_result.get("ok", false):
		push_error("Expected Luau script to run: " + str(success_result.get("error", "")))
		quit(1)
		return

	if not str(success_result.get("output", "")).contains("answer\t42"):
		push_error("Luau print output was not captured correctly.")
		quit(1)
		return

	var globals_result: Dictionary = runtime.execute(
		'score = 1\nfunction add(n) score += n end\nadd(4)\nprint(score)',
		"smoke_globals"
	)
	if not globals_result.get("ok", false) or not str(globals_result.get("output", "")).contains("5"):
		push_error("Scripts must be able to create globals: " + str(globals_result.get("error", "")))
		quit(1)
		return

	var library_result: Dictionary = runtime.execute("string.rep = nil", "smoke_readonly_library")
	if library_result.get("ok", true):
		push_error("Built-in libraries must stay read-only.")
		quit(1)
		return

	var syntax_result: Dictionary = runtime.execute("local = broken", "smoke_syntax_error")
	if syntax_result.get("ok", true):
		push_error("Expected invalid Luau syntax to fail.")
		quit(1)
		return

	var runtime_error_result: Dictionary = runtime.execute(
		'error("intentional smoke-test failure")',
		"smoke_runtime_error"
	)
	if runtime_error_result.get("ok", true):
		push_error("Expected Luau runtime error to be returned.")
		quit(1)
		return

	print("Luau GDExtension smoke test passed.")
	quit(0)
