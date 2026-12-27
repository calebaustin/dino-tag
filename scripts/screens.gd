class_name Screens
extends RefCounted
## Lays out every 2D screen: menus, score table, dino picker, controls card, heads-up strip.
static var LIME := Color("ffe650")      # both change with the menu theme
static var pc := false         # mouse and keyboard wording
static var SOFT := Color("f0ffe4")

static func home(p: VRPanel, who: String, note: String, version: String, fresh := "") -> void:
	p.clear()
	p.card(Rect2(8, 300, 984, 692))
	p.picture("res://assets/logo.png", Rect2(240, 0, 520, 420))
	var badge: String = Skins.BADGE_FILES[Prefs.use.badge]
	p.button("name", who, Rect2(56, 424, 424, 84), false, 38)
	if badge != "":
		p.picture("res://assets/badge_%s.svg" % badge, Rect2(410, 432, 60, 60))
	# how close the next prize is
	var ready := Skins.ready() > 0
	p.button("prize", "", Rect2(500, 424, 444, 84), ready)
	p.picture("res://assets/ui_star.svg", Rect2(504, 412, 96, 96))
	p.text(str(Skins.level(Prefs.xp)), Rect2(504, 422, 96, 80), 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	if ready:
		p.text("PICK A PRIZE!", Rect2(604, 424, 250, 76), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	else:
		bar(p, Rect2(606, 446, 246, 34))
	p.picture("res://assets/ui_skins.svg", Rect2(856, 412, 92, 92))
	p.button("host", "HOST", Rect2(56, 522, 434, 148), true, 64)
	p.button("join", "JOIN", Rect2(510, 522, 434, 148), true, 64)
	var row := [["solo", "SOLO"], ["trials", "TRIALS"]] + ([] if OS.has_feature("store") else [["online", "ONLINE"]]) + [["quests", "QUESTS"], ["skins", "LOCKER"]]      # the store build leaves the online trial out
	var w := (888.0 - 16.0 * (row.size() - 1)) / row.size()
	for i in row.size():
		p.button(row[i][0], row[i][1], Rect2(56 + i * (w + 16), 684, w, 142), false, 32, true)
	if ready:
		p.bubble(Vector2(936, 694), str(Skins.ready()))
	var small := [["rules", "HELP"], ["options", "SETTINGS"]] + ([["quit", "QUIT"]] if pc else [])
	w = (888.0 - 16.0 * (small.size() - 1)) / small.size()
	for i in small.size():
		p.button(small[i][0], small[i][1], Rect2(56 + i * (w + 16), 838, w, 66), false, 28)
	var new_here := Prefs.xp == 0 and not Prefs.schooled
	if note == "" and (fresh != "" or new_here):
		var both := fresh != "" and new_here
		if new_here:
			p.button("school", "NEW? START HERE!", Rect2(56, 908, 384, 60) if both else Rect2(220, 908, 560, 60), true, 30)
		if fresh != "":
			p.button("update", "NEW VERSION %s!" % fresh, Rect2(456, 908, 384, 60) if both else Rect2(220, 908, 560, 60), true, 30)
	else:
		p.text(note if note != "" else "Playing with friends? Get on the same wifi", Rect2(56, 904, 780, 56), 27, LIME if note != "" else SOFT)
	p.text("v" + version, Rect2(850, 912, 90, 40), 22, SOFT)

## Playing by yourself: pick a game and a map by their pictures.
static func solo(p: VRPanel, game: int, race_sp: int, place: int, dome: int) -> void:
	p.clear()
	p.card(Rect2(8, 60, 984, 900))
	p.banner("PLAY SOLO", Rect2(40, 52, 920, 104))
	games(p, 176.0, game)
	p.text(["One seeks. The rest hide. Last 3 minutes to win!", "1 lap. Everyone is the same dino", "3 laps. Be any dino, and swap any time"][game], Rect2(60, 366, 880, 44), 30, SOFT)
	map_button(p, Rect2(56, 418, 434, 176), place)
	p.card(Rect2(510, 418, 434, 176), Color(1, 1, 1, 0.05))
	p.text("DINOS", Rect2(510, 424, 434, 52), 34, SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.button("fewer", "-", Rect2(526, 480, 104, 96), false, 60)
	p.text(str(dome), Rect2(640, 474, 174, 104), 84, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.button("more", "+", Rect2(824, 480, 104, 96), false, 60)
	if game == 0:
		p.button("solo_hide", "HIDE", Rect2(56, 612, 434, 160), true, 68)
		p.button("solo_seek", "SEEK", Rect2(510, 612, 434, 160), true, 68)
	elif game == 1:
		p.button("start_solo", "RACE!", Rect2(56, 612, 520, 160), true, 72)
		dino_button(p, Rect2(596, 612, 348, 160), race_sp)
	else:
		p.button("start_solo", "RACE!", Rect2(56, 612, 888, 160), true, 80)
	p.button("home", "BACK", Rect2(300, 800, 400, 96), false, 42)

## Three pictures to pick a game from.
static func games(p: VRPanel, y: float, now: int, h := 182.0) -> void:
	for i in 3:
		var r := Rect2(56 + i * 302, y, 284, h)
		p.button("game:%d" % i, "", r, i == now)
		p.picture("res://assets/ui_%s.svg" % ["hide", "race", "game"][i], Rect2(r.position + Vector2(0, 6), Vector2(284, h - 72)))
		p.text(["HIDE & SEEK", "SAME DINO RACE", "WILD RACE"][i], Rect2(r.position.x + 8, r.end.y - 66, 268, 48), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		if i == now:
			p.picture("res://assets/ui_check.svg", Rect2(r.end - Vector2(50, h + 8), Vector2(56, 56)))

static func map_button(p: VRPanel, r: Rect2, place: int) -> void:
	p.button("maps", "", r)
	var pic := Rect2(r.position + Vector2(14, 12), Vector2(r.size.x - 28, r.size.y - 74))
	if place == Land.RANDOM:
		p.picture("res://assets/ui_surprise.svg", pic)
	else:
		p.photo("res://assets/map_%s.jpg" % Land.FILES[place], pic)
	p.text("ANY MAP" if place == Land.RANDOM else Land.NAMES[place], Rect2(r.position.x + 10, r.end.y - 64, r.size.x - 20, 46), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)

static func dino_button(p: VRPanel, r: Rect2, sp: int) -> void:
	p.button("race_dino_", "", r)
	p.root.get_child(-1).set_meta("id", "race_dino")
	p.picture("res://assets/face_%s.png" % Species.of(sp).file, Rect2(r.position + Vector2(10, 6), Vector2(r.size.x - 20, r.size.y - 66)))
	p.text(Species.of(sp).name, Rect2(r.position.x + 8, r.end.y - 62, r.size.x - 16, 46), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)

## Getting a new version. step: "ask", "load", "check", "ready" or "failed".
static func update(p: VRPanel, now: String, fresh: String, step: String, part: float, megabytes: int, why: String) -> void:
	p.clear()
	p.card(Rect2(8, 160, 984, 680))
	p.banner({"ask": "UPDATE DINO TAG", "load": "DOWNLOADING...", "check": "CHECKING IT...", "ready": "READY!", "failed": "UPDATE DIDN'T WORK"}[step], Rect2(40, 184, 920, 100))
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
		p.text(t, Rect2(90, 366, 820, 150), 31, Color("ffe650") if step == "failed" else SOFT)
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
	var rad := int(r.size.y * 0.5)
	p._flat(p.root, r, Color(0.02, 0.07, 0.06, 0.75), rad, 5)
	var w := (r.size.x - 10.0) * float(pr[0]) / float(pr[1])
	if w > 12.0:
		p._flat(p.root, Rect2(r.position + Vector2(5, 5), Vector2(w, r.size.y - 10)), Color("ff9d1c"), rad - 5)
		p._flat(p.root, Rect2(r.position + Vector2(9, 7), Vector2(maxf(w - 8, 4), (r.size.y - 10) * 0.36)), Color(1, 1, 1, 0.4), 5)

const TABS := [["skins", "SKINS"], ["wear", "WEAR"], ["call", "ROARS"], ["theme", "MENUS"], ["badge", "BADGES"]]

## Everything you can unlock. tab: which shelf; sp: whose skins; look: the one being looked at.
static func locker(p: VRPanel, tab: String, sp: int, look: int) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	var pr := Skins.progress(Prefs.xp)
	var free := Skins.ready()
	var lv := Skins.level(Prefs.xp)
	p.banner("LOCKER", Rect2(40, 34, 420, 88))
	p.picture("res://assets/ui_star.svg", Rect2(462, 20, 90, 90))
	p.text(str(lv), Rect2(462, 28, 90, 76), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	bar(p, Rect2(556, 60, 300, 36))
	p.picture("res://assets/ui_skins.svg", Rect2(862, 26, 86, 86))
	p.text("TOP LEVEL!" if lv >= Skins.TOP else "%d of %d" % pr, Rect2(556, 28, 300, 34), 22, SOFT)
	for i in TABS.size():
		p.button("tab:" + TABS[i][0], TABS[i][1], Rect2(48 + i * 181, 116, 178, 66), TABS[i][0] == tab, 30)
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
		_swatch(p, tab, k, Rect2(r.position + Vector2(18, 16), Vector2(256, h - 86)))
		if k == look:
			p.card(r.grow(3), Color(0, 0, 0, 0.001), Color("ffe650"), 9)
		p.text(names[k], Rect2(r.position.x + 6, r.end.y - 68, 280, 46), 30, Color.WHITE if own else SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)
		if on or not own:      # a tick for what you're using, a padlock for what you haven't got
			p.picture("res://assets/ui_%s.svg" % ("check" if on else "lock"), Rect2(r.end.x - 62, r.position.y - 4, 60, 60), null, Color.WHITE if on or free == 0 else Color(1.0, 1.0, 1.0, 0.75))
	var mine := Skins.owned(sp, look) if tab == "skins" else Skins.has(tab, look)
	var road := Quests.where(sp, [tab, look])
	var tip: String = {"skins": "Patterns for each dino", "wear": "Hidden while you hide", "call": "Your roar, for every dino", "theme": "Changes how your own menus look", "badge": "Shows beside your name"}[tab]
	if not mine:
		tip = "Prize %d on the %s road" % [road[1] + 1, Species.of(road[0]).name] if not road.is_empty() else "Use a free pick. You get one at level %d" % Skins.next_pick() if Skins.next_pick() > 0 else "Use a free pick"
	p.text("You can unlock %d %s: pick anything" % [free, "thing" if free == 1 else "things"] if free > 0 and not mine else tip if free > 0 or Skins.count() >= Skins.total() else tip, Rect2(40, 780, 920, 54), 27, Color("ffe650") if free > 0 else SOFT)
	if free > 0 and not mine:
		p.button("skin_get" if tab == "skins" else "item_get", "UNLOCK " + names[look], Rect2(50, 844, 600, 116), true, 38)
		p.button("skins_no", "BACK", Rect2(670, 844, 280, 116), false, 40)
	else:
		p.button("quests", "QUESTS", Rect2(50, 844, 540, 116), true, 48)
		p.button("skins_no", "BACK", Rect2(610, 844, 340, 116), false, 44)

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
		"call": p.picture("res://assets/ui_call.svg", r.grow(-4))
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
	p.banner("TIME TRIALS", Rect2(40, 20, 920, 84))
	p.text("One dino, one course, against the clock", Rect2(40, 98, 920, 40), 27, SOFT)
	for i in 4:
		var r := Rect2(50 + i * 228, 146, 216, 176)
		p.button("trial_map:%d" % i, "", r, i == map)
		p.photo("res://assets/map_%s.jpg" % Land.FILES[i], Rect2(r.position + Vector2(10, 10), Vector2(196, 118)))
		p.text(Land.NAMES[i], Rect2(r.position.x, r.position.y + 130, 216, 42), 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		var d := Rect2(50 + i * 228, 334, 216, 176)
		p.button("trial_sp:%d" % i, "", d, i == sp)
		p.picture("res://assets/face_%s.png" % Species.of(i).file, Rect2(d.position + Vector2(20, 6), Vector2(176, 122)))
		p.text(Species.of(i).name, Rect2(d.position.x, d.position.y + 130, 216, 42), 23, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		medal(p, int(Prefs.medals.get(Trial.key(map, i), 0)), Rect2(d.position + Vector2(168, 8), Vector2(40, 40)))
	p.card(Rect2(50, 524, 900, 236), Color(0, 0, 0, 0.35), LIME, 0)
	p.text(Trial.HINTS[sp], Rect2(70, 530, 860, 50), 29, LIME)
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
	p.banner("NEW BEST TIME!" if r.new else "FINISHED!", Rect2(40, 118, 920, 100))
	p.text("%s  |  %s" % [Species.of(sp).name, Land.NAMES[map]], Rect2(40, 214, 920, 44), 29, SOFT)
	medal(p, r.medal, Rect2(110, 290, 200, 200))
	p.text(Trial.MEDALS[r.medal] if r.medal > 0 else "NO MEDAL YET", Rect2(60, 494, 300, 50), 34, Trial.METAL[r.medal], HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text(Trial.clock(r.time), Rect2(360, 280, 590, 150), 124, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("Best: " + Trial.clock(r.best), Rect2(360, 426, 590, 46), 33, SOFT)
	p.text("You have the gold!" if r.medal == 3 else "%s needs %s" % [Trial.MEDALS[r.medal + 1].capitalize(), Trial.clock(Trial.target(map, sp, r.medal + 1))], Rect2(360, 472, 590, 46), 33, Trial.METAL[mini(3, r.medal + 1)])
	p.text("LEVEL %d" % Skins.level(Prefs.xp), Rect2(80, 556, 200, 56), 32, Color("ffe650"), HORIZONTAL_ALIGNMENT_LEFT, true)
	bar(p, Rect2(290, 568, 420, 32))
	p.text("+%d XP" % r.xp, Rect2(720, 556, 200, 56), 32, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.button("trial_again", "TRY AGAIN", Rect2(120, 630, 760, 104), true)
	p.button("trial_list", "COURSES", Rect2(120, 750, 370, 90), false, 36)
	p.button("skins" if Skins.ready() > 0 else "trial_home", "UNLOCK!" if Skins.ready() > 0 else "HOME", Rect2(510, 750, 370, 90), Skins.ready() > 0, 36)

## The strip at the top during a course.
static func trial_strip(p: VRPanel, clock: String, now: int, of: int, note: String, col: Color) -> void:
	p.clear()
	p.chunk(p.root, Rect2(236, 2, 328, 104), col.darkened(0.35))
	p.text(clock, Rect2(236, -2, 328, 98), 66, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.picture("res://assets/ui_race.svg", Rect2(580, 16, 70, 70))
	p.text("%d/%d" % [now, of], Rect2(652, 6, 146, 92), 48, LIME, HORIZONTAL_ALIGNMENT_LEFT, true)
	p.text(note, Rect2(0, 112, 800, 56), 40, col.lightened(0.45), HORIZONTAL_ALIGNMENT_CENTER, true)

## Playing over the internet with a code. ready: is the meeting place switched on?
static func online(p: VRPanel, state: String, note: String) -> void:
	p.clear()
	p.card(Rect2(8, 120, 984, 740))
	p.banner("PLAY ONLINE", Rect2(40, 140, 920, 100))
	p.text("TRIAL", Rect2(780, 160, 170, 40), 26, LIME, HORIZONTAL_ALIGNMENT_RIGHT, true)
	p.text("Play with friends in other homes, on headsets or PCs. Only people you give your code to can join. The same wifi is always smoother.", Rect2(80, 240, 840, 124), 29, SOFT)
	if state == "ready":
		p.button("online_host", "HOST ONLINE", Rect2(120, 386, 760, 116), true, 50)
		p.button("online_code", "ENTER A FRIEND'S CODE", Rect2(120, 520, 760, 104), false, 40)
	else:
		p.card(Rect2(120, 392, 760, 210), Color(0, 0, 0, 0.35), LIME, 0)
		p.text({"asking": "Checking...", "off": "Online play isn't switched on yet.\nIt will work here as soon as it is, with no update needed.", "nonet": "Couldn't reach the internet from this device."}[state], Rect2(150, 392, 700, 210), 33, Color("ffe650"))
	p.text(note, Rect2(80, 632, 840, 66), 28, Color("ffe650"))
	p.button("home", "BACK", Rect2(300, 716, 400, 96), false, 40)

## A friend's five letters.
static func letters(p: VRPanel, now: String, note: String) -> void:
	p.clear()
	p.card(Rect2(8, 160, 984, 680))
	p.banner("FRIEND'S CODE", Rect2(40, 176, 920, 80))
	p.text(note if note != "" else "Five letters, shown in their lobby", Rect2(60, 254, 880, 46), 28, Color("ffe650") if note != "" else SOFT)
	for i in 5:
		var r := Rect2(240 + i * 106, 312, 96, 110)
		p.card(r, Color(0, 0, 0, 0.45), Color("ffe650"), 4)
		p.text(now[i] if i < now.length() else "", r, 66, Color("ffe650"), HORIZONTAL_ALIGNMENT_CENTER, true)
	for i in Relay.LETTERS.length():
		p.button("let:" + Relay.LETTERS[i], Relay.LETTERS[i], Rect2(62 + (i % 10) * 88, 448 + (i / 10) * 96, 82, 88), false, 42)
	p.button("let:<", "DELETE", Rect2(62, 660, 270, 100), false, 36)
	p.button("online", "BACK", Rect2(348, 660, 270, 100), false, 36)
	p.button("let_go", "JOIN", Rect2(634, 660, 302, 100), true, 46)

## Picking a map. now: the current choice.
static func maps(p: VRPanel, now: int) -> void:
	p.clear()
	p.card(Rect2(8, 100, 984, 790))
	p.banner("PICK A MAP", Rect2(40, 116, 920, 84))
	for i in Land.NAMES.size():
		var r := Rect2(50 + (i % 3) * 304 + (152 if i > 2 else 0), 214 + (i / 3) * 264, 292, 250)
		p.button("map:%d" % i, "", r, i == now, 30)
		var pic := Rect2(r.position + Vector2(12, 12), Vector2(268, 162))
		if i == Land.RANDOM:
			p.card(pic, Color(0.05, 0.09, 0.07), LIME, 0)
			p.text("?", pic, 130, Color("ffe650"), HORIZONTAL_ALIGNMENT_CENTER, true)
		else:
			p.photo("res://assets/map_%s.jpg" % Land.FILES[i], pic)
		p.text("RANDOM" if i == Land.RANDOM else Land.NAMES[i], Rect2(r.position.x + 4, r.position.y + 180, 284, 62), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.button("maps_no", "BACK", Rect2(300, 756, 400, 96), false, 40)

## The waiting room. rows: {name, sp, tag, me, cpu} for each player.
static func lobby(p: VRPanel, room: String, rows: Array, host: bool, cpu: bool, most: int, note: String, place: String, voice: String, code: String, warn: String, online_code := "", game := 0, race_sp := 0) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.banner(room, Rect2(40, 32, 920, 88))
	p.text("Voice: " + voice, Rect2(40, 118, 920, 38), 24, SOFT)
	for i in most:         # every dino in the dome, by its face
		var r := Rect2(50 + (i % 3) * 302, 158 + (i / 3) * 154, 296, 148)
		if i < rows.size():
			var it: Dictionary = rows[i]
			p.card(r, Color(0, 0.08, 0.06, 0.5 if it.me else 0.32), LIME if it.me else Color.TRANSPARENT, 6 if it.me else 0)
			p.picture("res://assets/face_%s.png" % Species.of(it.sp).file, Rect2(r.position + Vector2(48, 4), Vector2(200, 100)))
			p.text(it.name, Rect2(r.position.x + 8, r.end.y - 50, 280, 46), 34, LIME if it.me else SOFT if it.cpu else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
			if it.cpu:
				p.picture("res://assets/ui_cpu.svg", Rect2(r.position + Vector2(8, 8), Vector2(46, 46)))
			elif it.tag == "Host":
				p.picture("res://assets/ui_host.svg", Rect2(r.position + Vector2(8, 8), Vector2(46, 46)))
			if it.badge > 0:
				p.picture("res://assets/badge_%s.svg" % Skins.BADGE_FILES[it.badge], Rect2(r.end.x - 58, r.position.y + 8, 50, 50))
			if it.talk:
				p.picture("res://assets/ui_call.svg", Rect2(r.end.x - 58, r.position.y + 58, 46, 46))
		else:
			p.card(r, Color(0, 0.06, 0.05, 0.22), Color(0, 0.06, 0.05, 0.3), 5)
			p.picture("res://assets/ui_skins.svg", Rect2(r.position + Vector2(98, 6), Vector2(100, 94)), null, Color(1, 1, 1, 0.35))
			p.text("OPEN", Rect2(r.position.x, r.end.y - 48, 296, 42), 28, Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_CENTER, true)
	var prize := Skins.ready() > 0
	if host:
		for i in 3:
			var r := Rect2(50 + i * 302, 470, 296, 94)
			p.button("game:%d" % i, "", r, i == game)
			p.picture("res://assets/ui_%s.svg" % ["hide", "race", "game"][i], Rect2(r.position + Vector2(12, 8), Vector2(72, 72)))
			p.text(["HIDE & SEEK", "SAME RACE", "WILD RACE"][i], Rect2(r.position.x + 86, r.position.y, 204, 84), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		var at := Land.NAMES.find(place)
		map_button(p, Rect2(50, 574, 296, 170), at if at >= 0 else Land.RANDOM)
		p.card(Rect2(352, 574, 296, 166), Color(1, 1, 1, 0.05))
		p.text("DINOS", Rect2(352, 578, 296, 48), 32, SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)
		p.button("fewer", "-", Rect2(362, 632, 88, 96), false, 56)
		p.text(str(rows.size()), Rect2(452, 624, 96, 104), 78, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
		p.button("more", "+", Rect2(550, 632, 88, 96), false, 56)
		if game == 1:
			dino_button(p, Rect2(654, 574, 296, 170), race_sp)
		elif game == 0:
			p.button("cpu", "CPU SEEKER: %s" % ("ON" if cpu else "OFF"), Rect2(654, 574, 296, 170), cpu, 32, true)
		else:
			p.card(Rect2(654, 574, 296, 166), Color(1, 1, 1, 0.05))
			p.text("3 laps!\nBe any dino", Rect2(654, 574, 296, 166), 34, Color.WHITE)
		p.button("start", "START!", Rect2(50, 754, 598, 138), true, 76)
		p.button("explore", "EXPLORE", Rect2(654, 754, 144, 138), false, 28, true)
		p.button("skins", "PRIZE!" if prize else "LOCKER", Rect2(806, 754, 144, 138), prize, 28, true)
		p.button("leave", "CLOSE", Rect2(50, 902, 210, 66), false, 28)
		p.text(note if note != "" else warn if warn != "" else ("Friends pick ONLINE. Code:  %s" % online_code if online_code != "" else "Friends press JOIN. Code:  %s" % code if code != "" else "No wifi, so friends can't join"), Rect2(270, 900, 680, 68), 32, LIME)
	else:
		p.card(Rect2(50, 476, 898, 176), Color(1, 1, 1, 0.05))
		p.picture("res://assets/ui_%s.svg" % ["hide", "race", "game"][game], Rect2(70, 494, 140, 140))
		p.text(["HIDE & SEEK", "SAME DINO RACE", "WILD RACE"][game], Rect2(220, 486, 700, 72), 52, LIME, HORIZONTAL_ALIGNMENT_LEFT, true)
		p.text("Map: %s%s" % [place.capitalize(), "   |   Dino: " + Species.of(race_sp).name.capitalize() if game == 1 else ""], Rect2(224, 554, 700, 42), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		p.text("Go through every gate in order" if game > 0 else "The CPU seeks first" if cpu else "One of you seeks first", Rect2(224, 598, 700, 42), 28, SOFT, HORIZONTAL_ALIGNMENT_LEFT)
		p.text(note if note != "" else "Waiting for the host to start...", Rect2(60, 656, 880, 48), 34, LIME)
		p.button("explore", "EXPLORE!", Rect2(50, 710, 900, 140), true, 72)
		p.button("skins", "PRIZE!" if prize else "LOCKER", Rect2(50, 864, 442, 96), prize)
		p.button("leave", "LEAVE", Rect2(508, 864, 442, 96))

## Looking for games. games: [{id, text, ok}]; an id of "" can't be picked.
static func join(p: VRPanel, games: Array, note: String, slow: bool, me: String, version: String) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.banner("PICK A GAME" if not games.is_empty() else "LOOKING...", Rect2(40, 28, 920, 96))
	p.text(note if note != "" else ("Searching this wifi for games" if me != "" else "This device isn't on wifi. Connect it, then refresh"), Rect2(60, 124, 880, 84), 29, Color("ffe650") if note != "" or me == "" else SOFT)
	var y := 216.0
	for i in mini(games.size(), 4):
		var g: Dictionary = games[i]
		if g.ok:
			p.button(g.id, g.text, Rect2(60, y, 880, 100), i == 0, 40)
		else:
			p.card(Rect2(60, y, 880, 100), Color(0, 0, 0, 0.25), Color("51645a"), 3)
			p.text(g.text, Rect2(80, y, 840, 100), 32, LIME)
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
	p.text("v%s%s" % [version, "      This device: " + me if me != "" else ""], Rect2(40, 906, 920, 66), 24, SOFT)

static func connecting(p: VRPanel, to: String, note: String) -> void:
	p.clear()
	p.card(Rect2(8, 260, 984, 470))
	p.banner("JOINING...", Rect2(40, 290, 920, 100))
	p.text(to, Rect2(60, 392, 880, 60), 38, Color.WHITE)
	p.text(note, Rect2(60, 456, 880, 60), 28, SOFT)
	p.button("cancel", "CANCEL", Rect2(220, 570, 560, 100), false)

## Typing the host's code. Works with the lasers, or the number keys on a keyboard.
static func code(p: VRPanel, now: String, note: String) -> void:
	p.clear()
	p.card(Rect2(150, 60, 700, 890))
	p.banner("GAME CODE", Rect2(170, 76, 660, 78))
	p.text(note if note != "" else "It's at the bottom of the host's lobby", Rect2(180, 152, 640, 62), 26, Color("ffe650") if note != "" else SOFT)
	p.card(Rect2(230, 222, 540, 100), Color(0, 0, 0, 0.45), Color("ffe650"), 4)
	p.text(now + "_", Rect2(230, 222, 540, 100), 56, Color("ffe650"), HORIZONTAL_ALIGNMENT_CENTER, true)
	for i in 12:
		var k: String = ["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0", "<"][i]
		p.button("num:" + k, "DEL" if k == "<" else k, Rect2(230 + (i % 3) * 184, 344 + (i / 3) * 106, 172, 96), false, 44)
	p.button("code_go", "JOIN", Rect2(510, 786, 260, 110), true, 44)
	p.button("join", "BACK", Rect2(230, 786, 260, 110), false, 38)

static func options(p: VRPanel) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.banner("SETTINGS", Rect2(40, 30, 920, 100))
	var on := func(b: bool): return "ON" if b else "OFF"
	var rows := [["name", "YOUR NAME", Prefs.player_name], ["set_ring", "SOUND RING", on.call(Prefs.ring)], ["set_sound", "GAME SOUNDS", "%d%%" % (Prefs.loud * 25) if Prefs.loud > 0 else "OFF"], ["set_voice", "TEAM VOICE", Prefs.voice_name()]]
	if pc:
		rows += [["set_mouse", "MOUSE SPEED", "%d%%" % roundi(Prefs.mouse * 100)], ["set_full", "FULL SCREEN", on.call(Prefs.full)]]
	else:
		rows += [["set_turn", "TURNING", "SMOOTH" if Prefs.smooth_turn else "SNAP"], ["set_comfort", "DARK EDGES", on.call(Prefs.comfort)], ["set_stick", "RUN WITH", "RIGHT STICK" if Prefs.lefty else "LEFT STICK"], ["set_buzz", "RUMBLE", on.call(Prefs.rumble)]]
	var tall := 150.0 if not pc else 186.0
	for i in rows.size():
		var at := Vector2(48 + (i % 2) * 456, 146 + (i / 2) * (tall + 4))
		p.card(Rect2(at, Vector2(448, tall)), Color(0, 0, 0, 0.13), LIME, 0)
		p.text(rows[i][1], Rect2(at + Vector2(16, 4), Vector2(416, tall - 100)), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		p.button(rows[i][0], rows[i][2], Rect2(at + Vector2(24, tall - 96), Vector2(400, 86)), false, 40)
	p.text("Voice is only for wifi games. Your team hears you, and nothing is recorded." if pc else "Voice is for your team in wifi games, and nothing is recorded. Snap turning and dark edges help with queasiness.", Rect2(80, 764, 840, 80), 28, SOFT)
	p.button("home", "DONE", Rect2(220, 850, 560, 104), true)

static func typing(p: VRPanel, now: String) -> void:
	p.clear()
	p.card(Rect2(8, 130, 984, 740))
	p.banner("YOUR NAME", Rect2(40, 144, 920, 74))
	p.card(Rect2(150, 224, 700, 100), Color(0, 0, 0, 0.45), Color("ffe650"), 4)
	p.text((now + "_") if now.length() < 12 else now, Rect2(150, 224, 700, 100), 56, Color("ffe650"), HORIZONTAL_ALIGNMENT_CENTER, true)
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
	p.page(Rect2(8, 60, 984, 880), Color("d98a10"), Color("fff0c2"))
	p.rays(Rect2(36, 88, 928, 816), Color(1, 0.95, 0.5, 0.22))
	p.text("RACE OVER", Rect2(40, 84, 920, 60), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	if rows.is_empty():
		return
	p.text(rows[0].name, Rect2(50, 134, 900, 150), 118, Color("ffe650"), HORIZONTAL_ALIGNMENT_CENTER, true)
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
	p.card(Rect2(8, 8, 984, 984))
	p.banner("RACE RESULTS", Rect2(40, 30, 920, 110))
	p.text(sub, Rect2(80, 134, 840, 40), 28, SOFT)
	for c in [["DINO", 150, 300, HORIZONTAL_ALIGNMENT_LEFT], ["TIME", 510, 300, HORIZONTAL_ALIGNMENT_LEFT], ["WINS", 830, 110, HORIZONTAL_ALIGNMENT_CENTER]]:
		p.text(c[0], Rect2(c[1], 172, c[2], 40), 28, LIME, c[3])
	var y := 216.0
	var tall := minf(84.0, 370.0 / maxi(1, rows.size()))
	var h := tall - 10.0
	for r in rows:
		p.card(Rect2(44, y, 912, h), Color(1, 1, 1, 0.1 if r.me else 0.045), LIME, 3 if r.me else 0)
		p.text(main_nth(r.place), Rect2(56, y, 90, h), 34, Trial.METAL[maxi(0, 4 - r.place)], HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text(r.name, Rect2(150, y, 340, h), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		p.text(Trial.clock(r.secs) if r.secs > 0.0 else "%d of %d gates" % [r.at, r.of], Rect2(510, y, 300, h), 34, Color.WHITE if r.secs > 0.0 else SOFT, HORIZONTAL_ALIGNMENT_LEFT)
		p.text(str(r.wins), Rect2(830, y, 110, h), 38, Color("ffe650"))
		y += tall
	_after(p, can_leave, online, got)

static func menu(p: VRPanel, head: String, items: Array, foot: String, sub := "") -> void:
	p.clear()
	var tall := (250.0 if sub != "" else 190.0) + items.size() * 116 + (110.0 if foot != "" else 24.0)
	var top := (1000.0 - tall) * 0.4
	p.card(Rect2(8, top, 984, tall))
	p.banner(head, Rect2(40, top + 28, 920, 110))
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
	p.page(Rect2(8, 60, 984, 880), Color("b32318") if seek else Color("2a9a3c"), Color("fff0c2"))
	p.rays(Rect2(36, 88, 928, 816), Color(1, 0.9, 0.5, 0.16))
	p.text("ROUND OVER", Rect2(40, 84, 920, 60), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("SEEKERS" if seek else "HIDERS", Rect2(50, 134, 900, 170), 158, Color("ffe650"), HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("WIN!", Rect2(20, 296, 960, 170), 158, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text(("Found everyone:" if seek else "Never found:"), Rect2(40, 474, 920, 44), 34, SOFT)
	var wide := mini(best.size(), 3)
	var rows := ceili(best.size() / 3.0)
	var h := 230.0 if rows == 1 else 122.0
	for i in best.size():
		var many := mini(best.size() - (i / 3) * 3, 3)
		var r := Rect2(500 - many * 152 + (i % 3) * 304 + 6, 526 + (i / 3) * (h + 10), 292, h)
		p.card(r, Color(1, 1, 1, 0.12), Color("ffe650") if best[i].me else col, 6 if best[i].me else 3)
		p.picture("res://assets/face_%s.png" % Species.of(best[i].sp).file, Rect2(r.position + Vector2(16, 8), Vector2(260, h - 60)))
		if best[i].badge > 0:
			p.picture("res://assets/badge_%s.svg" % Skins.BADGE_FILES[best[i].badge], Rect2(r.position + Vector2(10, 10), Vector2(56, 56)))
		if best[i].hat > 0:
			p.picture("res://assets/icon_%s.png" % Gear.FILES[best[i].hat], Rect2(r.end.x - 74, r.position.y + 8, 64, 64))
		p.text(best[i].name, Rect2(r.position.x, r.end.y - 52, 292, 46), 32, Color("ffe650") if best[i].me else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("YOU WON!" if mine else "GET THEM NEXT TIME!", Rect2(40, 800, 920, 116), 82 if mine else 50, Color("ffe650") if mine else SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)

static func results(p: VRPanel, won: String, rows: Array, can_leave: bool, online: bool, got: int) -> void:
	p.clear()
	var seek := won == "seeker"
	p.card(Rect2(8, 8, 984, 984))
	p.banner("SEEKERS WIN!" if seek else "HIDERS WIN!", Rect2(40, 34, 920, 108), Color("d8301f") if seek else Color("3aa83a"))
	for c in [["DINO", 70, 300, HORIZONTAL_ALIGNMENT_LEFT], ["THIS ROUND", 390, 300, HORIZONTAL_ALIGNMENT_LEFT], ["CAUGHT", 690, 130, HORIZONTAL_ALIGNMENT_CENTER], ["WINS", 830, 110, HORIZONTAL_ALIGNMENT_CENTER]]:
		p.text(c[0], Rect2(c[1], 172, c[2], 40), 28, LIME, c[3])
	var y := 216.0
	var tall := minf(84.0, 370.0 / maxi(1, rows.size()))      # up to seven dinos
	var h := tall - 10.0
	for r in rows:
		p.card(Rect2(44, y, 912, h), Color(1, 1, 1, 0.1 if r.me else 0.045), LIME, 3 if r.me else 0)
		var d := p.card(Rect2(62, y + h * 0.5 - 12, 24, 24), r.col, r.col, 0)
		d.add_theme_stylebox_override("panel", VRPanel.box(r.col, 12))
		p.text(r.name, Rect2(104, y, 280, h), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		p.text(r.did, Rect2(390, y, 300, h), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		p.text(str(r.caught), Rect2(690, y, 130, h), 38)
		p.text(str(r.wins), Rect2(830, y, 110, h), 38, Color("ffe650"))
		y += tall
	_after(p, can_leave, online, got)

## The bottom of both score pages: XP, and what to do next.
static func _after(p: VRPanel, can_leave: bool, online: bool, got: int) -> void:
	var q := Quests.nearest()
	if not q.is_empty():
		var it: Array = Quests.ALL[q[0]][q[1]]
		p.card(Rect2(44, 596, 912, 72), Color(0, 0, 0, 0.16), LIME, 0)
		p.picture("res://assets/face_%s.png" % Species.of(q[0]).file, Rect2(54, 600, 96, 62))
		p.text(it[0], Rect2(160, 598, 440, 66), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		meter(p, Rect2(612, 610, 328, 44), float(q[2]) / it[1], Quests.progress(it, q[2]))
	var lv := Skins.level(Prefs.xp)
	var up := lv > Skins.level(Prefs.xp - got)
	p.text("LEVEL UP!  %d" % lv if up else "LEVEL %d" % lv, Rect2(56, 676, 250, 62), 34, Color("ffe650"), HORIZONTAL_ALIGNMENT_LEFT, true)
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
	p.banner("CONTROLS", Rect2(40, 32, 920, 84))
	if vr:
		var a := ControlsArt.new()
		a.position = Vector2(0, 58)
		p.root.add_child(a)
		p.text("RUN: or squeeze both grips and pump your arms\nSNEAK: push gently    FLY: arms up, then flap    TALK: just speak", Rect2(40, 566, 920, 80), 25, Color.WHITE)
	else:
		var keys := [["W A S D", "Run"], ["MOUSE", "Look"], ["LEFT CLICK", "Tag!"], ["RIGHT CLICK", "Special move"], ["SPACE", "Jump, or fly"], ["SHIFT", "Sneak"], ["Q  E", "Swap dino"], ["1 2 3 4", "Pick a dino"], ["R", "Roar!"], ["V", "Talk"], ["ESC", "Menu"], ["F11", "Full screen"]]
		for i in keys.size():
			var at := Vector2(46 + (i % 2) * 456, 126 + (i / 2) * 78)
			p.chunk(p.root, Rect2(at, Vector2(196, 68)), Color("fff3d0").darkened(0.12))
			p.text(keys[i][0], Rect2(at + Vector2(4, 0), Vector2(188, 58)), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
			p.text(keys[i][1], Rect2(at + Vector2(208, 0), Vector2(244, 62)), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		p.text("Hold right click to sprint or lunge. Click once to charge", Rect2(40, 596, 920, 50), 27, SOFT)

static func rules(p: VRPanel) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.banner("HOW TO PLAY", Rect2(40, 34, 920, 108))
	var all := [["hide", Species.GREEN, "GREEN HIDES", "Get in the leaves. Stay still!"], ["seek", Species.RED, "RED SEEKS", "Get close and click to tag" if pc else "Tag them with your claws"],
		["refresh", Color("ff9d1c"), "CAUGHT?", "You turn red and help seek"], ["foot", Color("ffd640"), "SHHH!", "Running is loud. Sneak!"],
		["online", Color("58c8ff"), "UP HIGH", "Only flyers can tag flyers"], ["race", Color("d98cff"), "RACE TOO!", "Pick a race before you start"]]
	for i in all.size():
		var r := Rect2(48 + (i % 2) * 456, 158 + (i / 2) * 230, 448, 218)
		p.chunk(p.root, r, (all[i][1] as Color).darkened(0.28))
		if i == 4:
			p.picture("res://assets/face_ptera.png", Rect2(r.position + Vector2(8, 10), Vector2(190, 122)))
		else:
			p.picture("res://assets/ui_%s.svg" % all[i][0], Rect2(r.position + Vector2(24, 14), Vector2(116, 116)))
		p.text(all[i][2], Rect2(r.position.x + (190 if i == 4 else 148), r.position.y + 22, 250 if i == 4 else 292, 96), 48, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text(all[i][3], Rect2(r.position.x + 12, r.position.y + 132, 424, 58), 29, Color.WHITE)
	p.button("school", "DINO SCHOOL", Rect2(48, 858, 500, 102), true, 50)
	p.button("home", "GOT IT", Rect2(568, 858, 384, 102), false, 50)

## Every dino side by side with its ability, the buttons that step through them, and details of the one you are.
static func picker(p: VRPanel, cur: int, team: Color) -> void:
	p.clear()
	var amber := Color("ffe650")
	for side in 2:           # which button goes which way
		var x := 2.0 if side == 0 else 1110.0
		p.chunk(p.root, Rect2(x, 116, 88, 130), Color("ff7d14"))
		p.text((["Q", "E"] if pc else ["Y", "B"])[side], Rect2(x, 118, 88, 78), 58, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text(["PREV", "NEXT"][side], Rect2(x, 188, 88, 38), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	for i in 4:
		var on := i == cur
		var s: Dictionary = Species.of(i)
		var r := Rect2(98 + i * 252, 2 if on else 34, 248, 356 if on else 304)
		p.chunk(p.root, r, team.darkened(0.18) if on else Color("2a5a52"))
		if on:
			p.card(r, Color(0, 0, 0, 0.001), Color("fff0c2"), 8)
		p.picture("res://assets/face_%s.png" % s.file, Rect2(r.position + Vector2(12, 12), Vector2(224, 184 if on else 152)))
		if pc:
			p.text(str(i + 1), Rect2(r.position + Vector2(14, 8), Vector2(40, 46)), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		var y := r.end.y - (156 if on else 134)
		p.text(s.name, Rect2(r.position.x + 6, y, 236, 48), 36 if on else 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text("ABILITY", Rect2(r.position.x, y + 46, 248, 28), 19, SOFT)
		p.text(s.ability, Rect2(r.position.x + 8, y + 70, 232, 46), 30 if on else 26, amber, HORIZONTAL_ALIGNMENT_CENTER, true)
	var c: Dictionary = Species.of(cur)
	p.card(Rect2(98, 370, 1004, 126), Color(0.04, 0.12, 0.09, 0.88), Color("fff0c2"), 7)
	p.text(c.ability, Rect2(130, 376, 620, 60), 46, amber, HORIZONTAL_ALIGNMENT_LEFT, true)
	p.text((c.hint as String).replace("Hold trigger", "Hold right click").replace("Trigger:", "Right click:").replace("Flap your arms.", "Hold Space to fly.") if pc else c.hint, Rect2(130, 434, 640, 50), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	for b in 3:
		var col: Color = [Color("8dff5a"), Color("ffb03a"), Color("58c8ff")][b]
		p.text(["SPEED", "REACH", "ESCAPE"][b], Rect2(786, 379 + b * 36, 116, 34), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, true)
		for k in 5:
			p._flat(p.root, Rect2(914 + k * 35, 385 + b * 36, 31, 24), col if k < c.bars[b] else Color(1, 1, 1, 0.16), 8, 4)

## Who is talking. rows: {name, col}
static func talkers(p: VRPanel, rows: Array) -> void:
	p.clear()
	var y := 0.0
	for r in rows:
		p.card(Rect2(4, y + 2, 432, 64), Color(0.03, 0.1, 0.07, 0.8), r.col, 6)
		p.picture("res://assets/ui_call.svg", Rect2(16, y + 7, 54, 54))
		p.text(r.name, Rect2(80, y + 2, 346, 62), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		y += 70

## Shown while exploring between rounds.
static func roam(p: VRPanel, wait: String, note: String, loud: int) -> void:
	p.clear()
	p.card(Rect2(6, 4, 788, 180), Color(0.04, 0.12, 0.09, 0.82), Color("fff0c2"), 7)
	p.picture("res://assets/ui_explore.svg", Rect2(24, 12, 66, 66))
	p.text("EXPLORING", Rect2(100, 10, 400, 66), 50, LIME, HORIZONTAL_ALIGNMENT_LEFT, true)
	feet(p, Vector2(552, 20), loud)
	p.text(wait, Rect2(20, 78, 760, 52), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text(note, Rect2(16, 128, 768, 46), 29, SOFT)

static func strip(p: VRPanel, clock: String, hiders: int, seekers: int, note: String, seeking: bool, loud := 0) -> void:
	p.clear()
	var mine := Species.RED if seeking else Species.GREEN
	p.chunk(p.root, Rect2(288, 4, 224, 92), mine.darkened(0.12))
	p.text(clock, Rect2(288, 0, 224, 86), 60, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	for s in 2:       # how many are left on each side
		var c: Color = Species.GREEN if s == 0 else Species.RED
		var x := 128.0 if s == 0 else 524.0
		p.card(Rect2(x, 14, 148, 72), Color(0.03, 0.08, 0.06, 0.75), c, 5)
		p.picture("res://assets/ui_head.svg", Rect2(x + 8, 16, 66, 66), null, c.lightened(0.15))
		p.text(str(hiders if s == 0 else seekers), Rect2(x + 74, 12, 66, 72), 52, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text(note, Rect2(0, 94, 800, 50), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	feet(p, Vector2(294, 140), loud)

## How much noise you're making, as footprints.
static func feet(p: VRPanel, at: Vector2, loud: int) -> void:
	p.card(Rect2(at - Vector2(10, 2), Vector2(234, 50)), Color(0.03, 0.1, 0.07, 0.7), Color.TRANSPARENT, 0)
	for i in 5:
		var c := Color("8dff5a") if i < 1 else (Color("ffc23a") if i < 3 else Color("ff5a34"))
		p.picture("res://assets/ui_foot.svg", Rect2(at + Vector2(i * 43, 0), Vector2(42, 46)), null, c if i < loud else Color(1, 1, 1, 0.3))

# ---------------------------------------------------------------- quests

## The four dinos along the top, with how many prizes each has.
static func _dinos(p: VRPanel, sp: int) -> void:
	for i in 4:
		var r := Rect2(50 + i * 228, 134, 216, 138)
		p.button("quest_of:%d" % i, "", r, i == sp)
		p.picture("res://assets/face_%s.png" % Species.of(i).file, Rect2(r.position + Vector2(24, 6), Vector2(168, 84)))
		p.text(Species.of(i).name, Rect2(r.position.x + 4, r.position.y + 84, 208, 40), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)

## A bar with words on it.
static func meter(p: VRPanel, r: Rect2, part: float, s: String) -> void:
	var rad := int(r.size.y * 0.5)
	p._flat(p.root, r, Color(0.02, 0.07, 0.06, 0.75), rad, 5)
	var w := (r.size.x - 10.0) * clampf(part, 0.0, 1.0)
	if w > 4.0:
		p._flat(p.root, Rect2(r.position + Vector2(5, 5), Vector2(maxf(w, r.size.y - 10), r.size.y - 10)), Color("ff9d1c"), rad - 5)
	p.text(s, Rect2(r.position - Vector2(0, 3), r.size), int(r.size.y * 0.66), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)

static func _prize(p: VRPanel, x: Array, r: Rect2) -> void:
	if x[0] == "pick":
		p.picture("res://assets/ui_skins.svg", r)
	elif x[0] == "skins":
		_swatch(p, "skins", x[1], r)
		p._flat(p.root, r, Color.TRANSPARENT, 4, 5)
	else:
		_swatch(p, x[0], x[1], r)

static func quests(p: VRPanel, sp: int) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.banner("QUESTS", Rect2(40, 30, 920, 96))
	_dinos(p, sp)
	var now: Array = Quests.book(sp).now
	p.text("Play as the %s to do these" % Species.of(sp).name if not now.is_empty() else "", Rect2(50, 276, 900, 42), 29, SOFT)
	for i in now.size():
		var q: Array = Quests.ALL[sp][now[i][0]]
		var r := Rect2(50, 324 + i * 160, 900, 150)
		p.card(r, Color(1, 1, 1, 0.06))
		p.chunk(p.root, Rect2(r.position + Vector2(12, 11), Vector2(128, 128)), VRPanel.LOOKS[VRPanel.look][3])
		p.picture("res://assets/ui_%s.svg" % Quests.ICONS[q[2]], Rect2(r.position + Vector2(24, 17), Vector2(104, 104)))
		p.text(q[0], Rect2(r.position + Vector2(156, 8), Vector2(730, 70)), 44, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		meter(p, Rect2(r.position + Vector2(158, 86), Vector2(720, 48)), float(now[i][1]) / q[1], Quests.progress(q, now[i][1]))
	if now.is_empty():
		p.picture("res://assets/face_%s.png" % Species.of(sp).file, Rect2(200, 330, 600, 300))
		p.text("ALL QUESTS DONE!", Rect2(50, 640, 900, 110), 84, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	var n := Quests.earned(sp)
	p.button("road", "", Rect2(50, 818, 590, 142), true)
	p.picture("res://assets/ui_road.svg", Rect2(66, 830, 104, 104))
	p.text("PRIZES %d/10" % n, Rect2(176, 818, 346 if n < 10 else 450, 128), 54, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	if n < 10:       # the next one, waiting
		_prize(p, Quests.ROADS[sp][n], Rect2(530, 838, 88, 88))
	p.button("quests_no", "BACK", Rect2(660, 818, 290, 142), false, 48)

## Ten prizes along a trail of footprints.
static func road(p: VRPanel, sp: int) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.banner("%s PRIZES" % Species.of(sp).name, Rect2(40, 30, 920, 96))
	_dinos(p, sp)
	var n := Quests.earned(sp)
	var from: int = Quests.STEPS[n - 1] if n > 0 else 0
	var left: int = Quests.STEPS[n] - Quests.done(sp) if n < 10 else 0
	meter(p, Rect2(90, 286, 820, 52), 1.0 if n >= 10 else float(Quests.done(sp) - from) / (Quests.STEPS[n] - from), "ALL DONE!" if n >= 10 else "1 more quest!" if left == 1 else "%d more quests" % left)
	var spots := []
	for i in 10:
		spots.append(Vector2(134 + (i if i < 5 else 9 - i) * 183, 460 + (i / 5) * 262))
	for i in 9:
		var a: Vector2 = spots[i]
		var b: Vector2 = spots[i + 1]
		var c := (a + b) * 0.5
		p.picture("res://assets/ui_foot.svg", Rect2(c - Vector2(26, 26), Vector2(52, 52)), null, Color("ffd640") if i + 1 < n else Color(1, 1, 1, 0.5))
	for i in 10:
		var x: Array = Quests.ROADS[sp][i]
		var have := Quests.owns(sp, x)
		var on := have and Quests.wearing(sp, x)
		var r := Rect2(spots[i] - Vector2(77, 102), Vector2(154, 204))
		if have:
			p.button("own:%d:%s:%d" % [sp, x[0], x[1]], "", r, true)
		else:
			p.chunk(p.root, r, VRPanel.LOOKS[VRPanel.look][2])
		_prize(p, x, Rect2(r.position + Vector2(20, 26), Vector2(114, 100)))
		p.text(Quests.title(x), Rect2(r.position + Vector2(3, 134), Vector2(148, 46)), 27, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		p._flat(p.root, Rect2(r.position + Vector2(-10, -12), Vector2(50, 50)), VRPanel.INK, 25)
		p.text(str(i + 1), Rect2(r.position + Vector2(-10, -14), Vector2(50, 50)), 28, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
		if on or not have:
			p.picture("res://assets/ui_%s.svg" % ("check" if on else "lock"), Rect2(r.position + Vector2(108, -14), Vector2(56, 56)))
	p.text("Tap a prize to wear it" if n > 0 else "Finish quests to walk the trail", Rect2(50, 832, 560, 128), 32, SOFT)
	p.button("quests", "QUESTS", Rect2(620, 838, 330, 118), false, 44)

## What you earned in the game just finished.
static func prize(p: VRPanel, news: Dictionary) -> void:
	p.clear()
	p.page(Rect2(8, 60, 984, 880), Color("2a7ac0"), Color("fff0c2"))
	p.rays(Rect2(36, 88, 928, 816), Color(1, 0.95, 0.5, 0.2))
	var n: int = news.quests.size()
	p.banner("QUEST DONE!" if n == 1 else "%d QUESTS DONE!" % n, Rect2(40, 92, 920, 112))
	var got: Array = news.prizes
	var show := mini(n, 3 if got.is_empty() else 2)
	for i in show:
		var q: Array = news.quests[n - show + i]
		var y := 224.0 + i * (110 if got.is_empty() else 84)
		p.picture("res://assets/face_%s.png" % Species.of(q[0]).file, Rect2(90, y, 110, 76))
		p.text(q[1], Rect2(210, y, 620, 76), 42, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		p.picture("res://assets/ui_check.svg", Rect2(850, y + 6, 64, 64))
	if got.is_empty():
		var sp: int = news.quests[-1][0]
		var e := Quests.earned(sp)
		if e < 10:
			p.text("%s'S NEXT PRIZE" % Species.of(sp).name, Rect2(50, 560, 900, 50), 36, SOFT)
			var from: int = Quests.STEPS[e - 1] if e > 0 else 0
			_prize(p, Quests.ROADS[sp][e], Rect2(740, 612, 130, 120))
			meter(p, Rect2(130, 644, 580, 56), float(Quests.done(sp) - from) / (Quests.STEPS[e] - from), "%d more to go" % (Quests.STEPS[e] - Quests.done(sp)))
	else:
		var wide := mini(got.size(), 3)
		for i in wide:
			var it: Array = got[got.size() - wide + i]
			var x: Array = it[1]
			var r := Rect2(500 - wide * 140 + i * 280 + 8, 400, 264, 340)
			p.chunk(p.root, r, Color("ff7d14"))
			_prize(p, x, Rect2(r.position + Vector2(42, 24), Vector2(180, 150)))
			p.text(Quests.title(x), Rect2(r.position + Vector2(6, 178), Vector2(252, 54)), 38, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
			if x[0] != "pick":
				var on := Quests.wearing(it[0], x)
				p.button("own:%d:%s:%d" % [it[0], x[0], x[1]], "ON!" if on else "USE IT", Rect2(r.position + Vector2(22, 240), Vector2(220, 78)), false, 38)
			else:
				p.text("See your locker", Rect2(r.position + Vector2(6, 244), Vector2(252, 60)), 28, Color.WHITE)
	p.button("prize_ok", "NEXT", Rect2(280, 776, 440, 116), true, 60)

## A finished quest, during the game.
static func toast(p: VRPanel, sp: int, what: String, x: Array) -> void:
	p.clear()
	p.card(Rect2(4, 4, 552, 182), Color(0.04, 0.14, 0.1, 0.9), Color("fff0c2"), 8)
	if x.is_empty():
		p.picture("res://assets/face_%s.png" % Species.of(sp).file, Rect2(20, 34, 150, 120))
	else:
		_prize(p, x, Rect2(30, 36, 130, 116))
	p.text("QUEST DONE!" if x.is_empty() else "NEW PRIZE!", Rect2(180, 14, 366, 66), 46, LIME, HORIZONTAL_ALIGNMENT_LEFT, true)
	p.text(what, Rect2(182, 76, 364, 52), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
	p.text("+%d XP" % Quests.XP if x.is_empty() else Quests.title(x), Rect2(182, 126, 364, 46), 30, Color("8dff5a"), HORIZONTAL_ALIGNMENT_LEFT, true)

# ---------------------------------------------------------------- Dino School

static func lesson(p: VRPanel, n: int, of: int, title: String, how: String, part: float) -> void:
	p.clear()
	p.card(Rect2(6, 4, 788, 180), Color(0.04, 0.12, 0.09, 0.86), Color("fff0c2"), 7)
	p.text(title, Rect2(28, 10, 560, 66), 54, LIME, HORIZONTAL_ALIGNMENT_LEFT, true)
	p.text("%d of %d" % [n, of], Rect2(590, 14, 180, 56), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, true)
	p.text(how, Rect2(20, 74, 760, 56), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	meter(p, Rect2(120, 138, 560, 32), part, "")

static func graduated(p: VRPanel, xp: int) -> void:
	p.clear()
	p.page(Rect2(8, 60, 984, 880), Color("2a7ac0"), Color("fff0c2"))
	p.rays(Rect2(36, 88, 928, 816), Color(1, 0.95, 0.5, 0.2))
	p.banner("DINO SCHOOL", Rect2(40, 92, 920, 112))
	p.text("YOU DID IT!", Rect2(40, 220, 920, 150), 124, Color("ffe650"), HORIZONTAL_ALIGNMENT_CENTER, true)
	for i in 4:
		p.picture("res://assets/face_%s.png" % Species.of(i).file, Rect2(70 + i * 218, 384, 206, 136))
	p.text("+%d XP" % xp if xp > 0 else "Now you know every move", Rect2(40, 528, 920, 80), 60 if xp > 0 else 44, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	var pick := Skins.ready() > 0
	if pick:
		p.button("skins", "PICK A PRIZE!", Rect2(200, 622, 600, 116), true, 58)
	p.button("school_play", "PLAY", Rect2(120, 762, 450, 112), not pick, 56)
	p.button("leave", "HOME", Rect2(590, 762, 290, 112), false, 46)
