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

	var success_result: Dictionary = runtime.execute('local answer = 40 + 2\nprint("answer", answer)', "smoke_success")
	if not success_result.get("ok", false):
		push_error("Expected Luau script to run: " + str(success_result.get("error", "")))
		quit(1)
		return
	if not str(success_result.get("output", "")).contains("answer\t42"):
		push_error("Luau print output was not captured correctly.")
		quit(1)
		return

	var persistent_result: Dictionary = runtime.execute('if shared_counter == nil then shared_counter = 0 end\nshared_counter += 1\nprint("counter", shared_counter)', "smoke_persistent_session")
	if not persistent_result.get("ok", false) or not str(persistent_result.get("output", "")).contains("counter\t1"):
		push_error("Luau globals did not persist between execute calls.")
		quit(1)
		return
	var persistent_second_result: Dictionary = runtime.execute('shared_counter += 1\nprint("counter", shared_counter)', "smoke_persistent_session_second")
	if not persistent_second_result.get("ok", false) or not str(persistent_second_result.get("output", "")).contains("counter\t2"):
		push_error("Luau persistent state was not retained for the second chunk.")
		quit(1)
		return

	var isolated_runtime = ClassDB.instantiate("LuauRuntime")
	var isolation_result: Dictionary = isolated_runtime.execute('print("isolated", shared_counter == nil)', "smoke_isolated_session")
	if not isolation_result.get("ok", false) or not str(isolation_result.get("output", "")).contains("isolated\ttrue"):
		push_error("Separate Luau runtime sessions shared script globals.")
		quit(1)
		return
	isolated_runtime.reset()

	var syntax_result: Dictionary = runtime.execute("local = broken", "smoke_syntax_error")
	if syntax_result.get("ok", true):
		push_error("Expected invalid Luau syntax to fail.")
		quit(1)
		return
	var runtime_error_result: Dictionary = runtime.execute('error("intentional smoke-test failure")', "smoke_runtime_error")
	if runtime_error_result.get("ok", true):
		push_error("Expected Luau runtime error to be returned.")
		quit(1)
		return
	var after_error_result: Dictionary = runtime.execute('print("counter_after_error", shared_counter)', "smoke_state_after_error")
	if not after_error_result.get("ok", false) or not str(after_error_result.get("output", "")).contains("counter_after_error\t2"):
		push_error("A failed chunk corrupted the persistent Luau session.")
		quit(1)
		return

	runtime.reset()
	if runtime.is_initialized():
		push_error("Luau reset did not close the session.")
		quit(1)
		return
	var after_reset_result: Dictionary = runtime.execute('print("fresh", shared_counter == nil)', "smoke_after_reset")
	if not after_reset_result.get("ok", false) or not str(after_reset_result.get("output", "")).contains("fresh\ttrue"):
		push_error("Luau reset did not create a clean session.")
		quit(1)
		return
	print("Luau GDExtension smoke test passed.")
	quit(0)
