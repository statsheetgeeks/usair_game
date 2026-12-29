extends Node
## Loads and shows the ads. "break" is the full-screen ad between two chapters, and "reward" is the one a
## player chooses to watch for a second chance or a life. With no internet or no ad there is simply no offer.

## These are Google's public test ads, which earn nothing. Put your own ad unit IDs from AdMob here, set
## TESTING to false, and put your AdMob app ID in Project Settings > Admob before the game goes on sale.
## Never tap real ads in your own game: Google closes accounts for that.
const TESTING := true
const UNITS := {
	"break": "ca-app-pub-3940256099942544/1033173712",
	"reward": "ca-app-pub-3940256099942544/5224354917",
}
const KEEPS := 55 * 60           ## seconds before a loaded ad is too old to show
const SLOW := 30                 ## seconds after which starting is taking too long
const RETRY := 30                ## seconds to wait after an ad failed to load

signal _closed

var test_ads := ""               ## tests set this instead of using real ads: "watch", "skip" or "none"
var shown: Array[String] = []    ## the ads shown while testing
var note := "asking about privacy"   ## how the ads are doing, for the testing buttons
var _begun := false
var _on := false                 ## Google's ad software has started, and ads can be loaded
var _ads := {}                   ## the loaded ad of each kind
var _loaded := {}                ## when it was loaded
var _asked := {}                 ## when one was last asked for, while waiting for it
var _earned := false
var _held: Array = []            ## keeps the listeners alive until the ad closes


func _ready() -> void:
	if Engine.has_singleton("PoingGodotAdMobConsentInformation"):
		_ask_consent()
		# Testing goes on without an answer, in case none comes
		if TESTING:
			get_tree().create_timer(8.0).timeout.connect(_start)
	elif OS.has_feature("editor") and DisplayServer.get_name() != "headless":
		_start()   # the add-on draws pretend ads in the editor
	else:
		note = "not part of this copy of the game"


## Europe's privacy rules: Google's own page asks first, where it is needed.
func _ask_consent() -> void:
	var info := UserMessagingPlatform.consent_information
	info.update(ConsentRequestParameters.new(), func() -> void:
		if info.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED and info.get_is_consent_form_available():
			UserMessagingPlatform.load_consent_form(
				func(form: ConsentForm) -> void: form.show(func(_e: FormError) -> void: _start_if_allowed()),
				func(_e: FormError) -> void: _start_if_allowed())
		else:
			_start_if_allowed(),
		func(_e: FormError) -> void: _start_if_allowed())


func _start_if_allowed() -> void:
	var status := UserMessagingPlatform.consent_information.get_consent_status()
	if TESTING or status in [ConsentInformation.ConsentStatus.NOT_REQUIRED, ConsentInformation.ConsentStatus.OBTAINED]:
		_start()


## Nothing else may be asked of Google's software until it says it has started, or it fails.
func _start() -> void:
	if _begun:
		return
	_begun = true
	note = "starting"
	if not Engine.has_singleton("PoingGodotAdMob") and not OS.has_feature("editor"):
		note = "Google's ad software is missing"
		return
	get_tree().create_timer(SLOW).timeout.connect(func() -> void:
		if not _on:
			note = "Google's ad software never finished starting")
	var heard := OnInitializationCompleteListener.new()
	heard.on_initialization_complete = func(_status: InitializationStatus) -> void: _started()
	MobileAds.initialize(heard)


func _started() -> void:
	var rules := RequestConfiguration.new()
	rules.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_T
	MobileAds.set_request_configuration(rules)
	_on = true
	note = "loading"
	fetch()


## Load whatever is missing or too old. Calling this often is fine.
func fetch() -> void:
	if not _on:
		return
	for kind: String in UNITS:
		if not _ads.has(kind) and _now() - _asked.get(kind, -INF) > RETRY:
			_asked[kind] = _now()
			_load(kind)


func _load(kind: String) -> void:
	var got := func(ad: Object) -> void:
		_ads[kind] = ad
		_loaded[kind] = _now()
		note = "ready" if _ads.size() == UNITS.size() else "loading"
	var missed := func(why: LoadAdError) -> void:
		var reason := why.message if why else "no reason given"
		note = "couldn't reach Google. Check the internet or ad blocker" if "net::" in reason else "none came (%s)" % reason.left(80)
		print("The %s ad didn't load: %s" % [kind, why.message if why else ""])
	if kind == "break":
		var heard := InterstitialAdLoadCallback.new()
		heard.on_ad_failed_to_load = missed
		heard.on_ad_loaded = got
		InterstitialAdLoader.new().load(UNITS[kind], AdRequest.new(), heard)
	else:
		var heard := RewardedAdLoadCallback.new()
		heard.on_ad_failed_to_load = missed
		heard.on_ad_loaded = got
		RewardedAdLoader.new().load(UNITS[kind], AdRequest.new(), heard)


## Whether an ad of this kind can be shown right now
func ready_for(kind: String) -> bool:
	if test_ads != "":
		return test_ads != "none"
	if _ads.has(kind) and _now() - _loaded[kind] > KEEPS:
		_ads[kind].destroy()
		_ads.erase(kind)
	fetch()
	return _ads.has(kind)


## Show an ad and wait until it closes. Returns true if the player earned the reward.
func play(kind: String) -> bool:
	if not ready_for(kind):
		return false
	if test_ads != "":
		shown.append(kind)
		await get_tree().process_frame
		return test_ads == "watch"
	var ad: Object = _ads[kind]
	_ads.erase(kind)
	_asked.erase(kind)
	note = "loading"
	_earned = false
	# The game may hear about the reward just after the ad closes, so closing waits a moment
	var watch := FullScreenContentCallback.new()
	watch.on_ad_dismissed_full_screen_content = func() -> void: _close.call_deferred()
	watch.on_ad_failed_to_show_full_screen_content = func(why: AdError) -> void:
		print("The %s ad didn't show: %s" % [kind, why.message if why else ""])
		_close.call_deferred()
	ad.full_screen_content_callback = watch
	var quiet := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	if kind == "break":
		ad.show()
	else:
		var prize := OnUserEarnedRewardListener.new()
		prize.on_user_earned_reward = func(_item: RewardedItem) -> void: _earned = true
		_held = [prize]
		ad.show(prize)
	await _closed
	AudioServer.set_bus_mute(0, quiet)
	ad.destroy()
	_held.clear()
	fetch()
	return _earned


func _close() -> void:
	await get_tree().create_timer(0.2).timeout
	_closed.emit()


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
