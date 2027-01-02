class_name Unbox
extends RefCounted
## The Dino Boxes page: how many tickets you have, and opening a box.
const SHAKE := 1.1           # seconds of rattling before it bursts
const DONE := 1.8
var prize := []              # [kind, which] once it's opened
var t := 0.0
var panel: VRPanel
var box: TextureRect
var show: Control

func draw(p: VRPanel) -> void:
	panel = p
	p.clear()
	show = null
	var busy := not prize.is_empty()
	p.page(Rect2(8, 8, 984, 984), Color("2a7ac0"), Color("fff0c2"))
	p.rays(Rect2(36, 36, 928, 920), Color(1, 0.95, 0.5, 0.14 if not busy else 0.26))
	p.banner("DINO BOXES", Rect2(40, 34, 920, 104))
	box = TextureRect.new()
	box.texture = load("res://assets/ui_box.svg")
	box.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	box.position = Vector2(300, 176)
	box.size = Vector2(400, 400)
	box.pivot_offset = Vector2(200, 360)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.root.add_child(box)
	if busy:
		_prize()
		_pose()
		return
	var n := Skins.ready()
	var all := Skins.left().is_empty()
	p.picture("res://assets/ui_ticket.svg", Rect2(90, 588, 120, 100))
	Screens.meter(p, Rect2(220, 604, 690, 66), 1.0 if all else float(Prefs.tickets) / Skins.BOX, "YOU HAVE IT ALL!" if all else "%d TICKETS" % Prefs.tickets if n > 0 else "%d of %d tickets" % [Prefs.tickets, Skins.BOX])
	if n > 0:
		p.button("box_open", "OPEN A BOX!", Rect2(120, 700, 760, 130), true, 70)
		if n > 1:
			p.bubble(Vector2(872, 712), str(n))
	else:
		p.text("Play to earn tickets: %d for every %d XP,\nand more on every Dino Pass" % [Skins.PAYS, Skins.EVERY] if not all else "", Rect2(60, 700, 880, 120), 34, Color.WHITE)
	p.button("inside", "WHAT'S INSIDE", Rect2(60, 850, 540, 106), false, 42)
	p.button("box_no", "BACK", Rect2(620, 850, 320, 106), false, 42)

func open(x: Array) -> void:
	prize = x
	t = 0.0
	draw(panel)

func _prize() -> void:
	var p := panel
	var ink: Color = Skins.INKS[Skins.tier(prize[0], prize[1])]
	show = Control.new()
	show.size = Vector2(1000, 1000)
	show.pivot_offset = Vector2(500, 420)
	show.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var was := p.root.get_child_count()
	p.chunk(p.root, Rect2(290, 190, 420, 460), ink)
	Screens._prize(p, prize, Rect2(340, 220, 320, 260))
	p.text(Quests.title(prize), Rect2(300, 490, 400, 76), 56, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.text("%s  |  %s" % [Skins.TIERS[Skins.tier(prize[0], prize[1])], Skins.SHELVES[prize[0]]], Rect2(300, 562, 400, 50), 30, Color("ffe650"), HORIZONTAL_ALIGNMENT_CENTER, true)
	for i in p.root.get_child_count() - was:        # all of it grows together
		var c := p.root.get_child(was)
		p.root.remove_child(c)
		show.add_child(c)
	p.root.add_child(show)
	if t >= DONE:
		p.button("box_try", "TRY IT ON" if prize[0] != "call" else "HEAR IT", Rect2(120, 690, 760, 120), true, 60)
		if Skins.ready() > 0:
			p.button("box_open", "OPEN ANOTHER", Rect2(60, 840, 540, 112), false, 42)
			p.button("box_done", "DONE", Rect2(620, 840, 320, 112), false, 42)
		else:
			p.button("box_done", "DONE", Rect2(280, 840, 440, 112), false, 46)

func _pose() -> void:
	var k := clampf(t / SHAKE, 0.0, 1.0)
	box.rotation = sin(t * 38.0) * 0.14 * k
	box.scale = Vector2(1.0 + 0.10 * k * sin(t * 24.0), 1.0 - 0.10 * k * sin(t * 24.0)) * (1.0 + 0.12 * k)
	box.visible = t < SHAKE
	var g := clampf((t - SHAKE) / 0.35, 0.0, 1.0)
	show.visible = t >= SHAKE
	show.scale = Vector2.ONE * maxf(0.05, g * (1.0 + 0.5 * sin(g * PI)))
	panel.redraw()

## Gives back the sound to make, if it just burst open.
func tick(delta: float) -> String:
	if prize.is_empty() or t >= DONE:
		return ""
	var was := t
	t += delta
	if t >= DONE:
		draw(panel)        # now with its buttons
		return ""
	_pose()
	return ["ring", "medal", "win"][Skins.tier(prize[0], prize[1])] if was < SHAKE and t >= SHAKE else "beep" if int(was * 6.0) != int(t * 6.0) and t < SHAKE else ""

## Everything a box can hold, one rarity at a time, and the chances. Each column of epics is a whole set.
static func inside(p: VRPanel, t := 0) -> void:
	p.clear()
	p.card(Rect2(8, 8, 984, 984))
	p.banner("WHAT'S INSIDE", Rect2(40, 30, 920, 92))
	var odds := Skins.odds()
	for i in 3:
		p.button("tier:%d" % i, "", Rect2(44 + i * 307, 118, 298, 78), i == t)
		p.text("%s  %d%%" % [Skins.TIERS[i], roundi(odds[i])], Rect2(44 + i * 307, 118, 298, 68), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	var all := Skins.pool().filter(func(x): return Skins.tier(x[0], x[1]) == t)
	if t == 2:
		for k in range(1, 9):
			p.text(Skins.LOOKS[k].name, Rect2(40 + (k - 1) * 115, 200, 113, 36), 23, Color("ffe650"), HORIZONTAL_ALIGNMENT_CENTER, true)
	var top := 238.0 if t == 2 else 206.0
	var h := 118.0 if t == 2 else 104.0
	for i in all.size():
		var x: Array = all[i]
		var at := Vector2i(i % 8, i / 8)
		if t == 2:
			at = Vector2i(Skins.look_of(x[0], x[1]) - 1, (["skins"] + Skins.OUTFIT).find(x[0]))
		var r := Rect2(40 + at.x * 115, top + at.y * h, 111, h - 4)
		p._flat(p.root, r, Skins.INKS[t], 16, 5)
		Screens._prize(p, x, Rect2(r.position + Vector2(12, 8), Vector2(87, h - 44)))
		p.text(Quests.title(x).trim_prefix(Skins.LOOKS[at.x + 1].name + " ") if t == 2 else Quests.title(x), Rect2(r.position + Vector2(2, h - 38), Vector2(107, 32)), 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
		if Skins.got(x):
			p.picture("res://assets/ui_check.svg", Rect2(r.position + Vector2(72, -6), Vector2(42, 42)))
	p.text("You have %d of %d.\n%s" % [Skins.pool().size() - Skins.left().size(), Skins.pool().size(), "Wear a whole set for DINO POWER" if t == 2 else "Never the same thing twice"], Rect2(44, 846, 600, 116), 30, Screens.SOFT)
	p.button("box", "BACK", Rect2(660, 848, 290, 106), false, 44)
