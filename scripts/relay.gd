class_name Relay
extends MultiplayerPeerExtension
## Online play. Everyone connects out to a small meeting place (online/worker.js), which passes messages straight between them.
## A room is private, needing its five-letter code, unless the host puts it on the list of open games. No names or messages are stored there.

const LETTERS := "BCDFGHJKLMNPQRSTVWXZ"      # no vowels, so a code never spells a word
const BUNDLE := 80             # thousandths of a second between messages. Everything said in that time travels together, because the free plan counts messages, not bytes
const PLACE := "res://place.txt"      # the address of our meeting place. Not in the public code; no file means online play is off
const CROWDED := 48000        # bytes waiting to go out; past this, movement updates are skipped rather than queued

var ws := WebSocketPeer.new()
var status := MultiplayerPeer.CONNECTION_CONNECTING
var hosting := false
var me := 0
var code := ""
var why := ""                 # what went wrong, in words
var to := 0
var mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE
var channel := 0
var inbox := []               # [from, bytes]
var out := PackedByteArray()
var there := {}
var closing := false
var next_send := 0
var sent := 0                  # messages out. The free plan allows so many a day, so the tests keep an eye on it

static func place() -> String:
	var s := FileAccess.get_file_as_string(PLACE).strip_edges() if FileAccess.file_exists(PLACE) else ""
	return s if s.begins_with("wss://") else ""

static func good(s: String) -> bool:
	return s.length() == 5 and Array(s.split("")).all(func(c): return c in LETTERS)

func open(place: String, room := "") -> Error:
	hosting = room == ""
	code = room
	ws.inbound_buffer_size = 1 << 19
	ws.outbound_buffer_size = 1 << 19
	ws.max_queued_packets = 4096
	ws.heartbeat_interval = 4.0        # notices when our own connection has died
	return ws.connect_to_url("%s/%s?v=%d" % [place.trim_suffix("/"), "host" if hosting else "join/" + room, Finder.PROTO])

func _poll() -> void:
	if status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	if not out.is_empty() and ws.get_ready_state() == WebSocketPeer.STATE_OPEN and Time.get_ticks_msec() >= next_send:
		next_send = Time.get_ticks_msec() + BUNDLE
		ws.send(out)
		sent += 1
		out = PackedByteArray()
	ws.poll()
	while ws.get_available_packet_count() > 0:
		_read(ws.get_packet())
	if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		why = {4000: "That game is full or already playing", 4001: "No game has that code. Check it with your friend", 4002: "The host closed the game", 4003: "That game has a different version. Everyone needs to update"}.get(ws.get_close_code(), "Online play is busy, or your internet is off. Same wifi still works!")
		if me > 0 and ws.get_close_code() != 4002:       # we were in, and then we weren't
			why = "You lost touch with the game"
		_end()

## Frames are any number of [who it's from, length (2 bytes), bytes]. From 0 is the meeting place itself.
func _read(b: PackedByteArray) -> void:
	var i := 0
	while i + 3 <= b.size():
		var from := b[i]
		var n := b.decode_u16(i + 1)
		if i + 3 + n > b.size():
			return
		var body := b.slice(i + 3, i + 3 + n)
		i += 3 + n
		if from == 0:
			_news(body)
		elif there.has(from):
			inbox.append([from, body])

func _news(b: PackedByteArray) -> void:
	if b.size() < 2:
		return
	match b[0]:
		1:       # welcome: your number, how many others, their numbers, the room's code
			me = b[1]
			code = b.slice(3 + b[2]).get_string_from_ascii()
			status = MultiplayerPeer.CONNECTION_CONNECTED
			for k in b[2]:
				_arrive(b[3 + k])
		2: _arrive(b[1])
		3:
			if there.erase(int(b[1])):
				inbox = inbox.filter(func(m): return m[0] != b[1])
				emit_signal("peer_disconnected", int(b[1]))

func _arrive(id: int) -> void:
	if id != me and not there.has(id):
		there[id] = true
		emit_signal("peer_connected", id)

func _end() -> void:
	status = MultiplayerPeer.CONNECTION_DISCONNECTED
	for id in there.keys():
		there.erase(id)
		emit_signal("peer_disconnected", id)
	inbox.clear()
	out = PackedByteArray()

func _put_packet_script(b: PackedByteArray) -> Error:
	if status != MultiplayerPeer.CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	if b.size() > 60000:
		return ERR_OUT_OF_MEMORY
	if mode != MultiplayerPeer.TRANSFER_MODE_RELIABLE and ws.get_current_outbound_buffered_amount() + out.size() > CROWDED:
		return OK
	for id in there:
		if to == 0 or to == id or (to < 0 and id != -to):
			var h := PackedByteArray([id, 0, 0])
			h.encode_u16(1, b.size())
			out.append_array(h)
			out.append_array(b)
	return OK

func _get_packet_script() -> PackedByteArray:
	return inbox.pop_front()[1] if not inbox.is_empty() else PackedByteArray()

func _get_available_packet_count() -> int:
	return inbox.size()

func _get_packet_peer() -> int:
	return inbox[0][0] if not inbox.is_empty() else 0

func _get_packet_channel() -> int:
	return 0

func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return MultiplayerPeer.TRANSFER_MODE_RELIABLE

func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
	return status

func _get_unique_id() -> int:
	return me if me > 0 else (1 if hosting else 2)

func _is_server() -> bool:
	return hosting

func _is_server_relay_supported() -> bool:
	return false       # the meeting place already lets players reach each other directly

func _get_max_packet_size() -> int:
	return 60000

func _set_target_peer(id: int) -> void:
	to = id

func _set_transfer_mode(m: MultiplayerPeer.TransferMode) -> void:
	mode = m

func _get_transfer_mode() -> MultiplayerPeer.TransferMode:
	return mode

func _set_transfer_channel(c: int) -> void:
	channel = c

func _get_transfer_channel() -> int:
	return channel

func _set_refuse_new_connections(_no: bool) -> void:
	pass

func _is_refusing_new_connections() -> bool:
	return false

func _close() -> void:
	if status != MultiplayerPeer.CONNECTION_DISCONNECTED:
		if not out.is_empty() and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			ws.send(out)
		ws.close()
		ws.poll()
		status = MultiplayerPeer.CONNECTION_DISCONNECTED
		there.clear()
		inbox.clear()

## Host only: puts this room on the list of open games, or takes it off. It drops off by itself unless it's said again.
func list_me(open_: bool, size: int, kind: int, map: int) -> void:
	if hosting and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		out.append_array(PackedByteArray([0, 5, 0, 2, int(open_), size, kind, map]))

## Host only: shows someone the door.
func _disconnect_peer(id: int, _force: bool) -> void:
	if hosting and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		out.append_array(PackedByteArray([0, 1, 0, id]))
