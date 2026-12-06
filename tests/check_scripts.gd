extends SceneTree
## Loads every script under res://src and res://tests: parse and compile errors show up here.
func _init() -> void:
	var bad := 0
	for dir in ["res://src", "res://src/core", "res://src/game", "res://src/net", "res://tests"]:
		var d := DirAccess.open(dir)
		if d == null:
			continue
		for f in d.get_files():
			if f.ends_with(".gd"):
				var s: GDScript = load(dir + "/" + f)
				if s == null or not s.can_instantiate():
					print("BAD ", dir + "/" + f)
					bad += 1
	print("scripts checked, %d bad" % bad)
	quit(1 if bad > 0 else 0)
