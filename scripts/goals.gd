class_name Goals
extends RefCounted
## What a round did for you, one thing at a time: each quest's bar fills from where it was, then your XP.
const ROWS := 3
const FILL := 0.5             # seconds to fill a bar
const GAP := 0.6              # from one bar to the next
const XP_FILL := 1.1

var rows := []                # {sp, q, from, to, goal}, then the pieces drawn for it
var xp_from := 0
var xp_to := 0
var tickets := 0
var on_map := true            # quests only count in the Jungle Dome
var t := 0.0
var panel: VRPanel
var xp_bar := {}
var star: Label
var title: Label
var shown_level := 0

## How things stand before a round, to compare with afterwards.
static func mark() -> Dictionary:
	for sp in 4:
		Quests.book(sp)
	return {"quests": Prefs.quests.duplicate(true), "xp": Prefs.xp, "tickets": Prefs.tickets}

func _init(was: Dictionary, here := true) -> void:
	tickets = Prefs.tickets - int(was.tickets)
	on_map = here
	xp_from = was.xp
	xp_to = Prefs.xp
	for sp in 4:
		var old: Dictionary = was.quests[sp]
		var now: Dictionary = Quests.book(sp)
		var from := {}
		for q in old.now:
			from[q[0]] = q[1]
		for n in now.seen:            # quests handed out during the round count too
			if not n in old.seen:
				from[n] = 0
		for n in from:
			var goal: int = Quests.ALL[sp][n][1]
			var to := goal
			for q in now.now:
				if q[0] == n:
					to = q[1]
			if to > from[n] or sp == Quests.last:
				rows.append({"sp": sp, "q": Quests.ALL[sp][n], "from": from[n], "to": to, "goal": goal})
	rows.sort_custom(func(a, b): return _worth(a) > _worth(b))
	rows = rows.slice(0, ROWS) if on_map else []

## Finished ones first, then the ones that moved, then the closest to done.
static func _worth(r: Dictionary) -> float:
	return (100.0 if r.to >= r.goal else 0.0) + (10.0 if r.to > r.from else 0.0) + (2.0 if r.sp == Quests.last else 0.0) + float(r.to) / r.goal

func length() -> float:
	return 0.4 + rows.size() * GAP + XP_FILL + 0.2

func done() -> bool:
	return t >= length()

func draw(p: VRPanel) -> void:
	panel = p
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.banner("YOUR QUESTS" if on_map else "WELL PLAYED!", Rect2(40, 34, 920, 108))
	if not on_map:
		p.photo("res://assets/map_w.jpg", Rect2(300, 190, 400, 250))
		p.text("Dino Pass quests are in the Jungle Dome", Rect2(60, 470, 880, 120), 46, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	var h := 158.0
	var y := 180.0 + (ROWS - rows.size()) * h * 0.5
	for r in rows:
		p.card(Rect2(44, y, 912, h - 12), Color(1, 1, 1, 0.06))
		p.picture("res://assets/face_%s.png" % Species.of(r.sp).file, Rect2(56, y + 22, 150, 100))
		p.text(r.q[0], Rect2(220, y + 6, 600, 66), 42, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		r.bar = _bar(Rect2(222, y + 78, 590, 50))
		r.tick = TextureRect.new()
		r.tick.texture = load("res://assets/ui_check.svg")
		r.tick.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.tick.position = Vector2(834, y + 20)
		r.tick.size = Vector2(106, 106)
		r.tick.pivot_offset = r.tick.size * 0.5
		r.tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.root.add_child(r.tick)
		r.more = p.text("+" + _amount(r), Rect2(822, y + 20, 130, 106), 36, Screens.LIME, HORIZONTAL_ALIGNMENT_CENTER, true)
		y += h
	p.card(Rect2(44, 670, 912, 146), Color(0, 0, 0, 0.16), Screens.LIME, 0)
	p.picture("res://assets/ui_star.svg", Rect2(56, 674, 132, 132))
	star = p.text("", Rect2(56, 684, 132, 112), 52, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	title = p.text("", Rect2(206, 676, 300, 60), 40, Color("ffe650"), HORIZONTAL_ALIGNMENT_LEFT, true)
	p.text("+%d XP" % (xp_to - xp_from), Rect2(500, 676, 250 if tickets > 0 else 440, 60), 40, Screens.LIME, HORIZONTAL_ALIGNMENT_RIGHT, true)
	if tickets > 0:
		p.picture("res://assets/ui_ticket.svg", Rect2(762, 670, 76, 68))
		p.text("+%d" % tickets, Rect2(838, 676, 104, 60), 40, Screens.LIME, HORIZONTAL_ALIGNMENT_RIGHT, true)
	xp_bar = _bar(Rect2(206, 742, 732, 50))
	p.button("goals_ok", "NEXT", Rect2(280, 844, 440, 116), true, 60)
	shown_level = Skins.level(xp_from)
	_show()

static func _amount(r: Dictionary) -> String:
	var n: int = r.to - r.from
	return "%d:%02d" % [n / 60, n % 60] if r.q[2] in ["hide", "best_hide"] else str(n)

func _bar(r: Rect2) -> Dictionary:
	var rad := int(r.size.y * 0.5)
	panel._flat(panel.root, r, Color(0.02, 0.07, 0.06, 0.75), rad, 5)
	var f := panel._flat(panel.root, Rect2(r.position + Vector2(5, 5), r.size - Vector2(10, 10)), Color("ff9d1c"), rad - 5)
	var l := panel.text("", Rect2(r.position - Vector2(0, 3), r.size), int(r.size.y * 0.62), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	return {"fill": f, "word": l, "wide": r.size.x - 10.0, "least": r.size.y - 10.0}

func _set_bar(b: Dictionary, part: float, s: String) -> void:
	b.fill.visible = part > 0.002
	b.fill.size.x = maxf(b.wide * clampf(part, 0.0, 1.0), b.least)
	b.word.text = s

## Lays everything out as it should look at time t.
func _show() -> void:
	for i in rows.size():
		var r: Dictionary = rows[i]
		var at := t - 0.4 - i * GAP
		var n := lerpf(r.from, r.to, smoothstep(0.0, 1.0, clampf(at / FILL, 0.0, 1.0)))
		_set_bar(r.bar, n / r.goal, Quests.progress(r.q, int(n + 0.001)))
		var k := clampf((at - FILL) / 0.25, 0.0, 1.0)
		var pop := k * (1.0 + 0.35 * sin(k * PI))
		r.tick.visible = r.to >= r.goal and k > 0.0
		r.tick.scale = Vector2.ONE * maxf(pop, 0.01)
		r.more.visible = r.to > r.from and r.to < r.goal and k > 0.0
	var k := clampf((t - 0.4 - rows.size() * GAP) / XP_FILL, 0.0, 1.0)
	var xp := int(lerpf(xp_from, xp_to, k))
	var lv := Skins.level(xp)
	var pr := Skins.progress(xp)
	star.text = str(lv)
	title.text = "LEVEL UP!" if lv > Skins.level(xp_from) else "LEVEL %d" % lv
	_set_bar(xp_bar, float(pr[0]) / pr[1], "%d of %d" % pr)
	panel.redraw()

## Moves it along. Gives back the sound to make, if something just finished.
func tick(delta: float) -> String:
	if done():
		return ""
	var was := t
	t += delta
	_show()
	var lv := int(star.text)
	if lv > shown_level:
		shown_level = lv
		return "medal"
	for i in rows.size():
		var at := 0.4 + i * GAP + FILL
		if rows[i].to >= rows[i].goal and was < at and t >= at:
			return "ring"
	return ""

func finish() -> void:
	t = length()
	_show()
