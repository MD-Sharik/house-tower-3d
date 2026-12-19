class_name AdConfig
extends RefCounted
## Central ad configuration. Ads are served by Unity Ads (switched from AdMob in v1.2.0).

# Unity Ads (Unity dashboard > Monetization > House Tower 3D)
const UNITY_GAME_ID_ANDROID: String = "800543628"
const UNITY_BANNER_PLACEMENT: String = "BP_Banner_Android"
const UNITY_INTERSTITIAL_PLACEMENT: String = "BP_Interstitial_Android"
const UNITY_REWARDED_PLACEMENT: String = "BP_Rewarded_Android"
## true = Unity test ads even in release builds. Keep false for the Play Store.
const UNITY_FORCE_TEST_MODE: bool = false

# Smart US-focused frequency & retention settings
const INTERSTITIAL_COOLDOWN_SEC: float = 40.0
const INTERSTITIAL_MIN_FLOORS: int = 3


static func unity_test_mode() -> bool:
	return UNITY_FORCE_TEST_MODE or OS.is_debug_build()
