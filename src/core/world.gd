class_name World
extends RefCounted
## A map: the ground's heights (from the DEM), the obstacles (houses, walls, trees, wells), the
## rivers, the named places (wells, camps, gates) and the bots' waypoints. Built by
## tools/build_maps.py into maps/<id>.json (+ maps/<id>.bin, the heights). Coordinates: x east,
## z south (Godot's), in game metres, the map centred on 0.

var id := ""
var w := 200.0
var h := 200.0
var nx := 2
var nz := 2
var cell := 200.0
var x0 := -100.0          # the height grid's west edge (it may reach past the playable area: scenery)
var z0 := -100.0          # its north edge
var heights := PackedFloat32Array()
var water := PackedByteArray()
var points := {}          # name -> Vector2
var goals := [{}, {}]     # team -> {pos: Vector2, r: float}
var spawns := [[], []]    # team -> [Vector2]
var circles := PackedFloat32Array()   # x, z, r
var boxes := PackedFloat32Array()     # x, z, rot, hw, hd
var segs := PackedFloat32Array()      # x1, z1, x2, z2, half thickness
var waypoints := []       # [Vector2]
var links := []           # [[i, j]]
var data := {}            # the whole JSON, for the views (roads, villages, labels...)

const BUCKET := 8.0
var _grid := {}           # Vector2i -> [obstacle refs]: [kind, index]


static func flat(width: float = 200.0, depth: float = 120.0) -> World:
	var m := World.new()
	m.id = "flat"
	m.w = width
	m.h = depth
	m.nx = 2
	m.nz = 2
	m.cell = maxf(width, depth)
	m.x0 = -width * 0.5
	m.z0 = -depth * 0.5
	m.heights = PackedFloat32Array([0, 0, 0, 0])
	m.water = PackedByteArray([0, 0, 0, 0])
	m.points = {
		"pozzo_campo": Vector2.ZERO,
		"pozzo_bologna": Vector2(width * 0.35, 0),
		"pozzo_san_felice": Vector2(width * 0.4, 0),
	}
	m.goals = [{"pos": Vector2(width * 0.42, 0), "r": 8.0}, {"pos": Vector2(-width * 0.42, 0), "r": 8.0}]
	m.spawns = [[], []]
	for i in 6:
		m.spawns[0].append(Vector2(width * 0.42, -10 + i * 4))
		m.spawns[1].append(Vector2(-width * 0.42, -10 + i * 4))
	m._index()
	return m


static func load_map(map_id: String, base: String = "res://maps/") -> World:
	var m := World.new()
	var f := FileAccess.open(base + map_id + ".json", FileAccess.READ)
	if f == null:
		push_error("map %s not found" % map_id)
		return World.flat()
	var j: Variant = JSON.parse_string(f.get_as_text())
	if typeof(j) != TYPE_DICTIONARY:
		push_error("map %s unreadable" % map_id)
		return World.flat()
	m.data = j
	m.id = map_id
	m.w = j["size"][0]
	m.h = j["size"][1]
	var g: Dictionary = j["grid"]
	m.nx = int(g["nx"])
	m.nz = int(g["nz"])
	m.cell = float(g["cell"])
	m.x0 = float(g["x0"])
	m.z0 = float(g["z0"])
	var b := FileAccess.get_file_as_bytes(base + map_id + ".bin")
	var n := m.nx * m.nz
	m.heights.resize(n)
	m.water.resize(n)
	var base_h: float = g["base"]
	var step: float = g["step"]
	for i in n:
		var v := b.decode_u16(i * 2)
		m.heights[i] = base_h + float(v & 0x7fff) * step
		m.water[i] = 1 if (v & 0x8000) else 0
	for k in j["points"]:
		var p: Array = j["points"][k]
		m.points[k] = Vector2(p[0], p[1])
	for t in 2:
		var gl: Dictionary = j["goals"][t]
		m.goals[t] = {"pos": Vector2(gl["x"], gl["z"]), "r": float(gl["r"])}
		m.spawns[t] = []
		for s in j["spawns"][t]:
			m.spawns[t].append(Vector2(s[0], s[1]))
	for c in j.get("circles", []):
		m.circles.append_array(PackedFloat32Array([c[0], c[1], c[2]]))
	for bx in j.get("boxes", []):
		m.boxes.append_array(PackedFloat32Array([bx[0], bx[1], bx[2], bx[3], bx[4]]))
	for s in j.get("segs", []):
		m.segs.append_array(PackedFloat32Array([s[0], s[1], s[2], s[3], s[4]]))
	for p in j.get("waypoints", []):
		m.waypoints.append(Vector2(p[0], p[1]))
	m.links = j.get("links", [])
	m._index()
	return m


## The goal and spawns can be overridden per mode (the map JSON has "modes": {mode: {...}}).
func for_mode(mode: String) -> void:
	var mm: Dictionary = data.get("modes", {}).get(mode, {})
	if mm.has("goals"):
		for t in 2:
			var gl: Dictionary = mm["goals"][t]
			goals[t] = {"pos": Vector2(gl["x"], gl["z"]), "r": float(gl["r"])}
	if mm.has("spawns"):
		for t in 2:
			spawns[t] = []
			for s in mm["spawns"][t]:
				spawns[t].append(Vector2(s[0], s[1]))


# ---- heights

func height(x: float, z: float) -> float:
	var fx := clampf((x - x0) / cell, 0.0, nx - 1.001)
	var fz := clampf((z - z0) / cell, 0.0, nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var i := iz * nx + ix
	var a := heights[i]
	var b := heights[i + 1]
	var c := heights[i + nx]
	var d := heights[i + nx + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)


func height_v(p: Vector2) -> float:
	return height(p.x, p.y)


## The slope along a direction: metres up per metre forward.
func slope(p: Vector2, dir: Vector2) -> float:
	if dir.length_squared() < 0.0001:
		return 0.0
	var d := dir.normalized()
	return (height_v(p + d) - height_v(p - d)) * 0.5


func is_water(p: Vector2) -> bool:
	var ix := int(round((p.x - x0) / cell))
	var iz := int(round((p.y - z0) / cell))
	if ix < 0 or iz < 0 or ix >= nx or iz >= nz:
		return false
	return water[iz * nx + ix] == 1


func inside(p: Vector2, margin: float = 0.0) -> bool:
	return absf(p.x) <= w * 0.5 - margin and absf(p.y) <= h * 0.5 - margin


# ---- obstacles

func _key(x: float, z: float) -> Vector2i:
	return Vector2i(int(floor(x / BUCKET)), int(floor(z / BUCKET)))


func _add(kind: int, idx: int, minp: Vector2, maxp: Vector2) -> void:
	var a := _key(minp.x, minp.y)
	var b := _key(maxp.x, maxp.y)
	for gx in range(a.x, b.x + 1):
		for gz in range(a.y, b.y + 1):
			var k := Vector2i(gx, gz)
			if not _grid.has(k):
				_grid[k] = []
			_grid[k].append(Vector2i(kind, idx))


func _index() -> void:
	_grid.clear()
	for i in range(0, circles.size(), 3):
		var c := Vector2(circles[i], circles[i + 1])
		var r := circles[i + 2]
		_add(0, i, c - Vector2(r, r), c + Vector2(r, r))
	for i in range(0, boxes.size(), 5):
		var c := Vector2(boxes[i], boxes[i + 1])
		var r := Vector2(boxes[i + 3], boxes[i + 4]).length()
		_add(1, i, c - Vector2(r, r), c + Vector2(r, r))
	for i in range(0, segs.size(), 5):
		var a := Vector2(segs[i], segs[i + 1])
		var b := Vector2(segs[i + 2], segs[i + 3])
		var t := segs[i + 4]
		_add(2, i, Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(t, t), Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(t, t))


func _near(p: Vector2, r: float) -> Array:
	var out := {}
	var a := _key(p.x - r, p.y - r)
	var b := _key(p.x + r, p.y + r)
	for gx in range(a.x, b.x + 1):
		for gz in range(a.y, b.y + 1):
			var l: Variant = _grid.get(Vector2i(gx, gz))
			if l != null:
				for o in l:
					out[o] = true
	return out.keys()


## Pushes a circle (centre p, radius r) out of every obstacle and back inside the map.
func resolve(p: Vector2, r: float) -> Vector2:
	for o in _near(p, r + 1.0):
		var i: int = o.y
		match o.x:
			0:
				var c := Vector2(circles[i], circles[i + 1])
				var rr := circles[i + 2] + r
				var d := p - c
				var l := d.length()
				if l < rr:
					p = c + (d / l if l > 0.0001 else Vector2.RIGHT) * rr
			1:
				p = _push_box(p, r, i)
			2:
				var a := Vector2(segs[i], segs[i + 1])
				var b := Vector2(segs[i + 2], segs[i + 3])
				var rr := segs[i + 4] + r
				var q := Geometry2D.get_closest_point_to_segment(p, a, b)
				var d := p - q
				var l := d.length()
				if l < rr:
					var nrm := d / l if l > 0.0001 else (b - a).orthogonal().normalized()
					p = q + nrm * rr
	var m := 1.0
	p.x = clampf(p.x, -w * 0.5 + m, w * 0.5 - m)
	p.y = clampf(p.y, -h * 0.5 + m, h * 0.5 - m)
	return p


func _push_box(p: Vector2, r: float, i: int) -> Vector2:
	var c := Vector2(boxes[i], boxes[i + 1])
	var rot := boxes[i + 2]
	var hw := boxes[i + 3]
	var hd := boxes[i + 4]
	var local := (p - c).rotated(-rot)
	var q := Vector2(clampf(local.x, -hw, hw), clampf(local.y, -hd, hd))
	var d := local - q
	var l := d.length()
	if l >= r:
		return p
	if l < 0.0001:
		# Inside: out by the nearest side.
		var dx := hw - absf(local.x)
		var dz := hd - absf(local.y)
		if dx < dz:
			local.x = signf(local.x if local.x != 0 else 1.0) * (hw + r)
		else:
			local.y = signf(local.y if local.y != 0 else 1.0) * (hd + r)
	else:
		local = q + d / l * r
	return c + local.rotated(rot)


## Is p clear of obstacles (for spawns and the bucket's landing)?
func clear(p: Vector2, r: float) -> bool:
	return resolve(p, r).distance_squared_to(p) < 0.0001


## Does the segment a-b cross a wall (segments) or a building (boxes)? For bots and passes.
func blocked(a: Vector2, b: Vector2) -> bool:
	var mid := (a + b) * 0.5
	var r := a.distance_to(b) * 0.5 + 1.0
	for o in _near(mid, r):
		var i: int = o.y
		if o.x == 2:
			var p1 := Vector2(segs[i], segs[i + 1])
			var p2 := Vector2(segs[i + 2], segs[i + 3])
			if Geometry2D.segment_intersects_segment(a, b, p1, p2) != null:
				return true
		elif o.x == 1:
			var c := Vector2(boxes[i], boxes[i + 1])
			var rot := boxes[i + 2]
			var hw := boxes[i + 3]
			var hd := boxes[i + 4]
			var la := (a - c).rotated(-rot)
			var lb := (b - c).rotated(-rot)
			var poly := PackedVector2Array([Vector2(-hw, -hd), Vector2(hw, -hd), Vector2(hw, hd), Vector2(-hw, hd)])
			if Geometry2D.is_point_in_polygon(la, poly) or Geometry2D.is_point_in_polygon(lb, poly):
				return true
			for k in 4:
				if Geometry2D.segment_intersects_segment(la, lb, poly[k], poly[(k + 1) % 4]) != null:
					return true
	return false


## Can a bolt fly straight from a (height ya) to b (height yb) without hitting the ground?
func line_of_sight(a: Vector2, ya: float, b: Vector2, yb: float) -> bool:
	var d := a.distance_to(b)
	var n := int(d / 2.0) + 1
	for k in range(1, n):
		var t := float(k) / n
		var p := a.lerp(b, t)
		if height_v(p) > lerpf(ya, yb, t) + 0.1:
			return false
	return true


# ---- bots' paths

## The waypoints from a to b: straight when nothing is in the way, else through the graph.
func path(a: Vector2, b: Vector2) -> Array:
	if waypoints.is_empty() or not blocked(a, b):
		return [b]
	var start := _nearest_visible(a)
	var goal := _nearest_visible(b)
	if start < 0 or goal < 0:
		return [b]
	# A* over the small graph.
	var adj := {}
	for l in links:
		var i: int = l[0]
		var j: int = l[1]
		if not adj.has(i):
			adj[i] = []
		if not adj.has(j):
			adj[j] = []
		adj[i].append(j)
		adj[j].append(i)
	var open := [start]
	var came := {}
	var g := {start: 0.0}
	while not open.is_empty():
		var best := 0
		for k in range(1, open.size()):
			if g[open[k]] + waypoints[open[k]].distance_to(b) < g[open[best]] + waypoints[open[best]].distance_to(b):
				best = k
		var cur: int = open[best]
		open.remove_at(best)
		if cur == goal:
			var out := [b]
			var c := cur
			while true:
				out.push_front(waypoints[c])
				if not came.has(c):
					break
				c = came[c]
			return out
		for nb in adj.get(cur, []):
			var ng: float = g[cur] + waypoints[cur].distance_to(waypoints[nb])
			if not g.has(nb) or ng < g[nb]:
				g[nb] = ng
				came[nb] = cur
				if not open.has(nb):
					open.append(nb)
	return [b]


func _nearest_visible(p: Vector2) -> int:
	var best := -1
	var bd := INF
	for i in waypoints.size():
		var d := p.distance_squared_to(waypoints[i])
		if d < bd and not blocked(p, waypoints[i]):
			bd = d
			best = i
	if best < 0:
		for i in waypoints.size():
			var d := p.distance_squared_to(waypoints[i])
			if d < bd:
				bd = d
				best = i
	return best
