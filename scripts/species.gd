class_name Species
extends RefCounted
## The numbers to tweak when a dino feels too strong or too weak.
## speed = m/s, eye = how tall you feel, reach = how close a claw must get to tag. bars = what the picker shows (0-5).
const RAPTOR := 0
const TRIKE := 1
const PTERA := 2
const REX := 3
const LIST := [
	{"file": "raptor", "name": "RAPTOR", "move": "POUNCE", "hint": "Trigger: leap where you look",
		"speed": 6.2, "accel": 16.0, "eye": 1.6, "reach": 0.62, "arm": 1.35, "cool": 2.5, "gravity": 16.0, "bars": [4, 2, 4]},
	{"file": "trike", "name": "TRICERATOPS", "move": "CHARGE", "hint": "Trigger: charge and knock dinos away",
		"speed": 4.9, "accel": 9.0, "eye": 1.35, "reach": 0.8, "arm": 1.4, "cool": 4.5, "gravity": 18.0, "bars": [2, 3, 3]},
	{"file": "ptera", "name": "PTERANODON", "move": "FLY", "hint": "Flap your arms. Only flyers tag flyers",
		"speed": 5.2, "accel": 9.0, "eye": 1.45, "reach": 0.8, "arm": 1.5, "cool": 0.45, "gravity": 14.0, "bars": [5, 3, 5]},
	{"file": "rex", "name": "T-REX", "move": "STOMP", "hint": "Trigger: stomp slows dinos nearby",
		"speed": 5.3, "accel": 7.0, "eye": 2.65, "reach": 1.1, "arm": 1.8, "cool": 6.0, "gravity": 18.0, "bars": [3, 5, 2]},
]
const AIR_SPEED := 9.5
const RED := Color("ff2d1c")
const RED_SKIN := Color("d8301c")     # the same two, toned down for painting hides
const GREEN_SKIN := Color("5a9c48")
const GREEN := Color("49e052")
static func of(i: int) -> Dictionary:
	return LIST[clampi(i, 0, LIST.size() - 1)]
