class_name Skins
extends RefCounted
## Experience, levels, and the locker: skins, things to wear, roars, menu themes and badges. Each dino's quests earn most of it (see Quests);
## some levels add a free pick, which can be anything.
const NAMES := ["PLAIN", "CAMO", "STARS", "LIGHTNING", "POOP", "DINO TRACKS"]
const FILES := ["", "camo", "stars", "lightning", "poop", "tracks"]
const WEAR := ["NOTHING", "PARTY HAT", "CROWN", "GOGGLES", "SCARF", "TOP HAT", "BOW TIE", "HEADPHONES", "PROPELLER CAP"]
const CALLS := ["OWN VOICE", "DEEP", "SQUEAKY", "ROBOT", "KAZOO", "ELEPHANT", "CHICKEN", "OPERA", "LASER"]
const CALL_FILES := ["", "deep", "squeaky", "robot", "kazoo", "elephant", "chicken", "opera", "laser"]
const THEMES := ["JUNGLE", "GOLD", "DINO HIDE", "LAVA", "ICE", "FOSSIL", "NEON", "COMIC BOOK", "CAVE ART"]
const BADGES := ["NO BADGE", "HATCHLING", "CLAW", "FOSSIL", "VOLCANO", "GOLDEN REX"]
const BADGE_FILES := ["", "egg", "claw", "fossil", "volcano", "rex"]
const KINDS := {"wear": WEAR, "call": CALLS, "theme": THEMES, "badge": BADGES}
const TOP := 50
const PICKS := [2, 5, 9, 14, 20, 26, 33, 41, 50]      # levels that come with a free pick; with the four roads that makes everything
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

const RACED := 20
const RACE_BEAT := 6

static func level(xp: int) -> int:
	return _climb(xp)[0]

## [XP into this level, XP this level takes]
static func progress(xp: int) -> Array:
	return _climb(xp).slice(1)

static func _climb(xp: int) -> Array:
	var l := 1
	while l < TOP and xp >= need(l):
		xp -= need(l)
		l += 1
	return [l, mini(xp, need(l)), need(l)]

static func owned(sp: int, k: int) -> bool:
	return k == 0 or (Prefs.skins[sp] >> k) & 1 == 1

## Is this hat, roar, theme or badge yours?
static func has(kind: String, k: int) -> bool:
	return k == 0 or (int(Prefs.have[kind]) >> k) & 1 == 1

static func count() -> int:
	var n := 0
	for sp in 4:
		for k in range(1, NAMES.size()):
			n += int(owned(sp, k))
	for kind in KINDS:
		for k in range(1, KINDS[kind].size()):
			n += int(has(kind, k))
	return n

static func total() -> int:
	var n := 4 * (NAMES.size() - 1)
	for kind in KINDS:
		n += KINDS[kind].size() - 1
	return n

## How many things you may unlock right now.
static func ready() -> int:
	return clampi(Prefs.gift + picks(level(Prefs.xp)) + Quests.all_earned() - count(), 0, total() - count())

static func picks(lv: int) -> int:
	return PICKS.filter(func(l): return lv >= l).size()

## The next level with a free pick, or 0.
static func next_pick() -> int:
	for l in PICKS:
		if l > level(Prefs.xp):
			return l
	return 0

static func take(kind: String, k: int) -> bool:
	if has(kind, k) or ready() < 1:
		return false
	Prefs.have[kind] = int(Prefs.have[kind]) | 1 << k
	Prefs.use[kind] = k
	Prefs.save()
	return true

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

## XP for a race: something for trying, more for finishing, and more again for each dino you beat.
static func raced(place: int, of: int, part: float) -> int:
	return RACED + RACE_BEAT * (of - place) if part >= 1.0 else int(RACED * part * 0.6)

## How you look to others: a skin for each dino, then what you wear, your roar and your badge.
static func look() -> Array:
	return Prefs.worn + [Prefs.use.wear, Prefs.use.call, Prefs.use.badge]

## The same from another player, made safe.
static func clean(a: Variant) -> Array:
	var out := [0, 0, 0, 0, 0, 0, 0]
	var most := [5, 5, 5, 5, WEAR.size() - 1, CALLS.size() - 1, BADGES.size() - 1]
	if a is Array:
		for i in mini(7, a.size()):
			if a[i] is int:
				out[i] = clampi(a[i], 0, most[i])
	return out

static func put(m: ShaderMaterial, k: int, tile: float) -> void:
	m.set_shader_parameter("skinned", SHADE if k > 0 else 1.0)
	if k > 0:
		m.set_shader_parameter("skin", load("res://assets/skin_%s.png" % FILES[k]))
		m.set_shader_parameter("tile", tile)
