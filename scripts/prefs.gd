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
static var map := 0            # the host's last choice of map (3 is random)
static var xp := 0
static var skins := [0, 0, 0, 0]   # unlocked skins for each dino, one bit each
static var worn := [0, 0, 0, 0]    # the skin each dino wears
static var last_host := ""     # where the last game was, so it's tried first
static var saving := true

static func load_all() -> void:
	var c := ConfigFile.new()
	c.load(FILE)
	player_name = clean(str(c.get_value("you", "name", "")))
	ring = bool(c.get_value("game", "ring", true))
	smooth_turn = bool(c.get_value("game", "smooth_turn", false))
	comfort = bool(c.get_value("game", "comfort", true))
	mouse = clampf(float(c.get_value("game", "mouse", 1.0)), 0.25, 3.0)
	full = bool(c.get_value("game", "full", true))
	dome = clampi(int(c.get_value("game", "dome", 4)), 2, 6)
	map = clampi(int(c.get_value("game", "map", 0)), 0, 3)
	xp = clampi(int(c.get_value("you", "xp", 0)), 0, 9999999)
	var had: Variant = c.get_value("you", "skins", [])
	for i in 4:
		skins[i] = int(had[i]) & 62 if had is Array and had.size() == 4 and had[i] is int else 0
	worn = Skins.clean(c.get_value("you", "worn", []))
	for i in 4:
		if not Skins.owned(i, worn[i]):
			worn[i] = 0
	last_host = str(c.get_value("game", "last_host", ""))
	voice = clampi(int(c.get_value("game", "voice", 1 if OS.has_feature("android") else 2)), 0, 2)
	if player_name == "":
		player_name = surprise()
		save()

static func save() -> void:
	if not saving:
		return
	var c := ConfigFile.new()
	c.set_value("you", "name", player_name)
	c.set_value("you", "xp", xp)
	c.set_value("you", "skins", skins)
	c.set_value("you", "worn", worn)
	for k in ["ring", "smooth_turn", "comfort", "mouse", "full", "dome", "voice", "last_host", "map"]:
		c.set_value("game", k, {"ring": ring, "smooth_turn": smooth_turn, "comfort": comfort, "mouse": mouse, "full": full, "dome": dome, "voice": voice, "last_host": last_host, "map": map}[k])
	c.save(FILE)

## Off, open microphone, or (with a keyboard) hold V.
static func next_voice(pc: bool) -> void:
	voice = [2 if pc else 1, 0, 1][voice]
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
