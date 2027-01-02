class_name DinoId
extends RefCounted
## The name other players see. Made up, never a real one. Everything here is checked three times: when it's typed, when a host
## hears it, and when it's shown, so a changed copy of the game can't put a rude word on anyone else's screen.
## No list catches everything, and none can tell a real name from a made-up one. That's what the warning is for.
const LEAST := 3
const MOST := 12
const DIGITS := 3              # enough for a lucky number, not enough for a phone number
const SWAPS := {"0": "O", "1": "I", "3": "E", "4": "A", "5": "S", "7": "T", "8": "B"}
# turned round by 13 letters, so nobody reading this has to see them
const ANYWHERE := "SHPX SHX SPX FUVG OVGPU PHAG AVTTRE AVTTN SNTTBG QVPX CHFFL CBEA CRAVF INTVAN FRKL NFFUBYR ANMV UVGYRE FYHG JUBER ONFGNEQ OBBO CVFF WVMM PYVG QVYQB ERGNEQ CRQB GENAAL ENCVFG XXX KKK"
const ALONE := "NFF SNT PHZ ENCR XLF QNZA QNZZVG URYY PBPX GVG GVGF FRK PUVAX FCVP NANY NAHF CBB CRR OHGG XVYY"

static func _turn(s: String) -> String:
	var out := ""
	for c in s:
		out += c if c == " " else char(65 + (c.unicode_at(0) - 65 + 13) % 26)
	return out

## What's wrong with it, in words, or "" if it will do.
static func wrong(s: String) -> String:
	if s.length() < LEAST:
		return "It needs at least 3 letters"
	if s.length() > MOST or Prefs.clean(s) != s:
		return "That won't fit. Try another"
	if Array(s.split("")).filter(func(c): return c >= "0" and c <= "9").size() > DIGITS:
		return "Only 3 numbers, so nobody shares a phone number or birthday"
	if not Array(s.split("")).any(func(c): return c >= "A" and c <= "Z"):
		return "It needs some letters"
	return "Let's pick something else" if _rude(s) else ""

static func _rude(s: String) -> bool:
	var plain := ""
	for c in s:
		plain += SWAPS.get(c, c)
	var runs := RegEx.create_from_string("(.)\\1{2,}")      # letters held down to sneak past
	for t in [s, plain, runs.sub(plain, "$1", true), runs.sub(plain, "$1$1", true)]:
		var joined: String = t.replace(" ", "")
		for w in _turn(ANYWHERE).split(" "):
			if w in joined:
				return true
		for w in _turn(ALONE).split(" "):
			if w == joined or w in t.split(" "):
				return true
	return false

static var seen := {}          # answers already worked out: names are shown many times a second

## Always fit to show. The same bad name always turns into the same number.
static func safe(s: Variant) -> String:
	var n := Prefs.clean(str(s).left(40))
	if not seen.has(n):
		if seen.size() > 200:
			seen.clear()
		seen[n] = n if wrong(n) == "" else "DINO %d" % (absi(n.hash()) % 90 + 10)
	return seen[n]

## A game on the wifi is called after its host.
static func room(s: String) -> String:
	return safe(s.trim_suffix("'S GAME")) + "'S GAME"
