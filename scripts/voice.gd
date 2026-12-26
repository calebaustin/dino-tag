class_name VoiceChat
extends Node
## Team voice over the local wifi. The microphone is only on during a wifi game, and nothing is ever saved.
## Speech goes out as 16 kHz mono, one byte a sample, in 40 ms pieces. Who gets it is decided in main.gd.

signal spoke(piece: PackedByteArray)      # a piece of your own speech, ready to send
const RATE := 16000
const PIECE := 640
enum { OFF, OPEN, HOLD }                  # Prefs.voice: silent both ways, open microphone, hold a key to talk

var mic_on := false
var trouble := ""             # why the microphone isn't working, for the lobby
var held := false             # the talk key is down
var sending := false
var fake := PackedVector2Array()   # tests: use this instead of a microphone
var fake_at := 0
var talkers := {}             # id -> {out: AudioStreamPlayer, play, last}
var pile := PackedFloat32Array()
var before := PackedByteArray()    # the piece just before you started, so first sounds aren't clipped
var hang := 0.0
var hush_level := 0.004       # how loud the room is when nobody talks
var gain := 1.5
var acc := 0.0
var acc_n := 0
var frac := 0.0
static var loud := PackedVector2Array()    # byte -> sound, worked out once

static func table() -> PackedVector2Array:
	if loud.is_empty():
		for i in 256:
			var v := (i - 128) / 127.0
			loud.append(Vector2.ONE * v * absf(v))
	return loud

## Loudness is squashed with a square root, so quiet speech keeps its detail in one byte.
static func pack(s: PackedFloat32Array, k: float) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(s.size())
	for i in s.size():
		var v := clampf(s[i] * k, -1.0, 1.0)
		b[i] = 128 + roundi((sqrt(v) if v >= 0.0 else -sqrt(-v)) * 127.0)
	return b

static func unpack(b: PackedByteArray) -> PackedVector2Array:
	var t := table()
	var o := PackedVector2Array()
	o.resize(b.size())
	for i in b.size():
		o[i] = t[b[i]]
	return o

func _ready() -> void:
	get_tree().on_request_permissions_result.connect(func(what: String, ok: bool):
		if what.ends_with("RECORD_AUDIO"):
			trouble = "" if ok else "microphone not allowed"
			if ok and mic_on:
				_open())

## Called every frame with whether we are in a wifi game with voice switched on.
func listen(on: bool) -> void:
	if on == mic_on:
		return
	mic_on = on
	trouble = ""
	if on:
		if fake.is_empty():
			_open()
	else:
		sending = false
		pile.clear()
		for id in talkers.keys():
			_drop(id)
		if fake.is_empty() and has_mic():
			AudioServer.set_input_device_active(false)

static func has_mic() -> bool:
	return OS.has_feature("android") or OS.has_feature("windows")

func _open() -> void:
	if not has_mic():
		trouble = "no microphone"
		return
	if OS.has_feature("android") and not OS.request_permission("android.permission.RECORD_AUDIO"):
		trouble = "waiting for permission"
		return
	trouble = "" if AudioServer.set_input_device_active(true) == OK else "no microphone"

func _process(delta: float) -> void:
	hang = maxf(0.0, hang - delta)
	if not mic_on:
		return
	var rate := float(RATE)
	var got := PackedVector2Array()
	if not fake.is_empty():
		var n := int(delta * RATE + randf())
		for i in n:
			got.append(fake[(fake_at + i) % fake.size()])
		fake_at += n
	elif trouble == "":
		var n := AudioServer.get_input_frames_available()
		if n > 0:
			got = AudioServer.get_input_frames(n)
		rate = AudioServer.get_input_mix_rate()
	_take(got, rate)

## Averages the microphone down to 16 kHz and cuts it into pieces.
func _take(got: PackedVector2Array, rate: float) -> void:
	var step := RATE / rate
	for f in got:
		acc += (f.x + f.y) * 0.5
		acc_n += 1
		frac += step
		if frac >= 1.0:
			frac -= 1.0
			pile.append(acc / acc_n)
			acc = 0.0
			acc_n = 0
	while pile.size() >= PIECE:
		var s := pile.slice(0, PIECE)
		pile = pile.slice(PIECE)
		_piece(s)

func _piece(s: PackedFloat32Array) -> void:
	var sum := 0.0
	for v in s:
		sum += v * v
	var level := sqrt(sum / s.size())
	hush_level = minf(level, hush_level) if level < hush_level else lerpf(hush_level, minf(level, 0.03), 0.004)
	# while a teammate is talking, only a clear voice opens the microphone, so their voice doesn't echo back
	var bar := maxf(0.008, hush_level * 3.0) * (2.5 if anyone() else 1.0)
	var open := held if Prefs.voice == HOLD else level > bar
	if open:
		hang = 0.12 if Prefs.voice == HOLD else 0.4
		if level > bar:
			gain = lerpf(gain, clampf(0.16 / level, 1.0, 6.0), 0.06)      # even out quiet and loud microphones
	var was := sending
	sending = open or hang > 0.0
	var b := pack(s, gain)
	if sending:
		if not was and not before.is_empty():
			spoke.emit(before)
		spoke.emit(b)
	before = b

## Plays a teammate's speech.
func hear(id: int, b: PackedByteArray) -> void:
	if b.size() != PIECE or not mic_on:
		return
	var now := Time.get_ticks_msec() * 0.001
	if not talkers.has(id):
		var g := AudioStreamGenerator.new()
		g.mix_rate = RATE
		g.buffer_length = 0.5
		var o := AudioStreamPlayer.new()
		o.stream = g
		o.volume_db = 3.0
		add_child(o)
		o.play()
		talkers[id] = {"out": o, "play": o.get_stream_playback(), "last": -9.0, "room": 0}
		talkers[id].room = talkers[id].play.get_frames_available()
	var t: Dictionary = talkers[id]
	var waiting: int = t.room - t.play.get_frames_available()
	if now - t.last > 0.3 or waiting < 160:      # a short cushion against wifi hiccups
		var quiet := PackedVector2Array()
		quiet.resize(1280)
		t.play.push_buffer(quiet)
	t.last = now
	if waiting < RATE * 0.3 and t.play.can_push_buffer(PIECE):      # too far behind: skip ahead
		t.play.push_buffer(unpack(b))

func _drop(id: int) -> void:
	if talkers.has(id):
		talkers[id].out.queue_free()
		talkers.erase(id)

func talking(id: int) -> bool:
	return talkers.has(id) and Time.get_ticks_msec() * 0.001 - float(talkers[id].last) < 0.3

func anyone() -> bool:
	return talkers.keys().any(talking)

## For the lobby and settings.
func status() -> String:
	if Prefs.voice == OFF:
		return "off"
	if trouble != "":
		return trouble
	return "hold V to talk" if Prefs.voice == HOLD else "microphone on"
