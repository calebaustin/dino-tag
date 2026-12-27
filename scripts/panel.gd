class_name VRPanel
extends Node3D
## A flat screen floating in the world, showing normal 2D controls. You click it with a claw laser or the mouse.
## Menu themes: [page, edge, button, main button, titles, soft words, how strongly the pattern shows]
const LOOKS := [[Color(0.055, 0.09, 0.07, 0.94), Color("8fd13f"), Color("294335"), Color("d9731c"), Color("a6e04a"), Color("cfdccf"), 0.0],
	[Color("241a06"), Color("ffd45a"), Color("5c4412"), Color("b87a0c"), Color("ffdf80"), Color("f2e6c4"), 0.55],
	[Color("16220f"), Color("b8d46a"), Color("3a5426"), Color("b8541a"), Color("cdee7a"), Color("dfe8cc"), 0.6],
	[Color("180705"), Color("ff6a1c"), Color("4c1a10"), Color("d8480a"), Color("ffb03a"), Color("f6dcc8"), 0.6],
	[Color("0a1c2e"), Color("a8e8ff"), Color("1c4866"), Color("1f86c8"), Color("c4f2ff"), Color("dcedf6"), 0.55],
	[Color("2a2218"), Color("e6d4a8"), Color("56462e"), Color("9a6630"), Color("f4e6c2"), Color("e6dcc6"), 0.6],
	[Color("0a0618"), Color("ff3ad0"), Color("2c1660"), Color("b8178f"), Color("40f0ff"), Color("dcd2f6"), 0.5],
	[Color("142c66"), Color("ffe23a"), Color("2458b8"), Color("e0342a"), Color("ffe23a"), Color("e8f0ff"), 0.6],
	[Color("36200f"), Color("e0904a"), Color("66391e"), Color("ac4418"), Color("ffc27a"), Color("f2dcc6"), 0.75]]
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

func card(r: Rect2, col := Color.TRANSPARENT, border := Color.TRANSPARENT, bw := 5) -> Panel:
	var p := Panel.new()
	if col == Color.TRANSPARENT and border == Color.TRANSPARENT:       # a page
		col = LOOKS[look][0]
		border = LOOKS[look][1]
		p.material = ink(0.62)
	p.position = r.position
	p.size = r.size
	p.add_theme_stylebox_override("panel", box(col, 34, bw, border))
	root.add_child(p)
	return p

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
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.03))
	l.add_theme_constant_override("outline_size", 8)
	if big:
		l.add_theme_font_override("font", Geo.heading())
	root.add_child(l)
	l.size = r.size       # again, now that it wraps
	return l

func button(id: String, s: String, r: Rect2, main_one := false, fs := 42) -> Button:
	var b := Button.new()
	b.set_meta("id", id)
	b.text = s
	b.position = r.position
	b.size = r.size
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_font_override("font", Geo.heading(0.5))
	var c: Color = LOOKS[look][3 if main_one else 2]
	b.material = ink(0.32)
	b.add_theme_stylebox_override("normal", box(c, 22, 3, c.lightened(0.18)))
	b.add_theme_stylebox_override("hover", box(c.lightened(0.16), 22, 6, (LOOKS[look][1] as Color).lightened(0.45)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	root.add_child(b)
	return b

## A quick grow when a new page opens.
func pop() -> void:
	scale = Vector3.ONE * 0.93
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

var lit: Button
func highlight(b: Button) -> bool:
	if is_instance_valid(lit) and lit == b:
		return false
	if is_instance_valid(lit):
		lit.remove_theme_stylebox_override("normal")
		lit.add_theme_stylebox_override("normal", lit.get_meta("was"))
	lit = b
	if b:
		b.set_meta("was", b.get_theme_stylebox("normal"))
		b.add_theme_stylebox_override("normal", b.get_theme_stylebox("hover"))
	redraw()
	return b != null

func picture(path: String, r: Rect2) -> void:
	if not ResourceLoader.exists(path):
		return
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = r.position
	t.size = r.size
	root.add_child(t)
