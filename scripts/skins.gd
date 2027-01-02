class_name Skins
extends RefCounted
## Experience, levels, Dino Tickets, Dino Boxes and the locker. Each dino's free pass (see Quests) earns an outfit and a skin for everyone to wear;
## everything else comes out of Dino Boxes.
## Tickets are only ever earned. Never sell them, and never put them on a pass that's sold: that would make these boxes paid gambling for children.
const NAMES := ["PLAIN", "CAMO", "STARS", "LIGHTNING", "POOP", "DINO TRACKS", "TIGER", "DIG SITE", "FEATHERS", "JUNGLE KING", "AMBER", "ZEBRA", "LEOPARD", "GIRAFFE", "COW", "LADYBUG", "BUMBLEBEE", "WATERMELON", "HEARTS", "GOLDEN", "COSMIC", "CYBORG", "CARBON", "MAGMA", "FROZEN", "CANDY", "NEON"]
const FILES := ["", "camo", "stars", "lightning", "poop", "tracks", "tiger", "dig", "feathers", "leaves", "tracks", "zebra", "leopard", "giraffe", "cow", "spots", "bee", "melon", "hearts", "spots", "stars", "circuit", "weave", "dig", "flakes", "swirl", "lightning"]
const COATS := {6: Color("ff8a1f"), 7: Color("e0b070"), 8: Color("35b8d8"), 9: Color("f5b822"), 10: Color("ffa51f"), 11: Color("f6f6f6"), 12: Color("f0b450"), 13: Color("f8e2b0"), 14: Color("fbf6f0"), 15: Color("ee3b2c"), 16: Color("ffc91f"), 17: Color("58cc5c"), 18: Color("ff8fc4"),
	19: Color("ffc62e"), 20: Color("7a3ad0"), 21: Color("aab8cc"), 22: Color("3a3f4c"), 23: Color("ff6a1f"), 24: Color("8fd8ff"), 25: Color("ff8fc0"), 26: Color("35d8f0")}      # a colour of its own, until a round puts you on a team
const WEAR := ["NOTHING", "PARTY HAT", "CROWN", "GOGGLES", "SCARF", "TOP HAT", "BOW TIE", "HEADPHONES", "PROPELLER CAP", "EXPLORER HAT", "MINER HELMET", "FLYING CAP", "LEAF CROWN", "CHEF HAT", "PIRATE HAT", "WIZARD HAT", "VIKING HELMET", "FLOWER CROWN", "BEANIE", "UNICORN HORN", "MUSHROOM CAP", "RUBBER DUCK", "KITTY EARS", "GOLDEN CROWN", "COSMIC WIZARD", "CYBORG VIKING", "CARBON TOP HAT", "MAGMA PIRATE", "FROZEN BEANIE", "CANDY PARTY HAT", "NEON KITTY"]
const SHOES := ["BARE FEET", "SNEAKERS", "RAIN BOOTS", "BUNNY SLIPPERS", "ROLLER SKATES", "TRAIL BOOTS", "DIG BOOTS", "WING SHOES", "JUNGLE KICKS", "FLIPPERS", "COWBOY BOOTS", "MOON BOOTS", "SPRING SHOES", "SHARK SLIPPERS", "ELF SHOES", "GOLDEN SKATES", "COSMIC MOON BOOTS", "CYBORG SPRINGS", "CARBON SNEAKERS", "MAGMA RAIN BOOTS", "FROZEN FLIPPERS", "CANDY BUNNIES", "NEON SHARKS"]
const PACKS := ["NOTHING", "SCHOOL BAG", "JETPACK", "TURTLE SHELL", "TEDDY PACK", "EXPLORER PACK", "DIG PACK", "FAN PACK", "TREASURE CHEST", "GUITAR", "BUTTERFLY WINGS", "BEE WINGS", "SNAIL SHELL", "FISH BOWL", "DRUM", "BIG PRESENT", "ROCKET", "GOLDEN SHELL", "COSMIC BUTTERFLY", "CYBORG JETPACK", "CARBON BAG", "MAGMA GUITAR", "FROZEN SNAIL", "CANDY PRESENT", "NEON ROCKET"]
const CHARMS := ["NOTHING", "BELL", "DICE", "DONUT", "STAR", "COMPASS", "LANTERN", "PAPER PLANE", "GOLDEN TOOTH", "KEY", "CHERRIES", "ICE CREAM", "PIZZA SLICE", "HEART", "MOON", "CRYSTAL", "YO-YO", "GOLDEN STAR", "COSMIC MOON", "CYBORG DICE", "CARBON YO-YO", "MAGMA BELL", "FROZEN CRYSTAL", "CANDY DONUT", "NEON HEART"]
const CALLS := ["OWN VOICE", "DEEP", "SQUEAKY", "ROBOT", "KAZOO", "ELEPHANT", "CHICKEN", "OPERA", "LASER"]
const CALL_FILES := ["", "deep", "squeaky", "robot", "kazoo", "elephant", "chicken", "opera", "laser"]
const THEMES := ["JUNGLE", "GOLD", "DINO HIDE", "LAVA", "ICE", "FOSSIL", "NEON", "COMIC BOOK", "CAVE ART"]
const BADGES := ["NO BADGE", "HATCHLING", "CLAW", "FOSSIL", "VOLCANO", "GOLDEN REX"]
const BADGE_FILES := ["", "egg", "claw", "fossil", "volcano", "rex"]
const KINDS := {"wear": WEAR, "shoes": SHOES, "pack": PACKS, "charm": CHARMS, "call": CALLS, "theme": THEMES, "badge": BADGES}
const OUTFIT := ["wear", "shoes", "pack", "charm"]       # every dino wears its own, in this order
const SHELVES := {"skins": "SKINS", "wear": "HATS", "shoes": "SHOES", "pack": "BACKPACKS", "charm": "TAIL CHARMS", "call": "ROARS", "theme": "MENUS", "badge": "BADGES"}
const TOP := 50
const TILE := [1.9, 2.4, 1.9, 3.4]       # metres of dino that one repeat of the pattern covers
const TILE_FP := [0.5, 0.55, 0.5, 0.6]   # the same for your own claws, seen up close
## Patterns that cover more of a dino than camo does, and how much (0 to 1). In a round they're drawn lighter, so no skin is darker overall and better for hiding.
const COVERS := {"zebra": 0.52, "bee": 0.50, "melon": 0.43, "swirl": 0.50, "weave": 0.49}
const SHADE := 0.46                      # how dark the pattern is; 1 would hide it
const PLAYED := 20                       # XP for finishing a round
const CATCH := 30
const SURVIVE := 50
const HIDE_SECS := 3.0                   # one XP for every so many seconds hidden
# Dino Boxes
const BOX := 100                         # tickets to open one
const EVERY := 100                       # XP for each lot of tickets
const PAYS := 10
const TIERS := ["COMMON", "RARE", "EPIC"]
const ODDS := [65, 28, 7]                # while there's something left of each
const INKS := [Color("3c7fe0"), Color("8b5cd6"), Color("ff9a1f")]
const RARE := {"skins": [2, 3, 4, 12, 15, 17], "wear": [2, 5, 8, 15, 16, 19, 21], "shoes": [3, 4, 11, 12], "pack": [2, 3, 4, 10, 13, 16], "charm": [3, 12, 14, 15], "call": [3, 7, 8], "theme": [1, 3, 4, 6, 7], "badge": [3]}
## The epics: eight looks, each on a whole set. Wearing all five of one gives DINO POWER. Modelled on Running Riot's.
const LOOKS := [{"name": ""}, {"name": "GOLDEN", "dust": ["ffd53d", "fff3b0", "ffb01f"]}, {"name": "COSMIC", "dust": ["ff7be0", "7be3ff", "ffe27a"]}, {"name": "CYBORG", "dust": ["5df5ff", "dfe6f2", "ff4b4b"]}, {"name": "CARBON", "dust": ["fffaf0", "55506a", "ff5d4a"]},
	{"name": "MAGMA", "dust": ["ff6a1f", "ffd24a", "c92a1a"]}, {"name": "FROZEN", "dust": ["ffffff", "bdf3ff", "7cc8ff"]}, {"name": "CANDY", "dust": ["ff9ecb", "ffffff", "8fe8c8"]}, {"name": "NEON", "dust": ["5df5ff", "ff4fe0", "ffffff"]}, {"name": "AMBER", "dust": ["ffb02e", "ffe08a", "c8641a"]}]
const SETS := [[2, 4, 3, 4], [15, 11, 10, 14], [16, 12, 2, 2], [5, 1, 1, 16], [14, 2, 9, 1], [18, 9, 12, 15], [1, 3, 15, 3], [22, 13, 16, 13]]      # the plain hat, shoes, backpack and charm under each look
const FIRST := {"skins": 19, "wear": 23, "shoes": 15, "pack": 17, "charm": 17}      # where the eight epics start on each shelf
const AMBER := 10        # the skin at the end of the Jungle Hunt

## Which look something is done in, or 0.
static func look_of(kind: String, k: int) -> int:
	if kind == "skins" and k == AMBER:
		return 9
	var n: int = k - FIRST.get(kind, 999) + 1
	return n if n > 0 and n <= SETS.size() else 0

## The plain thing underneath an epic one.
static func base_of(kind: String, k: int) -> int:
	var n := look_of(kind, k)
	return SETS[n - 1][OUTFIT.find(kind)] if n > 0 and kind in OUTFIT else k

## DINO POWER: the look of a whole matching set, or 0 if it isn't one. Looks only.
static func full_set(skin: int, wears: Array) -> int:
	var n := look_of("skins", skin)
	return n if n > 0 and wears.size() == 4 and range(4).all(func(i): return look_of(OUTFIT[i], wears[i]) == n) else 0

## Something for a computer dino to turn up in. Never more than two pieces, to keep the headset fast.
static func dressed() -> Array:
	var out := clean([])
	for sp in 4:
		if randf() < 0.5:
			out[sp] = randi() % NAMES.size()
		var wears: Array = [0, 1, 2, 3]
		wears.shuffle()
		for i in randi() % 3:
			out[6 + sp * 4 + wears[i]] = randi() % KINDS[OUTFIT[wears[i]]].size()
	return out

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

## Adds XP, and the tickets that come with it.
static func gain(xp: int) -> void:
	var was := Prefs.xp / EVERY
	Prefs.xp += xp
	Prefs.tickets += PAYS * (Prefs.xp / EVERY - was)
	if in_jungle:
		Prefs.hunt += xp
		Quests.pay_hunt()
static var in_jungle := true        # the Jungle Hunt counts what you earn there

static func name_of(kind: String, k: int) -> String:
	return NAMES[k] if kind == "skins" else KINDS[kind][k]

## Everything on one shelf. Any dino can wear any of it, whoever's pass it came from. Add new things at the end of their list, because saves remember them by number.
static func shelf(kind: String) -> Array:
	return range(NAMES.size() if kind == "skins" else KINDS[kind].size())

## The same with what you have first. The locker shows it a page at a time.
const PAGE := 15
static func order(kind: String, sp: int) -> Array:
	var all := shelf(kind)
	return all.filter(func(k): return has(kind, k, sp)) + all.filter(func(k): return not has(kind, k, sp))

static func owned(sp: int, k: int) -> bool:
	return k == 0 or (Prefs.skins[sp] >> k) & 1 == 1

## Is this yours? Skins are kept for each dino.
static func has(kind: String, k: int, sp := 0) -> bool:
	return owned(sp, k) if kind == "skins" else k == 0 or (int(Prefs.have[kind]) >> k) & 1 == 1

## Yours from now on, for all four dinos.
static func give(kind: String, k: int) -> void:
	if kind == "skins":
		for sp in 4:
			Prefs.skins[sp] |= 1 << k
	else:
		Prefs.have[kind] = int(Prefs.have[kind]) | 1 << k

static func wearing(sp: int, kind: String) -> int:
	return Prefs.worn[sp] if kind == "skins" else Prefs.outfit[sp][OUTFIT.find(kind)] if kind in OUTFIT else Prefs.use[kind]

static func put_on(sp: int, kind: String, k: int) -> bool:
	if not has(kind, k, sp) or wearing(sp, kind) == k:
		return false
	if kind == "skins":
		Prefs.worn[sp] = k
	elif kind in OUTFIT:
		Prefs.outfit[sp][OUTFIT.find(kind)] = k
	else:
		Prefs.use[kind] = k
	Prefs.save()
	return true

# ---------------------------------------------------------------- Dino Boxes

static func tier(kind: String, k: int) -> int:
	return 2 if look_of(kind, k) > 0 else 1 if k in RARE.get(kind, []) else 0

static var inside := []
## Everything a box can hold, as [kind, which]: whatever isn't a prize on a dino's pass. A pattern from a box works on all four dinos.
static func pool() -> Array:
	if inside.is_empty():
		for kind in SHELVES:
			for k in range(1, NAMES.size() if kind == "skins" else KINDS[kind].size()):
				if Quests.where([kind, k]).is_empty() and not (kind == "skins" and k == AMBER):
					inside.append([kind, k])
	return inside

static func got(x: Array) -> bool:
	return range(4).all(func(sp): return owned(sp, x[1])) if x[0] == "skins" else has(x[0], x[1])

static func left() -> Array:
	return pool().filter(func(x): return not got(x))

## How many boxes you could open right now.
static func ready() -> int:
	return mini(Prefs.tickets / BOX, left().size())

## The chance of each tier right now, in hundredths. Empty tiers give theirs to the others.
static func odds() -> Array:
	var now := [0.0, 0.0, 0.0]
	for x in left():
		now[tier(x[0], x[1])] = ODDS[tier(x[0], x[1])]
	var sum: float = now[0] + now[1] + now[2]
	return now.map(func(n): return n * 100.0 / maxf(sum, 1.0))

## Opens one: something you don't have, or [] if you can't.
static func open_box() -> Array:
	if ready() < 1:
		return []
	var roll := randf() * 100.0
	var t := -1
	var chance := odds()
	for i in 3:
		if chance[i] > 0.0:
			t = i
			roll -= chance[i]
			if roll < 0.0:
				break
	var x: Array = left().filter(func(y): return tier(y[0], y[1]) == t).pick_random()
	Prefs.tickets -= BOX
	give(x[0], x[1])
	Prefs.save()
	return x

# ---------------------------------------------------------------- rounds

## What one round was worth. rivals: how many hiders there were at the start.
static func earned(st: Dictionary, won: bool, rivals: int) -> int:
	var x := PLAYED + CATCH * int(st.caught) + int(float(st.hid) / HIDE_SECS)
	if won:
		x += mini(10 * rivals, 50) if st.first else SURVIVE
	return x

## XP for a race: something for trying, more for finishing, and more again for each dino you beat.
static func raced(place: int, of: int, part: float) -> int:
	return RACED + RACE_BEAT * (of - place) if part >= 1.0 else int(RACED * part * 0.6)

## How you look to others: a skin for each dino, your roar, your badge, then each dino's outfit.
const CALL := 4
const BADGE := 5
static func look() -> Array:
	return Prefs.worn + [Prefs.use.call, Prefs.use.badge] + Prefs.outfit[0] + Prefs.outfit[1] + Prefs.outfit[2] + Prefs.outfit[3]

## What one dino wears: [hat, shoes, backpack, charm]
static func outfit(all: Array, sp: int) -> Array:
	return all.slice(6 + sp * 4, 10 + sp * 4)

## The same from another player, made safe.
static func clean(a: Variant) -> Array:
	var out := []
	out.resize(22)
	out.fill(0)
	if a is Array:
		for i in mini(22, a.size()):
			var kind: String = "skins" if i < 4 else "call" if i == CALL else "badge" if i == BADGE else OUTFIT[(i - 6) % 4]
			if a[i] is int and a[i] > 0 and a[i] < (NAMES.size() if kind == "skins" else KINDS[kind].size()):
				out[i] = a[i]
	return out

static func put(m: ShaderMaterial, k: int, tile: float) -> void:
	m.shader = Geo.hide_shader(look_of("skins", k))
	m.set_shader_parameter("skinned", SHADE * (0.5 if COATS.has(k) else 1.0) if k > 0 else 1.0)
	m.set_shader_parameter("fair", 1.0 - (1.0 - SHADE) * 0.41 / COVERS.get(FILES[k], 0.41))
	m.set_shader_parameter("coated", 1.0 if COATS.has(k) else 0.0)
	if COATS.has(k):
		var c: Color = (COATS[k] as Color).srgb_to_linear()
		m.set_shader_parameter("coat", Vector3(c.r, c.g, c.b))
	if k > 0:
		m.set_shader_parameter("skin", load("res://assets/skin_%s.png" % FILES[k]))
		m.set_shader_parameter("tile", tile)
