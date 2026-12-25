@tool
extends EditorPlugin

## Godot 4 Android plugin v2 export hook: ships the StartIoAds AAR, pulls the
## Start.io SDK from Maven Central and injects the manifest entries that keep
## splash/return ads off and prevent the SDK auto-init provider from running
## before the GDPR consent choice is known.

var export_plugin: AndroidExportPlugin


func _enter_tree() -> void:
	export_plugin = AndroidExportPlugin.new()
	add_export_plugin(export_plugin)


func _exit_tree() -> void:
	remove_export_plugin(export_plugin)
	export_plugin = null


class AndroidExportPlugin:
	extends EditorExportPlugin

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_name() -> String:
		return "StartIoAds"

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["startio_ads/bin/StartIoAds.aar"])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		# Pinned to the latest 5.x resolved from Maven Central (2026-12-19)
		# instead of the dynamic "5.+" for reproducible builds.
		return PackedStringArray(["com.startapp:inapp-sdk:5.5.2"])

	func _get_android_manifest_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return """
		<uses-permission android:name="android.permission.INTERNET" />
		<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
		<uses-permission android:name="com.google.android.gms.permission.AD_ID" />
		"""

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return """
		<meta-data android:name="com.startapp.sdk.APPLICATION_ID" android:value="211684892" />
		<meta-data android:name="com.startapp.sdk.RETURN_ADS_ENABLED" android:value="false" />
		<provider
			android:name="com.startapp.sdk.adsbase.StartAppInitProvider"
			android:authorities="${applicationId}.startappinitprovider"
			android:exported="false"
			tools:node="remove">
			<meta-data android:name="com.startapp.sdk.SPLASH_ADS_ENABLED" android:value="false" />
		</provider>
		"""
