class_name Skins
extends RefCounted
## Dino skins, and the experience that unlocks them. Each level is worth one skin; there are five for each dino.
const NAMES := ["PLAIN", "CAMO", "STARS", "LIGHTNING", "POOP", "DINO TRACKS"]
const FILES := ["", "camo", "stars", "lightning", "poop", "tracks"]
const TILE := [1.9, 2.4, 1.9, 3.4]       # metres of dino that one repeat of the pattern covers
const TILE_FP := [0.5, 0.55, 0.5, 0.6]   # the same for your own claws, seen up close
const SHADE := 0.46                      # how dark the pattern is; 1 would hide it
const PLAYED := 20                       # XP for finishing a round
const CATCH := 30
const SURVIVE := 50
const HIDE_SECS := 3.0                   # one XP for every so many seconds hidden

## XP to get from this level to the next.
static func need(level: int) -> int:
	return 100 + 20 * mini(level - 1, 20)

static func level(xp: int) -> int:
	var l := 1
	while xp >= need(l):
		xp -= need(l)
		l += 1
	return l

## [XP into this level, XP this level takes]
static func progress(xp: int) -> Array:
	var l := 1
	while xp >= need(l):
		xp -= need(l)
		l += 1
	return [xp, need(l)]

static func owned(sp: int, k: int) -> bool:
	return k == 0 or (Prefs.skins[sp] >> k) & 1 == 1

static func count() -> int:
	var n := 0
	for sp in 4:
		for k in range(1, NAMES.size()):
			n += int(owned(sp, k))
	return n

## Skins you may unlock right now.
static func ready() -> int:
	return clampi(level(Prefs.xp) - 1 - count(), 0, 4 * (NAMES.size() - 1) - count())

static func unlock(sp: int, k: int) -> bool:
	if owned(sp, k) or ready() < 1:
		return false
	Prefs.skins[sp] |= 1 << k
	Prefs.worn[sp] = k
	Prefs.save()
	return true

## What one round was worth. rivals: how many hiders there were at the start.
static func earned(st: Dictionary, won: bool, rivals: int) -> int:
	var x := PLAYED + CATCH * int(st.caught) + int(float(st.hid) / HIDE_SECS)
	if won:
		x += mini(10 * rivals, 50) if st.first else SURVIVE
	return x

## Four skin numbers from another player, made safe.
static func clean(a: Variant) -> Array:
	var out := [0, 0, 0, 0]
	if a is Array:
		for i in mini(4, a.size()):
			if a[i] is int:
				out[i] = clampi(a[i], 0, NAMES.size() - 1)
	return out

static func put(m: ShaderMaterial, k: int, tile: float) -> void:
	m.set_shader_parameter("skinned", SHADE if k > 0 else 1.0)
	if k > 0:
		m.set_shader_parameter("skin", load("res://assets/skin_%s.png" % FILES[k]))
		m.set_shader_parameter("tile", tile)
