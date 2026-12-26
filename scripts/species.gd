class_name Species
extends RefCounted
## The numbers to tweak when a dino feels too strong or too weak.
## speed = m/s, eye = how tall you feel, reach = how close a claw must get to tag. bars = what the picker shows (0-5).
const RAPTOR := 0
const TRIKE := 1
const PTERA := 2
const REX := 3
const LIST := [
	{"file": "raptor", "name": "RAPTOR", "move": "SPRINT", "ability": "SPRINT", "hint": "Hold trigger: sprint until you tire",
		"speed": 6.2, "accel": 16.0, "eye": 1.6, "reach": 0.62, "arm": 1.35, "cool": 0.6, "gravity": 16.0, "bars": [5, 2, 4]},
	{"file": "trike", "name": "TRICERATOPS", "move": "CHARGE", "ability": "FULL CHARGE", "hint": "Trigger: charge until you hit a wall",
		"speed": 4.9, "accel": 9.0, "eye": 1.35, "reach": 0.8, "arm": 1.4, "cool": 3.0, "gravity": 18.0, "bars": [2, 3, 3]},
	{"file": "ptera", "name": "PTERANODON", "move": "FLY", "ability": "FLIGHT", "hint": "Flap your arms. Only flyers tag flyers",
		"speed": 5.2, "accel": 9.0, "eye": 1.45, "reach": 0.8, "arm": 1.5, "cool": 0.45, "gravity": 14.0, "bars": [5, 3, 5]},
	{"file": "rex", "name": "T-REX", "move": "LUNGE", "ability": "CHARGED LUNGE", "hint": "Hold trigger, let go to lunge",
		"speed": 5.3, "accel": 7.0, "eye": 2.65, "reach": 1.1, "arm": 1.8, "cool": 1.2, "gravity": 18.0, "bars": [3, 5, 3]},
]
const AIR_SPEED := 9.5
# Signature moves
const SPRINT_SPEED := 9.0      # raptor, m/s
const SPRINT_SECS := 3.0       # how long a full breath lasts
const BREATH_SECS := 4.0       # to get it all back
const LUNGE_SECS := 0.7        # T-Rex: hold this long for the longest lunge
const CHARGE_SPEED := 11.5     # triceratops, m/s
const CHARGE_STEER := 0.35     # radians a second; low enough that a charge always ends at a wall
const CRASH_SECS := 0.9        # dazed after hitting something
const RED := Color("ff2d1c")
const RED_SKIN := Color("d8301c")     # the same two, toned down for painting hides
const GREEN_SKIN := Color("5a9c48")
const TINT := [0.68, 0.72, 0.72, 0.9]    # how much of its own colour each dino gives up for its team's; the purple T-Rex needs the most
const GREEN := Color("49e052")
static func of(i: int) -> Dictionary:
	return LIST[clampi(i, 0, LIST.size() - 1)]
