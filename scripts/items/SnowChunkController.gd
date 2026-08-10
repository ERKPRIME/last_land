extends Node3D
class_name SnowChunkController

@export var mesh_path: NodePath = NodePath("MeshInstance3D")

@export_group("Snow Look")
@export var snow_color: Color = Color(0.95, 0.97, 1.0, 1.0)
@export_range(0.0, 1.0, 0.01) var whiteness: float = 1.0
@export_range(0.0, 1.0, 0.01) var metallic: float = 0.05
@export_range(0.0, 1.0, 0.01) var specular: float = 0.25
@export_range(0.0, 1.0, 0.01) var roughness: float = 0.85

var snow_mesh: MeshInstance3D
var mat: ShaderMaterial

func _ready() -> void:
	_bind()
	_apply_to_shader()

func _bind() -> void:
	snow_mesh = get_node_or_null(mesh_path) as MeshInstance3D
	if snow_mesh == null:
		push_warning("SnowChunkController: no se encontró MeshInstance3D en mesh_path.")
		return

	if snow_mesh.material_override is ShaderMaterial:
		mat = snow_mesh.material_override as ShaderMaterial
	elif snow_mesh.get_active_material(0) is ShaderMaterial:
		mat = snow_mesh.get_active_material(0) as ShaderMaterial
	else:
		push_warning("SnowChunkController: el mesh no tiene ShaderMaterial.")
		return

func _apply_to_shader() -> void:
	if mat == null:
		return

	# parámetros esperados en shader de nieve
	mat.set_shader_parameter("snow_color", snow_color)
	mat.set_shader_parameter("whiteness", whiteness)
	mat.set_shader_parameter("u_metallic", metallic)
	mat.set_shader_parameter("u_specular", specular)
	mat.set_shader_parameter("u_roughness", roughness)
