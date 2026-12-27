class_name Screens
extends RefCounted
## Lays out every 2D screen: menus, score table, dino picker, controls card, heads-up strip.
static var LIME := Color("a6e04a")      # both change with the menu theme
static var pc := false         # mouse and keyboard wording
static var SOFT := Color("cfdccf")

static func home(p: VRPanel, who: String, note: String, version: String, fresh := "") -> void:
	p.clear()
	p.card(Rect2(8, 270, 984, 722))
	p.picture("res://assets/logo.png", Rect2(200, 4, 600, 494))
	var badge: String = Skins.BADGE_FILES[Prefs.use.badge]
	p.button("name", who, Rect2(60, 502, 430, 76), false, 36).add_theme_color_override("font_color", Color("ffd23a"))
	if badge != "":
		p.picture("res://assets/badge_%s.svg" % badge, Rect2(66, 508, 64, 64))
	p.button("skins", "UNLOCK SOMETHING!" if Skins.ready() > 0 else "LEVEL %d:  LOCKER" % Skins.level(Prefs.xp), Rect2(510, 502, 430, 76), Skins.ready() > 0, 34)
	p.button("host", "HOST GAME", Rect2(60, 590, 430, 104), true)
	p.button("join", "JOIN GAME", Rect2(510, 590, 430, 104), true)
	var alone := [["solo", "PLAY SOLO"], ["trials", "TIME TRIALS"]] + ([] if OS.has_feature("store") else [["online", "ONLINE"]])      # the store build leaves the trial out
	var aw := (880.0 - 20.0 * (alone.size() - 1)) / alone.size()
	for i in alone.size():
		p.button(alone[i][0], alone[i][1], Rect2(60 + i * (aw + 20), 706, aw, 84), false, 33)
	var row := [["rules", "HELP"], ["options", "SETTINGS"]] + ([["quit", "QUIT"]] if pc else [])
	var w := (880.0 - 20.0 * (row.size() - 1)) / row.size()
	for i in row.size():
		p.button(row[i][0], row[i][1], Rect2(60 + i * (w + 20), 802, w, 70), false, 30)
	if fresh != "" and note == "":
		p.button("update", "NEW VERSION %s:  UPDATE" % fresh, Rect2(170, 884, 660, 68), true, 32)
	else:
		p.text(note if note != "" else "To host or join, be on the same wifi as your friends", Rect2(60, 880, 880, 64), 27, Color("ffd23a") if note != "" else SOFT)
	p.text("v" + version, Rect2(800, 944, 150, 36), 22, SOFT.darkened(0.3), HORIZONTAL_ALIGNMENT_RIGHT)

## Getting a new version. step: "ask", "load", "check", "ready" or "failed".
static func update(p: VRPanel, now: String, fresh: String, step: String, part: float, megabytes: int, why: String) -> void:
	p.clear()
	p.card(Rect2(8, 160, 984, 680))
	p.text({"ask": "UPDATE DINO TAG", "load": "DOWNLOADING...", "check": "CHECKING IT...", "ready": "READY!", "failed": "UPDATE DIDN'T WORK"}[step], Rect2(40, 184, 920, 100), 70, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("You have %s.  New version: %s" % [now, fresh], Rect2(60, 286, 880, 56), 34, Color.WHITE)
	var t := ""
	match step:
		"ask": t = "It's a %d MB download from GitHub.\nEveryone who plays together should update" % megabytes
		"ready": t = "The game will close and open again" if pc else "Your headset will ask before installing. If it says this isn't allowed, turn on the setting it shows, then press INSTALL again"
		"failed": t = why
	if step in ["load", "check"]:
		p.card(Rect2(100, 400, 800, 60), Color(0, 0, 0, 0.5), LIME, 3)
		if part > 0.02:
			var b := p.card(Rect2(108, 408, 784 * part, 44), LIME, LIME, 0)
			b.add_theme_stylebox_override("panel", VRPanel.box(LIME, 12))
		p.text("%d%% of %d MB" % [int(part * 100), megabytes], Rect2(100, 474, 800, 50), 32, SOFT)
	else:
		p.text(t, Rect2(90, 366, 820, 150), 31, Color("ffd23a") if step == "failed" else SOFT)
	if step == "ask" or step == "failed":
		p.button("update_go", "DOWNLOAD" if step == "ask" else "TRY AGAIN", Rect2(150, 540, 700, 110), true)
	elif step == "ready":
		p.button("update_in", "INSTALL", Rect2(150, 540, 700, 110), true)
	if step in ["ready", "failed"]:
		p.button("update_page", "OPEN GITHUB PAGE", Rect2(150, 668, 340, 92), false, 28)
		p.button("update_no", "LATER", Rect2(510, 668, 340, 92), false, 36)
	else:
		p.button("update_no", "LATER" if step == "ask" else "CANCEL", Rect2(150, 668, 700, 92), false, 38)

## How far you are into this level.
static func bar(p: VRPanel, r: Rect2) -> void:
	var pr := Skins.progress(Prefs.xp)
	var b := p.card(r, Color.BLACK, LIME, 0)
	b.add_theme_stylebox_override("panel", VRPanel.box(Color(0, 0, 0, 0.55), 12, 3, Color("51645a")))
	var part := float(pr[0]) / float(pr[1])
	if part > 0.03:
		p.card(r, LIME, LIME, 0).add_theme_stylebox_override("panel", VRPanel.box(LIME, 12))
		p.root.get_child(-1).size.x = r.size.x * part

const TABS := [["skins", "SKINS"], ["wear", "WEAR"], ["call", "ROARS"], ["theme", "MENUS"], ["badge", "BADGES"]]

## Everything you can unlock. tab: which shelf; sp: whose skins; look: the one being looked at.
static func locker(p: VRPanel, tab: String, sp: int, look: int) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	var pr := Skins.progress(Prefs.xp)
	var free := Skins.ready()
	var lv := Skins.level(Prefs.xp)
	p.text("LOCKER", Rect2(50, 22, 330, 84), 66, LIME, HORIZONTAL_ALIGNMENT_LEFT, true)
	p.text("LEVEL %d" % lv, Rect2(390, 24, 240, 50), 36, Color("ffd23a"), HORIZONTAL_ALIGNMENT_LEFT, true)
	p.text("Top level!" if lv >= Skins.TOP else "%d of %d XP" % pr, Rect2(640, 24, 310, 50), 28, SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	bar(p, Rect2(390, 74, 560, 24))
	for i in TABS.size():
		p.button("tab:" + TABS[i][0], TABS[i][1], Rect2(50 + i * 181, 112, 175, 62), TABS[i][0] == tab, 28)
	if tab == "skins":
		for i in 4:
			var r := Rect2(50 + i * 228, 186, 216, 126)
			p.button("skin_of:%d" % i, "", r, i == sp)
			p.picture("res://assets/face_%s.png" % Species.of(i).file, Rect2(r.position + Vector2(30, 4), Vector2(156, 90)))
			p.text(Species.of(i).name, Rect2(r.position.x, r.position.y + 90, 216, 34), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	var names: Array = Skins.NAMES if tab == "skins" else Skins.KINDS[tab]
	var top := 324.0 if tab == "skins" else 188.0
	var h := 218.0 if tab == "skins" or names.size() <= 6 else 188.0
	for k in names.size():
		var r := Rect2(50 + (k % 3) * 304, top + (k / 3) * (h + 10), 292, h)
		var own := Skins.owned(sp, k) if tab == "skins" else Skins.has(tab, k)
		var on: bool = Prefs.worn[sp] == k if tab == "skins" else Prefs.use[tab] == k
		p.button(("skin:%d" if tab == "skins" else "item:%d") % k, "", r, false)
		_swatch(p, tab, k, Rect2(r.position + Vector2(14, 12), Vector2(264, h - 90)))
		if k == look:
			p.card(r, Color(0, 0, 0, 0.001), Color("ffd23a"), 7).mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.text(names[k], Rect2(r.position.x, r.end.y - 78, 292, 42), 27, Color.WHITE if own else SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text("ON" if on else "Owned" if own else "Can unlock" if free > 0 else "Locked", Rect2(r.position.x, r.end.y - 40, 292, 32), 22, LIME if on else Color.WHITE if own else Color("ffd23a") if free > 0 else SOFT.darkened(0.3))
	var mine := Skins.owned(sp, look) if tab == "skins" else Skins.has(tab, look)
	var tip: String = {"skins": "Patterns for each dino", "wear": "Hidden while you hide", "call": "Your roar, for every dino", "theme": "Changes how your own menus look", "badge": "Shows beside your name"}[tab]
	p.text("You can unlock %d %s: pick anything" % [free, "thing" if free == 1 else "things"] if free > 0 and not mine else tip if free > 0 or Skins.count() >= Skins.total() else "%s.  Next unlock at level %d" % [tip, lv + 1], Rect2(40, 780, 920, 54), 27, Color("ffd23a") if free > 0 else SOFT)
	if free > 0 and not mine:
		p.button("skin_get" if tab == "skins" else "item_get", "UNLOCK " + names[look], Rect2(50, 844, 600, 116), true, 38)
		p.button("skins_no", "BACK", Rect2(670, 844, 280, 116), false, 40)
	else:
		p.button("skins_no", "BACK", Rect2(280, 850, 440, 104), false, 40)

static func _swatch(p: VRPanel, tab: String, k: int, r: Rect2) -> void:
	match tab:
		"skins":
			var sw := ColorRect.new()
			sw.position = r.position
			sw.size = r.size
			sw.color = Species.GREEN_SKIN
			sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if k > 0:
				var m := ShaderMaterial.new()
				m.shader = Geo.shader("swatch", "shader_type canvas_item; uniform sampler2D skin : repeat_enable, filter_linear_mipmap; void fragment(){ COLOR.rgb *= mix(1.0, 0.68, texture(skin, UV*vec2(1.0, 0.485)*0.8 + vec2(0.1)).r); }")
				m.set_shader_parameter("skin", load("res://assets/skin_%s.png" % Skins.FILES[k]))
				sw.material = m
			p.root.add_child(sw)
		"wear":
			if k > 0:
				p.picture("res://assets/icon_%s.png" % Gear.FILES[k], r)
			else:
				p.text("-", r, 60, SOFT)
		"call": p.picture("res://assets/roar.svg", r.grow(-14))
		"badge":
			if k > 0:
				p.picture("res://assets/badge_%s.svg" % Skins.BADGE_FILES[k], r)
			else:
				p.text("-", r, 60, SOFT)
		"theme":
			var was := VRPanel.look
			VRPanel.look = k
			p.card(r)
			var c := p.card(Rect2(r.position + Vector2(60, r.size.y * 0.32), Vector2(r.size.x - 120, r.size.y * 0.36)), VRPanel.LOOKS[k][3], VRPanel.LOOKS[k][1], 3)
			c.add_theme_stylebox_override("panel", VRPanel.box(VRPanel.LOOKS[k][3], 12, 3, VRPanel.LOOKS[k][1]))
			VRPanel.look = was

static func medal(p: VRPanel, k: int, r: Rect2) -> void:
	var c: Color = Trial.METAL[k]
	p.card(r, c, c, 0).add_theme_stylebox_override("panel", VRPanel.box(c if k > 0 else Color(0, 0, 0, 0.35), int(r.size.x / 2), int(r.size.x * 0.1), c.darkened(0.3)))
	if k > 0:
		p.text(str(4 - k), r, int(r.size.y * 0.56), Color(0.12, 0.08, 0.02), HORIZONTAL_ALIGNMENT_CENTER, true).add_theme_constant_override("outline_size", 0)

## Picking a ring course.
static func trials(p: VRPanel, map: int, sp: int) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.text("TIME TRIALS", Rect2(40, 20, 920, 84), 68, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("One dino, one course, against the clock", Rect2(40, 98, 920, 40), 27, SOFT)
	for i in 4:
		var r := Rect2(50 + i * 228, 146, 216, 176)
		p.button("trial_map:%d" % i, "", r, i == map)
		p.picture("res://assets/map_%s.jpg" % Land.FILES[i], Rect2(r.position + Vector2(10, 10), Vector2(196, 118)))
		p.text(Land.NAMES[i], Rect2(r.position.x, r.position.y + 130, 216, 42), 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		var d := Rect2(50 + i * 228, 334, 216, 176)
		p.button("trial_sp:%d" % i, "", d, i == sp)
		p.picture("res://assets/face_%s.png" % Species.of(i).file, Rect2(d.position + Vector2(20, 6), Vector2(176, 122)))
		p.text(Species.of(i).name, Rect2(d.position.x, d.position.y + 130, 216, 42), 23, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		medal(p, int(Prefs.medals.get(Trial.key(map, i), 0)), Rect2(d.position + Vector2(168, 8), Vector2(40, 40)))
	p.card(Rect2(50, 524, 900, 236), Color(0, 0, 0, 0.35), LIME, 0)
	p.text(Trial.HINTS[sp], Rect2(70, 530, 860, 50), 29, Color("ffb03a"))
	for k in 3:
		var x := 80.0 + k * 200
		medal(p, 3 - k, Rect2(x + 52, 588, 76, 76))
		p.text(Trial.clock(Trial.target(map, sp, 3 - k)), Rect2(x, 668, 180, 44), 34, Trial.METAL[3 - k], HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text("+%d XP" % Trial.XP[3 - k], Rect2(x, 710, 180, 36), 23, SOFT)
	var best: Variant = Prefs.times.get(Trial.key(map, sp))
	p.text("YOUR BEST", Rect2(690, 596, 240, 40), 27, SOFT)
	p.text(Trial.clock(best) if best != null else "-", Rect2(690, 634, 240, 70), 50, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("Race your ghost" if best != null else "", Rect2(690, 706, 240, 40), 24, Color("8fd8ff"))
	p.button("trial_go", "START", Rect2(50, 778, 900, 104), true, 52)
	p.button("home", "BACK", Rect2(300, 896, 400, 76), false, 34)

## How a course went. r: {time, medal, best, new, xp, next}
static func trial_done(p: VRPanel, map: int, sp: int, r: Dictionary) -> void:
	p.clear()
	p.card(Rect2(8, 100, 984, 800))
	p.text("NEW BEST TIME!" if r.new else "FINISHED!", Rect2(40, 118, 920, 100), 76, Color("ffd23a") if r.new else LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("%s  |  %s" % [Species.of(sp).name, Land.NAMES[map]], Rect2(40, 214, 920, 44), 29, SOFT)
	medal(p, r.medal, Rect2(110, 290, 200, 200))
	p.text(Trial.MEDALS[r.medal] if r.medal > 0 else "NO MEDAL YET", Rect2(60, 494, 300, 50), 34, Trial.METAL[r.medal], HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text(Trial.clock(r.time), Rect2(360, 280, 590, 150), 124, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("Best: " + Trial.clock(r.best), Rect2(360, 426, 590, 46), 33, SOFT)
	p.text("You have the gold!" if r.medal == 3 else "%s needs %s" % [Trial.MEDALS[r.medal + 1].capitalize(), Trial.clock(Trial.target(map, sp, r.medal + 1))], Rect2(360, 472, 590, 46), 33, Trial.METAL[mini(3, r.medal + 1)])
	p.text("LEVEL %d" % Skins.level(Prefs.xp), Rect2(80, 556, 200, 56), 32, Color("ffd23a"), HORIZONTAL_ALIGNMENT_LEFT, true)
	bar(p, Rect2(290, 568, 420, 32))
	p.text("+%d XP" % r.xp, Rect2(720, 556, 200, 56), 32, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.button("trial_again", "TRY AGAIN", Rect2(120, 630, 760, 104), true)
	p.button("trial_list", "COURSES", Rect2(120, 750, 370, 90), false, 36)
	p.button("skins" if Skins.ready() > 0 else "trial_home", "UNLOCK!" if Skins.ready() > 0 else "HOME", Rect2(510, 750, 370, 90), Skins.ready() > 0, 36)

## The strip at the top during a course.
static func trial_strip(p: VRPanel, clock: String, now: int, of: int, note: String, col: Color) -> void:
	p.clear()
	p.card(Rect2(230, 4, 340, 100), Color(0.03, 0.05, 0.04, 0.9), col, 5)
	p.text(clock, Rect2(230, 4, 340, 100), 64, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("%d / %d" % [now, of], Rect2(590, 4, 200, 100), 46, Color("ffd23a"), HORIZONTAL_ALIGNMENT_LEFT, true)
	p.card(Rect2(400 - note.length() * 10 - 24, 112, note.length() * 20 + 48, 54), Color(0.03, 0.05, 0.04, 0.8), col, 0)
	p.text(note, Rect2(0, 112, 800, 54), 35, col.lightened(0.45))

## Playing over the internet with a code. ready: is the meeting place switched on?
static func online(p: VRPanel, state: String, note: String) -> void:
	p.clear()
	p.card(Rect2(8, 120, 984, 740))
	p.text("PLAY ONLINE", Rect2(40, 140, 920, 100), 76, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("TRIAL", Rect2(800, 134, 150, 40), 26, Color("ffb03a"), HORIZONTAL_ALIGNMENT_RIGHT, true)
	p.text("Play with friends in other homes, on headsets or PCs. Only people you give your code to can join. The same wifi is always smoother.", Rect2(80, 240, 840, 124), 29, SOFT)
	if state == "ready":
		p.button("online_host", "HOST ONLINE", Rect2(120, 386, 760, 116), true, 50)
		p.button("online_code", "ENTER A FRIEND'S CODE", Rect2(120, 520, 760, 104), false, 40)
	else:
		p.card(Rect2(120, 392, 760, 210), Color(0, 0, 0, 0.35), LIME, 0)
		p.text({"asking": "Checking...", "off": "Online play isn't switched on yet.\nIt will work here as soon as it is, with no update needed.", "nonet": "Couldn't reach the internet from this device."}[state], Rect2(150, 392, 700, 210), 33, Color("ffd23a"))
	p.text(note, Rect2(80, 632, 840, 66), 28, Color("ffd23a"))
	p.button("home", "BACK", Rect2(300, 716, 400, 96), false, 40)

## A friend's five letters.
static func letters(p: VRPanel, now: String, note: String) -> void:
	p.clear()
	p.card(Rect2(8, 160, 984, 680))
	p.text("FRIEND'S CODE", Rect2(40, 176, 920, 80), 58, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text(note if note != "" else "Five letters, shown in their lobby", Rect2(60, 254, 880, 46), 28, Color("ffd23a") if note != "" else SOFT)
	for i in 5:
		var r := Rect2(240 + i * 106, 312, 96, 110)
		p.card(r, Color(0, 0, 0, 0.45), Color("ffd23a"), 4)
		p.text(now[i] if i < now.length() else "", r, 66, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, true)
	for i in Relay.LETTERS.length():
		p.button("let:" + Relay.LETTERS[i], Relay.LETTERS[i], Rect2(62 + (i % 10) * 88, 448 + (i / 10) * 96, 82, 88), false, 42)
	p.button("let:<", "DELETE", Rect2(62, 660, 270, 100), false, 36)
	p.button("online", "BACK", Rect2(348, 660, 270, 100), false, 36)
	p.button("let_go", "JOIN", Rect2(634, 660, 302, 100), true, 46)

## Picking a map. now: the current choice.
static func maps(p: VRPanel, now: int) -> void:
	p.clear()
	p.card(Rect2(8, 100, 984, 790))
	p.text("PICK A MAP", Rect2(40, 116, 920, 84), 68, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	for i in Land.NAMES.size():
		var r := Rect2(50 + (i % 3) * 304 + (152 if i > 2 else 0), 214 + (i / 3) * 264, 292, 250)
		p.button("map:%d" % i, "", r, i == now, 30)
		var pic := Rect2(r.position + Vector2(12, 12), Vector2(268, 162))
		if i == Land.RANDOM:
			p.card(pic, Color(0.05, 0.09, 0.07), LIME, 0)
			p.text("?", pic, 130, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, true)
		else:
			p.picture("res://assets/map_%s.jpg" % Land.FILES[i], pic)
		p.text("RANDOM" if i == Land.RANDOM else Land.NAMES[i], Rect2(r.position.x + 4, r.position.y + 180, 284, 62), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.button("maps_no", "BACK", Rect2(300, 756, 400, 96), false, 40)

## The waiting room. rows: {name, sp, tag, me, cpu} for each player.
static func lobby(p: VRPanel, room: String, rows: Array, host: bool, cpu: bool, most: int, note: String, place: String, voice: String, code: String, warn: String, online_code := "", game := 0, race_sp := 0) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.text(room, Rect2(40, 28, 920, 84), 58, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	var bots := rows.filter(func(x): return x.cpu).size()
	var people := rows.size() - bots
	p.text("%d %s, %d CPU" % [people, "person" if people == 1 else "people", bots] + (" and the CPU seeker" if cpu else "") + "   |   Voice: " + voice, Rect2(40, 106, 920, 40), 28, SOFT)
	for i in most:
		var r := Rect2(50 + (i % 2) * 460, 156 + (i / 2) * 108, 440, 98)
		if i < rows.size():
			var it: Dictionary = rows[i]
			p.card(r, Color(1, 1, 1, 0.09 if it.me else 0.05), LIME, 3 if it.me else 0)
			p.picture("res://assets/face_%s.png" % Species.of(it.sp).file, Rect2(r.position + Vector2(8, 6), Vector2(120, 86)))
			p.text(it.name, Rect2(r.position.x + 138, r.position.y + 10, 296, 46), 32, SOFT if it.cpu else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
			p.text(it.tag, Rect2(r.position.x + 138, r.position.y + 54, 296, 34), 23, LIME if it.me else SOFT, HORIZONTAL_ALIGNMENT_LEFT)
			if it.badge > 0:
				p.picture("res://assets/badge_%s.svg" % Skins.BADGE_FILES[it.badge], Rect2(r.end.x - 60, r.position.y + 8, 48, 48))
			if it.talk:
				p.picture("res://assets/talk.svg", Rect2(r.end.x - 60, r.position.y + 54, 42, 42))
		else:
			p.card(r, Color(0, 0, 0, 0.18), Color("3c4d41"), 3)
			p.text("Open spot", r, 26, Color("8fa194"))
	if host:
		if game == 1:
			p.button("race_dino", "DINO: %s" % Species.of(race_sp).name, Rect2(50, 492, 380, 84), false, 30)
		elif game == 2:
			p.text("3 laps, any dino,\nchange any time", Rect2(50, 492, 380, 84), 27, LIME)
		else:
			p.button("cpu", "CPU SEEKER: %s" % ("ON" if cpu else "OFF"), Rect2(50, 492, 380, 84), false, 30)
		p.button("fewer", "-", Rect2(450, 492, 92, 84), false, 48)
		p.text("%d PLAYERS" % rows.size(), Rect2(546, 494, 308, 46), 34, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text("CPU fills empty places", Rect2(546, 540, 308, 34), 21, SOFT)
		p.button("more", "+", Rect2(858, 492, 92, 84), false, 48)
		p.button("game", ["HIDE AND SEEK", "SAME DINO RACE", "WILD RACE"][game], Rect2(50, 586, 440, 68), false, 32).add_theme_color_override("font_color", Color("ffd23a"))
		p.button("maps", "MAP: " + place, Rect2(510, 586, 440, 68), false, 27).add_theme_color_override("font_color", Color("ffd23a"))
		p.button("start", "START RACE" if game > 0 else "START ROUND", Rect2(50, 664, 900, 124), true, 52)
		p.button("explore", "EXPLORE", Rect2(50, 808, 288, 88), false, 34)
		p.button("skins", "UNLOCK!" if Skins.ready() > 0 else "LOCKER", Rect2(356, 808, 288, 88), Skins.ready() > 0, 34)
		p.button("leave", "CLOSE GAME", Rect2(662, 808, 288, 88), false, 34)
		p.text(note if note != "" else warn if warn != "" else ("Friends choose ONLINE and enter this code:  %s" % online_code if online_code != "" else "Friends choose JOIN GAME. Not listed? Use code  %s" % code if code != "" else "This device isn't on wifi, so friends can't join"), Rect2(50, 900, 900, 76), 28, Color("ffd23a"))
	else:
		p.text("Waiting for the host to start", Rect2(60, 484, 880, 54), 36, Color("ffd23a"))
		p.text(["Hide and seek", "Same dino race: %s" % Species.of(race_sp).name.capitalize(), "Wild race: 3 laps, any dino"][game] + "   |   Map: " + place, Rect2(60, 534, 880, 40), 30, LIME)
		p.text("Go through every gate in order. Fastest dino wins.\nTry the dinos and moves until then" if game > 0 else ("The CPU seeks first, so all of you can hide" if cpu else "One of you seeks first") + ".\nTry the dinos, moves and practice tags until then", Rect2(60, 576, 880, 84), 28, SOFT)
		p.button("explore", "EXPLORE THE DOME", Rect2(100, 672, 800, 124), true, 50)
		p.button("skins", "UNLOCK!" if Skins.ready() > 0 else "LOCKER", Rect2(100, 820, 390, 90), Skins.ready() > 0)
		p.button("leave", "LEAVE", Rect2(510, 820, 390, 90))

## Looking for games. games: [{id, text, ok}]; an id of "" can't be picked.
static func join(p: VRPanel, games: Array, note: String, slow: bool, me: String, version: String) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.text("PICK A GAME" if not games.is_empty() else "LOOKING...", Rect2(40, 28, 920, 96), 76, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text(note if note != "" else ("Searching this wifi for games" if me != "" else "This device isn't on wifi. Connect it, then refresh"), Rect2(60, 124, 880, 84), 29, Color("ffd23a") if note != "" or me == "" else SOFT)
	var y := 216.0
	for i in mini(games.size(), 4):
		var g: Dictionary = games[i]
		if g.ok:
			p.button(g.id, g.text, Rect2(60, y, 880, 100), i == 0, 40)
		else:
			p.card(Rect2(60, y, 880, 100), Color(0, 0, 0, 0.25), Color("51645a"), 3)
			p.text(g.text, Rect2(80, y, 840, 100), 32, Color("ffb03a"))
		y += 112
	if games.is_empty():
		p.card(Rect2(60, 216, 880, 440), Color(1, 1, 1, 0.05), LIME, 0)
		p.text("Can't see your friend's game?" if slow else "While you wait, check that:", Rect2(90, 230, 820, 56), 36, LIME, HORIZONTAL_ALIGNMENT_LEFT, true)
		var yy := 292.0
		for t in ["The host chose HOST GAME and is still in the lobby", "Everyone has version %s (see the home screen)" % version, "Everyone is on the same wifi, and not guest wifi", "If a PC is hosting, its firewall allows Dino Tag", "The host's headset is on and awake"]:
			p.text("•", Rect2(92, yy, 30, 66), 34, Color("ffb03a"))
			p.text(t, Rect2(128, yy, 790, 66), 29, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
			yy += 70
	p.button("refresh", "REFRESH", Rect2(60, 684, 430, 104), games.is_empty() and not slow, 42)
	p.button("code", "ENTER CODE", Rect2(510, 684, 430, 104), games.is_empty() and slow, 42)
	p.button("leave", "BACK", Rect2(60, 808, 880, 88), false, 36)
	p.text("The code is at the bottom of the host's lobby      v%s%s" % [version, "      This device: " + me if me != "" else ""], Rect2(40, 906, 920, 66), 24, SOFT)

static func connecting(p: VRPanel, to: String, note: String) -> void:
	p.clear()
	p.card(Rect2(8, 260, 984, 470))
	p.text("JOINING...", Rect2(40, 290, 920, 100), 76, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text(to, Rect2(60, 392, 880, 60), 38, Color.WHITE)
	p.text(note, Rect2(60, 456, 880, 60), 28, SOFT)
	p.button("cancel", "CANCEL", Rect2(220, 570, 560, 100), false)

## Typing the host's code. Works with the lasers, or the number keys on a keyboard.
static func code(p: VRPanel, now: String, note: String) -> void:
	p.clear()
	p.card(Rect2(150, 60, 700, 890))
	p.text("GAME CODE", Rect2(170, 76, 660, 78), 58, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text(note if note != "" else "It's at the bottom of the host's lobby", Rect2(180, 152, 640, 62), 26, Color("ffd23a") if note != "" else SOFT)
	p.card(Rect2(230, 222, 540, 100), Color(0, 0, 0, 0.45), Color("ffd23a"), 4)
	p.text(now + "_", Rect2(230, 222, 540, 100), 56, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, true)
	for i in 12:
		var k: String = ["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0", "<"][i]
		p.button("num:" + k, "DEL" if k == "<" else k, Rect2(230 + (i % 3) * 184, 344 + (i / 3) * 106, 172, 96), false, 44)
	p.button("code_go", "JOIN", Rect2(510, 786, 260, 110), true, 44)
	p.button("join", "BACK", Rect2(230, 786, 260, 110), false, 38)

static func options(p: VRPanel) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.text("SETTINGS", Rect2(40, 30, 920, 100), 76, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	var on := func(b: bool): return "ON" if b else "OFF"
	var rows := [["name", "Your name", Prefs.player_name], ["set_ring", "Sound ring", on.call(Prefs.ring)], ["set_voice", "Team voice", Prefs.voice_name()]]
	if pc:
		rows += [["set_mouse", "Mouse speed", "%d%%" % roundi(Prefs.mouse * 100)], ["set_full", "Full screen", on.call(Prefs.full)]]
	else:
		rows += [["set_turn", "Turning", "SMOOTH" if Prefs.smooth_turn else "SNAP"], ["set_comfort", "Dark edges", on.call(Prefs.comfort)]]
	var y := 160.0
	for r in rows:
		p.card(Rect2(60, y, 880, 104), Color(1, 1, 1, 0.05), LIME, 0)
		p.text(r[1], Rect2(96, y, 440, 104), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		p.button(r[0], r[2], Rect2(540, y + 10, 376, 84), false, 36)
		y += 114
	p.text("Voice is only for wifi games. Your team hears you, and nothing is recorded." if pc else "Voice is for your team in wifi games, and nothing is recorded. Snap turning and dark edges help with queasiness.", Rect2(80, 742, 840, 80), 28, SOFT)
	p.button("home", "DONE", Rect2(220, 850, 560, 104), true)

static func typing(p: VRPanel, now: String) -> void:
	p.clear()
	p.card(Rect2(8, 130, 984, 740))
	p.text("YOUR NAME", Rect2(40, 144, 920, 74), 52, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.card(Rect2(150, 224, 700, 100), Color(0, 0, 0, 0.45), Color("ffd23a"), 4)
	p.text((now + "_") if now.length() < 12 else now, Rect2(150, 224, 700, 100), 56, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, true)
	var y := 344.0
	for row in ["1234567890", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]:
		var x := 500.0 - (row as String).length() * 47.0
		for ch in row:
			p.button("key:" + ch, ch, Rect2(x + 3, y, 88, 82), false, 38)
			x += 94
		if row == "ZXCVBNM":
			p.button("key:<", "DEL", Rect2(x + 3, y, 130, 82), false, 32)
		y += 90
	p.button("surprise", "SURPRISE ME", Rect2(40, 716, 300, 92), false, 32)
	p.button("key: ", "SPACE", Rect2(356, 716, 250, 92), false, 32)
	p.button("name_done", "DONE", Rect2(622, 716, 338, 92), true, 42)
	if pc:
		p.text("Or type on your keyboard and press Enter", Rect2(40, 814, 920, 44), 24, SOFT)

## Who won the race, before the full list. place is yours, or 0 if you watched.
static func race_won(p: VRPanel, rows: Array, place: int) -> void:
	p.clear()
	var gold := Trial.METAL[3]
	p.card(Rect2(8, 60, 984, 880), gold.darkened(0.8), gold, 14)
	p.text("RACE OVER", Rect2(40, 84, 920, 60), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	if rows.is_empty():
		return
	p.text(rows[0].name, Rect2(20, 140, 960, 150), 118 if rows[0].name.length() < 10 else 88, gold, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("WINS!", Rect2(20, 270, 960, 140), 130, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	var wide := mini(rows.size(), 3)
	for i in wide:             # a podium
		var k: int = [[0], [0, 1], [1, 0, 2]][wide - 1][i]
		var it: Dictionary = rows[k]
		var up: float = [60.0, 26.0, 0.0][k]
		var r := Rect2(500 - wide * 152 + i * 304 + 6, 490 - up, 292, 270 + up)
		p.card(r, Color(1, 1, 1, 0.12), Trial.METAL[3 - k], 7 if it.me else 4)
		p.picture("res://assets/face_%s.png" % Species.of(it.sp).file, Rect2(r.position + Vector2(16, 10), Vector2(260, 150)))
		if it.hat > 0:
			p.picture("res://assets/icon_%s.png" % Gear.FILES[it.hat], Rect2(r.end.x - 74, r.position.y + 8, 64, 64))
		medal(p, 3 - k, Rect2(r.position + Vector2(10, 10), Vector2(64, 64)))
		p.text(it.name, Rect2(r.position.x, r.position.y + 162, 292, 46), 32, gold if it.me else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text(Trial.clock(it.secs) if it.secs > 0.0 else "%d of %d" % [it.at, it.of], Rect2(r.position.x, r.position.y + 208, 292, 42), 30, SOFT)
	p.text("YOU WON!" if place == 1 else "YOU CAME %s" % main_nth(place) if place > 0 else "YOU'RE IN THE NEXT ONE", Rect2(40, 790, 920, 116), 82 if place == 1 else 56, gold if place == 1 else SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)

static func main_nth(k: int) -> String:
	return "%d%s" % [k, ["TH", "ST", "ND", "RD"][k] if k < 4 else "TH"]

static func raced(p: VRPanel, rows: Array, can_leave: bool, online: bool, got: int, sub: String) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984), Color(0.055, 0.09, 0.07, 0.96), Trial.METAL[3], 7)
	p.text("RACE RESULTS", Rect2(40, 30, 920, 110), 84, Trial.METAL[3], HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text(sub, Rect2(80, 136, 840, 44), 30, SOFT)
	for c in [["DINO", 150, 300, HORIZONTAL_ALIGNMENT_LEFT], ["TIME", 510, 300, HORIZONTAL_ALIGNMENT_LEFT], ["WINS", 830, 110, HORIZONTAL_ALIGNMENT_CENTER]]:
		p.text(c[0], Rect2(c[1], 196, c[2], 40), 24, LIME, c[3])
	var y := 244.0
	var tall := minf(92.0, 420.0 / maxi(1, rows.size()))
	var h := tall - 10.0
	for r in rows:
		p.card(Rect2(44, y, 912, h), Color(1, 1, 1, 0.1 if r.me else 0.045), LIME, 3 if r.me else 0)
		p.text(main_nth(r.place), Rect2(56, y, 90, h), 34, Trial.METAL[maxi(0, 4 - r.place)], HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text(r.name, Rect2(150, y, 340, h), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		p.text(Trial.clock(r.secs) if r.secs > 0.0 else "%d of %d gates" % [r.at, r.of], Rect2(510, y, 300, h), 34, Color.WHITE if r.secs > 0.0 else SOFT, HORIZONTAL_ALIGNMENT_LEFT)
		p.text(str(r.wins), Rect2(830, y, 110, h), 38, Color("ffd23a"))
		y += tall
	_after(p, can_leave, online, got)

static func menu(p: VRPanel, head: String, items: Array, foot: String, sub := "") -> void:
	p.clear()
	var tall := (250.0 if sub != "" else 190.0) + items.size() * 116 + (110.0 if foot != "" else 24.0)
	var top := (1000.0 - tall) * 0.4
	p.card(Rect2(8, top, 984, tall))
	p.text(head, Rect2(40, top + 28, 920, 110), 84, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	if sub != "":
		p.text(sub, Rect2(80, top + 138, 840, 84), 32, SOFT)
	var y := top + 250.0 if sub != "" else top + 190.0
	for i in items.size():
		p.button(items[i][0], items[i][1], Rect2(120, y, 760, 98), i == 0)
		y += 116
	p.text(foot, Rect2(80, y, 840, 90), 28, SOFT)

## The big announcement before the scores. best: the winners, {name, sp, me}
static func won(p: VRPanel, seek: bool, mine: bool, best: Array) -> void:
	p.clear()
	var col := Species.RED if seek else Species.GREEN
	p.card(Rect2(8, 60, 984, 880), col.darkened(0.72), col, 14)
	p.text("ROUND OVER", Rect2(40, 84, 920, 60), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("SEEKERS" if seek else "HIDERS", Rect2(20, 140, 960, 170), 158, col.lightened(0.2), HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("WIN!", Rect2(20, 296, 960, 170), 158, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text(("Found everyone:" if seek else "Never found:"), Rect2(40, 474, 920, 44), 34, SOFT)
	var wide := mini(best.size(), 3)
	var rows := ceili(best.size() / 3.0)
	var h := 230.0 if rows == 1 else 122.0
	for i in best.size():
		var many := mini(best.size() - (i / 3) * 3, 3)
		var r := Rect2(500 - many * 152 + (i % 3) * 304 + 6, 526 + (i / 3) * (h + 10), 292, h)
		p.card(r, Color(1, 1, 1, 0.12), Color("ffd23a") if best[i].me else col, 6 if best[i].me else 3)
		p.picture("res://assets/face_%s.png" % Species.of(best[i].sp).file, Rect2(r.position + Vector2(16, 8), Vector2(260, h - 60)))
		if best[i].badge > 0:
			p.picture("res://assets/badge_%s.svg" % Skins.BADGE_FILES[best[i].badge], Rect2(r.position + Vector2(10, 10), Vector2(56, 56)))
		if best[i].hat > 0:
			p.picture("res://assets/icon_%s.png" % Gear.FILES[best[i].hat], Rect2(r.end.x - 74, r.position.y + 8, 64, 64))
		p.text(best[i].name, Rect2(r.position.x, r.end.y - 52, 292, 46), 32, Color("ffd23a") if best[i].me else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("YOU WON!" if mine else "BETTER LUCK NEXT ROUND", Rect2(40, 800, 920, 116), 82 if mine else 50, Color("ffd23a") if mine else SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)

static func results(p: VRPanel, won: String, rows: Array, can_leave: bool, online: bool, got: int) -> void:
	p.clear()
	var seek := won == "seeker"
	p.card(Rect2(8, 8, 984, 984), Color(0.055, 0.09, 0.07, 0.96), Species.RED if seek else Species.GREEN, 7)
	p.text("SEEKERS WIN!" if seek else "HIDERS WIN!", Rect2(40, 30, 920, 110), 88, Species.RED.lightened(0.15) if seek else Species.GREEN, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("Everyone was found" if seek else "Time ran out before everyone was found", Rect2(80, 136, 840, 44), 30, SOFT)
	for c in [["DINO", 70, 300, HORIZONTAL_ALIGNMENT_LEFT], ["THIS ROUND", 390, 300, HORIZONTAL_ALIGNMENT_LEFT], ["CAUGHT", 690, 130, HORIZONTAL_ALIGNMENT_CENTER], ["WINS", 830, 110, HORIZONTAL_ALIGNMENT_CENTER]]:
		p.text(c[0], Rect2(c[1], 196, c[2], 40), 24, LIME, c[3])
	var y := 244.0
	var tall := minf(92.0, 420.0 / maxi(1, rows.size()))      # up to seven dinos
	var h := tall - 10.0
	for r in rows:
		p.card(Rect2(44, y, 912, h), Color(1, 1, 1, 0.1 if r.me else 0.045), LIME, 3 if r.me else 0)
		var d := p.card(Rect2(62, y + h * 0.5 - 12, 24, 24), r.col, r.col, 0)
		d.add_theme_stylebox_override("panel", VRPanel.box(r.col, 12))
		p.text(r.name, Rect2(104, y, 280, h), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		p.text(r.did, Rect2(390, y, 300, h), 30, r.col.lightened(0.3), HORIZONTAL_ALIGNMENT_LEFT)
		p.text(str(r.caught), Rect2(690, y, 130, h), 38)
		p.text(str(r.wins), Rect2(830, y, 110, h), 38, Color("ffd23a"))
		y += tall
	_after(p, can_leave, online, got)

## The bottom of both score pages: XP, and what to do next.
static func _after(p: VRPanel, can_leave: bool, online: bool, got: int) -> void:
	var lv := Skins.level(Prefs.xp)
	var up := lv > Skins.level(Prefs.xp - got)
	p.text("LEVEL UP!  %d" % lv if up else "LEVEL %d" % lv, Rect2(56, 676, 250, 62), 34, Color("ffd23a"), HORIZONTAL_ALIGNMENT_LEFT, true)
	var new := Skins.ready() > 0
	bar(p, Rect2(316, 690, 260 if new else 420, 34))
	p.text("+%d XP" % got, Rect2(586 if new else 746, 676, 130 if new else 200, 62), 30, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	if new:
		p.button("skins", "UNLOCK!", Rect2(722, 674, 230, 66), true, 32)
	p.button("again", "PLAY AGAIN", Rect2(120, 752, 760, 104), true)
	if online:
		p.button("explore", "EXPLORE", Rect2(120, 872, 370, 86), false, 34)
	p.button("settings" if can_leave else "leave", "GAME SETUP" if can_leave else "LEAVE GAME", Rect2(510, 872, 370, 86) if online else Rect2(120, 872, 760, 86), false, 34 if online else 44)

static func controls(p: VRPanel, vr: bool) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 684))
	p.text("CONTROLS", Rect2(40, 24, 920, 70), 56, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	if vr:
		var a := ControlsArt.new()
		a.position = Vector2(0, 40)
		p.root.add_child(a)
	else:
		var y := 100.0
		for k in [["W A S D", "Run"], ["MOUSE", "Look around"], ["LEFT CLICK", "Swipe your claws to tag"], ["SHIFT", "Sneak: quiet steps"], ["SPACE", "Jump (hold to fly)"], ["RIGHT CLICK", "Special move (some you hold)"], ["Q / E  or  WHEEL", "Change dino"], ["1  2  3  4", "Pick a dino"], ["R", "Roar"], ["V", "Hold to talk to your team"], ["ESC", "Menu"], ["F11", "Full screen on or off"]]:
			p.text(k[0], Rect2(60, y, 380, 46), 30, Color("ff9a3c"), HORIZONTAL_ALIGNMENT_RIGHT)
			p.text(k[1], Rect2(480, y, 480, 46), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
			y += 36
	p.text("RUN: left stick, or squeeze both grips and pump your arms\nSNEAK: push the stick gently    FLY: arms up, then flap    TALK: just speak\nRAPTOR: hold trigger to sprint    T-REX: hold, let go to lunge\nTRICERATOPS: trigger to charge    TAG: touch with claws" if vr else "RAPTOR: hold to sprint    T-REX: hold, let go to lunge\nTRICERATOPS: click to charge until you hit something", Rect2(40, 540, 920, 144), 24 if vr else 27, SOFT)

static func rules(p: VRPanel) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.text("HOW TO PLAY", Rect2(40, 36, 920, 110), 84, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	var y := 150.0
	for r in [[Species.GREEN, "GREEN DINOS HIDE", "Get into the thick leaves and stay still. Last 3 minutes to win."], [Species.RED, "RED DINOS SEEK", "Get close to a hider and left click to tag them." if pc else "Touch a hider with your claws to tag them."],
			[Color("ffb03a"), "CAUGHT? YOU TURN RED", "You join the seekers and help find the rest."], [Color("58c7ff"), "FLYERS ONLY TAG FLYERS", "Only another Pteranodon can catch one."],
			[Color("ffcf5a"), "LISTEN, AND STAY QUIET", "Running is loud and shows on the sound ring. Sneak to hide."],
			[LIME, "OR HAVE A RACE", "Change the game in the lobby or in Play Solo."]]:
		p.card(Rect2(60, y, 880, 104), Color(1, 1, 1, 0.05), r[0], 0)
		var d := p.card(Rect2(60, y, 14, 104), r[0], r[0], 0)
		d.add_theme_stylebox_override("panel", VRPanel.box(r[0], 6))
		p.text(r[1], Rect2(100, y + 4, 820, 52), 36, r[0].lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, true)
		p.text(r[2], Rect2(100, y + 52, 820, 46), 28, SOFT, HORIZONTAL_ALIGNMENT_LEFT)
		y += 114
	p.button("home", "GOT IT", Rect2(220, 850, 560, 100), true)

## Every dino side by side with its ability, the buttons that step through them, and details of the one you are.
static func picker(p: VRPanel, cur: int, team: Color) -> void:
	p.clear()
	var amber := Color("ffb03a")
	for side in 2:           # which button goes which way
		var x := 4.0 if side == 0 else 1112.0
		p.card(Rect2(x, 116, 84, 130), Color(0.05, 0.09, 0.07, 0.94), LIME, 4)
		p.text((["Q", "E"] if pc else ["Y", "B"])[side], Rect2(x, 124, 84, 72), 54, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text(["PREV", "NEXT"][side], Rect2(x, 194, 84, 40), 21, Color.WHITE)
	for i in 4:
		var on := i == cur
		var s: Dictionary = Species.of(i)
		var r := Rect2(98 + i * 252, 4 if on else 34, 248, 352 if on else 304)
		p.card(r, Color(0.09, 0.17, 0.12, 0.97) if on else Color(0.05, 0.07, 0.06, 0.88), team if on else Color("51645a"), 9 if on else 3)
		p.picture("res://assets/face_%s.png" % s.file, Rect2(r.position + Vector2(12, 14), Vector2(224, 176 if on else 150)))
		if pc:
			p.text(str(i + 1), Rect2(r.position + Vector2(14, 10), Vector2(36, 40)), 28, Color.WHITE if on else SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)
		var y := r.end.y - (154 if on else 132)
		p.text(s.name, Rect2(r.position.x, y, 248, 46), 32 if on else 28, Color.WHITE if on else SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text("ABILITY", Rect2(r.position.x, y + 48, 248, 26), 18, SOFT)
		p.text(s.ability, Rect2(r.position.x, y + 74, 248, 42), 25 if on else 23, amber if on else amber.darkened(0.12), HORIZONTAL_ALIGNMENT_CENTER, true)
	var c: Dictionary = Species.of(cur)
	p.card(Rect2(98, 370, 1004, 126), Color(0.05, 0.09, 0.07, 0.96), team, 4)
	p.text(c.ability, Rect2(130, 378, 620, 56), 42, amber, HORIZONTAL_ALIGNMENT_LEFT, true)
	p.text((c.hint as String).replace("Hold trigger", "Hold right click").replace("Trigger:", "Right click:").replace("Flap your arms.", "Hold Space to fly.") if pc else c.hint, Rect2(130, 434, 640, 50), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	for b in 3:
		var col: Color = [LIME, amber, Color("58c7ff")][b]
		p.text(["SPEED", "REACH", "ESCAPE"][b], Rect2(790, 380 + b * 36, 110, 34), 23, SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
		for k in 5:
			var d := p.card(Rect2(914 + k * 34, 388 + b * 36, 28, 18), col, col, 0)
			d.add_theme_stylebox_override("panel", VRPanel.box(col if k < c.bars[b] else Color(1, 1, 1, 0.16), 5))

## Who is talking. rows: {name, col}
static func talkers(p: VRPanel, rows: Array) -> void:
	p.clear()
	var y := 0.0
	for r in rows:
		p.card(Rect2(4, y + 2, 432, 62), Color(0.03, 0.06, 0.04, 0.88), r.col, 4)
		p.picture("res://assets/talk.svg", Rect2(18, y + 9, 48, 48))
		p.text(r.name, Rect2(78, y + 2, 350, 62), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		y += 70

## Shown while exploring between rounds.
static func roam(p: VRPanel, wait: String, note: String, loud: int) -> void:
	p.clear()
	p.card(Rect2(6, 4, 788, 180), Color(0.03, 0.05, 0.04, 0.86), LIME, 4)
	p.text("EXPLORING", Rect2(150, 8, 500, 72), 50, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text(wait, Rect2(16, 80, 768, 50), 34, Color("ffd23a"))
	p.text(note, Rect2(16, 128, 768, 46), 29, Color.WHITE)
	for i in 5:
		var c := Color("a6e04a") if i < 1 else (Color("ffb03a") if i < 3 else Color("ff5a24"))
		var h := 14.0 + i * 8.0
		var d := p.card(Rect2(650 + i * 24, 70 - h, 17, h), c, c, 0)
		d.add_theme_stylebox_override("panel", VRPanel.box(c if i < loud else Color(0, 0, 0, 0.4), 5))

static func strip(p: VRPanel, clock: String, hiders: int, seekers: int, note: String, seeking: bool, loud := 0) -> void:
	p.clear()
	p.card(Rect2(290, 6, 220, 84), Color(0.03, 0.05, 0.04, 0.9), Species.RED if seeking else Species.GREEN, 4)
	p.text(clock, Rect2(290, 6, 220, 84), 54, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	for i in hiders + seekers:
		for s in 2:
			var on := i < (hiders if s == 0 else seekers)
			var c: Color = Species.GREEN if s == 0 else Species.RED
			var x := 252 - i * 36 if s == 0 else 520 + i * 36
			var d := p.card(Rect2(x, 34, 28, 28), c, c, 0)
			d.add_theme_stylebox_override("panel", VRPanel.box(c if on else Color(0, 0, 0, 0.35), 14, 3, c.darkened(0.2)))
	p.text(note, Rect2(0, 94, 800, 44), 32, Species.RED.lightened(0.35) if seeking else Species.GREEN.lightened(0.4))
	# how much noise you are making
	p.text("QUIET" if loud <= 1 else ("LOUD!" if loud >= 4 else "NOISE"), Rect2(190, 142, 150, 44), 30, SOFT if loud <= 1 else Color("ffb03a"), HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 5:
		var c := Color("a6e04a") if i < 1 else (Color("ffb03a") if i < 3 else Color("ff5a24"))
		var h := 12.0 + i * 5.0
		var d := p.card(Rect2(360 + i * 32, 178 - h, 22, h), c, c, 0)
		d.add_theme_stylebox_override("panel", VRPanel.box(c if i < loud else Color(0, 0, 0, 0.4), 5))
