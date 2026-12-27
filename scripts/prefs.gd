class_name Prefs
extends RefCounted
## What this headset or computer remembers: your name and settings.
const FILE := "user://settings.cfg"
const FIRST := ["SWIFT", "MIGHTY", "SNEAKY", "CRAFTY", "BOLD", "TINY", "WILD", "LUCKY"]
const LAST := ["REX", "CLAW", "FANG", "HORN", "TAIL", "WING", "ROAR", "EGG"]
static var player_name := ""
static var ring := true
static var smooth_turn := false
static var comfort := true
static var mouse := 1.0
static var full := true
static var dome := 4           # players in the dome, CPU players included
static var voice := 1          # VoiceChat.OFF, OPEN or HOLD
static var voice_picked := false      # chose it in Settings, so it's left alone
static var age := ""          # Meta's age group, store version only
static var map := 0            # the host's last choice of map
static var xp := 0
static var skins := [0, 0, 0, 0]   # unlocked skins for each dino, one bit each
static var worn := [0, 0, 0, 0]    # the skin each dino wears
static var have := {"wear": 0, "call": 0, "theme": 0, "badge": 0}      # unlocked, one bit each
static var use := {"wear": 0, "call": 0, "theme": 0, "badge": 0}       # chosen
static var quests := Quests.fresh()      # each dino's quests, see Quests.book
static var gift := 0           # free picks kept from before quests, when every level gave one
static var times := {}         # "map_dino" -> best time round that course
static var medals := {}        # "map_dino" -> best medal, 1 bronze to 3 gold
static var last_host := ""     # where the last game was, so it's tried first
static var loud := 4           # game sounds, 0 to 4. Voices keep their own loudness
static var lefty := false      # run with the right stick and turn with the left
static var rumble := true
static var schooled := false   # finished Dino School, so its XP is only given once
static var saving := true

static func load_all() -> void:
	var c := ConfigFile.new()
	c.load(FILE)
	player_name = clean(str(c.get_value("you", "name", "")))
	ring = bool(c.get_value("game", "ring", true))
	smooth_turn = bool(c.get_value("game", "smooth_turn", false))
	comfort = bool(c.get_value("game", "comfort", true))
	mouse = clampf(float(c.get_value("game", "mouse", 1.0)), 0.25, 3.0)
	loud = clampi(int(c.get_value("game", "loud", 4)), 0, 4)
	lefty = bool(c.get_value("game", "lefty", false))
	rumble = bool(c.get_value("game", "rumble", true))
	schooled = bool(c.get_value("you", "schooled", false))
	full = bool(c.get_value("game", "full", true))
	dome = clampi(int(c.get_value("game", "dome", 4)), 2, 6)
	map = clampi(int(c.get_value("game", "place", 0)), 0, Land.RANDOM)
	if not c.has_section_key("game", "place") and c.has_section_key("game", "map"):      # before version 1.9, 3 meant random
		map = [0, 1, 2, Land.RANDOM][clampi(int(c.get_value("game", "map", 0)), 0, 3)]
	xp = clampi(int(c.get_value("you", "xp", 0)), 0, 9999999)
	var had: Variant = c.get_value("you", "skins", [])
	for i in 4:
		skins[i] = int(had[i]) & 62 if had is Array and had.size() == 4 and had[i] is int else 0
	worn = Skins.clean(c.get_value("you", "worn", [])).slice(0, 4)
	for k in have:
		var n: int = Skins.KINDS[k].size()
		have[k] = int(c.get_value("unlocked", k, 0)) & ((1 << n) - 2)
		use[k] = clampi(int(c.get_value("using", k, 0)), 0, n - 1)
		if not Skins.has(k, use[k]):
			use[k] = 0
	quests = Quests.clean(c.get_value("quests", "book", []))
	if c.has_section_key("quests", "gift"):
		gift = clampi(int(c.get_value("quests", "gift", 0)), 0, 49)
	else:
		var lv := Skins.level(xp)
		gift = maxi(0, lv - 1 - Skins.picks(lv))
	times = _numbers(c.get_value("trials", "times", {}))
	medals = _numbers(c.get_value("trials", "medals", {}))
	for i in 4:
		if not Skins.owned(i, worn[i]):
			worn[i] = 0
	last_host = str(c.get_value("game", "last_host", ""))
	age = str(c.get_value("you", "age", ""))
	voice_picked = bool(c.get_value("game", "voice_picked", false))
	var first := Account.first_voice(Account.store(), age)
	voice = clampi(int(c.get_value("game", "voice", first)), 0, 2) if voice_picked or not Account.store() else first
	if player_name == "":
		player_name = surprise()
		save()

static func _numbers(d: Variant) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for k in d:
			if k is String and (d[k] is float or d[k] is int):
				out[k] = d[k]
	return out

static func save() -> void:
	if not saving:
		return
	var c := ConfigFile.new()
	c.set_value("you", "name", player_name)
	c.set_value("you", "xp", xp)
	c.set_value("you", "schooled", schooled)
	c.set_value("game", "loud", loud)
	c.set_value("game", "lefty", lefty)
	c.set_value("game", "rumble", rumble)
	if age != "":
		c.set_value("you", "age", age)
	c.set_value("game", "voice_picked", voice_picked)
	c.set_value("you", "skins", skins)
	c.set_value("you", "worn", worn)
	for k in have:
		c.set_value("unlocked", k, have[k])
		c.set_value("using", k, use[k])
	c.set_value("quests", "book", quests)
	c.set_value("quests", "gift", gift)
	c.set_value("trials", "times", times)
	c.set_value("trials", "medals", medals)
	c.set_value("game", "place", map)
	for k in ["ring", "smooth_turn", "comfort", "mouse", "full", "dome", "voice", "last_host"]:
		c.set_value("game", k, {"ring": ring, "smooth_turn": smooth_turn, "comfort": comfort, "mouse": mouse, "full": full, "dome": dome, "voice": voice, "last_host": last_host}[k])
	c.save(FILE)

## Off, open microphone, or (with a keyboard) hold V.
static func next_voice(pc: bool) -> void:
	voice = [2 if pc else 1, 0, 1][voice]
	voice_picked = true
	save()

static func voice_name() -> String:
	return ["OFF", "OPEN MIC", "HOLD V"][voice]

static func surprise() -> String:
	return FIRST.pick_random() + " " + LAST.pick_random()

## Letters, numbers and single spaces, 12 at most. Names from other players go through this too.
static func clean(s: String) -> String:
	var out := ""
	for ch in s.to_upper().left(40):
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or (ch == " " and out != "" and not out.ends_with(" ")):
			out += ch
	return out.left(12).strip_edges()
