class_name Sfx
extends Node3D
var pool: Array[AudioStreamPlayer3D] = []
var flat: AudioStreamPlayer
var amb: AudioStreamPlayer
var streams := {}
var next := 0

## Game sounds have their own volume, so turning them down never hides your friends' voices.
static func set_loud() -> void:
	var b := AudioServer.get_bus_index("Game")
	if b < 0:
		AudioServer.add_bus()
		b = AudioServer.bus_count - 1
		AudioServer.set_bus_name(b, "Game")
	AudioServer.set_bus_volume_db(b, linear_to_db(maxf(0.01, Prefs.loud / 4.0)))
	AudioServer.set_bus_mute(b, Prefs.loud == 0)

func _ready() -> void:
	set_loud()
	for f in ["tag", "shift", "beep", "go", "win", "lose", "whoosh", "stomp", "flap", "step", "rustle", "heart", "click", "sprint", "charge", "lunge", "crash", "ring", "medal", "bounce", "smash"] + _dino_files():
		streams[f] = load("res://sounds/%s.wav" % f)
	for i in 22:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 7.0
		p.max_distance = 45.0
		p.bus = "Game"
		add_child(p)
		pool.append(p)
	flat = AudioStreamPlayer.new()
	flat.max_polyphony = 4
	flat.bus = "Game"
	add_child(flat)
	amb = AudioStreamPlayer.new()
	amb.volume_db = -9
	amb.bus = "Game"
	add_child(amb)

const WHO := ["raptor", "trike", "ptera", "rex"]
const FIT := [1.18, 0.92, 1.4, 0.72]      # shifts an unlocked roar to suit each dino's size

static func _dino_files() -> Array:
	var out := []
	for w in WHO:
		for k in ["roar1", "roar2", "roar3", "growl", "move", "breath", "step1", "step2"]:
			out.append(w + "_" + k)
	for k in Skins.CALL_FILES:
		if k != "":
			out.append("call_" + k)
	return out

## A dino's roar, never the same twice in a row; or the roar its player has unlocked.
var last_roar := {}
func roar(id: int, sp: int, call_: int, pos: Vector3, db := 0.0) -> void:
	if call_ > 0:
		voice(id, "call_" + Skins.CALL_FILES[call_], pos, FIT[sp], db)
		return
	var n: int = [1, 2, 3].filter(func(i): return i != last_roar.get(sp, 0)).pick_random()
	last_roar[sp] = n
	voice(id, "%s_roar%d" % [WHO[sp], n], pos, 1.0, db)

func own(kind: String, id: int, sp: int, pos: Vector3, db := 0.0) -> void:
	voice(id, "%s_%s" % [WHO[sp], kind], pos, 1.0, db)

func step(sp: int, pos: Vector3, db := 0.0) -> void:
	at("%s_step%d" % [WHO[sp], randi_range(1, 2)], pos, randf_range(0.94, 1.06), db)

## The background sound of a map.
func place(kind: int) -> void:
	amb.stream = load("res://sounds/%s.wav" % ["jungle", "volcano", "frost", "bedroom"][kind])
	amb.play()

func at(sound: String, pos: Vector3, pitch := 1.0, db := 0.0) -> void:
	var p := pool[next]
	next = (next + 1) % pool.size()
	p.stream = streams[sound]
	p.global_position = pos
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.volume_db = db
	p.play()

var voices := {}      # who is roaring -> which player, so a new roar cuts off their last one

func voice(id: int, sound: String, pos: Vector3, pitch := 1.0, db := 0.0) -> void:
	var old = voices.get(id)
	if old and old[0].playing and old[0].stream == old[1]:
		old[0].stop()
	var p := pool[next]
	at(sound, pos, pitch, db)
	voices[id] = [p, p.stream]

func ui(sound: String, pitch := 1.0, db := -4.0) -> void:
	flat.stream = streams[sound]
	flat.pitch_scale = pitch
	flat.volume_db = db
	flat.play()
