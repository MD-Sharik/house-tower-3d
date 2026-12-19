class_name AdManager
extends Node
## Unity Ads: bottom banner, smart-capped interstitials, and rewarded ads (revive / double score).
## Uses the GodotUnityAds Android plugin (addons/GodotUnityAds). Same public API as the old AdMob version.

signal banner_height_changed(height_px: int)
signal reward_revive_earned()
signal reward_double_earned()
signal reward_cancelled()

const RETRY_DELAY_SEC: float = 8.0
const INIT_RETRY_MAX_SEC: float = 120.0

enum Pending { NONE, REVIVE, DOUBLE }

var _ua: Object = null
var _initialized: bool = false
var _init_retry_sec: float = 5.0

var _interstitial_ready: bool = false
var _rewarded_ready: bool = false
var _loading_interstitial: bool = false
var _loading_rewarded: bool = false

var _last_interstitial_sec: float = -999.0
var _pending_interstitial_cb: Callable = Callable()
var _pending_reward: Pending = Pending.NONE


func _ready() -> void:
	if OS.has_feature("android") and Engine.has_singleton("GodotUnityAds"):
		_ua = Engine.get_singleton("GodotUnityAds")
		_ua.initialization_complete.connect(_on_init_complete)
		_ua.initialization_failed.connect(_on_init_failed)
		_ua.ad_loaded.connect(_on_ad_loaded)
		_ua.ad_failed_to_load.connect(_on_ad_failed_to_load)
		_ua.ad_show_completed.connect(_on_show_completed)
		_ua.ad_show_failed.connect(_on_show_failed)
		_ua.banner_loaded.connect(_on_banner_loaded)
		_ua.banner_failed_to_load.connect(_on_banner_failed)
		_ua.initialize(AdConfig.UNITY_GAME_ID_ANDROID, AdConfig.unity_test_mode())
	else:
		_initialized = true


func _is_live() -> bool:
	return _ua != null


func is_revive_ready() -> bool:
	if not _is_live():
		return not OS.has_feature("android")
	return _rewarded_ready


func is_double_ready() -> bool:
	return is_revive_ready()


func show_revive_rewarded() -> void:
	_show_rewarded(Pending.REVIVE)


func show_double_rewarded() -> void:
	_show_rewarded(Pending.DOUBLE)


func _show_rewarded(kind: Pending) -> void:
	if not _is_live():
		if OS.has_feature("android"):
			reward_cancelled.emit()
			return
		get_tree().create_timer(0.15).timeout.connect(func() -> void: _emit_reward(kind))
		return
	if not _rewarded_ready:
		_load_rewarded()
		reward_cancelled.emit()
		return
	_pending_reward = kind
	_rewarded_ready = false
	_ua.show(AdConfig.UNITY_REWARDED_PLACEMENT)


func maybe_show_interstitial(placed_floors: int, watched_rewarded_this_run: bool, on_finished: Callable) -> void:
	var now: float = Time.get_unix_time_from_system()
	var cooldown_ok: bool = (now - _last_interstitial_sec) >= AdConfig.INTERSTITIAL_COOLDOWN_SEC
	var eligible: bool = (
		_is_live()
		and not watched_rewarded_this_run
		and placed_floors >= AdConfig.INTERSTITIAL_MIN_FLOORS
		and cooldown_ok
		and _interstitial_ready
	)
	if not eligible:
		if _is_live() and not _interstitial_ready:
			_load_interstitial()
		on_finished.call()
		return
	_pending_interstitial_cb = on_finished
	_last_interstitial_sec = now
	_interstitial_ready = false
	_ua.show(AdConfig.UNITY_INTERSTITIAL_PLACEMENT)


# --- plugin callbacks -------------------------------------------------------

func _on_init_complete() -> void:
	_initialized = true
	_init_retry_sec = 5.0
	_ua.load_banner(AdConfig.UNITY_BANNER_PLACEMENT, false)
	_load_interstitial()
	_load_rewarded()


func _on_init_failed(_msg: String) -> void:
	if not is_inside_tree():
		return
	get_tree().create_timer(_init_retry_sec).timeout.connect(func() -> void:
		if is_inside_tree() and _ua != null:
			_ua.initialize(AdConfig.UNITY_GAME_ID_ANDROID, AdConfig.unity_test_mode())
	)
	_init_retry_sec = minf(_init_retry_sec * 2.0, INIT_RETRY_MAX_SEC)


func _on_ad_loaded(placement: String) -> void:
	if placement == AdConfig.UNITY_INTERSTITIAL_PLACEMENT:
		_loading_interstitial = false
		_interstitial_ready = true
	elif placement == AdConfig.UNITY_REWARDED_PLACEMENT:
		_loading_rewarded = false
		_rewarded_ready = true


func _on_ad_failed_to_load(placement: String, _msg: String) -> void:
	if placement == AdConfig.UNITY_INTERSTITIAL_PLACEMENT:
		_loading_interstitial = false
		_schedule_retry(_load_interstitial)
	elif placement == AdConfig.UNITY_REWARDED_PLACEMENT:
		_loading_rewarded = false
		_schedule_retry(_load_rewarded)


func _on_show_completed(placement: String, completed: bool) -> void:
	if placement == AdConfig.UNITY_INTERSTITIAL_PLACEMENT:
		_finish_interstitial()
	elif placement == AdConfig.UNITY_REWARDED_PLACEMENT:
		var kind := _pending_reward
		_pending_reward = Pending.NONE
		if completed:
			_emit_reward(kind)
		else:
			reward_cancelled.emit()
		_load_rewarded()


func _on_show_failed(placement: String, _msg: String) -> void:
	if placement == AdConfig.UNITY_INTERSTITIAL_PLACEMENT:
		_finish_interstitial()
	elif placement == AdConfig.UNITY_REWARDED_PLACEMENT:
		_pending_reward = Pending.NONE
		reward_cancelled.emit()
		_load_rewarded()


func _on_banner_loaded(height_px: int) -> void:
	banner_height_changed.emit(height_px if height_px > 0 else 110)


func _on_banner_failed(_msg: String) -> void:
	if not is_inside_tree():
		return
	get_tree().create_timer(30.0).timeout.connect(func() -> void:
		if is_inside_tree() and _ua != null and _initialized:
			_ua.load_banner(AdConfig.UNITY_BANNER_PLACEMENT, false)
	)


# --- helpers ----------------------------------------------------------------

func _emit_reward(kind: Pending) -> void:
	if kind == Pending.DOUBLE:
		reward_double_earned.emit()
	else:
		reward_revive_earned.emit()


func _finish_interstitial() -> void:
	if _pending_interstitial_cb.is_valid():
		var cb := _pending_interstitial_cb
		_pending_interstitial_cb = Callable()
		cb.call()
	_load_interstitial()


func _load_interstitial() -> void:
	if not _is_live() or not _initialized or _interstitial_ready or _loading_interstitial:
		return
	_loading_interstitial = true
	_ua.load(AdConfig.UNITY_INTERSTITIAL_PLACEMENT)


func _load_rewarded() -> void:
	if not _is_live() or not _initialized or _rewarded_ready or _loading_rewarded:
		return
	_loading_rewarded = true
	_ua.load(AdConfig.UNITY_REWARDED_PLACEMENT)


func _schedule_retry(method: Callable) -> void:
	if not is_inside_tree():
		return
	get_tree().create_timer(RETRY_DELAY_SEC).timeout.connect(func() -> void:
		if is_inside_tree():
			method.call()
	)
