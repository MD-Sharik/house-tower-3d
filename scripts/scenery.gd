class_name Scenery
extends Node3D
## Builds the soft-clay rolling hills, tiered pine trees, bushes, garden path, glowing sun, and drifting clouds.

var _clouds: Array[Node3D] = []
var _cloud_speeds: Array[float] = []
var _follow_target_y: float = 0.0
var _hill_mat_main: StandardMaterial3D
var _hill_mat_back: StandardMaterial3D
var _hill_mat_far: StandardMaterial3D
var _leaf_mat: StandardMaterial3D
var _bush_mat: StandardMaterial3D
var _path_mat: StandardMaterial3D
var _sun_node: MeshInstance3D


func build_scenery() -> void:
	_build_hills()
	_build_garden_details()
	_build_trees()
	_build_sun()
	_build_clouds()


func apply_theme(hill_main: Color, hill_back: Color, leaf_col: Color) -> void:
	if _hill_mat_main != null:
		_hill_mat_main.albedo_color = hill_main
	if _hill_mat_back != null:
		_hill_mat_back.albedo_color = hill_back
	if _hill_mat_far != null:
		_hill_mat_far.albedo_color = hill_back.lerp(Color(0.65, 0.84, 0.92), 0.35)
	if _leaf_mat != null:
		_leaf_mat.albedo_color = leaf_col
	if _bush_mat != null:
		_bush_mat.albedo_color = leaf_col.lightened(0.14)


func update_camera_height(target_y: float) -> void:
	_follow_target_y = target_y
	if _sun_node != null:
		_sun_node.position.y = lerpf(_sun_node.position.y, target_y + 1.2, 0.05)


func _process(delta: float) -> void:
	for i in _clouds.size():
		var cloud: Node3D = _clouds[i]
		cloud.position.x += _cloud_speeds[i] * delta
		if cloud.position.x > 32.0:
			cloud.position.x = -32.0

		var rel_y: float = cloud.position.y - _follow_target_y
		if rel_y < -16.0:
			cloud.position.y += 40.0
		elif rel_y > 26.0:
			cloud.position.y -= 40.0


func _build_hills() -> void:
	_hill_mat_main = StandardMaterial3D.new()
	_hill_mat_main.albedo_color = Color(0.56, 0.83, 0.24)
	_hill_mat_main.roughness = 0.88

	_hill_mat_back = StandardMaterial3D.new()
	_hill_mat_back.albedo_color = Color(0.47, 0.76, 0.22)
	_hill_mat_back.roughness = 0.90

	_hill_mat_far = StandardMaterial3D.new()
	_hill_mat_far.albedo_color = Color(0.56, 0.81, 0.56)
	_hill_mat_far.roughness = 0.94

	var sphere := SphereMesh.new()
	sphere.radial_segments = 32
	sphere.rings = 16
	sphere.radius = 16.0
	sphere.height = 32.0

	var main_hill := MeshInstance3D.new()
	main_hill.mesh = sphere
	main_hill.material_override = _hill_mat_main
	main_hill.scale = Vector3(1.15, 0.24, 1.15)
	main_hill.position = Vector3(0.0, -4.15, 0.0)
	add_child(main_hill)

	var left_hill := MeshInstance3D.new()
	left_hill.mesh = sphere
	left_hill.material_override = _hill_mat_back
	left_hill.scale = Vector3(1.05, 0.24, 1.05)
	left_hill.position = Vector3(-13.5, -4.55, -11.0)
	add_child(left_hill)

	var right_hill := MeshInstance3D.new()
	right_hill.mesh = sphere
	right_hill.material_override = _hill_mat_back
	right_hill.scale = Vector3(1.15, 0.24, 1.15)
	right_hill.position = Vector3(11.5, -4.70, -13.5)
	add_child(right_hill)

	var far_hill := MeshInstance3D.new()
	far_hill.mesh = sphere
	far_hill.material_override = _hill_mat_far
	far_hill.scale = Vector3(1.6, 0.26, 1.2)
	far_hill.position = Vector3(-4.0, -5.8, -22.0)
	add_child(far_hill)


func _build_garden_details() -> void:
	_path_mat = StandardMaterial3D.new()
	_path_mat.albedo_color = Color(0.92, 0.77, 0.56)
	_path_mat.roughness = 0.84

	_bush_mat = StandardMaterial3D.new()
	_bush_mat.albedo_color = Color(0.36, 0.74, 0.20)
	_bush_mat.roughness = 0.86

	# Winding front garden path stones from base steps
	var stone_mesh := CylinderMesh.new()
	stone_mesh.top_radius = 0.40
	stone_mesh.bottom_radius = 0.44
	stone_mesh.height = 0.12
	stone_mesh.radial_segments = 14

	var path_pts: Array[Vector3] = [
		Vector3(0.55, -0.34, 2.25),
		Vector3(0.68, -0.37, 2.65),
		Vector3(0.95, -0.41, 3.00),
		Vector3(1.30, -0.47, 3.28),
	]
	for p in path_pts:
		var stone := MeshInstance3D.new()
		stone.mesh = stone_mesh
		stone.material_override = _path_mat
		stone.position = p
		stone.scale = Vector3(1.0, 1.0, 1.2)
		add_child(stone)

	# Soft rounded bush pillows near the front-left of base
	var bush_mesh := SphereMesh.new()
	bush_mesh.radius = 0.36
	bush_mesh.height = 0.52
	bush_mesh.radial_segments = 14
	bush_mesh.rings = 10

	var bush_positions: Array[Vector3] = [
		Vector3(-0.62, -0.30, 1.85),
		Vector3(-1.05, -0.34, 1.72),
		Vector3(-1.72, -0.42, 0.85),
		Vector3(1.85, -0.44, -0.65),
	]
	var bush_scales: Array[float] = [1.0, 0.82, 0.90, 0.88]
	for i in bush_positions.size():
		var bush := MeshInstance3D.new()
		bush.mesh = bush_mesh
		bush.material_override = _bush_mat
		bush.position = bush_positions[i]
		var s: float = bush_scales[i]
		bush.scale = Vector3(s * 1.15, s * 0.85, s)
		add_child(bush)


func _build_trees() -> void:
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.50, 0.31, 0.15)
	trunk_mat.roughness = 0.86

	_leaf_mat = StandardMaterial3D.new()
	_leaf_mat.albedo_color = Color(0.28, 0.68, 0.18)
	_leaf_mat.roughness = 0.84

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.06
	trunk_mesh.bottom_radius = 0.095
	trunk_mesh.height = 0.65
	trunk_mesh.radial_segments = 10

	var tier_bot := CylinderMesh.new()
	tier_bot.top_radius = 0.18
	tier_bot.bottom_radius = 0.48
	tier_bot.height = 0.62
	tier_bot.radial_segments = 14

	var tier_mid := CylinderMesh.new()
	tier_mid.top_radius = 0.14
	tier_mid.bottom_radius = 0.38
	tier_mid.height = 0.56
	tier_mid.radial_segments = 14

	var tier_top := CylinderMesh.new()
	tier_top.top_radius = 0.04
	tier_top.bottom_radius = 0.27
	tier_top.height = 0.52
	tier_top.radial_segments = 14

	var tip_mesh := SphereMesh.new()
	tip_mesh.radius = 0.055
	tip_mesh.height = 0.10
	tip_mesh.radial_segments = 10
	tip_mesh.rings = 6

	var placements: Array[Vector3] = [
		Vector3(-2.15, -0.45, 2.15),
		Vector3(-4.5, -0.60, 2.9),
		Vector3(3.9, -0.58, -4.3),
		Vector3(-4.1, -0.55, -4.0),
		Vector3(5.2, -0.68, 1.5),
		Vector3(-7.0, -0.98, -1.5),
		Vector3(1.5, -0.62, -6.4),
		Vector3(-2.1, -0.65, -6.6),
		Vector3(6.6, -0.95, -5.0),
		Vector3(-6.5, -0.98, -5.6),
		Vector3(3.0, -0.62, 4.4),
	]

	var scales: Array[float] = [0.78, 1.12, 0.95, 1.05, 1.08, 0.92, 1.18, 0.88, 1.0, 1.15, 0.94]

	for i in placements.size():
		var tree := Node3D.new()
		tree.position = placements[i]
		var s: float = scales[i]
		tree.scale = Vector3(s, s, s)

		var trunk := MeshInstance3D.new()
		trunk.mesh = trunk_mesh
		trunk.material_override = trunk_mat
		trunk.position = Vector3(0.0, 0.30, 0.0)
		tree.add_child(trunk)

		var f1 := MeshInstance3D.new()
		f1.mesh = tier_bot
		f1.material_override = _leaf_mat
		f1.position = Vector3(0.0, 0.72, 0.0)
		tree.add_child(f1)

		var f2 := MeshInstance3D.new()
		f2.mesh = tier_mid
		f2.material_override = _leaf_mat
		f2.position = Vector3(0.0, 1.12, 0.0)
		tree.add_child(f2)

		var f3 := MeshInstance3D.new()
		f3.mesh = tier_top
		f3.material_override = _leaf_mat
		f3.position = Vector3(0.0, 1.48, 0.0)
		tree.add_child(f3)

		var tip := MeshInstance3D.new()
		tip.mesh = tip_mesh
		tip.material_override = _leaf_mat
		tip.position = Vector3(0.0, 1.73, 0.0)
		tree.add_child(tip)

		add_child(tree)


func _build_sun() -> void:
	var sun_mat := StandardMaterial3D.new()
	sun_mat.albedo_color = Color(1.0, 0.97, 0.78)
	sun_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sun_mat.emission_enabled = true
	sun_mat.emission = Color(1.0, 0.95, 0.72)
	sun_mat.emission_energy_multiplier = 1.4

	var sun_mesh := SphereMesh.new()
	sun_mesh.radius = 3.4
	sun_mesh.height = 6.8
	sun_mesh.radial_segments = 24
	sun_mesh.rings = 16

	_sun_node = MeshInstance3D.new()
	_sun_node.mesh = sun_mesh
	_sun_node.material_override = sun_mat
	_sun_node.position = Vector3(6.5, 2.4, -26.0)
	add_child(_sun_node)


func _build_clouds() -> void:
	var cloud_mat := StandardMaterial3D.new()
	cloud_mat.albedo_color = Color(0.99, 0.99, 1.0)
	cloud_mat.roughness = 0.94
	cloud_mat.emission_enabled = true
	cloud_mat.emission = Color(0.96, 0.98, 1.0)
	cloud_mat.emission_energy_multiplier = 0.28

	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 1.0
	puff_mesh.height = 1.65
	puff_mesh.radial_segments = 16
	puff_mesh.rings = 10

	var rng := RandomNumberGenerator.new()
	rng.seed = 4207

	for i in 12:
		var cloud := Node3D.new()
		var base_x: float = rng.randf_range(-24.0, 24.0)
		var base_y: float = rng.randf_range(2.0, 34.0)
		var base_z: float = rng.randf_range(-24.0, -14.0)
		cloud.position = Vector3(base_x, base_y, base_z)

		var puff_count: int = rng.randi_range(3, 5)
		for p in puff_count:
			var puff := MeshInstance3D.new()
			puff.mesh = puff_mesh
			puff.material_override = cloud_mat
			var p_scale: float = rng.randf_range(0.9, 1.75)
			puff.scale = Vector3(p_scale * 1.25, p_scale * 0.85, p_scale * 0.9)
			puff.position = Vector3((float(p) - float(puff_count - 1) * 0.5) * 1.20, rng.randf_range(-0.18, 0.42), rng.randf_range(-0.25, 0.25))
			cloud.add_child(puff)

		add_child(cloud)
		_clouds.append(cloud)
		_cloud_speeds.append(rng.randf_range(0.22, 0.65))
