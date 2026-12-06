class_name Forts
## The castles, the abbey, Bologna's gates, palisade and towers, the wells: built with Arch's kit
## (the MegaKit's brick, stone, tiles and wood) to each place's plan. Square merlons, as on the
## Guelph castles of Bologna's contado; brick on the plain, stone and brick in the hills.
##
## Zappolino's castle stands in the field, so it is drawn on its obstacle alone (a 5.2 m square:
## a keep on a battered base); Oliveto and Monteveglio stand beyond the field and get their walls,
## towers, gates and the abbey church.

const BRICK := Arch.BRICK_TINT
const W := Color.WHITE


## The rocca of Zappolino: a battered stone base, a brick block with its battlements, a taller
## keep with a tiled roof inside its merlons. Fits a 5.2 m square (plus 0.4 at most).
static func rocca() -> ArrayMesh:
	var k := Arch.Kit.new()
	var s := 5.2
	# The batter: a stone frustum from 5.8 at the foot to 5.2, down into the hill.
	k.cyl("stone", Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0, -3.0, 0)), s * 0.5 * 1.414 + 0.45, s * 0.5 * 1.414, 4.6, 4, Arch.STONE_TINT, 0)
	k.box("trim", Transform3D(Basis(), Vector3(0, 1.65, 0)), Vector3(s + 0.08, 0.2, s + 0.08), W, 63, Arch.SMOOTH)
	# The block: brick to 7 m, stone quoins.
	k.box("brick", Transform3D(Basis(), Vector3(0, 4.525, 0)), Vector3(s, 5.55, s), BRICK, 1 | 2 | 16 | 32)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("trim", Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(sx * (s * 0.5 - 0.2), 4.3, sz * (s * 0.5 + 0.02))), Vector3(5.1, 0.42, 0.06), Arch.QUOIN, 1 | 2 | 16 | 32, Arch.BLOCKS)
			k.box("trim", Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(sx * (s * 0.5 + 0.02), 4.3, sz * (s * 0.5 - 0.2))), Vector3(5.1, 0.06, 0.42), Arch.QUOIN, 1 | 2 | 16 | 32, Arch.BLOCKS)
	# The block's crown stands out on corbels above head height, with a round bartizan at each
	# corner (above the obstacle's line only from 6 m up).
	k.battlements("brick", Transform3D(), s, s, 7.9, BRICK, 0.4)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector3(sx * (s * 0.5 + 0.1), 0, sz * (s * 0.5 + 0.1))
			k.cyl("brick", Transform3D(Basis(), c + Vector3(0, 5.6, 0)), 0.15, 0.75, 1.2, 10, BRICK.darkened(0.05), 0)
			k.cyl("brick", Transform3D(Basis(), c + Vector3(0, 6.8, 0)), 0.75, 0.75, 2.1, 10, BRICK, 0)
			k.cyl("tiles", Transform3D(Basis(), c + Vector3(0, 8.9, 0)), 0.95, 0.0, 1.5, 10, Arch.TILE_TINT, 0)
			k.box("flat", Transform3D(Basis(Vector3.UP, atan2(sx, sz)), c + Vector3(0, 7.9, 0) + Vector3(sx, 0, sz).normalized() * 0.74), Vector3(0.1, 0.6, 0.04), Arch.DARK, 63)
	# The west door, the slits.
	var west := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-s * 0.5, 0, 0))
	k.piece("Door_1_Round", west * Transform3D(Basis(), Vector3(-0.5, 1.75, 0.07)), W)
	k.box("trim", west * Transform3D(Basis(), Vector3(0, 1.75, 0.3)), Vector3(1.5, 0.16, 0.6), W, 63, Arch.SMOOTH)
	for i in 4:
		var f := Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, s * 0.5))
		for x in [-1.3, 1.3]:
			k.box("flat", f * Transform3D(Basis(), Vector3(x, 4.6, 0.01)), Vector3(0.12, 0.9, 0.02), Arch.DARK, 16)
	# The keep: brick, slits, a wooden hoarding round its top under a tiled roof.
	var t := 3.8
	var top := 15.5
	var kc := Vector3(0, 0, 0.3)
	k.box("brick", Transform3D(Basis(), kc + Vector3(0, (7.9 + top) * 0.5, 0)), Vector3(t, top - 7.9, t), BRICK.darkened(0.04), 1 | 2 | 16 | 32)
	for i in 4:
		var f := Transform3D(Basis(Vector3.UP, i * PI * 0.5), kc) * Transform3D(Basis(), Vector3(0, 0, t * 0.5))
		k.box("flat", f * Transform3D(Basis(), Vector3(0, 10.4, 0.01)), Vector3(0.12, 1.0, 0.02), Arch.DARK, 16)
		k.window(f * Transform3D(Basis(), Vector3(0, 12.6, 0)), 0.42, 0.9, "")
		# The hoarding: planks on beams, standing out 0.6 m.
		var b := Basis(Vector3.UP, i * PI * 0.5)
		k.box("wood", Transform3D(b, kc + b * Vector3(0, top + 0.9, t * 0.5 + 0.6)), Vector3(t + 1.2, 1.6, 0.1), Color(0.85, 0.8, 0.75), 63, Arch.PLANKS)
		k.box("wood", Transform3D(b, kc + b * Vector3(0, top + 0.05, t * 0.5 + 0.3)), Vector3(t + 1.2, 0.12, 0.7), W, 63, Arch.DARK_WOOD)
		for j in 3:
			k.box("wood", Transform3D(b, kc + b * Vector3((j - 1) * t * 0.4, top - 0.35, t * 0.5 + 0.3)), Vector3(0.14, 0.14, 0.8), W, 63, Arch.DARK_WOOD)
	k.box("brick", Transform3D(Basis(), kc + Vector3(0, top + 0.8, 0)), Vector3(t, 1.6, t), BRICK.darkened(0.04), 1 | 2 | 16 | 32)
	k.hip(Transform3D(Basis(), kc + Vector3(0, top + 1.7, 0)), t + 1.2, t + 1.2, 1.6, 0.3, Arch.TILE_TINT)
	return k.commit()


## A hill castle beyond the field (Oliveto, Monteveglio): a ring of brick walls with square towers,
## a gate tower, the keep, roofs inside. r: the ring's radius; ground: heights round it, so the
## walls follow the hill (h(x, z) in the castle's frame).
static func castello(r: float, ground: Callable, abbey: bool) -> ArrayMesh:
	var k := Arch.Kit.new()
	var n := 9
	var wall_h := 5.0
	var pts := []
	for i in n:
		var a := TAU * i / n + 0.2
		var rr := r * (1.0 + 0.12 * sin(i * 2.3))
		pts.append(Vector3(cos(a) * rr, 0, sin(a) * rr))
	var gate_i := 2
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % n]
		var mid := (a + b) * 0.5
		var len := a.distance_to(b)
		var ang := atan2(b.z - a.z, b.x - a.x)
		var ya: float = ground.call(a.x, a.z)
		var yb: float = ground.call(b.x, b.z)
		var y := minf(ya, yb)
		var top := maxf(ya, yb) + wall_h
		var xf := Transform3D(Basis(Vector3.UP, -ang), Vector3(mid.x, 0, mid.z))
		if i == gate_i:
			# The gate: a tower over a round arch, the wall either side.
			var gw := Transform3D(Basis(Vector3.UP, -ang), Vector3(mid.x, y, mid.z))
			var gh := top + 4.5 - y
			for sx: float in [-1.0, 1.0]:
				k.box("brick", gw * Transform3D(Basis(), Vector3(sx * (len * 0.25 + 1.05), (top - y - 3.0) * 0.5, 0)), Vector3((len - 4.2) * 0.5 + 0.1, top - y + 3.0, 0.9), BRICK, 63)
				k.box("brick", gw * Transform3D(Basis(), Vector3(sx * 1.7, 0.0, 0)), Vector3(0.8, 6.0, 4.2), BRICK, 1 | 2)
			k.box("brick", gw * Transform3D(Basis(), Vector3(0, (gh + 3.0) * 0.5, 0)), Vector3(4.2, gh - 3.0, 4.2), BRICK, 63)
			k.arcade("brick", gw * Transform3D(Basis(), Vector3(0, 0, 2.1)), -2.1, 2.1, 3.0, [[0.0, 2.6, 3.0]], 4.2, BRICK, "trim", W, false)
			k.arcade("brick", gw * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -2.1)), -2.1, 2.1, 3.0, [[0.0, 2.6, 3.0]], 0.0, BRICK, "trim", W, false)
			k.battlements("brick", gw, 4.2, 4.2, gh + 0.7, BRICK, 0.25)
			continue
		k.box("brick", xf * Transform3D(Basis(), Vector3(0, (y - 7.0 + top) * 0.5, 0)), Vector3(len + 0.9, top - y + 7.0, 0.9), BRICK.darkened(0.03 * (i % 3)), 63)
		var nm := int(len / 0.95)
		for j in nm:
			var x := -len * 0.5 + (j + 0.5) * len / nm
			k.box("brick", xf * Transform3D(Basis(), Vector3(x, top + 0.35, 0.3)), Vector3(len / nm * 0.55, 0.7, 0.3), BRICK, 1 | 2 | 4 | 16 | 32)
		# A square tower at each corner.
		var ty: float = ground.call(a.x, a.z)
		k.box("brick", Transform3D(Basis(Vector3.UP, -ang), Vector3(a.x, (ty - 3.0 + ty + wall_h + 3.0) * 0.5, a.z)), Vector3(3.0, wall_h + 6.0, 3.0), BRICK, 1 | 2 | 16 | 32)
		k.battlements("brick", Transform3D(Basis(Vector3.UP, -ang), Vector3(a.x, 0, a.z)), 3.0, 3.0, ty + wall_h + 3.6, BRICK, 0.2, false)
	# The keep (or, at the abbey, the bell tower and the church).
	var gy: float = ground.call(0.0, 0.0)
	if abbey:
		_abbey(k, gy)
		var ky: float = ground.call(-r * 0.45, r * 0.35)
		k.box("stone", Transform3D(Basis(), Vector3(-r * 0.45, ky + 5.0, r * 0.35)), Vector3(4.2, 16.0, 4.2), Arch.STONE_TINT, 63)
		k.battlements("stone", Transform3D(Basis(), Vector3(-r * 0.45, 0, r * 0.35)), 4.2, 4.2, ky + 13.6, Arch.STONE_TINT, 0.25)
	else:
		k.box("brick", Transform3D(Basis(), Vector3(0, gy + 5.5, 0)), Vector3(5.0, 17.0, 5.0), BRICK.darkened(0.05), 63)
		k.battlements("brick", Transform3D(), 5.0, 5.0, gy + 14.6, BRICK.darkened(0.05), 0.3)
		k.hip(Transform3D(Basis(), Vector3(0, gy + 14.9, 0)), 4.8, 4.8, 1.8, 0.2, Arch.TILE_TINT)
		for i in 4:
			var f := Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3(0, gy, 0)) * Transform3D(Basis(), Vector3(0, 0, 2.5))
			k.window(f * Transform3D(Basis(), Vector3(0, 9.5, 0)), 0.45, 1.0, "")
		# Roofs of the houses inside the walls.
		for i in 3:
			var a2 := 1.1 + i * 2.0
			var p := Vector3(cos(a2), 0, sin(a2)) * r * 0.55
			var py: float = ground.call(p.x, p.z)
			var hx := Transform3D(Basis(Vector3.UP, a2), Vector3(p.x, py, p.z))
			k.box("plaster", hx * Transform3D(Basis(), Vector3(0, 0.4, 0)), Vector3(4.6, 4.8, 3.4), Arch.PLASTERS[i], 63)
			k.gable(hx * Transform3D(Basis(), Vector3(0, 2.8, 0)), 4.6, 3.4, 0.7, 0.35, Arch.TILE_TINT, "plaster", Arch.PLASTERS[i])
	return k.commit()


## The abbey church of Monteveglio (Santa Maria, Romanesque, in stone): a nave with its apse to the
## east, a gabled façade with a portal and a round window, and the bell tower beside it.
static func _abbey(k: Arch.Kit, gy: float) -> void:
	var st := Arch.STONE_TINT
	var nave := Transform3D(Basis(), Vector3(1.0, gy, -1.0))
	var L := 13.0
	var Wd := 6.4
	var H := 6.5
	k.box("stone", nave * Transform3D(Basis(), Vector3(0, (H - 3.0) * 0.5, 0)), Vector3(L, H + 3.0, Wd), st, 63)
	k.gable(nave * Transform3D(Basis(), Vector3(0, H, 0)), L, Wd, 1.9, 0.35, Arch.TILE_TINT, "stone", st)
	# The aisles: lower roofs either side.
	for sz: float in [-1.0, 1.0]:
		k.box("stone", nave * Transform3D(Basis(), Vector3(0, (4.2 - 3.0) * 0.5, sz * (Wd * 0.5 + 1.3))), Vector3(L, 4.2 + 3.0, 2.6), st.darkened(0.05), 63)
		k.hip(nave * Transform3D(Basis(), Vector3(0, 4.2, sz * (Wd * 0.5 + 1.3))), L, 2.6, 0.6, 0.25, Arch.TILE_TINT)
	# The apse: a half drum to the east (+x) with its half cone of tiles.
	var ap := nave * Transform3D(Basis(), Vector3(L * 0.5, 0, 0))
	for i in 6:
		var a0 := -PI * 0.5 + PI * i / 6.0
		var a1 := -PI * 0.5 + PI * (i + 1) / 6.0
		var r := 2.6
		var p := [ap * Vector3(cos(a0) * r, -3.0, sin(a0) * r), ap * Vector3(cos(a1) * r, -3.0, sin(a1) * r), ap * Vector3(cos(a1) * r, H - 1.2, sin(a1) * r), ap * Vector3(cos(a0) * r, H - 1.2, sin(a0) * r)]
		k.wall_quad("stone", p, (ap.basis * Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))).normalized(), st)
		var c := ap * Vector3(0, H + 0.4, 0)
		var q0 := ap * Vector3(cos(a0) * (r + 0.3), H - 1.3, sin(a0) * (r + 0.3))
		var q1 := ap * Vector3(cos(a1) * (r + 0.3), H - 1.3, sin(a1) * (r + 0.3))
		k.tri("tiles", c, q0, q1, Vector2(0, 0), Vector2(-0.6, 1.2), Vector2(0.6, 1.2), (ap.basis * Vector3(cos((a0 + a1) * 0.5), 1.4, sin((a0 + a1) * 0.5))).normalized(), Arch.TILE_TINT)
		if i % 2 == 1:
			k.box("flat", ap * Transform3D(Basis(Vector3.UP, -(a0 + a1) * 0.5), Vector3(cos((a0 + a1) * 0.5) * (r + 0.01), 3.2, sin((a0 + a1) * 0.5) * (r + 0.01))), Vector3(0.02, 1.0, 0.22), Arch.DARK, 1)
	# The façade to the west (-x): portal and oculus.
	var f := nave * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-L * 0.5, 0, 0))
	k.piece("Door_1_Round", f * Transform3D(Basis().scaled(Vector3(1.3, 1.2, 1)), Vector3(-0.68, 0, 0.07)), W)
	k.box("trim", f * Transform3D(Basis(), Vector3(0, 3.0, 0.08)), Vector3(2.2, 0.3, 0.2), W, 63, Arch.BLOCKS)
	var oc := f * Transform3D(Basis(), Vector3(0, H + 0.6, 0.03))
	for i in 12:
		var a0 := TAU * i / 12.0
		var a1 := TAU * (i + 1) / 12.0
		k.tri("flat", oc * Vector3.ZERO, oc * Vector3(cos(a0) * 0.6, sin(a0) * 0.6, 0), oc * Vector3(cos(a1) * 0.6, sin(a1) * 0.6, 0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, (f.basis * Vector3.BACK).normalized(), Arch.DARK)
		k.quad("trim", [oc * Vector3(cos(a0) * 0.6, sin(a0) * 0.6, 0.01), oc * Vector3(cos(a1) * 0.6, sin(a1) * 0.6, 0.01), oc * Vector3(cos(a1) * 0.85, sin(a1) * 0.85, 0.01), oc * Vector3(cos(a0) * 0.85, sin(a0) * 0.85, 0.01)], [Vector2(i / 12.0, 0.02), Vector2((i + 1) / 12.0, 0.02), Vector2((i + 1) / 12.0, 0.29), Vector2(i / 12.0, 0.29)], (f.basis * Vector3.BACK).normalized(), W)
	# The bell tower on the north side: stone, two-light windows at the top, a pyramidal roof.
	var bt := Transform3D(Basis(), Vector3(1.0 + L * 0.25, gy, -1.0 - Wd * 0.5 - 2.6 - 1.8))
	var bh := 17.0
	k.box("stone", bt * Transform3D(Basis(), Vector3(0, (bh - 3.0) * 0.5, 0)), Vector3(3.4, bh + 3.0, 3.4), st.darkened(0.03), 1 | 2 | 16 | 32)
	for i in 4:
		var fb := bt * Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, 1.7))
		k.box("flat", fb * Transform3D(Basis(), Vector3(-0.45, bh - 2.0, 0.01)), Vector3(0.5, 1.6, 0.02), Arch.DARK, 16)
		k.box("flat", fb * Transform3D(Basis(), Vector3(0.45, bh - 2.0, 0.01)), Vector3(0.5, 1.6, 0.02), Arch.DARK, 16)
		k.box("trim", fb * Transform3D(Basis(), Vector3(0, bh - 2.0, 0.04)), Vector3(0.14, 1.6, 0.08), W, 63, Arch.SMOOTH)
		k.box("trim", fb * Transform3D(Basis(), Vector3(0, bh - 4.4, 0.06)), Vector3(3.5, 0.14, 0.12), W, 63, Arch.SMOOTH)
		k.box("flat", fb * Transform3D(Basis(), Vector3(0, 8.0, 0.01)), Vector3(0.14, 0.9, 0.02), Arch.DARK, 16)
	k.box("trim", bt * Transform3D(Basis(), Vector3(0, bh, 0)), Vector3(3.6, 0.2, 3.6), W, 63, Arch.SMOOTH)
	k.hip(bt * Transform3D(Basis(), Vector3(0, bh + 0.1, 0)), 3.4, 3.4, 2.6, 0.3, Arch.TILE_TINT)


## One of Bologna's gates in 1325: a brick gate-tower over the road, its passage gap metres
## either side of the centre, the side masses on the gate's two obstacles (3.8 x 3.2 each).
## Depth along x (the road), the wall along z.
static func gate(gap: float, hgt: float, roofed: bool) -> ArrayMesh:
	var k := Arch.Kit.new()
	var side := 3.2
	var half := gap + side
	var dx := 1.95
	# The masses, from below ground.
	for sz: float in [-1.0, 1.0]:
		k.box("brick", Transform3D(Basis(), Vector3(0, (hgt - 2.5) * 0.5, sz * (gap + side * 0.5))), Vector3(dx * 2.0, hgt + 2.5, side), BRICK, 1 | 2 | (16 if sz > 0.0 else 32))
		k.box("trim", Transform3D(Basis(), Vector3(0, 0.25 - 1.0, sz * (gap + side * 0.5))), Vector3(dx * 2.0 + 0.16, 2.5, side + 0.16), W, 63, Arch.BLOCKS)
	# The arch over the road, both faces, the passage's vault between them.
	var oh := minf(5.6, hgt - 3.0)
	for sgn: float in [-1.0, 1.0]:
		var face := Transform3D(Basis(Vector3.UP, sgn * PI * 0.5), Vector3(sgn * dx, 0, 0))
		k.arcade("brick", face, -gap, gap, hgt, [[0.0, gap * 2.0, oh]], dx * 2.0 if sgn > 0 else 0.0, BRICK, "trim", W, false)
		# The portcullis' slot and a stone string course.
		k.box("trim", face * Transform3D(Basis(), Vector3(0, oh + 0.9, 0.06)), Vector3(half * 2.0, 0.22, 0.12), W, 63, Arch.SMOOTH)
		for x in [-2.5, 2.5]:
			k.box("flat", face * Transform3D(Basis(), Vector3(x * gap / 3.2, oh + 2.4, 0.01)), Vector3(0.14, 1.0, 0.02), Arch.DARK, 16)
	# The doors, open against the passage's walls.
	for sz: float in [-1.0, 1.0]:
		k.box("wood", Transform3D(Basis(), Vector3(dx - 0.9, (oh - 1.2) * 0.5, sz * (gap - 0.12))), Vector3(1.6, oh - 1.2, 0.12), W, 63, Arch.DARK_WOOD)
	k.battlements("brick", Transform3D(), dx * 2.0, half * 2.0, hgt + 0.7, BRICK, 0.3)
	if roofed:
		# Porta San Felice: an upper storey set back, with a tiled pyramid.
		k.box("brick", Transform3D(Basis(), Vector3(0, hgt + 2.4, 0)), Vector3(dx * 2.0 - 0.4, 3.4, gap * 2.0), BRICK.darkened(0.04), 1 | 2 | 16 | 32)
		for sgn: float in [-1.0, 1.0]:
			k.window(Transform3D(Basis(Vector3.UP, sgn * PI * 0.5), Vector3(sgn * (dx - 0.2), hgt + 1.6, 0)), 0.5, 1.0, "")
		k.hip(Transform3D(Basis(), Vector3(0, hgt + 4.1, 0)), dx * 2.0 - 0.4, gap * 2.0, 1.6, 0.35, Arch.TILE_TINT)
	return k.commit()


## A palisade stake: a trunk on end with a sharpened top (1 m tall: scaled per stake).
static func stake() -> ArrayMesh:
	var k := Arch.Kit.new()
	k.cyl("wood", Transform3D(), 0.5, 0.45, 0.86, 6, W, 0, Arch.PLANKS)
	k.cyl("wood", Transform3D(Basis(), Vector3(0, 0.86, 0)), 0.45, 0.0, 0.14, 6, Color(0.9, 0.82, 0.7), 0, Arch.PLANKS)
	return k.commit()


## A wooden watch-tower (bertesca) for the palisade, beyond the field.
static func bertesca() -> ArrayMesh:
	var k := Arch.Kit.new()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("wood", Transform3D(Basis(), Vector3(sx * 1.2, 3.0, sz * 1.2)), Vector3(0.3, 8.0, 0.3), W, 63, Arch.DARK_WOOD)
	k.box("wood", Transform3D(Basis(), Vector3(0, 6.0, 0)), Vector3(3.0, 0.2, 3.0), W, 63, Arch.PLANKS)
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		k.box("wood", Transform3D(b, b * Vector3(0, 6.55, 1.45)), Vector3(3.0, 0.9, 0.1), Color(0.9, 0.85, 0.8), 63, Arch.PLANKS)
	k.hip(Transform3D(Basis(), Vector3(0, 7.9, 0)), 2.8, 2.8, 1.3, 0.3, Arch.TILE_TINT)
	return k.commit()


## Bologna's towers: a brick shaft, slightly tapering, put-log holes and a few openings.
static func city_tower(w: float, hgt: float) -> ArrayMesh:
	var k := Arch.Kit.new()
	k.cyl("brick", Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0, -2.0, 0)), w * 0.707, w * 0.62, hgt + 2.0, 4, BRICK.darkened(0.08), 1)
	k.box("trim", Transform3D(Basis(), Vector3(0, 1.0, 0)), Vector3(w + 0.3, 2.4, w + 0.3), W, 63, Arch.BLOCKS)
	var steps := int(hgt / 3.0)
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		for j in range(2, steps):
			var y := j * 3.0
			var r := lerpf(w * 0.5, w * 0.62 * 0.707, y / (hgt + 2.0)) + 0.01
			k.box("flat", Transform3D(b, b * Vector3(0, y, r)), Vector3(0.14 if j % 3 else 0.3, 0.14 if j % 3 else 0.9, 0.02), Arch.DARK, 16)
	return k.commit()


## The well: a round brick curb with a stone coping, two brick piers, a wooden windlass with its
## crank and rope, and a small tiled roof (it fits the well's obstacle, 1.15 m round).
static func well() -> ArrayMesh:
	var k := Arch.Kit.new()
	k.cyl("brick", Transform3D(Basis(), Vector3(0, -0.6, 0)), 1.05, 1.0, 1.5, 14, BRICK, 0)
	k.cyl("trim", Transform3D(Basis(), Vector3(0, 0.9, 0)), 1.12, 1.12, 0.14, 14, W, 0, Arch.SMOOTH)
	# The coping's top, a ring, and the dark water below.
	for i in 14:
		var a0 := TAU * i / 14.0
		var a1 := TAU * (i + 1) / 14.0
		k.quad("trim", [Vector3(cos(a0) * 0.78, 1.04, sin(a0) * 0.78), Vector3(cos(a1) * 0.78, 1.04, sin(a1) * 0.78), Vector3(cos(a1) * 1.12, 1.04, sin(a1) * 1.12), Vector3(cos(a0) * 1.12, 1.04, sin(a0) * 1.12)],
			[Vector2(i / 7.0, 0.36), Vector2((i + 1) / 7.0, 0.36), Vector2((i + 1) / 7.0, 0.48), Vector2(i / 7.0, 0.48)], Vector3.UP, W)
	# The shaft's inside, facing in.
	for i in 14:
		var a0 := TAU * i / 14.0
		var a1 := TAU * (i + 1) / 14.0
		k.wall_quad("brick", [Vector3(cos(a1) * 0.78, 0.3, sin(a1) * 0.78), Vector3(cos(a0) * 0.78, 0.3, sin(a0) * 0.78), Vector3(cos(a0) * 0.78, 1.04, sin(a0) * 0.78), Vector3(cos(a1) * 0.78, 1.04, sin(a1) * 0.78)], -Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5)), BRICK.darkened(0.4))
	k.cyl("flat", Transform3D(Basis(), Vector3(0, 0.55, 0)), 0.78, 0.78, 0.01, 14, Color(0.10, 0.16, 0.18), 1)
	# The piers.
	for sx: float in [-1.0, 1.0]:
		k.box("brick", Transform3D(Basis(), Vector3(sx * 0.95, 1.85, 0)), Vector3(0.34, 1.7, 0.34), BRICK, 63)
		k.box("trim", Transform3D(Basis(), Vector3(sx * 0.95, 2.74, 0)), Vector3(0.42, 0.1, 0.42), W, 63, Arch.SMOOTH)
	# The windlass: a drum on an axle between the piers, its crank on the east side, the rope.
	k.cyl("wood", Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.6, 2.15, 0)), 0.15, 0.15, 1.2, 8, W, 3, Arch.PLANKS)
	k.cyl("wood", Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(1.25, 2.15, 0)), 0.05, 0.05, 2.5, 5, Color(0.6, 0.55, 0.5), 3, Arch.DARK_WOOD)
	k.box("trim", Transform3D(Basis(), Vector3(1.3, 2.0, 0)), Vector3(0.06, 0.34, 0.06), Color(0.45, 0.45, 0.48), 63, Arch.SMOOTH)
	k.box("trim", Transform3D(Basis(), Vector3(1.42, 1.85, 0)), Vector3(0.26, 0.05, 0.05), Color(0.45, 0.45, 0.48), 63, Arch.SMOOTH)
	k.box("wood", Transform3D(Basis(), Vector3(0.1, 1.55, 0)), Vector3(0.04, 1.2, 0.04), Color(1.0, 0.92, 0.75), 63, Arch.PLANKS)
	# The roof on two beams.
	k.box("wood", Transform3D(Basis(), Vector3(0, 2.86, 0)), Vector3(2.3, 0.14, 0.16), W, 63, Arch.DARK_WOOD)
	k.gable(Transform3D(Basis(), Vector3(0, 2.92, 0)), 2.1, 1.1, 0.5, 0.25, Arch.TILE_TINT, "wood", Color(0.75, 0.65, 0.55))
	return k.commit()


## A Lombard-Emilian haystack (pagliaio): a cone of hay round a pole.
static func haystack() -> ArrayMesh:
	var k := Arch.Kit.new()
	k.cyl("flat", Transform3D(), 1.3, 1.45, 1.2, 9, Arch.HAY.darkened(0.1), 0)
	k.cyl("flat", Transform3D(Basis(), Vector3(0, 1.2, 0)), 1.45, 0.12, 2.3, 9, Arch.HAY, 0)
	k.box("wood", Transform3D(Basis(), Vector3(0, 3.6, 0)), Vector3(0.08, 1.0, 0.08), W, 63, Arch.DARK_WOOD)
	return k.commit()


## A camp's pavilion: a round tent of canvas striped in the commune's colours, a conical roof
## with a scalloped valance, a pole with a pennant's knob (it stands where nobody is stopped:
## the camps' tents are not obstacles).
static var _pavilions := {}


static func pavilion(team: int) -> ArrayMesh:
	if _pavilions.has(team):
		return _pavilions[team]
	var k := Arch.Kit.new()
	var canvas := Color(0.93, 0.89, 0.80)
	var main: Color = Defs.TEAM_MAIN[team]
	var second: Color = Defs.TEAM_SECOND[team]
	var stripe := main.lerp(canvas, 0.25) if team == Defs.MODENA else second.lerp(canvas, 0.1)
	var n := 12
	var r := 1.6
	var wall := 1.4
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var c := stripe if i % 2 == 0 else canvas
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var nm := Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
		k.quad("flat", [d0 * r + Vector3(0, -0.3, 0), d1 * r + Vector3(0, -0.3, 0), d1 * r + Vector3(0, wall, 0), d0 * r + Vector3(0, wall, 0)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], nm, c)
		# The roof, a little wider than the wall, and its valance.
		var top := Vector3(0, wall + 1.7, 0)
		k.tri("flat", d0 * (r + 0.25) + Vector3(0, wall, 0), d1 * (r + 0.25) + Vector3(0, wall, 0), top, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, (nm * 1.7 + Vector3(0, r, 0)).normalized(), c if i % 2 == 1 else stripe)
		var mid := (d0 + d1).normalized()
		k.tri("flat", d0 * (r + 0.25) + Vector3(0, wall, 0), d1 * (r + 0.25) + Vector3(0, wall, 0), mid * (r + 0.27) + Vector3(0, wall - 0.35, 0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, nm, main if team == Defs.BOLOGNA else second)
	# The door flap: a dark opening.
	k.quad("flat", [Vector3(-0.35, -0.2, r + 0.01), Vector3(0.35, -0.2, r + 0.01), Vector3(0.3, 1.25, r - 0.02), Vector3(-0.3, 1.25, r - 0.02)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector3.BACK, Arch.DARK)
	k.box("wood", Transform3D(Basis(), Vector3(0, wall + 2.0, 0)), Vector3(0.07, 0.7, 0.07), Color.WHITE, 63, Arch.DARK_WOOD)
	k.box("flat", Transform3D(Basis(), Vector3(0, wall + 2.4, 0)), Vector3(0.16, 0.16, 0.16), Color(0.85, 0.68, 0.25), 63)
	_pavilions[team] = k.commit()
	return _pavilions[team]
