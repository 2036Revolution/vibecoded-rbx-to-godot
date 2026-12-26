extends SceneTree
## Runs inside a converted project (see place_smoke_test.gd) and checks it while it plays.

const Info := preload("res://runtime/roblox_info.gd")
var _failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok: _failures += 1; printerr("FAILED: " + message)

func _initialize() -> void:
	create_timer(90).timeout.connect(quit.bind(1))
	_run.call_deferred()

func _hit(from: Vector3, to: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	return root.get_world_3d().direct_space_state.intersect_ray(q).get("position", Vector3.INF)

func _down(x: float, z: float) -> float: return _hit(Vector3(x, 60, z), Vector3(x, -60, z)).y

func _near(a: float, b: float, what: String) -> void: _check(absf(a - b) < .06, "%s: %.3f, not %.3f" % [what, a, b])

func _run() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var w: Node3D = main.get_node("Workspace")
	await physics_frame
	await physics_frame
	# places and sizes
	var block: MeshInstance3D = w.get_node("Block")
	_check(block.global_position.is_equal_approx(Vector3(-20, 4, 0)), "a part is where it was")
	_check(block.global_basis.get_scale().is_equal_approx(Vector3(6, 8, 4)), "a part has its size")
	_check(block.global_basis.x.normalized().is_equal_approx(Vector3(sqrt(.5), 0, -sqrt(.5))), "a part is turned the same way")
	var house := w.get_node("House _ Haus")
	_check(house.get_meta("roblox_name") == "House / Haus", "the real name is kept")
	var window: Node3D = house.get_node("Wall/Window")
	_check(window.global_position.is_equal_approx(Vector3(-20, 6, -19)) and window.global_basis.get_scale().is_equal_approx(Vector3(4, 4, .2)), "a part in a turned part is right")
	var hook: Node3D = house.get_node("Wall/Hook")
	_check(hook.global_position.is_equal_approx(Vector3(-20 - 5 * sin(.5), 5 + 5 * cos(.5), -20)), "an attachment moves with its part")
	_check(house.has_node("Wall_2"), "two parts with one name both stay")
	_check(house.is_in_group("tag:Building") and house.is_in_group("tag:Old"), "tags are groups")
	_check(house.get_node("Wall").get_meta("roblox_id") == Info.prop(house, "PrimaryPart"), "links between instances are kept")
	# what you bump into
	_near(_down(-20, 0), 8, "top of the block")
	_near(_down(-10, 0), 6, "top of the ball")
	_near(_down(0, 0), 4, "top of the cylinder")
	_near(_down(4.8, 0), 4, "the cylinder lies along X")
	_near(_down(10, 3.9), 5.92, "the wedge is high at the back")
	_near(_down(10, -3.9), .08, "the wedge is low at the front")
	_near(_down(40, 0), 10, "an invisible part is still solid")
	_near(_down(50, 0), 0, "a part without CanCollide is not solid")
	_near(_down(30, 10), 2.5, "a SpecialMesh does not change what you bump into")
	# looks
	_check((block.material_override as StandardMaterial3D).albedo_color.is_equal_approx(Color8(0x30, 0xA0, 0xE0)), "the color is right")
	_check(is_equal_approx((w.get_node("Glass").material_override as StandardMaterial3D).albedo_color.a, .5), "transparency is right")
	_check(not w.get_node("Hidden").visible, "Transparency 1 can not be seen")
	_check((w.get_node("Head/Mesh") as MeshInstance3D).global_position.is_equal_approx(Vector3(30, 3, 10)), "SpecialMesh Offset")
	_check(is_equal_approx((w.get_node("Neon/Lamp") as OmniLight3D).omni_range, 30), "a light has its range")
	# interface
	var title: Control = main.get_node("StarterGui/Hud/Screen/Panel/Title")
	var panel: Control = title.get_parent()
	_near(panel.get_global_rect().get_center().x, root.get_visible_rect().size.x / 2, "AnchorPoint")
	_check(panel.size.is_equal_approx(Vector2(300, 80)) and title.size.is_equal_approx(panel.size), "UDim2 sizes")
	_check((title.get_node("Text") as Label).text == "Hello <Roblox> & Godot", "text is the same")
	# scripts
	var code := FileAccess.get_file_as_string(w.get_node("Kill").get_meta("roblox_script"))
	_check(code == "-- ünï\nscript.Parent.Touched:Connect(function() if 1 < 2 and \"a\" ~= \"b\" then print(\"hi\") end end)\n", "a script is copied exactly")
	_check(FileAccess.get_file_as_string("res://scripts/ReplicatedStorage/Shared (2).luau") == "return 2", "two scripts with one name both stay")
	# playing
	var player: CharacterBody3D = main.get_node("Player")
	_near(player.global_position.z, 30, "the player starts on the SpawnLocation")
	_check(player.walk_speed == 20.0, "WalkSpeed comes from StarterPlayer")
	for i in 240: await physics_frame
	_near(player.global_position.y, 3.5, "the player stands on the spawn")
	_check(player.is_on_floor(), "the player is on the floor")
	_near(w.get_node("Falling").global_position.y, 2, "a loose part falls on the ground")
	_near(w.get_node("WeldA").global_position.y, 10, "a welded part stays")
	if _failures == 0: print("Converted place check passed.")
	quit(0 if _failures == 0 else 1)
