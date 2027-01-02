class_name School
extends Node
## Dino School: a few short lessons you do rather than read. Runs alone in the jungle, and main feeds it nothing but time.
signal finished

const XP := 100           # the first time only
const TICKETS := 90       # with the 10 from that XP, a first Dino Box
## [what counts, how much, which dino, title, in a headset, with a keyboard]
const LESSONS := [
	["move", 8.0, 0, "RUN!", "Push the %s stick to run", "W A S D to run, mouse to look"],
	["jump", 1.0, 0, "JUMP!", "Press A to jump", "Press Space to jump"],
	["roar", 1.0, 0, "ROAR!", "Press X to roar", "Press R to roar"],
	["sneak", 3.0, 0, "SNEAK...", "Push the %s stick gently", "Hold Shift while you walk"],
	["sprint", 10.0, 0, "SPRINT!", "Hold the trigger while you run", "Hold right click while you run"],
	["swap", 1.0, 0, "CHANGE DINO!", "Press B for the next dino", "Press E for the next dino"],
	["charge", 1.0, 1, "CHARGE!", "Trigger: run until you crash", "Right click: run until you crash"],
	["lunge", 1.0, 3, "LUNGE!", "Hold the trigger, then let go", "Hold right click, then let go"],
	["fly", 4.0, 2, "FLY!", "Lift both arms, then keep flapping", "Hold Space to go up, W to go forward"],
	["hide", 2.0, 0, "HIDE!", "Stay still in the leaves", "Stay still in the leaves"],
	["tag", 1.0, 0, "TAG!", "Swipe SPIKE with your claws", "Get close and left click"]]
const DUMMY := -1

var main: Node
var step := -1
var got := 0.0
var rest := 0.0           # a breath between lessons
var was := Vector3.INF
var clear := []           # an open place with sky above, and which way has the most room
var big := Vector3.ONE

func begin(m: Node) -> void:
	main = m
	big = main.player.hud.scale
	main.player.hud.scale = big * 1.35       # easier to read while you learn
	clear = _clearing()
	main.player.roared.connect(did.bind("roar"))
	main.player.dino.ability_used.connect(did)
	_next()

func _exit_tree() -> void:
	if main:
		main.player.hud.scale = big

## Looks for somewhere with room to run, charge and take off.
func _clearing() -> Array:
	var land: Land = main.land
	var best := []
	var most := -1.0
	for x in range(-14, 15, 2):
		for z in range(-14, 15, 2):
			var c := Vector2i(x, z)
			if not land.nav.is_in_boundsv(c) or land.nav.is_point_solid(c) or land.covered(Vector3(x, 0, z)):
				continue
			var at := Vector3(x, land.ground(x, z), z)
			if land.deck(at) >= 0 or not land.sees(at + Vector3.UP, at + Vector3.UP * 7.0):
				continue
			for k in 8:
				var way := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 8.0)
				var far := 0.0
				while far < 14.0:
					var q := at + way * (far + 1.0)
					if Vector2(q.x, q.z).length() > 16.0 or land.covered(q) or not land.sees(at + Vector3.UP, at + Vector3.UP + way * (far + 1.0)) or not land.sees(at + Vector3.UP * 3.5, at + Vector3.UP * 3.5 + way * (far + 1.0)):
						break
					far += 1.0
				if far > most:
					most = far
					best = [at, way, far]
	return best

## A charge can end anywhere, so the big moves each start from the clearing.
func _go_back(d: Dino) -> void:
	if clear.is_empty():
		return
	d.velocity = Vector3.ZERO
	d.global_position = clear[0] + Vector3.UP * 0.2
	var p: Player = main.player
	var yaw := atan2(p.cam.global_basis.z.x, p.cam.global_basis.z.z) if p.vr else p.rotation.y
	p.rotate_y(atan2(-clear[1].x, -clear[1].z) - yaw)
	p.pitch = 0.0

func now() -> String:
	return LESSONS[step][0] if step < LESSONS.size() else ""

func did(what: String) -> void:
	if rest <= 0.0 and (what == now() or now() == "swap" and what.begins_with("swap")):
		_add(1.0)

func skip() -> void:
	_next()

func _add(n: float) -> void:
	got += n
	if got < LESSONS[step][1] - 0.01:
		return
	got = LESSONS[step][1]
	rest = 1.3
	main.sfx.ui("ring", 0.9 + 0.04 * step)
	main.player.buzz(0.6, 0.15)
	main.player.say(["GREAT!", "NICE!", "YES!"][step % 3], Species.GREEN, 1.1)

func _next() -> void:
	step += 1
	got = 0.0
	rest = 0.0
	was = Vector3.INF
	if step >= LESSONS.size():
		finished.emit()
		return
	var d: Dino = main.player.dino
	d.set_species(LESSONS[step][2])
	d.halt()
	d.cooldown = 0.0
	d.stamina = 1.0
	if now() in ["move", "charge", "lunge", "fly", "tag"]:
		_go_back(d)
	if now() == "tag":
		_bring_dummy(d)

## A dino that stands still to be tagged, a few steps ahead.
func _bring_dummy(d: Dino) -> void:
	if main.roster.has(DUMMY):
		return
	main._add(DUMMY, "SPIKE")
	var f: Vector3 = clear[1] if not clear.is_empty() else main.player.look()
	var to := Vector2(d.global_position.x + f.x * 5.0, d.global_position.z + f.z * 5.0)
	var at: Vector2i = main.land.open_near(to.limit_length(15.0))
	main.roster[DUMMY].x = float(at.x)
	main.roster[DUMMY].z = float(at.y)
	main._sync_dinos()
	var s: Dino = main.dinos[DUMMY]
	s.global_position.y = main.land.ground(at.x, at.y)
	for c in s.get_children():
		if c is Bot:
			c.queue_free()

## The nearest leaves to hide in.
func _leaves(p: Vector3) -> Vector3:
	var best := Vector3.INF
	for h in main.land.hides:
		var at := Vector3(h.x, main.land.ground(h.x, h.y) + 1.0, h.y)
		if at.distance_to(p) < best.distance_to(p):
			best = at
	return best

func _process(delta: float) -> void:
	if main == null or step >= LESSONS.size():
		return
	var d: Dino = main.player.dino
	var arrow: Pointer = main.pointer
	arrow.visible = false
	if d == null or main.page != "" or main.away:
		was = Vector3.INF
		return
	if rest > 0.0:
		rest -= delta
		if rest <= 0.0:
			_next()
			return
	else:
		_watch(d, delta)
		if now() == "hide":
			var to := _leaves(d.global_position)
			arrow.visible = to.is_finite() and not main.land.covered(d.global_position)
			if arrow.visible:
				arrow.aim(to)
		elif now() == "tag" and main.dinos.has(DUMMY):
			arrow.visible = true
			arrow.aim(main.dinos[DUMMY].body_mid())
	var l: Array = LESSONS[step]
	var part := clampf(got / float(l[1]), 0.0, 1.0)
	var key := "school %d %d" % [step, int(part * 20)]
	if main.hud_key != key:
		main.hud_key = key
		var how: String = l[4] if main.player.vr else l[5]
		Screens.lesson(main.player.hud, step + 1, LESSONS.size(), l[3], how % ("right" if Prefs.lefty else "left") if "%s" in how else how, part)

## Adds up steps, seconds in the air, and staying hidden.
func _watch(d: Dino, delta: float) -> void:
	var gone := d.global_position - was if was.is_finite() else Vector3.ZERO
	was = d.global_position
	var flat := Vector2(gone.x, gone.z).length()
	match now():
		"move" when not d.air: _add(flat)
		"sneak" when not d.air and d.seen_speed > 0.3 and d.seen_speed < 2.6: _add(flat)
		"sprint" when d.sprinting: _add(flat)
		"fly" when d.air: _add(delta)
		"hide" when main.land.covered(d.global_position) and d.seen_speed < 0.4: _add(delta)
