class_name AdConfig
extends RefCounted
## Central AdMob configuration. Set USE_TEST_IDS = false and paste your live AdMob IDs before Play Store release!

# IMPORTANT: Keep USE_TEST_IDS = true while testing locally!
# Before publishing to Google Play Store:
# 1. Create an Android app + ad units in https://admob.google.com
# 2. Set your real App ID in Project -> Project Settings -> Admob -> General -> Android -> App Id
# 3. Paste your live Ad Unit IDs below and set USE_TEST_IDS = false
const USE_TEST_IDS: bool = false

# Official Google AdMob Test Ad Unit IDs (safe for testing, zero policy risk)
const TEST_BANNER_ID: String = "ca-app-pub-3940256099942544/6300978111"
const TEST_INTERSTITIAL_ID: String = "ca-app-pub-3940256099942544/1033173712"
const TEST_REWARDED_ID: String = "ca-app-pub-3940256099942544/5224354917"

# Live AdMob Ad Unit IDs
const PROD_BANNER_ID: String = "ca-app-pub-2408586648009670/3124388486"
const PROD_INTERSTITIAL_ID: String = "ca-app-pub-2408586648009670/7148548927"
const PROD_REWARDED_REVIVE_ID: String = "ca-app-pub-2408586648009670/1688338682"
const PROD_REWARDED_DOUBLE_ID: String = "ca-app-pub-2408586648009670/9583140579"

# Smart US-focused frequency & retention settings
const INTERSTITIAL_COOLDOWN_SEC: float = 40.0
const INTERSTITIAL_MIN_FLOORS: int = 3


static func get_banner_id() -> String:
	return TEST_BANNER_ID if USE_TEST_IDS else PROD_BANNER_ID


static func get_interstitial_id() -> String:
	return TEST_INTERSTITIAL_ID if USE_TEST_IDS else PROD_INTERSTITIAL_ID


static func get_rewarded_revive_id() -> String:
	return TEST_REWARDED_ID if USE_TEST_IDS else PROD_REWARDED_REVIVE_ID


static func get_rewarded_double_id() -> String:
	return TEST_REWARDED_ID if USE_TEST_IDS else PROD_REWARDED_DOUBLE_ID
