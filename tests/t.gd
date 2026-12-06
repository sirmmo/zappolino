class_name T
## A tiny assertion helper for tests/run_tests.gd.

static var fails := []
## The running tree (tests/run_tests.gd sets it), for tests that need nodes in a scene.
static var tree: SceneTree


static func reset() -> void:
	fails = []


static func check(cond: bool, msg: String = "") -> void:
	if not cond:
		fails.append(msg if msg != "" else "check failed")


static func eq(a: Variant, b: Variant, msg: String = "") -> void:
	if a != b:
		fails.append("%s: expected %s, got %s" % [msg, str(b), str(a)])


static func near(a: float, b: float, eps: float, msg: String = "") -> void:
	if absf(a - b) > eps:
		fails.append("%s: expected %.3f ± %.3f, got %.3f" % [msg, b, eps, a])


## A match on a flat field for tests: [sim, bus]. specs: [{id, team, cls, owner, bot}].
static func match_on(world: World, specs: Array, mode: String = "secchia", rules_over: Dictionary = {}) -> Array:
	var r := Rules.defaults()
	for k in rules_over:
		r[k] = rules_over[k]
	var bus := Bus.new()
	var sim := Sim.new()
	sim.bus = bus
	bus.sim = sim
	sim.setup(world, r, mode, specs, 0, 3)
	bus.t = 0
	sim.step(0.0)
	return [sim, bus]


## Steps the match for secs seconds (events flushed every frame).
static func run(sim: Sim, bus: Bus, secs: float, dt: float = 1.0 / 30.0) -> void:
	var n := int(round(secs / dt))
	for i in n:
		bus.advance(dt)
		sim.step(dt)
		bus.flush()
