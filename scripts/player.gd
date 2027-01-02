class_name Player
extends XROrigin3D
## You. Reads the headset and controllers (or keyboard and mouse) and drives your Dino.

signal menu_pressed
signal clicked(from: Vector3, dir: Vector3)
signal cycle(step: int)
signal roared
signal faced                  # asked to face forward again
signal go_on                  # A or Space while a menu is open

var dino: Dino
var vr := false
var autoplay := false
var can_move := true
var cam: XRCamera3D
var hands: Array[XRController3D] = []
var claws: Array[MeshInstance3D] = []
var lasers: Array[MeshInstance3D] = []
var watch: Label3D
var message: Label3D
var hud: VRPanel
var picker: VRPanel
var picker_t := 0.0
var toast: VRPanel
var toast_t := 0.0
var chips: VRPanel           # who is talking
var blind := false
var dark := 0.0
var vignette: ShaderMaterial
var base_height := 1.6
var calibrated := 0.0
var msg_t := 0.0
var special := false         # trigger or right mouse button held for a special move
var hum := 0.0
var was_winded := false
var turn_ready := true
var prev_local := [Vector3.ZERO, Vector3.ZERO]
var hand_vel := [Vector3.ZERO, Vector3.ZERO]
var swing := 0.0
var built_for := -1
var built_skin := 0
var claw_pos := [Vector3.ZERO, Vector3.ZERO]
var pitch := 0.0
var lunge := 0.0
var step_acc := 0.0
var menu_open := false
var vig := 0.0
var testing := false          # leave the mouse alone while a test drives the game
var mouse_free := true
var ring: SoundRing
var eye_h := 1.6             # smoothed, so changing dino or climbing steps doesn't jolt your view
var foot_y := 0.0
var laser_len := 2.0

func _ready() -> void:
	cam = XRCamera3D.new()
	cam.near = 0.05
	cam.far = 300.0
	cam.position.y = 1.6
	add_child(cam)
	for i in 2:
		var h := XRController3D.new()
		h.tracker = &"left_hand" if i == 0 else &"right_hand"
		h.pose = &"aim"
		add_child(h)
		h.button_pressed.connect(_button.bind(i))
		hands.append(h)
		var c := MeshInstance3D.new()
		c.top_level = true
		add_child(c)
		claws.append(c)
		var l := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.006, 0.006, 1.0)
		l.mesh = bm
		l.material_override = Geo.glow(Color("8fe8ff"))
		l.top_level = true
		l.visible = false
		add_child(l)
		lasers.append(l)
	watch = Label3D.new()
	watch.pixel_size = 0.0007
	watch.font_size = 48
	watch.outline_size = 14
	watch.font = Geo.heading(0.4)
	watch.top_level = true
	add_child(watch)
	message = Label3D.new()
	message.pixel_size = 0.0022
	message.font_size = 96
	message.font = Geo.heading()
	message.outline_size = 26
	message.position = Vector3(0, 0.22, -2.0)
	message.no_depth_test = true
	message.render_priority = 20
	message.outline_render_priority = 19
	cam.add_child(message)
	hud = VRPanel.new(Vector2i(800, 190), 0.95, true)
	hud.position = Vector3(0, 0.6, -2.0)
	hud.rotation.x = 0.2
	hud.visible = false
	cam.add_child(hud)
	ring = SoundRing.new()
	ring.position = Vector3(0, 0, -2.05)
	ring.visible = false
	cam.add_child(ring)
	chips = VRPanel.new(Vector2i(440, 420), 0.62, true)
	chips.position = Vector3(-0.98, 0.05, -2.0)
	chips.visible = false
	cam.add_child(chips)
	picker = VRPanel.new(Vector2i(1200, 500), 1.45, true)
	picker.position = Vector3(0, -0.46, -1.7)
	picker.rotation.x = -0.25
	picker.visible = false
	cam.add_child(picker)
	toast = VRPanel.new(Vector2i(560, 190), 0.8, true)
	toast.position = Vector3(1.02, 0.12, -2.0)
	toast.visible = false
	cam.add_child(toast)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(4, 4)
	q.mesh = qm
	q.position.z = -0.5
	var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode unshaded, depth_test_disabled, blend_mix, cull_disabled; uniform float amount = 0.0; uniform float dark = 0.0; void fragment(){ float r = length(UV-0.5)*4.0; ALBEDO = vec3(0.01,0.03,0.02); ALPHA = max(smoothstep(0.34,0.72,r)*amount, dark); }"
	vignette = ShaderMaterial.new()
	vignette.shader = sh
	vignette.render_priority = 10
	q.material_override = vignette
	cam.add_child(q)

## A finished quest, off to the side so it never covers the game.
func cheer(sp: int, what: String, prize: Array) -> void:
	Screens.toast(toast, sp, what, prize)
	toast_t = 4.0

func say(text: String, col := Color.WHITE, secs := 2.0) -> void:
	message.text = text
	message.modulate = col
	msg_t = secs

var is_away := false
## The headset's own menu is in front: hide claws and stop listening to the controllers, as Meta's rules ask.
func away(on: bool) -> void:
	is_away = on
	special = false

## The controller you run with (0) or turn with (1).
func stick(i: int) -> XRController3D:
	return hands[1 - i if Prefs.lefty else i]

func buzz(amp := 0.6, dur := 0.15) -> void:
	if not Prefs.rumble:
		return
	for h in hands:
		h.trigger_haptic_pulse("haptic", 0.0, amp, dur, 0.0)

func look() -> Vector3:
	return -cam.global_basis.z

## Bigger screens and a wider view when you play on a monitor.
func setup_desktop() -> void:
	cam.fov = 80.0
	hud.scale = Vector3.ONE * 1.5
	hud.position = Vector3(0, 1.22, -2.0)
	ring.scale = Vector3.ONE * 1.25
	hud.rotation.x = 0.0
	chips.scale = Vector3.ONE * 1.4
	chips.position = Vector3(-2.35, 0.3, -2.0)
	toast.scale = Vector3.ONE * 1.4
	toast.position = Vector3(2.25, 0.5, -2.0)
	picker.scale = Vector3.ONE * 1.4
	picker.position = Vector3(0, -0.96, -1.7)
	picker.rotation.x = 0.0

func _button(b: String, i: int) -> void:
	if is_away:
		return
	match b:
		"trigger_click":
			if menu_open:
				clicked.emit(hands[i].global_position, -hands[i].global_basis.z)
			elif dino:
				special = true
				_ability(i)
		"by_button": cycle.emit(1 if i == 1 else -1)
		"ax_button":
			if i == 0:
				roared.emit()
			elif menu_open:
				go_on.emit()
			elif dino and not menu_open and can_move:
				dino.aim = look()
				dino.jump()
		"menu_button": menu_pressed.emit()

var press_t := 0.0
## Holding a stick in for half a second does the same as the Meta button.
func _sticks_in(delta: float) -> void:
	if vr and not is_away and (hands[0].is_button_pressed("primary_click") or hands[1].is_button_pressed("primary_click")):
		if press_t >= 0.0:
			press_t += delta
			if press_t > 0.5:
				press_t = -1.0
				buzz(0.4, 0.1)
				faced.emit()
	else:
		press_t = 0.0

func calibrate() -> void:
	if vr:
		base_height = clampf(cam.position.y, 0.6, 2.2)

## Raptors sprint and T-Rexes wind up for as long as you hold the button.
func _hold_special(delta: float) -> void:
	if vr:
		special = special and (hands[0].is_button_pressed("trigger_click") or hands[1].is_button_pressed("trigger_click"))
	else:
		special = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) if not testing else special
	dino.hold = special and can_move and not menu_open
	hum -= delta
	if dino.power > 0.0 and hum <= 0.0:       # feel it build, then a firm buzz at full power
		hum = 0.1
		buzz(0.75 if dino.power >= 1.0 else 0.1 + 0.3 * dino.power, 0.06)
	if dino.winded and not was_winded:
		say("OUT OF BREATH", Color("ffb03a"), 1.0)
		buzz(0.5, 0.2)
	was_winded = dino.winded

func _ability(i: int) -> void:
	if not can_move or autoplay:
		return
	dino.aim = look()
	if dino.use_ability() and Prefs.rumble:
		hands[i].trigger_haptic_pulse("haptic", 0.0, 0.7, 0.12, 0.0)

func _unhandled_input(e: InputEvent) -> void:
	if vr:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= e.relative.x * 0.003 * Prefs.mouse
		pitch = clampf(pitch - e.relative.y * 0.003 * Prefs.mouse, -1.3, 1.3)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if menu_open:
			clicked.emit(cam.project_ray_origin(e.position), cam.project_ray_normal(e.position))
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			swipe()
	elif e is InputEventMouseButton and e.pressed and not menu_open and e.button_index == MOUSE_BUTTON_RIGHT:
		_ability(1)
	elif e is InputEventMouseButton and e.pressed and not menu_open and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		cycle.emit(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_SPACE:
				if menu_open:
					go_on.emit()
				elif dino and can_move:
					dino.aim = look()
					dino.jump()
			KEY_E: cycle.emit(1)
			KEY_Q: cycle.emit(-1)
			KEY_R: roared.emit()
			KEY_1, KEY_2, KEY_3, KEY_4:
				if dino and dino.species != e.physical_keycode - KEY_1:
					cycle.emit(e.physical_keycode - KEY_1 - dino.species)
			KEY_F11: full_screen(DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN)
			KEY_ESCAPE: menu_pressed.emit()

## Mouse players click to swipe their claws; a swipe is what tags.
func swipe() -> void:
	if lunge <= 0.0:
		lunge = 0.35

func full_screen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)

func _process(delta: float) -> void:
	if dino == null or dino.species < 0:
		return
	msg_t -= delta
	picker_t -= delta
	toast_t -= delta
	toast.visible = toast_t > 0.0 and not menu_open
	picker.visible = picker_t > 0.0 and not menu_open
	dark = move_toward(dark, 0.985 if blind else 0.0, delta * 2.0)
	vignette.set_shader_parameter("dark", dark)
	message.visible = msg_t > 0.0
	lunge = maxf(0.0, lunge - delta)
	if vr and calibrated < 1.0 and cam.position.y > 0.3:
		calibrated += delta
		calibrate()
	if not vr:
		if not testing and mouse_free != menu_open:      # pointer in menus, mouse-look in play
			mouse_free = menu_open
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu_open else Input.MOUSE_MODE_CAPTURED
		if dino.flyer() and not autoplay and not menu_open and Input.is_physical_key_pressed(KEY_SPACE):
			_ability(1)      # hold to keep flapping
		cam.position = Vector3(0, base_height, 0)
		cam.rotation = Vector3(pitch, 0, 0)
		cam.fov = lerpf(cam.fov, 80.0 + 8.0 * smoothstep(6.8, 9.0, dino.seen_speed), 1.0 - exp(-6.0 * delta))      # a rush of speed
		if autoplay:
			rotation.y = dino.yaw
	if built_for != dino.species or built_skin != dino.skins[dino.species]:
		_build_hands()
	if vr and not autoplay:
		var off := cam.global_position - dino.global_position
		off.y = 0
		if off.length() < 1.5 and off.length() > 0.0005:
			dino.move_and_collide(off)
	_turn(delta)
	_sticks_in(delta)
	if not autoplay:
		dino.wish = _wish(delta) if can_move and not is_away else Vector3.ZERO
		dino.aim = look()
		dino.yaw = atan2(cam.global_basis.z.x, cam.global_basis.z.z)
		_hold_special(delta)
		if vr:
			_flap_check()
		dino.simulate(delta)
	_place(delta)
	_hands(delta)
	_comfort(delta)

func _wish(delta: float) -> Vector3:
	var s := Vector2.ZERO
	if vr:
		s = stick(0).get_vector2("primary")
		var push := clampf((s.length() - 0.12) / 0.83, 0.0, 1.0)      # a gentle push is a quiet walk
		s = s.normalized() * push
	else:
		s = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
		s = s.limit_length(1.0) * (0.36 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
		if menu_open:
			s = Vector2.ZERO
	var f := look()
	f.y = 0
	f = f.normalized()
	var r := f.cross(Vector3.UP)
	var w := (f * s.y + r * s.x).limit_length(1.0)
	if vr:   # hold both grips and pump your arms to run
		var pump := 0.0
		if hands[0].is_button_pressed("grip_click") and hands[1].is_button_pressed("grip_click") and dino.species != Species.PTERA:
			pump = clampf(((hand_vel[0] as Vector3).length() + (hand_vel[1] as Vector3).length()) * 0.5 / 1.7, 0.0, 1.0)
		swing = lerpf(swing, pump, 1.0 - exp(-(9.0 if pump > swing else 2.5) * delta))
		if swing > 0.12:
			w = (w + f * swing).limit_length(1.0)
	return w

var ready_buzz := false
func _flap_check() -> void:
	# both hands up on the ground: ready to fly
	var up := dino.flyer() and not dino.air and minf(hands[0].position.y, hands[1].position.y) > cam.position.y - 0.05
	if up and not ready_buzz and not menu_open:
		buzz(0.3, 0.06)
		say("NOW FLAP DOWN!", Color("58c7ff"), 1.0)
	ready_buzz = up
	var a: float = (hand_vel[0] as Vector3).y
	var b: float = (hand_vel[1] as Vector3).y
	if can_move and dino.species == Species.PTERA and a < -1.2 and b < -1.2:
		if dino.flap(clampf((-a - b) / 4.0, 0.6, 1.2)):
			buzz(0.35, 0.08)

func _turn(delta: float) -> void:
	if not vr or autoplay:
		return
	var x := stick(1).get_vector2("primary").x
	if Prefs.smooth_turn:
		if absf(x) > 0.2:
			var c := cam.global_position
			rotate_y(-x * 2.0 * delta)
			global_position += c - cam.global_position
		return
	if absf(x) < 0.4:
		turn_ready = true
	elif absf(x) > 0.7 and turn_ready:
		turn_ready = false
		var at := cam.global_position
		rotate_y(-signf(x) * deg_to_rad(30))
		global_position += at - cam.global_position

func _place(delta: float) -> void:
	eye_h = lerpf(eye_h, float(dino.info().eye), 1.0 - exp(-9.0 * delta))
	var y := dino.global_position.y
	foot_y = y if absf(y - foot_y) > 1.0 else lerpf(foot_y, y, 1.0 - exp(-(45.0 if dino.air else 20.0) * delta))
	var c := cam.global_position - global_position
	global_position = Vector3(dino.global_position.x - c.x,
		foot_y + eye_h - base_height - (0.0 if vr else dino.model.crouch * 0.16), dino.global_position.z - c.z)

func _build_hands() -> void:
	built_for = dino.species
	built_skin = dino.skins[dino.species]
	var flyer := dino.flyer()
	for i in 2:
		claws[i].visible = not flyer
		if not flyer:
			var f := "res://assets/%s_fp" % Species.of(dino.species).file
			claws[i].mesh = load(f + ".res")
			claws[i].material_override = Geo.hide(f)
			Skins.put(claws[i].material_override, built_skin, Skins.TILE_FP[dino.species])

func show_picker() -> void:
	Screens.picker(picker, dino.species, dino.color if dino.in_round else Color("ffb03a"))
	picker_t = 3.5

func _hands(delta: float) -> void:
	var eye := cam.global_position
	var arm: float = dino.info().arm
	var inv := Transform3D(Basis(Vector3.UP, dino.yaw), dino.global_position).affine_inverse()
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var raw: Vector3
		var bs: Basis
		if vr:
			raw = hands[i].global_position
			bs = hands[i].global_basis
			var lp := hands[i].position - cam.position
			if delta > 0.0:
				hand_vel[i] = (hand_vel[i] as Vector3).lerp((lp - prev_local[i]) / delta, 0.35)
			prev_local[i] = lp
		else:
			bs = cam.global_basis
			var t := Time.get_ticks_msec() * 0.001
			var out := sin(clampf(lunge / 0.35, 0, 1) * PI) * 0.45
			var flap := sin(t * 11.0) * 0.4 if dino.air else 0.0
			raw = eye + bs * (Vector3(0.36 * side, -0.27, -0.55 - out) if dino.species != Species.PTERA else Vector3(0.62 * side, -0.12 + flap, -0.42))
		claw_pos[i] = eye + (raw - eye) * arm
		claws[i].visible = not dino.flyer() and (vr or not menu_open) and not is_away
		claws[i].global_transform = Transform3D(bs.orthonormalized().scaled_local(Vector3(side, 1, 1)), claw_pos[i])
		if claws[i].material_override:
			var tc := (Species.RED_SKIN if dino.seeker else Species.GREEN_SKIN).srgb_to_linear()
			claws[i].material_override.set_shader_parameter("team", Vector3(tc.r, tc.g, tc.b))
			claws[i].material_override.set_shader_parameter("tint", Species.TINT[dino.species] if dino.in_round else 0.0)
		lasers[i].visible = menu_open and vr and not is_away
		if lasers[i].visible:
			var d := -hands[i].global_basis.z
			lasers[i].global_transform = Transform3D(hands[i].global_basis.orthonormalized(), hands[i].global_position + d * laser_len * 0.5).scaled_local(Vector3(1, 1, laser_len))
	if vr:
		dino.lh = inv * (claw_pos[0] as Vector3)
		dino.rh = inv * (claw_pos[1] as Vector3)
	elif dino.flyer() and not autoplay:
		var f := sin(Time.get_ticks_msec() * 0.011) * 0.5 if dino.air else 0.0
		dino.lh = Vector3(-1.1, 1.2 + f, -0.75)
		dino.rh = Vector3(1.1, 1.2 + f, -0.75)
	else:
		dino.lh = Vector3.INF
		dino.rh = Vector3.INF
	dino.head_rot = Basis(Vector3.UP, dino.yaw).inverse() * cam.global_basis.orthonormalized()
	watch.visible = vr
	if vr:
		watch.global_transform = Transform3D(hands[0].global_basis.orthonormalized() * Basis(Vector3.RIGHT, -0.9), hands[0].global_position + hands[0].global_basis.y * 0.09)

func _comfort(delta: float) -> void:
	var sp := Vector2(dino.velocity.x, dino.velocity.z).length()
	var goal := clampf(sp / 9.0, 0.0, 0.85) if vr and Prefs.comfort else 0.0
	vig = lerpf(vig, goal, 1.0 - exp(-7.0 * delta))
	vignette.set_shader_parameter("amount", vig)
