extends Node

## Start.io ads (Android only), registered as the "AdsManager" autoload.
##
## - First launch shows a GDPR consent dialog. Until the user explicitly
##   agrees, ads are non-personalized (setUserConsent "pas" = false) and the
##   SDK is not initialized at all before the choice is made.
## - Banner is shown only in the main menu, never during gameplay.
## - Interstitial is requested only after the player dies or finishes a
##   mission (portal summary), with a session warm-up and a cooldown,
##   never during combat.
## - On non-Android platforms (web/desktop) everything here is a no-op.

const PLUGIN_NAME := "StartIoAds"
const CONSENT_PATH := "user://ads_consent.cfg"
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const INTERSTITIAL_COOLDOWN_SEC := 180.0
const INTERSTITIAL_MIN_SESSION_SEC := 45.0
const INTERSTITIAL_DELAY_SEC := 1.2

var _plugin: Object = null
var _initialized := false
var _banner_visible := false
var _session_start_msec := 0
var _last_interstitial_msec := -1


func _ready() -> void:
	_session_start_msec = Time.get_ticks_msec()
	if not OS.has_feature("android"):
		return
	if not Engine.has_singleton(PLUGIN_NAME):
		push_warning("AdsManager: plugin %s not available" % PLUGIN_NAME)
		return
	_plugin = Engine.get_singleton(PLUGIN_NAME)
	var consent := _load_consent()
	if consent.asked:
		_initialize(consent.personalized)
	else:
		# Let the main menu render first, then ask.
		await get_tree().create_timer(0.8).timeout
		_show_consent_dialog()


func _process(_delta: float) -> void:
	if _plugin == null:
		return
	var scene := get_tree().current_scene
	var in_main_menu := scene != null and scene.scene_file_path == MAIN_MENU_SCENE
	if in_main_menu and not _banner_visible:
		_banner_visible = true
		_plugin.showBanner()
	elif not in_main_menu and _banner_visible:
		_banner_visible = false
		_plugin.hideBanner()


## Call after player death / mission end. Applies warm-up + cooldown caps
## and a short delay so the defeat/summary panel is seen first.
func maybe_show_interstitial(_reason: String) -> void:
	if _plugin == null or not _initialized:
		return
	var now := Time.get_ticks_msec()
	if now - _session_start_msec < int(INTERSTITIAL_MIN_SESSION_SEC * 1000.0):
		return
	if _last_interstitial_msec >= 0 and now - _last_interstitial_msec < int(INTERSTITIAL_COOLDOWN_SEC * 1000.0):
		return
	_last_interstitial_msec = now
	await get_tree().create_timer(INTERSTITIAL_DELAY_SEC).timeout
	if is_inside_tree() and _plugin != null:
		_plugin.showInterstitial()


func _initialize(personalized: bool) -> void:
	_initialized = true
	_plugin.initialize(personalized)


func _load_consent() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(CONSENT_PATH) != OK:
		return {"asked": false, "personalized": false}
	return {
		"asked": bool(cfg.get_value("ads", "asked", false)),
		"personalized": bool(cfg.get_value("ads", "personalized", false)),
	}


func _save_consent(personalized: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ads", "asked", true)
	cfg.set_value("ads", "personalized", personalized)
	cfg.save(CONSENT_PATH)


func _show_consent_dialog() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Reklamy i prywatność"
	dialog.dialog_text = (
		"Gra jest darmowa i utrzymuje się z reklam (Start.io). "
		+ "Czy zgadzasz się na reklamy spersonalizowane, dopasowane do Twoich zainteresowań? "
		+ "Jeśli odmówisz, nadal zobaczysz reklamy, ale niespersonalizowane. "
		+ "Szczegóły znajdziesz w polityce prywatności gry."
	)
	dialog.ok_button_text = "Zgadzam się"
	dialog.cancel_button_text = "Nie zgadzam się"
	dialog.exclusive = true
	add_child(dialog)
	dialog.confirmed.connect(func() -> void:
		_save_consent(true)
		_initialize(true)
		dialog.queue_free()
	)
	dialog.canceled.connect(func() -> void:
		_save_consent(false)
		_initialize(false)
		dialog.queue_free()
	)
	dialog.popup_centered()
