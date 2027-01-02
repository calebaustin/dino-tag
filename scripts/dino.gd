class_name Dino
extends CharacterBody3D
## One dino in the arena: yours, a friend's over wifi, or a computer player.
## The machine that owns a dino moves it; everyone else just smooths towards the last update.

signal ability_used(kind: String)
signal thud(weight: float)      # came down from a jump or flight
signal stepped
signal breath(strong: float)       # out of puff

var pid := 0
var species := -1
var title := ""
var color := Species.GREEN
var owned := false          # simulated here
var first_person := false   # hide the body, it's us
var seeker := false
var in_round := false
var boost := 1.0              # wild races even the dinos out
var frozen := 0.0           # seconds left standing still (just caught)
var swap_t := 0.0            # just changed dino: either tag rule applies

var wish := Vector3.ZERO    # desired horizontal direction, length 0..1
var aim := Vector3.FORWARD
var yaw := 0.0
var head_rot := Basis.IDENTITY   # relative to the body
var lh := Vector3.INF            # hand positions relative to the body
var rh := Vector3.INF
var cooldown := 0.0
var hold := false                # special move button is down
var sprinting := false
var winded := false              # ran out of breath; must recover a little first
var power := 0.0                 # T-Rex winding up a lunge, 0..1
var beat := 0.0
var biting := 0.0                # mid-lunge
var charge := 0.0                # triceratops at full tilt
var charge_dir := Vector3.FORWARD
var flung := 0.0
var stamina := 1.0
var shift_t := 0.0               # just transformed: can't tag or be tagged
var air := false
var flap_glow := 0.0
var windup := 0.0                # crouching before a leap
var wind_kind := ""
var air_t := 0.0
var roar_on := 0.0               # keep the mouth open through a change of body
var fall := 0.0
var bumped := {}

var model: DinoModel
var holo: MeshInstance3D
var tag_label: Label3D
var marker: MeshInstance3D
var shadow: MeshInstance3D
var badge_mat: StandardMaterial3D
var talk_icon: Sprite3D
var talking := false             # a teammate we can hear right now
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var last_pos := Vector3.ZERO
var seen_speed := 0.0
var step_acc := 0.0
var noise := 0.0                 # 0 silent .. 1 roaring, worked out the same way on every machine
var burst := 0.0                 # a sudden noise (roar, stomp, flap) dying away
var leafy := false
var snaps := []                  # recent updates from the owner: [time, pos, vel, yaw, head, lh, rh, air]
var clock_gap := INF             # their clock compared with ours

func _init() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(52)
	floor_constant_speed = true     # same pace up and down stairs
	var s := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.4
	s.shape = cap
	s.position.y = 0.7
	add_child(s)
	model = DinoModel.new()
	add_child(model)
	badge_mat = Geo.glow(Color.WHITE)
	tag_label = Label3D.new()
	tag_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag_label.pixel_size = 0.0045
	tag_label.font_size = 56
	tag_label.outline_size = 16
	add_child(tag_label)
	marker = MeshInstance3D.new()
	var pr := CylinderMesh.new()
	pr.top_radius = 0.2
	pr.bottom_radius = 0.0
	pr.height = 0.36
	pr.radial_segments = 4
	pr.rings = 1
	marker.mesh = pr
	marker.material_override = Geo.glow(Species.RED)
	add_child(marker)
	talk_icon = Sprite3D.new()
	talk_icon.texture = load("res://assets/talk.svg")
	talk_icon.pixel_size = 0.0034
	talk_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	talk_icon.visible = false
	add_child(talk_icon)
	shadow = MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.6
	cy.bottom_radius = 0.6
	cy.height = 0.01
	cy.radial_segments = 14
	shadow.mesh = cy
	shadow.material_override = Geo.glow(Color(0, 0.05, 0, 0.35))
	shadow.top_level = true
	add_child(shadow)
	holo = MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 1.1
	hc.bottom_radius = 1.1
	hc.height = 4.0
	hc.cap_top = false
	hc.cap_bottom = false
	hc.radial_segments = 16
	holo.mesh = hc
	holo.material_override = Geo.glow(Color(0.25, 0.75, 1.0, 0.35))
	holo.position.y = 2.0
	holo.visible = false
	add_child(holo)

var skins := Skins.clean([])      # see Skins.look
var gear_on := []
var puff := 0.0                  # how hard it has been running
var puff_t := 0.0

func info() -> Dictionary:
	return Species.of(species)

func set_species(s: int, effect := true) -> void:
	if s == species:
		return
	species = s
	model.build(s)
	model.set_badge(badge_mat)
	model.set_skin(skins[s])
	gear_on = []
	model.headless = first_person
	model.visible = not first_person or s == Species.PTERA   # flyers see their own wings
	model.position.z = 0.0
	set_team(seeker, in_round)
	halt()
	stamina = 1.0
	if effect:
		shift_t = 0.7
		swap_t = 1.5
		holo.visible = true

## The skin this player wears on each kind of dino.
func wear(all: Array) -> void:
	if all != skins:
		skins = all.duplicate()
		if species >= 0:
			model.set_skin(skins[species])
			_dress()

## Outfits come off while you hide, so they never give anyone away.
func _dress() -> void:
	var k := Skins.outfit(skins, species) if not in_round or seeker else [0, 0, 0, 0]
	var power := Skins.full_set(skins[species], k)
	if k + [power] != gear_on:
		gear_on = k + [power]
		Gear.put(model, k, power)

func set_team(is_seeker: bool, playing: bool) -> void:
	seeker = is_seeker
	in_round = playing
	color = Species.RED if seeker else Species.GREEN
	badge_mat.albedo_color = color if playing else Color("38b6ff")
	if species >= 0:
		model.set_team(Species.RED_SKIN if seeker else Species.GREEN_SKIN, Species.TINT[species] if playing else 0.0, 0.5 if playing and seeker else 0.0)
		_dress()

func flyer() -> bool:
	return species == Species.PTERA

func body_mid() -> Vector3:
	return global_position + Vector3.UP * minf(1.0, float(info().eye) * 0.6)

## Distance from a point to this dino's body (a simple upright line through it).
func dist_to(p: Vector3) -> float:
	var top := float(info().eye) * 0.95
	var q := global_position + Vector3.UP * clampf(p.y - global_position.y, 0.25, top)
	return p.distance_to(q)

## Drop whatever move is under way.
func halt() -> void:
	charge = 0.0
	windup = 0.0
	power = 0.0
	biting = 0.0
	sprinting = false
	winded = false

## A charging triceratops or lunging T-Rex tags with its whole body.
func ramming() -> bool:
	return charge > 0.0 or biting > 0.0

## Moves that start with one press. The raptor's and T-Rex's are held: see _held_moves.
func use_ability() -> bool:
	if cooldown > 0.0 or shift_t > 0.0 or frozen > 0.0:
		return false
	match species:
		Species.TRIKE:
			if charge > 0.0 or windup > 0.0 or not is_on_floor():
				return false
			_wind("charge", 0.3)
			return true
		Species.PTERA:
			if is_on_floor() and stamina >= 0.1:
				if windup <= 0.0:
					_wind("takeoff", 0.24)
				return true
			return flap(1.0)
	return false

func _held_moves(delta: float) -> void:
	biting = maxf(0.0, biting - delta)
	match species:
		Species.RAPTOR:
			var go := hold and not winded and frozen <= 0.0 and wish.length() > 0.2
			if go and not sprinting and cooldown <= 0.0:
				cooldown = info().cool
				ability_used.emit("sprint")
			sprinting = go
			if go:
				stamina = maxf(0.0, stamina - delta / Species.SPRINT_SECS)
				winded = stamina <= 0.0
			else:
				stamina = minf(1.0, stamina + delta / Species.BREATH_SECS)
				winded = winded and stamina < 0.35
		Species.REX:
			if frozen > 0.0:
				power = 0.0
			elif hold and (power > 0.0 or (cooldown <= 0.0 and shift_t <= 0.0 and windup <= 0.0 and is_on_floor())):
				beat -= delta
				if power <= 0.0 or beat <= 0.0:      # keeps friends seeing the crouch for as long as you hold it
					ability_used.emit("prep_lunge" if power <= 0.0 else "prep_hold")
					beat = 0.35
				power = minf(1.0, power + delta / Species.LUNGE_SECS)
			elif power > 0.0:
				var flat := Vector3(aim.x, 0, aim.z).normalized()
				velocity = flat * lerpf(8.0, 15.0, power) + Vector3.UP * lerpf(2.4, 3.8, power)
				power = 0.0
				flung = 0.6
				biting = 0.6
				cooldown = info().cool
				ability_used.emit("lunge")

const JUMP := [6.6, 4.8, 0.0, 5.4]

## Every dino can jump. Flyers take off instead.
func jump() -> bool:
	if species == Species.PTERA:
		return use_ability()
	if charge > 0.0 or power > 0.0 or air_t > 0.12 or windup > 0.0 or shift_t > 0.3 or frozen > 0.0:
		return false
	_wind("jump", 0.09)
	return true

func _wind(kind: String, secs: float) -> void:
	windup = secs
	wind_kind = kind
	ability_used.emit("prep_" + kind)

func _leap() -> void:
	var flat := Vector3(aim.x, 0, aim.z).normalized()
	match wind_kind:
		"charge":
			charge = 6.0
			charge_dir = flat
			bumped.clear()
			ability_used.emit("charge")
		"jump":
			velocity.y = JUMP[species]
			ability_used.emit("jump")
		"takeoff":
			flap(1.0)

func flap(power: float) -> bool:
	if species != Species.PTERA or stamina < 0.1 or cooldown > 0.0 or frozen > 0.0:
		return false
	stamina -= 0.075
	cooldown = 0.32
	var from_ground := is_on_floor()
	velocity.y = minf(maxf(velocity.y, 0.0) + (6.0 if from_ground else 4.2) * power, 6.4)
	var flat := Vector3(aim.x, 0, aim.z).normalized()
	velocity += flat * 2.2 * power
	flap_glow = 0.4
	ability_used.emit("takeoff" if from_ground else "flap")
	return true

func push(v: Vector3) -> void:
	velocity = v
	flung = 0.5

## Has the charge run into something solid? Glancing off the side of a tree doesn't count.
func _crash_check() -> void:
	var into := Vector3.ZERO
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		var flat := Vector3(n.x, 0, n.z).normalized()
		if n.y < 0.6 and flat.dot(charge_dir) < -0.75:
			into = flat
	var out := Vector3(global_position.x, 0, global_position.z)
	if out.length() > Land.R - 0.45 and out.normalized().dot(charge_dir) > 0.3:
		into = -out.normalized()
	if into == Vector3.ZERO and charge < 5.6 and get_real_velocity().length() < 3.0:      # wedged
		into = -charge_dir
	if into == Vector3.ZERO:
		if charge <= 0.0:
			cooldown = info().cool
		return
	charge = 0.0
	velocity = into * 4.0 + Vector3.UP * 2.0
	flung = 0.4
	frozen = Species.CRASH_SECS
	cooldown = info().cool
	ability_used.emit("crash")

func simulate(delta: float) -> void:
	var s := info()
	cooldown = maxf(0.0, cooldown - delta)
	flung = maxf(0.0, flung - delta)
	var floor_now := is_on_floor()
	_held_moves(delta)
	var speed: float = Species.SPRINT_SPEED if sprinting else s.speed * boost
	if power > 0.0:
		speed *= 0.45     # creeping forward, coiled
	if seeker and in_round:
		speed *= 1.06     # seekers get a small edge
	frozen = maxf(0.0, frozen - delta)
	if windup > 0.0:
		windup -= delta
		speed *= 0.6
		if frozen > 0.0:
			windup = 0.0
		elif windup <= 0.0:
			_leap()
	if frozen > 0.0:
		speed = 0.0
		charge = 0.0
	var goal := (wish.normalized() if sprinting else wish.limit_length(1.0)) * speed
	var acc: float = s.accel * boost
	var grav: float = s.gravity
	if species == Species.PTERA:
		if floor_now:
			stamina = minf(1.0, stamina + delta * 0.45)
		else:
			goal = wish.limit_length(1.0) * Species.AIR_SPEED
			acc = 7.5
			if velocity.y < 0.0:
				grav = 3.0
	var charging := charge > 0.0
	if charging:
		charge = maxf(0.0, charge - delta)
		var turn := charge_dir.signed_angle_to(Vector3(aim.x, 0, aim.z).normalized(), Vector3.UP)
		charge_dir = charge_dir.rotated(Vector3.UP, clampf(turn, -Species.CHARGE_STEER * delta, Species.CHARGE_STEER * delta))
		goal = charge_dir * Species.CHARGE_SPEED
		acc = 26.0
	elif flung > 0.0 and not floor_now:
		acc = 1.5
	var h := Vector3(velocity.x, 0, velocity.z)
	if floor_now and biting > 0.0 and biting < 0.5:      # claws dig in as a lunge lands
		h *= 0.45
		biting = 0.0
	if floor_now and not charging and (goal.length() < h.length() * 0.95 or goal.dot(h) < 0.0):
		acc = maxf(acc * 2.2, 26.0)      # feet grip when you stop or turn back, so nobody slides past a hiding spot
	h = h.move_toward(goal, acc * delta)
	velocity = Vector3(h.x, velocity.y - grav * delta, h.z)
	if species == Species.PTERA:
		velocity.y = maxf(velocity.y, -2.6)
	var drop := velocity.y
	move_and_slide()
	if drop < -2.5 and is_on_floor() and Land.now and Land.now.springy(global_position):      # boing
		velocity.y = sqrt(2.0 * grav * 3.7)
		ability_used.emit("bounce")
	air = not is_on_floor()
	_keep_inside()
	if charging:
		_crash_check()

func _keep_inside() -> void:
	var p := global_position
	var flat := Vector2(p.x, p.z)
	if flat.length() > Land.R - 0.4:
		flat = flat.normalized() * (Land.R - 0.4)
		p.x = flat.x
		p.z = flat.y
	var roof := Land.ceiling(p.x, p.z) - 1.9
	if p.y > roof and p.y > 1.5:
		p.y = maxf(roof, 1.5)
		velocity.y = minf(velocity.y, 0.0)
	if p.y < -4.0:
		p.y = 4.0
	global_position = p

static var DELAY := 0.1      # friends are shown a tenth of a second late, which hides wifi hiccups

func net_update(p: Vector3, v: Vector3, y: float, hq: Quaternion, l: Vector3, r: Vector3, sp: int, in_air: bool, sent: float, now: float) -> void:
	if not snaps.is_empty() and sent <= snaps[-1][0]:
		return
	var gap := now - sent
	clock_gap = gap if clock_gap == INF or gap < clock_gap else lerpf(clock_gap, gap, 0.01)
	if snaps.is_empty() or (snaps[-1][1] as Vector3).distance_to(p) > 5.0:      # first sight, or a new spawn: don't glide there
		snaps.clear()
		global_position = p
		last_pos = p
	snaps.append([sent, p, v, y, hq.normalized(), l, r, in_air])
	if snaps.size() > 24:
		snaps.pop_front()
	if sp != species:
		set_species(sp)

## Glide along the curve between a friend's last updates.
func smooth(now: float) -> void:
	var t := now - clock_gap - DELAY
	while snaps.size() > 2 and snaps[1][0] <= t:
		snaps.pop_front()
	var a: Array = snaps[0]
	var b: Array = snaps[mini(1, snaps.size() - 1)]
	if t >= b[0] or snaps.size() < 2:       # nothing newer yet: carry on the same way for a moment
		var on := clampf(t - b[0], 0.0, 0.2)
		global_position = b[1] + b[2] * on
		a = b
	var span := maxf(0.001, b[0] - a[0])
	var u := clampf((t - a[0]) / span, 0.0, 1.0)
	if a != b:
		var u2 := u * u
		var u3 := u2 * u
		global_position = (a[1] as Vector3) * (2 * u3 - 3 * u2 + 1) + (a[2] as Vector3) * ((u3 - 2 * u2 + u) * span) \
			+ (b[1] as Vector3) * (3 * u2 - 2 * u3) + (b[2] as Vector3) * ((u3 - u2) * span)
	yaw = lerp_angle(a[3], b[3], u)
	head_rot = Basis((a[4] as Quaternion).slerp(b[4], u))
	lh = (a[5] as Vector3).lerp(b[5], u) if a[5] != Vector3.INF and b[5] != Vector3.INF else b[5]
	rh = (a[6] as Vector3).lerp(b[6], u) if a[6] != Vector3.INF and b[6] != Vector3.INF else b[6]
	air = b[7]
	velocity = b[2]

## Keeps track of height changes so the body can spring, tuck and land with weight.
func _airtime(delta: float) -> void:
	if air:
		air_t += delta
		fall = minf(velocity.y, fall)
	else:
		if air_t > 0.15:
			model.land = clampf(-fall / 6.5, 0.25, 1.0)
			burst = maxf(burst, 0.22 + 0.4 * model.land * (1.5 if species == Species.REX else 1.0))
			thud.emit(model.land)
		air_t = 0.0
		fall = 0.0
	model.rise = lerpf(model.rise, velocity.y if air else 0.0, 1.0 - exp(-16.0 * delta))

const LOUD := [0.75, 0.95, 0.6, 1.1]       # raptors pad, a T-Rex thuds

## Slow steps are nearly silent; running carries across the dome.
func _listen(delta: float) -> void:
	burst = maxf(0.0, burst - delta * 0.9)
	var n := 0.0
	if seen_speed > 0.4:
		n = (0.05 + 0.75 * smoothstep(2.2, 5.6, seen_speed) + 0.35 * smoothstep(6.8, 8.6, seen_speed)) * float(LOUD[species]) * (1.2 if leafy and not air else 1.0)
	if air:
		n *= 0.5
	noise = clampf(maxf(n, burst), 0.0, 1.0)
	# running hard leaves you breathing hard for a few seconds; anyone who has kept still is silent
	puff = move_toward(puff, 1.0 if seen_speed > 4.5 or air and flyer() else 0.0, delta * (0.22 if seen_speed > 4.5 or air else 0.28))
	puff_t -= delta
	if puff > 0.45 and puff_t <= 0.0:
		puff_t = [1.1, 1.9, 1.2, 2.4][species] * lerpf(1.35, 0.85, puff)
		breath.emit(puff)

func hear_range() -> float:
	return 2.0 + 16.0 * noise if noise > 0.02 else 0.0

## How clearly this dino is heard from so many metres away, 0 to 1.
func heard_from(dist: float) -> float:
	var r := hear_range()
	return clampf((1.0 - dist / r) * (0.45 + noise), 0.0, 1.0) if r > 0.0 and dist < r else 0.0

func _process(delta: float) -> void:
	if species < 0:
		return
	if not owned:
		if not snaps.is_empty():
			smooth(Time.get_ticks_msec() * 0.001)
		elif net_pos != Vector3.ZERO:
			global_position = net_pos
			yaw = net_yaw
	if roar_on > 0.0:
		roar_on -= delta
		model.roar = maxf(model.roar, 0.2)
	shift_t = maxf(0.0, shift_t - delta)
	swap_t = maxf(0.0, swap_t - delta)
	holo.visible = shift_t > 0.0 and not first_person
	flap_glow = maxf(0.0, flap_glow - delta)
	model.rotation.y = yaw
	if first_person:
		model.position = Basis(Vector3.UP, yaw) * Vector3(0, -0.12, 0.42)
	model.scale = Vector3.ONE * (1.0 if shift_t <= 0.0 else lerpf(1.0, 0.35, shift_t / 0.7))
	var d := global_position - last_pos
	last_pos = global_position
	var sp := Vector2(d.x, d.z).length() / maxf(delta, 0.001)
	seen_speed = lerpf(seen_speed, minf(sp, 14.0), 1.0 - exp(-14.0 * delta))
	_listen(delta)
	_airtime(delta)
	if not air:
		step_acc += Vector2(d.x, d.z).length()
		if step_acc > (2.4 if species == Species.REX else 1.5):
			step_acc = 0.0
			stepped.emit()
	if model.visible:
		model.animate(delta, sp, air and (air_t > 0.07 or velocity.y > 1.5), head_rot, lh, rh, 1.0 if air and d.y > -0.005 else 0.25)
	var top := float(info().eye) * 1.25 + 0.35
	tag_label.position.y = top
	marker.position.y = top + 0.3 + sin(Time.get_ticks_msec() * 0.006) * 0.1
	marker.rotation.y += delta * 3.0
	talk_icon.visible = talking and not first_person
	if talk_icon.visible:
		talk_icon.position.y = top + (0.85 if marker.visible else 0.42)
		talk_icon.modulate = color.lightened(0.35) if in_round else Color("a6e04a")
		talk_icon.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.012))
	marker.visible = seeker and in_round and not first_person
	# names of hiders only show up close, so they don't give a hiding spot away
	var cam := get_viewport().get_camera_3d()
	tag_label.visible = not first_person and (seeker or not in_round or (cam and cam.global_position.distance_to(global_position) < 3.0))
	tag_label.text = title
	tag_label.modulate = color if in_round else Color.WHITE
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.6, global_position - Vector3.UP * 14.0, 1))
	shadow.visible = not hit.is_empty()
	if shadow.visible:
		var n: Vector3 = hit.normal
		shadow.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n)) if n.y > 0.1 else Basis.IDENTITY, hit.position + n * 0.03)
