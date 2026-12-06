extends RefCounted
## Classes, attacks judged by the referee, the toggles that switch combat features off.


func _duel(ca: String, cb: String, rules: Dictionary = {}) -> Array:
	var w := World.flat()
	var specs := [{"id": 1, "team": 0, "cls": ca, "owner": 1}, {"id": 2, "team": 1, "cls": cb, "owner": 1},
		{"id": 3, "team": 0, "cls": "fante", "owner": 1}]
	var m := T.match_on(w, specs, "secchia", rules)
	var bus: Bus = m[1]
	bus.t = 10
	m[0].step(0.0)
	var a: Fighter = m[0].fighters[1]
	var b: Fighter = m[0].fighters[2]
	a.pos = Vector2(0, 30)
	a.h = 0.0
	b.pos = Vector2(1.8, 30)
	b.h = PI
	m[0].fighters[3].pos = Vector2(-50, -40)
	return m


func _strike(m: Array) -> void:
	m[0].fighters[1].in_attack = true
	T.run(m[0], m[1], 1.0 / 30.0)


func test_classes_defined() -> void:
	for c in Defs.CLASS_ORDER:
		var d := Defs.cls(c)
		for k in ["hp", "speed", "radius", "weapon", "dmg", "cooldown"]:
			T.check(d.has(k), c + " lacks " + k)
	T.check(Defs.cls("cavaliere")["speed"] > Defs.cls("fante")["speed"] * 1.5, "knights are fast")
	T.check(Defs.cls("pavesaro")["speed"] < Defs.cls("fante")["speed"], "pavesari are slow")


func test_melee_hit() -> void:
	var m := _duel("fante", "fante")
	_strike(m)
	T.eq(m[0].fighters[2].hp, 100 - 30, "a spear thrust")


func test_cooldown() -> void:
	var m := _duel("fante", "fante")
	_strike(m)
	_strike(m)
	T.eq(m[0].fighters[2].hp, 70, "the second thrust waits for the cooldown")
	T.run(m[0], m[1], 0.8)
	_strike(m)
	T.eq(m[0].fighters[2].hp, 40, "then strikes again")


func test_miss_out_of_reach_or_behind() -> void:
	var m := _duel("fante", "fante")
	m[0].fighters[2].pos = Vector2(5.0, 30)
	_strike(m)
	T.eq(m[0].fighters[2].hp, 100, "out of reach")
	var m2 := _duel("fante", "fante")
	m2[0].fighters[2].pos = Vector2(-1.8, 30)
	_strike(m2)
	T.eq(m2[0].fighters[2].hp, 100, "behind the attacker")


func test_spear_vs_horse() -> void:
	var m := _duel("fante", "cavaliere")
	m[0].fighters[2].pos = Vector2(2.3, 30)
	_strike(m)
	T.eq(m[0].fighters[2].hp, 150 - 60, "spears double against horses")
	var m2 := _duel("fante", "cavaliere", {"spear_vs_horse": false})
	m2[0].fighters[2].pos = Vector2(2.3, 30)
	_strike(m2)
	T.eq(m2[0].fighters[2].hp, 150 - 30, "toggle off: plain damage")


func test_knight_charge() -> void:
	var m := _duel("cavaliere", "fante")
	var a: Fighter = m[0].fighters[1]
	a.pos = Vector2(-30, 30)
	for i in 120:
		a.in_move = Vector2.RIGHT
		T.run(m[0], m[1], 1.0 / 30.0)
		if a.pos.x > m[0].fighters[2].pos.x - 3.4:
			break
	T.check(a.speed > 8.0, "galloping: %.1f" % a.speed)
	a.in_move = Vector2.RIGHT
	_strike(m)
	var b: Fighter = m[0].fighters[2]
	T.check(100 - b.hp > 40 or b.down, "a charge hits hard: %d" % (100 - b.hp))
	var m2 := _duel("cavaliere", "fante", {"charge": false})
	var a2: Fighter = m2[0].fighters[1]
	a2.pos = Vector2(-30, 30)
	for i in 120:
		a2.in_move = Vector2.RIGHT
		T.run(m2[0], m2[1], 1.0 / 30.0)
		if a2.pos.x > m2[0].fighters[2].pos.x - 3.4:
			break
	_strike(m2)
	T.eq(100 - m2[0].fighters[2].hp, 26, "no charge bonus when off")


func test_bolt_hits_and_pavese_blocks() -> void:
	var m := _duel("balestriere", "fante")
	var b: Fighter = m[0].fighters[2]
	b.pos = Vector2(20, 30)
	m[0].fighters[1].in_aim_id = 2
	_strike(m)
	T.run(m[0], m[1], 1.0)
	T.eq(b.hp, 100 - 55, "a bolt")
	var m2 := _duel("balestriere", "pavesaro")
	var p: Fighter = m2[0].fighters[2]
	p.pos = Vector2(20, 30)
	p.h = PI
	p.in_block = true
	T.run(m2[0], m2[1], 1.0 / 30.0)
	T.check(p.block, "the pavese is planted")
	m2[0].fighters[1].in_aim_id = 2
	p.in_block = true
	_strike(m2)
	for i in 30:
		p.in_block = true
		T.run(m2[0], m2[1], 1.0 / 30.0)
	T.eq(p.hp, 130, "the pavese stops the bolt")
	T.eq(m2[0].tally["blocks"], 1, "counted as a block")
	var m3 := _duel("balestriere", "pavesaro", {"pavese_block": false})
	var p3: Fighter = m3[0].fighters[2]
	p3.pos = Vector2(20, 30)
	p3.h = PI
	m3[0].fighters[1].in_aim_id = 2
	_strike(m3)
	for i in 30:
		p3.in_block = true
		T.run(m3[0], m3[1], 1.0 / 30.0)
	T.eq(p3.hp, 130 - 55, "toggle off: no block")


func test_hills_stop_bolts() -> void:
	var w := World.flat()
	# A ridge across the middle.
	w.nx = 3
	w.nz = 2
	w.cell = w.w / 2.0
	w.x0 = -w.w * 0.5
	w.z0 = -w.h * 0.5
	w.heights = PackedFloat32Array([0, 30, 0, 0, 30, 0])
	w.water = PackedByteArray([0, 0, 0, 0, 0, 0])
	var specs := [{"id": 1, "team": 0, "cls": "balestriere", "owner": 1}, {"id": 2, "team": 1, "cls": "fante", "owner": 1}]
	for blocked in [true, false]:
		var m := T.match_on(w, specs, "secchia", {"bolts_terrain": blocked})
		m[1].t = 10
		m[0].step(0.0)
		var a: Fighter = m[0].fighters[1]
		var b: Fighter = m[0].fighters[2]
		a.pos = Vector2(-20, 0)
		b.pos = Vector2(20, 0)
		a.h = 0.0
		a.in_aim_pitch = 0.0
		a.in_attack = true
		T.run(m[0], m[1], 1.5)
		if blocked:
			T.eq(b.hp, 100, "the hill took the bolt")
		else:
			T.check(b.hp <= 100, "bolts fly through hills when turned off")


func test_friendly_fire() -> void:
	for ff in [false, true]:
		var m := _duel("fante", "fante", {"friendly_fire": ff})
		var ally: Fighter = m[0].fighters[3]
		m[0].fighters[2].pos = Vector2(40, 0)
		ally.pos = Vector2(1.8, 30)
		_strike(m)
		T.eq(ally.hp < 100, ff, "friendly fire " + str(ff))


func test_fall_and_respawn() -> void:
	var m := _duel("fante", "fante", {"respawn_time": 4})
	var b: Fighter = m[0].fighters[2]
	b.hp = 20
	_strike(m)
	T.check(b.down, "fell")
	T.run(m[0], m[1], 3.5)
	T.check(b.down, "still down after 3.5 s")
	T.run(m[0], m[1], 1.0)
	T.check(not b.down, "back after 4 s")
	T.eq(b.hp, 100, "whole again")
	T.check(b.pos.distance_to(m[0].world.spawns[1][0]) < 30.0, "back at Modena's camp")


func test_no_respawn_waits_for_a_goal() -> void:
	var m := _duel("fante", "fante", {"respawn": false})
	var b: Fighter = m[0].fighters[2]
	b.hp = 20
	_strike(m)
	T.run(m[0], m[1], 10.0)
	T.check(b.down, "no quick return when respawn is off")


func test_knockback_toggle() -> void:
	for kb in [true, false]:
		var m := _duel("fante", "fante", {"knockback": kb})
		var b: Fighter = m[0].fighters[2]
		var before := b.pos
		_strike(m)
		T.run(m[0], m[1], 0.3)
		T.eq(b.pos.distance_to(before) > 0.5, kb, "knockback " + str(kb))


func test_banner_aura_and_rally() -> void:
	var m := _duel("fante", "fante")
	var banner: Fighter = m[0].add_fighter({"id": 4, "team": 1, "cls": "alfiere", "owner": 1})
	banner.pos = Vector2(1.8, 33)
	_strike(m)
	T.eq(m[0].fighters[2].hp, 100 - 24, "the banner's aura: a fifth less damage")
	m[0].fighters[2].hp = 50
	banner.in_rally = true
	T.run(m[0], m[1], 0.1)
	T.check(m[0].fighters[2].hp >= 80, "the rally heals the near: %d" % m[0].fighters[2].hp)
	var m2 := _duel("fante", "fante", {"banner_rally": false})
	var b2: Fighter = m2[0].add_fighter({"id": 4, "team": 1, "cls": "alfiere", "owner": 1})
	b2.pos = Vector2(1.8, 33)
	_strike(m2)
	T.eq(m2[0].fighters[2].hp, 70, "no aura when off")


func test_sprint_toggle() -> void:
	for on in [true, false]:
		var m := _duel("fante", "fante", {"sprint": on})
		var a: Fighter = m[0].fighters[1]
		m[0].fighters[2].pos = Vector2(60, -40)
		for i in 30:
			a.in_move = Vector2.RIGHT
			a.in_sprint = true
			T.run(m[0], m[1], 1.0 / 30.0)
		T.eq(a.speed > 7.0, on, "sprint " + str(on) + " speed %.1f" % a.speed)


func test_rivers_and_hills_toggles() -> void:
	var w := World.flat()
	w.water = PackedByteArray([1, 1, 1, 1])
	for on in [true, false]:
		var m := T.match_on(w, [{"id": 1, "team": 0, "cls": "fante", "owner": 1}], "secchia", {"rivers_slow": on})
		m[1].t = 10
		m[0].step(0.0)
		var a: Fighter = m[0].fighters[1]
		for i in 30:
			a.in_move = Vector2.UP
			T.run(m[0], m[1], 1.0 / 30.0)
		T.eq(a.speed < 5.0, on, "rivers slow " + str(on))
	var hill := World.flat()
	hill.heights = PackedFloat32Array([0, 0, 120, 120])
	for on in [true, false]:
		var m := T.match_on(hill, [{"id": 1, "team": 0, "cls": "fante", "owner": 1}], "secchia", {"hills_slow": on})
		m[1].t = 10
		m[0].step(0.0)
		var a: Fighter = m[0].fighters[1]
		for i in 30:
			a.in_move = Vector2.DOWN
			T.run(m[0], m[1], 1.0 / 30.0)
		T.eq(a.speed < 5.5, on, "hills slow " + str(on) + " %.2f" % a.speed)


func test_only_owner_and_host_count() -> void:
	var m := _duel("fante", "fante")
	var bus: Bus = m[1]
	bus.send_as(2, "atk", {"f": 1, "k": "m", "x": 0, "z": 30, "h": 0, "v": 0})
	bus.flush()
	T.eq(m[0].fighters[2].hp, 100, "a peer cannot attack with someone else's fighter")
	bus.send_as(2, "hit", {"v": 2, "a": 1, "d": 90})
	bus.flush()
	T.eq(m[0].fighters[2].hp, 100, "only the host's hits count")
	bus.send_as(1, "hit", {"v": 2, "a": 1, "d": 90})
	bus.flush()
	T.eq(m[0].fighters[2].hp, 10, "the host's hit counts")


func test_class_change_at_respawn() -> void:
	var m := _duel("fante", "fante", {"respawn_time": 2})
	var bus: Bus = m[1]
	bus.send_as(1, "cls", {"f": 2, "c": "balestriere"})
	bus.flush()
	T.eq(m[0].fighters[2].cls, "fante", "not mid-fight")
	m[0].fighters[2].hp = 10
	_strike(m)
	T.run(m[0], m[1], 2.5)
	T.eq(m[0].fighters[2].cls, "balestriere", "after falling")
	var m2 := _duel("fante", "fante", {"class_balestriere": false})
	m2[1].send_as(1, "cls", {"f": 2, "c": "balestriere"})
	m2[1].flush()
	T.eq(m2[0].fighters[2].next_cls, "", "a disabled class cannot be chosen")
