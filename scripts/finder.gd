class_name Finder
extends Node
## Finds games on the local wifi, so nobody has to type an address.
## Headsets often drop wifi broadcasts, so besides broadcasting we also ask each address nearby directly.
## Games on another version are found too, so the menu can say who needs to update.

const PORT := 47771            # hosts listen here
const EAR := 47772             # searchers listen here, so a host can call out to them
const PROTO := 8               # raise this when versions can no longer play together
const OLDER := [2, 3, 4, 5, 6, 7]
const PACE := 700.0            # addresses asked per second; a big burst gets dropped by wifi
var udp: PacketPeerUDP
var hosting := false
var listening := false         # the host's port opened properly
var room := ""
var count := 1
var game_id := str(randi())
var found := {}      # ip -> {room, count, id, proto, seen}
var odd_version := -99999      # when a device on another version last looked for us (ms)
var askers := {}               # ip -> [last asked in our version (ms), how often in an old one]
var searched := 0.0            # seconds since this search began
var timer := 0.0
var queue := PackedStringArray()
var owed := 0.0
var sweeps := 0
var rest := 0.0

## This device's own wifi addresses, the likeliest one first.
static func mine() -> PackedStringArray:
	return sort_mine(IP.get_local_addresses())

static func sort_mine(all: PackedStringArray) -> PackedStringArray:
	var out := [[], [], []]
	for a in all:
		var b := a.split(".")
		if b.size() != 4:
			continue
		if b[0] == "192" and b[1] == "168":
			out[0].append(a)
		elif b[0] == "10":
			out[1].append(a)
		elif b[0] == "172" and int(b[1]) >= 16 and int(b[1]) <= 31:
			out[2].append(a)
	return PackedStringArray(out[0] + out[1] + out[2])

## Everyone who could be on the same wifi. Mesh routers spread devices over four blocks of addresses, not one.
static func neighbours(a: String) -> PackedStringArray:
	var b := a.split(".")
	var third := int(b[2])
	var blocks := [third]
	for i in 4:
		if (third & ~3) + i != third:
			blocks.append((third & ~3) + i)
	var out := PackedStringArray()
	for t in blocks:
		for i in range(1, 255):
			out.append("%s.%s.%d.%d" % [b[0], b[1], t, i])
	return out

## The short code a host reads out: the last two numbers of the address.
static func code() -> String:
	var m := mine()
	return "" if m.is_empty() else m[0].get_slice(".", 2) + "." + m[0].get_slice(".", 3)

## Turns a typed code back into an address, or "" if it can't be one. A whole address works too.
static func address(typed: String, me: String) -> String:
	var b := typed.split(".")
	for n in b:
		if not n.is_valid_int() or int(n) < 0 or int(n) > 255 or n.length() > 3:
			return ""
	if b.size() == 4:
		return typed
	if b.size() == 2 and me != "":
		return "%s.%s.%s" % [me.get_slice(".", 0), me.get_slice(".", 1), typed]
	return ""

func start_host(name_: String) -> bool:
	stop()
	room = name_
	hosting = true
	return _open()

func start_search() -> void:
	stop()
	hosting = false
	_open()

func _open() -> bool:
	udp = PacketPeerUDP.new()
	# broadcasting is switched on for hosts too: on a headset that also lets broadcasts in
	udp.set_broadcast_enabled(true)
	if hosting:
		listening = udp.bind(PORT, "0.0.0.0") == OK
		return listening
	if udp.bind(EAR, "0.0.0.0") != OK:
		udp.bind(0, "0.0.0.0")
	return true

func stop() -> void:
	if udp:
		udp.close()
	udp = null
	found.clear()
	queue.clear()
	timer = 0.0
	searched = 0.0
	sweeps = 0
	rest = 0.0
	owed = 0.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and udp:      # a headset that slept may have lost its connection
		udp.close()
		_open()

func _process(delta: float) -> void:
	if udp == null:
		return
	while udp.get_available_packet_count() > 0:
		_got(udp.get_packet().get_string_from_utf8(), udp.get_packet_ip(), udp.get_packet_port())
	timer -= delta
	if hosting:
		if timer <= 0.0:
			timer = 2.0
			if not listening:
				udp.close()
				_open()
			for a in _shouts():
				_send(_reply(), a, EAR)
		return
	searched += delta
	if timer <= 0.0:
		timer = 1.0
		for a in _shouts() + PackedStringArray(["127.0.0.1"]) + PackedStringArray(found.keys()):
			_ask(a, true)
		if Prefs.last_host != "":
			_ask(Prefs.last_host, true)
		for ip in found.keys():
			if Time.get_ticks_msec() - found[ip].seen > 6000:
				found.erase(ip)
	if queue.is_empty():
		rest -= delta
		if rest <= 0.0:
			for a in mine():
				queue.append_array(neighbours(a))
			queue.reverse()      # taken from the end
			sweeps += 1
			rest = 1.0
			owed = 0.0
	else:
		owed = minf(owed + delta * PACE, 40.0)
		while owed >= 1.0 and not queue.is_empty():
			owed -= 1.0
			var to := queue[-1]
			queue.remove_at(queue.size() - 1)
			_ask(to, sweeps % 3 == 0)

func _shouts() -> PackedStringArray:
	var out := PackedStringArray(["255.255.255.255"])
	for a in mine():
		out.append(a.substr(0, a.rfind(".")) + ".255")
	return out

func _reply() -> String:
	return "DINOTAG!%d|%s|%d|%s" % [PROTO, room, count, game_id]

func _got(msg: String, ip: String, port: int) -> void:
	if hosting and msg.begins_with("DINOTAG?"):
		var now := Time.get_ticks_msec()
		var who: Array = askers.get_or_add(ip, [-99999, 0])
		if msg == "DINOTAG?%d" % PROTO:
			who[0] = now
			_send(_reply(), ip, port)
		elif msg == "DINOTAG?4" or msg == "DINOTAG?5":      # versions 1.7 and 1.8 understand this, and tell them to update
			_send(_reply(), ip, port)
			if now - who[0] > 10000:
				odd_version = now
		elif now - who[0] > 10000:      # up-to-date searchers ask in old versions' words as well, so ignore those
			who[1] += 1
			if who[1] == 4 and OS.get_cmdline_user_args().has("--log"):
				print("ODD VERSION nearby ", ip)
			if who[1] >= 4:
				odd_version = now
	elif not hosting and msg.begins_with("DINOTAG!"):
		var bits := msg.split("|")
		if bits.size() >= 4:
			found[ip] = {"room": bits[1].left(20), "count": int(bits[2]), "id": bits[3].left(12), "proto": int(bits[0].trim_prefix("DINOTAG!")), "seen": Time.get_ticks_msec()}

func _ask(ip: String, older: bool) -> void:
	_send("DINOTAG?%d" % PROTO, ip, PORT)
	if older:
		for v in OLDER:
			_send("DINOTAG?%d" % v, ip, PORT)

func _send(msg: String, ip: String, port: int) -> void:
	udp.set_dest_address(ip, port)
	udp.put_packet(msg.to_utf8_buffer())
