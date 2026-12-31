extends RefCounted
# Architecture, materials and model helpers for BLACK WATER.
# Geometry is generated in code; PBR materials come from assets/textures,
# furniture and props from the Poly Haven glTF models in assets/models.

static var cache := {}
static var model_cache := {}
static var pbr_cache := {}

# ---------------------------------------------------------------- materials

# Brick / tile texture with mortar lines and per-block variation.
static func surface(color: Color, bw: int = 24, bh: int = 12, rough := 0.9) -> StandardMaterial3D:
	var key := [color, bw, bh, rough]
	if cache.has(key):
		return cache[key]
	var size := 256
	var img := Image.create(size, size, true, Image.FORMAT_RGB8)
	var rngen := RandomNumberGenerator.new()
	rngen.seed = hash(key)
	var tones := {}
	var rows_scale := size / 128.0
	var bw_s: int = maxi(1, int(bw * rows_scale))
	var bh_s: int = maxi(1, int(bh * rows_scale))
	for y in size:
		var row := y / bh_s
		for x in size:
			var sx: int = (x + (row % 2) * bw_s / 2) % size
			var id := Vector2i(sx / bw_s, row)
			if not tones.has(id):
				tones[id] = rngen.randf_range(-0.16, 0.1)
			# fine organic grain instead of per-pixel noise
			var t: float = tones[id] + sin(float(x) * 0.61 + float(y) * 0.17) * 0.02 + rngen.randf_range(-0.012, 0.012)
			if sx % bw_s < 3 or y % bh_s < 3:
				t = -0.36 + rngen.randf_range(-0.03, 0.03)
			img.set_pixel(x, y, color.lightened(t) if t > 0 else color.darkened(-t))
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.7
	mat.roughness = rough
	mat.normal_enabled = true
	var nimg := Image.create(size, size, true, Image.FORMAT_RGB8)
	# cheap mortar-groove normal map derived from the same pattern
	for y in size:
		var row2 := y / bh_s
		for x in size:
			var sx2: int = (x + (row2 % 2) * bw_s / 2) % size
			var groove := 1.0 if (sx2 % bw_s < 3 or y % bh_s < 3) else 0.0
			var h := 1.0 - groove
			var hv := 128 + int(h * 40.0 - 20.0)
			nimg.set_pixel(x, y, Color(0.5, hv / 255.0, 0.5))
	nimg.generate_mipmaps()
	mat.normal_texture = ImageTexture.create_from_image(nimg)
	mat.normal_scale = 0.7
	cache[key] = mat
	return mat

# Dried mud: the cracked floor of an emptied pool. A Voronoi cell pattern drawn
# once into a small texture, with dark fissures between the plates.
static func cracked_mud() -> StandardMaterial3D:
	if cache.has("cracked_mud"):
		return cache["cracked_mud"]
	var size := 256
	var img := Image.create(size, size, true, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var pts: Array = []
	for i in 46:
		pts.append(Vector2(rng.randf() * size, rng.randf() * size))
	var base := Color(0.23, 0.19, 0.145)
	var tone := {}
	for y in size:
		for x in size:
			var p := Vector2(x, y)
			var d1 := 1e9
			var d2 := 1e9
			var best := 0
			for i in pts.size():
				var d: float = p.distance_to(pts[i])
				# wrap so the texture tiles
				var dx: float = absf(p.x - pts[i].x)
				var dy: float = absf(p.y - pts[i].y)
				dx = minf(dx, size - dx)
				dy = minf(dy, size - dy)
				d = sqrt(dx * dx + dy * dy)
				if d < d1:
					d2 = d1
					d1 = d
					best = i
				elif d < d2:
					d2 = d
			var edge: float = d2 - d1
			if not tone.has(best):
				tone[best] = rng.randf_range(-0.07, 0.08)
			var c: Color = base.lightened(tone[best]) if tone[best] > 0.0 else base.darkened(-tone[best])
			if edge < 3.2:
				c = c.darkened(0.62)
			elif edge < 7.0:
				c = c.darkened(0.18)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.55
	mat.roughness = 0.96
	cache["cracked_mud"] = mat
	return mat

# PBR material from a Poly Haven texture set in assets/textures/<name>/.
static func pbr(tex: String, tint := Color.WHITE, scale := 0.4, normal_scale := 2.0) -> StandardMaterial3D:
	var key := [tex, tint, scale, normal_scale]
	if pbr_cache.has(key):
		return pbr_cache[key]
	var base := "res://assets/textures/%s/" % tex
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(base + "albedo.jpg"):
		m.albedo_texture = load(base + "albedo.jpg")
	if ResourceLoader.exists(base + "normal.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(base + "normal.jpg")
		m.normal_scale = normal_scale
	if ResourceLoader.exists(base + "roughness.jpg"):
		m.roughness_texture = load(base + "roughness.jpg")
	if ResourceLoader.exists(base + "ao.jpg"):
		m.ao_enabled = true
		m.ao_texture = load(base + "ao.jpg")
		m.ao_light_affect = 0.35
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	if ResourceLoader.exists(base + "height.jpg"):
		pass
	pbr_cache[key] = m
	return m

static func flat(color: Color, glow := false) -> StandardMaterial3D:
	var key := ["flat", color, glow]
	if cache.has(key):
		return cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if glow:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 1.6
	cache[key] = m
	return m

# A woven Persian-style carpet: crimson field, indigo border, repeating medallions.
# Glazed Persian tilework (star-and-cross girih in lapis, turquoise, cream and
# gold) drawn procedurally in world space so any mesh can wear it.
static func tilework(scale := 1.35, glow := 0.05) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform float scale = 1.35;
uniform float glow = 0.05;
varying vec3 wp;
varying vec3 wn;
float star8(vec2 p) {
	float d = 0.0;
	for (int i = 0; i < 4; i++) {
		float a = float(i) * 0.785398;
		d = max(d, abs(dot(p, vec2(cos(a), sin(a)))));
	}
	return d;
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 uv = abs(wn.y) > 0.6 ? wp.xz : (abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy);
	vec2 g = uv * scale;
	vec2 id = floor(g);
	vec2 cell = fract(g) - 0.5;
	vec2 c2 = (mod(id.x + id.y, 2.0) < 0.5) ? cell : vec2(cell.y, -cell.x);
	float d = star8(c2);
	vec3 lapis = vec3(0.05, 0.11, 0.32);
	vec3 turq = vec3(0.06, 0.36, 0.40);
	vec3 cream = vec3(0.84, 0.80, 0.66);
	vec3 gold = vec3(0.80, 0.60, 0.22);
	float inner = smoothstep(0.26, 0.22, d);
	vec3 col = mix(lapis, turq, inner * 0.8);
	col = mix(col, cream, max(smoothstep(0.04, 0.0, abs(d - 0.25)), smoothstep(0.035, 0.0, abs(abs(c2.x) + abs(c2.y) - 0.31))) * 0.9);
	col = mix(col, gold, smoothstep(0.05, 0.0, abs(d - 0.11)) * 0.85);
	col = mix(col, vec3(0.26, 0.24, 0.21), smoothstep(0.46, 0.5, max(abs(cell.x), abs(cell.y))) * 0.6);
	ALBEDO = col;
	ROUGHNESS = 0.22;
	METALLIC = 0.12;
	SPECULAR = 0.85;
	EMISSION = col * glow;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("scale", scale)
	mat.set_shader_parameter("glow", glow)
	return mat

# Burnished gold for the dome and its finial: warm enough to read at night.
static func gold(glow := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.90, 0.66, 0.24)
	m.metallic = 0.85
	m.roughness = 0.28
	m.metallic_specular = 0.9
	m.emission_enabled = true
	m.emission = Color(0.5, 0.33, 0.09)
	m.emission_energy_multiplier = glow
	return m

# Surface of revolution around the Y axis from a (radius, y) profile.
static func revolve(profile: Array, segs := 36) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size() - 1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		for k in segs:
			var t0 := k * TAU / float(segs)
			var t1 := (k + 1) * TAU / float(segs)
			var p00 := Vector3(cos(t0) * a.x, a.y, sin(t0) * a.x)
			var p10 := Vector3(cos(t1) * a.x, a.y, sin(t1) * a.x)
			var p01 := Vector3(cos(t0) * b.x, b.y, sin(t0) * b.x)
			var p11 := Vector3(cos(t1) * b.x, b.y, sin(t1) * b.x)
			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p01)
			st.add_vertex(p10)
			st.add_vertex(p11)
			st.add_vertex(p01)
	st.generate_normals()
	return st.commit()

static func rug() -> StandardMaterial3D:
	if cache.has("rug"):
		return cache["rug"]
	var size := 256
	var img := Image.create(size, size, true, Image.FORMAT_RGB8)
	var field := Color(0.34, 0.05, 0.05)
	var border := Color(0.06, 0.08, 0.18)
	var gold := Color(0.72, 0.55, 0.25)
	var cream := Color(0.78, 0.7, 0.52)
	var dark := Color(0.05, 0.025, 0.025)
	for y in size:
		for x in size:
			var u := float(x) / size
			var v := float(y) / size
			var c := field
			var edge := minf(minf(u, 1.0 - u), minf(v, 1.0 - v))
			if edge < 0.03:
				c = dark
			elif edge < 0.105:
				c = border
				if int(edge * 256.0) % 9 < 3:
					c = gold
			elif edge < 0.125:
				c = cream
			else:
				var gx := fposmod(u * 6.0, 1.0) - 0.5
				var gy := fposmod(v * 4.0, 1.0) - 0.5
				var d := absf(gx) + absf(gy) * 1.25
				if d < 0.10:
					c = gold if d < 0.045 else border
				elif d < 0.12:
					c = cream
				elif d < 0.2 and int(u * 48.0 + v * 48.0) % 5 == 0:
					c = field.darkened(0.3)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.16, 0.16, 0.16)
	m.roughness = 0.96
	cache["rug"] = m
	return m

# ---------------------------------------------------------------- geometry

static func mesh(parent: Node, m: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = m
	node.material_override = mat
	node.position = pos
	parent.add_child(node)
	return node

static func block(parent: Node, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return mesh(parent, m, pos, mat)

static func cylinder(parent: Node, pos: Vector3, top: float, bottom: float, h: float, mat: Material, segs := 18) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = segs
	return mesh(parent, m, pos, mat)

static func ball(parent: Node, pos: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	return mesh(parent, s, pos, mat)

# Pointed Persian arch spanning the given width, standing in a wall plane at z.
static func arch(parent: Node, z: float, width: float, spring: float, rise: float, mat: Material, thick := 0.55) -> void:
	var half := width / 2.0
	for side in [-1.0, 1.0]:
		block(parent, Vector3(side * (half - 0.18), spring / 2, z), Vector3(0.36, spring, thick), mat)
		var last := Vector2(side * (half - 0.18), spring)
		for i in range(1, 9):
			var t := i / 8.0
			var p := Vector2(side * (half - 0.18) * (1.0 - t * t), spring + rise * sin(t * PI / 2))
			var d := p - last
			var piece := block(parent, Vector3((p.x + last.x) / 2, (p.y + last.y) / 2, z), Vector3(d.length() + 0.12, 0.3, thick), mat)
			piece.rotation.z = atan(d.y / d.x) if absf(d.x) > 0.001 else PI / 2
			last = p

static func water() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D waves : hint_normal, repeat_enable;
uniform vec4 deep : source_color = vec4(0.03, 0.14, 0.16, 1.0);
uniform vec4 shallow : source_color = vec4(0.2, 0.35, 0.4, 1.0);
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 a = texture(waves, at.xz * 0.45 + TIME * vec2(0.03, 0.02)).rgb;
	vec3 b = texture(waves, at.xz * 1.1 - TIME * vec2(0.02, 0.045)).rgb;
	NORMAL_MAP = mix(a, b, 0.5);
	NORMAL_MAP_DEPTH = 1.6;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep.rgb, shallow.rgb, rim) + (a.r - 0.5) * 0.12;
	EMISSION = vec3(0.01, 0.035, 0.045) + vec3(0.25, 0.08, 0.05) * pow(max(b.r - 0.55, 0.0) * 2.2, 2.0);
	ROUGHNESS = 0.04;
	METALLIC = 0.4;
	SPECULAR = 0.9;
}"""
	var noise := NoiseTexture2D.new()
	noise.noise = FastNoiseLite.new()
	noise.seamless = true
	noise.as_normal_map = true
	noise.bump_strength = 4.0
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("waves", noise)
	return mat

# The "black water": almost no reflection, faint cold glints drifting under the surface.
static func black_water() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float rip = sin(at.x * 2.6 + TIME * 0.5) * sin(at.z * 2.2 - TIME * 0.4);
	float rip2 = sin((at.x + at.z) * 5.3 - TIME * 0.9);
	float glint = smoothstep(0.55, 1.0, rip * 0.5 + 0.5) * 0.6 + smoothstep(0.8, 1.0, rip2 * 0.5 + 0.5) * 0.4;
	vec3 deep = vec3(0.004, 0.006, 0.011);
	vec3 cold = vec3(0.035, 0.075, 0.14);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = deep + cold * rim * 0.4;
	EMISSION = cold * glint * 0.35 + deep * 0.5;
	ROUGHNESS = 0.06;
	METALLIC = 0.75;
	SPECULAR = 1.0;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

# Yazd-style windcatcher: mud-brick shaft with tall vents.
static func badgir(parent: Node, pos: Vector3, mat: Material, dark: Material) -> void:
	block(parent, pos + Vector3(0, 1.4, 0), Vector3(1.0, 2.8, 1.0), mat)
	for x in [-0.28, 0.0, 0.28]:
		for side in [-0.5, 0.5]:
			block(parent, pos + Vector3(x, 2.15, side), Vector3(0.13, 1.0, 0.04), dark)
			block(parent, pos + Vector3(side, 2.15, x), Vector3(0.04, 1.0, 0.13), dark)
	block(parent, pos + Vector3(0, 2.9, 0), Vector3(1.2, 0.16, 1.2), mat)

# ---------------------------------------------------------------- models

static func model(role: String) -> PackedScene:
	if model_cache.has(role):
		return model_cache[role]
	var path := "res://assets/models/%s/model.gltf" % role
	var sc: PackedScene = null
	if ResourceLoader.exists(path):
		sc = load(path)
	model_cache[role] = sc
	return sc

# Instance a Poly Haven prop. Returns null when the model is missing.
static func prop(parent: Node, role: String, pos: Vector3, yaw := 0.0, scl := 1.0, tint := Color.WHITE) -> Node3D:
	var sc := model(role)
	if sc == null:
		return null
	var n: Node3D = sc.instantiate()
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scl
	parent.add_child(n)
	n.set_meta("prop", role)
	if tint != Color.WHITE:
		_tint(n, tint)
	return n

static func _tint(node: Node, tint: Color) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var m := node.mesh as Mesh
		for i in m.get_surface_count():
			var mat := m.surface_get_material(i)
			if mat is StandardMaterial3D:
				mat = mat.duplicate()
				mat.albedo_color = mat.albedo_color * tint
				node.set_surface_override_material(i, mat)
	for c in node.get_children():
		_tint(c, tint)
