class_name Screens
extends RefCounted
## Lays out every 2D screen: menus, score table, dino picker, controls card, heads-up strip.
static var LIME := Color("ffe650")      # both change with the menu theme
static var pc := false         # mouse and keyboard wording
static var SOFT := Color("f0ffe4")

static func home(p: VRPanel, who: String, note: String, version: String) -> void:
	p.clear()
	p.card(Rect2(8, 300, 984, 692))
	p.picture("res://assets/logo.png", Rect2(240, 0, 520, 420))
	var badge: String = Skins.BADGE_FILES[Prefs.use.badge]
	p.button("name", who, Rect2(56, 424, 424, 84), false, 38)
	if badge != "":
		p.picture("res://assets/badge_%s.svg" % badge, Rect2(410, 432, 60, 60))
	var boxes := Skins.ready()
	p.button("box", "", Rect2(500, 424, 444, 84), boxes > 0)
	p.picture("res://assets/ui_star.svg", Rect2(504, 412, 96, 96))
	p.text(str(Skins.level(Prefs.xp)), Rect2(504, 422, 96, 80), 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	if boxes > 0:
		p.text("OPEN A BOX!", Rect2(604, 424, 250, 76), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	else:       # tickets towards the next one
		meter(p, Rect2(606, 444, 246, 38), float(Prefs.tickets) / Skins.BOX, "%d/%d" % [Prefs.tickets, Skins.BOX])
	p.picture("res://assets/ui_box.svg", Rect2(856, 412, 92, 92))
	p.button("solo", "PLAY SOLO", Rect2(56, 522, 434, 148), true, 50)
	p.button("friends", "PLAY TOGETHER", Rect2(510, 522, 434, 148), true, 50)
	var row := [["quests", "DINO PASS"], ["skins", "LOCKER"], ["trials", "TRIALS"]]
	var w := (888.0 - 16.0 * (row.size() - 1)) / row.size()
	for i in row.size():
		p.button(row[i][0], row[i][1], Rect2(56 + i * (w + 16), 684, w, 142), false, 32, true)
	var small := [["rules", "HELP"], ["options", "SETTINGS"]] + ([["quit", "QUIT"]] if pc else [])
	w = (888.0 - 16.0 * (small.size() - 1)) / small.size()
	for i in small.size():
		p.button(small[i][0], small[i][1], Rect2(56 + i * (w + 16), 838, w, 66), false, 28)
	if note == "" and Prefs.xp == 0 and not Prefs.schooled:
		p.button("school", "NEW? START HERE!", Rect2(220, 908, 560, 60), true, 30)
	else:
		p.text(note, Rect2(56, 904, 780, 56), 27, LIME)
	p.text("v" + version, Rect2(850, 912, 90, 40), 22, SOFT)

## Playing by yourself: pick a game and a map by their pictures.
## The very first thing anyone sees: one thing to press.
static func title(p: VRPanel, vr: bool) -> void:
	p.clear()
	p.picture("res://assets/logo.png", Rect2(110, 20, 780, 560))
	p.button("first_play", "PLAY!", Rect2(200, 600, 600, 190), true, 110)
	p.text("PRESS A TO PLAY" if vr else "CLICK OR PRESS SPACE TO PLAY", Rect2(100, 800, 800, 66), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.button("first_skip", "I KNOW HOW", Rect2(340, 884, 320, 72), false, 28)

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

## How far you are into this level.
static func bar(p: VRPanel, r: Rect2) -> void:
	var pr := Skins.progress(Prefs.xp)
	var rad := int(r.size.y * 0.5)
	p._flat(p.root, r, Color(0.02, 0.07, 0.06, 0.75), rad, 5)
	var w := (r.size.x - 10.0) * float(pr[0]) / float(pr[1])
	if w > 12.0:
		p.bars.append([p._flat(p.root, Rect2(r.position + Vector2(5, 5), Vector2(w, r.size.y - 10)), Color("ff9d1c"), rad - 5), w])
		p.bars.append([p._flat(p.root, Rect2(r.position + Vector2(9, 7), Vector2(maxf(w - 8, 4), (r.size.y - 10) * 0.36)), Color(1, 1, 1, 0.4), 5), maxf(w - 8, 4)])

## Everything you can wear or use. tab: which shelf; sp: whose; look: the one being looked at.
static func locker(p: VRPanel, tab: String, sp: int, look: int, at := 0) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	var items := Skins.order(tab, sp)
	var pages := ceili(items.size() / float(Skins.PAGE))
	at = clampi(at, 0, pages - 1)
	items = items.slice(at * Skins.PAGE, (at + 1) * Skins.PAGE)
	p.banner(Skins.SHELVES[tab] + ("  %d/%d" % [at + 1, pages] if pages > 1 else ""), Rect2(40, 30, 920, 84))
	var tabs: Array = Skins.SHELVES.keys()
	for i in tabs.size():
		var r := Rect2(48 + i * 114, 110, 108, 86)
		p.button("tab:" + tabs[i], "", r, tabs[i] == tab)
		p.picture("res://assets/ui_%s.svg" % {"badge": "star"}.get(tabs[i], tabs[i]), Rect2(r.position + Vector2(20, 6), Vector2(68, 66)))
	var dressing := tab == "skins" or tab in Skins.OUTFIT
	if dressing:        # every dino has its own outfit
		for i in 4:
			var r := Rect2(50 + i * 228, 204, 216, 104)
			p.button("skin_of:%d" % i, "", r, i == sp)
			p.picture("res://assets/face_%s.png" % Species.of(i).file, Rect2(r.position + Vector2(38, 2), Vector2(140, 66)))
			p.text(Species.of(i).name, Rect2(r.position.x, r.position.y + 64, 216, 32), 21, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	var cols := 5 if items.size() > 8 or pages > 1 else 4
	var step := 912.0 / cols
	var top := 318.0 if dressing else 208.0
	var rows := 3 if pages > 1 else ceili(items.size() / float(cols))
	var h := minf(218.0, (786.0 - top) / rows - 8.0)
	for i in items.size():
		var k: int = items[i]
		var r := Rect2(50 + (i % cols) * step, top + (i / cols) * (h + 8), step - 8, h)
		var own := Skins.has(tab, k, sp)
		var on := Skins.wearing(sp, tab) == k
		p.button("item:%d" % k, "", r, false)
		if k > 0 and not Quests.where([tab, k]).is_empty():       # from a dino's pass: a gold frame
			p._flat(p.root, r.grow(-4), Color(1.0, 0.8, 0.2, 0.22), 22, 4, Color("ffc62e"))
		elif Skins.look_of(tab, k) > 0:       # an epic
			p._flat(p.root, r.grow(-4), Color(1.0, 0.45, 0.1, 0.30), 22, 4, Color(Skins.LOOKS[Skins.look_of(tab, k)].dust[0]))
		_swatch(p, tab, k, Rect2(r.position + Vector2(14, 10), Vector2(r.size.x - 28, h - 64)))
		if not own and k != look:       # a dark shape until you press it
			p._flat(p.root, Rect2(r.position + Vector2(10, 8), Vector2(r.size.x - 20, h - 60)), Color(0.02, 0.07, 0.06, 0.62), 18)
		if k == look:
			p.card(r.grow(3), Color(0, 0, 0, 0.001), Color("ffe650"), 9)
		p.text(Skins.name_of(tab, k) if own or k == look else "???", Rect2(r.position.x + 4, r.end.y - 58, r.size.x - 8, 42), 27, Color.WHITE if own else SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)
		if on or not own:      # a tick for what you're using, a padlock for what you haven't got
			p.picture("res://assets/ui_%s.svg" % ("check" if on else "lock"), Rect2(r.end.x - 54, r.position.y - 6, 56, 56))
	var mine := Skins.has(tab, look, sp)
	var road := Quests.where([tab, look])
	var tip: String = {"skins": "Patterns for each dino", "call": "Your roar, for every dino", "theme": "Changes how your own menus look", "badge": "Shows beside your name"}.get(tab, "Hidden while you hide, so it never gives you away")
	if not mine:
		tip = "Finish %d quests on the %s's free Dino Pass" % [Quests.STEPS[road[1]], Species.of(road[0]).name] if not road.is_empty() else "At the end of the Jungle Hunt, on the Dino Pass" if tab == "skins" and look == Skins.AMBER else "Found in Dino Boxes"
	var wears: Array = Prefs.outfit[sp].duplicate()
	if tab in Skins.OUTFIT:
		wears[Skins.OUTFIT.find(tab)] = look
	var whole := Skins.full_set(look if tab == "skins" else Prefs.worn[sp], wears)
	if whole > 0:
		tip = "FULL %s SET! DINO POWER!" % Skins.LOOKS[whole].name
	elif Skins.look_of(tab, look) in range(1, 9):
		tip = ("%s: wear all five for DINO POWER" if mine else "%s, an epic from Dino Boxes") % Skins.LOOKS[Skins.look_of(tab, look)].name
	p.text(tip, Rect2(150 if pages > 1 else 40, 784, 700 if pages > 1 else 920, 50), 29, SOFT if mine and whole == 0 else LIME)
	if pages > 1:
		p.button("shelf_page:%d" % posmod(at - 1, pages), "<", Rect2(50, 778, 92, 60), false, 40)
		p.button("shelf_page:%d" % posmod(at + 1, pages), ">", Rect2(858, 778, 92, 60), false, 40)
	if not mine and road.is_empty() and not (tab == "skins" and look == Skins.AMBER):
		p.button("box", "DINO BOXES", Rect2(50, 844, 540, 116), true, 48)
	else:
		p.button("quests", "DINO PASS", Rect2(50, 844, 540, 116), true, 48)
	p.button("skins_no", "BACK", Rect2(610, 844, 340, 116), false, 44)

static func _swatch(p: VRPanel, tab: String, k: int, r: Rect2) -> void:
	match tab:
		"skins":
			if Skins.look_of(tab, k) > 0:
				p._flat(p.root, r, Color(0.05, 0.12, 0.16, 0.55), 16)
				p.picture("res://assets/icon_skin_%s.png" % Skins.NAMES[k].to_lower(), r)
				return
			var sw := ColorRect.new()
			sw.position = r.position
			sw.size = r.size
			sw.color = Skins.COATS.get(k, Species.GREEN_SKIN)
			sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if k > 0:
				var m := ShaderMaterial.new()
				m.shader = Geo.shader("swatch", "shader_type canvas_item; uniform float deep = 0.68; uniform sampler2D skin : repeat_enable, filter_linear_mipmap; void fragment(){ COLOR.rgb *= mix(1.0, deep, texture(skin, UV*vec2(1.0, 0.485)*0.8 + vec2(0.1)).r); }")
				m.set_shader_parameter("skin", load("res://assets/skin_%s.png" % Skins.FILES[k]))
				m.set_shader_parameter("deep", 0.45 if Skins.COATS.has(k) else 0.68)
				sw.material = m
			p.root.add_child(sw)
		"wear", "shoes", "pack", "charm":
			if k > 0:
				p.picture("res://assets/icon_%s.png" % Gear.FILES[tab][k], r)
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
	p.button("box" if Skins.ready() > 0 else "trial_home", "OPEN BOX!" if Skins.ready() > 0 else "HOME", Rect2(510, 750, 370, 90), Skins.ready() > 0, 36)

## The strip at the top during a course.
static func trial_strip(p: VRPanel, clock: String, now: int, of: int, note: String, col: Color) -> void:
	p.clear()
	p.chunk(p.root, Rect2(236, 2, 328, 104), col.darkened(0.35))
	p.text(clock, Rect2(236, -2, 328, 98), 66, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.picture("res://assets/ui_race.svg", Rect2(580, 16, 70, 70))
	p.text("%d/%d" % [now, of], Rect2(652, 6, 146, 92), 48, LIME, HORIZONTAL_ALIGNMENT_LEFT, true)
	p.text(note, Rect2(0, 112, 800, 56), 40, col.lightened(0.45), HORIZONTAL_ALIGNMENT_CENTER, true)

## Playing over the internet with a code. ready: is the meeting place switched on?
## Both ways to play with other people, side by side.
static func friends(p: VRPanel, online: bool, who: String, note: String) -> void:
	p.clear()
	p.card(Rect2(8, 60, 984, 880))
	p.banner("PLAY TOGETHER", Rect2(40, 66, 920, 104))
	for i in 2:
		var x := 44.0 + i * 460.0
		p.card(Rect2(x, 180, 452, 530), Color(0, 0.06, 0.05, 0.3), Color(0, 0.06, 0.05, 0.3), 0)
		p.picture("res://assets/ui_%s.svg" % ["online", "host"][i], Rect2(x + 16, 192, 76, 76))
		p.text(["ONLINE", "SAME WIFI"][i], Rect2(x + 100, 186, 340, 52), 42, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		p.text(["Anyone, or friends far away", "Friends in the same place"][i], Rect2(x + 102, 234, 344, 38), 24, SOFT, HORIZONTAL_ALIGNMENT_LEFT)
	if online:
		p.button("runs", "FIND A GAME", Rect2(58, 284, 424, 180), true, 48)
		p.button("online_host", "PRIVATE GAME", Rect2(58, 474, 424, 108), false, 36)
		p.button("online_code", "ENTER A CODE", Rect2(58, 592, 424, 108), false, 36)
	else:
		p.text("Online play isn't switched on in this version", Rect2(70, 350, 400, 200), 36, LIME)
	p.button("host", "HOST", Rect2(518, 284, 424, 204), true, 62)
	p.button("join", "JOIN", Rect2(518, 496, 424, 204), true, 62)
	p.text(note if note != "" else "Up to 6 players, and CPU dinos can fill in", Rect2(60, 716, 880, 54), 30, LIME if note != "" else SOFT)
	p.button("name", "YOU ARE: " + who, Rect2(44, 780, 590, 112), false, 38)
	p.button("home", "BACK", Rect2(650, 780, 306, 112), false, 40)

const ON_PAGE := 6

## Games anyone can join. Their names come from their codes, so nobody's own words show up here.
static func open_games(p: VRPanel, all: Array, at: int, asked: bool, lost: bool) -> void:
	var n := maxi(1, ceili(float(all.size()) / ON_PAGE))
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.banner("PICK A GAME", Rect2(40, 24, 920, 100))
	if all.is_empty():
		p.picture("res://assets/ui_online.svg", Rect2(390, 220, 220, 220))
		p.text("Can't reach the list.\nCheck your internet" if lost else "No open games right now.\nStart one, and others can find you!" if asked else "Looking for games...", Rect2(90, 460, 820, 150), 42)
	for i in mini(ON_PAGE, all.size() - (at % n) * ON_PAGE):
		var g: Array = all[(at % n) * ON_PAGE + i]
		var r := Rect2(44 + (i % 2) * 460, 140 + (i / 2) * 212, 452, 202)
		p.button("room:" + g[0], "", r)
		var pic := Rect2(r.position + Vector2(16, 14), Vector2(168, 112))
		if g[4] == Land.RANDOM:
			p.picture("res://assets/ui_surprise.svg", pic)
		else:
			p.photo("res://assets/map_%s.jpg" % Land.FILES[g[4]], pic)
		p.text(Rooms.title(g[0]), Rect2(r.position + Vector2(194, 12), Vector2(246, 60)), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		p.picture("res://assets/ui_%s.svg" % PICS[g[3]], Rect2(r.position + Vector2(192, 72), Vector2(54, 54)))
		p.text(SHORT[g[3]], Rect2(r.position + Vector2(250, 72), Vector2(192, 52)), 26, LIME, HORIZONTAL_ALIGNMENT_LEFT, true)
		for k in g[2]:       # a dot for each place, filled if someone's in it
			p._flat(p.root, Rect2(r.position + Vector2(20 + k * 44, 140), Vector2(34, 34)), Color("8df06a") if k < g[1] else Color(0, 0, 0, 0.4), 17, 4)
		p.text("%d of %d" % [g[1], g[2]], Rect2(r.position + Vector2(290, 134), Vector2(146, 46)), 28, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, true)
	p.button("open_host", "START AN OPEN GAME", Rect2(44, 786, 912 if n == 1 else 640, 106), true, 46)
	if n > 1:
		p.button("open_more", "MORE", Rect2(700, 786, 256, 106), false, 40)
	p.button("friends", "BACK", Rect2(300, 902, 400, 72), false, 32)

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
	p.button("friends", "BACK", Rect2(348, 660, 270, 100), false, 36)
	p.button("let_go", "JOIN", Rect2(634, 660, 302, 100), true, 46)

## Picking a map. now: the current choice.
const PICS := ["hide", "race", "game"]
const SHORT := ["HIDE & SEEK", "SAME RACE", "WILD RACE"]

## The three games, with the faces of whoever wants each one. who: [dino, game, map] for everyone who has picked.
static func modes(p: VRPanel, y: float, now: int, who: Array) -> void:
	for i in 3:
		var r := Rect2(50 + i * 302, y, 296, 94)
		p.button("game:%d" % i, "", r, i == now)
		p.picture("res://assets/ui_%s.svg" % PICS[i], Rect2(r.position + Vector2(12, 8), Vector2(72, 72)))
		p.text(SHORT[i], Rect2(r.position.x + 86, r.position.y, 204, 84), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		faces(p, r, who.filter(func(x): return x[1] == i))

## Faces along the bottom edge of something that's been voted for.
static func faces(p: VRPanel, r: Rect2, who: Array) -> void:
	for k in who.size():
		var at := Vector2(r.end.x - 62 - k * 46, r.end.y - 30)
		p._flat(p.root, Rect2(at, Vector2(62, 40)), Color("fff6dd"), 18, 4)
		p.picture("res://assets/face_%s.png" % Species.of(who[k][0]).file, Rect2(at + Vector2(4, 3), Vector2(54, 34)))

## together: playing with others, so the games are here too and everyone's picks show.
static func maps(p: VRPanel, now: int, together := false, host := true, game := 0, who := []) -> void:
	p.clear()
	var top := 214.0
	var h := 250.0
	if together:
		p.card(Rect2(8, 30, 984, 940))
		p.banner("WHAT'S NEXT?" if host else "VOTE!", Rect2(40, 44, 920, 92))
		p.text("You have the final pick. Faces show what everyone wants" if host else "Pick a game and a map. The host has the final pick", Rect2(60, 132, 880, 44), 29, SOFT)
		modes(p, 184.0, game, who)
		top = 306.0
		h = 262.0
	else:
		p.card(Rect2(8, 100, 984, 790))
		p.banner("PICK A MAP", Rect2(40, 116, 920, 84))
	for i in Land.NAMES.size():
		var r := Rect2(50 + (i % 3) * 304 + (152 if i > 2 else 0), top + (i / 3) * (h + 14), 292, h)
		p.button("map:%d" % i, "", r, i == now, 30)
		var pic := Rect2(r.position + Vector2(12, 12), Vector2(268, 162))
		if i == Land.RANDOM:
			p.card(pic, Color(0.05, 0.09, 0.07), LIME, 0)
			p.text("?", pic, 130, Color("ffe650"), HORIZONTAL_ALIGNMENT_CENTER, true)
		else:
			p.photo("res://assets/map_%s.jpg" % Land.FILES[i], pic)
		p.text("RANDOM" if i == Land.RANDOM else Land.NAMES[i], Rect2(r.position.x + 4, r.position.y + 180, 284, 62), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		faces(p, Rect2(r.position, Vector2(r.size.x, 186)), who.filter(func(x): return x[2] == i))
	p.button("maps_no", "DONE" if together else "BACK", Rect2(300, 866 if together else 756, 400, 84 if together else 96), false, 40)

## The waiting room. rows: {name, sp, tag, me, cpu} for each player.
## it: title, line, left, rows, host, game, race_sp, cpu, most, map, auto, open, voice ("" when there isn't any), who
static func lobby(p: VRPanel, it: Dictionary) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.banner("STARTS IN %d!" % it.left if it.left > 0 else it.title, Rect2(40, 26, 920, 88))
	p.text(it.line, Rect2(40, 110, 920, 46), 32, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	for i in it.most:         # every dino in the dome, by its face
		var r := Rect2(50 + (i % 3) * 302, 158 + (i / 3) * 154, 296, 148)
		if i < it.rows.size():
			var o: Dictionary = it.rows[i]
			p.card(r, Color(0, 0.08, 0.06, 0.5 if o.me else 0.32), LIME if o.me else Color.TRANSPARENT, 6 if o.me else 0)
			p.picture("res://assets/face_%s.png" % Species.of(o.sp).file, Rect2(r.position + Vector2(48, 4), Vector2(200, 100)))
			p.text(o.name, Rect2(r.position.x + 8, r.end.y - 50, 280, 46), 34, LIME if o.me else SOFT if o.cpu else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
			if o.cpu:
				p.picture("res://assets/ui_cpu.svg", Rect2(r.position + Vector2(8, 8), Vector2(46, 46)))
			elif o.tag == "Host":
				p.picture("res://assets/ui_host.svg", Rect2(r.position + Vector2(8, 8), Vector2(46, 46)))
			if o.map == Land.RANDOM:       # the map they'd like
				p.picture("res://assets/ui_surprise.svg", Rect2(r.position + Vector2(14, 56), Vector2(44, 44)))
			elif o.map >= 0:
				p.photo("res://assets/map_%s.jpg" % Land.FILES[o.map], Rect2(r.position + Vector2(8, 58), Vector2(64, 42)))
			if o.badge > 0:
				p.picture("res://assets/badge_%s.svg" % Skins.BADGE_FILES[o.badge], Rect2(r.end.x - 58, r.position.y + 8, 50, 50))
			if o.talk:
				p.picture("res://assets/ui_call.svg", Rect2(r.end.x - 58, r.position.y + 58, 46, 46))
		else:
			p.card(r, Color(0, 0.06, 0.05, 0.22), Color(0, 0.06, 0.05, 0.3), 5)
			p.picture("res://assets/ui_skins.svg", Rect2(r.position + Vector2(98, 6), Vector2(100, 94)), null, Color(1, 1, 1, 0.35))
			p.text("OPEN", Rect2(r.position.x, r.end.y - 48, 296, 42), 28, Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_CENTER, true)
	var prize := Skins.ready() > 0
	modes(p, 470.0, it.game, it.who)
	map_button(p, Rect2(50, 580, 296, 170), it.map)
	p.card(Rect2(352, 580, 296, 166), Color(1, 1, 1, 0.05))
	p.text("DINOS", Rect2(352, 584, 296, 48), 32, SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)
	if it.host:
		p.button("fewer", "-", Rect2(362, 638, 88, 96), false, 56)
		p.button("more", "+", Rect2(550, 638, 88, 96), false, 56)
	p.text(str(it.rows.size()), Rect2(452, 630, 96, 104), 78, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	var side := Rect2(654, 580, 296, 170)
	if it.game == 1 and it.host:
		dino_button(p, side, it.race_sp)
	elif it.game == 0 and it.host:
		p.button("cpu", "CPU SEEKER: %s" % ("ON" if it.cpu else "OFF"), side, it.cpu, 32, true)
	else:
		p.card(Rect2(side.position, Vector2(296, 166)), Color(1, 1, 1, 0.05))
		if it.game == 1:
			p.picture("res://assets/face_%s.png" % Species.of(it.race_sp).file, Rect2(side.position + Vector2(10, 6), Vector2(276, 104)))
			p.text(Species.of(it.race_sp).name, Rect2(side.position + Vector2(8, 110), Vector2(280, 46)), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		else:
			p.text("3 laps!\nBe any dino" if it.game == 2 else "The CPU\nseeks first" if it.cpu else "One of you\nseeks first", Rect2(side.position, Vector2(296, 166)), 34, Color.WHITE)
	if it.host:
		p.button("start", "START!", Rect2(50, 764, 598, 130), true, 76)
		p.button("explore", "EXPLORE", Rect2(654, 764, 144, 130), false, 28, true)
		p.button("box" if prize else "skins", "OPEN BOX!" if prize else "LOCKER", Rect2(806, 764, 144, 130), prize, 28, true)
	else:
		p.button("explore", "EXPLORE!", Rect2(50, 764, 598, 130), true, 68)
		p.button("box" if prize else "skins", "OPEN BOX!" if prize else "LOCKER", Rect2(654, 764, 296, 130), prize, 32, true)
	p.button("leave", "CLOSE" if it.host else "LEAVE", Rect2(50, 904, 210, 66), false, 28)
	if it.host and not it.open:
		p.button("auto", "START WHEN FULL: %s" % ("ON" if it.auto else "OFF"), Rect2(268, 904, 380, 66), it.auto, 26)
	else:
		p.text("Starts by itself when it's full" if it.auto else "Waiting for the host...", Rect2(268, 904, 380, 62), 26, SOFT)
	if it.voice != "":
		p.button("voice", "VOICE: " + it.voice, Rect2(656, 904, 294, 66), it.voice == "ON", 28)
	else:
		p.text("No voice in open games", Rect2(656, 904, 294, 62), 24, SOFT)

static func voice_page(p: VRPanel, can: bool, on: bool, mic: bool, trouble: String, rows: Array) -> void:
	p.clear()
	p.card(Rect2(8, 60, 984, 880))
	p.banner("VOICE CHAT", Rect2(40, 74, 920, 100))
	if not on:
		p.picture("res://assets/ui_voice.svg", Rect2(390, 210, 220, 220), null, Color(1, 1, 1, 0.5))
		p.text("VOICE IS OFF", Rect2(60, 446, 880, 80), 60, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text("Nobody can hear you, and you can't hear them.\nIt starts off in every game.", Rect2(60, 526, 880, 100), 34, Color.WHITE)
		if can:
			p.button("voice_ask", "TURN ON VOICE", Rect2(220, 650, 560, 130), false, 46)
		else:
			p.text("You can turn it on once you're in a game with friends. Never in open games.", Rect2(100, 650, 800, 130), 34, SOFT)
		p.button("voice_back", "BACK", Rect2(300, 820, 400, 90), false, 38)
		return
	p.button("mic", "MY MIC: " + ("ON" if mic else "OFF"), Rect2(50, 190, 446, 116), mic, 40)
	p.button("voice_off", "VOICE OFF", Rect2(504, 190, 446, 116), false, 40)
	p.text("Your headset says: %s. You can still listen" % trouble if trouble != "" else "Someone not being nice? Press MUTE", Rect2(50, 312, 900, 50), 30, LIME)
	if rows.is_empty():
		p.text("Nobody else is here yet", Rect2(60, 500, 880, 80), 40, SOFT)
	for i in rows.size():
		var y := 372.0 + i * 86.0
		p.card(Rect2(50, y, 900, 78), Color(0, 0.08, 0.06, 0.4), LIME, 0)
		p.picture("res://assets/face_%s.png" % Species.of(rows[i].sp).file, Rect2(60, y + 4, 130, 68))
		p.text(rows[i].name, Rect2(200, y, 440, 74), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		if rows[i].talk:
			p.picture("res://assets/ui_call.svg", Rect2(650, y + 12, 52, 52))
		p.button("mute:%d" % rows[i].id, "MUTED" if rows[i].muted else "MUTE", Rect2(730, y + 6, 210, 66), rows[i].muted, 32)
	p.button("voice_back", "DONE", Rect2(300, 830, 400, 90), false, 38)

## Two warnings, with the buttons swapped round on the second so nobody can press straight through.
static func voice_warning(p: VRPanel, last: bool) -> void:
	p.clear()
	p.card(Rect2(8, 60, 984, 880))
	p.banner("ARE YOU SURE?" if last else "BEFORE YOU TALK", Rect2(40, 74, 920, 100), Color("d8301f"))
	var say := ["Your microphone will be ON", "Everyone here with voice on will hear you, and the room around you. During a round, only your own side does", "You can turn it off any time from the menu"] if last else ["Kids: ask a grown-up first", "You'll hear other players, and they'll hear you", "Never say your real name, age, school or where you live", "You can mute anyone"]
	var h: float = 560.0 / say.size()
	for i in say.size():
		p.card(Rect2(50, 196 + i * h, 900, h - 12), Color(0, 0.08, 0.06, 0.4), LIME, 0)
		p.picture("res://assets/ui_%s.svg" % ("voice" if last and i == 0 else "star"), Rect2(70, 196 + i * h + (h - 12 - 80) * 0.5, 80, 80))
		p.text(say[i], Rect2(170, 196 + i * h, 760, h - 14), 38, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	var a := Rect2(50, 780, 444, 130)
	var b := Rect2(506, 780, 444, 130)
	p.button("voice_no", "KEEP IT OFF", b if last else a, false, 40)
	p.button("voice_on" if last else "voice_sure", "TURN IT ON" if last else "I UNDERSTAND", a if last else b, true, 40)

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
		for t in ["The host pressed HOST, under SAME WIFI, and is still in the lobby", "Everyone has version %s (see the home screen)" % version, "Everyone is on the same wifi, and not guest wifi", "The host's headset is on and awake"]:
			p.text("•", Rect2(92, yy, 30, 66), 34, Color("ffb03a"))
			p.text(t, Rect2(128, yy, 790, 66), 29, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
			yy += 70
	p.button("refresh", "REFRESH", Rect2(60, 684, 430, 104), games.is_empty() and not slow, 42)
	p.button("code", "ENTER CODE", Rect2(510, 684, 430, 104), games.is_empty() and slow, 42)
	p.button("friends", "BACK", Rect2(60, 808, 880, 88), false, 36)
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
	var rows := [["name", "YOUR NAME", Prefs.player_name], ["set_ring", "SOUND RING", on.call(Prefs.ring)], ["set_sound", "GAME SOUNDS", "%d%%" % (Prefs.loud * 25) if Prefs.loud > 0 else "OFF"], ["tour", "MENU TOUR", "SHOW ME ROUND"]]
	if pc:
		rows += [["set_mouse", "MOUSE SPEED", "%d%%" % roundi(Prefs.mouse * 100)], ["set_full", "FULL SCREEN", on.call(Prefs.full)]]
	else:
		rows += [["set_turn", "TURNING", "SMOOTH" if Prefs.smooth_turn else "SNAP"], ["set_comfort", "DARK EDGES", on.call(Prefs.comfort)], ["set_stick", "RUN WITH", "RIGHT STICK" if Prefs.lefty else "LEFT STICK"], ["set_buzz", "RUMBLE", on.call(Prefs.rumble)], ["recentre", "FACING THE WRONG WAY?", "FACE FORWARD"], ["voice", "VOICE", "HOW IT WORKS"]]
	var tall := 126.0 if not pc else 186.0
	for i in rows.size():
		var at := Vector2(48 + (i % 2) * 456, 140 + (i / 2) * (tall + 4))
		p.card(Rect2(at, Vector2(448, tall)), Color(0, 0, 0, 0.13), LIME, 0)
		p.text(rows[i][1], Rect2(at + Vector2(16, 2), Vector2(416, tall - 84)), 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		p.button(rows[i][0], rows[i][2], Rect2(at + Vector2(24, tall - 82), Vector2(400, 76)), false, 36)
	p.text("Voice starts off in every game. Turn it on from the lobby." if pc else "Snap turning and dark edges help if moving makes you feel queasy.", Rect2(80, 790, 840, 66), 27, SOFT)
	p.button("home", "DONE", Rect2(220, 862, 560, 100), true)

static func typing(p: VRPanel, now: String, note := "") -> void:
	p.clear()
	p.card(Rect2(8, 40, 984, 850))
	p.banner("YOUR DINO NAME", Rect2(40, 56, 920, 84))
	p.card(Rect2(44, 148, 912, 84), Color("ffd9d2"), Color("e0402c"), 5)
	var w := p.text("NEVER use your real name! Other players see this.\nNo school, age or phone number either. Make something up!", Rect2(54, 148, 892, 80), 27, Color("8a1c10"))
	w.add_theme_constant_override("outline_size", 0)
	w.add_theme_font_override("font", VRPanel.heading(0.2))
	p.card(Rect2(44, 242, 560, 96), Color(0, 0, 0, 0.45), Color("ffe650"), 4)
	p.text((now + "_") if now.length() < 12 else now, Rect2(44, 242, 560, 92), 52, Color("ffe650"), HORIZONTAL_ALIGNMENT_CENTER, true)
	p.button("surprise", "SURPRISE ME", Rect2(616, 242, 340, 98), false, 34)
	p.text(note, Rect2(44, 342, 912, 42), 29, Color("ffe650"))
	var y := 388.0
	for row in ["1234567890", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]:
		var x := 500.0 - (row as String).length() * 47.0
		for ch in row:
			p.button("key:" + ch, ch, Rect2(x + 3, y, 88, 82), false, 38)
			x += 94
		if row == "ZXCVBNM":
			p.button("key:<", "DEL", Rect2(x + 3, y, 130, 82), false, 32)
		y += 90
	p.button("key: ", "SPACE", Rect2(44, 756, 380, 96), false, 34)
	p.button("name_done", "THAT'S ME!", Rect2(440, 756, 516, 96), true, 44)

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
			p.picture("res://assets/icon_%s.png" % Gear.FILES.wear[it.hat], Rect2(r.end.x - 74, r.position.y + 8, 64, 64))
		medal(p, 3 - k, Rect2(r.position + Vector2(10, 10), Vector2(64, 64)))
		p.text(it.name, Rect2(r.position.x, r.position.y + 162, 292, 46), 32, gold if it.me else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text(Trial.clock(it.secs) if it.secs > 0.0 else "%d of %d" % [it.at, it.of], Rect2(r.position.x, r.position.y + 208, 292, 42), 30, SOFT)
	p.text("YOU WON!" if place == 1 else "YOU CAME %s" % main_nth(place) if place > 0 else "YOU'RE IN THE NEXT ONE", Rect2(40, 790, 920, 116), 82 if place == 1 else 56, gold if place == 1 else SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)

static func main_nth(k: int) -> String:
	return "%d%s" % [k, ["TH", "ST", "ND", "RD"][k] if k < 4 else "TH"]

static func raced(p: VRPanel, rows: Array, can_leave: bool, online: bool, got: int, sub: String, crew := {}) -> void:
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
	_after(p, can_leave, online, got, crew)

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
			p.picture("res://assets/icon_%s.png" % Gear.FILES.wear[best[i].hat], Rect2(r.end.x - 74, r.position.y + 8, 64, 64))
		p.text(best[i].name, Rect2(r.position.x, r.end.y - 52, 292, 46), 32, Color("ffe650") if best[i].me else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("YOU WON!" if mine else "GET THEM NEXT TIME!", Rect2(40, 800, 920, 116), 82 if mine else 50, Color("ffe650") if mine else SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)

static func results(p: VRPanel, won: String, rows: Array, can_leave: bool, online: bool, got: int, crew := {}) -> void:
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
	_after(p, can_leave, online, got, crew)

## The bottom of both score pages: XP, and what to do next.
static func _after(p: VRPanel, can_leave: bool, online: bool, got: int, crew := {}) -> void:
	var q := Quests.nearest()
	var waiting: bool = online and crew.get("ready", 0) > 0
	if waiting:           # who's ready takes the quest's place
		p.card(Rect2(44, 596, 912, 72), Color("1f8f3c"), Color("8dff5a"), 4)
		p.text("%d OF %d READY   |   NEXT ROUND IN %d" % [crew.ready, crew.of, crew.left], Rect2(60, 596, 880, 68), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	elif not q.is_empty():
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
		p.button("box", "OPEN BOX!", Rect2(722, 674, 230, 66), true, 32)
	if waiting and crew.mine:
		p.card(Rect2(120, 752, 760, 104), Color(0, 0, 0, 0.2), LIME, 0)
		p.text("YOU'RE IN! WAITING FOR THE OTHERS", Rect2(130, 752, 740, 100), 40, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	else:
		p.button("again", "PLAY AGAIN", Rect2(120, 752, 760, 104), true, 64)
	var row := [["maps", "NEXT: " + crew.get("next", ""), 1.7], ["explore", "EXPLORE", 1.0]] if online else []      # everyone can have a say in what's next
	if can_leave:
		row.append(["settings", "LOBBY" if online else "GAME SETUP", 1.0])
	row.append(["leave", "HOME" if not online else "END" if can_leave else "LEAVE", 1.0])
	var w: float = (880.0 - 16.0 * (row.size() - 1)) / row.reduce(func(a, x): return a + x[2], 0.0)
	var x := 60.0
	for i in row.size():
		p.button(row[i][0], row[i][1], Rect2(x, 872, w * row[i][2], 86), false, 36)
		x += w * row[i][2] + 16.0

static func controls(p: VRPanel, vr: bool) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 684))
	p.banner("CONTROLS", Rect2(40, 32, 920, 84))
	if vr:
		var a := ControlsArt.new()
		a.position = Vector2(0, 58)
		p.root.add_child(a)
		p.text("RUN: or squeeze both grips and pump your arms\nSNEAK: push gently    FLY: arms up, then flap    TALK: turn voice on first", Rect2(40, 566, 920, 80), 25, Color.WHITE)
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
		w = maxf(w, r.size.y - 10)
		p.bars.append([p._flat(p.root, Rect2(r.position + Vector2(5, 5), Vector2(w, r.size.y - 10)), Color("ff9d1c"), rad - 5), w])
	p.text(s, Rect2(r.position - Vector2(0, 3), r.size), int(r.size.y * 0.66), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)

static func _prize(p: VRPanel, x: Array, r: Rect2) -> void:
	if x[0] == "tickets":
		p.picture("res://assets/ui_ticket.svg", r)
	elif x[0] == "skins":
		_swatch(p, "skins", x[1], r)
		p._flat(p.root, r, Color.TRANSPARENT, 4, 5)
	else:
		_swatch(p, x[0], x[1], r)

## go: the quests are buttons that start the right game.
static func quests(p: VRPanel, sp: int, go := false) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.banner("FREE DINO PASS", Rect2(40, 30, 920, 96))
	_dinos(p, sp)
	var now: Array = Quests.book(sp).now
	p.text(("Press one to play it" if go else "Play as the %s in the Jungle Dome" % Species.of(sp).name) if not now.is_empty() else "", Rect2(50, 272, 900, 40), 28, SOFT)
	for i in now.size():
		var q: Array = Quests.ALL[sp][now[i][0]]
		var r := Rect2(50, 314 + i * 128, 900, 122)
		if go:
			p.button("quest_go:%d" % i, "", r, false)
		else:
			p.card(r, Color(1, 1, 1, 0.06))
		p.chunk(p.root, Rect2(r.position + Vector2(12, 10), Vector2(98, 98)), VRPanel.LOOKS[VRPanel.look][3])
		p.picture("res://assets/ui_%s.svg" % Quests.ICONS[q[2]], Rect2(r.position + Vector2(22, 15), Vector2(78, 78)))
		p.text(q[0], Rect2(r.position + Vector2(126, 4), Vector2(560, 62)), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		p.text({"hide": "HIDE", "seek": "SEEK", "race": "RACE", "trial": "TIME TRIAL"}[Quests.way(q[2])], Rect2(r.position + Vector2(690, 6), Vector2(190, 54)), 30, LIME, HORIZONTAL_ALIGNMENT_RIGHT, true)
		meter(p, Rect2(r.position + Vector2(128, 66), Vector2(750, 42)), float(now[i][1]) / q[1], Quests.progress(q, now[i][1]))
	if now.is_empty():
		p.picture("res://assets/face_%s.png" % Species.of(sp).file, Rect2(250, 320, 500, 250))
		p.text("ALL QUESTS DONE!", Rect2(50, 580, 900, 100), 80, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
	# the long one, for every dino together
	var hr := Rect2(50, 700, 900, 112)
	p.button("see:skins:%d" % Skins.AMBER, "", hr, false)
	p.picture("res://assets/icon_skin_amber.png", Rect2(58, 704, 130, 98))
	var k: int = mini(Prefs.hunted, Quests.HUNTS.size() - 1)
	var all := Prefs.hunted >= Quests.HUNTS.size()
	p.text("JUNGLE HUNT", Rect2(196, 704, 420, 52), 38, LIME, HORIZONTAL_ALIGNMENT_LEFT, true)
	p.text("AMBER SKIN WON!" if all else "NEXT: " + Quests.title(Quests.HUNTED[k]), Rect2(560, 704, 374, 52), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, true)
	meter(p, Rect2(196, 758, 738, 40), float(Prefs.hunt) / Quests.HUNT, "ALL DONE!" if all else "%d of %d XP earned here" % [Prefs.hunt, Quests.HUNT])
	var n := Quests.earned(sp)
	p.button("road", "", Rect2(50, 826, 590, 134), true)
	p.picture("res://assets/ui_road.svg", Rect2(66, 836, 98, 98))
	p.text("PRIZES %d/10" % n, Rect2(176, 826, 346 if n < 10 else 450, 120), 54, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	if n < 10:       # the next one, waiting
		_prize(p, Quests.ROADS[sp][n], Rect2(530, 844, 86, 86))
	p.button("quests_no", "BACK", Rect2(660, 826, 290, 134), false, 48)

## Ten prizes along a trail of footprints.
static func road(p: VRPanel, sp: int) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.banner("%s PASS" % Species.of(sp).name, Rect2(40, 30, 920, 96))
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
		var have: bool = i < Prefs.paid[sp]
		var on := have and Quests.wearing(sp, x)
		var r := Rect2(spots[i] - Vector2(77, 102), Vector2(154, 204))
		if have and x[0] != "tickets":
			p.button("own:%d:%s:%d" % [sp, x[0], x[1]], "", r, true)
		elif have:
			p.chunk(p.root, r, VRPanel.LOOKS[VRPanel.look][3])
		elif x[0] != "tickets":       # not yours yet, but you can see it on
			p.button("see:%s:%d" % [x[0], x[1]], "", r, false)
		else:
			p.chunk(p.root, r, VRPanel.LOOKS[VRPanel.look][2])
		_prize(p, x, Rect2(r.position + Vector2(20, 26), Vector2(114, 100)))
		p.text(Quests.title(x), Rect2(r.position + Vector2(3, 134), Vector2(148, 46)), 27, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		p._flat(p.root, Rect2(r.position + Vector2(-10, -12), Vector2(50, 50)), VRPanel.INK, 25)
		p.text(str(i + 1), Rect2(r.position + Vector2(-10, -14), Vector2(50, 50)), 28, LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
		if on or not have or x[0] == "tickets":
			p.picture("res://assets/ui_%s.svg" % ("check" if have else "lock"), Rect2(r.position + Vector2(108, -14), Vector2(56, 56)))
	p.text("Press a prize to wear it, or to see how it looks" if n > 0 else "Press a prize to see how it looks", Rect2(50, 832, 560, 128), 32, SOFT)
	p.button("quests", "QUESTS", Rect2(620, 838, 330, 118), false, 44)

## What you earned in the game just finished.
static func prize(p: VRPanel, news: Dictionary) -> void:
	p.clear()
	p.page(Rect2(8, 60, 984, 880), Color("2a7ac0"), Color("fff0c2"))
	p.rays(Rect2(36, 88, 928, 816), Color(1, 0.95, 0.5, 0.2))
	var n: int = news.quests.size()
	p.banner("JUNGLE HUNT!" if n == 0 else "QUEST DONE!" if n == 1 else "%d QUESTS DONE!" % n, Rect2(40, 92, 920, 112))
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
			if x[0] != "tickets":
				var on := Quests.wearing(it[0], x)
				p.button("own:%d:%s:%d" % [it[0], x[0], x[1]], "ON!" if on else "USE IT", Rect2(r.position + Vector2(22, 240), Vector2(220, 78)), false, 38)
			else:
				p.text("For Dino Boxes", Rect2(r.position + Vector2(6, 244), Vector2(252, 60)), 28, Color.WHITE)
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
		p.button("box", "OPEN YOUR FIRST BOX!", Rect2(200, 622, 600, 116), true, 58)
	p.button("school_play", "PLAY", Rect2(120, 762, 450, 112), not pick, 56)
	p.button("leave", "HOME", Rect2(590, 762, 290, 112), false, 46)
