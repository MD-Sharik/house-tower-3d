extends Node3D
## Main controller for House Tower 3D: stacking, slicing, themes, screens, mobile safe-area, and haptics.

const HouseBlockScript = preload("res://scripts/house_block.gd")
const FallingPieceScript = preload("res://scripts/falling_piece.gd")
const SceneryScript = preload("res://scripts/scenery.gd")
const SoundFXScript = preload("res://scripts/sound_fx.gd")
const GameThemesScript = preload("res://scripts/game_themes.gd")
const AdManagerScript = preload("res://scripts/ad_manager.gd")

const ICON_SOUND_ON: Texture2D = preload("res://assets/ui/icon_sound_on.svg")
const ICON_SOUND_OFF: Texture2D = preload("res://assets/ui/icon_sound_off.svg")

const INITIAL_SIZE: Vector3 = Vector3(2.8, 1.35, 2.8)
const BASE_SIZE: Vector3 = Vector3(2.8, 2.60, 2.8)
const BASE_BOTTOM_Y: float = -0.80
const SWING_RANGE: float = 3.8
const BASE_SPEED: float = 4.2
const SPEED_STEP: float = 0.085
const MAX_SPEED: float = 8.4
const PERFECT_TOLERANCE: float = 0.095
const MIN_SURVIVAL_SIZE: float = 0.10
const STREAK_WIDEN_THRESHOLD: int = 5
const WIDEN_AMOUNT: float = 0.20
const SAVE_PATH: String = "user://house_tower_save.cfg"

enum GameState {
	MENU,
	PLAYING,
	PAUSED,
	GAME_OVER,
}

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var camera_rig: Node3D = $CameraRig
@onready var camera: Camera3D = $CameraRig/Camera3D
@onready var tower_root: Node3D = $TowerRoot
@onready var debris_root: Node3D = $DebrisRoot
@onready var scenery: SceneryScript = $Scenery
@onready var sound_fx: SoundFXScript = $SoundFX
@onready var ad_manager: AdManagerScript = $AdManager

# HUD References
@onready var hud_root: Control = $CanvasLayer/HUD
@onready var top_bar: MarginContainer = $CanvasLayer/HUD/TopBar
@onready var score_label: Label = $CanvasLayer/HUD/TopBar/HBox/ScoreBox/ScoreLabel
@onready var floor_info_label: Label = $CanvasLayer/HUD/TopBar/HBox/ScoreBox/FloorInfoLabel
@onready var area_bar: ProgressBar = $CanvasLayer/HUD/TopBar/HBox/ScoreBox/AreaBar
@onready var pause_button: Button = $CanvasLayer/HUD/TopBar/HBox/PauseButton
@onready var mute_button: Button = $CanvasLayer/HUD/TopBar/HBox/MuteButton
@onready var combo_label: Label = $CanvasLayer/HUD/ComboLabel

# Splash & Screen Overlays
@onready var splash_overlay: Control = $CanvasLayer/SplashIntroOverlay
@onready var start_panel: Control = $CanvasLayer/StartOverlay
@onready var start_top_margin: MarginContainer = $CanvasLayer/StartOverlay/Layout/TopMargin
@onready var start_bottom_margin: MarginContainer = $CanvasLayer/StartOverlay/Layout/BottomMargin
@onready var start_best_label: Label = $CanvasLayer/StartOverlay/Layout/BottomMargin/Card/VBox/StatsPill/BestLabel
@onready var play_button: Button = $CanvasLayer/StartOverlay/Layout/BottomMargin/Card/VBox/PlayButton
@onready var themes_button: Button = $CanvasLayer/StartOverlay/Layout/BottomMargin/Card/VBox/ActionRow/ThemesButton
@onready var howto_button: Button = $CanvasLayer/StartOverlay/Layout/BottomMargin/Card/VBox/ActionRow/HowToButton
@onready var settings_button: Button = $CanvasLayer/StartOverlay/Layout/BottomMargin/Card/VBox/ActionRow/SettingsButton

@onready var themes_panel: Control = $CanvasLayer/ThemesOverlay
@onready var themes_list: VBoxContainer = $CanvasLayer/ThemesOverlay/CenterBox/Card/VBox/ThemeList
@onready var themes_close_button: Button = $CanvasLayer/ThemesOverlay/CenterBox/Card/VBox/CloseButton

@onready var howto_panel: Control = $CanvasLayer/HowToOverlay
@onready var howto_close_button: Button = $CanvasLayer/HowToOverlay/CenterBox/Card/VBox/CloseButton

@onready var settings_panel: Control = $CanvasLayer/SettingsOverlay
@onready var settings_sound_btn: Button = $CanvasLayer/SettingsOverlay/CenterBox/Card/VBox/SoundToggle
@onready var settings_haptics_btn: Button = $CanvasLayer/SettingsOverlay/CenterBox/Card/VBox/HapticsToggle
@onready var settings_close_btn: Button = $CanvasLayer/SettingsOverlay/CenterBox/Card/VBox/CloseButton

@onready var pause_panel: Control = $CanvasLayer/PauseOverlay
@onready var pause_resume_btn: Button = $CanvasLayer/PauseOverlay/CenterBox/Card/VBox/ResumeButton
@onready var pause_restart_btn: Button = $CanvasLayer/PauseOverlay/CenterBox/Card/VBox/RestartButton
@onready var pause_sound_btn: Button = $CanvasLayer/PauseOverlay/CenterBox/Card/VBox/ToggleRow/SoundBtn
@onready var pause_haptics_btn: Button = $CanvasLayer/PauseOverlay/CenterBox/Card/VBox/ToggleRow/HapticsBtn
@onready var pause_home_btn: Button = $CanvasLayer/PauseOverlay/CenterBox/Card/VBox/HomeButton

@onready var game_over_panel: Control = $CanvasLayer/GameOverOverlay
@onready var game_over_center: CenterContainer = $CanvasLayer/GameOverOverlay/CenterBox
@onready var final_score_label: Label = $CanvasLayer/GameOverOverlay/CenterBox/Card/VBox/FinalScoreLabel
@onready var new_best_badge: Label = $CanvasLayer/GameOverOverlay/CenterBox/Card/VBox/NewBestLabel
@onready var stat_floors_val: Label = $CanvasLayer/GameOverOverlay/CenterBox/Card/VBox/StatsGrid/FloorsBox/Val
@onready var stat_best_val: Label = $CanvasLayer/GameOverOverlay/CenterBox/Card/VBox/StatsGrid/BestBox/Val
@onready var stat_streak_val: Label = $CanvasLayer/GameOverOverlay/CenterBox/Card/VBox/StatsGrid/StreakBox/Val
@onready var stat_area_val: Label = $CanvasLayer/GameOverOverlay/CenterBox/Card/VBox/StatsGrid/AreaBox/Val
@onready var revive_button: Button = $CanvasLayer/GameOverOverlay/CenterBox/Card/VBox/ReviveButton
@onready var double_score_button: Button = $CanvasLayer/GameOverOverlay/CenterBox/Card/VBox/DoubleScoreButton
@onready var restart_button: Button = $CanvasLayer/GameOverOverlay/CenterBox/Card/VBox/ButtonRow/RestartButton
@onready var home_button: Button = $CanvasLayer/GameOverOverlay/CenterBox/Card/VBox/ButtonRow/HomeButton

var _state: GameState = GameState.MENU
var _score: int = 0
var _best_score: int = 0
var _best_streak_record: int = 0
var _floor_count: int = 0
var _placed_floors: int = 0
var _perfect_streak: int = 0
var _max_streak: int = 0
var _current_top_y: float = 0.0
var _current_size: Vector3 = INITIAL_SIZE
var _prev_block: HouseBlockScript = null
var _active_block: HouseBlockScript = null
var _active_axis: int = 0
var _swing_pos: float = -SWING_RANGE
var _swing_dir: float = 1.0
var _target_rig_y: float = 2.6
var _target_cam_pos: Vector3 = Vector3(8.2, 4.2, 8.2)
var _game_over_cooldown: float = 0.0
var _combo_tween: Tween
var _score_tween: Tween
var _splash_tween: Tween
var _last_drop_msec: int = -1000
var _haptics_enabled: bool = true
var _theme_index: int = 0
var _theme_buttons: Array[Button] = []
var _revived_this_run: bool = false
var _doubled_this_run: bool = false
var _watched_rewarded_this_run: bool = false
var _banner_canvas_height: float = 72.0


func _ready() -> void:
	get_tree().set_quit_on_go_back(false)
	_load_save()
	scenery.build_scenery()
	_build_theme_buttons()
	_apply_theme(_theme_index)
	_wire_ui_signals()
	_sync_audio_and_haptics_ui()
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_setup_menu_preview_tower()
	_show_menu()
	_play_splash_intro()


func _wire_ui_signals() -> void:
	pause_button.pressed.connect(_on_pause_pressed)
	mute_button.pressed.connect(_on_mute_pressed)

	play_button.pressed.connect(_start_game)
	themes_button.pressed.connect(func() -> void: _open_modal(themes_panel))
	howto_button.pressed.connect(func() -> void: _open_modal(howto_panel))
	settings_button.pressed.connect(func() -> void: _open_modal(settings_panel))

	themes_close_button.pressed.connect(_close_modals)
	howto_close_button.pressed.connect(_close_modals)
	settings_close_btn.pressed.connect(_close_modals)
	settings_sound_btn.pressed.connect(_on_mute_pressed)
	settings_haptics_btn.pressed.connect(_on_haptics_pressed)

	pause_resume_btn.pressed.connect(_on_resume_pressed)
	pause_restart_btn.pressed.connect(_on_restart_pressed)
	pause_sound_btn.pressed.connect(_on_mute_pressed)
	pause_haptics_btn.pressed.connect(_on_haptics_pressed)
	pause_home_btn.pressed.connect(_on_home_pressed)

	revive_button.pressed.connect(_on_revive_pressed)
	double_score_button.pressed.connect(_on_double_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	home_button.pressed.connect(_on_home_pressed)

	ad_manager.banner_height_changed.connect(_on_banner_height_changed)
	ad_manager.reward_revive_earned.connect(_on_revive_reward_earned)
	ad_manager.reward_double_earned.connect(_on_double_reward_earned)
	ad_manager.reward_cancelled.connect(_on_reward_cancelled)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if themes_panel.visible or howto_panel.visible or settings_panel.visible:
			_close_modals()
		elif _state == GameState.PLAYING:
			_on_pause_pressed()
		elif _state == GameState.PAUSED:
			_on_resume_pressed()
		elif _state == GameState.GAME_OVER:
			_on_home_pressed()
		else:
			get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_data()
		if _state == GameState.PLAYING:
			_on_pause_pressed()


func _process(delta: float) -> void:
	camera_rig.position.y = lerpf(camera_rig.position.y, _target_rig_y, 1.0 - exp(-5.5 * delta))
	camera.position = camera.position.lerp(_target_cam_pos, 1.0 - exp(-4.5 * delta))
	camera.look_at(camera_rig.position + Vector3(0.0, 0.35, 0.0), Vector3.UP)
	scenery.update_camera_height(camera_rig.position.y)

	if _state == GameState.MENU:
		camera_rig.rotation.y += delta * 0.22
	elif _state == GameState.PLAYING and _active_block != null:
		camera_rig.rotation.y = lerpf(camera_rig.rotation.y, 0.0, 1.0 - exp(-8.0 * delta))
		var speed: float = minf(BASE_SPEED + float(_floor_count) * SPEED_STEP, MAX_SPEED)
		_swing_pos += _swing_dir * speed * delta
		if _swing_pos >= SWING_RANGE:
			_swing_pos = SWING_RANGE
			_swing_dir = -1.0
		elif _swing_pos <= -SWING_RANGE:
			_swing_pos = -SWING_RANGE
			_swing_dir = 1.0

		var prev_pos: Vector3 = _prev_block.position
		if _active_axis == 0:
			_active_block.position.x = prev_pos.x + _swing_pos
		else:
			_active_block.position.z = prev_pos.z + _swing_pos
	elif _state == GameState.GAME_OVER:
		_game_over_cooldown = maxf(_game_over_cooldown - delta, 0.0)
		camera_rig.rotation.y += delta * 0.16


func _unhandled_input(event: InputEvent) -> void:
	var triggered: bool = false
	if event.is_action_pressed("drop_block"):
		triggered = true
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and touch.index == 0:
			triggered = true
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device != InputEvent.DEVICE_ID_EMULATION and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			triggered = true

	if not triggered:
		return

	if splash_overlay.visible:
		_dismiss_splash_immediately()
		get_viewport().set_input_as_handled()
		return

	if themes_panel.visible or howto_panel.visible or settings_panel.visible:
		return

	var now_msec: int = Time.get_ticks_msec()
	if now_msec - _last_drop_msec < 80:
		return
	_last_drop_msec = now_msec

	if _state == GameState.PLAYING:
		get_viewport().set_input_as_handled()
		_place_active_block()
	elif _state == GameState.MENU and event.is_action_pressed("drop_block"):
		get_viewport().set_input_as_handled()
		_start_game()
	elif _state == GameState.GAME_OVER and event.is_action_pressed("drop_block") and _game_over_cooldown <= 0.0:
		get_viewport().set_input_as_handled()
		_on_restart_pressed()


func _play_splash_intro() -> void:
	splash_overlay.visible = true
	splash_overlay.modulate.a = 1.0
	_splash_tween = create_tween()
	_splash_tween.tween_interval(0.75)
	_splash_tween.tween_property(splash_overlay, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)
	_splash_tween.chain().tween_callback(func() -> void: splash_overlay.visible = false)


func _dismiss_splash_immediately() -> void:
	if _splash_tween != null and _splash_tween.is_valid():
		_splash_tween.kill()
	splash_overlay.visible = false


func _setup_menu_preview_tower() -> void:
	_clear_tower()
	var theme: Dictionary = GameThemesScript.get_theme(_theme_index)
	var palette: Array = theme["palette"]
	var roof_col: Color = theme["roof"]

	var base := HouseBlockScript.new()
	base.setup(BASE_SIZE, palette[0], true, roof_col, true)
	base.position = Vector3(0.0, BASE_BOTTOM_Y + BASE_SIZE.y * 0.5, 0.0)
	tower_root.add_child(base)

	var top_y: float = BASE_BOTTOM_Y + BASE_SIZE.y
	var preview_offsets: Array[Vector2] = [Vector2(0.18, 0.0), Vector2(-0.14, 0.12), Vector2(0.06, -0.08)]
	for i in preview_offsets.size():
		var f := HouseBlockScript.new()
		var p_size := Vector3(2.8 - float(i) * 0.28, INITIAL_SIZE.y, 2.8 - float(i) * 0.22)
		f.setup(p_size, palette[(i + 1) % palette.size()], true, roof_col)
		f.position = Vector3(preview_offsets[i].x, top_y + INITIAL_SIZE.y * 0.5, preview_offsets[i].y)
		tower_root.add_child(f)
		top_y += INITIAL_SIZE.y

	_target_rig_y = top_y * 0.55
	_target_cam_pos = Vector3(8.4, 4.3, 8.4)
	camera_rig.position.y = _target_rig_y
	camera.position = _target_cam_pos


func _clear_tower() -> void:
	for child in tower_root.get_children():
		child.queue_free()
	for child in debris_root.get_children():
		child.queue_free()


func _setup_new_tower() -> void:
	_clear_tower()

	_score = 0
	_floor_count = 0
	_placed_floors = 0
	_perfect_streak = 0
	_max_streak = 0
	_revived_this_run = false
	_doubled_this_run = false
	_watched_rewarded_this_run = false
	_current_size = INITIAL_SIZE
	_active_axis = 0
	_active_block = null

	var theme: Dictionary = GameThemesScript.get_theme(_theme_index)
	var palette: Array = theme["palette"]
	var roof_col: Color = theme["roof"]

	var base := HouseBlockScript.new()
	base.setup(BASE_SIZE, palette[0], true, roof_col, true)
	base.position = Vector3(0.0, BASE_BOTTOM_Y + BASE_SIZE.y * 0.5, 0.0)
	tower_root.add_child(base)

	_prev_block = base
	_current_top_y = BASE_BOTTOM_Y + BASE_SIZE.y
	_target_rig_y = _current_top_y + 0.9
	_target_cam_pos = Vector3(8.2, 4.2, 8.2)
	camera_rig.position.y = _target_rig_y
	camera_rig.rotation.y = 0.0
	camera.position = _target_cam_pos

	_update_hud()


func _show_menu() -> void:
	_state = GameState.MENU
	hud_root.visible = false
	start_panel.visible = true
	pause_panel.visible = false
	game_over_panel.visible = false
	_close_modals()
	combo_label.visible = false
	start_best_label.text = "BEST: %d   •   STREAK: %d" % [_best_score, _best_streak_record]


func _start_game() -> void:
	_dismiss_splash_immediately()
	_close_modals()
	_setup_new_tower()
	_state = GameState.PLAYING
	hud_root.visible = true
	start_panel.visible = false
	pause_panel.visible = false
	game_over_panel.visible = false
	_spawn_next_block()


func _spawn_next_block() -> void:
	_floor_count += 1
	_active_axis = (_floor_count - 1) % 2
	_swing_dir = 1.0 if (_floor_count % 2 == 1) else -1.0
	_swing_pos = -_swing_dir * SWING_RANGE

	var theme: Dictionary = GameThemesScript.get_theme(_theme_index)
	var palette: Array = theme["palette"]
	var roof_col: Color = theme["roof"]
	var color_idx: int = _floor_count % palette.size()

	var block := HouseBlockScript.new()
	block.setup(_current_size, palette[color_idx], true, roof_col)

	var spawn_y: float = _current_top_y + _current_size.y * 0.5
	var prev_pos: Vector3 = _prev_block.position
	block.position = Vector3(prev_pos.x, spawn_y, prev_pos.z)
	if _active_axis == 0:
		block.position.x += _swing_pos
	else:
		block.position.z += _swing_pos

	tower_root.add_child(block)
	_active_block = block

	_target_rig_y = _current_top_y + 1.25
	_update_hud()


func _place_active_block() -> void:
	if _active_block == null or _prev_block == null:
		return

	var placed: HouseBlockScript = _active_block
	_active_block = null

	var prev_pos: Vector3 = _prev_block.position
	var delta: float = (placed.position.x - prev_pos.x) if _active_axis == 0 else (placed.position.z - prev_pos.z)

	# 1. Perfect Alignment
	if absf(delta) <= PERFECT_TOLERANCE:
		if _active_axis == 0:
			placed.position.x = prev_pos.x
		else:
			placed.position.z = prev_pos.z

		_perfect_streak += 1
		_max_streak = maxi(_max_streak, _perfect_streak)

		var widened: bool = false
		if _perfect_streak >= STREAK_WIDEN_THRESHOLD:
			if _active_axis == 0 and _current_size.x < INITIAL_SIZE.x:
				_current_size.x = minf(_current_size.x + WIDEN_AMOUNT, INITIAL_SIZE.x)
				placed.update_dimensions(_current_size, true)
				widened = true
			elif _active_axis == 1 and _current_size.z < INITIAL_SIZE.z:
				_current_size.z = minf(_current_size.z + WIDEN_AMOUNT, INITIAL_SIZE.z)
				placed.update_dimensions(_current_size, true)
				widened = true

		placed.play_perfect_flash()
		_spawn_perfect_ring(placed.position, _current_size)

		var bonus: int = mini(_perfect_streak - 1, 4)
		_score += 1 + bonus
		_placed_floors += 1
		_current_top_y += _current_size.y
		_prev_block = placed

		if widened:
			sound_fx.play_widen()
			_haptic(28)
			_show_combo_popup("PERFECT x%d! +SIZE" % _perfect_streak, Color(1.0, 0.92, 0.35))
		else:
			sound_fx.play_perfect(_perfect_streak)
			_haptic(15)
			var msg: String = "PERFECT!" if _perfect_streak == 1 else "PERFECT x%d!" % _perfect_streak
			_show_combo_popup(msg, Color(1.0, 1.0, 1.0))

		_pop_score()
		_spawn_next_block()
		return

	# 2. Misaligned -> slice off overhang
	_perfect_streak = 0
	var axis_size: float = _current_size.x if _active_axis == 0 else _current_size.z
	var overlap: float = axis_size - absf(delta)

	if overlap <= MIN_SURVIVAL_SIZE:
		tower_root.remove_child(placed)
		_launch_falling_block(placed, delta, _active_axis)
		_trigger_game_over()
		return

	var cut_width: float = absf(delta)
	var dir_sign: float = signf(delta)
	var new_center_axis: float = (prev_pos.x if _active_axis == 0 else prev_pos.z) + delta * 0.5
	var cut_center_axis: float = new_center_axis + dir_sign * (overlap * 0.5 + cut_width * 0.5)

	var kept_size: Vector3 = _current_size
	var cut_size: Vector3 = _current_size
	var cut_pos: Vector3 = placed.position

	if _active_axis == 0:
		kept_size.x = overlap
		cut_size.x = cut_width
		placed.position.x = new_center_axis
		cut_pos.x = cut_center_axis
	else:
		kept_size.z = overlap
		cut_size.z = cut_width
		placed.position.z = new_center_axis
		cut_pos.z = cut_center_axis

	placed.update_dimensions(kept_size, true)
	_current_size = kept_size

	var cut_block := HouseBlockScript.new()
	cut_block.setup(cut_size, placed.wall_color, true, placed.roof_color)
	cut_block.position = cut_pos
	_launch_falling_block(cut_block, delta, _active_axis)

	sound_fx.play_slice()
	_haptic(22)

	_score += 1
	_placed_floors += 1
	_current_top_y += _current_size.y
	_prev_block = placed
	_pop_score()
	_spawn_next_block()


func _launch_falling_block(block: HouseBlockScript, delta: float, axis: int) -> void:
	var piece := FallingPieceScript.new()
	piece.position = block.position
	block.position = Vector3.ZERO
	piece.add_child(block)
	debris_root.add_child(piece)

	var s: float = signf(delta)
	if s == 0.0:
		s = 1.0

	var vel := Vector3.ZERO
	var ang := Vector3.ZERO
	if axis == 0:
		vel = Vector3(s * 1.5, 0.35, 0.0)
		ang = Vector3(0.0, 0.0, -s * 2.8)
	else:
		vel = Vector3(0.0, 0.35, s * 1.5)
		ang = Vector3(s * 2.8, 0.0, 0.0)

	piece.launch(vel, ang, _current_top_y - 24.0)


func _spawn_perfect_ring(center: Vector3, size: Vector3) -> void:
	var ring := Node3D.new()
	ring.position = Vector3(center.x, center.y + size.y * 0.5 + 0.015, center.z)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.9)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var thickness: float = 0.07
	var h: float = 0.02

	var bar_x := BoxMesh.new()
	bar_x.size = Vector3(size.x + thickness * 2.0, h, thickness)
	var bar_z := BoxMesh.new()
	bar_z.size = Vector3(thickness, h, size.z)

	var offsets: Array[Array] = [
		[bar_x, Vector3(0.0, 0.0, size.z * 0.5 + thickness * 0.5)],
		[bar_x, Vector3(0.0, 0.0, -size.z * 0.5 - thickness * 0.5)],
		[bar_z, Vector3(size.x * 0.5 + thickness * 0.5, 0.0, 0.0)],
		[bar_z, Vector3(-size.x * 0.5 - thickness * 0.5, 0.0, 0.0)],
	]

	for entry in offsets:
		var m := MeshInstance3D.new()
		m.mesh = entry[0]
		m.material_override = mat
		m.position = entry[1]
		ring.add_child(m)

	debris_root.add_child(ring)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(1.32, 1.0, 1.32), 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.42).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(ring.queue_free)


func _trigger_game_over() -> void:
	_state = GameState.GAME_OVER
	_game_over_cooldown = 0.45
	sound_fx.play_game_over()
	_haptic(55)

	var stacked_floors: int = _placed_floors
	var is_new_best: bool = _score > _best_score
	if is_new_best:
		_best_score = _score
	if _max_streak > _best_streak_record:
		_best_streak_record = _max_streak
	_save_data()

	var tower_mid_y: float = maxf(_current_top_y * 0.55, 1.8)
	var zoom_factor: float = clampf(1.0 + float(stacked_floors) * 0.035, 1.05, 1.85)
	_target_rig_y = tower_mid_y
	_target_cam_pos = Vector3(8.2, 4.2, 8.2) * zoom_factor

	final_score_label.text = "%d" % _score
	stat_floors_val.text = "%d" % stacked_floors
	stat_best_val.text = "%d" % _best_score
	stat_streak_val.text = "%d" % _max_streak
	stat_area_val.text = "%d%%" % _get_area_percent()
	new_best_badge.visible = is_new_best

	revive_button.visible = (not _revived_this_run) and (stacked_floors >= 2) and ad_manager.is_revive_ready()
	revive_button.disabled = false
	double_score_button.visible = (not _doubled_this_run) and (_score > 0) and ad_manager.is_double_ready()
	double_score_button.disabled = false

	hud_root.visible = false
	game_over_panel.visible = true
	combo_label.visible = false
	_update_hud()


func _get_area_percent() -> int:
	var orig_area: float = INITIAL_SIZE.x * INITIAL_SIZE.z
	var cur_area: float = _current_size.x * _current_size.z
	return clampi(int(round((cur_area / orig_area) * 100.0)), 1, 100)


func _update_hud() -> void:
	var pct: int = _get_area_percent()
	score_label.text = "%d" % _score
	floor_info_label.text = "FLOOR %d  •  AREA %d%%" % [_placed_floors, pct]
	area_bar.value = float(pct)
	if pct >= 55:
		area_bar.modulate = Color(0.35, 0.95, 0.45)
	elif pct >= 25:
		area_bar.modulate = Color(1.0, 0.80, 0.22)
	else:
		area_bar.modulate = Color(1.0, 0.34, 0.32)


func _pop_score() -> void:
	_update_hud()
	if _score_tween != null and _score_tween.is_valid():
		_score_tween.kill()
	score_label.scale = Vector2(1.22, 1.22)
	score_label.pivot_offset = score_label.size * 0.5
	_score_tween = create_tween()
	_score_tween.tween_property(score_label, "scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _show_combo_popup(text: String, color: Color) -> void:
	if _combo_tween != null and _combo_tween.is_valid():
		_combo_tween.kill()
	combo_label.text = text
	combo_label.modulate = color
	combo_label.modulate.a = 1.0
	combo_label.visible = true
	combo_label.scale = Vector2(0.85, 0.85)
	combo_label.pivot_offset = combo_label.size * 0.5

	_combo_tween = create_tween()
	_combo_tween.tween_property(combo_label, "scale", Vector2(1.08, 1.08), 0.14).set_ease(Tween.EASE_OUT)
	_combo_tween.tween_property(combo_label, "scale", Vector2.ONE, 0.10)
	_combo_tween.tween_interval(0.45)
	_combo_tween.tween_property(combo_label, "modulate:a", 0.0, 0.28)
	_combo_tween.chain().tween_callback(func() -> void: combo_label.visible = false)


func _build_theme_buttons() -> void:
	for child in themes_list.get_children():
		child.queue_free()
	_theme_buttons.clear()

	var style_normal := StyleBoxFlat.new()
	style_normal.bg_color = Color(0.14, 0.25, 0.44, 0.94)
	style_normal.corner_radius_top_left = 12
	style_normal.corner_radius_top_right = 12
	style_normal.corner_radius_bottom_left = 12
	style_normal.corner_radius_bottom_right = 12
	style_normal.content_margin_left = 16.0
	style_normal.content_margin_right = 16.0
	style_normal.content_margin_top = 10.0
	style_normal.content_margin_bottom = 10.0

	var style_selected := style_normal.duplicate()
	style_selected.bg_color = Color(0.22, 0.38, 0.64, 1.0)
	style_selected.border_width_left = 2
	style_selected.border_width_right = 2
	style_selected.border_width_top = 2
	style_selected.border_width_bottom = 2
	style_selected.border_color = Color(1.0, 0.86, 0.35, 1.0)

	for i in GameThemesScript.THEMES.size():
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 56)
		btn.focus_mode = Control.FOCUS_NONE
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 15)
		btn.add_theme_stylebox_override("normal", style_normal)
		btn.add_theme_stylebox_override("hover", style_selected)
		btn.add_theme_stylebox_override("pressed", style_selected)
		btn.set_meta("style_normal", style_normal)
		btn.set_meta("style_selected", style_selected)
		btn.pressed.connect(_on_theme_selected.bind(i))
		themes_list.add_child(btn)
		_theme_buttons.append(btn)


func _refresh_theme_buttons() -> void:
	for i in _theme_buttons.size():
		var t: Dictionary = GameThemesScript.THEMES[i]
		var btn: Button = _theme_buttons[i]
		var selected: bool = i == _theme_index
		var prefix: String = "★  " if selected else "    "
		btn.text = "%s%s  —  %s" % [prefix, t["name"], t["subtitle"]]
		btn.add_theme_stylebox_override("normal", btn.get_meta("style_selected") if selected else btn.get_meta("style_normal"))
		btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.65) if selected else Color(0.95, 0.97, 1.0))


func _on_theme_selected(index: int) -> void:
	_theme_index = index
	_apply_theme(index)
	_setup_menu_preview_tower()
	_save_data()


func _apply_theme(index: int) -> void:
	var theme: Dictionary = GameThemesScript.get_theme(index)
	var env_res: Environment = world_env.environment
	if env_res != null and env_res.sky != null and env_res.sky.sky_material is ProceduralSkyMaterial:
		var sky_mat := env_res.sky.sky_material as ProceduralSkyMaterial
		sky_mat.sky_top_color = theme["sky_top"]
		sky_mat.sky_horizon_color = theme["sky_horizon"]
		sky_mat.ground_horizon_color = theme["sky_horizon"]
		sky_mat.ground_bottom_color = theme["sky_horizon"].lightened(0.15)
	scenery.apply_theme(theme["hill_main"], theme["hill_back"], theme["leaf"])
	_refresh_theme_buttons()


func _open_modal(modal: Control) -> void:
	_close_modals()
	modal.visible = true


func _close_modals() -> void:
	themes_panel.visible = false
	howto_panel.visible = false
	settings_panel.visible = false


func _on_pause_pressed() -> void:
	if _state != GameState.PLAYING:
		return
	_state = GameState.PAUSED
	pause_panel.visible = true


func _on_resume_pressed() -> void:
	if _state != GameState.PAUSED:
		return
	pause_panel.visible = false
	_state = GameState.PLAYING


func _on_restart_pressed() -> void:
	if _state == GameState.GAME_OVER:
		ad_manager.maybe_show_interstitial(_placed_floors, _watched_rewarded_this_run, _start_game)
	else:
		_start_game()


func _on_home_pressed() -> void:
	var go_home := func() -> void:
		_setup_menu_preview_tower()
		_show_menu()
	if _state == GameState.GAME_OVER:
		ad_manager.maybe_show_interstitial(_placed_floors, _watched_rewarded_this_run, go_home)
	else:
		go_home.call()


func _on_revive_pressed() -> void:
	if _state != GameState.GAME_OVER or _revived_this_run:
		return
	revive_button.disabled = true
	double_score_button.disabled = true
	ad_manager.show_revive_rewarded()


func _on_revive_reward_earned() -> void:
	if _state != GameState.GAME_OVER:
		return
	_revived_this_run = true
	_watched_rewarded_this_run = true
	_floor_count = maxi(_floor_count - 1, 0)

	# Ensure a fair second-chance landing footprint if tower got razor thin
	if _current_size.x < 0.72 or _current_size.z < 0.72:
		_current_size.x = maxf(_current_size.x, 0.72)
		_current_size.z = maxf(_current_size.z, 0.72)
		if _prev_block != null and not _prev_block.is_base_block:
			_prev_block.update_dimensions(_current_size, true)

	_state = GameState.PLAYING
	game_over_panel.visible = false
	hud_root.visible = true
	camera_rig.rotation.y = 0.0
	_target_cam_pos = Vector3(8.2, 4.2, 8.2)
	sound_fx.play_widen()
	_spawn_next_block()


func _on_double_pressed() -> void:
	if _state != GameState.GAME_OVER or _doubled_this_run:
		return
	double_score_button.disabled = true
	ad_manager.show_double_rewarded()


func _on_double_reward_earned() -> void:
	if _state != GameState.GAME_OVER or _doubled_this_run:
		return
	_doubled_this_run = true
	_watched_rewarded_this_run = true
	_score *= 2
	final_score_label.text = "%d" % _score
	if _score > _best_score:
		_best_score = _score
		stat_best_val.text = "%d" % _best_score
		new_best_badge.visible = true
	_save_data()
	double_score_button.visible = false
	sound_fx.play_widen()


func _on_reward_cancelled() -> void:
	revive_button.disabled = false
	double_score_button.disabled = false


func _on_banner_height_changed(height_px: int) -> void:
	var win_size: Vector2i = DisplayServer.window_get_size()
	if win_size.y > 0:
		var canvas_size: Vector2 = get_viewport().get_visible_rect().size
		_banner_canvas_height = maxf(float(height_px) * (canvas_size.y / float(win_size.y)), 68.0)
	_apply_safe_area()


func _on_mute_pressed() -> void:
	sound_fx.set_muted(not sound_fx.is_muted())
	_sync_audio_and_haptics_ui()
	_save_data()


func _on_haptics_pressed() -> void:
	_haptics_enabled = not _haptics_enabled
	_sync_audio_and_haptics_ui()
	_save_data()


func _sync_audio_and_haptics_ui() -> void:
	var muted: bool = sound_fx.is_muted()
	mute_button.icon = ICON_SOUND_OFF if muted else ICON_SOUND_ON
	var sound_txt: String = "SOUND: OFF" if muted else "SOUND: ON"
	settings_sound_btn.text = sound_txt
	pause_sound_btn.text = sound_txt

	var haptics_txt: String = "HAPTICS: ON" if _haptics_enabled else "HAPTICS: OFF"
	settings_haptics_btn.text = haptics_txt
	pause_haptics_btn.text = haptics_txt


func _haptic(duration_ms: int) -> void:
	if _haptics_enabled and OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)


func _apply_safe_area() -> void:
	var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
	var win_size: Vector2i = DisplayServer.window_get_size()
	if win_size.x <= 0 or win_size.y <= 0 or safe_rect.size.x <= 0 or safe_rect.size.y <= 0:
		return

	var canvas_size: Vector2 = get_viewport().get_visible_rect().size
	var scale_x: float = canvas_size.x / float(win_size.x)
	var scale_y: float = canvas_size.y / float(win_size.y)

	var top_inset: float = maxf(float(safe_rect.position.y) * scale_y, 0.0)
	var bottom_inset: float = maxf(float(win_size.y - (safe_rect.position.y + safe_rect.size.y)) * scale_y, 0.0)
	var left_inset: float = maxf(float(safe_rect.position.x) * scale_x, 0.0)
	var right_inset: float = maxf(float(win_size.x - (safe_rect.position.x + safe_rect.size.x)) * scale_x, 0.0)

	top_bar.add_theme_constant_override("margin_top", int(20.0 + top_inset))
	top_bar.add_theme_constant_override("margin_left", int(18.0 + left_inset))
	top_bar.add_theme_constant_override("margin_right", int(18.0 + right_inset))
	start_top_margin.add_theme_constant_override("margin_top", int(42.0 + top_inset))
	start_bottom_margin.add_theme_constant_override("margin_bottom", int(16.0 + _banner_canvas_height + bottom_inset))
	game_over_center.offset_bottom = -(_banner_canvas_height + bottom_inset)
	combo_label.offset_top = 152.0 + top_inset
	combo_label.offset_bottom = 194.0 + top_inset


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		_best_score = int(cfg.get_value("progress", "best_score", 0))
		_best_streak_record = int(cfg.get_value("progress", "best_streak", 0))
		_theme_index = int(cfg.get_value("prefs", "theme_index", 0))
		_haptics_enabled = bool(cfg.get_value("prefs", "haptics", true))
		sound_fx.set_muted(bool(cfg.get_value("prefs", "muted", false)))


func _save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "best_score", _best_score)
	cfg.set_value("progress", "best_streak", _best_streak_record)
	cfg.set_value("prefs", "theme_index", _theme_index)
	cfg.set_value("prefs", "haptics", _haptics_enabled)
	cfg.set_value("prefs", "muted", sound_fx.is_muted())
	cfg.save(SAVE_PATH)
