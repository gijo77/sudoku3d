extends Node3D
## The 3D world rendered inside a SubViewport: environment, light with soft
## shadows, orbit camera and board. Emits `cell_tapped` after picking.

signal cell_tapped(idx: int)

const Board := preload("res://scripts/board3d/board_view_3d.gd")
const Orbit := preload("res://scripts/board3d/orbit_camera.gd")
const CubeBoard := preload("res://scripts/board3d/cube_board_view.gd")
const VariantBoard := preload("res://scripts/board3d/variant_board_view.gd")


## Set before adding to the tree: true shows the 4x4x4 Cube Sudoku board.
var cube := false
## Set before adding to the tree for Killer / Diagonal / 6 x 6 (a Variant rules instance).
var variant = null
var board
var rig

func _ready() -> void:
	var BG_COLOR: Color = ThemeManager.bay_color()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BG_COLOR
	if Settings.quality_high and not ThemeManager.is_light() and not ThemeManager.is_pop():
		env.glow_enabled = true
		env.glow_intensity = 0.7
		env.glow_bloom = 0.05
		env.glow_hdr_threshold = 0.9
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.45
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -30, 0)
	sun.light_energy = 0.7
	sun.shadow_enabled = Settings.quality_high
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)

	# Floor that catches the board's soft shadow, same colour as the background.
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	floor_mesh.mesh = plane
	floor_mesh.position.y = -6.0 if cube else -0.55   # cube layers reach down to y = -4
	var fm := StandardMaterial3D.new()
	fm.albedo_color = BG_COLOR
	# unshaded so the floor matches the glass bay around the 3D view exactly
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.roughness = 1.0
	floor_mesh.material_override = fm
	add_child(floor_mesh)

	if variant != null:
		board = VariantBoard.new()
		board.rules = variant
	else:
		board = CubeBoard.new() if cube else Board.new()
	add_child(board)
	rig = Orbit.new()
	if cube:
		rig.default_pitch = 46.0
		rig.default_dist = 15.0
	elif variant != null and variant.N == 6:
		rig.default_dist *= 0.72
	add_child(rig)
	rig.tapped.connect(_on_tapped)

func _on_tapped(pos: Vector2) -> void:
	var idx: int = board.pick(rig.camera, pos)
	if idx >= 0:
		cell_tapped.emit(idx)

# --- View API shared with the 2D board (forwarded to the board) -------------

func set_state(model, selected: int) -> void:
	board.set_state(model, selected)

func play_result(result: int, idx: int) -> void:
	board.play_result(result, idx)

func play_wave(cells: Array, origin: int) -> void:
	board.play_wave(cells, origin)

func play_win() -> void:
	board.play_win()
