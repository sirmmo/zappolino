extends SceneTree
## Runs every tests/test_*.gd: each method named test_* is a test; T.check() records failures.
##   sh tools/godot.sh --headless -s tests/run_tests.gd [-- name-filter]

var failures := 0
var passed := 0
var _ran := false


func _initialize() -> void:
	T.tree = self


# On the first frame, so that tests may put nodes in the tree (their _ready runs at once).
func _process(_dt: float) -> bool:
	if not _ran:
		_ran = true
		_run()
	return false


func _run() -> void:
	var filter := ""
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		filter = args[0]
	var dir := DirAccess.open("res://tests")
	var files := []
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd"):
			files.append(f)
	files.sort()
	for f in files:
		var script: GDScript = load("res://tests/" + f)
		if script == null or not script.can_instantiate():
			failures += 1
			print("FAIL %s: does not load" % f)
			continue
		var inst = script.new()
		for m in inst.get_method_list():
			var n: String = m["name"]
			if not n.begins_with("test_"):
				continue
			if filter != "" and not (f + ":" + n).contains(filter):
				continue
			T.reset()
			inst.call(n)
			if T.fails.is_empty():
				passed += 1
			else:
				failures += 1
				print("FAIL %s:%s" % [f, n])
				for e in T.fails:
					print("    ", e)
	print("%d passed, %d failed" % [passed, failures])
	quit(1 if failures > 0 else 0)
