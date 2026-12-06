class_name Models
## Meshes and materials made in code: the arms of the two communes, the well and its bucket,
## the pavises, the banners, the weapons, the houses and towers in Emilian brick, the palisade.
## Everything low-poly and flat-shaded, to sit with the Kenney models (CC0).

const BRICK := Color(0.60, 0.33, 0.25)
const BRICK_DARK := Color(0.46, 0.25, 0.19)
const PLASTER := Color(0.80, 0.71, 0.58)
const ROOF := Color(0.62, 0.31, 0.21)
const WOOD := Color(0.45, 0.30, 0.17)
const WOOD_LIGHT := Color(0.66, 0.50, 0.32)
const FIR := Color(0.74, 0.58, 0.38)
const IRON := Color(0.22, 0.22, 0.24)
const STONE := Color(0.62, 0.60, 0.55)
const ROPE := Color(0.66, 0.56, 0.38)
const WATER := Color(0.22, 0.36, 0.42)

static var _mats := {}
static var _arms := {}


static func mat(c: Color, rough: float = 0.9, unshaded: bool = false) -> StandardMaterial3D:
	var key := "%s/%.2f/%s" % [c.to_html(), rough, unshaded]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = 0.0
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[key] = m
	return m


## A material that takes its colour from the vertices or the MultiMesh instances.
static func vmat(rough: float = 0.9) -> StandardMaterial3D:
	var key := "vcol/%.2f" % rough
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	_mats[key] = m
	return m


# ---------------------------------------------------------------------------------------------
# The arms: Bologna, a red cross on white (attested from the 1259 statutes); Modena, a blue cross
# on gold (the nearest evidence: the 1327 statutes). See docs/HISTORY.md.

static func arms_image(team: int, w: int = 64, h: int = 80, border: bool = true) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var field: Color = Color(0.95, 0.94, 0.90) if team == Defs.BOLOGNA else Color(0.96, 0.76, 0.14)
	var cross: Color = Color(0.78, 0.10, 0.10) if team == Defs.BOLOGNA else Color(0.12, 0.25, 0.62)
	img.fill(field)
	var cw := int(w * 0.2)
	var cy := int(h * 0.42)
	for y in h:
		for x in w:
			if absi(x - w / 2) <= cw / 2 or absi(y - cy) <= cw / 2:
				img.set_pixel(x, y, cross)
	if border:
		var b := Color(0.25, 0.17, 0.10)
		for y in h:
			for x in w:
				if x < 2 or y < 2 or x >= w - 2 or y >= h - 2:
					img.set_pixel(x, y, b)
	return img


static func arms_tex(team: int) -> ImageTexture:
	if not _arms.has(team):
		_arms[team] = ImageTexture.create_from_image(arms_image(team))
	return _arms[team]


static func arms_mat(team: int) -> StandardMaterial3D:
	var key := "arms%d" % team
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = arms_tex(team)
	m.roughness = 0.8
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mats[key] = m
	return m


## A cloth material that waves (banners): vertex displacement along the cloth's width.
static func cloth_mat(team: int) -> ShaderMaterial:
	var key := "cloth%d" % team
	if _mats.has(key):
		return _mats[key]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float phase = 0.0;
void vertex() {
	float k = UV.x;
	VERTEX.z += sin(TIME * 3.0 + UV.x * 6.0 + phase) * 0.12 * k;
	VERTEX.y -= k * k * 0.08;
}
void fragment() {
	ALBEDO = texture(tex, UV).rgb;
	ROUGHNESS = 0.9;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", arms_tex(team))
	_mats[key] = m
	return m


# ---------------------------------------------------------------------------------------------
# Small builders

static func box(size: Vector3, c: Color, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(c)
	mi.position = pos
	mi.rotation = rot
	return mi


static func cyl(r_top: float, r_bot: float, hgt: float, c: Color, pos: Vector3 = Vector3.ZERO, segs: int = 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = hgt
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat(c)
	mi.position = pos
	return mi


static func ring(r: float, thick: float, c: Color, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r - thick
	tm.outer_radius = r
	tm.rings = 12
	tm.ring_segments = 4
	mi.mesh = tm
	mi.material_override = mat(c, 0.5)
	mi.position = pos
	return mi


# ---------------------------------------------------------------------------------------------
# The bucket: wood (fir, per the 1630 notes to the poem) with three iron hoops and an iron handle.

static func bucket(scale: float = 1.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Bucket"
	var body := cyl(0.24, 0.19, 0.38, FIR, Vector3(0, 0.19, 0), 10)
	n.add_child(body)
	# Staves: darker lines.
	for k in 5:
		var a := k * TAU / 5.0
		n.add_child(box(Vector3(0.02, 0.37, 0.02), WOOD, Vector3(cos(a) * 0.215, 0.19, sin(a) * 0.215)))
	for y in [0.05, 0.19, 0.33]:
		var r := lerpf(0.195, 0.245, y / 0.38)
		n.add_child(ring(r + 0.012, 0.025, IRON, Vector3(0, y, 0)))
	var handle := ring(0.25, 0.022, IRON, Vector3(0, 0.38, 0))
	handle.rotation = Vector3(PI * 0.5, 0, 0)
	n.add_child(handle)
	var water := cyl(0.225, 0.225, 0.01, WATER, Vector3(0, 0.33, 0), 10)
	n.add_child(water)
	n.scale = Vector3.ONE * scale
	return bake(n)


## The well: a brick curb, two posts, a beam with its rope, a little tiled roof.
static func well() -> Node3D:
	var n := Node3D.new()
	n.name = "Well"
	n.add_child(cyl(1.05, 1.15, 0.9, BRICK, Vector3(0, 0.45, 0), 12))
	n.add_child(cyl(1.12, 1.12, 0.12, STONE, Vector3(0, 0.96, 0), 12))
	var inner := cyl(0.8, 0.8, 0.05, Color(0.05, 0.07, 0.08), Vector3(0, 1.0, 0), 12)
	n.add_child(inner)
	for s in [-1, 1]:
		n.add_child(box(Vector3(0.16, 2.2, 0.16), WOOD, Vector3(s * 0.95, 1.1, 0)))
	n.add_child(box(Vector3(2.2, 0.14, 0.14), WOOD, Vector3(0, 2.15, 0)))
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(2.6, 0.6, 1.3)
	roof.mesh = pm
	roof.material_override = mat(ROOF)
	roof.position = Vector3(0, 2.55, 0)
	n.add_child(roof)
	var rope := cyl(0.02, 0.02, 1.0, ROPE, Vector3(0, 1.62, 0), 4)
	rope.name = "Rope"
	n.add_child(rope)
	return bake(n)


# ---------------------------------------------------------------------------------------------
# Arms and armour

## The pavese: a tall wooden shield painted with the commune's arms.
static func pavese(team: int) -> Node3D:
	var n := Node3D.new()
	var back := box(Vector3(0.7, 1.15, 0.06), WOOD)
	n.add_child(back)
	var face := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.64, 1.08)
	face.mesh = q
	face.material_override = arms_mat(team)
	face.position = Vector3(0, 0, 0.035)
	n.add_child(face)
	n.add_child(box(Vector3(0.08, 1.1, 0.05), WOOD_LIGHT, Vector3(0, 0, 0.04)))
	return bake(n)


static func spear(length: float = 2.6) -> Node3D:
	var n := Node3D.new()
	n.add_child(cyl(0.025, 0.025, length, WOOD_LIGHT, Vector3(0, length * 0.5, 0), 5))
	var tip := cyl(0.0, 0.05, 0.25, IRON, Vector3(0, length + 0.12, 0), 4)
	n.add_child(tip)
	return bake(n)


static func sword() -> Node3D:
	var n := Node3D.new()
	n.add_child(box(Vector3(0.05, 0.75, 0.015), Color(0.75, 0.76, 0.78), Vector3(0, 0.5, 0)))
	n.add_child(box(Vector3(0.22, 0.04, 0.04), IRON, Vector3(0, 0.12, 0)))
	n.add_child(box(Vector3(0.04, 0.14, 0.04), WOOD, Vector3(0, 0.04, 0)))
	return bake(n)


static func crossbow() -> Node3D:
	var n := Node3D.new()
	n.add_child(box(Vector3(0.07, 0.07, 0.75), WOOD, Vector3(0, 0, 0.2)))
	n.add_child(box(Vector3(0.75, 0.04, 0.05), WOOD_LIGHT, Vector3(0, 0.02, 0.52)))
	n.add_child(box(Vector3(0.72, 0.01, 0.01), Color(0.85, 0.82, 0.7), Vector3(0, 0.03, 0.42)))
	return bake(n)


static func lance(team: int) -> Node3D:
	var n := Node3D.new()
	n.add_child(cyl(0.03, 0.045, 3.6, WOOD_LIGHT, Vector3(0, 1.8, 0), 5))
	n.add_child(cyl(0.0, 0.05, 0.3, IRON, Vector3(0, 3.75, 0), 4))
	var pennon := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.3)
	pennon.mesh = q
	pennon.material_override = cloth_mat(team)
	pennon.position = Vector3(0.0, 3.3, 0.25)
	pennon.rotation = Vector3(0, PI * 0.5, 0)
	n.add_child(pennon)
	return bake(n)


## The banner-bearer's standard: a pole and a waving gonfalone with the arms.
static func banner(team: int, h: float = 3.2, cloth: Vector2 = Vector2(0.9, 1.15)) -> Node3D:
	var n := Node3D.new()
	n.add_child(cyl(0.03, 0.035, h, WOOD, Vector3(0, h * 0.5, 0), 5))
	n.add_child(box(Vector3(cloth.x + 0.1, 0.04, 0.04), WOOD, Vector3(cloth.x * 0.5, h - 0.05, 0)))
	n.add_child(cyl(0.0, 0.06, 0.18, Color(0.8, 0.65, 0.2), Vector3(0, h + 0.09, 0), 6))
	var c := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = cloth
	pm.subdivide_width = 6
	pm.subdivide_depth = 1
	pm.orientation = PlaneMesh.FACE_Z
	c.mesh = pm
	c.material_override = cloth_mat(team)
	c.position = Vector3(cloth.x * 0.5 + 0.03, h - 0.08 - cloth.y * 0.5, 0)
	n.add_child(c)
	return bake(n)


## Helmets, in the character rig's units (the head is about 0.36 wide): a kettle hat (cappello
## di ferro) for foot soldiers, a closed helm with a crest for knights, a cloth cap for the standard.
static func kettle_hat(c: Color = Color(0.5, 0.5, 0.52)) -> Node3D:
	var n := Node3D.new()
	n.add_child(cyl(0.29, 0.30, 0.03, c, Vector3(0, -0.02, 0), 12))
	n.add_child(cyl(0.12, 0.205, 0.17, c, Vector3(0, 0.07, 0), 12))
	n.add_child(cyl(0.205, 0.205, 0.06, c.darkened(0.15), Vector3(0, -0.005, 0), 12))
	return bake(n)


static func great_helm(team: int) -> Node3D:
	var n := Node3D.new()
	var steel := Color(0.62, 0.63, 0.66)
	n.add_child(cyl(0.205, 0.215, 0.30, steel, Vector3(0, -0.06, 0), 12))
	n.add_child(cyl(0.12, 0.205, 0.08, steel, Vector3(0, 0.13, 0), 12))
	n.add_child(box(Vector3(0.30, 0.025, 0.05), Color(0.08, 0.08, 0.1), Vector3(0, -0.02, 0.2)))
	n.add_child(box(Vector3(0.03, 0.14, 0.03), steel.darkened(0.2), Vector3(0, -0.11, 0.21)))
	# The crest: a fan in the commune's colours.
	n.add_child(box(Vector3(0.04, 0.12, 0.26), Defs.TEAM_SECOND[team], Vector3(0, 0.22, 0)))
	n.add_child(box(Vector3(0.045, 0.05, 0.2), Defs.TEAM_MAIN[team], Vector3(0, 0.29, 0)))
	return bake(n)


static func cap(c: Color) -> Node3D:
	var n := Node3D.new()
	n.add_child(cyl(0.16, 0.215, 0.13, c, Vector3(0, 0.02, 0), 10))
	n.add_child(box(Vector3(0.05, 0.22, 0.02), Color(0.95, 0.92, 0.85), Vector3(0.12, 0.16, -0.05), Vector3(0.0, 0.0, -0.4)))
	return bake(n)


## A cloth surcoat over the torso, the commune's colours.
static func surcoat(team: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.40, 0.30, 0.27)
	mi.mesh = bm
	mi.material_override = arms_mat(team)
	return mi


# ---------------------------------------------------------------------------------------------
# Buildings

## A brick house with a tiled roof (one or more storeys), its footprint hw x hd (half sizes).
static func house(hw: float, hd: float, storeys: int, rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	var hgt := 2.6 * storeys
	var wall: Color = BRICK if rng.randf() < 0.6 else PLASTER
	wall = wall.darkened(rng.randf() * 0.12)
	n.add_child(box(Vector3(hw * 2, hgt, hd * 2), wall, Vector3(0, hgt * 0.5 - 0.3, 0)))
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(hw * 2 + 0.4, 1.3, hd * 2 + 0.4)
	roof.mesh = pm
	roof.material_override = mat(ROOF.darkened(rng.randf() * 0.15))
	roof.position = Vector3(0, hgt + 0.35, 0)
	n.add_child(roof)
	n.add_child(box(Vector3(0.7, 1.3, 0.05), WOOD, Vector3(0, 0.35, hd + 0.01)))
	return n


## A square tower in brick with a crenellated top (castles, city towers, gates).
static func tower(w: float, hgt: float, c: Color = BRICK, merlons: bool = true) -> Node3D:
	var n := Node3D.new()
	n.add_child(box(Vector3(w, hgt, w), c, Vector3(0, hgt * 0.5, 0)))
	n.add_child(box(Vector3(w + 0.3, 0.3, w + 0.3), c.darkened(0.15), Vector3(0, hgt, 0)))
	if merlons:
		var k := int(w / 0.7)
		for i in k:
			var t := -w * 0.5 + (i + 0.5) * w / k
			for s in [-1, 1]:
				n.add_child(box(Vector3(0.35, 0.5, 0.35), c, Vector3(t, hgt + 0.4, s * w * 0.5)))
				n.add_child(box(Vector3(0.35, 0.5, 0.35), c, Vector3(s * w * 0.5, hgt + 0.4, t)))
	for y in range(2, int(hgt) - 1, 4):
		n.add_child(box(Vector3(0.3, 0.6, 0.05), Color(0.1, 0.08, 0.06), Vector3(0, y, w * 0.5 + 0.01)))
	return bake(n)


## A gate: two towers and an arch with a wooden door ajar.
static func gate(gap: float, hgt: float = 9.0) -> Node3D:
	var n := Node3D.new()
	for s in [-1, 1]:
		var t := tower(3.6, hgt)
		t.position = Vector3(0, 0, s * (gap + 1.6))
		n.add_child(t)
	n.add_child(box(Vector3(3.2, 3.0, gap * 2 + 0.2), BRICK, Vector3(0, hgt - 1.5, 0)))
	n.add_child(box(Vector3(0.2, 3.6, gap * 0.9), WOOD, Vector3(1.2, 1.8, gap * 0.55), Vector3(0, 0.9, 0)))
	return bake(n)


## A castle keep on a hill: a tower and a ring of low walls (Zappolino, Oliveto, Monteveglio).
static func castle(kind: String) -> Node3D:
	var n := Node3D.new()
	var keep := tower(5.0 if kind != "abbey" else 4.0, 13.0 if kind != "abbey" else 16.0, BRICK if kind != "abbey" else STONE)
	n.add_child(keep)
	if kind == "abbey":
		var church := box(Vector3(10, 6, 5), STONE, Vector3(7, 3, 0))
		n.add_child(church)
		var roof := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(10.4, 2.2, 5.6)
		roof.mesh = pm
		roof.material_override = mat(ROOF)
		roof.position = Vector3(7, 7.1, 0)
		n.add_child(roof)
	var r := 10.0
	for k in 10:
		if k == 3:
			continue
		var a := k * TAU / 10.0
		var w := box(Vector3(6.3, 3.2, 0.9), BRICK_DARK, Vector3(cos(a) * r, 1.4, sin(a) * r), Vector3(0, -a + PI * 0.5, 0))
		n.add_child(w)
	return bake(n)


# ---------------------------------------------------------------------------------------------
# Batching

## Merges a model's parts into one mesh, a surface per material (fewer draw calls). Parts with a
## shader material (waving cloth) stay as they are, children of the result.
static func bake(n: Node3D) -> Node3D:
	var groups := {}
	var keep := []
	_collect(n, Transform3D.IDENTITY, groups, keep)
	var out := MeshInstance3D.new()
	if n.name != "":
		out.name = n.name
	var am := ArrayMesh.new()
	var mats := []
	for key in groups:
		var st: SurfaceTool = groups[key][0]
		st.commit(am)
		mats.append(groups[key][1])
	for i in mats.size():
		am.surface_set_material(i, mats[i])
	out.mesh = am
	out.transform = n.transform
	for k in keep:
		var mi: MeshInstance3D = k[0]
		mi.get_parent().remove_child(mi)
		mi.transform = k[1]
		out.add_child(mi)
	n.free()
	return out


static func _collect(n: Node, xf: Transform3D, groups: Dictionary, keep: Array) -> void:
	for c in n.get_children():
		if not c is Node3D:
			continue
		var cx: Transform3D = xf * c.transform
		if c is MeshInstance3D and c.mesh != null:
			if c.material_override is ShaderMaterial:
				keep.append([c, cx])
				continue
			for si in c.mesh.get_surface_count():
				var m: Material = c.material_override if c.material_override != null else c.mesh.surface_get_material(si)
				var key := m.get_instance_id() if m != null else 0
				if not groups.has(key):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					groups[key] = [st, m]
				groups[key][0].append_from(c.mesh, si, cx)
		_collect(c, cx, groups, keep)


# Many copies of one mesh in a MultiMesh, with per-instance colours.

static func multimesh(mesh: Mesh, xforms: Array, colors: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	return mmi


## The first mesh in a scene (for MultiMeshes of imported trees).
static func first_mesh(scene: PackedScene) -> Mesh:
	var inst := scene.instantiate()
	var found: Mesh = null
	var stack := [inst]
	while not stack.is_empty() and found == null:
		var nd: Node = stack.pop_back()
		if nd is MeshInstance3D and nd.mesh != null:
			found = nd.mesh
		for c in nd.get_children():
			stack.append(c)
	inst.free()
	return found
