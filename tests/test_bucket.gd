extends RefCounted
## The bucket's rules: the pickup claim, carrying, passing, dropping, the return, the goal.


func _two(rules: Dictionary = {}, mode: String = "secchia", cls_a: String = "fante", cls_b: String = "fante") -> Array:
	var w := World.flat()
	var specs := [
		{"id": 1, "team": 0, "cls": cls_a, "owner": 1},
		{"id": 2, "team": 1, "cls": cls_b, "owner": 2},
		{"id": 3, "team": 0, "cls": "fante", "owner": 1},
	]
	var m := T.match_on(w, specs, mode, rules)
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	bus.t = 10
	sim.step(0.0)
	return m


func test_first_claim_wins() -> void:
	var m := _two()
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	T.eq(sim.phase, "play", "playing")
	bus.claim_as(2, "bucket:0", {"f": 2})
	bus.claim_as(1, "bucket:0", {"f": 1})
	bus.flush()
	T.eq(sim.b_state, Sim.B.CARRIED, "carried")
	T.eq(sim.b_carrier, 2, "the first to claim has it")


func test_touching_claims_automatically() -> void:
	var m := _two()
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	var a: Fighter = sim.fighters[1]
	a.pos = sim.b_pos + Vector2(1.0, 0)
	T.run(sim, bus, 0.1)
	T.eq(sim.b_carrier, 1, "walked onto it and took it")
	T.eq(bus.claims.get("bucket:0"), 1, "through a claim")


func test_claim_for_someone_elses_fighter_is_refused() -> void:
	var m := _two()
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	bus.claim_as(2, "bucket:0", {"f": 1})
	bus.flush()
	T.eq(sim.b_state, Sim.B.WELL, "not taken")
	T.eq(sim.b_n, 1, "the spent resource moves the bucket to its next generation")
	bus.claim_as(1, "bucket:1", {"f": 1})
	bus.flush()
	T.eq(sim.b_carrier, 1, "the next claim works")


func test_carrying_slows_and_disarms() -> void:
	var m := _two()
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	var a: Fighter = sim.fighters[1]
	var c: Fighter = sim.fighters[3]
	bus.claim_as(1, "bucket:0", {"f": 1})
	bus.flush()
	a.pos = Vector2(0, -20)
	c.pos = Vector2(0, 20)
	for i in 30:
		a.in_move = Vector2.RIGHT
		c.in_move = Vector2.RIGHT
		T.run(sim, bus, 1.0 / 30.0)
	T.near(a.speed / c.speed, 0.75, 0.03, "carrier at three quarters speed")
	var before: int = sim.fighters[2].hp
	sim.fighters[2].pos = a.pos + Vector2(1.2, 0)
	a.h = 0.0
	a.in_attack = true
	T.run(sim, bus, 0.1)
	T.eq(sim.fighters[2].hp, before, "the carrier cannot strike")


func test_carry_toggles_off() -> void:
	var m := _two({"carry_slow": false, "carrier_unarmed": false})
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	var a: Fighter = sim.fighters[1]
	var c: Fighter = sim.fighters[3]
	bus.claim_as(1, "bucket:0", {"f": 1})
	bus.flush()
	a.pos = Vector2(0, -20)
	c.pos = Vector2(0, 20)
	for i in 30:
		a.in_move = Vector2.RIGHT
		c.in_move = Vector2.RIGHT
		T.run(sim, bus, 1.0 / 30.0)
	T.near(a.speed / c.speed, 1.0, 0.03, "no slowdown")
	var e: Fighter = sim.fighters[2]
	e.pos = a.pos + Vector2(1.2, 0)
	a.h = 0.0
	var before := e.hp
	a.in_attack = true
	T.run(sim, bus, 0.1)
	T.check(e.hp < before, "the carrier strikes when allowed")


func test_pass_flies_and_lands() -> void:
	var m := _two()
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	var a: Fighter = sim.fighters[1]
	var c: Fighter = sim.fighters[3]
	sim.fighters[2].pos = Vector2(-60, 40)
	bus.claim_as(1, "bucket:0", {"f": 1})
	bus.flush()
	a.pos = Vector2(0, 0)
	a.h = 0.0
	c.pos = Vector2(9, 0)
	a.in_pass = true
	T.run(sim, bus, 1.0 / 30.0)
	T.eq(sim.b_state, Sim.B.FLYING, "in the air")
	T.near(sim.b_pos.x, 9.0, 1.0, "toward the ally")
	T.run(sim, bus, 1.5)
	T.eq(sim.b_carrier, 3, "the ally caught it (by its own claim)")
	T.eq(sim.tally["passes"][0], 1, "counted")


func test_pass_toggle_off() -> void:
	var m := _two({"pass": false})
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	bus.claim_as(1, "bucket:0", {"f": 1})
	bus.flush()
	bus.send_as(1, "pass", {"f": 1, "n": sim.b_n, "x": 0, "z": 0, "tx": 5, "tz": 0})
	bus.flush()
	T.eq(sim.b_state, Sim.B.CARRIED, "passing is off")


func test_drop_and_return() -> void:
	var m := _two({"return_time": 5})
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	var a: Fighter = sim.fighters[1]
	bus.claim_as(1, "bucket:0", {"f": 1})
	bus.flush()
	a.pos = Vector2(30, 10)
	T.run(sim, bus, 0.1)
	a.in_drop = true
	T.run(sim, bus, 0.1)
	T.eq(sim.b_state, Sim.B.DROPPED, "dropped")
	T.near(sim.b_pos.distance_to(Vector2(30, 10)), 0.0, 0.5, "where it was dropped")
	a.pos = Vector2(60, 40)
	sim.fighters[3].pos = Vector2(60, 45)
	T.run(sim, bus, 4.0)
	T.eq(sim.b_state, Sim.B.DROPPED, "still there after 4 s")
	T.run(sim, bus, 1.5)
	T.eq(sim.b_state, Sim.B.WELL, "back at its well after 5 s")
	T.eq(sim.b_pos, sim.b_well, "at the well")


func test_no_return_when_off() -> void:
	var m := _two({"bucket_return": false, "return_time": 5})
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	bus.claim_as(1, "bucket:0", {"f": 1})
	bus.flush()
	sim.fighters[1].pos = Vector2(30, 10)
	T.run(sim, bus, 0.1)
	bus.send_as(1, "drop", {"f": 1, "n": sim.b_n, "x": 30, "z": 10})
	bus.flush()
	sim.fighters[1].pos = Vector2(60, 40)
	T.run(sim, bus, 8.0)
	T.eq(sim.b_state, Sim.B.DROPPED, "stays where it fell")


func test_drop_toggle_off() -> void:
	var m := _two({"drop": false})
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	bus.claim_as(1, "bucket:0", {"f": 1})
	bus.flush()
	sim.fighters[1].in_drop = true
	T.run(sim, bus, 0.1)
	T.eq(sim.b_state, Sim.B.CARRIED, "cannot drop")


func test_carrier_falls_and_drops() -> void:
	var m := _two()
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	bus.claim_as(1, "bucket:0", {"f": 1})
	bus.flush()
	sim.fighters[1].pos = Vector2(20, 5)
	T.run(sim, bus, 0.1)
	bus.send_as(1, "hit", {"v": 1, "a": 2, "d": 500, "x": 20, "z": 5})
	bus.flush()
	T.check(sim.fighters[1].down, "fallen")
	T.eq(sim.b_state, Sim.B.DROPPED, "the bucket fell with them")
	T.near(sim.b_pos.distance_to(Vector2(20, 5)), 0.0, 0.5, "where they fell")


func test_goal_scores_and_resets() -> void:
	var m := _two()
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	var a: Fighter = sim.fighters[1]
	bus.claim_as(1, "bucket:0", {"f": 1})
	bus.flush()
	a.pos = sim.world.goals[0]["pos"] + Vector2(-2, 0)
	T.run(sim, bus, 0.2)
	T.eq(sim.score, [1, 0], "Bologna scored")
	T.eq(sim.b_state, Sim.B.WELL, "the bucket is back at its well")
	T.eq(a.st["goals"], 1, "the carrier's goal")


func test_wrong_goal_does_not_score() -> void:
	var m := _two()
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	bus.claim_as(1, "bucket:0", {"f": 1})
	bus.flush()
	sim.fighters[1].pos = sim.world.goals[1]["pos"]
	T.run(sim, bus, 0.2)
	T.eq(sim.score, [0, 0], "no goal in the enemy's camp")


func test_score_limit_ends() -> void:
	var m := _two({"score_limit": 1})
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	bus.claim_as(2, "bucket:0", {"f": 2})
	bus.flush()
	sim.fighters[2].pos = sim.world.goals[1]["pos"]
	T.run(sim, bus, 0.2)
	T.eq(sim.phase, "end", "ended")
	T.eq(sim.winner, Defs.MODENA, "Modena won")


func test_knight_cannot_carry_unless_allowed() -> void:
	var m := _two({}, "secchia", "cavaliere")
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	var k: Fighter = sim.fighters[1]
	k.pos = sim.b_pos + Vector2(1, 0)
	T.run(sim, bus, 0.2)
	T.eq(sim.b_state, Sim.B.WELL, "a mounted knight does not take it")
	var m2 := _two({"knight_carry": true}, "secchia", "cavaliere")
	var sim2: Sim = m2[0]
	sim2.fighters[1].pos = sim2.b_pos + Vector2(1, 0)
	T.run(sim2, m2[1], 0.2)
	T.eq(sim2.b_carrier, 1, "allowed: the knight takes it")
	T.near(sim2.carry_factor(sim2.fighters[1]), 0.55, 0.01, "and carries it slowly")


func test_stale_claim_ignored() -> void:
	var m := _two()
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	bus.claim_as(1, "bucket:0", {"f": 1})
	bus.flush()
	bus.send_as(1, "drop", {"f": 1, "n": 0, "x": 5, "z": 5})
	bus.flush()
	T.eq(sim.b_n, 1, "next generation")
	bus.send_as(2, "claim", {"res": "bucket:0", "data": {"f": 2}})
	bus.flush()
	T.eq(sim.b_state, Sim.B.DROPPED, "an old claim does nothing")
	T.eq(sim.b_n, 1, "nor spends the current one")


func test_defender_saves_in_asymmetric_mode() -> void:
	var m := _two({}, "zappolino")
	var sim: Sim = m[0]
	var bus: Bus = m[1]
	var a: Fighter = sim.fighters[1]
	a.pos = sim.b_well + Vector2(1, 0)
	T.run(sim, bus, 0.2)
	T.eq(sim.b_state, Sim.B.WELL, "Bologna does not lift its own bucket from the well")
	bus.claim_as(2, "bucket:%d" % sim.b_n, {"f": 2})
	bus.flush()
	T.eq(sim.b_carrier, 2, "Modena takes it")
	bus.send_as(2, "drop", {"f": 2, "n": sim.b_n, "x": 0, "z": 0})
	bus.flush()
	a.pos = Vector2(0.5, 0)
	T.run(sim, bus, 0.2)
	T.eq(sim.b_state, Sim.B.WELL, "a defender's touch takes it home")
	T.eq(sim.tally["saves"], 1, "a save")
