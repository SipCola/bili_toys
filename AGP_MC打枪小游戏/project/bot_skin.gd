extends Node3D
## Each zombie is a single cached, vertex-coloured mesh. The UVs encode
## articulation (-/+1 arm, -/+2 boot, 0 body) and light intensity.

const SHIRT := [Color("ed492c"), Color("a363fb"), Color("ffb627")]
const RAGS := [Color("9b302b"), Color("562995"), Color("b86217")]
const SKIN := [Color("94d966"), Color("69e9b1"), Color("c2d865")]
const SHADOW := [Color("4e985a"), Color("369778"), Color("7b983d")]
const INK := Color("242336")
const DENIM := Color("424661")
const LEATHER := Color("673d34")
const BRASS := Color("ffcb42")
const TEETH := Color("fff6d8")
const EYE := Color("ffdb29")
const UNIT := 1.0 / 16.0

const ZOMBIE_SHADER := """
shader_type spatial;
render_mode specular_disabled;
uniform vec4 pose; // walk phase, stride, punch, damage
void vertex() {
    float limb = abs(UV.x);
    float step_cycle = sin(pose.x) * sign(UV.x) * pose.y;
    float lift = max(step_cycle, 0.0);
    float punch = pose.z;
    if (limb > 1.5) {
        // Boots swing in opposite arcs. The foot retracts along the ground.
        VERTEX.y += lift * 0.15;
        VERTEX.z += cos(pose.x) * sign(UV.x) * pose.y * 0.15;
    } else {
        float bounce = mix(0.015 * sin(pose.x), 0.075 * abs(sin(pose.x)), pose.y);
        VERTEX.y += bounce - 0.075 * punch;
        VERTEX.z -= VERTEX.y * (punch * 0.12 - pose.w * 0.085);
        if (limb > 0.5) {
            VERTEX.z -= cos(pose.x) * sign(UV.x) * pose.y * 0.12 + punch * 0.42;
            VERTEX.y += lift * 0.05 + punch * 0.35;
        }
    }
}
void fragment() {
    vec3 tint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
    ALBEDO = tint;
    ROUGHNESS = 0.88;
    EMISSION = tint * UV.y + vec3(1.0, 0.87, 0.71) * pose.w;
}
"""

static var _meshes: Dictionary = {}
static var _shader: Shader
var _surface: ShaderMaterial
var _phase := 0.0
var _stride := 0.0
var _speed := 10.0


func setup(kind: int) -> void:
	if not _meshes.has(kind):
		_meshes[kind] = ZombieMesh.new().build(kind)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = ZOMBIE_SHADER
	_surface = ShaderMaterial.new()
	_surface.shader = _shader
	var model := MeshInstance3D.new()
	model.mesh = _meshes[kind]
	model.material_override = _surface
	model.extra_cull_margin = 0.75
	add_child(model)
	_speed = [10.0, 15.0, 7.5][kind]
	_phase = fmod(float(get_instance_id() % 97), TAU)


func tick(delta: float, moving: bool, attack: float, hurt: float) -> void:
	_stride = move_toward(_stride, 1.0 if moving else 0.0, 8.0 * delta)
	_phase = fmod(_phase + delta * lerpf(2.5, _speed, _stride), TAU)
	_surface.set_shader_parameter("pose", Vector4(_phase, _stride, attack, hurt))


class ZombieMesh:
	var parts := SurfaceTool.new()
	var cube := BoxMesh.new().get_mesh_arrays()
	var shirt: Color
	var rags: Color
	var skin: Color
	var shadow: Color

	# Dimensions and centres are expressed in sixteenths of a metre.
	func block(x: float, y: float, z: float, w: float, h: float, d: float,
			paint: Color, joint := 0, glow := 0.0) -> void:
		var center := Vector3(x, y, z)
		var size := Vector3(w, h, d)
		for i in cube[Mesh.ARRAY_INDEX]:
			parts.set_color(paint)
			parts.set_uv(Vector2(joint, glow))
			parts.set_normal(cube[Mesh.ARRAY_NORMAL][i])
			parts.add_vertex((center + size * cube[Mesh.ARRAY_VERTEX][i]) * UNIT)

	func build(kind: int) -> ArrayMesh:
		shirt = SHIRT[kind]
		rags = RAGS[kind]
		skin = SKIN[kind]
		shadow = SHADOW[kind]
		parts.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Ragged work shirt over ripped dungarees.
		block(0, 14.5, 0, 5, 3, 5, shadow)
		block(0, 10, 0, 9, 8, 7, DENIM)
		block(0, 11.5, 0, 10, 6, 8, shirt)
		block(0, 13.8, -4, 3, 1.6, 0.5, shadow)
		block(0, 12.1, -4, 1, 1, 0.5, TEETH)
		block(0, 8.7, 0, 10.2, 1.6, 8.5, LEATHER)
		block(0, 8.7, -4.4, 2.5, 1.8, 0.5, BRASS)
		block(-3.3, 7.35, -3.8, 2.5, 1.4, 0.7, rags)
		block(3.8, 7.3, 3.8, 1.4, 2, 0.7, rags)
		block(-2, 11.5, 4, 3, 2, 0.5, rags)
		block(-2, 11.5, 4.2, 1, 3, 0.5, TEETH)
		_head(kind)
		for side in [-1, 1]:
			_limb(side, kind)
		parts.index()
		return parts.commit()

	func _head(kind: int) -> void:
		block(0, 21, 0, 14, 10, 11, skin)
		block(0, 16, 0, 11, 2, 9, shadow)
		block(0.4, 16, -3.4, 10, 2, 4.5, skin)
		block(0, 24.5, 5.4, 12, 3, 1.5, shadow)
		block(3, 21, 5.4, 2, 2, 0.5, shadow)
		for side in [-1, 1]:
			block(side * 7.1, 19.4, 0, 1.5, 3, 2.5, shadow)
			block(side * 7.6, 19.5, -0.5, 0.8, 1.7, 2, skin)
			block(side * 6.9, 23.4, 2, 0.6, 2.5, 3, shadow)
			# Mismatched eyes, deep sockets and stepped, angry brows.
			var h := 3.3 if side < 0 else 4.3
			block(side * 3.5, 21.6, -5.5, 5, h + 0.8, 0.4, shadow)
			block(side * 3.5, 21.7, -5.8, 4.5, h, 0.5, INK)
			block(side * 2.9, 21.45, -6.1, 2.1, h - 1.6, 0.4, EYE, 0, 0.95)
			block(side * 2, 22.95, -6.3, 2.8, 1, 0.5, shadow)
		# Off-centre broken grin and crooked teeth.
		block(0.35, 17.7, -5.6, 8, 2.5, 0.6, INK)
		block(3.6, 18.8, -5.6, 1.5, 1, 0.6, INK)
		block(-2.4, 18.25, -6, 1.5, 1.4, 0.5, TEETH)
		block(0.8, 18.45, -6, 1.5, 1, 0.5, TEETH)
		block(2.8, 17, -6, 1.2, 1.2, 0.5, TEETH)
		block(-0.65, 16.8, -6, 1, 1, 0.5, TEETH)
		block(0, 19.9, -5.8, 1.5, 1.3, 1.2, shadow)
		block(-5.4, 18.3, -5.5, 1.5, 1, 0.4, shadow)

		match kind:
			0:
				# A little turf clump has taken root in a crack in the scalp.
				block(-2, 25.7, -1, 7, 1, 6, shadow)
				block(-3.7, 24.9, -5.5, 2, 2, 0.4, shadow)
				block(-2.4, 24.4, -5.5, 1.2, 1.3, 0.4, shadow)
				block(-2, 26.7, -1, 3, 1.4, 2, Color("308441"))
				block(-4, 27.25, -1, 2.5, 1.5, 2, Color("60bb38"))
				block(-0.3, 27.55, -1, 2, 0.9, 1.8, Color("c2ef41"))
			1:
				# Bright, wind-swept head scarf.
				block(0, 25, 0, 14.6, 2.2, 11.6, shirt)
				block(0, 26.5, 0, 12, 1, 10, rags)
				block(-3, 25, -5.8, 2, 2.2, 0.3, TEETH)
				block(-7, 25, 4, 2.5, 3, 3, rags)
				block(-7, 26, 7, 2, 1.5, 5, shirt)
				block(-7, 27.3, 9, 2, 1.4, 3, shirt)
			2:
				# Battered brass miner helmet with a round-edged headlamp.
				block(0, 25.5, 0, 14.8, 2.6, 12, shirt)
				block(0, 27.25, 0, 12, 1.5, 10, BRASS)
				block(0, 24.3, 0, 15, 0.85, 13.5, rags)
				block(0, 25.8, -6.2, 4.2, 3.4, 1.5, DENIM)
				block(0, 25.8, -7, 2.7, 2, 0.6, TEETH, 0, 0.55)

	func _limb(side: int, kind: int) -> void:
		var arm := side * 7.0
		var leg := side * 2.5
		var width := 5.5 if kind == 2 else 4.5
		# Ragged cuffs and green fists held out in front.
		block(arm, 12.1, 0, width, 4.5, 6, shirt, side)
		block(arm, 10.2, 0, width + 0.25, 1.4, 6.25, rags, side)
		block(arm, 9.2, -1, 3.5, 3, 4, shadow, side)
		block(arm, 9.3, -4.7, width, 4, 5, skin, side)
		block(arm - side * 2, 9.3, -5.5, 1.3, 2.3, 2, shadow, side)
		if kind == 2:
			block(arm, 13, 0, 6, 2.5, 7, LEATHER, side)
			block(arm, 13, -3.5, 3, 1, 0.5, BRASS, side)
		else:
			block(arm, 9, -3.2, width + 0.2, 4, 1, TEETH, side)
		# Work boots, patched trouser legs.
		block(leg, 5, 0, 4, 5, 5, DENIM, side * 2)
		block(leg, 5, -2.5, 2, 1, 0.5, shadow, side * 2)
		block(leg, 2, -1, 4.5, 2, 7, LEATHER, side * 2)
		block(leg, 0.5, -1, 4.6, 1, 7.2, INK, side * 2)
