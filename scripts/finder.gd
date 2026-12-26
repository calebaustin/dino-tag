class_name Finder
extends Node
## Finds games on the local wifi, so nobody has to type an address.
## Headsets often drop wifi broadcasts, so besides broadcasting we also ask each address on the network directly.

const PORT := 47771
const ASK := "DINOTAG?2"
const REPLY := "DINOTAG!2|"
var udp: PacketPeerUDP
var hosting := false
var room := ""
var count := 1
var game_id := str(randi())
var found := {}      # ip -> {room, count, seen}
var timer := 0.0

func start_host(name_: String) -> bool:
	stop()
	udp = PacketPeerUDP.new()
	room = name_
	hosting = true
	return udp.bind(PORT) == OK

func start_search() -> void:
	stop()
	udp = PacketPeerUDP.new()
	udp.bind(0)
	udp.set_broadcast_enabled(true)
	hosting = false

func stop() -> void:
	if udp:
		udp.close()
	udp = null
	found.clear()
	timer = 0.0

func _process(delta: float) -> void:
	if udp == null:
		return
	while udp.get_available_packet_count() > 0:
		var msg := udp.get_packet().get_string_from_utf8()
		var ip := udp.get_packet_ip()
		if hosting and msg == ASK:
			udp.set_dest_address(ip, udp.get_packet_port())
			udp.put_packet((REPLY + room + "|" + str(count) + "|" + game_id).to_utf8_buffer())
		elif not hosting and msg.begins_with(REPLY):
			var bits := msg.split("|")
			if bits.size() >= 4:
				found[ip] = {"room": bits[1].left(20), "count": int(bits[2]), "id": bits[3].left(12), "seen": Time.get_ticks_msec()}
	if hosting:
		return
	timer -= delta
	if timer <= 0.0:
		timer = 1.5
		_ask("255.255.255.255")
		_ask("127.0.0.1")
		for a in IP.get_local_addresses():
			if a.count(".") == 3 and (a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172.")):
				var base := a.get_slice(".", 0) + "." + a.get_slice(".", 1) + "." + a.get_slice(".", 2) + "."
				for i in range(1, 255):
					_ask(base + str(i))
		for ip in found.keys():
			if Time.get_ticks_msec() - found[ip].seen > 6000:
				found.erase(ip)

func _ask(ip: String) -> void:
	udp.set_dest_address(ip, PORT)
	udp.put_packet(ASK.to_utf8_buffer())
