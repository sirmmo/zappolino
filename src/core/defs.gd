class_name Defs
## Static definitions: the two communes, the fighters' classes, the modes.
## Pure data, no nodes: used by the simulation, the bots, the tests and the views alike.

const BOLOGNA := 0
const MODENA := 1
const TEAM_IDS := ["bologna", "modena"]

## Team colours: Bologna, the commune's red cross on white; Modena, the commune's yellow and blue.
const TEAM_MAIN := [Color(0.93, 0.91, 0.86), Color(0.95, 0.77, 0.16)]
const TEAM_SECOND := [Color(0.75, 0.10, 0.10), Color(0.13, 0.27, 0.62)]
## A strong colour each, for markers, the minimap and the score.
const TEAM_UI := [Color(0.84, 0.16, 0.14), Color(0.20, 0.42, 0.85)]

## The fighters. Speeds in metres (game units) a second, times in seconds.
## weapon: "melee" or "bolt"; reach in metres; arc: half-angle in degrees of a melee swing.
const CLASSES := {
	"cavaliere": {
		"hp": 150, "speed": 10.5, "accel": 9.0, "turn": 3.2, "radius": 0.9,
		"weapon": "melee", "dmg": 26, "charge": 34, "reach": 3.0, "arc": 40, "cooldown": 1.1,
		"mounted": true, "order": 0,
	},
	"balestriere": {
		"hp": 80, "speed": 5.7, "accel": 30.0, "turn": 12.0, "radius": 0.45,
		"weapon": "bolt", "dmg": 55, "range": 42.0, "bolt_speed": 46.0, "cooldown": 2.4,
		"melee_dmg": 12, "reach": 1.7, "arc": 55,
		"mounted": false, "order": 1,
	},
	"pavesaro": {
		"hp": 130, "speed": 5.0, "accel": 26.0, "turn": 10.0, "radius": 0.55,
		"weapon": "melee", "dmg": 24, "reach": 2.0, "arc": 50, "cooldown": 0.95,
		"block_arc": 65, "mounted": false, "order": 2,
	},
	"fante": {
		"hp": 100, "speed": 6.1, "accel": 30.0, "turn": 12.0, "radius": 0.45,
		"weapon": "melee", "dmg": 30, "reach": 2.7, "arc": 35, "cooldown": 0.8,
		"vs_mounted": 2.0, "mounted": false, "order": 3,
	},
	"alfiere": {
		"hp": 100, "speed": 6.0, "accel": 30.0, "turn": 12.0, "radius": 0.45,
		"weapon": "melee", "dmg": 18, "reach": 2.3, "arc": 50, "cooldown": 0.9,
		"aura": 10.0, "rally_cd": 18.0, "rally_heal": 30, "mounted": false, "order": 4,
	},
}
const CLASS_ORDER := ["cavaliere", "balestriere", "pavesaro", "fante", "alfiere"]

## The modes. "sym": both teams race for one bucket; otherwise Modena attacks Bologna's well.
## "score": the goals to win, proposed when the mode is chosen (the host may change it).
const MODES := {
	"secchia": {"map": "campo", "well": "pozzo_campo", "sym": true, "order": 0, "score": 3},
	"zappolino": {"map": "campo", "well": "pozzo_bologna", "sym": false, "order": 1, "score": 1},
	"corsa": {"map": "strada", "well": "pozzo_san_felice", "sym": false, "order": 2, "score": 1,
		"rules": {"defender_saves": false, "return_time": 12}},
}
const MODE_ORDER := ["secchia", "zappolino", "corsa"]

## Carrying and the bucket.
const PICKUP_RADIUS := 1.7
const PASS_RANGE := 16.0
const PASS_SPEED := 18.0
const BUCKET_BLOCK_STAGGER := 0.25

## Network: how far back the host looks when it judges a remote attack (ms).
const REWIND_MS := 150


static func cls(id: String) -> Dictionary:
	return CLASSES.get(id, CLASSES["fante"])


static func other(team: int) -> int:
	return 1 - team
