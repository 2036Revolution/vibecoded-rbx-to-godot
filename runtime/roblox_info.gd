extends RefCounted
## Reads what a converted node was in Roblox.

static func roblox_class(n: Node) -> String: return n.get_meta("roblox_class", "")
static func roblox_name(n: Node) -> String: return n.get_meta("roblox_name", String(n.name))

## A Roblox property. Values that most instances of a class share are written once, on the Workspace (or Model) scene.
static func prop(n: Node, name: String, fallback = null):
	var own: Dictionary = n.get_meta("roblox", {})
	if own.has(name): return own[name]
	for s in n.get_tree().get_nodes_in_group("roblox_usual"):
		var usual: Dictionary = s.get_meta("roblox_usual").get(roblox_class(n), {})
		if usual.has(name): return usual[name]
	return fallback
