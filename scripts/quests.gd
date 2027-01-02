class_name Quests
extends RefCounted
## The Dino Pass: free, for the Jungle Dome. Every dino has its own quests, three at a time, and a trail of ten prizes for finishing them:
## an outfit and a skin that all four dinos can then wear, a badge, and tickets. Quests only count while you are that dino, in the Jungle Dome.
const MAP := 0          # Land.JUNGLE. Other courses get passes of their own
const DROP := 25        # tickets instead of a prize you already have
const ACTIVE := 3
const XP := 25
## Quests finished to earn each of the ten prizes.
const STEPS := [1, 2, 3, 5, 6, 8, 10, 12, 14, 16]
## The prizes, in order: which locker shelf, and which one on it.
const ROADS := [
	[["shoes", 5], ["tickets", 10], ["wear", 9], ["tickets", 20], ["charm", 5], ["tickets", 30], ["pack", 5], ["badge", 2], ["tickets", 40], ["skins", 6]],
	[["shoes", 6], ["tickets", 10], ["wear", 10], ["tickets", 20], ["charm", 6], ["tickets", 30], ["pack", 6], ["badge", 4], ["tickets", 40], ["skins", 7]],
	[["shoes", 7], ["tickets", 10], ["wear", 11], ["tickets", 20], ["charm", 7], ["tickets", 30], ["pack", 7], ["badge", 1], ["tickets", 40], ["skins", 8]],
	[["shoes", 8], ["tickets", 10], ["wear", 12], ["tickets", 20], ["charm", 8], ["tickets", 30], ["pack", 8], ["badge", 5], ["tickets", 40], ["skins", 9]]]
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

## Hands over every prize this dino has reached and not been given yet. If you have it already, you get tickets instead.
static func pay(sp: int) -> Array:
	var out := []
	while Prefs.paid[sp] < earned(sp):
		var x: Array = ROADS[sp][Prefs.paid[sp]]
		Prefs.paid[sp] += 1
		if x[0] != "tickets" and owns(sp, x):
			x = ["tickets", DROP]
		if x[0] == "tickets":
			Prefs.tickets += x[1]
		else:
			Skins.give(x[0], x[1])
		out.append(x)
	return out

## Something happened while you were this dino. Gives back what it finished: {quests: [their names], prizes: [[shelf, which]], xp}
static func event(sp: int, what: String, amount := 1) -> Dictionary:
	var out := {"quests": [], "prizes": [], "xp": 0}
	if sp < 0 or sp > 3 or amount <= 0:
		return out
	var b := book(sp)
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
	out.prizes = pay(sp)
	Skins.gain(out.xp)
	return out

## The Jungle Hunt: the last thing on the pass, and something to go for once the quests run out. Everything you earn in the Jungle Dome counts, as any dino.
const HUNT := 12000                 # XP
const HUNTS := [20, 40, 60, 80, 100]        # how far through, in hundredths, for each prize
const HUNTED := [["tickets", 100], ["tickets", 100], ["tickets", 100], ["tickets", 100], ["skins", Skins.AMBER]]
static var hunt_news := []          # prizes nobody has been shown yet

static func pay_hunt() -> void:
	while Prefs.hunted < HUNTS.size() and Prefs.hunt * 100 >= HUNT * int(HUNTS[Prefs.hunted]):
		var x: Array = HUNTED[Prefs.hunted]
		Prefs.hunted += 1
		if x[0] == "tickets":
			Prefs.tickets += x[1]
		else:
			Skins.give(x[0], x[1])
		hunt_news.append(x)

## The game a quest is done in, so its button can start one: "hide", "seek", "race" or "trial"
static func way(what: String) -> String:
	return "race" if what in ["gate", "race", "racewin"] else "trial" if what in ["trial", "medal"] else "seek" if what in ["tag", "best_tags", "ramtag", "lunge", "charge", "crash", "bump"] else "hide"

static func owns(sp: int, x: Array) -> bool:
	return x[0] == "tickets" or Skins.has(x[0], x[1], sp)

static func wearing(sp: int, x: Array) -> bool:
	return x[0] != "tickets" and Skins.wearing(sp, x[0]) == x[1]

## Puts it on, or takes it off if it's on already.
static func wear(sp: int, x: Array) -> void:
	if x[0] != "tickets" and owns(sp, x):
		Skins.put_on(sp, x[0], 0 if wearing(sp, x) else x[1])

static func title(x: Array) -> String:
	return "%d TICKETS" % x[1] if x[0] == "tickets" else Skins.name_of(x[0], x[1])

## Whose pass a locker item is on, and how far along: [dino, place], or [] if it comes from boxes.
static func where(x: Array) -> Array:
	for d in 4:
		for i in 10:
			if x[0] != "tickets" and ROADS[d][i] == x:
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
