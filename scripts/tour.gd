class_name Tour
extends RefCounted
## The guided look round the menus. Each page explains itself once, the first time it's opened, a step at a time.
## A step is what it says, then what it points at: a button's id, or a patch of the page. "!" in front of an id means look, don't press.

const STEPS := {
	"home": [
		["Play by yourself any time! Hide, seek or race against CPU dinos.", "solo"],
		["Want to play with friends, or anyone who's around? Start here!", "friends"],
		["Your Dino Pass is free. Do its quests to win hats, skins and more!", "quests"],
		["Dress up all four dinos in here!", "skins"],
		["Tickets fill this up. When it's full, you can open a Dino Box!", "box"],
		["Race the clock for medals!", "trials"],
		["This is the name others see. Make one up, and never use your real name!", "!name"]],
	"friends": [
		["Play with anyone who's around! Press this to see their games.", "runs"],
		["Only want your friends? One of you gets a code, and the others type it in.", "online_host", "online_code"],
		["All in the same house? One of you hosts, and everyone else joins!", "host", "join"]],
	"lobby": [
		["Everyone can choose what to play! The host has the final pick.", Rect2(44, 464, 912, 104)],
		["Maps too. Press this to pick one!", "!maps"],
		["While you wait, run around and try the dinos.", "!explore"]],
	"quests": [
		["Do these while you play in the Jungle Dome. Press one to go straight there!", Rect2(44, 284, 912, 430)],
		["Every dino has quests of its own. Flip through them here!", Rect2(44, 128, 912, 150)],
		["And here are the prizes!", "road"]],
	"skins": [
		["Pick a dino, then dress it up!", Rect2(44, 198, 912, 116)],
		["Hats, shoes, backpacks, tail charms and skins are all up here.", Rect2(42, 104, 916, 98)],
		["Press a {???} to peek at it, and see where it comes from.", Rect2(44, 314, 912, 462)]],
	"options": [
		["If moving ever makes you feel dizzy, keep this on, and use SNAP turning.", "!set_comfort"],
		["Want to see this tour again? Press this!", "!tour"]]}
const SAY := Vector2(760, 262)

static var on := false         # switched off in tests
static var arrows := []        # {node, at, to}
static var t := 0.0

## Some pages are the same one come back to from somewhere else.
static func at(page: String) -> String:
	return "lobby" if page in ["host", "wait"] else page

## The step a page is up to, or nothing if there's nothing left to say.
static func step(page: String) -> Array:
	page = at(page)
	if not on or not Prefs.met or Prefs.toured.has("off") or not STEPS.has(page):
		return []
	var n := int(Prefs.toured.get(page, 0))
	return STEPS[page][n] if n < STEPS[page].size() else []

static func next(page: String) -> void:
	page = at(page)
	Prefs.toured[page] = int(Prefs.toured.get(page, 0)) + 1
	Prefs.save()

static func skip() -> void:
	Prefs.toured["off"] = 1
	Prefs.save()

static func again() -> void:
	Prefs.toured = {}
	Prefs.save()

## Lays the next thing worth knowing over the page: a spotlight, an arrow, and a dino saying a few words.
static func lay(p: VRPanel, page: String, sp: int) -> void:
	arrows = []
	var s := step(page)
	var spots: Array[Rect2] = []
	var live := []
	while not s.is_empty():
		for what in s.slice(1):
			if what is Rect2:
				spots.append(what)
				continue
			for b in p.root.find_children("*", "Button", true, false):
				if b.get_meta("id") == what.trim_prefix("!"):
					spots.append(Rect2(b.position, b.size).grow(4))
					if not what.begins_with("!"):
						live.append(b)
					break
		if not spots.is_empty():
			break
		next(page)       # not on the page today
		s = step(page)
	if s.is_empty():
		return
	t = 0.0
	var all: int = STEPS[at(page)].size()
	var n := int(Prefs.toured.get(at(page), 0))
	var page_root := p.root
	p.lay_over(live)
	p.root = p.over
	var dim := ColorRect.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://view/spot.gdshader")
	sm.set_shader_parameter("size", page_root.size)
	for i in mini(spots.size(), 2):
		sm.set_shader_parameter(["hole_a", "hole_b"][i], Vector4(spots[i].position.x, spots[i].position.y, spots[i].size.x, spots[i].size.y))
	dim.material = sm
	dim.size = page_root.size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.over.add_child(dim)
	var put := _words_at(spots, page_root.size)
	for r in spots:
		arrows.append(_arrow(p, r, Rect2(put, SAY), page_root.size))
	p._flat(p.root, Rect2(put, SAY), VRPanel.INK, 40)
	p._flat(p.root, Rect2(put + Vector2(6, 6), SAY - Vector2(12, 12)), Color("fff6dd"), 34)
	p.picture("res://assets/face_%s.png" % Species.of(sp).file, Rect2(put + Vector2(16, 24), Vector2(196, 130)))
	var l := p.text(s[0].replace("{", "").replace("}", ""), Rect2(put + Vector2(222, 14), Vector2(SAY.x - 246, 156)), 34, Color("143a2c"), HORIZONTAL_ALIGNMENT_LEFT)
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_font_override("font", VRPanel.heading(0.2))
	for i in all:       # how much is left
		p._flat(p.root, Rect2(put + Vector2(28 + i * 26, 208), Vector2(18, 18)), Color("ff9d1c") if i <= n else Color("d8ccaa"), 9)
	p.button("tour_skip", "SKIP TOUR", Rect2(put + Vector2(300, 184), Vector2(206, 64)), false, 26)
	p.button("tour_next", "NEXT" if n + 1 < all else "GOT IT!", Rect2(put + Vector2(520, 176), Vector2(220, 74)), true, 34)
	p.root = page_root
	p.redraw()

## Somewhere for the words that doesn't hide what they're about, with room for the arrow.
static func _words_at(spots: Array[Rect2], size: Vector2) -> Vector2:
	var best := Vector2(120, 380)
	var least := INF
	for y in range(20, int(size.y - SAY.y) - 10, 30):
		for x in range(20, int(size.x - SAY.x) - 10, 40):
			var me := Rect2(x, y, SAY.x, SAY.y)
			var bad: float = me.get_center().distance_to(size * 0.5)
			for r in spots:
				bad += me.intersection(r.grow(20)).get_area() + me.intersection(r.grow(150)).get_area() * 0.02
			if bad < least:
				least = bad
				best = me.position
	return best

## An arrow beside something, on whichever side has the most room.
static func _arrow(p: VRPanel, r: Rect2, words: Rect2, size: Vector2) -> Dictionary:
	var best := {}
	var least := INF
	for way in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]:       # which way it points
		var tip: Vector2 = r.get_center() - way * (absf(way.dot(r.size)) * 0.5 - 4.0)
		if absf(way.dot(r.size)) > 300.0:       # big things get pointed into
			tip += way * 50.0
		var box := Rect2(tip - way * 78.0 - Vector2(70, 70), Vector2(140, 140))
		var bad: float = box.intersection(words).get_area() + 2.0 * (19600.0 - box.intersection(Rect2(Vector2.ZERO, size)).get_area()) + (tip - way * 78.0).distance_to(words.get_center()) + (500.0 if way.y == 0.0 and r.size.x > r.size.y * 1.8 else 0.0)
		if bad < least:
			least = bad
			best = {"to": way, "at": tip}
	var a := Node2D.new()
	a.position = best.at
	a.rotation = best.to.angle()
	var shape := PackedVector2Array([Vector2(0, 0), Vector2(-66, -62), Vector2(-66, -28), Vector2(-138, -28), Vector2(-138, 28), Vector2(-66, 28), Vector2(-66, 62)])
	for k in [[VRPanel.INK, 22.0], [Color.WHITE, 10.0]]:
		var line := Line2D.new()
		line.points = shape
		line.closed = true
		line.width = k[1]
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.default_color = k[0]
		a.add_child(line)
	var fill := Polygon2D.new()
	fill.polygon = shape
	fill.color = Color("ff5a2c")
	a.add_child(fill)
	p.over.add_child(a)
	best.node = a
	return best

static func tick(p: VRPanel, d: float) -> void:
	if p.over == null:
		return
	t += d
	for a in arrows:
		a.node.position = a.at - a.to * (8.0 + 16.0 * absf(sin(t * 4.0)))
	p.redraw()
