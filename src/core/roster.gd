class_name Roster
## Who fights: the people, then computer fighters to fill each side up to the rules' numbers.

## The usual make-up of a company, in the order places are filled (each class only if allowed).
const MIX := ["fante", "balestriere", "cavaliere", "pavesaro", "fante", "alfiere", "balestriere", "fante", "cavaliere", "pavesaro", "fante"]


## humans: [{owner, team, cls, name}]. Returns the fighters' specs: [{id, team, cls, owner, bot, name}].
## Bots belong to bot_owner (the host). Ids are 1, 2, 3... in order.
static func make(rules: Dictionary, mode: String, humans: Array, bot_owner: int = 1, seed_in: int = 1) -> Array:
	var sizes := Rules.team_sizes(rules, mode)
	var allowed := Rules.classes(rules)
	var specs := []
	var count := [0, 0]
	var id := 1
	for hm in humans:
		var t := clampi(int(hm.get("team", 0)), 0, 1)
		var c: String = hm.get("cls", "fante")
		if not allowed.has(c):
			c = allowed[0]
		specs.append({"id": id, "team": t, "cls": c, "owner": int(hm.get("owner", 1)), "bot": false, "name": str(hm.get("name", ""))})
		count[t] += 1
		id += 1
	if not rules.get("bots", true):
		return specs
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_in
	var names := Bots.NAMES.duplicate()
	for t in 2:
		var k := 0
		while count[t] < sizes[t]:
			var c := _pick(allowed, k)
			k += 1
			var nm: String = names[rng.randi() % names.size()]
			names.erase(nm)
			if names.is_empty():
				names = Bots.NAMES.duplicate()
			specs.append({"id": id, "team": t, "cls": c, "owner": bot_owner, "bot": true, "name": nm})
			count[t] += 1
			id += 1
	return specs


static func _pick(allowed: Array, k: int) -> String:
	for j in MIX.size():
		var c: String = MIX[(k + j) % MIX.size()]
		if allowed.has(c):
			return c
	return allowed[k % allowed.size()]
