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
var goal_deck := -1           # which raised place the goal is on, if any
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
var racing: Trial             # set when it's running a time trial to measure it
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

const FOOT := 11.2            # where the hill's ramps meet the ground

## Works out a route. The walking grid is flat, so ways up to raised places come with the map.
func go(p: Vector2, on := -1) -> void:
	goal = p
	goal_deck = on
	step = 0
	var land: Land = main.land
	var me := dino.global_position
	var at := Vector2(me.x, me.z)
	var here := land.deck(me)
	path = PackedVector2Array()
	if dino.flyer():
		path = PackedVector2Array([p]) if here >= 0 and here == on else land.path(me, p)
		step = 1 if path.size() > 1 else 0
		return
	if here >= 0 and here == on:
		path.append(p)
		return
	var from := at
	if here >= 0:
		var down: Array = _nearest(land.routes[here], p).duplicate()
		var up_from := 0
		if on >= 0:           # both raised: share as much of the way as possible
			for a in land.routes[here]:
				for c in land.routes[on]:
					if a[0] == c[0]:
						down = a.duplicate()
						up_from = 2
						break
				if up_from > 0:
					break
		var way: Array = down.slice(2 if up_from > 0 else 0)
		way.reverse()
		if here == 0 and up_from == 0:           # step around what stands in the middle of the roof
			var mh := land.to_hill(at)
			var out := land.to_hill(down[1])
			if mh.y * signf(out.y) < 1.2:
				way.push_front(land.from_hill(Vector2(2.0 if mh.x >= 0.0 else -2.0, 0)))
		path.append_array(PackedVector2Array(way))
		if on >= 0:
			var up: Array = land.routes[on].filter(func(c): return c[0] == down[0])[0] if up_from > 0 else land.routes[on][0]
			if up_from == 0:
				path.append_array(land.path(Vector3(down[0].x, 0, down[0].y), up[0]))
			path.append_array(PackedVector2Array(up.slice(up_from)))
			path.append(p)
			return
		from = down[0]
	elif on >= 0:
		var up2: Array = _nearest(land.routes[on], at)
		if me.y > 0.7 and Geometry2D.get_closest_point_to_segment(at, up2[0], up2[1]).distance_to(at) < 1.3:      # already on the ramp
			path = PackedVector2Array(up2.slice(1))
		else:
			path = land.path(me, up2[0])
			path.append_array(PackedVector2Array(up2))
			step = 1 if path.size() > 1 else 0
		path.append(p)
		return
	else:
		step = 1
	path.append_array(land.path(Vector3(from.x, 0, from.y), p))
	step = mini(step, maxi(0, path.size() - 1))

func _nearest(ways: Array, p: Vector2) -> Array:
	var best: Array = ways[0]
	for w in ways:
		if (w[0] as Vector2).distance_to(p) < (best[0] as Vector2).distance_to(p):
			best = w
	return best

func _process(delta: float) -> void:
	think -= delta
	dodge -= delta
	swap_cd -= delta
	climb -= delta
	panic -= delta
	react -= delta
	press -= delta
	if main.halted:
		dino.wish = Vector3.ZERO
		return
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
		if racing and racing.racing:           # take corners smoothly
			while step < path.size() - 1 and Vector2(me.x, me.z).distance_to(path[step]) < 1.7:
				step += 1
			var m := path[mini(step, path.size() - 1)]
			dir = Vector3(m.x - me.x, 0, m.y - me.z)
			if racing.wild and dino.flyer() and dodge <= 0.0 and not racing.over():
				var s: Vector3 = racing.stop()[0]
				dir = Vector3(s.x - me.x, 0, s.z - me.z)
	if target and lost <= 0.0 and react <= 0.0:       # close in directly once we can see them
		var d := target.global_position - me
		d.y = 0
		if dino.flyer() or (d.length() < 5.0 and main.land.deck(target.global_position) == main.land.deck(me)):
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
			go(goal, goal_deck)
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
	if racing:
		pace = verve if racing.running and not racing.over() else 0.0
		scan_race(delta)
	dino.wish = dir * pace
	if racing and not racing.wild and dino.species == Species.TRIKE and not racing.over() and dino.charge <= 0.0:      # take a run-up
		var w: Vector3 = racing.stop()[0]
		var gap := Vector3(me.x - w.x, 0, me.z - w.z)
		if gap.length() < (3.6 if dino.cooldown > 0.0 else 1.8):
			dino.wish = (gap if gap.length() > 0.3 else -facing).normalized() * (0.6 if gap.length() < 3.2 else 0.0)
	if racing and dino.flyer():
		tired = dino.stamina < 0.12 or tired and dino.stamina < 0.9
		if tired and not dino.air and not racing.wild:
			dino.wish = Vector3.ZERO
	if dir.length() > 0.1:
		facing = dir
		dino.yaw = lerp_angle(dino.yaw, atan2(-dir.x, -dir.z), 1.0 - exp(-7.0 * delta))
	var scan := 0.0 if racing else sin(Time.get_ticks_msec() * 0.0016 + dino.pid) * 0.8 if dino.seeker and not target else 0.0
	dino.head_rot = Basis(Vector3.UP, scan)
	dino.aim = Vector3(facing.x, 0.15, facing.z).normalized()
	if racing and not racing.over() and dino.flyer():
		var to: Vector3 = racing.stop()[0]
		if absf(to.y - me.y) < 3.0 and Vector2(to.x - me.x, to.z - me.z).length() < 9.0 and not (tired and not dino.air):
			dino.wish = Vector3(to.x - me.x, 0, to.z - me.z).limit_length(1.0)
	if dino.flyer() and (dino.seeker or panic > 0.0 or racing):
		var want := 4.5
		if racing and not racing.over():
			want = racing.spot().y - 0.7 if not racing.wild else main.land.ground(me.x, me.z) + 5.0
		if target:
			want = target.global_position.y + 0.3
		if climb > 0.0:
			want = me.y + 2.0
		if me.y < want and dino.stamina > 0.15 and not tired:
			dino.use_ability()
	dino.hold = press > 0.0
	dino.simulate(delta)

## Use this dino's signature move, for something about so far away.
func _signature(dist: float) -> void:
	match dino.species:
		Species.RAPTOR: press = 1.6
		Species.REX: press = 0.15 + 0.5 * clampf(dist / 6.5, 0.0, 1.0)
		_: dino.use_ability()

var verve := 1.0              # how hard this one races
var bound := -1
var tired := false
## Heads for the next stop, and uses its special move when it's close.
func scan_race(_delta: float) -> void:
	if racing.over():
		return
	var s: Array = racing.stop()
	var me := dino.global_position
	var flat := Vector2(s[0].x - me.x, s[0].z - me.z)
	if racing.next != bound or step >= path.size():
		bound = racing.next
		go(Vector2(s[0].x, s[0].z), s[1])
	var level := absf(me.y - (s[0] as Vector3).y) < 1.6
	var ahead := flat.normalized().dot(Vector2(facing.x, facing.z))
	if racing.racing and dino.species == Species.RAPTOR and dino.stamina > 0.6 and press <= 0.0 and randf() < 0.02:
		press = 1.0
	if racing.wild:
		return
	match dino.species:
		Species.TRIKE:
			if level and flat.length() < 5.0 and flat.length() > 1.0:
				facing = Vector3(flat.x, 0, flat.y).normalized()
				dino.aim = facing
				dino.use_ability()
		Species.REX:
			if level and flat.length() < 3.0 and ahead > 0.3:
				dino.jump()

func _think() -> void:
	if racing:
		return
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
			dino.ability_used.emit("growl")
		target = seen
		lost = 0.0
		last_seen = seen.global_position
	elif target:
		lost += 0.2
		if target.seeker or lost > 1.0 + 2.5 * skill or target.flyer() != dino.flyer():
			target = null
	if target:
		var aim_at := last_seen + (target.velocity * 0.3 if lost <= 0.0 else Vector3.ZERO)
		go(Vector2(aim_at.x, aim_at.z), main.land.deck(last_seen))
		var l2 := target.global_position.distance_to(me)
		if l2 < 6.5 and l2 > 2.5 and randf() < 0.1 * skill and not dino.flyer() and press <= 0.0 and facing.dot((target.global_position - me).normalized()) > 0.9:
			_signature(l2)
		return
	if step >= path.size() and not dino.flyer() and main.land.deck(me) < 0 and randf() < 0.09:
		var up := randi() % mini(3, main.land.decks.size())      # look on the roof and other high places too
		go(main.land.on_deck(up, [-0.5, 0.5].pick_random(), randf_range(-0.45, 0.45)), up)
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
