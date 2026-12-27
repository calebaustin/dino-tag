@tool
extends EditorPlugin
## Puts Meta's age check into builds with the "store" feature, and leaves every other build alone.
var out: Out

func _enter_tree() -> void:
	out = Out.new()
	add_export_plugin(out)

func _exit_tree() -> void:
	remove_export_plugin(out)

class Out extends EditorExportPlugin:
	func _get_name() -> String:
		return "MetaAccount"

	func _store() -> bool:
		var p := get_export_preset()
		return p != null and "store" in p.get_custom_features()

	func _supports_platform(p: EditorExportPlatform) -> bool:
		return p is EditorExportPlatformAndroid

	func _get_android_libraries(_p: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["meta_account/meta_account.aar"]) if _store() else PackedStringArray()

	func _get_android_dependencies(_p: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["com.meta.horizon.platform.sdk:user-age-category-kotlin:0.2.2", "org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0"]) if _store() else PackedStringArray()

	func _get_android_manifest_application_element_contents(_p: EditorExportPlatform, _debug: bool) -> String:
		return '<meta-data android:name="org.godotengine.plugin.v2.MetaAccount" android:value="com.dinotag.account.MetaAccount" />\n' if _store() else ""

	## Meta's libraries would add permissions the game never uses, and their own copies of the headset version line.
	func _get_android_manifest_element_contents(_p: EditorExportPlatform, _debug: bool) -> String:
		if not _store():
			return ""
		var s := ""
		for k in ["WRITE_EXTERNAL_STORAGE", "READ_EXTERNAL_STORAGE", "READ_PHONE_STATE"]:
			s += '<uses-permission android:name="android.permission.%s" tools:node="remove" />\n' % k
		return s
