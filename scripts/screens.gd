class_name Screens
extends RefCounted
## Lays out every 2D screen: menus, score table, dino picker, controls card, heads-up strip.
const LIME := Color("a6e04a")
static var pc := false         # mouse and keyboard wording
const SOFT := Color("cfdccf")

static func home(p: VRPanel, who: String, note: String, version: String) -> void:
	p.clear()
	p.card(Rect2(8, 270, 984, 722))
	p.picture("res://assets/logo.png", Rect2(200, 4, 600, 494))
	p.button("name", who, Rect2(270, 512, 460, 70)).add_theme_color_override("font_color", Color("ffd23a"))
	p.text("PLAYING AS", Rect2(60, 512, 200, 70), 26, SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	p.text("Select to change", Rect2(742, 512, 220, 70), 22, SOFT, HORIZONTAL_ALIGNMENT_LEFT)
	p.button("host", "HOST GAME", Rect2(60, 602, 430, 116), true)
	p.button("join", "JOIN GAME", Rect2(510, 602, 430, 116), true)
	var row := [["solo", "SOLO"], ["rules", "HELP"], ["options", "SETTINGS"]] + ([["quit", "QUIT"]] if pc else [])
	var w := (880.0 - 20.0 * (row.size() - 1)) / row.size()
	for i in row.size():
		p.button(row[i][0], row[i][1], Rect2(60 + i * (w + 20), 738, w, 92), false, 32 if pc else 38)
	p.text(note if note != "" else "Everyone needs to be on the same wifi", Rect2(60, 846, 880, 84), 30, Color("ffd23a") if note != "" else SOFT)
	p.text("v" + version, Rect2(800, 936, 150, 40), 22, Color("7f927f"), HORIZONTAL_ALIGNMENT_RIGHT)

## The waiting room. rows: {name, sp, tag, me, cpu} for each player.
static func lobby(p: VRPanel, room: String, rows: Array, host: bool, cpu: bool, most: int, note: String, voice: String) -> void:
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
			if it.talk:
				p.picture("res://assets/talk.svg", Rect2(r.end.x - 62, r.position.y + 44, 48, 48))
		else:
			p.card(r, Color(0, 0, 0, 0.18), Color("3c4d41"), 3)
			p.text("Open spot", r, 26, Color("8fa194"))
	if host:
		p.button("cpu", "CPU SEEKER: %s" % ("ON" if cpu else "OFF"), Rect2(50, 492, 380, 84), false, 30)
		p.button("fewer", "-", Rect2(450, 492, 92, 84), false, 48)
		p.text("%d PLAYERS" % rows.size(), Rect2(546, 494, 308, 46), 34, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, true)
		p.text("CPU fills empty places", Rect2(546, 540, 308, 34), 21, SOFT)
		p.button("more", "+", Rect2(858, 492, 92, 84), false, 48)
		p.text(note, Rect2(60, 580, 880, 76), 28, SOFT)
		p.button("start", "START ROUND", Rect2(50, 664, 900, 124), true, 52)
		p.button("close", "LOOK AROUND", Rect2(50, 808, 440, 88), false, 34)
		p.button("leave", "CLOSE GAME", Rect2(510, 808, 440, 88), false, 34)
		p.text("Friends on this wifi choose JOIN GAME", Rect2(60, 906, 880, 60), 26, SOFT)
	else:
		p.text("Waiting for the host to start", Rect2(60, 500, 880, 70), 36, Color("ffd23a"))
		p.text(("The CPU seeks first, so all of you can hide" if cpu else "One of you seeks first") + ". Pick your dino while you wait!", Rect2(60, 574, 880, 80), 28, SOFT)
		p.button("close", "LOOK AROUND", Rect2(150, 690, 700, 110), true)
		p.button("leave", "LEAVE", Rect2(150, 820, 700, 90))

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

static func results(p: VRPanel, won: String, rows: Array, can_leave: bool) -> void:
	p.clear()
	var seek := won == "seeker"
	p.card(Rect2(8, 8, 984, 984), Color(0.055, 0.09, 0.07, 0.96), Species.RED if seek else Species.GREEN, 7)
	p.text("SEEKERS WIN!" if seek else "HIDERS WIN!", Rect2(40, 30, 920, 110), 88, Species.RED.lightened(0.15) if seek else Species.GREEN, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("Everyone was found" if seek else "Time ran out before everyone was found", Rect2(80, 136, 840, 44), 30, SOFT)
	for c in [["DINO", 70, 300, HORIZONTAL_ALIGNMENT_LEFT], ["THIS ROUND", 390, 300, HORIZONTAL_ALIGNMENT_LEFT], ["CAUGHT", 690, 130, HORIZONTAL_ALIGNMENT_CENTER], ["WINS", 830, 110, HORIZONTAL_ALIGNMENT_CENTER]]:
		p.text(c[0], Rect2(c[1], 196, c[2], 40), 24, LIME, c[3])
	var y := 244.0
	var tall := minf(92.0, 500.0 / maxi(1, rows.size()))      # up to seven dinos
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
	p.button("again", "PLAY AGAIN", Rect2(120, 752, 760, 104), true)
	p.button("settings" if can_leave else "leave", "GAME SETUP" if can_leave else "LEAVE GAME", Rect2(120, 872, 760, 86))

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
	for r in [[Species.GREEN, "GREEN DINOS HIDE", "Get into the thick leaves and stay still."], [Species.RED, "RED DINOS SEEK", "Get close to a hider and left click to tag them." if pc else "Touch a hider with your claws to tag them."],
			[Color("ffb03a"), "CAUGHT? YOU TURN RED", "You join the seekers and help find the rest."], [Color("58c7ff"), "FLYERS ONLY TAG FLYERS", "Only another Pteranodon can catch one."],
			[Color("ffcf5a"), "LISTEN, AND STAY QUIET", "Running is loud and shows on the sound ring. Sneak to hide."],
			[LIME, "3 MINUTES", "Last until the end and hiders win."]]:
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
