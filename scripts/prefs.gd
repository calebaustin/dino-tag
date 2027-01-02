class_name Prefs
extends RefCounted
## What this headset or computer remembers: your name and settings.
static var FILE := "user://settings.cfg"
const FIRST := ["SWIFT", "MIGHTY", "SNEAKY", "CRAFTY", "BOLD", "TINY", "WILD", "LUCKY", "SPEEDY", "TURBO", "SPIKY", "FUZZY", "GOLDEN", "STOMPY", "SUPER", "COSMIC"]
const LAST := ["REX", "CLAW", "FANG", "HORN", "TAIL", "WING", "ROAR", "EGG", "FOOT", "SPIKE", "SCALE", "FERN", "BONE", "COMET"]
static var player_name := ""
static var ring := true
static var smooth_turn := false
static var comfort := true
static var mouse := 1.0
static var full := true
static var dome := 4           # players in the dome, CPU players included
static var voice := 0          # VoiceChat.OFF, OPEN or HOLD. Never saved: every game starts with it off
static var toured := {}        # page -> how many steps of its tour have been seen
static var age := ""          # Meta's age group, store version only
static var map := 0            # the host's last choice of map
static var xp := 0
static var skins := [0, 0, 0, 0]   # unlocked skins for each dino, one bit each
static var worn := [0, 0, 0, 0]    # the skin each dino wears
static var outfit := [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]]      # each dino's hat, shoes, backpack and charm
static var have := {"wear": 0, "shoes": 0, "pack": 0, "charm": 0, "call": 0, "theme": 0, "badge": 0}      # unlocked, one bit each
static var use := {"call": 0, "theme": 0, "badge": 0}       # chosen
static var tickets := 0        # Dino Tickets, see Skins.BOX
static var hunt := 0            # XP earned in the Jungle Dome, see Quests.HUNT
static var hunted := 0          # prizes that has paid
static var paid := [0, 0, 0, 0]          # prizes each dino's pass has handed over
static var quests := Quests.fresh()      # each dino's quests, see Quests.book
static var times := {}         # "map_dino" -> best time round that course
static var medals := {}        # "map_dino" -> best medal, 1 bronze to 3 gold
static var last_host := ""     # where the last game was, so it's tried first
static var loud := 4           # game sounds, 0 to 4. Voices keep their own loudness
static var lefty := false      # run with the right stick and turn with the left
static var rumble := true
static var schooled := false   # finished Dino School, so its XP is only given once
static var met := false        # been past the very first screen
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
	met = bool(c.get_value("you", "met", c.has_section_key("you", "name")))      # anyone with an older save has played
	full = bool(c.get_value("game", "full", true))
	dome = clampi(int(c.get_value("game", "dome", 4)), 2, 6)
	map = clampi(int(c.get_value("game", "place", 0)), 0, Land.RANDOM)
	if not c.has_section_key("game", "place") and c.has_section_key("game", "map"):      # before version 1.9, 3 meant random
		map = [0, 1, 2, Land.RANDOM][clampi(int(c.get_value("game", "map", 0)), 0, 3)]
	xp = clampi(int(c.get_value("you", "xp", 0)), 0, 9999999)
	var had: Variant = c.get_value("you", "skins", [])
	for i in 4:
		skins[i] = int(had[i]) & ((1 << Skins.NAMES.size()) - 2) if had is Array and had.size() == 4 and had[i] is int else 0
	for k in have:
		have[k] = int(c.get_value("unlocked", k, 0)) & ((1 << Skins.KINDS[k].size()) - 2)
	quests = Quests.clean(c.get_value("quests", "book", []))
	if c.has_section_key("boxes", "tickets"):
		tickets = clampi(int(c.get_value("boxes", "tickets", 0)), 0, 9999999)
		var p: Variant = c.get_value("boxes", "paid", [])
		for i in 4:
			paid[i] = clampi(int(p[i]), 0, 10) if p is Array and p.size() == 4 and p[i] is int else 0
	else:
		tickets = Skins.BOX * _old_picks(c)
		paid = [0, 0, 0, 0]
	hunt = clampi(int(c.get_value("boxes", "hunt", 0)), 0, 9999999)
	hunted = clampi(int(c.get_value("boxes", "hunted", 0)), 0, Quests.HUNTS.size())
	for i in 4:        # prizes that are new since the last save
		Quests.pay(i)
	for k in use:
		use[k] = clampi(int(c.get_value("using", k, 0)), 0, Skins.KINDS[k].size() - 1)
		if not Skins.has(k, use[k]):
			use[k] = 0
	var on: Variant = c.get_value("you", "worn", [])
	var hat := int(c.get_value("using", "wear", 0))      # before Dino Tag +, one hat for every dino
	var wore: Variant = c.get_value("you", "outfit", [[hat, 0, 0, 0], [hat, 0, 0, 0], [hat, 0, 0, 0], [hat, 0, 0, 0]])
	for i in 4:
		worn[i] = _mine(i, "skins", on[i]) if on is Array and on.size() == 4 else 0
		for n in 4:
			outfit[i][n] = _mine(i, Skins.OUTFIT[n], wore[i][n]) if wore is Array and wore.size() == 4 and wore[i] is Array and wore[i].size() == 4 else 0
	times = _numbers(c.get_value("trials", "times", {}))
	medals = _numbers(c.get_value("trials", "medals", {}))
	last_host = str(c.get_value("game", "last_host", ""))
	age = str(c.get_value("you", "age", ""))
	var seen: Variant = c.get_value("you", "toured", {})
	toured = seen if seen is Dictionary else {}
	if DinoId.wrong(player_name) != "":       # from before names were checked
		player_name = ""
	if player_name == "":
		player_name = surprise()
		save()

## Something saved as worn, if it's really yours.
static func _mine(sp: int, kind: String, k: Variant) -> int:
	return k if k is int and k in Skins.shelf(kind) and Skins.has(kind, k, sp) else 0

## Free picks an older version still owed. Each one is a box now.
static func _old_picks(c: ConfigFile) -> int:
	if not c.has_section_key("you", "xp"):
		return 0
	var lv := Skins.level(xp)
	var early := [2, 5, 9, 14, 20, 26, 33, 41, 50].filter(func(l): return lv >= l).size()
	var n := early + (int(c.get_value("quests", "gift", 0)) if c.has_section_key("quests", "gift") else maxi(0, lv - 1 - early))
	for i in 4:
		n += Quests.earned(i)
		for k in range(1, 6):
			n -= int(Skins.owned(i, k))
	for x in [["wear", 9], ["call", 9], ["theme", 9], ["badge", 6]]:
		for k in range(1, x[1]):
			n -= int(Skins.has(x[0], k))
	return clampi(n, 0, 49)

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
	c.set_value("you", "met", met)
	c.set_value("game", "loud", loud)
	c.set_value("game", "lefty", lefty)
	c.set_value("game", "rumble", rumble)
	if age != "":
		c.set_value("you", "age", age)
	c.set_value("you", "toured", toured)
	c.set_value("you", "skins", skins)
	c.set_value("you", "worn", worn)
	c.set_value("you", "outfit", outfit)
	for k in have:
		c.set_value("unlocked", k, have[k])
	for k in use:
		c.set_value("using", k, use[k])
	c.set_value("boxes", "tickets", tickets)
	c.set_value("boxes", "paid", paid)
	c.set_value("boxes", "hunt", hunt)
	c.set_value("boxes", "hunted", hunted)
	c.set_value("quests", "book", quests)
	c.set_value("trials", "times", times)
	c.set_value("trials", "medals", medals)
	c.set_value("game", "place", map)
	for k in ["ring", "smooth_turn", "comfort", "mouse", "full", "dome", "last_host"]:
		c.set_value("game", k, {"ring": ring, "smooth_turn": smooth_turn, "comfort": comfort, "mouse": mouse, "full": full, "dome": dome, "last_host": last_host}[k])
	c.save(FILE)

static func surprise() -> String:
	while true:
		var n: String = FIRST.pick_random() + " " + LAST.pick_random()
		if n != player_name and DinoId.wrong(n) == "":
			return n
	return ""

## Letters, numbers and single spaces, 12 at most. Names from other players go through this too.
static func clean(s: String) -> String:
	var out := ""
	for ch in s.to_upper().left(40):
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or (ch == " " and out != "" and not out.ends_with(" ")):
			out += ch
	return out.left(12).strip_edges()
