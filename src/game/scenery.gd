class_name Scenery
## Builds what a map looks like from its data (maps/<id>.json): the ground from the DEM, in
## November's colours (stubble, ploughed earth, faded grass), the roads and rivers from
## OpenStreetMap, the woods, vineyards, villages, castles, Bologna's palisade and gates, the
## camps and the wells. Batched (MultiMesh) so phones can draw it.

const TREE_FILES := {
	"oak": ["res://assets/models/nature/tree_oak_fall.glb", "res://assets/models/nature/tree_default_fall.glb", "res://assets/models/nature/tree_fat_fall.glb", "res://assets/models/nature/tree_oak_fall.glb"],
	"cypress": ["cypress"],
	"poplar": ["res://assets/models/nature/tree_tall_fall.glb"],
	"fruit": ["res://assets/models/nature/tree_default_fall.glb"],
}

var world: World
var root: Node3D
var rng := RandomNumberGenerator.new()
var detail := 1          # 0 phones, 1 default, 2 high
var terrain_mi: MeshInstance3D
var minimap_image: Image


func build(w: World, parent: Node3D, quality: int = 1) -> void:
	world = w
	detail = quality
	root = Node3D.new()
	root.name = "Scenery"
	parent.add_child(root)
	rng.seed = 1325
	_terrain()
	_rivers()
	_trees()
	_vines()
	_houses()
	_castles()
	_walls()
	_camps()
	_labels()


func h(x: float, z: float) -> float:
	return world.height(x, z)


# ---------------------------------------------------------------------------------------------
# The ground

func _hash(ix: int, iz: int) -> float:
	var n := ix * 374761393 + iz * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0


func _noise(x: float, z: float, s: float) -> float:
	var fx := x / s
	var fz := z / s
	var ix := int(floor(fx))
	var iz := int(floor(fz))
	var tx := fx - ix
	var tz := fz - iz
	tx = tx * tx * (3 - 2 * tx)
	tz = tz * tz * (3 - 2 * tz)
	return lerpf(lerpf(_hash(ix, iz), _hash(ix + 1, iz), tx), lerpf(_hash(ix, iz + 1), _hash(ix + 1, iz + 1), tx), tz)


func _ground_color(x: float, z: float, y: float, slope: float) -> Color:
	var grass := Color(0.34, 0.40, 0.20)
	var dry := Color(0.52, 0.46, 0.27)
	var earth := Color(0.42, 0.31, 0.20)
	var n := _noise(x, z, 18.0) * 0.6 + _noise(x, z, 5.0) * 0.4
	var c := grass.lerp(dry, clampf(n * 1.3 - 0.25, 0.0, 1.0))
	# Fields on gentle ground: a patchwork of stubble, ploughed earth and pasture.
	if slope < 0.35:
		var fx: float = floor((x + z * 0.3) / 14.0)
		var fz: float = floor((z - x * 0.25) / 10.0)
		var k := _hash(int(fx), int(fz))
		if k < 0.22:
			var stripe := 0.5 + 0.5 * sin((x + z * 0.3) * 2.2)
			c = c.lerp(earth.lerp(Color(0.40, 0.29, 0.18), stripe), 0.85)
		elif k < 0.42:
			c = c.lerp(Color(0.74, 0.64, 0.38), 0.7)
		elif k < 0.55:
			c = c.lerp(Color(0.40, 0.46, 0.22), 0.6)
	c = c.lerp(earth, clampf((slope - 0.45) * 1.5, 0.0, 0.7))
	c = c.darkened(clampf(_noise(x, z, 3.0) * 0.12, 0.0, 0.12))
	return c


func _terrain() -> void:
	var nx := world.nx
	var nz := world.nz
	var cell := world.cell
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(nx * nz)
	norms.resize(nx * nz)
	cols.resize(nx * nz)
	var road_w := PackedFloat32Array()
	road_w.resize(nx * nz)
	_paint_lines(road_w, world.data.get("roads", []), 0.5)
	for j in nz:
		for i in nx:
			var idx := j * nx + i
			var x := world.x0 + i * cell
			var z := world.z0 + j * cell
			var y := world.heights[idx]
			verts[idx] = Vector3(x, y, z)
			var hl := world.heights[j * nx + maxi(i - 1, 0)]
			var hr := world.heights[j * nx + mini(i + 1, nx - 1)]
			var hu := world.heights[maxi(j - 1, 0) * nx + i]
			var hd := world.heights[mini(j + 1, nz - 1) * nx + i]
			var nrm := Vector3(hl - hr, 2.0 * cell, hu - hd).normalized()
			norms[idx] = nrm
			var slope := sqrt(1.0 - nrm.y * nrm.y) / maxf(nrm.y, 0.05)
			var c := _ground_color(x, z, y, slope)
			if world.water[idx] == 1:
				c = Color(0.33, 0.30, 0.22)
			var rw := road_w[idx]
			if rw > 0.0:
				c = c.lerp(Color(0.62, 0.52, 0.37), clampf(rw, 0.0, 1.0) * 0.9)
			if not world.inside(Vector2(x, z), -2.0):
				c = c.lerp(Color(0.62, 0.62, 0.56), 0.18)
			cols[idx] = c
	# In tiles of TILE cells, so what is behind the camera is not drawn.
	var tile := 24
	for tj in range(0, nz - 1, tile):
		for ti in range(0, nx - 1, tile):
			var i1 := mini(ti + tile, nx - 1)
			var j1 := mini(tj + tile, nz - 1)
			var tw := i1 - ti + 1
			var tv := PackedVector3Array()
			var tn := PackedVector3Array()
			var tc := PackedColorArray()
			for j in range(tj, j1 + 1):
				for i in range(ti, i1 + 1):
					var idx := j * nx + i
					tv.append(verts[idx])
					tn.append(norms[idx])
					tc.append(cols[idx])
			var idxs := PackedInt32Array()
			for j in range(0, j1 - tj):
				for i in range(0, i1 - ti):
					var a := j * tw + i
					var b := a + 1
					var c2 := a + tw
					var d := c2 + 1
					idxs.append_array(PackedInt32Array([a, b, c2, b, d, c2]))
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = tv
			arr[Mesh.ARRAY_NORMAL] = tn
			arr[Mesh.ARRAY_COLOR] = tc
			arr[Mesh.ARRAY_INDEX] = idxs
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			am.surface_set_material(0, Models.vmat(0.95))
			var mi := MeshInstance3D.new()
			mi.name = "Terrain"
			mi.mesh = am
			root.add_child(mi)
			if terrain_mi == null:
				terrain_mi = mi
	_minimap(cols)


## Marks grid points near polylines (weight 1 inside the half-width, fading over one cell).
func _paint_lines(out: PackedFloat32Array, lines: Array, scale: float) -> void:
	var cell := world.cell
	for rd in lines:
		var pts: Array = rd["pts"]
		var hw: float = float(rd.get("w", 2.0)) * scale
		for k in pts.size() - 1:
			var a := Vector2(pts[k][0], pts[k][1])
			var b := Vector2(pts[k + 1][0], pts[k + 1][1])
			var i0 := maxi(0, int((minf(a.x, b.x) - hw - world.x0) / cell) - 1)
			var i1 := mini(world.nx - 1, int((maxf(a.x, b.x) + hw - world.x0) / cell) + 1)
			var j0 := maxi(0, int((minf(a.y, b.y) - hw - world.z0) / cell) - 1)
			var j1 := mini(world.nz - 1, int((maxf(a.y, b.y) + hw - world.z0) / cell) + 1)
			for j in range(j0, j1 + 1):
				for i in range(i0, i1 + 1):
					var p := Vector2(world.x0 + i * cell, world.z0 + j * cell)
					var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
					var wgt := clampf(1.0 - (d - hw) / cell, 0.0, 1.0)
					var idx := j * world.nx + i
					out[idx] = maxf(out[idx], wgt)


func _minimap(cols: PackedColorArray) -> void:
	# The playable box, a pixel per metre and a half, shaded by slope.
	var s := 1.5
	var wpx := int(world.w / s)
	var hpx := int(world.h / s)
	var img := Image.create(wpx, hpx, false, Image.FORMAT_RGB8)
	for py in hpx:
		for px in wpx:
			var x := -world.w * 0.5 + px * s
			var z := -world.h * 0.5 + py * s
			var ix := clampi(int(round((x - world.x0) / world.cell)), 0, world.nx - 1)
			var iz := clampi(int(round((z - world.z0) / world.cell)), 0, world.nz - 1)
			var c := cols[iz * world.nx + ix]
			var shade := (world.height(x - 1.5, z - 1.5) - world.height(x, z)) * 0.25
			img.set_pixel(px, py, c.lightened(clampf(shade, 0, 0.4)).darkened(clampf(-shade, 0, 0.4)))
	for r in world.data.get("rivers", []):
		_draw_line_img(img, r["pts"], Color(0.25, 0.42, 0.62), s)
	for hs in world.data.get("houses", []):
		var p := Vector2((hs[0] + world.w * 0.5) / s, (hs[1] + world.h * 0.5) / s)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var q := Vector2i(int(p.x) + dx, int(p.y) + dy)
				if q.x >= 0 and q.y >= 0 and q.x < wpx and q.y < hpx:
					img.set_pixelv(q, Models.BRICK)
	minimap_image = img


func _draw_line_img(img: Image, pts: Array, c: Color, s: float) -> void:
	for k in pts.size() - 1:
		var a := Vector2((pts[k][0] + world.w * 0.5) / s, (pts[k][1] + world.h * 0.5) / s)
		var b := Vector2((pts[k + 1][0] + world.w * 0.5) / s, (pts[k + 1][1] + world.h * 0.5) / s)
		var n := int(a.distance_to(b)) + 1
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
				img.set_pixel(int(p.x), int(p.y), c)


# ---------------------------------------------------------------------------------------------
# Water

func _rivers() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for rv in world.data.get("rivers", []):
		var pts: Array = rv["pts"]
		var w: float = float(rv["w"]) * 0.5 + 0.4
		for k in pts.size() - 1:
			var a := Vector2(pts[k][0], pts[k][1])
			var b := Vector2(pts[k + 1][0], pts[k + 1][1])
			if a.distance_to(b) < 0.01:
				continue
			var nrm := (b - a).normalized().orthogonal() * w
			var ya := h(a.x, a.y) + 0.28
			var yb := h(b.x, b.y) + 0.28
			var p1 := Vector3(a.x - nrm.x, ya, a.y - nrm.y)
			var p2 := Vector3(a.x + nrm.x, ya, a.y + nrm.y)
			var p3 := Vector3(b.x - nrm.x, yb, b.y - nrm.y)
			var p4 := Vector3(b.x + nrm.x, yb, b.y + nrm.y)
			for p in [p1, p3, p2, p2, p3, p4]:
				st.set_normal(Vector3.UP)
				st.add_vertex(p)
			any = true
	if not any:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Rivers"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.50, 0.56, 0.82)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.15
	m.metallic_specular = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


# ---------------------------------------------------------------------------------------------
# Trees, vines

func _trees() -> void:
	var by_file := {}
	var limit: int = [450, 1100, 4000][detail]
	var trees: Array = world.data.get("trees", [])
	var step := maxi(1, int(ceil(trees.size() / float(limit))))
	var k := 0
	for t in trees:
		k += 1
		var inside := world.inside(Vector2(t[0], t[1]), -10.0)
		if not inside and k % step != 0:
			continue
		var kind: String = t[2]
		var files: Array = TREE_FILES.get(kind, TREE_FILES["oak"])
		var file: String = files[int(_hash(int(t[0] * 7), int(t[1] * 13)) * files.size()) % files.size()]
		if kind == "cypress":
			file = "cypress"
		var s: float = float(t[3])
		var basis := Basis(Vector3.UP, _hash(int(t[0]), int(t[1])) * TAU)
		match kind:
			"cypress":
				basis = basis.scaled(Vector3(9.0, 8.5, 9.0) * s)
			"poplar":
				basis = basis.scaled(Vector3(4.0, 7.0, 4.0) * s)
			"fruit":
				basis = basis.scaled(Vector3(3.0, 3.0, 3.0) * s)
			_:
				basis = basis.scaled(Vector3(5.0, 5.0, 5.0) * s)
		var lift := 4.0 * s if kind == "cypress" else -0.2
		var xf := Transform3D(basis, Vector3(t[0], h(t[0], t[1]) + lift, t[1]))
		if not by_file.has(file):
			by_file[file] = []
		by_file[file].append(xf)
	for file in by_file:
		if file == "cypress":
			# A cypress made here: a tall dark flame of foliage on a short trunk.
			var cone := CylinderMesh.new()
			cone.top_radius = 0.02
			cone.bottom_radius = 0.16
			cone.height = 1.0
			cone.radial_segments = 6
			cone.rings = 2
			cone.material = Models.mat(Color(0.16, 0.27, 0.15), 1.0)
			_chunked(cone, by_file[file], [], "Cypresses", null, 260.0)
			continue
		var scene: PackedScene = load(file)
		if scene == null:
			continue
		var mesh := Models.first_mesh(scene)
		mesh = _autumn(mesh, file)
		_chunked(mesh, by_file[file], [], "Trees", null, 260.0)


## Kenney's trees with November's colours (their glTF colours are linear and come out pale here):
## rust, ochre and brown leaves, grey-brown wood.
func _autumn(mesh: Mesh, file: String) -> Mesh:
	var m: Mesh = mesh.duplicate()
	var leaf := Color(0.55, 0.31, 0.12)
	if file.contains("default"):
		leaf = Color(0.60, 0.44, 0.15)
	elif file.contains("fat"):
		leaf = Color(0.44, 0.24, 0.12)
	elif file.contains("tall"):
		leaf = Color(0.66, 0.52, 0.19)
	for i in m.get_surface_count():
		var old: Material = m.surface_get_material(i)
		var nm := old.resource_name.to_lower() if old != null else ""
		if nm.contains("leaf"):
			m.surface_set_material(i, Models.mat(leaf, 1.0))
		else:
			m.surface_set_material(i, Models.mat(Color(0.36, 0.28, 0.21), 1.0))
	return m


const CHUNK := 64.0


func _chunk(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / CHUNK)), int(floor(p.z / CHUNK)))


## MultiMeshes of one mesh, one per chunk of the map (culled when off-screen or far).
func _chunked(mesh: Mesh, xforms: Array, colors: Array, name: String, mat: Material = null, far: float = 0.0, shadow: bool = true) -> void:
	var groups := {}
	for i in xforms.size():
		var k := _chunk(xforms[i].origin)
		if not groups.has(k):
			groups[k] = [[], []]
		groups[k][0].append(xforms[i])
		if not colors.is_empty():
			groups[k][1].append(colors[i])
	for k in groups:
		var mmi := Models.multimesh(mesh, groups[k][0], groups[k][1])
		mmi.name = name
		if mat != null:
			mmi.material_override = mat
		if far > 0.0:
			mmi.visibility_range_end = far
			mmi.visibility_range_end_margin = 10.0
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow and detail > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)


func _vines() -> void:
	var rows: Array = world.data.get("vines", [])
	if rows.is_empty():
		return
	var xfs := []
	var cols := []
	var poles := []
	var autumn := [Color(0.80, 0.55, 0.16), Color(0.70, 0.30, 0.14), Color(0.62, 0.48, 0.20), Color(0.74, 0.62, 0.22)]
	for v in rows:
		var a := Vector2(v[0], v[1])
		var b := Vector2(v[2], v[3])
		var mid := (a + b) * 0.5
		var length := a.distance_to(b)
		var n := maxi(1, int(length / 6.0))
		for i in n:
			var p := a.lerp(b, (i + 0.5) / n)
			var seg := length / n
			var y := h(p.x, p.y)
			var basis := Basis(Vector3.UP, -(b - a).angle()).scaled(Vector3(seg, 0.9, 0.35))
			xfs.append(Transform3D(basis, Vector3(p.x, y + 0.45, p.y)))
			cols.append(autumn[int(_hash(int(p.x * 3), int(p.y * 5)) * 4) % 4])
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	_chunked(bm, xfs, cols, "Vines", Models.vmat(1.0), 140.0, false)


# ---------------------------------------------------------------------------------------------
# Houses: farmhouses, barns, tower-houses, chapels in the country, porticoed houses in the city
# (src/game/arch.gd), merged a chunk at a time into one mesh per material; far away, a plain
# coloured shape in their place. Each sits on the footprint of its obstacle (its box in
# world.gd): in the field nothing stands out of it at a fighter's height; beyond the field, where
# nobody walks, the houses get their outside stairs and deeper porticoes, haystacks and carts.

var _near := {}
var _far := {}


func _house_kinds() -> Array:
	var out := []
	var houses: Array = world.data.get("houses", [])
	var city_x := INF
	var wl: Dictionary = world.data.get("walls", {})
	for g in wl.get("gates", []):
		city_x = minf(city_x, float(g["x"]) + 6.0)
	var hilly := world.id == "campo"
	# The chapels: the house nearest each village's or town's point.
	var church := {}
	for pl in world.data.get("places", []):
		if pl["kind"] not in ["village", "town"]:
			continue
		var best := -1
		var bd := 28.0
		for i in houses.size():
			var d := Vector2(houses[i][0], houses[i][1]).distance_to(Vector2(pl["x"], pl["z"]))
			if d < bd and float(houses[i][0]) < city_x:
				bd = d
				best = i
		if best >= 0:
			church[best] = true
	for i in houses.size():
		var hs: Array = houses[i]
		var x: float = hs[0]
		var z: float = hs[1]
		var k := _hash(int(x * 10.0), int(z * 10.0))
		var k2 := _hash(int(z * 7.0) + 11, int(x * 3.0) - 5)
		var style := "plaster"
		if hilly:
			style = "stone" if k2 < 0.36 else ("brick" if k2 < 0.64 else "plaster")
		else:
			style = "brick" if k2 < 0.45 else "plaster"
		var kind := "casa"
		var storeys := int(hs[5])
		if x > city_x:
			kind = "citta"
		elif church.has(i):
			kind = "chiesa"
		elif k < 0.13 and minf(hs[3], hs[4]) > 1.45:
			kind = "torre"
		elif k < 0.42 and hs[3] > 1.8:
			kind = "fienile"
		out.append({"kind": kind, "style": style, "storeys": storeys, "tint": int(k2 * 97.0) % 5, "seed": int(k * 1000.0)})
	return out


func _houses() -> void:
	var houses: Array = world.data.get("houses", [])
	if houses.is_empty():
		return
	var t0 := Time.get_ticks_msec()
	var kinds := _house_kinds()
	for i in houses.size():
		var hs: Array = houses[i]
		var x: float = hs[0]
		var z: float = hs[1]
		var rot: float = hs[2]
		var hw: float = hs[3]
		var hd: float = hs[4]
		var kd: Dictionary = kinds[i]
		var open := not world.inside(Vector2(x, z), -4.0)
		# Prefabs come in sizes 1.2 m apart, stretched to the footprint (by 15 % at most).
		var w := maxf(3.6, snappedf(hw * 2.0, 1.2))
		var d := maxf(2.4, snappedf(hd * 2.0, 1.2))
		var y := minf(minf(h(x - hw, z - hd), h(x + hw, z + hd)), minf(h(x + hw, z - hd), h(x - hw, z + hd)))
		var basis := Basis(Vector3.UP, -rot) * Basis.from_scale(Vector3(hw * 2.0 / w, 1.0, hd * 2.0 / d))
		var at := Vector3(x, y, z)
		var near := Arch.house(kd["kind"], w, d, kd["storeys"], kd["style"], kd["tint"], kd["seed"], open)
		_merge(_near, at, near, basis)
		_merge(_far, at, Arch.far_house(kd["kind"], kd["storeys"], kd["style"], kd["tint"]), Basis(Vector3.UP, -rot) * Basis.from_scale(Vector3(hw * 2.0, 1.0, hd * 2.0)))
		if open and kd["kind"] in ["casa", "fienile"] and int(kd["seed"]) % 5 < 3:
			_merge(_near, Vector3(x, h(x, z), z), Arch.yard(w, d, int(kd["seed"]) % 4), Basis(Vector3.UP, -rot))
	_flush_chunks()
	print("houses: %d in %d ms" % [houses.size(), Time.get_ticks_msec() - t0])


## Adds a mesh (one surface per material, named) to the chunk holding at.
func _merge(into: Dictionary, at: Vector3, mesh: ArrayMesh, basis: Basis) -> void:
	var ck := _chunk(at)
	if not into.has(ck):
		into[ck] = {}
	var origin := Vector3((ck.x + 0.5) * CHUNK, 0.0, (ck.y + 0.5) * CHUNK)
	var xf := Transform3D(basis, at - origin)
	for si in mesh.get_surface_count():
		var m := mesh.surface_get_name(si)
		if not into[ck].has(m):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			into[ck][m] = st
		into[ck][m].append_from(mesh, si, xf)


func _flush_chunks() -> void:
	var near_end: float = [95.0, 140.0, 260.0][detail]
	for pair in [[_near, true], [_far, false]]:
		var chunks: Dictionary = pair[0]
		for ck in chunks:
			var am := ArrayMesh.new()
			for m in Arch.MATS:
				if not chunks[ck].has(m):
					continue
				chunks[ck][m].commit(am)
				am.surface_set_material(am.get_surface_count() - 1, Arch.material(m))
			var mi := MeshInstance3D.new()
			mi.name = "Houses" if pair[1] else "HousesFar"
			mi.mesh = am
			mi.position = Vector3((ck.x + 0.5) * CHUNK, 0.0, (ck.y + 0.5) * CHUNK)
			if pair[1]:
				mi.visibility_range_end = near_end
				mi.visibility_range_end_margin = 8.0
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if detail > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				mi.visibility_range_begin = near_end
				mi.visibility_range_begin_margin = 8.0
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
		chunks.clear()


func _castles() -> void:
	for c in world.data.get("castles", []):
		var x: float = c["x"]
		var z: float = c["z"]
		var y := h(x, z)
		var mi := MeshInstance3D.new()
		mi.name = "Castle"
		var top := 20.0
		if world.inside(Vector2(x, z), -2.0):
			# In the field: the rocca on its obstacle, its foot at the lowest corner.
			var lo := minf(minf(h(x - 2.6, z - 2.6), h(x + 2.6, z + 2.6)), minf(h(x + 2.6, z - 2.6), h(x - 2.6, z + 2.6)))
			mi.mesh = Forts.rocca()
			mi.position = Vector3(x, lo - 0.2, z)
			top = lo + 18.4
		else:
			var gr := func(px: float, pz: float) -> float: return h(x + px, z + pz) - y
			mi.mesh = Forts.castello(13.0, gr, c["kind"] == "abbey")
			mi.position = Vector3(x, y, z)
			top = y + 15.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if detail > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		if c["kind"] != "abbey":
			var flag := Models.banner(Defs.BOLOGNA, 4.0, Vector2(1.5, 1.8))
			flag.position = Vector3(x, top, z + (0.3 if world.inside(Vector2(x, z), -2.0) else 0.0))
			root.add_child(flag)
	for t in world.data.get("towers", []):
		var hgt := 46.0 if float(t["h"]) > 60 else 24.0
		var tw := MeshInstance3D.new()
		tw.name = "Tower"
		tw.mesh = Forts.city_tower(4.0 if hgt > 30 else 3.6, hgt)
		tw.position = Vector3(t["x"], h(t["x"], t["z"]) - 0.5, t["z"])
		if hgt < 30:
			tw.rotation = Vector3(0.0, 0.0, deg_to_rad(4.0))
		root.add_child(tw)


func _walls() -> void:
	var wl: Dictionary = world.data.get("walls", {})
	if wl.is_empty():
		return
	# 1325: the third circle was a palisade and ditch (brick walls begun in 1327): sharpened
	# stakes, two rails on the city side, wooden watch-towers beyond the field; the gates drawn as
	# brick gate-towers.
	var segs := world.segs
	var xfs := []
	var cols := []
	var k := Arch.Kit.new()
	for i in range(0, segs.size(), 5):
		var a := Vector2(segs[i], segs[i + 1])
		var b := Vector2(segs[i + 2], segs[i + 3])
		var n := int(a.distance_to(b) / 0.42)
		var dir := (b - a).normalized()
		var inward := Vector2(-dir.y, dir.x)
		if inward.x < 0.0:
			inward = -inward
		for kk in n + 1:
			var p := a.lerp(b, float(kk) / maxi(1, n))
			var tall := 3.4 + _hash(kk, i) * 0.9
			var lean := Basis(Vector3(dir.x, 0, dir.y), (_hash(i, kk * 3) - 0.5) * 0.08)
			xfs.append(Transform3D(lean * Basis(Vector3.UP, _hash(kk, i + 7) * TAU) * Basis.from_scale(Vector3(0.38, tall, 0.38)), Vector3(p.x, h(p.x, p.y) - 0.4, p.y)))
			cols.append(Color(1, 1, 1).darkened(_hash(i, kk) * 0.25))
		# The rails, a metre in from the stakes, in lengths of four metres.
		var L := a.distance_to(b)
		var m := int(ceil(L / 4.0))
		for j in m:
			var p0 := a.lerp(b, float(j) / m) + inward * 0.3
			var p1 := a.lerp(b, float(j + 1) / m) + inward * 0.3
			var mid := (p0 + p1) * 0.5
			for ry: float in [1.1, 2.6]:
				var y0 := h(p0.x, p0.y) + ry
				var y1 := h(p1.x, p1.y) + ry
				var xf := Transform3D(Basis(Vector3.UP, -dir.angle()) * Basis(Vector3.BACK, atan2(y1 - y0, p0.distance_to(p1))), Vector3(mid.x, (y0 + y1) * 0.5, mid.y))
				k.box("wood", xf, Vector3(p0.distance_to(p1) + 0.1, 0.16, 0.12), Color(0.85, 0.8, 0.75), 63, Arch.DARK_WOOD)
	var mmi := Models.multimesh(Forts.stake(), xfs, cols)
	mmi.name = "Palisade"
	root.add_child(mmi)
	var rails := MeshInstance3D.new()
	rails.name = "Palisade"
	rails.mesh = k.commit()
	root.add_child(rails)
	# Watch-towers along the line, beyond the field.
	var line: Array = wl.get("line", [])
	var bt := Forts.bertesca()
	for j in line.size() - 1:
		var a := Vector2(line[j][0], line[j][1])
		var b := Vector2(line[j + 1][0], line[j + 1][1])
		var L := a.distance_to(b)
		var t := 10.0
		while t < L - 10.0:
			var p := a.lerp(b, t / L) + Vector2(2.6, 0)
			if not world.inside(p, -3.0):
				var tw := MeshInstance3D.new()
				tw.mesh = bt
				tw.position = Vector3(p.x, h(p.x, p.y) - 0.3, p.y)
				tw.rotation.y = -(b - a).angle()
				root.add_child(tw)
			t += 24.0
	var gap: float = float(wl.get("gap", 3.2))
	for g in wl.get("gates", []):
		var main: bool = g["name"] == "Porta San Felice"
		var hg := 10.0 if main else 8.0
		var gn := MeshInstance3D.new()
		gn.name = "Gate"
		gn.mesh = Forts.gate(gap, hg, main)
		var gx: float = g["x"]
		var gz: float = g["z"]
		var lo := minf(h(gx, gz - gap - 3.2), h(gx, gz + gap + 3.2))
		gn.position = Vector3(gx, lo - 0.2, gz)
		root.add_child(gn)
		var flag := Models.banner(Defs.BOLOGNA, 4.0, Vector2(1.4, 1.7))
		flag.position = Vector3(gx, lo + hg + (4.0 if main else 1.2), gz + (0.0 if main else gap + 1.6))
		root.add_child(flag)


# ---------------------------------------------------------------------------------------------
# Camps, wells and goals

func _camps() -> void:
	var tents := []
	var tent_cols := []
	for t in 2:
		var g: Dictionary = world.goals[t]
		var p: Vector2 = g["pos"]
		var r: float = g["r"]
		# The goal: a ring on the ground in the commune's colour and its standard.
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r - 0.35
		tm.outer_radius = r
		tm.rings = 40
		tm.ring_segments = 3
		ring.mesh = tm
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Defs.TEAM_UI[t]
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = rm
		ring.scale = Vector3(1, 0.4, 1)
		ring.position = Vector3(p.x, h(p.x, p.y) + 0.25, p.y)
		ring.name = "Goal%d" % t
		root.add_child(ring)
		var fp := p + Vector2(r + 1.5, 0).rotated(0.8 + t * PI)
		var flag := Models.banner(t, 5.0, Vector2(1.5, 1.9))
		flag.position = Vector3(fp.x, h(fp.x, fp.y) - 0.1, fp.y)
		root.add_child(flag)
		# Tents around the camp (where the side comes back from a fall).
		var camp := p
		if not world.spawns[t].is_empty():
			camp = Vector2.ZERO
			for sp in world.spawns[t]:
				camp += sp
			camp /= world.spawns[t].size()
		for k in 5:
			var a := k * 1.3 + t * 0.7
			var q := camp + Vector2(cos(a), sin(a)) * (13.0 + k % 2 * 3.0)
			if not world.clear(q, 2.0):
				continue
			tents.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(3.0, 2.4, 3.6)), Vector3(q.x, h(q.x, q.y) + 1.1, q.y)))
			tent_cols.append((Defs.TEAM_MAIN[t] if k % 2 == 0 else Defs.TEAM_SECOND[t].lightened(0.25)).darkened(0.1))
	if not tents.is_empty():
		var pm := PrismMesh.new()
		pm.size = Vector3.ONE
		var mmi := Models.multimesh(pm, tents, tent_cols)
		mmi.material_override = Models.vmat(0.9)
		mmi.name = "Tents"
		root.add_child(mmi)
	for key in ["pozzo_campo", "pozzo_bologna", "pozzo_san_felice"]:
		if world.points.has(key):
			var wp: Vector2 = world.points[key]
			var wn := MeshInstance3D.new()
			wn.mesh = Forts.well()
			wn.position = Vector3(wp.x, h(wp.x, wp.y) - 0.15, wp.y)
			wn.name = "Well_" + key
			wn.rotation.y = 0.4
			root.add_child(wn)


func _labels() -> void:
	var seen := {}
	for pl in world.data.get("places", []):
		if pl["kind"] not in ["village", "town"]:
			continue
		if not world.inside(Vector2(pl["x"], pl["z"]), -60.0):
			continue
		_label(pl["name"], Vector2(pl["x"], pl["z"]), 9.0, seen)
	for c in world.data.get("castles", []):
		_label(c["name"], Vector2(c["x"], c["z"]), 20.0, seen)
	for lb in world.data.get("labels", []):
		_label(lb["t"], Vector2(lb["x"], lb["z"]), 6.0, seen)


func _label(text: String, p: Vector2, up: float, seen: Dictionary) -> void:
	if seen.has(text):
		return
	seen[text] = true
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 48
	l.pixel_size = 0.03
	l.visibility_range_begin = 30.0
	l.outline_size = 0
	l.shaded = false
	l.modulate = Color(0.25, 0.14, 0.06, 0.85)
	l.outline_modulate = Color(0.2, 0.12, 0.05, 0.8)
	l.position = Vector3(p.x, h(p.x, p.y) + up, p.y)
	l.no_depth_test = false
	l.fixed_size = false
	l.visibility_range_end = 160.0
	root.add_child(l)
