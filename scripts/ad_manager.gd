class_name AdManager
extends Node
## Manages UMP privacy consent, AdMob initialization, bottom adaptive banner, smart-capped interstitials, and rewarded ads.

signal banner_height_changed(height_px: int)
signal reward_revive_earned()
signal reward_double_earned()
signal reward_cancelled()

const RETRY_DELAY_SEC: float = 8.0

var _initialized: bool = false
var _ad_view: AdView = null
var _interstitial_ad: InterstitialAd = null
var _interstitial_loader: InterstitialAdLoader = null
var _rewarded_revive_ad: RewardedAd = null
var _rewarded_double_ad: RewardedAd = null
var _rewarded_revive_loader: RewardedAdLoader = null
var _rewarded_double_loader: RewardedAdLoader = null

var _last_interstitial_sec: float = -999.0
var _pending_interstitial_cb: Callable = Callable()
var _revive_reward_earned: bool = false
var _double_reward_earned: bool = false
var _is_loading_interstitial: bool = false
var _is_loading_revive: bool = false
var _is_loading_double: bool = false


func _ready() -> void:
	if OS.has_feature("android"):
		_request_user_consent()
	else:
		_initialized = true


func _exit_tree() -> void:
	if _ad_view != null:
		_ad_view.destroy()
		_ad_view = null
	if _interstitial_ad != null:
		_interstitial_ad.destroy()
		_interstitial_ad = null
	if _rewarded_revive_ad != null:
		_rewarded_revive_ad.destroy()
		_rewarded_revive_ad = null
	if _rewarded_double_ad != null:
		_rewarded_double_ad.destroy()
		_rewarded_double_ad = null


func is_revive_ready() -> bool:
	if not OS.has_feature("android"):
		return true
	return _rewarded_revive_ad != null


func is_double_ready() -> bool:
	if not OS.has_feature("android"):
		return true
	return _rewarded_double_ad != null


func show_revive_rewarded() -> void:
	if not OS.has_feature("android"):
		get_tree().create_timer(0.15).timeout.connect(func() -> void: reward_revive_earned.emit())
		return

	if _rewarded_revive_ad == null:
		_load_rewarded_revive()
		reward_cancelled.emit()
		return

	_revive_reward_earned = false
	var listener := OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = func(_item: RewardedItem) -> void:
		_revive_reward_earned = true
	_rewarded_revive_ad.show(listener)


func show_double_rewarded() -> void:
	if not OS.has_feature("android"):
		get_tree().create_timer(0.15).timeout.connect(func() -> void: reward_double_earned.emit())
		return

	if _rewarded_double_ad == null:
		_load_rewarded_double()
		reward_cancelled.emit()
		return

	_double_reward_earned = false
	var listener := OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = func(_item: RewardedItem) -> void:
		_double_reward_earned = true
	_rewarded_double_ad.show(listener)


func maybe_show_interstitial(placed_floors: int, watched_rewarded_this_run: bool, on_finished: Callable) -> void:
	var now: float = Time.get_unix_time_from_system()
	var cooldown_ok: bool = (now - _last_interstitial_sec) >= AdConfig.INTERSTITIAL_COOLDOWN_SEC
	var eligible: bool = (
		OS.has_feature("android")
		and not watched_rewarded_this_run
		and placed_floors >= AdConfig.INTERSTITIAL_MIN_FLOORS
		and cooldown_ok
		and _interstitial_ad != null
	)

	if not eligible:
		if OS.has_feature("android") and _interstitial_ad == null:
			_load_interstitial()
		on_finished.call()
		return

	_pending_interstitial_cb = on_finished
	_last_interstitial_sec = now
	_interstitial_ad.show()


func _request_user_consent() -> void:
	var params := ConsentRequestParameters.new()
	UserMessagingPlatform.consent_information.update(
		params,
		_on_consent_update_success,
		func(_err: FormError) -> void: _initialize_ads()
	)


func _on_consent_update_success() -> void:
	if UserMessagingPlatform.consent_information.get_is_consent_form_available():
		UserMessagingPlatform.load_consent_form(
			_on_consent_form_loaded,
			func(_err: FormError) -> void: _initialize_ads()
		)
	else:
		_initialize_ads()


func _on_consent_form_loaded(form: ConsentForm) -> void:
	if UserMessagingPlatform.consent_information.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
		form.show(func(_err: FormError) -> void: _initialize_ads())
	else:
		_initialize_ads()


func _initialize_ads() -> void:
	var request_config := RequestConfiguration.new()
	request_config.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_G
	MobileAds.set_request_configuration(request_config)

	var init_listener := OnInitializationCompleteListener.new()
	init_listener.on_initialization_complete = func(_status: InitializationStatus) -> void:
		_initialized = true
		_load_banner()
		_load_interstitial()
		_load_rewarded_revive()
		_load_rewarded_double()

	MobileAds.initialize(init_listener)


func _load_banner() -> void:
	if not _initialized or _ad_view != null:
		return

	var ad_size := AdSize.get_current_orientation_anchored_adaptive_banner_ad_size(AdSize.FULL_WIDTH)
	if ad_size.width <= 0 or ad_size.height <= 0:
		ad_size = AdSize.BANNER

	_ad_view = AdView.new(AdConfig.get_banner_id(), ad_size, AdPosition.BOTTOM)
	var listener := AdListener.new()
	listener.on_ad_loaded = func() -> void:
		if _ad_view != null:
			var h_px: int = _ad_view.get_height_in_pixels()
			if h_px <= 0:
				h_px = 110
			banner_height_changed.emit(h_px)
	listener.on_ad_failed_to_load = func(_err: LoadAdError) -> void:
		pass

	_ad_view.ad_listener = listener
	_ad_view.load_ad(AdRequest.new())


func _load_interstitial() -> void:
	if not _initialized or _interstitial_ad != null or _is_loading_interstitial:
		return
	_is_loading_interstitial = true

	if _interstitial_loader == null:
		_interstitial_loader = InterstitialAdLoader.new()

	var cb := InterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: InterstitialAd) -> void:
		_is_loading_interstitial = false
		_interstitial_ad = ad
		_wire_interstitial_callbacks()
	cb.on_ad_failed_to_load = func(_err: LoadAdError) -> void:
		_is_loading_interstitial = false
		_schedule_retry(_load_interstitial)

	_interstitial_loader.load(AdConfig.get_interstitial_id(), AdRequest.new(), cb)


func _wire_interstitial_callbacks() -> void:
	if _interstitial_ad == null:
		return
	var fc := FullScreenContentCallback.new()
	fc.on_ad_dismissed_full_screen_content = func() -> void:
		_cleanup_interstitial()
	fc.on_ad_failed_to_show_full_screen_content = func(_err: AdError) -> void:
		_cleanup_interstitial()
	_interstitial_ad.full_screen_content_callback = fc


func _cleanup_interstitial() -> void:
	if _interstitial_ad != null:
		_interstitial_ad.destroy()
		_interstitial_ad = null
	if _pending_interstitial_cb.is_valid():
		var cb := _pending_interstitial_cb
		_pending_interstitial_cb = Callable()
		cb.call()
	_load_interstitial()


func _load_rewarded_revive() -> void:
	if not _initialized or _rewarded_revive_ad != null or _is_loading_revive:
		return
	_is_loading_revive = true

	if _rewarded_revive_loader == null:
		_rewarded_revive_loader = RewardedAdLoader.new()

	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: RewardedAd) -> void:
		_is_loading_revive = false
		_rewarded_revive_ad = ad
		_wire_revive_callbacks()
	cb.on_ad_failed_to_load = func(_err: LoadAdError) -> void:
		_is_loading_revive = false
		_schedule_retry(_load_rewarded_revive)

	_rewarded_revive_loader.load(AdConfig.get_rewarded_revive_id(), AdRequest.new(), cb)


func _wire_revive_callbacks() -> void:
	if _rewarded_revive_ad == null:
		return
	var fc := FullScreenContentCallback.new()
	fc.on_ad_dismissed_full_screen_content = func() -> void:
		_rewarded_revive_ad.destroy()
		_rewarded_revive_ad = null
		if _revive_reward_earned:
			reward_revive_earned.emit()
		else:
			reward_cancelled.emit()
		_load_rewarded_revive()
	fc.on_ad_failed_to_show_full_screen_content = func(_err: AdError) -> void:
		_rewarded_revive_ad.destroy()
		_rewarded_revive_ad = null
		reward_cancelled.emit()
		_load_rewarded_revive()
	_rewarded_revive_ad.full_screen_content_callback = fc


func _load_rewarded_double() -> void:
	if not _initialized or _rewarded_double_ad != null or _is_loading_double:
		return
	_is_loading_double = true

	if _rewarded_double_loader == null:
		_rewarded_double_loader = RewardedAdLoader.new()

	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: RewardedAd) -> void:
		_is_loading_double = false
		_rewarded_double_ad = ad
		_wire_double_callbacks()
	cb.on_ad_failed_to_load = func(_err: LoadAdError) -> void:
		_is_loading_double = false
		_schedule_retry(_load_rewarded_double)

	_rewarded_double_loader.load(AdConfig.get_rewarded_double_id(), AdRequest.new(), cb)


func _wire_double_callbacks() -> void:
	if _rewarded_double_ad == null:
		return
	var fc := FullScreenContentCallback.new()
	fc.on_ad_dismissed_full_screen_content = func() -> void:
		_rewarded_double_ad.destroy()
		_rewarded_double_ad = null
		if _double_reward_earned:
			reward_double_earned.emit()
		else:
			reward_cancelled.emit()
		_load_rewarded_double()
	fc.on_ad_failed_to_show_full_screen_content = func(_err: AdError) -> void:
		_rewarded_double_ad.destroy()
		_rewarded_double_ad = null
		reward_cancelled.emit()
		_load_rewarded_double()
	_rewarded_double_ad.full_screen_content_callback = fc


func _schedule_retry(method: Callable) -> void:
	if not is_inside_tree():
		return
	get_tree().create_timer(RETRY_DELAY_SEC).timeout.connect(func() -> void:
		if is_inside_tree():
			method.call()
	)
