extends Node3D
## One static mesh for the whole farm. Tiles use a generated 16 px palette atlas.
enum Tile { GRASS, LAWN, DIRT, SIDE, SOIL, PATH, LEAF, LIGHT_LEAF,
	BARK, PLANK, DARK, STONE, LIGHT, SLATE, TILE, WOOL,
	RED, YELLOW, PETAL, WATER, SAND, MOSS, SKY, CLOUD }

const COLORS := [
	"88ca42", "9bd749", "986036", "936140", "87462b", "dba05d", "409236", "73be33",
	"875233", "b4753e", "693937", "8894a3", "c2c8c4", "4c566c", "3183a1", "fff1c9",
	"ed403a", "ffbd22", "fff7e8", "23c8e1", "f6d28b", "28734b", "79b5c6", "ffffff"
]
const LANES := [-6.0, 0.0, 6.0]
const ROWS := [-5.0, -2.0, 1.0, 4.0, 7.0]
const GATE := 9.75
const SPAWN := -13.8
const SIDES := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
const WIDTHS := [Vector3.FORWARD, Vector3.BACK, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.LEFT]
const HEIGHTS := [Vector3.DOWN, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD, Vector3.DOWN, Vector3.DOWN]

var geom := SurfaceTool.new()
var environment := Environment.new()
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 57131
	_lighting()
	var material := StandardMaterial3D.new()
	material.albedo_texture = _tiles()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.roughness = 1.0
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	geom.begin(Mesh.PRIMITIVE_TRIANGLES)
	geom.set_material(material)
	_field()
	_landscape()
	_finish(1)
	# Hide tall foreground decorations in the overhead view.
	geom.begin(Mesh.PRIMITIVE_TRIANGLES)
	geom.set_material(material)
	_scenery()
	_finish(2)


func _finish(layer: int) -> void:
	var mesh := MeshInstance3D.new()
	mesh.layers = layer
	mesh.mesh = geom.commit()
	add_child(mesh)
	geom.clear()


func _lighting() -> void:
	var sky := Sky.new()
	var shader := Shader.new()
	shader.code = """
shader_type sky;
void sky() {
	float a = max(EYEDIR.y, 0.0);
	vec3 horizon = vec3(0.81, 0.963, 1.0);
	vec3 zenith = vec3(0.136, 0.563, 0.976);
	vec3 v = mix(horizon, zenith, sqrt(smoothstep(0.0, 0.74, a)));
	COLOR = v;
}"""
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = shader
	sky.sky_material = sky_mat
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("d6e6ff")
	environment.ambient_light_energy = 0.53
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_depth_begin = 17
	environment.fog_depth_end = 67
	environment.fog_depth_curve = 1.5
	environment.fog_density = 1.0
	environment.fog_sky_affect = 0
	environment.fog_light_color = Color("bceaff")
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -39, 0)
	sun.light_color = Color("fff2d4")
	sun.light_energy = 0.61
	sun.shadow_enabled = true
	sun.shadow_bias = 0.1
	sun.shadow_normal_bias = 1.4
	sun.directional_shadow_max_distance = 48
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_opacity = 0.88
	add_child(sun)


func _tiles() -> Texture2D:
	var atlas := Image.create(128, 48, false, Image.FORMAT_RGB8)
	for tile in COLORS.size():
		var base := Color(COLORS[tile])
		var depths := []
		for i in 16:
			depths.append(rng.randi_range(3, 6))
		for y in 16:
			for x in 16:
				var paint := base
				var tone := rng.randf_range(-0.045, 0.045)
				var patch := float(hash(Vector3i(x >> 1, y >> 1, tile)) % 6 - 2)
				tone += patch * 0.022
				match tile:
					Tile.SIDE:
						if y < depths[x]:
							paint = Color(COLORS[Tile.GRASS])
						elif y == depths[x]:
							tone -= 0.17
					Tile.SOIL:
						tone += [-0.14, -0.06, 0.11, 0.04][x % 4]
					Tile.BARK:
						tone += float(hash(x) % 5 - 2) * 0.055
					Tile.PLANK:
						if y % 8 == 7 or (x + 8 * (y >> 3)) % 16 == 0:
							tone -= 0.22
					Tile.STONE, Tile.LIGHT, Tile.SLATE:
						if y == 15 or x == 15:
							tone -= 0.18
						elif y == 0 or x == 0:
							tone += 0.10
					Tile.LEAF, Tile.LIGHT_LEAF, Tile.MOSS:
						tone += patch * 0.043
					Tile.WATER, Tile.CLOUD, Tile.SKY:
						tone *= 0.23
					Tile.GRASS, Tile.LAWN:
						if rng.randf() < 0.06:
							tone -= 0.10
				paint = paint.lightened(tone) if tone > 0 else paint.darkened(-tone)
				atlas.set_pixel((tile % 8) * 16 + x, (tile >> 3) * 16 + y, paint)
	return ImageTexture.create_from_image(atlas)


func _box(at: Vector3, span: Vector3, tile: int, top := -1, top_only := false) -> void:
	for face in 6:
		if top_only and face != 2:
			continue
		var t := top if top >= 0 and face == 2 else tile
		var normal: Vector3 = SIDES[face]
		var w: Vector3 = WIDTHS[face] * span
		var h: Vector3 = HEIGHTS[face] * span
		var corner := at + (normal * span - w - h) * 0.5
		var uv := Vector2(t % 8, t >> 3)
		geom.set_normal(normal)
		for key in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			geom.set_uv((uv + Vector2.ONE * 0.01 + key * 0.98) / Vector2(8, 3))
			geom.add_vertex(corner + w * key.x + h * key.y)


func _block(x: float, y: float, z: float, tile: int) -> void:
	_box(Vector3(x, y + 0.5, z), Vector3.ONE, tile, Tile.GRASS if tile == Tile.SIDE else -1)


func _field() -> void:
	for x in range(-13, 14):
		for z in range(-18, 17):
			var tile := Tile.GRASS if (x + 3) % 6 < 3 else Tile.LAWN
			if abs(x) == 3 or abs(x) == 9:
				tile = Tile.PATH if rng.randf() < 0.69 else Tile.SAND
			if z >= 10:
				tile = Tile.PLANK if abs(x) <= 9 else Tile.GRASS
			if abs(x) >= 11:
				tile = Tile.GRASS
			if z < -10 and abs(x) < 9:
				tile = Tile.STONE if abs(x) % 6 in [0, 1, 5] else Tile.GRASS
			_box(Vector3(x, -0.5, z), Vector3.ONE, tile, -1, true)
			if abs(x) in [2, 4, 8, 10, 11] and z < 10 and rng.randf() < 0.22:
				_flower(Vector3(x + rng.randf_range(-0.3, 0.3), 0, z), 0.55)
	for x in LANES:
		for z in ROWS:
			_box(Vector3(x, 0.03, z), Vector3(2.55, 0.08, 2.24), Tile.DIRT, Tile.SOIL)
			for dx in [-1, 1]:
				for dz in [-1, 1]:
					_box(Vector3(x + 1.16 * dx, 0.084, z + 0.86 * dz), Vector3(0.14, 0.065, 0.44), Tile.SAND)
					_box(Vector3(x + 1.01 * dx, 0.084, z + 1.01 * dz), Vector3(0.44, 0.065, 0.14), Tile.SAND)
		_arch(x, -14.9)
		for side in [-1, 1]:
			_lamp(x + 2.08 * side, 9.25)
	for i in range(-19, 20):
		_box(Vector3(i * 0.5, 0.023, GATE), Vector3(0.5, 0.042, 0.36), Tile.WATER if i % 2 == 0 else Tile.PETAL)
	for x in range(-10, 11):
		_block(x, 0, 14, Tile.STONE)
		if abs(x) % 2 == 0:
			_block(x, 1, 14, Tile.LIGHT)
	for side in [-1, 1]:
		for z in range(-15, 15):
			_block(side * 12, 0, z, Tile.LEAF)
			if z % 2 == 0:
				_box(Vector3(side * 10, 0.6, z), Vector3(0.26, 1.2, 0.26), Tile.BARK)
				_box(Vector3(side * 10, 1.24, z), Vector3(0.34, 0.14, 0.34), Tile.PLANK)
			else:
				for y in [0.4, 0.9]:
					_box(Vector3(side * 10, y, z), Vector3(0.16, 0.21, 2), Tile.PLANK)
			_flower(Vector3(side * 10.75, 0, z + rng.randf()), rng.randf_range(0.9, 1.7))
	for x in [-10.0, 10.0]:
		_tower(x, -15)


func _flower(p: Vector3, s: float) -> void:
	var tint: int = [Tile.RED, Tile.YELLOW, Tile.PETAL][rng.randi_range(0, 2)]
	_box(p + Vector3.UP * 0.17 * s, Vector3(0.07, 0.34, 0.07) * s, Tile.LEAF)
	_box(p + Vector3(0.085, 0.15, 0) * s, Vector3(0.21, 0.07, 0.09) * s, Tile.LIGHT_LEAF)
	_box(p + Vector3.UP * 0.35 * s, Vector3(0.21, 0.13, 0.21) * s, tint)
	_box(p + Vector3.UP * 0.44 * s, Vector3(0.12, 0.065, 0.12) * s, Tile.YELLOW)


func _lamp(x: float, z: float) -> void:
	_box(Vector3(x, 0.20, z), Vector3(0.36, 0.40, 0.36), Tile.BARK)
	_box(Vector3(x, 0.43, z), Vector3(0.52, 0.15, 0.52), Tile.SLATE)
	_box(Vector3(x, 0.67, z), Vector3(0.40, 0.36, 0.40), Tile.WATER)
	_box(Vector3(x, 0.91, z), Vector3(0.52, 0.13, 0.52), Tile.TILE)
	_box(Vector3(x, 1.02, z), Vector3(0.22, 0.11, 0.22), Tile.YELLOW)


func _arch(x: float, z: float) -> void:
	for side in [-1, 1]:
		for y in 5:
			_block(x + 2 * side, y, z, Tile.SLATE if y == 0 or y == 4 else Tile.STONE)
		_box(Vector3(x + 2 * side, 2.9, z + 0.52), Vector3(0.63, 1.72, 0.10), Tile.RED)
		_box(Vector3(x + 2 * side, 2.29, z + 0.59), Vector3(0.64, 0.17, 0.1), Tile.YELLOW)
		_box(Vector3(x + 2 * side, 4.63, z), Vector3(1.28, 0.42, 1.33), Tile.LIGHT)
		_block(x + side, 4, z, Tile.STONE)
	_block(x, 4, z, Tile.LIGHT)
	_box(Vector3(x, 5, z), Vector3(4.7, 0.25, 1.3), Tile.SLATE)
	_box(Vector3(x, 4.6, z + 0.58), Vector3(0.62, 0.66, 0.18), Tile.RED)
	_box(Vector3(x, 2.4, z - 2.1), Vector3(4.0, 4.8, 0.2), Tile.DARK)
	for i in range(-2, 3):
		_box(Vector3(x + i * 0.55, 2.1, z - 1.9), Vector3(0.23, 4.3, 0.28), Tile.SLATE)


func _tower(x: float, z: float) -> void:
	for y in 7:
		for offset in [-1, 0, 1]:
			for side in [-1, 1]:
				_block(x + offset, y, z + side, Tile.STONE if y != 4 else Tile.LIGHT)
			if offset != 0:
				_block(x + offset, y, z, Tile.STONE)
	_box(Vector3(x, 6.8, z), Vector3(3.6, 0.54, 3.6), Tile.LIGHT)
	for i in 4:
		_box(Vector3(x, 7.4 + i * 0.72, z), Vector3(4.25 - i, 0.75, 4.25 - i), Tile.TILE)
	_box(Vector3(x, 10.9, z), Vector3(0.18, 2.4, 0.18), Tile.BARK)
	_box(Vector3(x + 1, 11.5, z), Vector3(2.0, 1.1, 0.18), Tile.RED)
	_box(Vector3(x + 1, 11.24, z), Vector3(2.02, 0.14, 0.21), Tile.YELLOW)


func _tree(x: float, y: float, z: float, size: float) -> void:
	var p := Vector3(x, y, z)
	_box(p + Vector3.UP * (2 * size), Vector3(1, 4, 1) * size, Tile.BARK)
	for n in 3:
		var radius := 2 if n < 2 else 1
		for i in range(-radius, radius + 1):
			for j in range(-radius, radius + 1):
				if abs(i) + abs(j) == 4 or (n == 0 and i == 0 and j == 0):
					continue
				var tile := Tile.LIGHT_LEAF if n == 2 or (n == 1 and rng.randf() < 0.2) else Tile.LEAF
				_box(p + Vector3(i, n + 3.5, j) * size, Vector3.ONE * size, tile)
	_box(p + Vector3.UP * 6.3 * size, Vector3(1, 0.6, 1) * size, Tile.LIGHT_LEAF)


func _house(x: float, z: float) -> void:
	_box(Vector3(x, 2, z), Vector3(6, 4, 5), Tile.WOOL)
	for i in 4:
		_box(Vector3(x, 4.2 + i * 0.7, z), Vector3(7.8 - i * 2, 0.77, 6.4), Tile.RED)
	for s in [-1, 1]:
		_box(Vector3(x + 2.75 * s, 2, z - 2.5), Vector3(0.48, 4, 0.5), Tile.BARK)
		_box(Vector3(x + 1.67 * s, 2.35, z - 2.6), Vector3(1.1, 1.28, 0.22), Tile.WATER)
	_box(Vector3(x, 1.4, z - 2.56), Vector3(1.6, 2.8, 0.22), Tile.PLANK)


func _landscape() -> void:
	for s in [-1, 1]:
		for i in range(-18, 19):
			for layer in 3:
				_block(s * (13 + layer), layer, i, Tile.SIDE)
				if layer == 0:
					_block(s * 14, 0, i, Tile.DIRT)
					_block(s * 15, 1, i, Tile.DIRT)
			if i % 6 == 0:
				_tree(s * 14, 2, i, rng.randf_range(0.83, 1.35))
		_box(Vector3(22 * s, 0, 0), Vector3(15, 5, 40), Tile.SIDE, Tile.GRASS)
		_box(Vector3(0, 0.02, 23 * s), Vector3(40, 3, 10), Tile.SIDE, Tile.GRASS)
		for i in range(-21, 22, 5):
			var z: int = s * rng.randi_range(20, 23)
			var size := rng.randf_range(0.75, 1.4)
			if s < 0:
				_tree(i, 1.6, z, size)
		for i in range(-41, 42, 4):
			for axis in 2:
				var h := rng.randi_range(5, 15)
				var p := Vector3(i, 0, s * rng.randi_range(30, 40))
				if axis == 1:
					p = Vector3(p.z, 0, p.x)
				_box(p, Vector3(6, h * 2, 7), Tile.SKY, Tile.MOSS)
				_box(p + Vector3.UP * h, Vector3(4, 4, 4), Tile.MOSS, Tile.LEAF)


func _scenery() -> void:
	_tower(-10, 15)
	_tower(10, 15)
	_house(0, 16)
	for i in range(-21, 22, 5):
		_tree(i, 1.6, 22, 1.0)
	for i in 52:
		var p := Vector3(0, rng.randf_range(11, 23), rng.randf_range(25, 43)).rotated(Vector3.UP, rng.randf() * TAU)
		_box(p, Vector3(9, 1.5, 4), Tile.CLOUD)
		_box(p + Vector3(2, 1, 0), Vector3(4, 2, 3), Tile.CLOUD)
