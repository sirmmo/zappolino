class_name Arch
## The buildings of 14th-century Emilia, built here from Quaternius's Medieval Village MegaKit
## (CC0, copied by tools/village.sh): its tiling textures (plaster, brick, field stone, the
## round "coppi" tiles of the roofs, a stone trim and a wood trim) on walls, porticoes, roofs and
## towers shaped in code to the size of each building, and its small models (doors, shutters, a
## chimney, a crate, a fence, a cart) set on them. Low-pitched tiled roofs, brick plinths and
## stone quoins, round arches: plausible for the hills and the plain round Bologna in 1325, not
## fantasy. Everything is merged into few surfaces (one per material) for phones.

const STOREY := 2.8
## Metres a texture covers before it repeats.
const TEX_SCALE := {"plaster": 3.0, "brick": 1.7, "stone": 2.2, "tiles": 1.8, "trim": 2.4, "wood": 2.2}
const MATS := ["plaster", "brick", "stone", "tiles", "trim", "wood", "flat"]
## Bands of the trim sheets (v ranges): the stone trim's dressed blocks and smooth stone, the wood
## trim's light and dark planks.
const BLOCKS := Vector2(0.02, 0.29)
const SMOOTH := Vector2(0.34, 0.5)
const PLANKS := Vector2(0.02, 0.27)
const DARK_WOOD := Vector2(0.33, 0.58)

# Colours (tints multiplied on the textures; "flat" ones are the colour itself).
const PLASTERS := [Color(1.0, 0.93, 0.80), Color(1.0, 0.82, 0.62), Color(1.0, 0.76, 0.62), Color(0.96, 0.90, 0.78), Color(1.0, 0.70, 0.52)]
const BRICK_TINT := Color(0.74, 0.57, 0.50)
const STONE_TINT := Color(1.0, 0.92, 0.80)
const TILE_TINT := Color(0.80, 0.68, 0.62)
const DARK := Color(0.08, 0.06, 0.05)
const QUOIN := Color(1.0, 0.94, 0.84)
const HAY := Color(0.78, 0.64, 0.34)
const WHITE := Color.WHITE

static var _mats := {}
static var _pieces := {}
static var _cache := {}


static func material(m: String) -> Material:
	if m == "flat":
		return Models.vmat(0.95)
	if _mats.has(m):
		return _mats[m]
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = load("res://assets/village/textures/%s.png" % m)
	sm.vertex_color_use_as_albedo = true
	sm.vertex_color_is_srgb = true
	sm.roughness = 0.92
	sm.metallic_specular = 0.25
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if m == "wood" or m == "trim":
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[m] = sm
	return sm


# ---------------------------------------------------------------------------------------------
# The builder: triangles by material, with UVs in metres.

class Kit:
	var st := {}

	func s(m: String) -> SurfaceTool:
		if not st.has(m):
			var t := SurfaceTool.new()
			t.begin(Mesh.PRIMITIVE_TRIANGLES)
			st[m] = t
		return st[m]

	## A triangle facing n (Godot's front faces wind clockwise seen from outside).
	func tri(m: String, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, n: Vector3, col: Color) -> void:
		var t := s(m)
		if (b - a).cross(c - a).dot(n) > 0.0:
			var p := b
			b = c
			c = p
			var q := ub
			ub = uc
			uc = q
		t.set_color(col)
		t.set_normal(n)
		t.set_uv(ua)
		t.add_vertex(a)
		t.set_color(col)
		t.set_normal(n)
		t.set_uv(ub)
		t.add_vertex(b)
		t.set_color(col)
		t.set_normal(n)
		t.set_uv(uc)
		t.add_vertex(c)

	func quad(m: String, p: Array, u: Array, n: Vector3, col: Color) -> void:
		tri(m, p[0], p[1], p[2], u[0], u[1], u[2], n, col)
		tri(m, p[0], p[2], p[3], u[0], u[2], u[3], n, col)

	## A quad in world space with UVs from its own plane (metres / the material's scale): u along
	## the horizontal edge p0-p1, v down from the top.
	func wall_quad(m: String, p: Array, n: Vector3, col: Color, off: Vector2 = Vector2.ZERO) -> void:
		var sc: float = TEX_SCALE.get(m, 2.0)
		var p0: Vector3 = p[0]
		var p1: Vector3 = p[1]
		var ax := (p1 - p0).normalized()
		var us := []
		for v: Vector3 in p:
			us.append(Vector2((v - p0).dot(ax) + off.x, -(v.y) + off.y) / sc)
		quad(m, p, us, n, col)

	## A box centred on xf.origin (size in its own axes). UVs in metres, or along a trim band.
	## faces: bits +x -x +y -y +z -z (1, 2, 4, 8, 16, 32).
	func box(m: String, xf: Transform3D, sz: Vector3, col: Color, faces: int = 63, band: Vector2 = Vector2.ZERO) -> void:
		var h := sz * 0.5
		var sc: float = TEX_SCALE.get(m, 2.0)
		var o := xf.origin
		var off := Vector2(o.x + o.z, -o.y) / sc
		var defs := [
			[1, Vector3.RIGHT, [Vector3(h.x, -h.y, h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(h.x, h.y, h.z)], 2, 1],
			[2, Vector3.LEFT, [Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, -h.y, h.z), Vector3(-h.x, h.y, h.z), Vector3(-h.x, h.y, -h.z)], 2, 1],
			[4, Vector3.UP, [Vector3(-h.x, h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z)], 0, 2],
			[8, Vector3.DOWN, [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, h.z)], 0, 2],
			[16, Vector3.BACK, [Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)], 0, 1],
			[32, Vector3.FORWARD, [Vector3(h.x, -h.y, -h.z), Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z)], 0, 1],
		]
		var longest := 0 if sz.x >= sz.y and sz.x >= sz.z else (1 if sz.y >= sz.z else 2)
		for d in defs:
			if (faces & int(d[0])) == 0:
				continue
			var ps := []
			var us := []
			var ua: int = d[3]
			var va: int = d[4]
			for c in d[2]:
				ps.append(xf * c)
				if band != Vector2.ZERO:
					# Along the longest axis in metres; across, the band's height.
					var along: float = c[longest]
					var other: int = va if longest != va else ua
					var fr: float = (c[other] + h[other]) / maxf(sz[other], 0.001)
					us.append(Vector2(along / sc + off.x, band.x + (band.y - band.x) * fr))
				else:
					us.append(Vector2(c[ua] / sc, -c[va] / sc) + off)
			quad(m, ps, us, (xf.basis * d[1]).normalized(), col)

	## A gable roof over a w x d plan (ridge along x), its eaves at y = 0 on the wall line, rise
	## above it, overhang ov all round; the gable ends in wall material.
	func gable(xf: Transform3D, w: float, d: float, rise: float, ov: float, col: Color, wall_m: String, wall_c: Color) -> void:
		var hw := w * 0.5 + ov
		var hd := d * 0.5
		var slope := rise / hd
		var ey := -ov * slope
		var ez := hd + ov
		var sl := Vector2(ez, rise - ey).length()
		for sgn: float in [-1.0, 1.0]:
			var p := [xf * Vector3(-hw, ey, sgn * ez), xf * Vector3(hw, ey, sgn * ez), xf * Vector3(hw, rise, 0), xf * Vector3(-hw, rise, 0)]
			var n := (xf.basis * Vector3(0, hd, sgn * rise).normalized()).normalized()
			var sc: float = TEX_SCALE["tiles"]
			var u := [Vector2(-hw, sl) / sc, Vector2(hw, sl) / sc, Vector2(hw, 0) / sc, Vector2(-hw, 0) / sc]
			quad("tiles", p, u, n, col)
			# The roof's thickness at the eave (a fascia of tiles) and the boards under the overhang.
			var q := [xf * Vector3(-hw, ey - 0.12, sgn * ez), xf * Vector3(hw, ey - 0.12, sgn * ez), xf * Vector3(hw, ey, sgn * ez), xf * Vector3(-hw, ey, sgn * ez)]
			wall_quad("wood", q, (xf.basis * Vector3(0, 0, sgn)).normalized(), col * Color(0.8, 0.75, 0.7))
			var r := [xf * Vector3(-hw, ey - 0.12, sgn * ez), xf * Vector3(hw, ey - 0.12, sgn * ez), xf * Vector3(hw, rise - 0.12, 0), xf * Vector3(-hw, rise - 0.12, 0)]
			quad("wood", r, [Vector2(0, DARK_WOOD.x), Vector2(w / 2.2, DARK_WOOD.x), Vector2(w / 2.2, DARK_WOOD.y), Vector2(0, DARK_WOOD.y)], (xf.basis * Vector3(0, -hd, -sgn * rise).normalized()).normalized(), Color(0.7, 0.62, 0.55))
			# The gable wall.
			var g := [xf * Vector3(sgn * w * 0.5, 0, -hd), xf * Vector3(sgn * w * 0.5, 0, hd), xf * Vector3(sgn * w * 0.5, rise - 0.1, 0)]
			var gs: float = TEX_SCALE.get(wall_m, 2.0)
			tri(wall_m, g[0], g[1], g[2], Vector2(-hd, 0) / gs, Vector2(hd, 0) / gs, Vector2(0, -rise) / gs, (xf.basis * Vector3(sgn, 0, 0)).normalized(), wall_c)
			# The verge boards along both rakes.
			var en := (xf.basis * Vector3(sgn, 0, 0)).normalized()
			for side: float in [-1.0, 1.0]:
				var e0 := Vector3(sgn * hw, ey, side * ez)
				var e1 := Vector3(sgn * hw, rise, 0)
				wall_quad("wood", [xf * (e0 + Vector3(0, -0.14, 0)), xf * (e1 + Vector3(0, -0.14, 0)), xf * e1, xf * e0], en, col * Color(0.8, 0.75, 0.7))
		# Ridge tiles.
		box("tiles", xf * Transform3D(Basis(), Vector3(0, rise + 0.04, 0)), Vector3(w + ov * 2.0 + 0.05, 0.14, 0.24), col * Color(0.92, 0.88, 0.85), 4 | 1 | 2 | 16 | 32)

	## A hipped (or, square, pyramidal) roof over w x d, eaves at y = 0.
	func hip(xf: Transform3D, w: float, d: float, rise: float, ov: float, col: Color) -> void:
		var hw := w * 0.5 + ov
		var hd := d * 0.5 + ov
		var k := rise / (minf(w, d) * 0.5)
		var ey := -ov * k
		var top := rise
		var rx := maxf(0.0, (w - d) * 0.5)
		var rz := maxf(0.0, (d - w) * 0.5)
		var sc: float = TEX_SCALE["tiles"]
		var eave := [Vector3(-hw, ey, hd), Vector3(hw, ey, hd), Vector3(hw, ey, -hd), Vector3(-hw, ey, -hd)]
		var ridge := [Vector3(-rx, top, rz), Vector3(rx, top, rz), Vector3(rx, top, -rz), Vector3(-rx, top, -rz)]
		for i in 4:
			var a: Vector3 = eave[i]
			var b: Vector3 = eave[(i + 1) % 4]
			var c: Vector3 = ridge[(i + 1) % 4]
			var dd: Vector3 = ridge[i]
			var mid := (a + b) * 0.5
			var out := Vector3(mid.x, 0, mid.z).normalized() if i % 2 == 1 else Vector3(0, 0, signf(mid.z))
			if i % 2 == 1:
				out = Vector3(signf(mid.x), 0, 0)
			var n := (xf.basis * (out * rise + Vector3.UP * (minf(w, d) * 0.5)).normalized()).normalized()
			var ax := (b - a).normalized()
			var slope_len := Vector2((Vector3(mid.x, 0, mid.z) - Vector3(((c + dd) * 0.5).x, 0, ((c + dd) * 0.5).z)).length(), top - ey).length()
			var us := [Vector2(a.dot(ax), slope_len) / sc, Vector2(b.dot(ax), slope_len) / sc, Vector2(c.dot(ax), 0) / sc, Vector2(dd.dot(ax), 0) / sc]
			if c.is_equal_approx(dd):
				tri("tiles", xf * a, xf * b, xf * c, us[0], us[1], us[2], n, col)
			else:
				quad("tiles", [xf * a, xf * b, xf * c, xf * dd], us, n, col)
			# The eave's edge and the boards under the overhang.
			var lo := Vector3(0, -0.12, 0)
			wall_quad("wood", [xf * (a + lo), xf * (b + lo), xf * b, xf * a], (xf.basis * out).normalized(), col * Color(0.8, 0.75, 0.7))
			var ia := Vector3(signf(a.x) * w * 0.5, ey - 0.12, signf(a.z) * d * 0.5)
			var ib := Vector3(signf(b.x) * w * 0.5, ey - 0.12, signf(b.z) * d * 0.5)
			quad("wood", [xf * (a + lo), xf * (b + lo), xf * ib, xf * ia], [Vector2(0, DARK_WOOD.x), Vector2(2, DARK_WOOD.x), Vector2(2, DARK_WOOD.y), Vector2(0, DARK_WOOD.y)], (xf.basis * Vector3.DOWN).normalized(), Color(0.7, 0.62, 0.55))

	## A wall face (plane z = 0 of xf, facing +z) from x0 to x1 and y 0 to h, with round-arched
	## openings [centre x, width, height to the crown]; each opening goes depth into the wall and
	## shows a dark back (or nothing, open = true). ring: the arch's voussoirs in that material.
	func arcade(m: String, xf: Transform3D, x0: float, x1: float, h: float, openings: Array, depth: float, col: Color, ring: String = "", ring_c: Color = WHITE, back: bool = true) -> void:
		var n := (xf.basis * Vector3.BACK).normalized()
		var segs := 8
		var x := x0
		for op: Array in openings:
			var cx: float = op[0]
			var ow: float = op[1]
			var oh: float = op[2]
			var r := ow * 0.5
			var spring := oh - r
			# The pier before it.
			if cx - r > x + 0.001:
				wall_quad(m, [xf * Vector3(x, 0, 0), xf * Vector3(cx - r, 0, 0), xf * Vector3(cx - r, h, 0), xf * Vector3(x, h, 0)], n, col)
			# Above the arch: strips from the curve up to h.
			for i in segs:
				var a0 := PI - PI * i / segs
				var a1 := PI - PI * (i + 1) / segs
				var p0 := Vector3(cx + cos(a0) * r, spring + sin(a0) * r, 0)
				var p1 := Vector3(cx + cos(a1) * r, spring + sin(a1) * r, 0)
				wall_quad(m, [xf * p0, xf * p1, xf * Vector3(p1.x, h, 0), xf * Vector3(p0.x, h, 0)], n, col)
				# The intrados.
				if depth > 0.0:
					var inn := (xf.basis * -Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0)).normalized()
					wall_quad(m, [xf * p0, xf * p1, xf * (p1 + Vector3(0, 0, -depth)), xf * (p0 + Vector3(0, 0, -depth))], inn, col * Color(0.8, 0.8, 0.8))
				if ring != "":
					var q0 := Vector3(cx + cos(a0) * (r + 0.2), spring + sin(a0) * (r + 0.2), 0.03)
					var q1 := Vector3(cx + cos(a1) * (r + 0.2), spring + sin(a1) * (r + 0.2), 0.03)
					var sc: float = TEX_SCALE.get(ring, 2.0)
					quad(ring, [xf * (p0 + Vector3(0, 0, 0.03)), xf * (p1 + Vector3(0, 0, 0.03)), xf * q1, xf * q0],
						[Vector2(float(i) / segs, BLOCKS.x), Vector2(float(i + 1) / segs, BLOCKS.x), Vector2(float(i + 1) / segs, BLOCKS.y), Vector2(float(i) / segs, BLOCKS.y)] if ring == "trim" else
						[Vector2(i * 0.12, 0) * 2.0 / sc, Vector2((i + 1) * 0.12, 0) * 2.0 / sc, Vector2((i + 1) * 0.12, 0.2) * 2.0 / sc, Vector2(i * 0.12, 0.2) * 2.0 / sc], n, ring_c)
			# The jambs.
			if depth > 0.0:
				for sgn: float in [-1.0, 1.0]:
					var jx := cx + sgn * r
					wall_quad(m, [xf * Vector3(jx, 0, 0), xf * Vector3(jx, 0, -depth), xf * Vector3(jx, spring, -depth), xf * Vector3(jx, spring, 0)], (xf.basis * Vector3(-sgn, 0, 0)).normalized(), col * Color(0.8, 0.8, 0.8))
				if back:
					quad("flat", [xf * Vector3(cx - r, 0, -depth), xf * Vector3(cx + r, 0, -depth), xf * Vector3(cx + r, oh, -depth), xf * Vector3(cx - r, oh, -depth)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], n, DARK)
			x = cx + r
		if x1 > x + 0.001:
			wall_quad(m, [xf * Vector3(x, 0, 0), xf * Vector3(x1, 0, 0), xf * Vector3(x1, h, 0), xf * Vector3(x, h, 0)], n, col)

	## A cylinder (or frustum, or cone) standing on xf.origin, sides faceted; UVs round it in
	## metres (or along a trim band). caps: 1 top, 2 bottom.
	func cyl(m: String, xf: Transform3D, r0: float, r1: float, h: float, sides: int, col: Color, caps: int = 1, band: Vector2 = Vector2.ZERO) -> void:
		var sc: float = TEX_SCALE.get(m, 2.0)
		var circ := TAU * maxf(r0, r1)
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var am := (a0 + a1) * 0.5
			var n := (xf.basis * Vector3(cos(am) * h, r0 - r1, sin(am) * h).normalized()).normalized()
			var p := [xf * (d0 * r0), xf * (d1 * r0), xf * (d1 * r1 + Vector3(0, h, 0)), xf * (d0 * r1 + Vector3(0, h, 0))]
			var u0 := circ * i / sides
			var u1 := circ * (i + 1) / sides
			var us := []
			if band != Vector2.ZERO:
				us = [Vector2(u0 / sc, band.y), Vector2(u1 / sc, band.y), Vector2(u1 / sc, band.x), Vector2(u0 / sc, band.x)]
			else:
				us = [Vector2(u0, 0) / sc, Vector2(u1, 0) / sc, Vector2(u1, -h) / sc, Vector2(u0, -h) / sc]
			if r1 < 0.001:
				tri(m, p[0], p[1], p[2], us[0], us[1], us[2], n, col)
			else:
				quad(m, p, us, n, col)
			if caps & 1 and r1 > 0.001:
				tri(m, xf * Vector3(0, h, 0), p[3], p[2], Vector2(0.5, 0.5), Vector2(0.5 + d0.x * r1 / sc, 0.5 + d0.z * r1 / sc), Vector2(0.5 + d1.x * r1 / sc, 0.5 + d1.z * r1 / sc), (xf.basis * Vector3.UP).normalized(), col)
			if caps & 2:
				tri(m, xf * Vector3.ZERO, p[0], p[1], Vector2(0.5, 0.5), Vector2(0.5 + d0.x * r0 / sc, 0.5 + d0.z * r0 / sc), Vector2(0.5 + d1.x * r0 / sc, 0.5 + d1.z * r0 / sc), (xf.basis * Vector3.DOWN).normalized(), col)

	## Square merlons (the Guelph kind, as Bologna's) on a w x d parapet top at y (centred), with
	## the parapet below them and corbels under it standing out by out.
	func battlements(m: String, xf: Transform3D, w: float, d: float, y: float, col: Color, out: float = 0.3, corbels: bool = true) -> void:
		var hw := w * 0.5 + out
		var hd := d * 0.5 + out
		# The parapet's walk and its outer face.
		box(m, xf * Transform3D(Basis(), Vector3(0, y - 0.35, 0)), Vector3(hw * 2.0, 0.7, hd * 2.0), col, 63)
		for side in 4:
			var b := Basis(Vector3.UP, side * PI * 0.5)
			var half := hw if side % 2 == 0 else hd
			var depth := hd if side % 2 == 0 else hw
			var n := maxi(2, int(half * 2.0 / 0.95))
			for i in n:
				var t := -half + (i + 0.5) * half * 2.0 / n
				box(m, xf * Transform3D(b, b * Vector3(t, y + 0.38, depth - 0.15)), Vector3(half * 2.0 / n * 0.55, 0.76, 0.3), col, 1 | 2 | 4 | 16 | 32)
				if corbels:
					box(m, xf * Transform3D(b, b * Vector3(t, y - 0.95, depth - out * 0.5)), Vector3(0.24, 0.5, out), col * Color(0.85, 0.85, 0.85), 1 | 2 | 8 | 16)
			if corbels:
				# The dark gaps of the machicolation between the corbels.
				quad("flat", [xf * (b * Vector3(-half, y - 0.7, depth - out + 0.02)), xf * (b * Vector3(half, y - 0.7, depth - out + 0.02)), xf * (b * Vector3(half, y - 0.7, depth - 0.02)), xf * (b * Vector3(-half, y - 0.7, depth - 0.02))], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], (xf.basis * Vector3.DOWN).normalized(), DARK)

	## A plank door on a wall face (plane z = 0 of xf, facing +z), its bottom centre at the origin:
	## a dark wood leaf set in a little, a stone threshold and lintel, two iron straps.
	func door(xf: Transform3D, w: float = 1.05, h: float = 2.15) -> void:
		box("wood", xf * Transform3D(Basis(), Vector3(0, h * 0.5, 0.03)), Vector3(w, h, 0.06), Color(0.8, 0.72, 0.62), 16 | 1 | 2 | 4, DARK_WOOD)
		box("trim", xf * Transform3D(Basis(), Vector3(0, h + 0.1, 0.05)), Vector3(w + 0.3, 0.2, 0.1), QUOIN, 63, BLOCKS)
		box("trim", xf * Transform3D(Basis(), Vector3(0, 0.04, 0.12)), Vector3(w + 0.2, 0.08, 0.24), QUOIN, 63, SMOOTH)
		for y in [0.5, h - 0.5]:
			box("trim", xf * Transform3D(Basis(), Vector3(-w * 0.1, y, 0.065)), Vector3(w * 0.7, 0.06, 0.01), Color(0.35, 0.35, 0.38), 16, SMOOTH)

	## A small window on a wall face (plane z = 0 of xf, facing +z): a dark opening with a stone
	## sill and lintel, and shutters (closed, open, or none).
	func window(xf: Transform3D, w: float, h: float, shutters: String, col: Color = WHITE) -> void:
		var n := (xf.basis * Vector3.BACK).normalized()
		quad("flat", [xf * Vector3(-w * 0.5, 0, 0.012), xf * Vector3(w * 0.5, 0, 0.012), xf * Vector3(w * 0.5, h, 0.012), xf * Vector3(-w * 0.5, h, 0.012)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], n, DARK)
		box("trim", xf * Transform3D(Basis(), Vector3(0, -0.05, 0.05)), Vector3(w + 0.22, 0.1, 0.12), col, 63, SMOOTH)
		box("trim", xf * Transform3D(Basis(), Vector3(0, h + 0.06, 0.03)), Vector3(w + 0.16, 0.12, 0.08), col, 63, BLOCKS)
		if shutters != "":
			var sx := w / 0.85
			var sy := h / 1.42
			piece("WindowShutters_Thin_Flat_" + shutters, xf * Transform3D(Basis().scaled(Vector3(sx, sy, 0.7)), Vector3(0, -1.09 * sy, -0.17 * 0.7 + 0.01)), col)

	## A MegaKit model (front +z), its materials mapped to ours; merged natively at commit.
	var pieces := []

	func piece(name: String, xf: Transform3D, _col: Color = WHITE) -> void:
		pieces.append([name, xf])

	func commit() -> ArrayMesh:
		var own := ArrayMesh.new()
		var idx := {}
		for m in MATS:
			if st.has(m):
				var t: SurfaceTool = st[m]
				t.index()
				t.commit(own)
				idx[m] = own.get_surface_count() - 1
		var am := ArrayMesh.new()
		for m in MATS:
			var parts := []
			for pc in pieces:
				var pm: ArrayMesh = Arch._piece(pc[0])
				for si in pm.get_surface_count():
					if pm.surface_get_name(si) == m:
						parts.append([pm, si, pc[1]])
			if not idx.has(m) and parts.is_empty():
				continue
			var t2 := SurfaceTool.new()
			t2.begin(Mesh.PRIMITIVE_TRIANGLES)
			if idx.has(m):
				t2.append_from(own, idx[m], Transform3D.IDENTITY)
			for pp in parts:
				t2.append_from(pp[0], pp[1], pp[2])
			t2.commit(am)
			am.surface_set_material(am.get_surface_count() - 1, Arch.material(m))
			am.surface_set_name(am.get_surface_count() - 1, m)
		return am


## A MegaKit model as a mesh in our format (vertex, normal, white colour, UV, index), one
## surface per material of ours, named after it.
static func _piece(name: String) -> ArrayMesh:
	if _pieces.has(name):
		return _pieces[name]
	var by := {}
	var sc: PackedScene = load("res://assets/village/models/%s.gltf" % name)
	if sc != null:
		var inst := sc.instantiate()
		var stack := [[inst, Transform3D.IDENTITY]]
		while not stack.is_empty():
			var e: Array = stack.pop_back()
			var nd: Node = e[0]
			var xf: Transform3D = e[1]
			if nd is Node3D and nd != inst:
				xf = xf * (nd as Node3D).transform
			if nd is MeshInstance3D and nd.mesh != null:
				var mesh: Mesh = nd.mesh
				for si in mesh.get_surface_count():
					var arr := mesh.surface_get_arrays(si)
					var mat: Material = mesh.surface_get_material(si)
					var m := _kit_mat(mat.resource_name if mat != null else "")
					var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
					var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
					var us: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
					us.resize(vs.size())
					var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
					var cs := PackedColorArray()
					cs.resize(vs.size())
					cs.fill(WHITE if m != "flat" else DARK)
					for i in vs.size():
						vs[i] = xf * vs[i]
						ns[i] = (xf.basis * ns[i]).normalized()
					if not by.has(m):
						by[m] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
					var b: Array = by[m]
					var base: int = b[0].size()
					b[0].append_array(vs)
					b[1].append_array(ns)
					b[2].append_array(cs)
					b[3].append_array(us)
					for k in ix:
						b[4].append(k + base)
			for c in nd.get_children():
				stack.append([c, xf])
		inst.free()
	var am := ArrayMesh.new()
	for m in by:
		var arrs := []
		arrs.resize(Mesh.ARRAY_MAX)
		arrs[Mesh.ARRAY_VERTEX] = by[m][0]
		arrs[Mesh.ARRAY_NORMAL] = by[m][1]
		arrs[Mesh.ARRAY_COLOR] = by[m][2]
		arrs[Mesh.ARRAY_TEX_UV] = by[m][3]
		arrs[Mesh.ARRAY_INDEX] = by[m][4]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
		am.surface_set_name(am.get_surface_count() - 1, m)
	_pieces[name] = am
	return am


static func _kit_mat(n: String) -> String:
	if n.contains("Wood"):
		return "wood"
	if n.contains("UnevenBrick"):
		return "stone"
	if n.contains("RockTrim"):
		return "trim"
	if n.contains("RoundTiles"):
		return "tiles"
	if n.contains("Plaster"):
		return "plaster"
	if n.contains("Brick"):
		return "brick"
	return "flat"


# ---------------------------------------------------------------------------------------------
# Houses: a w x d plan centred on the origin, front to +z, the ground at y = 0 (with a footing
# below it for slopes). style: "plaster", "brick", "stone"; open: porticoes and stairs may stand
# out of the plan (outside the field, where nobody walks).

## The kinds: "casa" (a farmhouse), "fienile" (a barn and hayloft over a portico), "torre" (a
## tower-house or dovecote), "citta" (a town house with a portico), "chiesa" (a chapel with a
## bell gable). Cached by everything that shapes it.
static func house(kind: String, w: float, d: float, storeys: int, style: String, tint: int, seed: int, open: bool) -> ArrayMesh:
	tint = tint % 3 if style == "plaster" else 0
	seed = 0
	var key := "%s/%.1f/%.1f/%d/%s/%d/%d/%s" % [kind, w, d, storeys, style, tint, seed, open]
	if _cache.has(key):
		return _cache[key]
	var k := Kit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + kind.hash()
	match kind:
		"fienile":
			_fienile(k, w, d, style, tint, rng, open)
		"torre":
			_torre(k, w, d, style, tint, rng)
		"citta":
			_citta(k, w, d, storeys, style, tint, rng, open)
		"chiesa":
			_chiesa(k, w, d, style, tint, rng)
		_:
			_casa(k, w, d, storeys, style, tint, rng, open)
	var am := k.commit()
	_cache[key] = am
	return am


static func _wall_mat(style: String) -> String:
	return "plaster" if style == "plaster" else ("stone" if style == "stone" else "brick")


static func _wall_col(style: String, tint: int) -> Color:
	match style:
		"plaster":
			return PLASTERS[tint % PLASTERS.size()]
		"stone":
			return STONE_TINT.darkened((tint % 3) * 0.05)
		_:
			return BRICK_TINT.darkened((tint % 3) * 0.05)


## Four walls with a plinth (and, below the ground, a footing for slopes), stone quoins on
## plaster and stone, optionally a string course at each floor.
static func _walls(k: Kit, w: float, d: float, h: float, style: String, tint: int, quoins: bool = true) -> void:
	var m := _wall_mat(style)
	var c := _wall_col(style, tint)
	var foot := 2.5
	# The walls (the footing below ground in the same material).
	k.box(m, Transform3D(Basis(), Vector3(0, (h - foot) * 0.5, 0)), Vector3(w, h + foot, d), c, 1 | 2 | 16 | 32)
	# The plinth: brick on plaster, a stone band on brick and stone.
	var pm := "brick" if style == "plaster" else "trim"
	var pc := BRICK_TINT if style == "plaster" else WHITE
	k.box(pm, Transform3D(Basis(), Vector3(0, (0.45 - foot) * 0.5, 0)), Vector3(w + 0.1, 0.45 + foot, d + 0.1), pc, 1 | 2 | 16 | 32 | 4, Vector2.ZERO if pm == "brick" else BLOCKS)
	if quoins and style != "brick":
		# Stone quoins: a strip of dressed blocks up each corner (the trim's band of blocks, stood
		# on end), on both faces.
		var qh := h - 0.45
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k.box("trim", Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(sx * (w * 0.5 - 0.2), 0.45 + qh * 0.5, sz * (d * 0.5 + 0.02))), Vector3(qh, 0.42, 0.06), QUOIN, 1 | 2 | 16 | 32, BLOCKS)
				k.box("trim", Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(sx * (w * 0.5 + 0.02), 0.45 + qh * 0.5, sz * (d * 0.5 - 0.2))), Vector3(qh, 0.06, 0.42), QUOIN, 1 | 2 | 16 | 32, BLOCKS)


static func _roof_col(tint: int) -> Color:
	return TILE_TINT.darkened((tint % 3) * 0.06)


static func _casa(k: Kit, w: float, d: float, storeys: int, style: String, tint: int, rng: RandomNumberGenerator, open: bool) -> void:
	var h := STOREY * storeys
	_walls(k, w, d, h, style, tint)
	var front := Transform3D(Basis(), Vector3(0, 0, d * 0.5))
	var back := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -d * 0.5))
	# The door, off centre, with a stone frame; windows by it and above.
	var dx := (w * 0.5 - 0.9) * (1.0 if rng.randf() < 0.5 else -1.0) * 0.5
	k.door(front * Transform3D(Basis(), Vector3(dx, 0.0, 0.0)))
	if w > 3.2:
		k.window(front * Transform3D(Basis(), Vector3(-dx * 1.6 if absf(dx) > 0.3 else w * 0.3, 1.05, 0)), 0.5, 0.6, "")
	for s in range(1, storeys):
		var y := STOREY * s + 0.75
		var n := 2 if w > 3.4 else 1
		for i in n:
			var x := (i - (n - 1) * 0.5) * (w * 0.5)
			k.window(front * Transform3D(Basis(), Vector3(x, y, 0)), 0.62, 1.0, "Closed" if rng.randf() < 0.6 else "Open")
			k.window(back * Transform3D(Basis(), Vector3(x, y, 0)), 0.55, 0.8, "Closed")
	if storeys == 1:
		k.window(back * Transform3D(Basis(), Vector3(0, 1.0, 0)), 0.5, 0.6, "Closed")
	# The sides: a small window each.
	for sgn: float in [-1.0, 1.0]:
		var side := Transform3D(Basis(Vector3.UP, sgn * PI * 0.5), Vector3(sgn * w * 0.5, 0, 0))
		k.window(side * Transform3D(Basis(), Vector3(0, h - 1.6, 0)), 0.45, 0.55, "")
	# Roof: low-pitched, tiled; a hip on some, gables on most.
	var rise := d * 0.5 * 0.42
	var roof := Transform3D(Basis(), Vector3(0, h, 0))
	if rng.randf() < 0.35 and w > 3.0:
		k.hip(roof, w, d, rise, 0.45, _roof_col(tint))
	else:
		k.gable(roof, w, d, rise, 0.45, _roof_col(tint), _wall_mat(style), _wall_col(style, tint))
	# A chimney through the roof.
	var cx := (w * 0.5 - 0.6) * (1.0 if rng.randf() < 0.5 else -1.0)
	k.piece("Prop_Chimney2", Transform3D(Basis().scaled(Vector3(0.55, 0.5, 0.55)), Vector3(cx, h + rise * 0.4, -d * 0.12)), Color(0.95, 0.85, 0.78))
	# Outside the field: an outside stair to the upper floor, the Emilian way, and a lean-to.
	if open and storeys > 1:
		# Along the side away from the door, up from the front to a landing at the back.
		var sx := (w * 0.5 + 0.5) * (-1.0 if dx > 0.0 else 1.0)
		var steps := 9
		var run := minf(2.4, d - 0.9)
		var z0 := d * 0.5 - 0.15
		for i in steps:
			var y := (i + 1.0) / steps * STOREY
			k.box("brick", Transform3D(Basis(), Vector3(sx, y * 0.5 - 0.3, z0 - (i + 0.5) * run / steps)), Vector3(1.0, y + 0.6, run / steps + 0.01), BRICK_TINT, 63)
		var zl := z0 - run - 0.45
		k.box("brick", Transform3D(Basis(), Vector3(sx, STOREY * 0.5 - 0.3, zl)), Vector3(1.0, STOREY + 0.6, 0.9), BRICK_TINT, 63)
		k.box("trim", Transform3D(Basis(), Vector3(sx, STOREY + 0.05, zl)), Vector3(1.1, 0.12, 0.95), WHITE, 63, SMOOTH)
		var side := Transform3D(Basis(Vector3.UP, signf(sx) * PI * 0.5), Vector3(signf(sx) * w * 0.5, STOREY, zl))
		k.door(side * Transform3D(Basis(), Vector3(0, 0.12, 0)), 0.85, 1.95)


static func _fienile(k: Kit, w: float, d: float, style: String, tint: int, rng: RandomNumberGenerator, open: bool) -> void:
	# A barn: a stable below, a hayloft above, a portico of round brick arches on the front.
	var h := STOREY * 2.0 - 0.4
	var m := "brick" if style != "stone" else "stone"
	var c := _wall_col(m if m == "stone" else "brick", tint)
	var foot := 2.5
	var depth := 1.3 if open else 0.35
	k.box(m, Transform3D(Basis(), Vector3(0, (h - foot) * 0.5, 0)), Vector3(w, h + foot, d), c, 1 | 2 | 32)
	k.box(m, Transform3D(Basis(), Vector3(0, -foot * 0.5, d * 0.5 - 0.01)), Vector3(w, foot, 0.02), c, 16)
	var n := maxi(2, int(round(w / 2.1)))
	var bay := w / n
	var arches := []
	for i in n:
		arches.append([-w * 0.5 + bay * (i + 0.5), bay - 0.5, 2.55])
	var front := Transform3D(Basis(), Vector3(0, 0, d * 0.5))
	k.arcade(m, front, -w * 0.5, w * 0.5, STOREY, arches, depth, c, "brick", BRICK_TINT.darkened(0.12))
	# The hayloft: open between brick piers, hay showing.
	var lf := Transform3D(Basis(), Vector3(0, STOREY, d * 0.5))
	for i in n + 1:
		var x := -w * 0.5 + bay * i
		k.box(m, lf * Transform3D(Basis(), Vector3(clampf(x, -w * 0.5 + 0.2, w * 0.5 - 0.2), (h - STOREY) * 0.5, -0.2)), Vector3(0.4, h - STOREY, 0.4), c, 63)
	k.box("flat", lf * Transform3D(Basis(), Vector3(0, (h - STOREY) * 0.5, -0.45)), Vector3(w - 0.2, h - STOREY, 0.1), DARK, 16)
	k.box("flat", lf * Transform3D(Basis(), Vector3(0, 0.45, -0.4)), Vector3(w - 0.4, 0.9, 0.2), HAY, 63)
	k.box("wood", lf * Transform3D(Basis(), Vector3(0, 0.05, -0.15)), Vector3(w, 0.12, 0.3), WHITE, 63, DARK_WOOD)
	k.gable(Transform3D(Basis(), Vector3(0, h, 0)), w, d, d * 0.5 * 0.4, 0.6, _roof_col(tint + 1), m, c)
	if open:
		k.box("flat", Transform3D(Basis(), Vector3(-w * 0.3, 0.45, d * 0.5 - depth + 0.4)), Vector3(0.9, 0.9, 0.6), HAY, 63)


static func _torre(k: Kit, w: float, d: float, style: String, tint: int, rng: RandomNumberGenerator) -> void:
	# A tower-house or dovecote: three storeys, small openings, a pyramidal roof.
	var s := minf(w, d)
	var h := STOREY * 3.0
	var st := "brick" if style == "plaster" and rng.randf() < 0.5 else style
	_walls(k, s, s, h, st, tint)
	var front := Transform3D(Basis(), Vector3(0, 0, s * 0.5))
	k.piece("Door_1_Round", front * Transform3D(Basis(), Vector3(-0.5, 0.0, 0.07)), Color(0.85, 0.8, 0.75))
	for i in 4:
		var f := Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, s * 0.5))
		k.window(f * Transform3D(Basis(), Vector3(0, STOREY + 0.9, 0)), 0.35, 0.6, "")
		# The dovecote's holes and ledge under the roof.
		for j in 3:
			k.box("flat", f * Transform3D(Basis(), Vector3((j - 1) * 0.45, h - 0.75, 0.01)), Vector3(0.18, 0.22, 0.02), DARK, 16)
		k.box("trim", f * Transform3D(Basis(), Vector3(0, h - 1.0, 0.06)), Vector3(s + 0.12, 0.1, 0.14), WHITE, 63, SMOOTH)
	k.hip(Transform3D(Basis(), Vector3(0, h, 0)), s, s, s * 0.45, 0.4, _roof_col(tint))


static func _citta(k: Kit, w: float, d: float, storeys: int, style: String, tint: int, rng: RandomNumberGenerator, open: bool) -> void:
	# A town house: a portico on the street (Bologna's, from the 1200s), floors above on beams.
	storeys = maxi(2, storeys)
	var h := STOREY * storeys
	var m := _wall_mat(style)
	var c := _wall_col(style, tint)
	var depth := 1.6 if open else 0.4
	var foot := 2.5
	k.box(m, Transform3D(Basis(), Vector3(0, (h - foot) * 0.5, 0)), Vector3(w, h + foot, d), c, 1 | 2 | 32)
	k.box(m, Transform3D(Basis(), Vector3(0, (h + STOREY - foot) * 0.5, d * 0.5 - 0.01)), Vector3(w, h - STOREY + foot, 0.02), c, 16)
	var n := maxi(2, int(round(w / 2.0)))
	var bay := w / n
	var arches := []
	for i in n:
		arches.append([-w * 0.5 + bay * (i + 0.5), bay - 0.42, 2.45])
	var front := Transform3D(Basis(), Vector3(0, 0, d * 0.5))
	k.arcade("brick", front, -w * 0.5, w * 0.5, STOREY, arches, depth, BRICK_TINT, "trim" if rng.randf() < 0.5 else "", WHITE)
	# A door at the back of the portico.
	k.door(front * Transform3D(Basis(), Vector3(-w * 0.5 + bay * 0.5, 0, -depth)))
	# A string course over the portico, windows above.
	k.box("trim", front * Transform3D(Basis(), Vector3(0, STOREY + 0.05, 0.05)), Vector3(w + 0.1, 0.16, 0.14), WHITE, 63, SMOOTH)
	for s in range(1, storeys):
		for i in n:
			var x := -w * 0.5 + bay * (i + 0.5)
			k.window(front * Transform3D(Basis(), Vector3(x, STOREY * s + 0.8, 0)), 0.55, 1.0, "Closed" if (i + s + tint) % 3 == 0 else "Open")
	var rise := d * 0.5 * 0.36
	k.gable(Transform3D(Basis(), Vector3(0, h, 0)), w, d, rise, 0.55, _roof_col(tint), m, c)
	# Wooden corbels under the eaves on the street.
	for i in n * 2 + 1:
		k.box("wood", front * Transform3D(Basis(), Vector3(-w * 0.5 + w * i / (n * 2), h - 0.12, 0.2)), Vector3(0.12, 0.14, 0.45), WHITE, 63, DARK_WOOD)


static func _chiesa(k: Kit, w: float, d: float, style: String, tint: int, rng: RandomNumberGenerator) -> void:
	# A chapel, façade to the front (+z), its roof ridge from front to back, a bell gable.
	var st := "stone" if style == "stone" else "brick"
	var h := STOREY * 1.55
	_walls(k, w, d, h, st, tint, false)
	var front := Transform3D(Basis(), Vector3(0, 0, d * 0.5))
	# The portal: a round arch in stone, the door within.
	k.piece("Door_1_Round", front * Transform3D(Basis(), Vector3(-0.5, 0, 0.07)), Color(0.8, 0.72, 0.65))
	for i in 7:
		var a0 := PI * i / 7.0
		var a1 := PI * (i + 1) / 7.0
		var r := 0.62
		var p0 := Vector3(cos(a0) * r, 2.0 + sin(a0) * r * 0.6, 0.09)
		var p1 := Vector3(cos(a1) * r, 2.0 + sin(a1) * r * 0.6, 0.09)
		var q0 := Vector3(cos(a0) * (r + 0.22), 2.0 + sin(a0) * (r + 0.22) * 0.7, 0.09)
		var q1 := Vector3(cos(a1) * (r + 0.22), 2.0 + sin(a1) * (r + 0.22) * 0.7, 0.09)
		k.quad("trim", [front * p0, front * p1, front * q1, front * q0], [Vector2(i / 7.0, BLOCKS.x), Vector2((i + 1) / 7.0, BLOCKS.x), Vector2((i + 1) / 7.0, BLOCKS.y), Vector2(i / 7.0, BLOCKS.y)], (front.basis * Vector3.BACK).normalized(), WHITE)
	# A small round window (an oculus) high on the façade.
	var oc := front * Transform3D(Basis(), Vector3(0, h + 0.55, 0.02))
	for i in 10:
		var a0 := TAU * i / 10.0
		var a1 := TAU * (i + 1) / 10.0
		k.tri("flat", oc * Vector3.ZERO, oc * Vector3(cos(a0) * 0.3, sin(a0) * 0.3, 0), oc * Vector3(cos(a1) * 0.3, sin(a1) * 0.3, 0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, (front.basis * Vector3.BACK).normalized(), DARK)
	for sgn: float in [-1.0, 1.0]:
		var side := Transform3D(Basis(Vector3.UP, sgn * PI * 0.5), Vector3(sgn * w * 0.5, 0, 0))
		k.window(side * Transform3D(Basis(), Vector3(0, h - 1.5, 0)), 0.25, 0.9, "")
	# The roof, the ridge along z: a gable turned a quarter.
	var rise := w * 0.5 * 0.5
	var roof := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, h, 0))
	k.gable(roof, d, w, rise, 0.35, _roof_col(tint), _wall_mat(st), _wall_col(st, tint))
	# The bell gable over the façade: a wall with two openings and a small cross.
	var bg := front * Transform3D(Basis(), Vector3(0, h + rise - 0.2, -0.15))
	var bw := minf(w * 0.55, 1.9)
	k.arcade(_wall_mat(st), bg, -bw * 0.5, bw * 0.5, 1.6, [[-bw * 0.22, bw * 0.3, 1.25], [bw * 0.22, bw * 0.3, 1.25]], 0.0, _wall_col(st, tint), "", WHITE, false)
	k.arcade(_wall_mat(st), bg * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.3)), -bw * 0.5, bw * 0.5, 1.6, [[-bw * 0.22, bw * 0.3, 1.25], [bw * 0.22, bw * 0.3, 1.25]], 0.0, _wall_col(st, tint), "", WHITE, false)
	k.box(_wall_mat(st), bg * Transform3D(Basis(), Vector3(0, 0.8, -0.15)), Vector3(bw, 1.6, 0.3), _wall_col(st, tint), 1 | 2 | 4)
	k.box("trim", bg * Transform3D(Basis(), Vector3(0, 1.66, -0.15)), Vector3(bw + 0.12, 0.12, 0.42), WHITE, 63, SMOOTH)
	for j in 2:
		k.box("wood", bg * Transform3D(Basis(), Vector3((j - 0.5) * bw * 0.44, 0.75, -0.15)), Vector3(0.22, 0.3, 0.22), Color(0.55, 0.42, 0.25), 63, DARK_WOOD)
	k.box("trim", bg * Transform3D(Basis(), Vector3(0, 2.0, -0.15)), Vector3(0.07, 0.6, 0.07), Color(0.6, 0.6, 0.62), 63, SMOOTH)
	k.box("trim", bg * Transform3D(Basis(), Vector3(0, 2.1, -0.15)), Vector3(0.32, 0.07, 0.07), Color(0.6, 0.6, 0.62), 63, SMOOTH)


## A yard beside a farmhouse beyond the field (in the house's frame, its plan w x d): a haystack
## round its pole, a cart, a stretch of fence; variant picks which.
static func yard(w: float, d: float, variant: int) -> ArrayMesh:
	var key := "yard/%.1f/%.1f/%d" % [w, d, variant]
	if _cache.has(key):
		return _cache[key]
	var k := Kit.new()
	var side := 1.0 if variant % 2 == 0 else -1.0
	if variant % 3 != 2:
		var hx := Transform3D(Basis(), Vector3(side * (w * 0.5 + 2.6), -0.3, -d * 0.2))
		k.cyl("flat", hx, 1.3, 1.45, 1.4, 9, HAY.darkened(0.12), 0)
		k.cyl("flat", hx * Transform3D(Basis(), Vector3(0, 1.4, 0)), 1.45, 0.12, 2.3, 9, HAY, 0)
		k.box("wood", hx * Transform3D(Basis(), Vector3(0, 3.8, 0)), Vector3(0.08, 1.0, 0.08), WHITE, 63, DARK_WOOD)
	if variant % 3 != 1:
		k.piece("Prop_Wagon", Transform3D(Basis(Vector3.UP, side * 0.4 + PI * 0.5), Vector3(-side * (w * 0.5 + 1.6), 0.0, d * 0.5 + 1.8)))
	if variant >= 2:
		for i in 3:
			k.piece("Prop_WoodenFence_Single", Transform3D(Basis(), Vector3(-w * 0.5 + 1.0 + i * 2.05, 0.0, d * 0.5 + 4.2)))
	var am := k.commit()
	_cache[key] = am
	return am


## A house's distant look: walls and roof in flat colours (one surface), on a 1 x 1 plan to be
## stretched to the footprint.
static func far_house(kind: String, storeys: int, style: String, tint: int) -> ArrayMesh:
	var w := 1.0
	var d := 1.0
	tint = tint % 3 if style == "plaster" else 0
	var key := "far/%s/%d/%s/%d" % [kind, storeys, style, tint]
	if _cache.has(key):
		return _cache[key]
	var k := Kit.new()
	var h := STOREY * storeys
	var wc := _flat_wall(style, tint)
	var roof := Color(0.62, 0.30, 0.19).darkened((tint % 3) * 0.05)
	var s := Vector2(w, d)
	match kind:
		"torre":
			s = Vector2(minf(w, d), minf(w, d))
			h = STOREY * 3.0
		"fienile":
			h = STOREY * 2.0 - 0.4
		"citta":
			h = STOREY * maxi(2, storeys)
		"chiesa":
			h = STOREY * 1.55
	k.box("flat", Transform3D(Basis(), Vector3(0, (h - 2.5) * 0.5, 0)), Vector3(s.x, h + 2.5, s.y), wc, 1 | 2 | 16 | 32)
	# In plan units (stretched later); heights in metres.
	var ov := 0.08
	var rise := 1.5 if kind == "torre" else (1.0 if kind == "chiesa" else 0.7)
	var hw := s.x * 0.5 + ov
	var ez := s.y * 0.5 + ov
	if kind == "torre":
		for i in 4:
			var b := Basis(Vector3.UP, i * PI * 0.5)
			k.tri("flat", Vector3(0, h, 0) + b * Vector3(-hw, -0.15, ez), Vector3(0, h, 0) + b * Vector3(hw, -0.15, ez), Vector3(0, h + rise, 0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, (b * Vector3(0, 1, 1)).normalized(), roof)
	else:
		if kind == "chiesa":
			hw = s.y * 0.5 + ov
			ez = s.x * 0.5 + ov
		var b2 := Basis(Vector3.UP, PI * 0.5) if kind == "chiesa" else Basis()
		var o := Vector3(0, h, 0)
		for sg: float in [-1.0, 1.0]:
			k.quad("flat", [o + b2 * Vector3(-hw, -0.15, sg * ez), o + b2 * Vector3(hw, -0.15, sg * ez), o + b2 * Vector3(hw, rise, 0), o + b2 * Vector3(-hw, rise, 0)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], b2 * Vector3(0, 1, sg).normalized(), roof)
			k.tri("flat", o + b2 * Vector3(sg * (hw - ov), 0, -ez + ov), o + b2 * Vector3(sg * (hw - ov), 0, ez - ov), o + b2 * Vector3(sg * (hw - ov), rise, 0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, b2 * Vector3(sg, 0, 0), wc)
	var am := k.commit()
	_cache[key] = am
	return am


static func _flat_wall(style: String, tint: int) -> Color:
	match style:
		"plaster":
			return Color(0.80, 0.70, 0.55) * PLASTERS[tint % PLASTERS.size()]
		"stone":
			return Color(0.58, 0.53, 0.47).darkened((tint % 3) * 0.05)
		_:
			return Color(0.66, 0.38, 0.26).darkened((tint % 3) * 0.05)
