class_name Quests
extends RefCounted
## Every dino has its own quests, three at a time, and a road of ten prizes for finishing them. Quests only count while you are that dino.
const ACTIVE := 3
const XP := 25
## Quests finished to earn each of the ten prizes.
const STEPS := [1, 2, 3, 5, 6, 8, 10, 12, 14, 16]
## The prizes, in order: which locker shelf, and which one on it.
const ROADS := [
	[["skins", 1], ["wear", 3], ["skins", 3], ["call", 2], ["skins", 5], ["wear", 7], ["skins", 2], ["call", 8], ["badge", 2], ["skins", 4]],
	[["skins", 2], ["wear", 1], ["skins", 5], ["call", 5], ["skins", 1], ["wear", 4], ["skins", 3], ["call", 1], ["badge", 4], ["skins", 4]],
	[["skins", 3], ["wear", 8], ["skins", 2], ["call", 6], ["skins", 1], ["wear", 6], ["skins", 5], ["call", 7], ["badge", 1], ["skins", 4]],
	[["skins", 5], ["wear", 5], ["skins", 1], ["call", 4], ["skins", 3], ["wear", 2], ["skins", 2], ["call", 3], ["badge", 5], ["skins", 4]]]
## What to do, how many, and what counts. "best_" is the most in one go; everything else adds up over as many games as it takes.
## All of them can be done alone with computer dinos.
const ALL := [
	[["Sprint 100 metres", 100, "sprint"], ["Hide for 1 minute", 60, "hide"], ["Tag 2 dinos", 2, "tag"], ["Roar 5 times", 5, "roar"],
		["Run 1000 metres", 1000, "metres"], ["Survive a round", 1, "survive"], ["Go through 30 race gates", 30, "gate"], ["Sneak 60 metres", 60, "sneak"],
		["Get caught 3 times", 3, "caught"], ["Hide for 5 minutes", 300, "hide"], ["Finish 3 races", 3, "race"], ["Let a seeker walk right past 3 times", 3, "close"],
		["Sprint 1000 metres", 1000, "sprint"], ["Tag 20 dinos", 20, "tag"], ["Tag 3 dinos in one round", 3, "best_tags"], ["Win a race", 1, "racewin"]],
	[["Charge 5 times", 5, "charge"], ["Hide for 1 minute", 60, "hide"], ["Crash into 3 walls", 3, "crash"], ["Tag 2 dinos", 2, "tag"],
		["Knock 3 dinos flying", 3, "bump"], ["Survive a round", 1, "survive"], ["Go through 30 race gates", 30, "gate"], ["Roar 10 times", 10, "roar"],
		["Get caught 3 times", 3, "caught"], ["Hide for 5 minutes", 300, "hide"], ["Crash into 15 walls", 15, "crash"], ["Finish 3 races", 3, "race"],
		["Tag 3 dinos by charging", 3, "ramtag"], ["Hide for 90 seconds in one go", 90, "best_hide"], ["Tag 20 dinos", 20, "tag"], ["Win a race", 1, "racewin"]],
	[["Flap 40 times", 40, "flap"], ["Hide for 1 minute", 60, "hide"], ["Fly 200 metres", 200, "fly"], ["Go through 20 race gates", 20, "gate"],
		["Screech 10 times", 10, "roar"], ["Survive a round", 1, "survive"], ["Fly 6 metres high", 6, "best_height"], ["Tag another flyer", 1, "tag"],
		["Finish a time trial", 1, "trial"], ["Hide for 5 minutes", 300, "hide"], ["Finish 3 races", 3, "race"], ["Fly 2000 metres", 2000, "fly"],
		["Win a time trial medal", 1, "medal"], ["Flap 400 times", 400, "flap"], ["Win a race", 1, "racewin"], ["Tag 5 flyers", 5, "tag"]],
	[["Lunge 10 times", 10, "lunge"], ["Hide for 1 minute", 60, "hide"], ["Tag 2 dinos", 2, "tag"], ["Roar 10 times", 10, "roar"],
		["Survive a round", 1, "survive"], ["Stomp 1000 metres", 1000, "metres"], ["Go through 30 race gates", 30, "gate"], ["Tag 3 dinos by lunging", 3, "ramtag"],
		["Get caught 3 times", 3, "caught"], ["Hide for 5 minutes", 300, "hide"], ["Sneak 100 metres", 100, "sneak"], ["Finish 3 races", 3, "race"],
		["Let a seeker walk right past 3 times", 3, "close"], ["Lunge 100 times", 100, "lunge"], ["Tag 3 dinos in one round", 3, "best_tags"], ["Tag 20 dinos", 20, "tag"]]]
const ICONS := {"sprint": "bolt", "hide": "hide", "best_hide": "hide", "tag": "claw", "best_tags": "claw", "ramtag": "claw", "roar": "call", "metres": "foot", "sneak": "foot", "survive": "star",
	"gate": "race", "race": "race", "racewin": "medal", "medal": "medal", "trial": "trials", "caught": "seek", "close": "seek", "charge": "wall", "crash": "wall", "bump": "bolt", "flap": "wing", "fly": "wing", "best_height": "wing", "lunge": "bolt"}

static func fresh() -> Array:
	return [{"seen": [], "now": []}, {"seen": [], "now": []}, {"seen": [], "now": []}, {"seen": [], "now": []}]

## One dino's notes: every quest handed out so far, and the ones being worked on as [quest, how far].
static func book(sp: int) -> Dictionary:
	var b: Dictionary = Prefs.quests[sp]
	while b.now.size() < ACTIVE and b.seen.size() < ALL[sp].size():
		var n := _next(sp, b)
		b.seen.append(n)
		b.now.append([n, 0])
	return b

static func _next(sp: int, b: Dictionary) -> int:
	for i in ALL[sp].size():
		if not i in b.seen:
			return i
	return -1

static func done(sp: int) -> int:
	var b := book(sp)
	return b.seen.size() - b.now.size()

## How many of the ten prizes this dino has reached.
static func earned(sp: int) -> int:
	var n := done(sp)
	return STEPS.filter(func(s): return n >= s).size()

static func all_earned() -> int:
	return earned(0) + earned(1) + earned(2) + earned(3)

## Something happened while you were this dino. Gives back what it finished: {quests: [their names], prizes: [[shelf, which]], xp}
static func event(sp: int, what: String, amount := 1) -> Dictionary:
	var out := {"quests": [], "prizes": [], "xp": 0}
	if sp < 0 or sp > 3 or amount <= 0:
		return out
	var b := book(sp)
	var were := earned(sp)
	for i in range(b.now.size() - 1, -1, -1):
		var q: Array = ALL[sp][b.now[i][0]]
		if q[2] != what:
			continue
		b.now[i][1] = maxi(b.now[i][1], amount) if what.begins_with("best_") else b.now[i][1] + amount
		if b.now[i][1] >= q[1]:
			out.quests.append(q[0])
			out.xp += XP
			b.now.remove_at(i)
			var n := _next(sp, b)
			if n >= 0:       # the next one takes its place, starting from nothing
				b.seen.append(n)
				b.now.insert(i, [n, 0])
	for x in ROADS[sp].slice(were, earned(sp)):
		if not owns(sp, x):       # if you'd already picked it, you get a free pick instead: see Skins.ready
			give(sp, x)
			out.prizes.append(x)
		else:
			out.prizes.append(["pick", 0])
	Prefs.xp += out.xp
	return out

static func owns(sp: int, x: Array) -> bool:
	return Skins.owned(sp, x[1]) if x[0] == "skins" else Skins.has(x[0], x[1])

static func give(sp: int, x: Array) -> void:
	if x[0] == "skins":
		Prefs.skins[sp] |= 1 << int(x[1])
	else:
		Prefs.have[x[0]] = int(Prefs.have[x[0]]) | 1 << int(x[1])

static func wearing(sp: int, x: Array) -> bool:
	return (Prefs.worn[sp] if x[0] == "skins" else Prefs.use.get(x[0], -1)) == x[1]

## Puts it on, or takes it off if it's on already.
static func wear(sp: int, x: Array) -> void:
	if not owns(sp, x):
		return
	var k: int = 0 if wearing(sp, x) else x[1]
	if x[0] == "skins":
		Prefs.worn[sp] = k
	else:
		Prefs.use[x[0]] = k
	Prefs.save()

static func title(x: Array) -> String:
	return "FREE PICK" if x[0] == "pick" else Skins.NAMES[x[1]] if x[0] == "skins" else Skins.KINDS[x[0]][x[1]]

## Whose road a locker item is on, and how far along: [dino, place], or [] if it only comes from a free pick.
static func where(sp: int, x: Array) -> Array:
	for d in ([sp] if x[0] == "skins" else range(4)):
		for i in 10:
			if ROADS[d][i] == x:
				return [d, i]
	return []

## A damaged or older file should never leave anyone without quests.
static func clean(a: Variant) -> Array:
	var out := fresh()
	if not a is Array or a.size() != 4:
		return out
	for sp in 4:
		if not a[sp] is Dictionary or not a[sp].get("seen") is Array or not a[sp].get("now") is Array:
			continue
		for n in a[sp].seen:
			if n is int and n >= 0 and n < ALL[sp].size() and not n in out[sp].seen:
				out[sp].seen.append(n)
		for q in a[sp].now:
			if q is Array and q.size() == 2 and q[0] is int and q[1] is int and q[0] in out[sp].seen and out[sp].now.size() < ACTIVE and not out[sp].now.any(func(o): return o[0] == q[0]):
				out[sp].now.append([q[0], clampi(q[1], 0, ALL[sp][q[0]][1] - 1)])
	return out

static var last := 0        # the dino you were most in the last round

## The quest that's closest to done, for the dino you just played or else any other: [dino, which, so far], or [] if they're all done.
static func nearest() -> Array:
	for sp in [last] + range(4):
		var best := []
		for q in book(sp).now:
			if best.is_empty() or float(q[1]) / ALL[sp][q[0]][1] > float(best[2]) / ALL[sp][best[1]][1]:
				best = [sp, q[0], q[1]]
		if not best.is_empty():
			return best
	return []

static func progress(q: Array, n: int) -> String:
	if q[2] in ["hide", "best_hide"]:
		return "%d:%02d of %d:%02d" % [n / 60, n % 60, q[1] / 60, q[1] % 60]
	return "%d of %d" % [n, q[1]]
