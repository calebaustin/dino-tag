class_name Bot
extends Node
## Computer player. Child of the Dino it drives; runs only on the host.
## It plays fair: it can't see through walls or thick leaves, and has to go and look.
## LEVEL is the difficulty out of 10 for the CPU seeker.

const LEVEL := 7.0
var dino: Dino
var main: Node
var skill := 0.8              # 0..1: eyesight, speed and reactions
var path: PackedVector2Array
var step := 0
var goal := Vector2.INF
var goal_up := false
var think := 0.0
var target: Dino = null       # who we've spotted
var last_seen := Vector3.ZERO
var lost := 0.0
var react := 0.0
var visited := {}
var stuck := 0.0
var jams := 0                # times stuck in a row
var climb := 0.0             # flyers: go up and over whatever is in the way
var dodge := 0.0
var side := 1.0
var hop := 0.0
var swap_cd := 0.0
var panic := 0.0
var facing := Vector3.FORWARD
var press := 0.0             # holding the special move button for this much longer

func reset() -> void:
	path = PackedVector2Array()
	goal = Vector2.INF
	target = null
	visited.clear()
	panic = 0.0
	swap_cd = randf_range(3, 8)

func _ready() -> void:
	reset()

const FOOT := 11.2            # where the temple stairs meet the ground, and where they reach the roof (z)
const TOP := 3.6

func on_roof(p: Vector3) -> bool:
	var h: Vector2 = main.land.to_hill(Vector2(p.x, p.z))
	return p.y > 2.4 and absf(h.x) < 4.6 and absf(h.y) < 4.6

## A place on the hill, across and along its ramps, in map terms.
func _hill(across: float, along: float) -> Vector2:
	return main.land.from_hill(Vector2(across, along))

## Works out a route. The map is flat, so the temple roof and its stairs are added by hand.
func go(p: Vector2, up := false) -> void:
	goal = p
	goal_up = up
	var me := dino.global_position
	var high := on_roof(me)
	var mh: Vector2 = main.land.to_hill(Vector2(me.x, me.z))
	var ph: Vector2 = main.land.to_hill(p)
	step = 0
	if high and up:
		path = PackedVector2Array([p])
	elif high and not dino.flyer():    # down the stairs nearest to where we're going
		var s := 1.0 if ph.y >= 0.0 else -1.0
		path = PackedVector2Array([_hill(0, s * TOP), _hill(0, s * FOOT)])
		if mh.y * s < 1.2:           # step around the altar
			path.insert(0, _hill(2.0 if mh.x >= 0.0 else -2.0, 0))
		var f := _hill(0, s * FOOT)
		path.append_array(main.land.path(Vector3(f.x, 0, f.y), p))
	elif up and not dino.flyer():
		var s2 := 1.0 if mh.y >= 0.0 else -1.0
		if absf(mh.x) < 1.2 and me.y > 0.7 and absf(mh.y) < FOOT:      # already on the stairs
			path = PackedVector2Array([_hill(0, s2 * TOP), p])
		else:
			path = main.land.path(me, _hill(0, s2 * FOOT))
			path.append_array(PackedVector2Array([_hill(0, s2 * FOOT), _hill(0, s2 * TOP), p]))
			step = 1
	else:
		path = main.land.path(me, p)
		step = 1 if path.size() > 1 else 0

func _process(delta: float) -> void:
	think -= delta
	dodge -= delta
	swap_cd -= delta
	climb -= delta
	panic -= delta
	react -= delta
	press -= delta
	if think <= 0.0:
		think = 0.2
		_think()
	var me := dino.global_position
	var dir := Vector3.ZERO
	if step < path.size():
		var n := path[step]
		dir = Vector3(n.x - me.x, 0, n.y - me.z)
		if dir.length() < 0.7:
			step += 1
	if target and lost <= 0.0 and react <= 0.0:       # close in directly once we can see them
		var d := target.global_position - me
		d.y = 0
		if dino.flyer() or (d.length() < 5.0 and on_roof(target.global_position) == on_roof(me)):
			dir = d
	if dir.length() > 0.1:
		dir = dir.normalized()
	var moving := Vector2(dino.velocity.x, dino.velocity.z).length()
	stuck = stuck + delta if moving < 0.7 and dir.length() > 0.5 and dino.frozen <= 0.0 else 0.0
	if stuck > 0.5:
		stuck = 0.0
		dodge = 0.6
		side = -side
		jams += 1
		climb = 1.6
		if not dino.flyer():
			dino.jump()
		if jams > 3:                 # give up on this spot
			jams = 0
			target = null
			dodge = 1.0
			go(main.land.hides.pick_random())
		elif goal != Vector2.INF:
			go(goal, goal_up)
	elif moving > 2.5 and dodge <= 0.0:
		jams = 0
	if dodge > 0.0:
		dir = dir.rotated(Vector3.UP, 1.5 * side)
	var chasing := target != null or panic > 0.0
	var pace := (0.72 + 0.26 * skill) if chasing or not dino.seeker else 0.62 + 0.12 * skill
	if not dino.seeker and panic <= 0.0 and main.phase == main.Phase.SEEK:
		pace = 0.36          # hiders creep, so they aren't heard
	if main.phase == main.Phase.HIDE and dino.seeker:
		dir = Vector3.ZERO
	dino.wish = dir * pace
	if dir.length() > 0.1:
		facing = dir
		dino.yaw = lerp_angle(dino.yaw, atan2(-dir.x, -dir.z), 1.0 - exp(-7.0 * delta))
	var scan := sin(Time.get_ticks_msec() * 0.0016 + dino.pid) * 0.8 if dino.seeker and not target else 0.0
	dino.head_rot = Basis(Vector3.UP, scan)
	dino.aim = Vector3(facing.x, 0.15, facing.z).normalized()
	if dino.flyer() and (dino.seeker or panic > 0.0):
		var want := 4.5
		if target:
			want = target.global_position.y + 0.3
		if climb > 0.0:
			want = me.y + 2.0
		if me.y < want and dino.stamina > 0.15:
			dino.use_ability()
	dino.hold = press > 0.0
	dino.simulate(delta)

## Use this dino's signature move, for something about so far away.
func _signature(dist: float) -> void:
	match dino.species:
		Species.RAPTOR: press = 1.6
		Species.REX: press = 0.15 + 0.5 * clampf(dist / 6.5, 0.0, 1.0)
		_: dino.use_ability()

func _think() -> void:
	if main.phase == main.Phase.LOBBY or main.phase == main.Phase.RESULTS:
		if step >= path.size() and randf() < 0.1:
			go(main.land.hides.pick_random())
		return
	if dino.seeker:
		if main.phase == main.Phase.SEEK:
			_seek()
	else:
		_hide()

# ---------------------------------------------------------------- hiding

func _best_spot() -> Vector2:
	var best := Vector2.ZERO
	var score := -1e9
	for i in 14:
		var h: Vector2 = main.land.hides.pick_random()
		var s := randf() * 4.0 - h.distance_to(Vector2(dino.global_position.x, dino.global_position.z)) * 0.35
		for d in main.dinos.values():
			if d != dino:
				var l := h.distance_to(Vector2(d.global_position.x, d.global_position.z))
				s += minf(l, 14.0) * (1.0 if d.seeker else 0.15)
		if s > score:
			score = s
			best = h
	return best

func _hide() -> void:
	var me := dino.global_position
	if goal == Vector2.INF:
		go(_best_spot())
	for d in main.dinos.values():
		if d.seeker and d.flyer() == dino.flyer():
			var l: float = d.global_position.distance_to(me)
			var hidden: bool = main.land.covered(me) and dino.seen_speed < 0.6
			if l < (3.2 if hidden else 8.0) and main.phase == main.Phase.SEEK and panic <= 0.0:
				panic = 3.5
				go(_best_spot())
				if randf() < 0.5:
					_signature(6.0)
	if step >= path.size() and panic <= 0.0 and randf() < 0.004:
		go(_best_spot())      # now and then, sneak somewhere new

# ---------------------------------------------------------------- seeking

func _can_see(d: Dino) -> bool:
	var eye := dino.global_position + Vector3.UP * float(dino.info().eye)
	var to := d.body_mid() - eye
	var l := to.length()
	if l < 1.8:
		return true
	var look := dino.head_rot * Vector3.FORWARD
	look = Basis(Vector3.UP, dino.yaw) * look
	if look.dot(to.normalized()) < 0.42 or l > 9.0 + 9.0 * skill or not main.land.sees(eye, d.body_mid()):
		return false
	if d.air:
		return true
	var still := d.seen_speed < 0.6
	if main.land.covered(d.global_position):
		return randf() < 0.32 * skill if (l < 3.4 if still else l < 8.0) else false
	return randf() < (0.95 if l < 7.0 else 0.4) * skill

func _swap(sp: int) -> void:
	if swap_cd <= 0.0:
		swap_cd = 9.0
		dino.set_species(sp)
		dino.ability_used.emit("swap%d" % sp)
		path = PackedVector2Array()

func _seek() -> void:
	var me := dino.global_position
	var seen: Dino = null
	var near := 1e9
	var ground_left := 0
	var air_left := 0
	for d in main.dinos.values():
		if d.seeker:
			continue
		if d.flyer():
			air_left += 1
		else:
			ground_left += 1
		var l: float = d.global_position.distance_to(me)
		if l < near and _can_see(d):
			near = l
			seen = d
		elif not target and l > 2.5 and randf() < d.heard_from(l) * 0.13 * skill:
			go(Vector2(d.global_position.x + randf_range(-3, 3), d.global_position.z + randf_range(-3, 3)))   # heard running
	if dino.flyer() and air_left == 0:
		_swap([Species.RAPTOR, Species.REX].pick_random())
	elif not dino.flyer() and air_left > 0 and (ground_left == 0 or (seen and seen.flyer())):
		_swap(Species.PTERA)
	if seen and seen.flyer() == dino.flyer():
		if target != seen:
			react = lerpf(0.9, 0.2, skill)
			dino.model.roar = 0.7
		target = seen
		lost = 0.0
		last_seen = seen.global_position
	elif target:
		lost += 0.2
		if target.seeker or lost > 1.0 + 2.5 * skill or target.flyer() != dino.flyer():
			target = null
	if target:
		var aim_at := last_seen + (target.velocity * 0.3 if lost <= 0.0 else Vector3.ZERO)
		go(Vector2(aim_at.x, aim_at.z), on_roof(last_seen))
		var l2 := target.global_position.distance_to(me)
		if l2 < 6.5 and l2 > 2.5 and randf() < 0.1 * skill and not dino.flyer() and press <= 0.0 and facing.dot((target.global_position - me).normalized()) > 0.9:
			_signature(l2)
		return
	if step >= path.size() and not dino.flyer() and not on_roof(me) and randf() < 0.09:
		go(_hill([-2.2, 2.2].pick_random(), randf_range(-2.0, 2.0)), true)      # look on the temple roof too
		return
	if step >= path.size():     # check the next likely spot, nearest first with a bit of guesswork
		var best := Vector2.ZERO
		var score := 1e9
		for i in 26:
			var h: Vector2 = main.land.hides.pick_random()
			var s: float = h.distance_to(Vector2(me.x, me.z)) + randf() * 7.0
			for v in visited:
				if v.distance_to(h) < 3.0:
					s += 9.0
			if s < score:
				score = s
				best = h
		visited[best] = true
		if visited.size() > 26:
			visited.clear()
		go(best)
