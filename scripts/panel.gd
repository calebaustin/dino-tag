class_name VRPanel
extends Node3D
## A flat screen floating in the world, showing normal 2D controls. You click it with a claw laser or the mouse.
## Menu themes: [page, edge, button, main button, titles, soft words, how strongly the pattern shows]
const LOOKS := [[Color("2b9a62"), Color("fff0c2"), Color("1f7fb8"), Color("ff7d14"), Color("ffe650"), Color("f0ffe4"), 0.0],
	[Color("c78a14"), Color("fff3b0"), Color("8f5212"), Color("e2540e"), Color("fff27a"), Color("fff8dc"), 0.55],
	[Color("5f8f36"), Color("e6f5a8"), Color("2f6e46"), Color("e0701a"), Color("f2ff7a"), Color("f4ffe0"), 0.6],
	[Color("b03418"), Color("ffcf5e"), Color("6e1f34"), Color("ff8410"), Color("ffe04a"), Color("fff0e0"), 0.6],
	[Color("2e90d0"), Color("eefcff"), Color("2258a4"), Color("0f9fb4"), Color("eaffff"), Color("f0fbff"), 0.55],
	[Color("9c7c4e"), Color("fff4d2"), Color("694a2e"), Color("cf6c1c"), Color("fff0b4"), Color("fff8e8"), 0.6],
	[Color("4a22a8"), Color("ff6ade"), Color("2350cc"), Color("e0249c"), Color("66f4ff"), Color("f0e8ff"), 0.5],
	[Color("2c66da"), Color("ffe43c"), Color("1b3f9e"), Color("ea3a2e"), Color("ffe43c"), Color("eef4ff"), 0.6],
	[Color("b0642e"), Color("ffdfa8"), Color("773a1e"), Color("d8471c"), Color("ffe08a"), Color("fff2e0"), 0.75]]
const PATTERNS := ["", "gold", "hide", "lava", "ice", "fossil", "neon", "comic", "cave"]
static var look := 0
static var inks := {}

static func theme_pick(k: int) -> void:
	look = clampi(k, 0, LOOKS.size() - 1)
	Screens.LIME = LOOKS[look][4]
	Screens.SOFT = LOOKS[look][5]

## Paints the theme's pattern over a page or button. Nothing for the plain one.
static func ink(strong: float) -> ShaderMaterial:
	if look == 0:
		return null
	var key := "%d %.1f" % [look, strong]
	if not inks.has(key):
		var m := ShaderMaterial.new()
		m.shader = Geo.shader("ink", "shader_type canvas_item; uniform sampler2D pat : repeat_enable, filter_linear_mipmap; uniform float k = 1.0; varying vec2 p; void vertex(){ p = VERTEX; } void fragment(){ vec4 t = texture(pat, p/420.0); COLOR.rgb = mix(COLOR.rgb, t.rgb, t.a*k*smoothstep(0.85, 0.6, dot(COLOR.rgb, vec3(0.33)))); }")
		m.set_shader_parameter("pat", load("res://assets/theme_%s.png" % PATTERNS[look]))
		m.set_shader_parameter("k", strong * float(LOOKS[look][6]))
		inks[key] = m
	return inks[key]

var vp: SubViewport
var root: Control
var size_m: Vector2
var px: Vector2i
var live := 0

func _init(pixels: Vector2i, metres_wide: float, on_top := false) -> void:
	px = pixels
	size_m = Vector2(metres_wide, metres_wide * pixels.y / pixels.x)
	vp = SubViewport.new()
	vp.size = pixels
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.gui_embed_subwindows = true
	add_child(vp)
	root = Control.new()
	root.size = pixels
	vp.add_child(root)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size_m
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = vp.get_texture()
	m.no_depth_test = true          # scenery never hides a menu
	m.render_priority = 15 if on_top else 12
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	q.material_override = m
	add_child(q)

func redraw() -> void:
	live = 3

func _process(_d: float) -> void:
	if live > 0:
		live -= 1
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func clear() -> void:
	over = null
	bars = []
	moving = []
	filling = []
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	redraw()

## Where a ray lands on the panel, in pixels, or (-1,-1).
func hit(from: Vector3, dir: Vector3) -> Vector2:
	var inv := global_transform.affine_inverse()
	var o := inv * from
	var d := inv.basis * dir
	if d.z >= -0.001:
		return Vector2(-1, -1)
	var p := o - d * (o.z / d.z)
	var u := Vector2(p.x / size_m.x + 0.5, 0.5 - p.y / size_m.y)
	if u.x < 0 or u.x > 1 or u.y < 0 or u.y > 1:
		return Vector2(-1, -1)
	return u * Vector2(px)

func button_at(p: Vector2) -> Button:
	if over:       # the tour is talking: only its own buttons, and the one it's about
		for b in over.find_children("*", "Button", true, false) + pressable:
			if is_instance_valid(b) and b.get_global_rect().has_point(p):
				return b
		return null
	for b in root.find_children("*", "Button", true, false):
		if b.get_global_rect().has_point(p) and b.visible:
			return b
	return null

static func box(col: Color, radius := 26, border := 0, bcol := Color.WHITE, pad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = bcol
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s

const INK := Color("14231b")      # the dark line round everything

func _flat(on: Control, r: Rect2, col: Color, radius: int, border := 0, bcol := INK) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", box(col, radius, border, bcol))
	on.add_child(p)
	return p

func card(r: Rect2, col := Color.TRANSPARENT, border := Color.TRANSPARENT, bw := 5) -> Panel:
	if col == Color.TRANSPARENT and border == Color.TRANSPARENT:       # a page: a fat slab with a bone rim
		return page(r, LOOKS[look][0], LOOKS[look][1])
	if col.r > 0.9 and col.a < 0.2:      # rows on a page sit in a dip
		col = Color(0.0, 0.05, 0.05, 0.24 + col.a * 1.6)
	return _flat(root, r, col, 28, bw, border)

func page(r: Rect2, col: Color, rim: Color) -> Panel:
	var p := _flat(root, r, INK, 54)
	_flat(p, Rect2(Vector2(7, 7), r.size - Vector2(14, 14)), rim.darkened(0.22), 48)
	_flat(p, Rect2(Vector2(7, 7), r.size - Vector2(14, 22)), rim, 48)
	var f := _flat(p, Rect2(Vector2(23, 23), r.size - Vector2(46, 54)), col, 34, 5, INK)
	f.material = ink(0.5)
	_flat(f, Rect2(Vector2(5, 5), Vector2(f.size.x - 10, f.size.y * 0.42)), Color(1, 1, 1, 0.07), 30)
	for k in 4:       # claw marks in the rim's corners
		var c := Vector2(30 if k % 2 == 0 else r.size.x - 30, 30 if k < 2 else r.size.y - 38)
		_flat(p, Rect2(c - Vector2(11, 11), Vector2(22, 22)), rim, 11, 5, INK)
	return p

## A raised, glossy block: buttons and picture frames.
func chunk(on: Control, r: Rect2, col: Color, behind := false) -> Panel:
	var rad := int(minf(30.0, r.size.y * 0.34))
	var lip := clampf(r.size.y * 0.11, 7.0, 13.0)
	var base := _flat(on, r, col.darkened(0.42), rad, 5)
	base.show_behind_parent = behind
	var f := _flat(base, Rect2(Vector2(5, 5), r.size - Vector2(10, 10 + lip)), col, rad - 5)
	f.material = ink(0.3)
	_flat(f, Rect2(6, 5, f.size.x - 12, f.size.y * 0.36), Color(1, 1, 1, 0.17), int(rad * 0.6))
	base.set_meta("face", f)
	base.set_meta("col", col)
	return base

## A page's title, in a jaw full of teeth.
func banner(s: String, r: Rect2, col := Color.TRANSPARENT) -> void:
	if col == Color.TRANSPARENT:
		col = LOOKS[look][3]
	var fs := mini(int(r.size.y * 0.62), 62)
	var w := heading().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	while w > r.size.x - 130.0 and fs > 20:
		fs -= 2
		w = heading().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var j := Jaw.new()
	j.col = col
	j.size = Vector2(maxf(w + 120.0, 380.0), r.size.y)
	j.position = Vector2(r.get_center().x - j.size.x * 0.5, r.position.y - 12.0)
	root.add_child(j)
	text(s, Rect2(j.position, Vector2(j.size.x, j.size.y - 22.0)), fs, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)

class Jaw extends Control:
	var col := Color.WHITE
	func _draw() -> void:
		var h := size.y - 22.0
		var n := int((size.x - 50.0) / 34.0)
		var step := (size.x - 50.0) / n
		for pass_ in 2:
			for i in n:
				var x := 25.0 + i * step
				var a := Vector2(x + 2, h - 10)
				var b := Vector2(x + step - 2, h - 10)
				var tip := Vector2(x + step * 0.5, h + 17)
				if pass_ == 0:
					draw_polyline(PackedVector2Array([a, tip, b]), VRPanel.INK, 11, true)
				else:
					draw_colored_polygon(PackedVector2Array([a, tip, b]), Color("fffbe8"))
		draw_style_box(VRPanel.box(VRPanel.INK, 30), Rect2(0, 0, size.x, h))
		draw_style_box(VRPanel.box(col.darkened(0.35), 25), Rect2(6, 6, size.x - 12, h - 12))
		draw_style_box(VRPanel.box(col, 25), Rect2(6, 6, size.x - 12, h - 20))
		draw_style_box(VRPanel.box(Color(1, 1, 1, 0.2), 14), Rect2(18, 11, size.x - 36, h * 0.24))

## Sunbeams behind a winner.
func rays(r: Rect2, col: Color) -> void:
	var y := Rays.new()
	y.position = r.position
	y.size = r.size
	y.col = col
	y.clip_contents = true
	root.add_child(y)

class Rays extends Control:
	var col := Color.WHITE
	func _draw() -> void:
		var c := size * Vector2(0.5, 0.42)
		for i in 14:
			var a := i * TAU / 14.0
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 900.0, c + Vector2.from_angle(a + TAU / 28.0) * 900.0]), col)

## The red spot that says there's something new here.
func bubble(at: Vector2, s := "!") -> void:
	_flat(root, Rect2(at - Vector2(27, 27), Vector2(54, 54)), Color("ff3b30"), 27, 5, Color.WHITE)
	text(s, Rect2(at - Vector2(27, 29), Vector2(54, 54)), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true).add_theme_constant_override("outline_size", 0)

func text(s: String, r: Rect2, fs: int, col := Color.WHITE, al := HORIZONTAL_ALIGNMENT_CENTER, big := false) -> Label:
	var l := Label.new()
	l.text = s
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = al
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if not big else TextServer.AUTOWRAP_OFF
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 9)
	if big:
		while fs > 14 and heading().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 8.0 - fs * 0.3:
			fs -= 1
		l.add_theme_font_size_override("font_size", fs)
		l.add_theme_constant_override("outline_size", clampi(int(fs * 0.3), 9, 24))
		l.add_theme_color_override("font_shadow_color", INK)
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", clampi(int(fs * 0.07), 2, 8))
		l.add_theme_constant_override("shadow_outline_size", clampi(int(fs * 0.3), 9, 24))
		l.add_theme_font_override("font", heading())
	root.add_child(l)
	l.size = r.size       # again, now that it wraps
	return l

static var fonts := {}
static func heading(k := 0.0) -> Font:
	if not fonts.has(k):
		fonts[k] = Geo.heading() if k == 0.0 else Geo.heading(k)
	return fonts[k]

const ICONS := {"school": "medal", "school_play": "play", "school_skip": "explore", "set_sound": "call", "host": "host", "online_host": "lock", "join": "join", "friends": "join", "runs": "seek", "open_host": "host", "open_more": "play", "tour": "explore", "recentre": "refresh", "auto": "play", "voice_ask": "voice", "voice_sure": "check", "voice_on": "voice", "voice_off": "voice", "voice_back": "back", "mic": "voice", "solo": "solo", "trials": "trials", "quests": "quests", "quests_no": "back", "road": "road", "prize_ok": "play", "goals_ok": "play", "first_play": "play", "trial_list": "trials", "online": "online", "skins": "skins",
	"rules": "rules", "options": "options", "settings": "options", "quit": "leave", "leave": "leave", "home": "back", "trial_home": "back", "skins_no": "back", "maps_no": "back", "cancel": "back", "box_no": "back",
	"start": "play", "start_solo": "play", "close": "play", "trial_go": "play", "again": "refresh", "trial_again": "refresh", "solo_hide": "hide", "solo_seek": "seek", "maps": "maps", "explore": "explore",
	"code": "code", "online_code": "code", "refresh": "refresh", "cpu": "cpu", "voice": "voice", "name": "name", "game": "game", "race_dino": "solo",
	"surprise": "surprise", "box": "box", "box_open": "box", "box_try": "skins", "box_done": "check", "inside": "seek", "name_done": "check", "code_go": "join", "let_go": "join"}
const BACKS := ["BACK", "HOME", "CANCEL", "LATER"]

## tall: the picture goes on top and the words underneath.
func button(id: String, s: String, r: Rect2, main_one := false, fs := 42, tall := false) -> Button:
	var b := Button.new()
	b.set_meta("id", id)
	b.text = s
	b.position = r.position
	b.size = r.size
	b.pivot_offset = r.size * 0.5
	var c: Color = LOOKS[look][3 if main_one else 2]
	b.set_meta("face", chunk(b, Rect2(Vector2.ZERO, r.size), c, true).get_meta("face"))
	b.set_meta("col", c)
	var icon: String = ICONS.get(id, "")
	if s in BACKS:
		icon = "back"
	elif icon == "back":      # DONE and GOT IT
		icon = "check"
	var pad := StyleBoxEmpty.new()
	pad.content_margin_bottom = 12
	var room := r.size.x - 26.0
	if icon != "" and s != "":
		var k := minf(r.size.y - 26.0, 96.0) if not tall else r.size.y - 78.0
		var t := Vector2((r.size.x - k) * 0.5, 10.0) if tall else Vector2(16, (r.size.y - 10.0 - k) * 0.5)
		if not tall:
			room -= k + 8.0
			pad.content_margin_left = k + 14.0
		else:
			pad.content_margin_top = k + 6.0
		picture("res://assets/ui_%s.svg" % icon, Rect2(t, Vector2(k, k)), b)
	while fs > 16 and heading().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 1
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_font_override("font", heading())
	b.add_theme_color_override("font_outline_color", INK)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, Color.WHITE)
	b.add_theme_constant_override("outline_size", clampi(int(fs * 0.3), 8, 18))
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, pad)
	root.add_child(b)
	return b

## A quick grow when the menu comes round to you.
func pop() -> void:
	scale = Vector3.ONE * 0.93
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ---------------------------------------------------------------- moving parts

var moving := []               # [control, resting height, how solid, delay]
var filling := []
var bars := []                 # [bar, its full width], noted down as they're drawn
var came := 99.0
var idle := 0.0
var poked: Button              # the button that was just pressed
var over: Control              # the tour, on top of the page
var pressable := []            # what can still be pressed under it

## A new page's pieces slide up into place from the top down, and its bars fill.
func arrive() -> void:
	came = 0.0
	idle = 0.0
	poked = null
	moving = []
	for c in root.get_children():
		if c is Control and not (c.size.x > 900.0 and c.size.y > 500.0):
			moving.append([c, c.position.y, c.modulate.a, clampf(c.position.y / 1000.0, 0.0, 1.0) * 0.14])
	filling = bars.duplicate()
	tick(0.0)

## Jumps to the end: tests and pictures don't wait.
func settle() -> void:
	came = 99.0
	tick(0.0)

func settled() -> bool:
	return moving.is_empty() and filling.is_empty()

## The same page again: only the button you pressed gives a bounce.
func bounce(id: String) -> void:
	for b in root.find_children("*", "Button", true, false):
		if b.get_meta("id") == id:
			poked = b
			came = 0.0

func tick(d: float) -> void:
	came += d
	idle += d
	if not settled():
		for k in moving:
			if is_instance_valid(k[0]):
				var e := 1.0 - pow(1.0 - clampf((came - k[3]) / 0.2, 0.0, 1.0), 3.0)
				k[0].position.y = k[1] + 36.0 * (1.0 - e)
				k[0].modulate.a = k[2] * e
		for b in filling:
			if is_instance_valid(b[0]):
				b[0].size.x = lerpf(minf(b[0].size.y, b[1]), b[1], 1.0 - pow(1.0 - clampf((came - 0.15) / 0.45, 0.0, 1.0), 3.0))
		if came > 0.35:
			moving = []
		if came > 0.62:
			filling = []
		redraw()
	elif is_instance_valid(poked):
		var k := clampf(came / 0.3, 0.0, 1.0)
		poked.scale = Vector2.ONE * ((1.045 if lit == poked else 1.0) - 0.1 * exp(-5.0 * k) * cos(k * 9.0) * (1.0 - k))
		if k >= 1.0:
			poked = null
		redraw()

## Every few seconds the big button asks to be pressed.
func beckon(id: String) -> void:
	var k := fmod(idle, 4.0) - 3.4
	if k <= 0.0 or over:
		return
	for b in root.find_children("*", "Button", true, false):
		if b.get_meta("id") == id and b != lit:
			b.scale = Vector2.ONE * (1.0 + 0.045 * sin(k / 0.6 * PI))
			redraw()

func lay_over(live: Array) -> void:
	over = Control.new()
	over.size = root.size
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(over)
	pressable = live
	highlight(null)

func lift_over() -> void:
	if over:
		root.remove_child(over)
		over.queue_free()
		over = null
		redraw()

var lit: Button
var lit_id := ""
## True when you've just pointed at something new.
func highlight(b: Button) -> bool:
	if is_instance_valid(lit) and lit == b:
		return false
	var id: String = b.get_meta("id") if b else ""
	var new := id != lit_id
	lit_id = id
	if is_instance_valid(lit):
		_glow(lit, false)
	lit = b
	if b:
		_glow(b, true)
	redraw()
	return b != null and new

## The button you're pointing at swells, brightens and gets a white edge.
func _glow(b: Button, on: bool) -> void:
	b.scale = Vector2.ONE * (1.045 if on else 1.0)
	b.z_index = 0
	var c: Color = b.get_meta("col")
	var f: Panel = b.get_meta("face")
	var s: StyleBoxFlat = f.get_theme_stylebox("panel")
	s.bg_color = c.lightened(0.24) if on else c
	s.border_color = Color.WHITE
	s.set_border_width_all(5 if on else 0)

func picture(path: String, r: Rect2, on: Control = null, tint := Color.WHITE) -> void:
	if not ResourceLoader.exists(path):
		return
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = r.position
	t.size = r.size
	t.modulate = tint
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(on if on else root).add_child(t)

## A photo with rounded corners and a dark rim, filling its frame.
func photo(path: String, r: Rect2) -> void:
	var f := _flat(root, r, INK, 18)
	f.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(t)
	_flat(root, r, Color.TRANSPARENT, 18, 5)
