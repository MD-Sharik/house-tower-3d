class_name HouseBlock
extends Node3D
## Procedural 3D soft-clay house floor block with rounded corners, recessed parapet roof, and arched windows with sills.

const ROOF_RATIO: float = 0.24
const ROOF_OVERHANG: float = 0.055
const PARAPET_HEIGHT: float = 0.065
const WINDOW_WIDTH: float = 0.44
const TWO_WINDOW_MIN_WIDTH: float = 1.50
const ONE_WINDOW_MIN_WIDTH: float = 0.70

static var _shared_initialized: bool = false
static var _frame_box_mesh: BoxMesh
static var _frame_arch_mesh: CylinderMesh
static var _glass_box_mesh: BoxMesh
static var _glass_arch_mesh: CylinderMesh
static var _muntin_v_mesh: BoxMesh
static var _muntin_h_mesh: BoxMesh
static var _sill_mesh: BoxMesh
static var _white_mat: StandardMaterial3D
static var _glass_mat: StandardMaterial3D

var block_size: Vector3 = Vector3(2.8, 1.35, 2.8)
var wall_color: Color = Color(0.94, 0.44, 0.42)
var roof_color: Color = Color(0.92, 0.76, 0.56)
var is_base_block: bool = false

var _wall_mat: StandardMaterial3D
var _roof_mat: StandardMaterial3D
var _roof_deck_mat: StandardMaterial3D
var _geometry_root: Node3D
var _windows_root: Node3D


static func _ensure_shared_resources() -> void:
	if _shared_initialized:
		return
	_shared_initialized = true

	_white_mat = StandardMaterial3D.new()
	_white_mat.albedo_color = Color(0.97, 0.98, 1.0)
	_white_mat.roughness = 0.62

	_glass_mat = StandardMaterial3D.new()
	_glass_mat.albedo_color = Color(0.42, 0.70, 0.95)
	_glass_mat.roughness = 0.24
	_glass_mat.metallic = 0.05

	_frame_box_mesh = BoxMesh.new()
	_frame_box_mesh.size = Vector3(WINDOW_WIDTH, 0.34, 0.045)

	_frame_arch_mesh = CylinderMesh.new()
	_frame_arch_mesh.top_radius = WINDOW_WIDTH * 0.5
	_frame_arch_mesh.bottom_radius = WINDOW_WIDTH * 0.5
	_frame_arch_mesh.height = 0.045
	_frame_arch_mesh.radial_segments = 16

	_glass_box_mesh = BoxMesh.new()
	_glass_box_mesh.size = Vector3(WINDOW_WIDTH * 0.78, 0.29, 0.048)

	_glass_arch_mesh = CylinderMesh.new()
	_glass_arch_mesh.top_radius = WINDOW_WIDTH * 0.39
	_glass_arch_mesh.bottom_radius = WINDOW_WIDTH * 0.39
	_glass_arch_mesh.height = 0.048
	_glass_arch_mesh.radial_segments = 16

	_muntin_v_mesh = BoxMesh.new()
	_muntin_v_mesh.size = Vector3(0.036, 0.46, 0.052)

	_muntin_h_mesh = BoxMesh.new()
	_muntin_h_mesh.size = Vector3(WINDOW_WIDTH * 0.80, 0.036, 0.052)

	_sill_mesh = BoxMesh.new()
	_sill_mesh.size = Vector3(WINDOW_WIDTH + 0.08, 0.065, 0.095)


func _init() -> void:
	_ensure_shared_resources()

	_wall_mat = StandardMaterial3D.new()
	_wall_mat.roughness = 0.78

	_roof_mat = StandardMaterial3D.new()
	_roof_mat.roughness = 0.76

	_roof_deck_mat = StandardMaterial3D.new()
	_roof_deck_mat.roughness = 0.84

	_geometry_root = Node3D.new()
	add_child(_geometry_root)

	_windows_root = Node3D.new()
	add_child(_windows_root)


func setup(p_size: Vector3, p_wall_color: Color, p_show_windows: bool = true, p_roof_color: Color = Color(0.92, 0.76, 0.56), p_is_base: bool = false) -> void:
	block_size = p_size
	wall_color = p_wall_color
	roof_color = p_roof_color
	is_base_block = p_is_base

	_wall_mat.albedo_color = wall_color
	_roof_mat.albedo_color = roof_color
	_roof_deck_mat.albedo_color = roof_color.darkened(0.10)

	var roof_h: float = minf(block_size.y * ROOF_RATIO, 0.34)
	var wall_h: float = maxf(block_size.y - roof_h, 0.1)

	_rebuild_geometry(wall_h, roof_h)
	_rebuild_windows(wall_h, -roof_h * 0.5, p_show_windows)


func update_dimensions(p_size: Vector3, p_show_windows: bool = true) -> void:
	setup(p_size, wall_color, p_show_windows, roof_color, is_base_block)


func play_perfect_flash() -> void:
	var orig_color: Color = wall_color
	var flash_color: Color = orig_color.lerp(Color.WHITE, 0.55)
	_wall_mat.albedo_color = flash_color
	var tween := create_tween()
	tween.tween_property(_wall_mat, "albedo_color", orig_color, 0.28).set_ease(Tween.EASE_OUT)


func _rebuild_geometry(wall_h: float, roof_h: float) -> void:
	for child in _geometry_root.get_children():
		child.queue_free()

	var wall_y: float = -roof_h * 0.5
	var wall_radius: float = clampf(minf(block_size.x, block_size.z) * 0.22, 0.015, 0.085)
	_add_rounded_box(_geometry_root, Vector3(block_size.x, wall_h, block_size.z), Vector3(0.0, wall_y, 0.0), wall_radius, _wall_mat)

	# Roof cornice slightly overhangs the wall when block isn't razor thin
	var oh_x: float = ROOF_OVERHANG if block_size.x > 0.35 else 0.01
	var oh_z: float = ROOF_OVERHANG if block_size.z > 0.35 else 0.01
	var roof_w: float = block_size.x + oh_x * 2.0
	var roof_d: float = block_size.z + oh_z * 2.0
	var base_roof_h: float = maxf(roof_h - PARAPET_HEIGHT, 0.08)
	var roof_y: float = wall_h * 0.5 - PARAPET_HEIGHT * 0.5
	var roof_radius: float = clampf(minf(roof_w, roof_d) * 0.22, 0.015, 0.095)

	_add_rounded_box(_geometry_root, Vector3(roof_w, base_roof_h, roof_d), Vector3(0.0, roof_y, 0.0), roof_radius, _roof_mat)

	# Recessed rooftop parapet border + shaded inner terrace deck
	var rim_t: float = maxf(roof_radius, 0.04)
	if roof_w > rim_t * 2.6 and roof_d > rim_t * 2.6:
		var rim_y: float = roof_y + base_roof_h * 0.5 + PARAPET_HEIGHT * 0.5
		var inner_w: float = roof_w - rim_t * 2.0
		var inner_d: float = roof_d - rim_t * 2.0

		var deck_mesh := BoxMesh.new()
		deck_mesh.size = Vector3(inner_w, 0.02, inner_d)
		var deck := MeshInstance3D.new()
		deck.mesh = deck_mesh
		deck.material_override = _roof_deck_mat
		deck.position = Vector3(0.0, roof_y + base_roof_h * 0.5 + 0.005, 0.0)
		_geometry_root.add_child(deck)

		var bar_x_mesh := BoxMesh.new()
		bar_x_mesh.size = Vector3(inner_w, PARAPET_HEIGHT, rim_t)
		var bar_z_mesh := BoxMesh.new()
		bar_z_mesh.size = Vector3(rim_t, PARAPET_HEIGHT, inner_d)

		for z_sign in [-1.0, 1.0]:
			var bx := MeshInstance3D.new()
			bx.mesh = bar_x_mesh
			bx.material_override = _roof_mat
			bx.position = Vector3(0.0, rim_y, z_sign * (roof_d * 0.5 - rim_t * 0.5))
			_geometry_root.add_child(bx)

		for x_sign in [-1.0, 1.0]:
			var bz := MeshInstance3D.new()
			bz.mesh = bar_z_mesh
			bz.material_override = _roof_mat
			bz.position = Vector3(x_sign * (roof_w * 0.5 - rim_t * 0.5), rim_y, 0.0)
			_geometry_root.add_child(bz)

		var corner_mesh := CylinderMesh.new()
		corner_mesh.top_radius = roof_radius
		corner_mesh.bottom_radius = roof_radius
		corner_mesh.height = PARAPET_HEIGHT
		corner_mesh.radial_segments = 10
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var corner := MeshInstance3D.new()
				corner.mesh = corner_mesh
				corner.material_override = _roof_mat
				corner.position = Vector3(sx * (roof_w * 0.5 - roof_radius), rim_y, sz * (roof_d * 0.5 - roof_radius))
				_geometry_root.add_child(corner)

	# Cozy stone plinth + entrance steps on the starter ground house
	if is_base_block:
		var plinth_h: float = 0.28
		var plinth_y: float = -block_size.y * 0.5 + plinth_h * 0.5 + 0.42
		_add_rounded_box(_geometry_root, Vector3(block_size.x + 0.16, plinth_h, block_size.z + 0.16), Vector3(0.0, plinth_y, 0.0), 0.10, _roof_deck_mat)

		# Miniature 4-step staircase on +Z front-right
		for s in 4:
			var step_mesh := BoxMesh.new()
			var step_d: float = 0.18
			var step_h: float = 0.085
			step_mesh.size = Vector3(0.58, step_h * float(4 - s), step_d)
			var step_inst := MeshInstance3D.new()
			step_inst.mesh = step_mesh
			step_inst.material_override = _roof_mat
			step_inst.position = Vector3(
				0.55,
				plinth_y - plinth_h * 0.5 + (step_h * float(4 - s)) * 0.5,
				block_size.z * 0.5 + 0.14 + float(s) * step_d
			)
			_geometry_root.add_child(step_inst)


func _add_rounded_box(parent: Node3D, size: Vector3, pos: Vector3, radius: float, mat: Material) -> void:
	var r: float = minf(radius, minf(size.x, size.z) * 0.45)
	var holder := Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	if r <= 0.02 or size.x <= 0.08 or size.z <= 0.08:
		var fallback := BoxMesh.new()
		fallback.size = size
		var m := MeshInstance3D.new()
		m.mesh = fallback
		m.material_override = mat
		holder.add_child(m)
		return

	var box_x := BoxMesh.new()
	box_x.size = Vector3(size.x - r * 2.0, size.y, size.z)
	var mx := MeshInstance3D.new()
	mx.mesh = box_x
	mx.material_override = mat
	holder.add_child(mx)

	var box_z := BoxMesh.new()
	box_z.size = Vector3(size.x, size.y, size.z - r * 2.0)
	var mz := MeshInstance3D.new()
	mz.mesh = box_z
	mz.material_override = mat
	holder.add_child(mz)

	var cyl_mesh := CylinderMesh.new()
	cyl_mesh.top_radius = r
	cyl_mesh.bottom_radius = r
	cyl_mesh.height = size.y
	cyl_mesh.radial_segments = 10

	var cx: float = size.x * 0.5 - r
	var cz: float = size.z * 0.5 - r
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var cyl := MeshInstance3D.new()
			cyl.mesh = cyl_mesh
			cyl.material_override = mat
			cyl.position = Vector3(sx * cx, 0.0, sz * cz)
			holder.add_child(cyl)


func _rebuild_windows(wall_h: float, wall_center_y: float, show_windows: bool) -> void:
	for child in _windows_root.get_children():
		child.queue_free()

	if not show_windows or wall_h < 0.65:
		return

	var win_y: float = wall_center_y + (0.14 if is_base_block else wall_h * 0.02)

	_populate_face_windows(block_size.x, block_size.z * 0.5, win_y, 0.0)
	_populate_face_windows(block_size.x, block_size.z * 0.5, win_y, PI)
	_populate_face_windows(block_size.z, block_size.x * 0.5, win_y, PI * 0.5)
	_populate_face_windows(block_size.z, block_size.x * 0.5, win_y, -PI * 0.5)


func _populate_face_windows(face_width: float, face_dist: float, win_y: float, yaw: float) -> void:
	var offsets: Array[float] = []
	if face_width >= TWO_WINDOW_MIN_WIDTH:
		var spread: float = minf(face_width * 0.22, 0.64)
		offsets.append(-spread)
		offsets.append(spread)
	elif face_width >= ONE_WINDOW_MIN_WIDTH:
		offsets.append(0.0)
	else:
		return

	var dir_x: float = sin(yaw)
	var dir_z: float = cos(yaw)
	var right_x: float = cos(yaw)
	var right_z: float = -sin(yaw)

	for offset in offsets:
		var win_node := _create_window_node()
		win_node.position = Vector3(
			dir_x * face_dist + right_x * offset,
			win_y,
			dir_z * face_dist + right_z * offset
		)
		win_node.rotation.y = yaw
		_windows_root.add_child(win_node)


func _create_window_node() -> Node3D:
	var root := Node3D.new()

	var frame_box := MeshInstance3D.new()
	frame_box.mesh = _frame_box_mesh
	frame_box.material_override = _white_mat
	frame_box.position = Vector3(0.0, -0.09, 0.012)
	root.add_child(frame_box)

	var frame_arch := MeshInstance3D.new()
	frame_arch.mesh = _frame_arch_mesh
	frame_arch.material_override = _white_mat
	frame_arch.position = Vector3(0.0, 0.08, 0.012)
	frame_arch.rotation_degrees.x = 90.0
	root.add_child(frame_arch)

	var glass_box := MeshInstance3D.new()
	glass_box.mesh = _glass_box_mesh
	glass_box.material_override = _glass_mat
	glass_box.position = Vector3(0.0, -0.09, 0.017)
	root.add_child(glass_box)

	var glass_arch := MeshInstance3D.new()
	glass_arch.mesh = _glass_arch_mesh
	glass_arch.material_override = _glass_mat
	glass_arch.position = Vector3(0.0, 0.08, 0.017)
	glass_arch.rotation_degrees.x = 90.0
	root.add_child(glass_arch)

	var muntin_v := MeshInstance3D.new()
	muntin_v.mesh = _muntin_v_mesh
	muntin_v.material_override = _white_mat
	muntin_v.position = Vector3(0.0, 0.0, 0.022)
	root.add_child(muntin_v)

	var muntin_h := MeshInstance3D.new()
	muntin_h.mesh = _muntin_h_mesh
	muntin_h.material_override = _white_mat
	muntin_h.position = Vector3(0.0, 0.03, 0.022)
	root.add_child(muntin_h)

	# Warm tan windowsill ledge under each window
	var sill := MeshInstance3D.new()
	sill.mesh = _sill_mesh
	sill.material_override = _roof_mat
	sill.position = Vector3(0.0, -0.275, 0.034)
	root.add_child(sill)

	return root
