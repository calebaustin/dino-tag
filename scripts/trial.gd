class_name Trial
extends Node3D
## A solo ring course: one map, one dino, against the clock. Your best run comes back as a ghost to race.
## Raptors run through gates, triceratops smash walls, T-Rexes leap through high rings and pteranodons fly through sky rings.
signal passed(i: int, of: int)
signal finished(secs: float)

const MEDALS := ["", "BRONZE", "SILVER", "GOLD"]
const METAL := [Color("8fa194"), Color("d98a4a"), Color("d5dee6"), Color("ffcf3a")]
const XP := [0, 30, 60, 100]
const FINISHED := 15          # XP for any finished run
const GHOSTS := "user://ghosts"
## How long the autopilot takes for each course ([map][dino]); medals are set from these. Measure again with --trialtest.
const PAR := [[25.9, 54.5, 27.8, 40.2], [34.4, 58.4, 26.8, 46.4], [40.3, 67.0, 29.7, 36.2], [73.9, 94.9, 39.6, 69.9]]
const MARGIN := [0.0, 1.55, 1.2, 0.98]
const HINTS := ["Run through every gate. Hold your special move to sprint", "Charge through every wall to smash it", "Leap or lunge through every ring", "Fly through every ring"]

var map := 0
var sp := 0
var dino: Dino
var stops := []               # [position, which raised place or -1, facing]
var marks: Array[Node3D] = []
var next := 0
var secs := 0.0
var wait := 3.0               # the countdown
var running := false
var held := false             # paused
var done := false
var was := Vector3.ZERO
var tape := PackedFloat32Array()      # x, y, z, yaw ten times a second
var tape_t := 0.0
var ghost: DinoModel
var ghost_tape := PackedFloat32Array()
var ghost_last := Vector3.ZERO
var laps := 1
var wild := false             # any dino, tall hoops, several laps
var racing := false           # against others: the round's own clock starts it, and there's no ghost
var glow_next: StandardMaterial3D
var glow_far: StandardMaterial3D

const LAPS := 3
const EVEN := [1.0, 1.6, 1.3, 1.62]       # speed in wild races, so any dino can win
const WILD := [[16, 0.0], [17, 1.0], [12, 2.0], [17, 3.1], [16, 4.1], [12, 5.2]]

## Checkpoints from start to finish, laps included, and the one that comes next.
func total() -> int:
	return stops.size() * laps

func over() -> bool:
	return next >= total()

func stop() -> Array:
	return stops[next % stops.size()]

func spot() -> Vector3:
	return middle(next % stops.size())

## A race course for everyone. Only the host works one out; the others get its stops.
func plan_race(s: int, land: Land) -> void:
	sp = maxi(s, 0)
	wild = s < 0
	if not wild:
		_plan(sp, land)
	else:
		var last := Vector2.INF
		for q in WILD:
			var at := Vector2(_roomy(land, Vector2.from_angle(float(q[1]) + land.hill.z) * float(q[0]), last))
			stops.append([Vector3(at.x, land.ground(at.x, at.y), at.y), -1, 0.0])
			last = at
		_turn()

func join_race(s: int, way: Array, d: Dino, seen: bool) -> void:
	sp = maxi(s, 0)
	wild = s < 0
	racing = true
	laps = LAPS if wild else 1
	stops = way
	dino = d
	was = d.global_position
	if seen:
		glow_next = Geo.glow(Color(1.0, 0.82, 0.2, 0.95))
		glow_far = Geo.glow(Color(0.45, 0.8, 1.0, 0.28))
		for i in stops.size():
			marks.append(_mark(i))
		_paint()

static func key(m: int, s: int) -> String:
	return "%d_%d" % [m, s]

static func target(m: int, s: int, medal: int) -> float:
	return snappedf(PAR[m][s] * MARGIN[medal], 0.5)

static func medal_for(m: int, s: int, t: float) -> int:
	for k in [3, 2, 1]:
		if t <= target(m, s, k):
			return k
	return 0

static func clock(t: float) -> String:
	return "%d:%04.1f" % [int(t) / 60, fmod(t, 60.0)]

## Lays the course out on the map's own paths, so every stop can be reached.
func setup(m: int, s: int, land: Land, d: Dino) -> void:
	map = m
	sp = s
	dino = d
	glow_next = Geo.glow(Color(1.0, 0.82, 0.2, 0.95))
	glow_far = Geo.glow(Color(0.45, 0.8, 1.0, 0.28))
	_plan(s, land)
	for i in stops.size():
		marks.append(_mark(i))
	_paint()
	_find_ghost(s)

func _plan(s: int, land: Land) -> void:
	var plan := []        # [how far out, how far round] or a raised place
	var turn := land.hill.z + land.kind * 0.7
	match s:
		Species.RAPTOR: plan = [[15, 0.0], [16, 0.7], [11, 1.3], [17, 1.9], [16, 2.6], [10, 3.1], [17, 3.6], "roof", [15, 4.4], [17, 5.0], [11, 5.5], [16, 6.1]]
		Species.TRIKE: plan = [[14, 0.0], [17, 0.8], [15, 1.7], [17, 2.5], [14, 3.3], [17, 4.1], [15, 4.9], [16, 5.7]]
		Species.REX: plan = [[15, 0.0], [17, 0.7], [13, 1.5], [17, 2.3], [15, 3.0], "roof", [16, 3.9], [13, 4.6], [17, 5.3], [15, 6.0]]
		_: plan = [[13, 0.0, 2.2], [16, 0.8, 3.4], [11, 1.5, 4.4], [15, 2.1, 2.2], [17, 2.8, 3.2], [11, 3.4, 4.2], [2, 3.6, 5.8], [12, 4.1, 3.4], [17, 4.8, 2.2], [12, 5.4, 4.0], [16, 6.0, 2.4]]
	if land.kind == Land.BEDROOM and s != Species.PTERA:      # the parkour map sends you over the furniture
		plan = {Species.RAPTOR: [[15, 0.0], [16, 0.8], "bed", [17, 1.9], [16, 2.6], "tower", [16, 3.8], [17, 4.5], "roof", "bed", [15, 6.0]],
			Species.TRIKE: [[14, 0.0], [17, 0.9], "bed", [16, 2.4], [16, 3.3], "roof", [17, 4.4], [15, 5.6]],
			Species.REX: [[15, 0.0], [16, 0.8], "bed", [16, 2.2], "roof", "tower", [16, 3.9], [17, 4.7], [15, 5.8]]}[s]
	var last := Vector2.INF
	for q in plan:
		var at: Vector2
		var on := -1
		var y := 0.0
		if q is String:
			on = mini({"roof": 0, "bed": 1, "tower": 2}[q], land.decks.size() - 1)
			at = land.on_deck(on, 0.5, 0.35) if on == 0 else land.on_deck(on)
			y = land.deck_height(on)
		else:
			at = Vector2.from_angle(float(q[1]) + turn) * float(q[0])
			if s != Species.PTERA:
				at = Vector2(_roomy(land, at, last))
			y = land.ground(at.x, at.y)
		if s == Species.PTERA:
			y = minf(float(q[2]) + 0.5, Land.ceiling(at.x, at.y) - 3.2)
			var p := Vector3(at.x, y, at.y)
			while not _clear(land, p) and p.y < Land.ceiling(at.x, at.y) - 2.6:
				p.y += 0.5
			y = p.y
		stops.append([Vector3(at.x, y, at.y), on, 0.0])
		last = at
	_turn()

func _turn() -> void:
	for i in stops.size():          # each one faces along the way through it
		var a: Vector3 = stops[posmod(i - 1, stops.size())][0]
		var b: Vector3 = stops[(i + 1) % stops.size()][0]
		stops[i][2] = atan2(b.x - a.x, b.z - a.z)

func _find_ghost(s: int) -> void:
	var f := FileAccess.open(_file(), FileAccess.READ)
	if f and f.get_length() < 400000:
		ghost_tape = f.get_buffer(f.get_length()).to_float32_array()
		if ghost_tape.size() >= 8:
			ghost = DinoModel.new()
			add_child(ghost)
			ghost.build(s)
			ghost.mi.material_override = _ghostly()
			for b in ghost.badges:
				b.hide()
			_haunt(0.0)

func _file() -> String:
	return "%s/%s.bin" % [GHOSTS, key(map, sp)]

## An open patch with walking room on every side, not right on top of the last stop.
func _roomy(land: Land, p: Vector2, last: Vector2) -> Vector2i:
	var best := land.open_near(p)
	var score := -1e9
	for x in range(-4, 5):
		for z in range(-4, 5):
			var c := Vector2i(p.round()) + Vector2i(x, z)
			if not land.nav.is_in_boundsv(c) or land.nav.is_point_solid(c) or Vector2(c).length() > Land.R - 2.6:
				continue
			var room := 0
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					var k := c + Vector2i(dx, dz)
					room += int(land.nav.is_in_boundsv(k) and not land.nav.is_point_solid(k))
			var v := room * 2.0 - (5.0 if land.covered(Vector3(c.x, 0, c.y)) else 0.0) - Vector2(c).distance_to(p) - (20.0 if last != Vector2.INF and Vector2(c).distance_to(last) < 5.0 else 0.0)
			if v > score:
				score = v
				best = c
	return best

func _clear(land: Land, p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var b := SphereShape3D.new()
	b.radius = 1.7
	q.shape = b
	q.collision_mask = 1
	q.transform.origin = p
	return land.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

## Where the middle of a ring is: at the ground for gates and walls, up high for leaps and flight.
func middle(i: int) -> Vector3:
	if wild:
		return stops[i][0] + Vector3.UP * 2.2
	return stops[i][0] + Vector3.UP * [1.1, 1.0, 0.0, 2.3][[Species.RAPTOR, Species.TRIKE, Species.PTERA, Species.REX].find(sp)]

func _mark(i: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = middle(i)
	n.rotation.y = stops[i][2]
	if sp == Species.TRIKE and not wild:       # a wall of blocks
		var bm := BoxMesh.new()
		bm.size = Vector3(0.96, 0.62, 0.5)
		for y in 3:
			for x in 3:
				var b := MeshInstance3D.new()
				b.mesh = bm
				b.position = Vector3((x - 1) * 1.0 + (0.25 if y % 2 else -0.1), y * 0.65 - 0.66, 0)
				b.rotation.y = randf_range(-0.12, 0.12)
				n.add_child(b)
		return n
	var r := MeshInstance3D.new()
	var t := TorusMesh.new()
	var wide: float = 2.7 if wild else {Species.RAPTOR: 1.35, Species.PTERA: 1.7, Species.REX: 1.9}[sp]
	t.inner_radius = wide - 0.1
	t.outer_radius = wide + 0.1
	t.rings = 36
	t.ring_segments = 8
	r.mesh = t
	r.rotation.x = PI / 2
	n.add_child(r)
	return n

func _paint() -> void:
	for m in marks:
		m.visible = false
	if marks.is_empty():
		return
	for k in range(mini(next + 4, total()) - 1, next - 1, -1):
		var m := marks[k % marks.size()]
		m.visible = true
		for c in m.get_children():
			c.material_override = glow_next if k == next else glow_far

func _ghostly() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Geo.shader("ghost", "shader_type spatial; render_mode unshaded, blend_mix, depth_draw_always; void fragment(){ float r = pow(1.0-max(dot(NORMAL,VIEW),0.0), 1.6); ALBEDO = mix(vec3(0.35,0.75,1.0), vec3(0.9,1.0,1.0), r); ALPHA = 0.10 + 0.55*r; }")
	return m

func _haunt(t: float) -> void:
	if ghost == null:
		return
	var n := ghost_tape.size() / 4
	var u := t * 10.0
	var i := mini(int(u), n - 2)
	var k := clampf(u - i, 0.0, 1.0)
	var a := Vector3(ghost_tape[i * 4], ghost_tape[i * 4 + 1], ghost_tape[i * 4 + 2])
	var b := Vector3(ghost_tape[i * 4 + 4], ghost_tape[i * 4 + 5], ghost_tape[i * 4 + 6])
	ghost.position = a.lerp(b, k)
	ghost.rotation.y = lerp_angle(ghost_tape[i * 4 + 3], ghost_tape[i * 4 + 7], k)
	var v := Vector2(b.x - a.x, b.z - a.z).length() * 10.0 if u < n - 1 else 0.0
	ghost.rise = (b.y - a.y) * 10.0
	ghost.animate(get_process_delta_time(), v, sp == Species.PTERA and ghost.position.y > Land.now.ground(a.x, a.z) + 0.5, Basis.IDENTITY, Vector3.INF, Vector3.INF, 1.0)
	ghost.visible = ghost.position.distance_to(dino.global_position) > 1.6      # never in your face

## Restarts from the first stop.
func again() -> void:
	next = 0
	secs = 0.0
	wait = 3.0
	running = false
	done = false
	tape.clear()
	tape_t = 0.0
	was = start()
	_paint()

func start() -> Vector3:
	var a: Vector3 = stops[-1][0]
	return Vector3(a.x, Land.now.ground(a.x, a.z) + 0.3, a.z)

func _process(delta: float) -> void:
	if held or dino == null:
		return
	for m in marks:
		if sp == Species.PTERA:
			m.scale = Vector3.ONE * (1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.004))
	if done:
		return
	if not running and racing:
		was = dino.global_position
		return
	if not running:
		wait -= delta
		running = wait <= 0.0
		was = dino.global_position
		return
	secs += delta
	tape_t -= delta
	if tape_t <= 0.0 and not racing:
		tape_t += 0.1
		var p := dino.global_position
		tape.append_array([p.x, p.y, p.z, dino.yaw])
	_haunt(secs)
	if _through():
		_hit()
	was = dino.global_position

## Did the dino go through the next stop since the last frame?
func _through() -> bool:
	var mid := spot()
	var up := Vector3.UP * float([0.8, 0.8, 0.9, 1.4][sp])
	var p := Geometry3D.get_closest_point_to_segment(mid, was + up, dino.global_position + up)
	var gap := p - mid
	var flat := Vector2(gap.x, gap.z).length()
	if wild:          # through the hoop or anywhere over it
		return flat < 2.8
	match sp:
		Species.TRIKE: return dino.charge > 0.0 and flat < 1.9 and absf(gap.y) < 1.8
		Species.REX: return dino.air and flat < 2.2 and absf(gap.y) < 2.4
		Species.PTERA: return gap.length() < 1.9
	return flat < 1.6 and absf(gap.y) < 1.8

func _hit() -> void:
	if sp == Species.TRIKE and not wild and not marks.is_empty():
		_burst(marks[next])
	next += 1
	passed.emit(next, total())
	if over():
		done = true
		finished.emit(secs)
	_paint()

## The wall flies apart.
func _burst(m: Node3D) -> void:
	var go := dino.charge_dir * 5.0
	for c in m.get_children():
		var b := c as MeshInstance3D
		var copy := b.duplicate() as MeshInstance3D
		add_child(copy)
		copy.global_transform = b.global_transform
		copy.material_override = Geo.glow(Color(1.0, 0.6, 0.15, 0.9))
		var to := copy.position + go * randf_range(0.6, 1.2) + Vector3(randf_range(-2, 2), randf_range(1, 3), randf_range(-2, 2))
		var tw := create_tween().set_parallel()
		tw.tween_property(copy, "position", to, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(copy, "rotation", Vector3(randf() * 6, randf() * 6, randf() * 6), 0.6)
		tw.tween_property(copy.material_override, "albedo_color:a", 0.0, 0.6)
		tw.chain().tween_callback(copy.queue_free)

## Remembers a finished run. Gives [best medal so far beaten?, medal, new best?, XP]
func keep(t: float) -> Array:
	var k := key(map, sp)
	var medal := medal_for(map, sp, t)
	var had := int(Prefs.medals.get(k, 0))
	var best: bool = not Prefs.times.has(k) or t < float(Prefs.times[k])
	var xp := FINISHED
	for m in range(had + 1, medal + 1):
		xp += XP[m]
	if best:
		Prefs.times[k] = snappedf(t, 0.01)
		if Prefs.saving:
			DirAccess.make_dir_recursive_absolute(GHOSTS)
			var f := FileAccess.open(_file(), FileAccess.WRITE)
			if f:
				f.store_buffer(tape.to_byte_array())
	Prefs.medals[k] = maxi(had, medal)
	Skins.gain(xp)
	Prefs.save()
	return [medal > had, medal, best, xp]
