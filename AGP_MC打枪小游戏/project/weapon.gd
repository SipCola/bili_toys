extends Node3D
## Camera-space viewmodel. Coordinates in the builders are small voxel units.
## Bake the key light into the meshes so the gun stays readable in shadow.

const INK := Color("#11192b")
const DARK := Color("#25314a")
const STEEL := Color("#4c6282")
const LIGHT := Color("#91abc1")
const FIRE := Color("#ffca33")
const BLUE := Color("#057697")
const CYAN := Color("#20f2f4")
const GOLD := Color("#ffad27")
const ORANGE := Color("#ee591b")
const UNIT := 0.0008
const HIP := Vector3(65, -49, -128)
const SIGHTS := Vector3(0, -25, -133)

var _mesh := SurfaceTool.new()
var _hand: MeshInstance3D
var _mag: MeshInstance3D
var _flash: MeshInstance3D
var _time := 0.0
var _step := 0.0
var _move := 0.0
var _zoom := 0.0
var _kick := 0.0
var _flare := 0.0
var _side := 1.0

func _ready() -> void:
	scale = Vector3.ONE * UNIT
	position = HIP * UNIT
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_body()
	_build_sight()
	_finish("Receiver")
	_build_glove()
	_hand = _finish("Support")
	_box(0, -28, -36, 20, 37, 27, DARK)
	_box(0, -44, -36, 22, 7, 30, INK)
	_box(0, -41, -36, 21, 2, 28, GOLD)
	for i in 3:
		_box(-10, -28, -43 + i * 7, 2, 20, 3, INK)
	_mag = _finish("Magazine")
	_box(0, 0, -9, 22, 22, 18, FIRE)
	_box(0, 0, -19, 14, 14, 19, Color.WHITE)
	_box(0, 0, -6, 15, 15, 18, Color.WHITE)
	for side in [-1, 1]:
		_box(side * 14, 0, -10, 13, 7, 8, FIRE)
		_box(0, side * 13, -8, 7, 17, 6, FIRE)
		_box(side * 22, side * 12, -22, 4, 3, 6, ORANGE)
		_box(side * 8, -side * 16, -30, 3, 4, 6, FIRE)
	_flash = _finish("Flash")
	_flash.position.z = -151
	_flash.hide()

func _build_body() -> void:
	# Barrel, slotted brake and handguard.
	_box(0, 0, -125, 12, 12, 37, STEEL)
	_box(0, 0, -140, 19, 18, 22, INK)
	_box(0, 0, -146, 20, 19, 6, STEEL)
	_box(0, 0, -131, 20, 19, 4, LIGHT)
	_box(0, 0, -125, 14, 14, 4, ORANGE)
	_box(0, 0, -84, 24, 22, 68, DARK)
	_box(0, 0, -114, 26, 24, 7, INK)
	_box(0, 0, -108, 27, 25, 5, GOLD)
	_box(0, -5, -80, 26, 15, 50, BLUE)
	_box(0, 5, -80, 27, 7, 49, STEEL)
	for i in 5:
		_box(0, 5, -99 + i * 9, 28, 4, 5, INK)
		_box(0, 5, -99 + i * 9, 28.5, 2, 3, CYAN)
	_box(0, 11, -63, 15, 3, 96, INK)
	for i in 12:
		_box(0, 13, -106 + i * 7, 16, 2, 4, STEEL)
	# Receiver, charging handle and heat gauge.
	_box(0, 0, -8, 28, 26, 94, INK)
	_box(0, -8, -23, 30, 14, 61, DARK)
	_box(0, 1, -36, 31, 24, 33, STEEL)
	_box(0, 1, -49, 32, 25, 6, GOLD)
	_box(0, 2, -34, 33, 12, 18, DARK)
	_box(0, 2, -34, 34, 4, 10, CYAN)
	_box(0, 4, 8, 31, 17, 50, BLUE)
	_box(0, 10, 7, 32, 5, 42, LIGHT)
	_box(0, 5, 8, 33, 10, 43, DARK)
	_box(0, 4, 8, 34, 6, 38, INK)
	for i in 4:
		_box(0, 4, -5 + i * 7, 35, 3, 5, CYAN)
	_box(-19, 5, 22, 9, 6, 7, ORANGE)
	_box(-23, 6, 22, 3, 7, 9, GOLD)
	for z in [-43, -24, 24]:
		_box(-16, -6, z, 3, 3, 3, LIGHT)
	# Short, stepped shoulder stock and trigger hand.
	_box(0, 0, 34, 33, 28, 8, DARK)
	_box(0, 0, 40, 31, 26, 5, ORANGE)
	_box(0, 0, 57, 26, 24, 31, INK)
	_box(0, 7, 58, 27, 11, 27, STEEL)
	_box(0, 13, 58, 20, 2, 23, DARK)
	_box(0, 13, 58, 4, 3, 21, CYAN)
	_box(0, 1, 73, 23, 19, 3, DARK)
	_box(0, 5, 75, 18, 5, 3, INK)
	_box(0, 5, 76.5, 10, 1, 1, BLUE)
	for side in [-1, 1]:
		_box(7 * side, 5, 76.5, 1, 1, 1, LIGHT)
		_box(11 * side, 0, 55, 6, 5, 16, BLUE)
	_box(0, -21, 11, 16, 23, 20, INK)
	_box(6, -31, 15, 36, 32, 35, DARK)
	_box(21, -38, 36, 34, 34, 34, BLUE)
	_box(21, -38, 25, 35, 35, 6, GOLD)

func _build_sight() -> void:
	_box(0, 14, -3, 32, 6, 23, INK)
	_box(0, 16, -3, 26, 4, 19, STEEL)
	for side in [-1, 1]:
		_box(14 * side, 25, -6, 5, 20, 13, DARK)
		_box(14 * side, 25, 1, 5, 18, 3, INK)
		_box(14 * side, 25, 3, 2, 5, 2, CYAN)
		_box(12 * side, 34, -6, 5, 5, 13, STEEL)
		_box(11 * side, 35, 1, 5, 3, 3, DARK)
		_box(8 * side, 16, 8, 4, 2, 3, GOLD)
	_box(0, 36, -6, 21, 4, 13, STEEL)
	_box(0, 36, 1, 19, 4, 3, DARK)
	_box(0, 38, -6, 13, 1, 9, LIGHT)
	_box(0, 13, 21, 23, 3, 12, INK)
	_box(0, 15, 21, 15, 2, 4, CYAN)
	_box(0, 13, -113, 8, 10, 6, INK)
	_box(0, 19, -113, 3, 4, 4, GOLD)

func _build_glove() -> void:
	_box(-7, -20, -80, 35, 25, 37, INK)
	_box(-20, -12, -77, 13, 22, 29, DARK)
	_box(-18, -3, -79, 10, 10, 21, STEEL)
	for i in 4:
		_box(-7, -16, -94 + 8 * i, 39, 9, 6, STEEL)
	_box(-25, -14, -78, 5, 14, 19, INK)
	_box(-28, -14, -78, 3, 4, 11, CYAN)
	_box(-29, -29, -68, 35, 26, 30, DARK)
	_box(-38, -20, -72, 12, 8, 16, STEEL)
	_box(-38, -18, -72, 9, 6, 10, INK)
	_box(-38, -15, -72, 5, 1, 7, CYAN)
	_box(-32, -39, -58, 36, 21, 36, INK)
	_box(-35, -45, -52, 36, 26, 34, GOLD)
	_box(-37, -48, -50, 37, 26, 36, ORANGE)
	_box(-40, -56, -44, 39, 34, 39, DARK)
	_box(-45, -60, -38, 40, 36, 39, BLUE)
	_box(-52, -45, -36, 13, 9, 26, STEEL)
	_box(-54, -70, -23, 40, 39, 46, DARK)

func _box(x: float, y: float, z: float, w: float, h: float, d: float, tint: Color) -> void:
	var center := Vector3(x, y, z)
	var half := Vector3(w, h, d) * 0.5
	for normal in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var axis := Vector3.RIGHT if normal.x == 0 else Vector3.UP
		var u := axis * half
		var v: Vector3 = normal.cross(axis) * half
		var p: Vector3 = center + normal * half
		var brightness: float = 0.78 + normal.y * 0.22 - normal.x * 0.09 - normal.z * 0.12
		if tint in [CYAN, Color.WHITE, FIRE]:
			brightness = 1.0
		_mesh.set_color(tint.darkened(1.0 - brightness))
		_mesh.set_normal(normal)
		for point in [p-u-v, p-u+v, p+u+v, p-u-v, p+u+v, p+u-v]:
			_mesh.add_vertex(point)

func _finish(part_name: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.disable_fog = true
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	_mesh.set_material(material)
	_mesh.index()
	part.mesh = _mesh.commit()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	part.name = part_name
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part

func tick(delta: float, stride: float, aiming: bool, reload_progress: float) -> void:
	_time += delta
	_move = lerpf(_move, stride, 1.0 - exp(-delta * 12.0))
	_step += delta * 10.0 * _move
	_zoom = lerpf(_zoom, float(aiming and reload_progress < 0), 1.0 - exp(-delta * 20.0))
	var wobble := (1.0 - _zoom) * _move
	var bob := Vector3(sin(_step) * 3.4, cos(_step * 2.0) * 2.0, sin(_step) * 1.5) * wobble
	bob.y += sin(_time * 2.5) * (1.0 - _zoom) * 0.8
	var t := maxf(reload_progress, 0.0)
	var tilt := smoothstep(0.0, 0.29, t) * (1.0 - smoothstep(0.66, 1.0, t))
	var reach := smoothstep(0.0, 0.23, t) * (1.0 - smoothstep(0.77, 1.0, t))
	var drop := smoothstep(0.23, 0.47, t) * (1.0 - smoothstep(0.48, 0.75, t))
	_mag.position = Vector3(-6, -65, -8) * drop
	_hand.position = Vector3(0, -9, 43) * reach + _mag.position
	var recoil := _kick * (1.0 - _zoom * 0.68)
	position = (HIP.lerp(SIGHTS, _zoom) + bob + Vector3(-26, -6, -15) * tilt + Vector3(0, 2, 10) * recoil) * UNIT
	rotation = Vector3(0.032, 0.007 * _side, 0.019 * _side) * recoil + Vector3(0.12, 0.38, -0.47) * tilt
	rotation.z += sin(_step) * 0.022 * wobble
	_kick *= exp(-delta * 27.0)
	_flash.visible = _flare > 0.0
	_flash.scale = Vector3.ONE * maxf(0.01, _flare * (1.8 - _zoom * 1.05))
	_flare = maxf(_flare - delta * 17.0, 0.0)

func fire() -> void:
	_kick = 1.0
	_flare = 1.0
	_side *= -1.0
	_flash.scale = Vector3.ONE * (1.8 - _zoom * 1.05)
	_flash.rotation.z += 0.83
	_flash.show()

# Keep the glove, muzzle flash and dark outlines in their original colours.
func equip(index: int) -> void:
	var finish: ShaderMaterial
	if index != 0:
		finish = ShaderMaterial.new()
		finish.shader = Shader.new()
		finish.shader.code = """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform bool lava;
varying vec3 local_pos;
void vertex(){ local_pos = VERTEX; }
void fragment(){
	float phase = local_pos.z * 0.048 + local_pos.y * 0.08 + TIME * 2.0;
	vec3 rainbow = 0.55 + 0.45 * cos(phase + vec3(0.0, 2.094, 4.188));
	float vein = abs(sin(phase + sin(local_pos.x * 0.6 + phase) * 1.6));
	vec3 ember = mix(vec3(0.28,0.035,0.06),vec3(1.0,0.35,0.015),pow(vein,4.0));
	float light = max(max(COLOR.r,COLOR.g),COLOR.b);
	ALBEDO = mix(COLOR.rgb, (lava ? ember : rainbow) * (0.55 + light * 0.55),
		smoothstep(0.17,0.39,light) * 0.92);
}
"""
		finish.set_shader_parameter("lava", index == 2)
	$Receiver.material_override = finish
	_mag.material_override = finish
