extends Node3D
## Each species shares one mesh. UV.x carries the plant type, UV.y the
## brightness of individual crystals, petals and clappers.

# Mouth centre, just outside the face in the model's local +Z direction.
const SHARD_ORIGIN := Vector3(0, 10.6, 4.5) / 16.0

const PLANT_SHADER := """
shader_type spatial;
render_mode specular_disabled;
uniform vec3 pose; // idle phase, activity, damage
void vertex() {
    float height = smoothstep(0.08, 0.83, VERTEX.y);
    float sway = sin(pose.x);
    float wobble = sin(pose.x * 5.0) * pose.z;
    VERTEX.x += height * wobble * 0.046;
    if (UV.x < 1.5) {
        VERTEX.x += height * sway * 0.026;
        VERTEX.y += height * cos(pose.x * 2.0) * 0.017;
        if (UV.x < 0.5) {
            VERTEX.z -= height * pose.y * 0.18;
            VERTEX.y -= height * pose.y * 0.075;
        } else {
            VERTEX.y += height * pose.y * 0.14;
            VERTEX.x *= 1.0 + height * pose.y * 0.10;
        }
    } else {
        VERTEX.z -= height * pose.z * 0.075;
        VERTEX.y -= height * pose.y * 0.045;
    }
}
void fragment() {
    vec3 tint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
    ALBEDO = tint;
    ROUGHNESS = 0.9;
    EMISSION = tint * UV.y * (1.0 + pose.y * 1.5 + sin(pose.x * 2.0) * 0.13)
        + vec3(1.0, 0.63, 0.4) * pose.z;
}
"""

static var _meshes: Dictionary = {}
static var _shader: Shader
var _material: ShaderMaterial
var _phase := 0.0


func setup(kind: int) -> void:
	if not _meshes.has(kind):
		_meshes[kind] = Bloom.new().build(kind)
	if not _shader:
		_shader = Shader.new()
		_shader.code = PLANT_SHADER
	_material = ShaderMaterial.new()
	_material.shader = _shader
	var plant := MeshInstance3D.new()
	plant.mesh = _meshes[kind]
	plant.material_override = _material
	plant.extra_cull_margin = 0.25
	add_child(plant)
	_phase = fmod(float(get_instance_id() % 127), TAU)


func tick(delta: float, action: float, hurt: float) -> void:
	_phase = fmod(_phase + 2.7 * delta, TAU)
	_material.set_shader_parameter("pose", Vector3(_phase, action, hurt))


class Bloom:
	const PINE := Color("105b44")
	const LEAF := Color("20a555")
	const LIME := Color("86dc38")
	const BUD := Color("d3fa62")
	const INK := Color("102639")
	const PEARL := Color("fbfff3")
	const SEA := Color("175ba5")
	const BLUE := Color("178feb")
	const CYAN := Color("23def9")
	const ICE := Color("95ffff")
	const RUST := Color("a94110")
	const ORANGE := Color("ff841a")
	const GOLD := Color("ffcb20")
	const LIGHT := Color("fff279")
	const ROCK := Color("475667")
	const STONE := Color("8c9ba1")
	const CHALK := Color("c3d3c7")

	var parts := SurfaceTool.new()
	var cube := BoxMesh.new().get_mesh_arrays()
	var species: int

	# Local units are sixteenths of a metre.
	func block(x: float, y: float, z: float, w: float, h: float, d: float,
			color: Color, glow := 0.0, roll := 0.0) -> void:
		var center := Vector3(x, y, z)
		var size := Vector3(w, h, d)
		var basis := Basis(Vector3.BACK, deg_to_rad(roll))
		for i in cube[Mesh.ARRAY_INDEX]:
			parts.set_color(color)
			parts.set_uv(Vector2(species, glow))
			parts.set_normal(basis * cube[Mesh.ARRAY_NORMAL][i])
			parts.add_vertex((center + basis * (size * cube[Mesh.ARRAY_VERTEX][i])) / 16.0)

	func build(kind: int) -> ArrayMesh:
		species = kind
		parts.begin(Mesh.PRIMITIVE_TRIANGLES)
		if kind == 2:
			_shield()
		else:
			_stem()
			if kind == 0:
				_crystal()
			else:
				_bells()
		parts.index()
		return parts.commit()

	func _stem() -> void:
		block(0, 1, 0, 7, 2, 6, PINE)
		block(0, 5.3, -0.8, 3.1, 9, 3, LEAF)
		block(-0.6, 5.5, 0.75, 0.9, 8, 0.5, LIME)
		for side in [-1, 1]:
			block(side * 3.8, 1.4, 1.7, 6.8, 2.1, 4.8, LEAF, 0.0, side * 6.0)
			block(side * 5.6, 2.6, 2, 4.8, 1.3, 3.5, LIME, 0.0, side * 17.0)
			block(side * 3.8, 3.5, -2.6, 7, 2.8, 3.2, LEAF, 0.0, side * 32.0)
			block(side * 5.6, 5.1, -2.5, 4.6, 1.7, 2.8, LIME, 0.0, side * 32.0)

	# All three faces point along local +Z, including their eye highlights.
	func _face(y: float, z: float, cheek: Color) -> void:
		for side in [-1, 1]:
			block(side * 1.92, y, z, 1.03, 1.94, 0.38, INK)
			block(side * 1.92 - 0.12, y + 0.46, z + 0.2, 0.45, 0.53, 0.12, PEARL, 0.3)
			block(side * 2.88, y - 0.93, z, 0.95, 0.53, 0.29, cheek)
		block(0, y - 0.8, z, 0.94, 0.48, 0.31, INK)

	func _crystal() -> void:
		# A fan of stepped, two-tone crystal shards surrounding a pale seed.
		for angle in [-113, -72, -36, 0, 36, 72, 113]:
			var ray := Vector2.UP.rotated(deg_to_rad(angle)) * -1.0
			var length := 1.0 if abs(angle) < 90 else 0.82
			var base := Vector2(0, 11.3) + ray * (5.4 * length)
			var tip := Vector2(0, 11.3) + ray * (7.6 * length)
			var edge := base + ray.orthogonal() * 0.75
			block(base.x, base.y, -0.3, 3.65, 4.9, 3.9, SEA, 0.0, angle)
			block(base.x, base.y, 0, 3.2, 4.6, 4.4, BLUE, 0.08, angle)
			block(edge.x, edge.y, 0, 1.45, 4.2, 4.6, CYAN, 0.23, angle)
			block(tip.x, tip.y, 0, 2.15, 2.1, 3.3, CYAN, 0.28, angle)
			block(tip.x + ray.x, tip.y + ray.y, 0, 1.15, 1.05, 2.6, ICE, 0.49, angle)
		block(0, 11.3, 0, 9.4, 6.7, 6.4, SEA)
		block(0, 11.5, 0, 7.4, 8.3, 6, BLUE, 0.05)
		block(0, 11.3, 3.1, 8.4, 5.9, 1.3, CYAN, 0.1)
		block(0, 11.3, 3.7, 7.3, 5.1, 0.9, ICE, 0.07)
		_face(11.4, 4.22, Color("fa8394"))
		block(0, 11.5, -3.3, 5.6, 5.6, 1.6, BLUE, 0.06, 45.0)
		# Flat inlay on the back, visible to the player behind the defence.
		block(0, 11.5, -4.1, 3.8, 3.8, 0.35, CYAN, 0.26, 45.0)
		block(0, 11.5, -4.3, 2.2, 2.2, 0.25, ICE, 0.7, 45.0)

	func _bells() -> void:
		# Arching stems carry two smaller pendants beside the main golden bell.
		block(0, 13.4, -2.8, 2.4, 9, 2, PINE)
		for side in [-1, 1]:
			var y: float = 9.1 + 1.1 * side
			block(side * 4.5, y + 2.75, -1.9, 6.6, 1.45, 1.5, LEAF, 0.0, side * 13.0)
			block(side * 7.2, y + 2.3, -1.6, 1.45, 2.6, 1.8, LIME)
			block(side * 7.2, y, -1.6, 3.1, 3.4, 3.3, ORANGE, 0.1)
			block(side * 7.2, y - 1.25, -1.6, 4.3, 1.4, 4.4, GOLD, 0.27)
			block(side * 7.2, y - 2.6, -1.6, 1.8, 1.55, 1.8, LIGHT, 0.7)
			block(side * 2, 18.5, 0, 4.6, 1.8, 2.7, LIME, 0.0, side * 22.0)
		block(0, 17.1, 0, 5.6, 2.2, 5, LEAF)
		block(0, 15.8, 0, 7.4, 2.6, 6.5, ORANGE, 0.1)
		block(0, 13.6, 0, 9.1, 4.8, 7.9, GOLD, 0.15)
		block(0, 11.2, 0, 10.1, 1.4, 8.6, ORANGE, 0.12)
		block(0, 10.2, 0, 11.4, 1.7, 9.4, LIGHT, 0.31)
		block(0, 9.3, 0, 9.8, 0.92, 8.2, RUST)
		block(0, 8.55, 1.8, 1.6, 1.3, 1.7, ORANGE)
		block(0, 7.32, 1.8, 3.1, 2.5, 3.1, GOLD, 0.58)
		block(0, 13.8, -4.03, 3.9, 3.9, 0.6, ORANGE, 0.1, 45.0)
		block(0, 13.8, -4.45, 2.4, 2.4, 0.5, LIGHT, 0.53, 45.0)
		_face(13.75, 4.0, Color("fb6825"))

	func _shield() -> void:
		# A broad leaf with stone pauldrons, a raised spine and branching veins.
		block(0, 3.2, 0, 19, 6.4, 8, PINE)
		block(0, 8.5, 0, 23, 10.5, 6.8, PINE)
		block(0, 9, 0, 17, 14, 9, LEAF)
		block(0, 15.3, 0, 12.5, 4.2, 7.7, LIME)
		block(0, 17.2, 0, 6, 2.9, 6, BUD)
		for side in [-1, 1]:
			block(side * 10, 9.4, 0, 5.6, 11.9, 7.1, LEAF, 0.0, -side * 14.0)
			block(side * 11.9, 14.7, 0, 3.4, 3.7, 5.9, LIME, 0.0, -side * 14.0)
			block(side * 9.7, 6, 0, 7.7, 8, 8.9, ROCK)
			block(side * 10.1, 7.8, 0, 7.4, 6.1, 9.7, STONE)
			block(side * 10.1, 10.5, 0, 7.6, 1.5, 10, CHALK)
			block(side * 8, 1.55, 0, 7.6, 3.1, 9.8, ROCK)
			block(side * 8, 2.4, 0, 8.4, 2.1, 10.6, STONE)
			for face in [-1, 1]:
				block(side * 10.1, 7.4, face * 4.88, 2.7, 2.7, 0.7, ROCK, 0.0, 45.0)
				block(side * 10.1, 7.4, face * 5.3, 1.6, 1.6, 0.5, LIME, 0.15, 45.0)
				block(side * 3.7, 5.4, face * 4.6, 7.9, 1.5, 0.8, LIME, 0.0, side * 31.0)
				block(side * 4.6, 10.3, face * 4.57, 8.35, 1.5, 0.7, LIME, 0.0, side * 29.0)
		block(0, 5.3, 0, 2.2, 9.4, 10.35, BUD)
		block(0, 11.6, 4.8, 8.5, 5, 1.6, LIME)
		_face(11.6, 5.63, LEAF)
		block(0, 11.3, -4.9, 6.4, 6.4, 1.7, PINE, 0.0, 45.0)
		block(0, 11.3, -5.8, 4.6, 4.6, 1.1, LIME, 0.0, 45.0)
		block(0, 11.3, -6.4, 2.7, 2.7, 0.8, BUD, 0.25, 45.0)
