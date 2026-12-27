class_name Account
extends RefCounted
## The Meta store version asks Meta which age group the player is in, once each time it opens.
## CH is 10 to 12, TN 13 to 17, AD 18 and up. The last answer is kept for when there's no internet.
const APP_ID := ""      # from the Meta dashboard: Development, then API. It isn't a secret

static func store() -> bool:
	return OS.has_feature("store")

static func ask() -> void:
	if not store() or APP_ID == "" or not Engine.has_singleton("MetaAccount"):
		return
	var m := Engine.get_singleton("MetaAccount")
	m.connect("age_group", heard)
	m.call("ask", APP_ID)

## No answer means nothing changes, so nobody is ever locked out.
static func heard(group: String) -> void:
	if group not in ["CH", "TN", "AD"]:
		return
	Prefs.age = group
	if not Prefs.voice_picked:
		Prefs.voice = first_voice(true, group)
	Prefs.save()

## Voice before you've chosen for yourself: in the store version it stays off until we know you're 13 or older.
static func first_voice(from_store: bool, group: String) -> int:
	if from_store and group not in ["TN", "AD"]:
		return VoiceChat.OFF
	return VoiceChat.OPEN if OS.has_feature("android") else VoiceChat.HOLD
