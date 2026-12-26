class_name Sfx
extends Node3D
var pool: Array[AudioStreamPlayer3D] = []
var flat: AudioStreamPlayer
var amb: AudioStreamPlayer
var streams := {}
var next := 0

func _ready() -> void:
	for f in ["roar", "roar_raptor", "roar_ptera", "roar_rex", "tag", "shift", "beep", "go", "win", "lose", "whoosh", "stomp", "flap", "step", "rustle", "heart", "click"]:
		streams[f] = load("res://sounds/%s.wav" % f)
	for i in 18:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 7.0
		p.max_distance = 45.0
		add_child(p)
		pool.append(p)
	flat = AudioStreamPlayer.new()
	flat.max_polyphony = 4
	add_child(flat)
	amb = AudioStreamPlayer.new()
	amb.volume_db = -9
	add_child(amb)

## The background sound of a map.
func place(kind: int) -> void:
	amb.stream = load("res://sounds/%s.wav" % ["jungle", "volcano", "frost"][kind])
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
