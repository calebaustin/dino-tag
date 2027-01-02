extends Node3D
## Dino Tag +: hide and seek with tag. Red dinos seek, green dinos hide, caught dinos turn red.
## Runs the menus, wifi, rounds and scoring. The host decides who is caught and keeps the clock.

enum Phase {LOBBY, HIDE, SEEK, RESULTS, GRID, RACE}
const PORT := 47770
const MAX_PLAYERS := 6       # people and CPU players together. The CPU seeker is one more dino on top
const CPU_NAMES := ["SPIKE", "ZIPP", "TAZ", "FERN", "BOOMER"]
const ROUND := 180.0
const HIDE_TIME := 15.0
const SEEKER_BOT := -9
const HOME := Vector3(-1.0, 0, 12.8)          # where you stand on the home screen
const STAGE := Vector3(3.4, 0, 11.9)          # where the dinos show off
const VERSION := "3.1"
const WITH_CONTROLS := ["school_pause", "home", "host", "wait", "joining", "rules", "pause"]      # screens with the controls card beside them

var phase: int = Phase.LOBBY
var clock := 0.0
var roster := {}     # id -> {slot, name, x, z}   computer dinos have negative ids
var seekers := {}    # id -> true
var stats := {}      # id -> {caught, hid, wins, first}
var winner := ""
var dinos := {}      # id -> Dino
var my_id := 1
var online := false
var room := ""
var cpu_seeker := true
var dome := 4             # how many players the host wants; CPU players fill the places people don't
var i_seek := false       # solo: which side you picked
var turns := {}           # who has already been the first seeker

var player: Player
var menu: VRPanel
var card: VRPanel
var finder: Finder
var sfx: Sfx
var land: Land
var lands := {}               # maps already set up, so going back to one is instant
var pick := Land.JUNGLE       # what the host chose; can be Land.RANDOM
var last_map := -1            # where the last round was
var moving := false
var maps_back := "host"
var skins_back := "home"
var skin_of := 0             # whose skins the skins page shows, and which one you're looking at
var skin_look := 0
var box: Unbox               # the Dino Boxes page
var box_back := "home"
var inside_tier := 0
var shelf_at := 0            # which page of the shelf
var shelf_for := []          # the shelf and dino that page belongs to
var shelf := "skins"          # which tab of the locker is open
var trial: Trial
var school: School             # set while learning the moves
var trial_map := 0
var trial_sp := 0
var trial_news := {}
var pointer: Pointer
var halted := false           # solo play holds still while the menu is open or the headset is busy
var away := false             # the headset's own menu is in front
var place := ""               # where online games meet; empty means it's off in this version
var rooms: Rooms              # the list of open games
var open_page := 0
var lob := new_lob()          # what the host tells everyone about the lobby
var my_vote := [-1, -1]       # the game and map you'd like next
var want_open := false
var start_t := -1.0           # host: counting down to a start
var list_t := 0.0
var here_t := 0.0
var alive := {}               # online: when we last heard from everyone, in ms
var last_frame := 0
var ears := {}                # who has voice on -> when they last said so, in ms
var ears_t := 0.0
var muted := {}
var mic := true               # your own microphone, while voice is on
var voice_back := "host"
var voice_was := ""
var maps_key := ""
var played := Game.TAG        # what the scores on show are for
var turned_t := 0.0           # how long you've been facing away from the menu
var net: Relay                # set while playing online
var game := Game.TAG          # what the host chose to play
var race_sp := 0              # the dino for a same-dino race
var race: Trial               # your own way round, while racing
var race_t := 0.0             # seconds since the start
var way := []                 # the course's checkpoints
var rigs := {}                # host: computer dinos' progress, id -> Trial
enum Game {TAG, SAME, WILD}
const GAMES := ["HIDE AND SEEK", "SAME DINO RACE", "WILD RACE"]
const RACE_MOST := 300.0      # nobody races longer than this
const RACE_LAST := 45.0       # once a person has finished, how long the rest get
var in_it := false            # played at least part of this round
var rivals := 0
var got_xp := 0
const WON_SECS := 5.0         # how long the winner shows before the scores
const GATHER := 10.0          # the countdown once every place has a person in it
const SILENT := 8.0           # online: nothing heard from someone for this long means they've gone
const AGAIN_WAIT := 30.0      # once someone presses Play Again, how long the others get
const TAP_WAIT := 0.8         # a new page ignores A and stray clicks for this long, so nobody skips it by accident
var won_t := 0.0
var voice: VoiceChat
var talk_key := ""
var page := ""
var page_t := 0.0             # how long it has been open
var first_go := false         # came straight from the first launch, so lessons lead into a round
var goal_from := {}           # quests and XP before this round
var goals: Goals              # the page that fills them in
var crew_key := ""
var send_t := 0.0
var sync_t := 0.0
var tag_t := 0.0
var nag_t := 0.0
var heart_t := 0.0
var refresh_t := 0.0
var shift_cd := 0.0
var last_beep := -1
var hud_key := ""
var list_key := ""
var join_wait := 0.0
var join_ip := ""
var join_name := ""
var join_tries := 0
var join_seen := false         # the search had found it, so it does exist
var join_note := ""
var note_t := 0.0
var let_in := false            # connected, but the host hasn't sent us the game yet
var place_in := 0.0
var args := {}
var typed := ""
var name_back := "home"       # where the name screen returns to
var stage_dino: DinoModel     # the dino showing off on the home screen
var stage_t := 0.0
var stage_fit := false
var stage_hat := []
var backdrop: MeshInstance3D
var aligned := false
var lobby_key := ""

func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Prefs.saving = args.is_empty()
	Prefs.load_all()
	VRPanel.theme_pick(Prefs.use.theme)
	if args.has("name"):
		Prefs.player_name = DinoId.safe(args.name)
	sfx = Sfx.new()
	add_child(sfx)
	_use_map(Land.JUNGLE)
	pick = int(args.map) if args.has("map") else Prefs.map
	if args.has("wear"):        # tests: put this skin on every dino
		Prefs.worn = [int(args.wear), int(args.wear), int(args.wear), int(args.wear)]
	voice = VoiceChat.new()
	voice.spoke.connect(_speak)
	add_child(voice)
	finder = Finder.new()
	add_child(finder)
	place = args.relay if args.has("relay") else Relay.place()
	rooms = Rooms.new(self)
	add_child(rooms)
	Tour.on = args.is_empty()
	Account.ask()
	player = Player.new()
	add_child(player)
	menu = VRPanel.new(Vector2i(1000, 1000), 1.55)
	add_child(menu)
	card = VRPanel.new(Vector2i(1000, 700), 1.4)
	add_child(card)
	player.menu_pressed.connect(_toggle_menu)
	player.clicked.connect(_on_click)
	player.go_on.connect(_go_on)
	player.faced.connect(_face_me)
	player.cycle.connect(_cycle)
	player.roared.connect(func():
		_fx.rpc(my_id, "roar", player.dino.global_position)
		_quest("roar"))
	pointer = Pointer.new()
	player.cam.add_child(pointer)
	multiplayer.peer_connected.connect(_peer_in)
	multiplayer.peer_disconnected.connect(_peer_out)
	multiplayer.connected_to_server.connect(_joined)
	multiplayer.connection_failed.connect(_no_answer)
	multiplayer.server_disconnected.connect(_host_gone)
	_start_xr()
	Screens.pc = not player.vr
	player.testing = args.has("auto") or args.has("shots") or args.has("rules") or args.has("moves") or args.has("jumps") or args.has("abilities")
	if not player.vr:
		player.setup_desktop()
		if OS.has_feature("windows") and args.is_empty() and Prefs.full:
			player.full_screen(true)
	Screens.controls(card, player.vr)
	player.autoplay = args.has("auto")
	_reset()
	if not Prefs.met and args.is_empty():
		_go("title")
	await get_tree().physics_frame
	await get_tree().physics_frame
	land.build_nav()
	if args.is_empty() or args.has("map"):
		for k in [Land.VOLCANO, Land.FROST, Land.BEDROOM]:
			Land.preload_map(k)
	_test_args()

# ---------------------------------------------------------------- maps

func _use_map(k: int) -> void:
	if land and land.kind == k:
		return
	if land:
		remove_child(land)
	if not lands.has(k):
		lands[k] = Land.new()
		lands[k].kind = k
	land = lands[k]
	add_child(land)
	sfx.place(k)
	Skins.in_jungle = k == Quests.MAP
	if args.has("log"):
		print("[%d] map %s" % [my_id, Land.NAMES[k]])

## Host: switch maps and work out where the computer players can walk.
func _move_to(k: int) -> void:
	_use_map(k)
	if land.nav.region.size.x == 0:
		await get_tree().physics_frame
		await get_tree().physics_frame
		land.build_nav()

func _choose_map(k: int) -> void:
	if moving or not _is_host() or _playing():
		return
	pick = k
	Prefs.map = k
	Prefs.save()
	if online and phase == Phase.LOBBY and k != Land.RANDOM and k != land.kind:      # everyone in the lobby moves there now
		moving = true
		await _move_to(k)
		moving = false
		_scatter()
		_push()
		for d in dinos.values():
			if d.owned:
				_spawn(d)
		menu.visible = false
	elif online:
		_push()
	_go("maps" if online and maps_back == "results" else maps_back)

## New random places for everyone.
func _scatter() -> void:
	for id in roster:
		roster[id].x = 99.0
		roster[id].z = 99.0
	for id in roster:
		var p := _random_spot()
		roster[id].x = p.x
		roster[id].z = p.y

func _start_xr() -> void:
	if not OS.has_feature("android"):
		return      # the computer version is always mouse and keyboard
	var xr := XRServer.find_interface("OpenXR")
	if xr and xr.is_initialized():
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		player.vr = true
		if 72.0 in xr.get_available_display_refresh_rates():
			xr.display_refresh_rate = 72.0
		xr.pose_recentered.connect(_face_me)
		xr.session_visible.connect(func(): _away(true))      # the headset's own menu came up over the game
		xr.session_focussed.connect(func(): _away(false))

func _away(on: bool) -> void:
	away = on
	player.away(on)

func _is_host() -> bool:
	return not online or multiplayer.is_server()

## Out in the dome between rounds, with no menu open.
func _roaming() -> bool:
	return online and not _playing() and page == "" and player.dino != null

func _playing() -> bool:
	return _hunting() or _racing()

func _hunting() -> bool:
	return phase == Phase.HIDE or phase == Phase.SEEK

func _racing() -> bool:
	return phase == Phase.GRID or phase == Phase.RACE

## The computer seeker only comes to hide and seek.
func _hunter() -> bool:
	return cpu_seeker and game == Game.TAG

# ---------------------------------------------------------------- who's here

func _add(id: int, who: String) -> void:
	var used := roster.keys().filter(func(i): return (i > 0) == (id > 0)).map(func(i): return roster[i].slot)   # people are numbered from 1
	var s := 0
	while s in used:
		s += 1
	var p := _random_spot()
	roster[id] = {"slot": s, "name": who if who != "" else "PLAYER %d" % (s + 1), "x": p.x, "z": p.y, "skins": Skins.look() if id == my_id else Skins.dressed() if id < 0 else Skins.clean([])}
	if not stats.has(id):
		stats[id] = {"caught": 0, "hid": 0.0, "wins": 0, "first": false}

func _drop(id: int) -> void:
	roster.erase(id)
	seekers.erase(id)
	stats.erase(id)

func _people() -> int:
	return roster.keys().filter(func(i): return i > 0).size()

## Players in the dome: what the host chose, but always room for everyone who joined, and never just one dino.
func _dome() -> int:
	return clampi(dome, maxi(_people(), 1 if _hunter() else 2), MAX_PLAYERS)

func _fill_cpu() -> void:
	var want := _dome() - _people()
	for i in CPU_NAMES.size():
		if i < want and not roster.has(-(i + 1)):
			_add(-(i + 1), CPU_NAMES[i])
		elif i >= want:
			_drop(-(i + 1))
	if _hunter() and not roster.has(SEEKER_BOT):
		_add(SEEKER_BOT, "HUNTER")
	elif not _hunter():
		_drop(SEEKER_BOT)

## A random open patch, away from everyone placed so far.
func _random_spot() -> Vector2:
	var best := Vector2(12, 0)
	var score := -1.0
	for i in 24:
		var a := randf() * TAU
		var r := sqrt(randf_range(49.0, 380.0))
		var p := Vector2(cos(a), sin(a)) * r
		if land.nav.region.size.x > 0:
			p = Vector2(land.open_near(p))
		var near := 30.0
		for o in roster.values():
			near = minf(near, p.distance_to(Vector2(o.x, o.z)))
		if near > score:
			score = near
			best = p
	return best

func _make_dino(id: int) -> Dino:
	var d := Dino.new()
	d.pid = id
	d.name = "Dino_%d" % id
	add_child(d)
	dinos[id] = d
	d.owned = id == my_id or (id < 0 and _is_host())
	d.first_person = id == my_id
	d.set_species([Species.REX, Species.TRIKE, Species.RAPTOR, Species.PTERA][absi(id) % 4] if id < 0 and id != SEEKER_BOT else (Species.REX if id == SEEKER_BOT else Species.RAPTOR), false)
	_spawn(d)
	d.ability_used.connect(func(k: String): _fx.rpc(d.pid, k, d.global_position))
	if d.pid == my_id:
		d.ability_used.connect(func(k: String): _quest("flap" if k == "takeoff" else k))
	d.stepped.connect(func():
		var leafy: bool = land.covered(d.global_position)
		d.leafy = leafy
		var vol := (-15.0 if d.pid == my_id else -4.0) + lerpf(-13.0, 2.0, clampf(d.noise * 1.4, 0.0, 1.0))
		if leafy:
			sfx.at("rustle", d.global_position + Vector3.UP, 1.0, vol - 1.0)
		sfx.step(d.species, d.global_position, vol + [2.0, 4.0, 2.0, 7.0][d.species]))
	d.breath.connect(func(strong: float):
		sfx.at("%s_breath" % Sfx.WHO[d.species], d.global_position + Vector3.UP * float(d.info().eye), 1.0, lerpf(-14.0, -6.0, strong) - (5.0 if d.pid == my_id else 0.0)))
	d.thud.connect(func(w: float):
		var big := d.species == Species.REX or d.species == Species.TRIKE
		sfx.at("stomp" if big else "step", d.global_position, 1.35 if big else 0.7, lerpf(-14.0, -3.0, w) + (0.0 if big else 4.0))
		if w > 0.45:
			_ring(d.global_position, 2.6 if big else 1.6)
		if d.pid == my_id:
			player.buzz(0.3 + 0.4 * w, 0.08))
	if d.owned and (id < 0 or player.autoplay):
		var b := Bot.new()
		b.dino = d
		b.main = self
		b.skill = Bot.LEVEL / 10.0
		d.add_child(b)
	return d

func _spawn(d: Dino) -> void:
	var r: Dictionary = roster[d.pid]
	var p := Vector3(r.x, 0, r.z)
	if seekers.has(d.pid) and _playing():
		var top := land.from_hill(Vector2(0, 2.4))     # seekers count on top of the hill
		p = Vector3(top.x, 4.0, top.y)
	else:
		p.y = land.ground(p.x, p.z) + 0.3
	d.global_position = p
	d.velocity = Vector3.ZERO
	d.frozen = 0.0
	d.halt()
	d.cooldown = 0.0
	d.stamina = 1.0
	for c in d.get_children():
		if c is Bot:
			c.reset()

func _sync_dinos() -> void:
	for id in dinos.keys():
		if not roster.has(id):
			dinos[id].queue_free()
			dinos.erase(id)
	for id in roster:
		if not dinos.has(id):
			_make_dino(id)
		var d: Dino = dinos[id]
		d.title = roster[id].name
		d.wear(roster[id].skins)
		if d.seeker != seekers.has(id) or d.in_round != _hunting():
			d.set_team(seekers.has(id), _hunting())
	player.dino = dinos.get(my_id)

# ---------------------------------------------------------------- wifi

func _reset() -> void:
	if online:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false
	net = null
	lob = new_lob()
	my_vote = [-1, -1]
	start_t = -1.0
	alive = {}
	ears = {}
	muted = {}
	if not args.has("talk"):
		Prefs.voice = VoiceChat.OFF
	Dino.DELAY = 0.1
	_end_trial()
	_end_race()
	_end_school()
	my_id = 1
	phase = Phase.LOBBY
	_use_map(Land.JUNGLE)
	last_map = -1
	for d in dinos.values():
		d.queue_free()
	dinos.clear()
	roster = {}
	seekers = {}
	stats = {}
	turns = {}
	finder.stop()
	_add(1, Prefs.player_name)
	roster[1].x = HOME.x
	roster[1].z = HOME.z
	_sync_dinos()
	player.rotation.y = _home_yaw()
	player.pitch = 0.0
	aligned = false
	menu.visible = false
	_go("home")

func _leave(why := "") -> void:
	if args.has("log"):
		print("[%d] back to menu: %s" % [my_id, why])
	_reset()
	if why != "":
		_go("home", why)

func _solo(seek: bool) -> void:
	i_seek = seek
	cpu_seeker = not seek
	dome = 1 + int(args.bots) if args.has("bots") else Prefs.dome
	_fill_cpu()
	_begin()

func _host() -> void:
	var p := ENetMultiplayerPeer.new()
	if p.create_server(PORT, MAX_PLAYERS - 1) != OK:
		_go("home", "Couldn't start a game here. Close any other copy and try again.")
		return
	multiplayer.multiplayer_peer = p
	online = true
	i_seek = false
	roster[1].name = Prefs.player_name
	room = Prefs.player_name + "'S GAME"
	dome = Prefs.dome
	cpu_seeker = true
	lob = new_lob()
	if not finder.start_host(room):
		push_warning("Finder port busy; others can't discover this game")
	_fill_cpu()
	_push()
	_go("host")

func _meet(code := "") -> void:
	finder.stop()
	net = Relay.new()
	if net.open(place, code) != OK:
		net = null
		_go("friends", "That didn't work. Try again")
		return
	multiplayer.multiplayer_peer = net
	online = true
	let_in = false
	join_ip = ""
	join_tries = 1
	join_name = "Opening an online game" if code == "" else "Game " + code
	join_wait = 12.0
	alive = {}
	Dino.DELAY = 0.24          # the internet is bumpier than your own wifi
	_go("joining")

## Our own online room is open.
func _opened() -> void:
	join_wait = 0.0
	i_seek = false
	roster[1].name = Prefs.player_name
	room = Prefs.player_name + "'S GAME"
	dome = Prefs.dome
	cpu_seeker = true
	lob = new_lob()
	lob.open = want_open
	lob.auto = want_open
	list_t = 0.0
	if want_open:
		dome = maxi(dome, 3)
	if args.has("log"):
		print("ONLINE CODE ", net.code)
	_fill_cpu()
	_push()
	_go("host")

func _host_gone() -> void:
	if net:
		var why := net.why if net.why != "" else "The online game closed"
		if page == "joining":
			_failed(why)
		else:
			_leave(why)
	elif page == "joining":
		_failed("That game is full, or the host closed it")
	else:
		_leave("The host left the game.")

func _join(ip: String, tries := 2) -> void:
	if ip != join_ip:
		join_name = ""
	join_ip = ip
	join_tries = tries
	join_seen = finder.found.has(ip)
	join_name = DinoId.room(finder.found[ip].room) if join_seen else (join_name if join_name != "" else "Game at " + ip)
	let_in = false
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, PORT) != OK:
		_failed("That code doesn't lead anywhere. Check it with the host")
		return
	finder.stop()
	multiplayer.multiplayer_peer = p
	online = true
	join_wait = 6.0
	_go("joining")

## The host didn't answer: try once more, then say what is likely wrong.
func _no_answer() -> void:
	if page != "joining" or not online:
		return
	if net:
		_failed(net.why if net.why != "" else "Couldn't reach the online meeting place")
		return
	if let_in:
		_failed("That host has a different version. Everyone needs %s" % VERSION)
	elif join_tries > 1:
		var seen := join_seen
		multiplayer.multiplayer_peer.close()
		_join(join_ip, join_tries - 1)
		join_seen = seen
	elif join_seen:
		_failed("Found the game but couldn't get in. Ask the host to close the game and open it again")
	else:
		_failed("No answer from %s. Check the code, and that you're both on the same wifi" % join_ip)

## Back to the list of games, with the reason showing.
func _failed(why: String) -> void:
	if args.has("log"):
		print("[%d] join failed: %s" % [my_id, why])
	join_wait = 0.0
	var by_code := net != null
	_reset()
	join_note = why
	note_t = 12.0
	_go("friends" if by_code else "join", why if by_code else "")

func _joined() -> void:
	let_in = true
	join_wait = 5.0
	if net == null:
		Prefs.last_host = join_ip
		Prefs.save()
	for d in dinos.values():
		d.queue_free()
	dinos.clear()
	player.dino = null
	my_id = multiplayer.get_unique_id()
	roster = {}
	print("joined as ", my_id)
	# notice a vanished host in seconds, not half a minute
	if net == null:
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(1).set_timeout(0, 4000, 8000)
	_hello.rpc_id(1, Prefs.player_name, Skins.look())

func _peer_in(id: int) -> void:
	if not multiplayer.is_server():
		return
	if _people() >= (_dome() if lob.open else MAX_PLAYERS):
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	if net == null:
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id).set_timeout(0, 4000, 8000)
	_add(id, "")
	if _hunting():
		seekers[id] = true      # late arrivals join the hunt
		_make_room()
	elif _racing():
		stats[id].out = true    # and watch a race until the next one
	else:
		_fill_cpu()             # they take a CPU player's place
	_push()
	if _hunting() and roster.keys().all(func(i): return seekers.has(i)):
		_finish("seeker")
	if page == "host":
		_go("host")

## Someone joined a full dome mid-round: a CPU player steps out, one that was already caught if possible.
func _make_room() -> void:
	var cpus := roster.keys().filter(func(i): return i < 0 and i != SEEKER_BOT)
	if cpus.size() + _people() <= MAX_PLAYERS or cpus.is_empty():
		return
	var out := cpus.filter(func(i): return seekers.has(i))
	_drop(out[0] if not out.is_empty() else cpus[-1])

## A new player tells the host their name.
@rpc("any_peer", "call_remote", "reliable")
func _hello(who: String, wearing: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not _is_host() or not roster.has(id):
		return
	roster[id].skins = Skins.clean(wearing)
	var n := DinoId.safe(who)
	var taken := roster.keys().filter(func(i): return i != id).map(func(i): return roster[i].name)
	var base := n.left(10).strip_edges()
	var k := 2
	while n in taken:             # two people with the same name
		n = "%s %d" % [base, k]
		k += 1
		if DinoId.wrong(n) != "":       # no room for another number
			n = Prefs.surprise()
	roster[id].name = n
	if args.has("log"):
		print("[1] hello from ", n)
	_push()

## Someone changed their skins.
@rpc("any_peer", "call_local", "reliable")
func _wear(wearing: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if _is_host() and roster.has(id):
		roster[id].skins = Skins.clean(wearing)
		_push()

func _peer_out(id: int) -> void:
	alive.erase(id)
	ears.erase(id)
	muted.erase(id)
	lob.votes.erase(id)
	if online and multiplayer.is_server():
		_drop(id)
		if args.has("log"):
			print("[1] player %d left, %d dinos remain" % [id, roster.size()])
		if _hunting() and seekers.is_empty() and not roster.is_empty():
			seekers[roster.keys().pick_random()] = true
		if phase == Phase.LOBBY:
			_fill_cpu()
		_push()
		if page == "host":
			_go("host")

func _push() -> void:
	_state.rpc(phase, clock, roster, seekers, stats, winner, land.kind, _extra())

@rpc("authority", "call_local", "reliable")
func _state(ph: int, ck: float, ro: Dictionary, se: Dictionary, st: Dictionary, win: String, mp: int, gm: Array) -> void:
	var was := phase
	var moved := mp != land.kind and mp >= 0 and mp < Land.RANDOM
	if moved:
		_move_to(mp)
	if _roaming():
		for id in ro:
			if id > 0 and not roster.has(id):
				player.say("%s JOINED" % ro[id].name, Screens.LIME, 1.8)
	if gm.size() == 3:
		game = clampi(int(gm[0]), 0, 2) as Game
		race_sp = clampi(int(gm[1]), 0, 3)
		_hear_lob(gm[2])
	for id in ro:      # checked again here, in case the host's copy has been changed
		if id > 0:
			ro[id].name = DinoId.safe(ro[id].name)
	alive[1] = Time.get_ticks_msec()
	phase = ph
	clock = ck
	roster = ro
	seekers = se
	stats = st
	winner = win
	_sync_dinos()
	if moved:
		for d in dinos.values():
			if d.owned:
				_spawn(d)
		if page != "" and page != "joining":      # the menu comes along
			menu.visible = false
			_go(page)
		elif _roaming():
			player.say(Land.NAMES[mp], Screens.LIME, 2.0)
	if page in ["wait", "host"] and phase == Phase.LOBBY:
		_lobby()
	if page == "maps" and online:
		_maps()
	if page == "joining" and player.dino:
		join_wait = 0.0
		let_in = false
		if _playing():
			_close_menu()
			if _racing():
				player.say("RACE IN PROGRESS\nYOU'RE IN THE NEXT ONE", Color("ffd23a"), 3.0)
			else:
				player.say("ROUND IN PROGRESS\nYOU SEEK!", Species.RED, 3.0)
		else:
			_go("wait")
	if was != ph:
		_phase_changed()

func _phase_changed() -> void:
	last_beep = -1
	if phase in [Phase.HIDE, Phase.GRID]:
		played = game
		my_vote = [-1, -1]
	if args.has("log"):
		print("[%d] %s seekers=%s roster=%s win=%s" % [my_id, Phase.keys()[phase], seekers.keys(), roster.keys(), winner])
		print("[%d] on %s, skins %s" % [my_id, Land.NAMES[land.kind], dinos.values().map(func(d): return [d.pid, d.skins[0]])])
	var seek := seekers.has(my_id)
	if _hunting():
		if not in_it:      # joined part way, or a new round
			goal_from = Goals.mark()
		in_it = true
		if phase == Phase.HIDE:
			rivals = 0
		rivals = maxi(rivals, roster.size() - seekers.size())
	match phase:
		Phase.LOBBY:
			_end_race()
			if online and not _is_host() and page != "":      # leave explorers be
				_go("wait")
		Phase.HIDE:
			_quest_round()
			_close_menu()
			for d in dinos.values():
				if d.owned:
					_spawn(d)
			if first_sp >= 0 and player.dino and not online:
				player.dino.set_species(first_sp, false)
			first_sp = -1
			player.say("YOU SEEK!\nCOUNTING..." if seek else "HIDE!", Species.RED if seek else Species.GREEN, 3.0)
			sfx.ui("go", 0.8)
			player.show_picker()
		Phase.SEEK:
			sfx.ui("go")
			player.say("GO FIND THEM!" if seek else "SEEKERS ARE COMING", Species.RED, 2.0)
		Phase.GRID: _line_up_race()
		Phase.RACE:
			race_t = 0.0
			_race_go()
		Phase.RESULTS:
			_end_race()
			var won: bool = _did_win(my_id)
			var quests_xp := got_xp
			got_xp = 0
			if in_it and stats.has(my_id):
				got_xp = Skins.raced(stats[my_id].place, stats[my_id].of, stats[my_id].part) if winner == "race" else Skins.earned(stats[my_id], won, rivals)
			Skins.gain(got_xp)
			got_xp += quests_xp       # already added as they were finished
			if not in_it:          # only watched, so nothing to add up
				goal_from = {}
			if in_it and stats.has(my_id):
				_quest_over(won)
				_hunt_news()
				if args.has("auto"):
					print("COUNTED %s, quests done %s" % [tally, [0, 1, 2, 3].map(Quests.done)])
			in_it = false
			Prefs.save()
			sfx.ui("win" if won else "lose")
			won_t = WON_SECS
			_go("won")

# ---------------------------------------------------------------- quests

var quest_news := {"quests": [], "prizes": []}      # finished since the last time we showed them: [dino, name], [dino, prize]
var tally := {}               # for tests: everything that counted
var quest_sp := 0             # whose quests the page shows
var quest_back := "home"
var quest_as := [0.0, 0.0, 0.0, 0.0]        # seconds spent as each dino this round
var quest_part := {}          # part seconds and metres, until there's a whole one
var quest_tags := [0, 0, 0, 0]
var quest_near := {}          # seekers close by
var quest_at := Vector3.INF
var ram_t := 0.0

## Quests count in rounds, races and time trials, not while exploring.
func _quest_on() -> bool:
	return not halted and player.dino != null and (phase in [Phase.HIDE, Phase.SEEK, Phase.RACE] and in_it or trial != null and trial.running and not trial.done)

func _quest(what: String, amount := 1, sp := -1) -> void:
	if land.kind != Quests.MAP:        # other courses have passes of their own
		return
	if sp < 0:
		if not _quest_on():
			return
		sp = player.dino.species
	tally[what] = maxi(tally.get(what, 0), amount) if what.begins_with("best_") else tally.get(what, 0) + amount
	var got := Quests.event(sp, what, amount)
	if got.quests.is_empty():
		return
	got_xp += got.xp
	for q in got.quests:
		quest_news.quests.append([sp, q])
	for x in got.prizes:
		quest_news.prizes.append([sp, x])
	player.cheer(sp, got.quests[0], got.prizes[0] if not got.prizes.is_empty() else [])
	player.buzz(0.7, 0.25)
	sfx.ui("medal")
	Prefs.save()
	if not got.prizes.is_empty():
		_wear.rpc_id(1, Skins.look())

func _can_go() -> bool:
	return not online and not _playing() and trial == null and not moving and school == null

## Straight from a quest into a game where it can be done, as that dino.
func _quest_go(i: int) -> void:
	var now: Array = Quests.book(quest_sp).now
	if not _can_go() or i < 0 or i >= now.size():
		return
	var sp := quest_sp
	var way_: String = Quests.way(Quests.ALL[sp][now[i][0]][2])
	if way_ == "trial":
		trial_map = Quests.MAP
		trial_sp = sp
		_start_trial()
		return
	pick = Quests.MAP
	game = Game.SAME if way_ == "race" else Game.TAG
	race_sp = sp if way_ == "race" else race_sp
	first_sp = sp
	_solo(way_ == "seek")
var first_sp := -1           # the dino to start the next round as

func _quest_round() -> void:
	goal_from = Goals.mark()
	got_xp = 0
	quest_as = [0.0, 0.0, 0.0, 0.0]
	quest_tags = [0, 0, 0, 0]
	quest_near = {}
	for sp in 4:
		quest_part.erase("best_hide%d" % sp)

## Adds up seconds and metres, and passes on the whole ones.
func _quest_add(what: String, amount: float) -> void:
	var k := what + str(player.dino.species)
	quest_part[k] = quest_part.get(k, 0.0) + amount
	if quest_part[k] >= 1.0:
		_quest(what, int(quest_part[k]))
		quest_part[k] = fmod(quest_part[k], 1.0)

func _quest_tick(delta: float) -> void:
	ram_t = maxf(0.0, ram_t - delta)
	var me := player.dino
	if me == null or not _quest_on():
		quest_at = Vector3.INF
		return
	quest_as[me.species] += delta
	if me.ramming():
		ram_t = 0.8
	var gone := me.global_position - quest_at if quest_at.is_finite() else Vector3.ZERO
	quest_at = me.global_position
	var flat := Vector2(gone.x, gone.z).length()
	if flat > 0.0 and flat < 2.0 and me.frozen <= 0.0:         # more than that is being put somewhere, not moving
		if me.flyer() and me.air:
			_quest_add("fly", flat)
		elif not me.air:
			_quest_add("metres", flat)
			if me.sprinting:
				_quest_add("sprint", flat)
			elif me.seen_speed > 0.4 and me.seen_speed < 2.4:
				_quest_add("sneak", flat)
	if me.flyer() and me.air:
		_quest("best_height", int(me.global_position.y - land.ground(me.global_position.x, me.global_position.z)))
	if phase == Phase.SEEK and not me.seeker:
		_quest_add("hide", delta)
		var k := "best_hide%d" % me.species
		quest_part[k] = quest_part.get(k, 0.0) + delta
		_quest("best_hide", int(quest_part[k]))
		for d in dinos.values():        # close enough to catch you, and it walked right past
			if not d.seeker:
				continue
			var far: float = d.global_position.distance_to(me.global_position)
			if far < 4.5 and can_tag(d, me):
				quest_near[d.pid] = me.species
			elif far > 8.0 and quest_near.has(d.pid):
				if quest_near[d.pid] == me.species:
					_quest("close")
				quest_near.erase(d.pid)

## The end of a round or race counts for the dino you were most.
func _quest_over(won: bool) -> void:
	var sp := quest_as.find(quest_as.max())
	Quests.last = race_sp if winner == "race" and game == Game.SAME else sp
	if winner == "race":
		if stats[my_id].part >= 1.0:
			_quest("race", 1, race_sp if game == Game.SAME else sp)
		if won:
			_quest("racewin", 1, race_sp if game == Game.SAME else sp)
	elif not seekers.has(my_id):
		_quest("survive", 1, sp)

## After a round: your quests and XP fill up, then new prizes, then the scores. A time trial skips straight there unless a quest was finished.
func _after(to: String) -> void:
	quest_next = to
	if goal_from.is_empty() or to == "trial_done" and quest_news.quests.is_empty():
		_past_goals()
	else:
		goals = Goals.new(goal_from, land.kind == Quests.MAP)
		_go("goals")

func _hunt_news() -> void:
	for x in Quests.hunt_news:
		quest_news.prizes.append([Quests.last, x])
	Quests.hunt_news = []

func _past_goals() -> void:
	_hunt_news()
	goals = null
	goal_from = {}
	if quest_news.prizes.is_empty():
		quest_news = {"quests": [], "prizes": []}
		_go(quest_next)
	else:
		_go("prize")
var quest_next := "results"

func _notification(what: int) -> void:       # taking the headset off, or closing the game, never loses a quest
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT] and player and (_playing() or trial):
		Prefs.save()

func _did_win(id: int) -> bool:
	if winner == "race":
		return stats.has(id) and stats[id].get("place", 0) == 1
	return stats.has(id) and (stats[id].first if winner == "seeker" else not seekers.has(id))

# ---------------------------------------------------------------- live updates

## Everyone sends where their dino is, 20 times a second.
@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _move(id: int, p: Vector3, v: Vector3, y: float, hq: Quaternion, l: Vector3, r: Vector3, sp: int, in_air: bool, sent: float) -> void:
	var from := multiplayer.get_remote_sender_id()
	if (id < 0 and from != 1) or (id > 0 and id != from) or not dinos.has(id) or id == my_id:
		return
	if not (p.is_finite() and v.is_finite() and is_finite(y) and hq.is_finite() and is_finite(sent)):
		return
	dinos[id].net_update(p, v, y, hq, l, r, clampi(sp, 0, 3), in_air, sent, Time.get_ticks_msec() * 0.001)

# ---------------------------------------------------------------- voice

## During a round you only hear your own side. Before and after, everyone hears everyone.
func same_team(a: int, b: int) -> bool:
	return roster.has(a) and roster.has(b) and not lob.open and (not _hunting() or seekers.has(a) == seekers.has(b))

func _speak(piece: PackedByteArray) -> void:
	for id in roster:
		if id > 0 and id != my_id and ears.has(id) and not muted.has(id) and same_team(my_id, id):
			_voice.rpc_id(id, piece)

@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func _voice(piece: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id()
	if args.has("log"):
		_note_voice(id)
	if same_team(id, my_id) and not muted.has(id):
		voice.hear(id, piece)

## Everyone with voice on keeps saying so, and nobody sends speech to anyone else.
@rpc("any_peer", "call_remote", "reliable")
func _ears(on: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if on:
		ears[id] = Time.get_ticks_msec()
	else:
		ears.erase(id)

## Never with strangers, whatever anyone presses.
func _may_talk() -> bool:
	return online and not lob.open

func _voice_on(on: bool) -> void:
	on = on and _may_talk()
	Prefs.voice = (VoiceChat.OPEN if player.vr else VoiceChat.HOLD) if on else VoiceChat.OFF
	mic = true
	ears_t = 0.0
	if online:
		_ears.rpc(on)

func _ears_tick(delta: float) -> void:
	if Prefs.voice != VoiceChat.OFF and online and not _may_talk():
		_voice_on(false)
	for id in ears.keys():
		if Time.get_ticks_msec() - ears[id] > 7000:
			ears.erase(id)
	ears_t -= delta
	if ears_t <= 0.0 and online and my_id in roster and Prefs.voice != VoiceChat.OFF and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		ears_t = 2.0
		_ears.rpc(true)

## How the lobby button puts it, or nothing where there isn't any.
func _voice_says() -> String:
	if lob.open:
		return ""
	return "OFF" if Prefs.voice == VoiceChat.OFF else "LISTENING" if not mic or voice.trouble != "" else "ON"

func _talk_page() -> void:
	var rows := []
	for id in roster:
		if id > 0 and id != my_id:
			rows.append({"id": id, "name": roster[id].name, "sp": dinos[id].species if dinos.has(id) else 0, "talk": voice.talking(id), "muted": muted.has(id)})
	var key := str(rows, Prefs.voice, mic, voice.trouble)
	if key == voice_was and menu.visible:
		return
	voice_was = key
	Screens.voice_page(menu, _may_talk(), Prefs.voice != VoiceChat.OFF, mic, voice.trouble, rows)

func _voice_tick() -> void:
	_ears_tick(get_process_delta_time())
	voice.listen((online or args.has("shots")) and Prefs.voice != VoiceChat.OFF and player.dino != null, mic and not away)
	if page == "voice":
		_talk_page()
	voice.held = Input.is_physical_key_pressed(KEY_V) and page != "name" if not args.has("talk") else true
	var rows := []
	if voice.sending:
		rows.append({"name": "YOU", "col": player.dino.color if _hunting() and player.dino else Screens.LIME})
	for id in dinos:
		var d: Dino = dinos[id]
		d.talking = id != my_id and voice.talking(id)
		if d.talking:
			rows.append({"name": roster[id].name if roster.has(id) else "", "col": d.color if _hunting() else Screens.LIME})
	player.chips.visible = not rows.is_empty() and not page in WITH_CONTROLS
	var key := str(rows, _voice_says())
	if key != talk_key:
		talk_key = key
		Screens.talkers(player.chips, rows)
		if page in ["host", "wait"]:
			_lobby()

@rpc("any_peer", "call_local", "reliable")
func _fx(id: int, kind: String, pos: Vector3) -> void:
	var d: Dino = dinos.get(id)
	if d == null:
		return
	d.burst = maxf(d.burst, {"roar": 1.0, "crash": 1.0, "charge": 0.9, "lunge": 0.75, "sprint": 0.5, "flap": 0.45, "takeoff": 0.55, "jump": 0.3, "swap0": 0.8, "swap1": 0.8, "swap2": 0.8, "swap3": 0.9, "bounce": 0.5, "growl": 0.6}.get(kind, 0.0))
	var call_: int = d.skins[Skins.CALL]
	var mouth := pos + Vector3.UP * 1.5
	if kind.begins_with("swap"):          # the new dino announces itself
		sfx.roar(id, clampi(int(kind.right(1)), 0, 3), call_, mouth, -2.0 if id == my_id else 3.0)
		d.model.roar = 1.0
		d.roar_on = 0.9
		return
	if kind == "practice":
		var by := multiplayer.get_remote_sender_id()
		sfx.at("tag", d.global_position, 1.15, 0.0)
		d.model.roar = 0.6
		if id == my_id and _roaming() and roster.has(by):
			player.say("%s TAGGED YOU\n(PRACTICE)" % roster[by].name, Color("ffd23a"), 1.6)
			player.buzz(0.6, 0.2)
		if args.has("log"):
			print("[%d] practice tag on %s, phase %s, seekers %d" % [my_id, roster[id].name if roster.has(id) else "?", Phase.keys()[phase], seekers.size()])
		return
	if kind.begins_with("prep_"):
		d.model.prep = {"prep_takeoff": 0.24, "prep_charge": 0.3, "prep_lunge": 0.5, "prep_hold": 0.5}.get(kind, 0.12)
		if kind == "prep_lunge":       # a low growl gives hiders a moment's warning
			sfx.own("growl", id, d.species, mouth, -3.0)
		elif kind == "prep_charge":
			sfx.own("growl", id, d.species, mouth, 0.0)
		return
	match kind:
		"jump": sfx.at("whoosh", pos, 0.85, -9.0)
		"takeoff":
			sfx.at("flap", pos, 0.75, 2.0)
			sfx.own("move", id, d.species, mouth, -4.0)
			_ring(pos, 2.0)
		"bounce":
			sfx.at("bounce", pos, 1.0, 1.0)
			_ring(pos, 2.4)
		"growl":
			sfx.own("growl", id, d.species, mouth, 2.0)
			d.model.roar = 0.7
		"roar":
			sfx.roar(id, d.species, call_, mouth, 5.0)
			d.model.roar = 1.0
		"sprint":
			sfx.at("sprint", pos, 1.0, -5.0)
			sfx.own("move", id, d.species, mouth, -5.0)
		"lunge":
			d.model.prep = 0.0
			d.model.roar = 0.6
			sfx.at("lunge", pos, 1.0, 1.0)
			sfx.own("move", id, d.species, mouth, 0.0)
			_ring(pos, 2.6)
			if id == my_id:
				player.buzz(0.8, 0.15)
		"charge":
			sfx.at("charge", pos, 1.0, 1.0)
			sfx.own("move", id, d.species, mouth, 2.0)
			d.model.roar = 1.2
		"flap": sfx.at("flap", pos, 1.0, -3.0)
		"crash":
			sfx.at("crash", pos, 1.0, 5.0)
			_ring(pos, 4.0)
			if id == my_id:
				player.say("CRASH!", Color("ffb03a"), 0.9)
				player.buzz(1.0, 0.4)

func _ring(pos: Vector3, wide := 7.0) -> void:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.9
	t.outer_radius = 1.0
	t.rings = 28
	t.ring_segments = 4
	m.mesh = t
	var mt := Geo.glow(Color(0.85, 0.7, 0.45, 0.7))
	m.material_override = mt
	m.position = pos + Vector3.UP * 0.15
	add_child(m)
	var tw := create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3(wide, 1.5, wide), 0.45)
	tw.tween_property(mt, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(m.queue_free)

@rpc("any_peer", "call_local", "reliable")
func _bump(id: int, v: Vector3) -> void:
	var d: Dino = dinos.get(id)
	if d == null or not v.is_finite():
		return
	if d.owned:
		d.push(v.limit_length(14.0))
		if id == my_id:
			player.buzz(1.0, 0.3)
	sfx.at("stomp", d.global_position, 1.5)

# ---------------------------------------------------------------- tagging

## Flyers and ground dinos can't tag each other. Someone who only just changed can be tagged either way,
## so changing dino is never a last-second escape.
func can_tag(a: Dino, b: Dino) -> bool:
	return a.flyer() == b.flyer() or b.swap_t > 0.0

@rpc("any_peer", "call_local", "reliable")
func _try_tag(target: int) -> void:
	if _is_host():
		_do_tag(multiplayer.get_remote_sender_id(), target)

func _do_tag(by: int, to: int) -> void:
	if phase != Phase.SEEK or not seekers.has(by) or seekers.has(to) or not dinos.has(to) or not dinos.has(by):
		return
	if not can_tag(dinos[by], dinos[to]) or dinos[by].frozen > 0.0 or dinos[by].global_position.distance_to(dinos[to].global_position) > 6.0:
		return
	seekers[to] = true
	stats[by].caught += 1
	stats[to].hid = ROUND_LEN() - clock
	_push()
	_tagged.rpc(by, to)
	if roster.keys().all(func(i): return seekers.has(i)):
		_finish("seeker")

func ROUND_LEN() -> float:
	return float(args.round) if args.has("round") else ROUND

@rpc("authority", "call_local", "reliable")
func _tagged(by: int, to: int) -> void:
	var d: Dino = dinos.get(to)
	if d == null or not roster.has(by):
		return
	if args.has("log"):
		print("[%d] tag %s(%s) -> %s(%s) at %.1f" % [my_id, roster[by].name, dinos[by].info().name, roster[to].name, d.info().name, clock])
	sfx.at("tag", d.global_position, 1.0, 6.0)
	d.model.roar = 1.0
	if d.owned:
		d.frozen = 2.5
	if by == my_id and dinos.has(my_id):
		var sp: int = dinos[my_id].species
		quest_tags[sp] += 1
		_quest("tag")
		_quest("best_tags", quest_tags[sp])
		if ram_t > 0.0:
			_quest("ramtag")
	if to == my_id:
		_quest("caught")
		player.say("CAUGHT!\nNOW YOU SEEK", Species.RED, 2.6)
		player.buzz(1.0, 0.5)
		sfx.ui("tag", 0.7)
	elif by == my_id:
		player.say("GOT %s!" % roster[to].name, Color("ffd23a"), 1.8)
		player.buzz(0.8, 0.2)
	else:
		player.say("%s WAS FOUND" % roster[to].name, Color.WHITE, 1.4)

## Mouse and keyboard: a click swipes, and it has to be close and in front of you, like a real claw.
func _swipe_hits(me: Dino, d: Dino) -> bool:
	if player.lunge <= 0.0:
		return false
	var gap := d.global_position - me.global_position
	if gap.length() > 1.6 + float(me.info().reach) * 0.7:
		return false
	var flat := Vector2(gap.x, gap.z)
	var f := player.look()
	return flat.length() < 0.8 or flat.normalized().dot(Vector2(f.x, f.z).normalized()) > 0.5

## Mid-charge or mid-lunge, whoever is in the way is caught.
func _rams(me: Dino, d: Dino) -> bool:
	var gap := d.global_position - me.global_position
	return me.ramming() and gap.length() < 1.8 and (gap.length() < 0.8 or gap.dot(me.velocity) > 0.0)

func _my_tag(me: Dino, delta: float) -> void:
	tag_t -= delta
	nag_t -= delta
	var practice := _roaming() or (school != null and school.now() == "tag" and page == "")
	if not practice and (phase != Phase.SEEK or not me.seeker) or me.frozen > 0.0 or me.shift_t > 0.0 or tag_t > 0.0 or player.autoplay:
		return
	var reach: float = me.info().reach
	for d in dinos.values():
		if d == me or (d.seeker and not practice):
			continue
		var hit := _rams(me, d)
		if not player.vr:
			hit = hit or _swipe_hits(me, d)
		for i in 2:
			if player.vr and d.dist_to(player.claw_pos[i]) < reach:
				hit = true
		if player.vr and me.species == Species.TRIKE and d.dist_to(player.cam.global_position + player.look() * 0.8) < 0.9:
			hit = true     # horns count
		if hit and practice and can_tag(me, d):       # counts for nothing, but both of you see it
			tag_t = 1.2
			player.say("PRACTICE TAG!\n%s" % (roster[d.pid].name if roster.has(d.pid) else d.info().name), Color("ffd23a"), 1.4)
			player.buzz(0.8, 0.2)
			_fx.rpc(d.pid, "practice", d.global_position)
			if school:
				school.did("tag")
			return
		if hit and can_tag(me, d):
			tag_t = 0.25
			_try_tag.rpc_id(1, d.pid)
			return
		elif hit and nag_t <= 0.0:
			nag_t = 3.0
			player.say("ONLY FLYERS CAN TAG FLYERS" if d.flyer() else "FLYERS ONLY TAG FLYERS", Color("58c7ff"), 1.8)

# ---------------------------------------------------------------- rounds (host)

@rpc("any_peer", "call_local", "reliable")
func _again() -> void:
	var id := multiplayer.get_remote_sender_id()
	if not _is_host() or phase != Phase.RESULTS or not stats.has(id) or not roster.has(id):
		return
	if _ready_ids().is_empty():
		clock = AGAIN_WAIT
	stats[id].asked = true
	stats[id].again = true
	_push()

## The people who finished the last round together. Anyone who joined since is ready already.
func _crew() -> Array:
	return roster.keys().filter(func(i): return i > 0 and stats.has(i) and stats[i].get("asked", false))

## Who has pressed Play Again. It travels with the scores, which older versions simply pass over.
func _ready_ids() -> Array:
	return _crew().filter(func(i): return stats[i].get("again", false))

## Host: goes again once the whole crew is ready, or the wait runs out.
func _crew_tick() -> void:
	if phase != Phase.RESULTS or moving:
		return
	var n := _ready_ids().size()
	if n > 0 and (n == _crew().size() or clock <= 0.0):
		_begin()

func _no_crew() -> void:
	for id in stats:
		stats[id].erase("again")

func _begin() -> void:
	if not _is_host() or _playing() or moving:
		return
	_fill_cpu()
	if roster.size() < 2:
		_no_crew()
		_go("host" if online else "solo", "You need at least two dinos. Add a computer dino or wait for a friend.")
		return
	var to := pick
	if pick == Land.RANDOM:
		to = [Land.JUNGLE, Land.VOLCANO, Land.FROST, Land.BEDROOM].filter(func(k): return k != last_map).pick_random()
	if to != land.kind:
		moving = true
		await _move_to(to)
		moving = false
		if _playing() or not roster.has(1):
			return
	last_map = to
	seekers = {}
	lob.votes = {}
	lob.left = -1
	start_t = -1.0
	if game != Game.TAG:
		_begin_race()
		return
	var first := SEEKER_BOT
	if not cpu_seeker:
		var ids := roster.keys().filter(func(i): return i > 0)
		ids.shuffle()
		ids.sort_custom(func(a, b): return turns.get(a, 0) < turns.get(b, 0))   # take turns
		first = ids[0]
		turns[first] = turns.get(first, 0) + 1
	seekers[first] = true
	_scatter()
	for id in roster:
		stats[id].caught = 0
		stats[id].hid = 0.0
		stats[id].first = id == first
	winner = ""
	_state.rpc(Phase.HIDE, float(args.hide) if args.has("hide") else HIDE_TIME, roster, seekers, stats, "", land.kind, _extra())

func _finish(who: String) -> void:
	winner = who
	_no_crew()
	for id in roster:
		stats[id].asked = id > 0
		if not seekers.has(id):
			stats[id].hid = ROUND_LEN()
		if _did_win(id):
			stats[id].wins += 1
	_state.rpc(Phase.RESULTS, 0.0, roster, seekers, stats, who, land.kind, _extra())

func _host_tick(delta: float) -> void:
	if phase == Phase.SEEK:
		for id in seekers.keys():
			var s: Dino = dinos.get(id)
			if s == null or s.frozen > 0.0 or s.shift_t > 0.0 or not (id < 0 or (id == 1 and player.autoplay) or args.has("auto")):
				continue
			for d in dinos.values():
				var gap: Vector3 = d.global_position - s.global_position
				if not d.seeker and Vector2(gap.x, gap.z).length() < 0.9 + float(s.info().reach) * 0.5 and absf(gap.y) < 1.8 and can_tag(s, d):
					_do_tag(id, d.pid)
					break
			if phase != Phase.SEEK:
				return
	if _racing():
		_race_host()
	_crew_tick()
	_gather(delta)
	if clock <= 0.0:
		if phase == Phase.HIDE:
			_state.rpc(Phase.SEEK, ROUND_LEN(), roster, seekers, stats, "", land.kind, _extra())
		elif phase == Phase.SEEK:
			_finish("hiders")
	sync_t -= delta
	if sync_t <= 0.0 and online and page != "joining":
		sync_t = 0.5
		_push()

# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	halted = not online and not args.has("auto") and _playing() and (page in ["pause", "quests", "road"] or away)
	player.can_move = (not halted and (trial == null or trial.running and page == "" and not away) and (school == null or page == "")) or player.testing
	if not halted:
		clock = maxf(0.0, clock - delta)
	shift_cd = maxf(0.0, shift_cd - delta)
	page_t += delta
	if page == "won":
		won_t -= delta
		if won_t <= 0.0:
			_after("results")
	if net and net.hosting and page == "joining" and net.status == MultiplayerPeer.CONNECTION_CONNECTED:
		_opened()
	if join_wait > 0.0:
		join_wait -= delta
		if join_wait <= 0.0:
			_no_answer()
			return
	finder.count = _people()
	if net:
		_online_tick(delta)
		if net == null:
			return
	if _is_host():
		_host_tick(delta)
	var me: Dino = dinos.get(my_id)
	if me:
		player.blind = phase == Phase.HIDE and me.seeker and not args.has("shots")
		if phase == Phase.HIDE and me.seeker:
			me.frozen = 0.2
		_my_tag(me, delta)
		_heartbeat(me, delta)
		if Prefs.ring and not player.menu_open and not player.blind:
			player.ring.show_sounds(me, player.cam, dinos, delta)
		else:
			player.ring.visible = false
		_show_off(delta)
		land.part_leaves(menu.visible, player.cam.global_position - Vector3.UP * 0.25)
	for d in dinos.values():
		if d.owned and d.seeker and phase == Phase.HIDE:
			d.frozen = 0.2
	_charges()
	_quest_tick(delta)
	_trial_tick()
	_race_tick(delta)
	if online and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		send_t -= delta
		if send_t <= 0.0:
			send_t = 0.05 if net == null else 0.25 if page != "" and not _playing() else Relay.BUNDLE * 0.001      # the free plan counts messages
			for d in dinos.values():
				if d.owned:
					_move.rpc(d.pid, d.global_position, d.velocity, d.yaw, d.head_rot.get_rotation_quaternion(), d.lh, d.rh, d.species, d.air, Time.get_ticks_msec() * 0.001)
	_menu_tick(delta)
	_voice_tick()
	_hud()

## Your heart pounds when a seeker is close.
func _heartbeat(me: Dino, delta: float) -> void:
	heart_t -= delta
	if phase != Phase.SEEK or me.seeker or heart_t > 0.0:
		return
	var near := 99.0
	for d in dinos.values():
		if d.seeker:
			near = minf(near, d.global_position.distance_to(me.global_position))
	if near < 9.0:
		heart_t = lerpf(0.55, 1.3, near / 9.0)
		sfx.ui("heart", 1.0, lerpf(0.0, -12.0, near / 9.0))
		player.buzz(lerpf(0.6, 0.12, near / 9.0), 0.08)
	else:
		heart_t = 0.3

func _charges() -> void:
	for d in dinos.values():
		if d.owned and d.charge > 0.0:
			for o in dinos.values():
				if o == d or d.bumped.has(o.pid):
					continue
				var gap: Vector3 = o.global_position - d.global_position
				if gap.length() < 1.9:
					d.bumped[o.pid] = true
					if d.pid == my_id:
						_quest("bump")
					gap.y = 0
					_bump.rpc(o.pid, gap.normalized() * 8.0 + Vector3.UP * 5.0)

func _cycle(by: int) -> void:
	var d := player.dino
	if school and school.now() != "swap":
		player.say("CHANGING DINO COMES LATER", Color("ffb03a"), 1.2)
		return
	if trial:
		player.say("THIS COURSE IS FOR THE %s" % d.info().name, Color("ffb03a"), 1.4)
		return
	if d == null or shift_cd > 0.0 or d.frozen > 0.3:
		if d and _playing() and shift_cd > 0.0:
			player.show_picker()
			player.say("CHANGE AGAIN IN %d" % ceil(shift_cd), Color.WHITE, 0.8)
		return
	if _racing() and game == Game.SAME:
		player.say("EVERYONE IS A %s THIS TIME" % d.info().name, Color("ffb03a"), 1.4)
		return
	# free changes while hiding; a wait during the hunt, so it isn't an easy escape
	shift_cd = 8.0 if phase == Phase.SEEK else 3.0 if phase == Phase.RACE else 0.35
	d.set_species(posmod(d.species + by, 4))
	sfx.ui("shift", 1.0, -12.0)
	d.ability_used.emit("swap%d" % d.species)
	player.buzz(0.4, 0.25)
	player.show_picker()

func _hud() -> void:
	var d := player.dino
	if d == null:
		return
	var ready_ := "%s READY" % d.info().move
	if d.flyer():
		ready_ = "WINGS %d%%" % (int(d.stamina * 20) * 5)
	elif d.species == Species.RAPTOR:
		ready_ = "OUT OF BREATH" if d.winded else "SPRINT %d%%" % (int(d.stamina * 10) * 10)
	elif d.power > 0.0:
		ready_ = "LUNGE: LET GO!" if d.power >= 1.0 else "LUNGE %d%%" % (int(d.power * 5) * 20)
	elif d.charge > 0.0:
		ready_ = "CHARGING!"
	elif d.cooldown > 0.0:
		ready_ = "%s IN %d" % [d.info().move, ceil(d.cooldown)]
	player.watch.text = "%s\n%s" % [d.info().name, ready_]
	player.watch.modulate = d.color.lightened(0.5) if d.in_round else Color.WHITE
	player.hud.visible = _playing() or _roaming() or ((trial != null or school != null) and page == "")
	if _roaming():
		var back := "MENU BUTTON" if player.vr else "ESC"
		var n := _people() - 1
		var wait := ("%d %s here   |   %s to start the round" % [n, "friend" if n == 1 else "friends", back]) if _is_host() else "Waiting for %s to start   |   %s: menu" % [roster[1].name if roster.has(1) else "the host", back]
		if phase == Phase.RESULTS and not _ready_ids().is_empty():
			wait = "Next round in %d" % ceili(clock)
		elif lob.left > 0:
			wait = "STARTS IN %d!" % lob.left
		var tip: String = "Tags are just practice" if player.vr else "%s: %s   |   Tags are just practice" % [d.info().name, ready_]
		var din := 0 if d.noise < 0.02 else clampi(ceili(d.noise * 5.5), 1, 5)
		var k := str(wait, tip, din)
		if k != hud_key:
			hud_key = k
			Screens.roam(player.hud, wait, tip, din)
	if not _hunting():
		return
	var s := int(ceil(clock))
	var note := ("COUNTING... HIDERS ARE HIDING" if d.seeker else "FIND A HIDING SPOT") if phase == Phase.HIDE else ("FIND THE GREEN DINOS" if d.seeker else "STAY HIDDEN")
	if not player.vr:
		note += "   |   " + ready_
	var loud := 0 if d.noise < 0.02 else clampi(ceili(d.noise * 5.5), 1, 5)
	var key := "%d %d %d %d %s" % [s, roster.size(), seekers.size(), loud, note]
	if key != hud_key:
		hud_key = key
		Screens.strip(player.hud, "%d:%02d" % [s / 60, s % 60], roster.size() - seekers.size(), seekers.size(), note, d.seeker, loud)
	if s != last_beep and s > 0 and (s <= 3 and phase == Phase.HIDE or s <= 10 and phase == Phase.SEEK):
		last_beep = s
		sfx.ui("beep")
	if s == 30 and phase == Phase.SEEK and last_beep != 30:
		last_beep = 30
		player.say("30 SECONDS LEFT", Color("ffd23a"), 1.6)

# ---------------------------------------------------------------- menus

func _go(to: String, note := "") -> void:
	player.msg_t = 0.0        # no big words over a menu
	var same := to == page and menu.visible and player.menu_open
	page = to
	page_t = 0.0
	var tip := note
	if to in ["name", "code", "letters"] and note == "":
		typed = ""
	match to:
		"name": Screens.typing(menu, typed, tip)
		"options": Screens.options(menu)
		"title": Screens.title(menu, player.vr)
		"goals": goals.draw(menu)
		"box": box.draw(menu)
		"inside": Unbox.inside(menu, inside_tier)
		"home":
			Screens.home(menu, Prefs.player_name, tip, VERSION)
		"solo":
			Screens.solo(menu, game, race_sp, pick, Prefs.dome)
		"rules": Screens.rules(menu)
		"maps":
			maps_key = ""
			_maps()
		"skins": _locker()
		"quests": Screens.quests(menu, quest_sp, _can_go())
		"road": Screens.road(menu, quest_sp)
		"prize": Screens.prize(menu, quest_news)
		"trials": Screens.trials(menu, trial_map, trial_sp)
		"trial_done": Screens.trial_done(menu, trial_map, trial_sp, trial_news)
		"trial_pause": Screens.menu(menu, "PAUSED", [["close", "KEEP GOING"], ["trial_again", "START OVER"], ["quests", "QUESTS"], ["trial_list", "COURSES"], ["leave", "HOME"]], "", "%s  |  %s" % [Species.of(trial_sp).name, Land.NAMES[trial_map]])
		"school_pause": Screens.menu(menu, "PAUSED", [["close", "KEEP GOING"], ["school_skip", "SKIP THIS ONE"], ["leave", "HOME"]], "", "DINO SCHOOL  |  %d of %d" % [school.step + 1, School.LESSONS.size()])
		"school_done": Screens.graduated(menu, school_xp)
		"friends": Screens.friends(menu, place != "", Prefs.player_name, tip)
		"open":
			list_key = ""
			_open_games()
		"voice":
			voice_was = ""
			_talk_page()
		"voice1", "voice2": Screens.voice_warning(menu, to == "voice2")
		"letters": Screens.letters(menu, typed, tip)
		"host", "wait":
			lobby_key = ""
			_lobby(tip)
		"join":
			if finder.udp == null or finder.hosting:
				finder.start_search()
			list_key = ""
			_list_games()
		"code": Screens.code(menu, typed, tip)
		"joining": Screens.connecting(menu, join_name, "Trying again..." if join_tries < 2 else "This takes a few seconds")
		"pause":
			Screens.menu(menu, "MENU", [["close", "BACK TO GAME"]] + ([["voice", "VOICE: " + _voice_says()]] if online and _voice_says() != "" else []) + [["quests", "QUESTS"], ["leave", "LEAVE GAME"]], "The round keeps going while this is open" if online else "The round waits for you")
		"won":
			if winner == "race":
				Screens.race_won(menu, _race_rows(), stats[my_id].get("place", 0) if stats.has(my_id) else 0)
			var best := []
			for id in roster:
				if _did_win(id):
					best.append({"name": roster[id].name, "sp": dinos[id].species, "me": id == my_id, "hat": Skins.outfit(roster[id].skins, dinos[id].species)[0], "badge": roster[id].skins[Skins.BADGE]})
			best.sort_custom(func(a, b): return a.me and not b.me)
			if winner != "race":
				Screens.won(menu, winner == "seeker", _did_win(my_id), best)
		"results": _scores()
	player.menu_open = true
	if same:       # it's already in front of you
		return
	menu.visible = false
	card.visible = false
	place_in = 0.12 if not player.vr or player.calibrated >= 1.0 else 1.3

## Who's ready to go again, as the score page shows it.
func _crew_now() -> Dictionary:
	var all := _crew()
	var up := _ready_ids()
	return {"mine": my_id in up, "ready": up.size(), "of": all.size(), "left": ceili(clock) if online and not up.is_empty() else 0, "next": Screens.SHORT[game], "who": lob.votes.size()}

func _scores() -> void:
	var crew := _crew_now()
	crew_key = str(crew)
	if winner == "race":
		Screens.raced(menu, _race_rows(), _is_host(), online, got_xp, "%s  |  %s" % [GAMES[played], Land.NAMES[land.kind]], crew)
		return
	var rows := []
	var ids := roster.keys().filter(func(i): return stats[i].has("asked") or stats[i].hid > 0.0 or stats[i].first or seekers.has(i))      # not someone who just arrived
	ids.sort_custom(func(a, b): return stats[a].hid + (1000 if _did_win(a) else 0) > stats[b].hid + (1000 if _did_win(b) else 0))
	for id in ids:
		var st: Dictionary = stats[id]
		var did := "First seeker" if st.first else ("Never found!" if not seekers.has(id) else "Hid for %d:%02d" % [int(st.hid) / 60, int(st.hid) % 60])
		rows.append({"name": roster[id].name, "did": did, "caught": st.caught, "wins": st.wins, "col": Species.RED if seekers.has(id) else Species.GREEN, "me": id == my_id})
	Screens.results(menu, winner, rows, _is_host(), online, got_xp, crew)

func _home_yaw() -> float:
	var f := (STAGE - HOME).normalized().rotated(Vector3.UP, 0.75 if player.vr else 0.36)       # the dino stands to the right of the menu
	return atan2(-f.x, -f.z)

func _lobby(note := "") -> void:
	var rows := []
	var who := _votes()
	for id in roster.keys().filter(func(i): return i > 0) + roster.keys().filter(func(i): return i < 0 and i != SEEKER_BOT):
		if dinos.has(id):
			rows.append({"name": roster[id].name, "sp": dinos[id].species, "tag": "CPU" if id < 0 else "Host" if id == 1 else "", "me": id == my_id, "cpu": id < 0, "badge": roster[id].skins[Skins.BADGE], "talk": voice.sending if id == my_id else voice.talking(id), "map": lob.pick if id == 1 else int(lob.votes.get(id, [-1, -1])[1])})
	var host := _is_host()
	var line := "Press EXPLORE and try the dinos while you wait!"
	if note != "":
		line = note
	elif Time.get_ticks_msec() - finder.odd_version < 8000:
		line = "A device nearby has a different version. Everyone needs %s" % VERSION
	elif lob.open:
		line = "Anyone can join this game"
	elif net:
		line = "CODE:  %s" % "  ".join(net.code.split(""))
	elif host and Finder.code() == "":
		line = "No wifi, so friends can't join"
	elif host:
		line = "Friends press JOIN. If they can't see it, code  %s" % Finder.code()
	var it := {"title": Rooms.title(net.code) if net and lob.open else room if host else str(roster[1].name) + "'S GAME", "line": line, "left": lob.left, "rows": rows, "host": host, "game": game, "race_sp": race_sp, "cpu": roster.has(SEEKER_BOT), "most": MAX_PLAYERS, "map": lob.pick, "auto": lob.auto, "open": lob.open, "voice": _voice_says(), "who": who}
	var key := str(it, page, VRPanel.look, Skins.ready())
	if key == lobby_key and menu.visible:
		return
	lobby_key = key
	Screens.lobby(menu, it)

# ---------------------------------------------------------------- the lobby: votes, starting, open games

## votes: id -> [game, map], -1 for no opinion. pick: the host's map. left: seconds to go, or -1. open: on the list for anyone. auto: starts itself when full.
static func new_lob() -> Dictionary:
	return {"votes": {}, "pick": Land.RANDOM, "left": -1, "open": false, "auto": false}

func _extra() -> Array:
	lob.pick = pick
	return [game, race_sp, lob]

func _hear_lob(v: Variant) -> void:
	if _is_host() or not v is Dictionary:
		return
	var l := new_lob()
	l.pick = clampi(int(v.get("pick", 0)), 0, Land.RANDOM)
	l.left = clampi(int(v.get("left", -1)), -1, 60)
	l.open = bool(v.get("open", false))
	l.auto = bool(v.get("auto", false))
	var all: Variant = v.get("votes", {})
	if all is Dictionary:
		for id in all:
			if id is int and all[id] is Array and all[id].size() == 2:
				l.votes[id] = [clampi(int(all[id][0]), -1, 2), clampi(int(all[id][1]), -1, Land.RANDOM)]
	if l.left != lob.left and l.left > 0:
		sfx.ui("beep", 1.0, -10.0)
	lob = l

## A guest would like this game or map next. Everyone sees it, and the host still picks.
func _want(g: int, m: int) -> void:
	my_vote = [g if g >= 0 else my_vote[0], m if m >= 0 else my_vote[1]]
	lob.votes[my_id] = my_vote.duplicate()
	_vote.rpc_id(1, my_vote[0], my_vote[1])
	if m >= 0 and page == "maps" and maps_back != "results":
		_go(maps_back)
	elif page == "maps":
		_maps()
	else:
		_lobby()

@rpc("any_peer", "call_remote", "reliable")
func _vote(g: int, m: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if _is_host() and roster.has(id) and not _playing() and g >= -1 and g <= 2 and m >= -1 and m <= Land.RANDOM:
		lob.votes[id] = [g, m]
		if args.has("log"):
			print("[1] %s votes for %d on %d" % [roster[id].name, g, m])
		_push()

## Everyone's picks as [dino, game, map], the host's first.
func _votes() -> Array:
	var out := []
	if online:
		for id in roster:
			if id == 1:
				out.push_front([dinos[id].species if dinos.has(id) else 0, game, lob.pick])
			elif lob.votes.has(id):
				out.append([dinos[id].species if dinos.has(id) else 0, lob.votes[id][0], lob.votes[id][1]])
	return out

func _maps() -> void:
	var who := _votes()
	var key := str(who, game, lob.pick, pick)
	if key != maps_key:
		maps_key = key
		Screens.maps(menu, lob.pick if online else pick, online, _is_host(), game, who)

func _open_games() -> void:
	var key := str(rooms.list, rooms.asked, rooms.lost, open_page)
	if key != list_key or not menu.visible:
		list_key = key
		Screens.open_games(menu, rooms.list, open_page, rooms.asked, rooms.lost)

## Host: once every place has a person in it, counts down and starts by itself. An open game also keeps itself on the list.
func _gather(delta: float) -> void:
	if not online or page == "joining":
		return
	list_t -= delta
	if net and lob.open and list_t <= 0.0:
		list_t = 10.0
		net.list_me(not _playing() and _people() < _dome(), _dome(), game + 1, pick)
	var go: bool = phase == Phase.LOBBY and not moving and lob.auto and _people() >= 2 and _people() >= _dome()
	start_t = -1.0 if not go else GATHER if start_t < 0.0 else start_t - delta
	var left := ceili(start_t) if start_t >= 0.0 else -1
	if go and left <= 0:
		start_t = -1.0
		_begin()
	elif left != lob.left:
		lob.left = left
		if left > 0:
			sfx.ui("beep", 1.0, -10.0)
		_push()

## Someone who loses their connection, or takes the headset off, never says goodbye. So everyone keeps saying "still here".
func _online_tick(delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now - last_frame > 1500:       # we were the one asleep: give everybody a fresh start
		alive.clear()
	last_frame = now
	if net.status != MultiplayerPeer.CONNECTION_CONNECTED or page == "joining":
		return
	here_t -= delta
	if here_t <= 0.0:
		here_t = 1.0
		_here.rpc()
	for id in multiplayer.get_peers():
		if now - int(alive.get_or_add(id, now)) < SILENT * 1000.0:
			continue
		if net.hosting:
			alive.erase(id)
			net.disconnect_peer(id)
		elif id == 1:
			_leave("Lost touch with the host")
			return

@rpc("any_peer", "call_remote", "reliable")
func _here() -> void:
	alive[multiplayer.get_remote_sender_id()] = Time.get_ticks_msec()

## The Meta button, or holding a stick in: forward is wherever you're looking now.
func _face_me() -> void:
	player.calibrate()
	if page in ["home", "title"]:
		aligned = false
	if player.menu_open:
		came_round = true
		place_in = 0.1       # the headset takes a moment to settle

var came_round := false
## Turned away from the menu, or left it behind? After a second it comes round to you.
func _come_round(delta: float) -> void:
	var to := menu.global_position - player.cam.global_position
	var far := Vector2(to.x, to.z).length() > 3.5
	var at := Vector3(to.x, 0, to.z).normalized()
	var f := player.look()
	turned_t = turned_t + delta if far or Vector3(f.x, 0, f.z).normalized().dot(at) < 0.35 else 0.0
	if turned_t > 1.0:
		came_round = true
		_place_menu()

func _type(ch: String) -> void:
	if ch == "<":
		typed = typed.left(-1)
	elif typed.length() < 12 and not (ch == " " and (typed == "" or typed.ends_with(" "))):
		typed += ch
	Screens.typing(menu, typed)

func _input(e: InputEvent) -> void:       # a real keyboard works on the name screen too
	if not page in ["name", "code", "letters"] or not (e is InputEventKey) or not e.pressed:
		return
	get_viewport().set_input_as_handled()
	if page == "letters":
		var l := char(e.unicode).to_upper() if e.unicode > 0 else ""
		if e.keycode == KEY_BACKSPACE:
			_press("let:<")
		elif e.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			_press("let_go")
		elif e.keycode == KEY_ESCAPE:
			_go("friends")
		elif l != "" and l in Relay.LETTERS:
			_press("let:" + l)
		return
	if page == "code":
		var k := char(e.unicode) if e.unicode > 0 else ""
		if e.keycode == KEY_BACKSPACE:
			_press("num:<")
		elif e.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			_press("code_go")
		elif e.keycode == KEY_ESCAPE:
			_go("join")
		elif k != "" and k in "0123456789.":
			_press("num:" + k)
		return
	if e.keycode == KEY_BACKSPACE:
		_type("<")
	elif e.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_press("name_done")
	elif e.keycode == KEY_ESCAPE:
		_go(name_back)
	elif e.unicode > 0:
		var ch := char(e.unicode).to_upper()
		if ch == " " or Prefs.clean(ch) != "":
			_type(ch)

## The home screen's dinos take turns on the path.
func _show_off(delta: float) -> void:
	var on := page in ["home", "solo", "maps", "options", "name", "join", "code", "trials", "friends", "open", "voice", "letters", "title"] and not online and not args.has("auto")
	var fit := page == "skins" and menu.visible      # trying on skins, wherever the menu is
	on = on or fit or (page == "skins" and stage_dino != null)
	if backdrop and not fit:
		backdrop.visible = false
	if not on:
		if stage_dino:
			stage_dino.queue_free()
			stage_dino = null
		return
	stage_t -= delta
	if fit:
		stage_t = maxf(stage_t, 0.1)
	if fit != stage_fit and stage_dino:      # it steps over to the menu to be dressed, and back
		stage_dino.queue_free()
		stage_dino = null
	stage_fit = fit
	if fit and backdrop == null:       # something light behind it, so the pattern shows
		backdrop = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.75, 1.45)
		backdrop.mesh = q
		var bm := ShaderMaterial.new()
		bm.shader = Geo.shader("backdrop", "shader_type spatial; render_mode unshaded, blend_mix; void fragment(){ float r = length((UV-0.5)*2.0); ALBEDO = mix(vec3(0.80,0.86,0.62), vec3(0.30,0.45,0.24), r); ALPHA = smoothstep(1.0,0.9,r); }")
		backdrop.material_override = bm
		menu.add_child(backdrop)
	if backdrop:
		backdrop.visible = fit
	if stage_dino == null or stage_t <= 0.0 or (fit and stage_dino.species != skin_of):
		stage_t = 6.0
		var sp := skin_of if fit else 3 if stage_dino == null else (stage_dino.species + 1) % 4
		if stage_dino == null:
			stage_dino = DinoModel.new()
			add_child(stage_dino)
			if fit:       # a small one turns around beside the menu
				stage_dino.position = menu.global_position + menu.global_basis.x.normalized() * 1.5 + Vector3.DOWN * 0.38
				stage_dino.rotation.y = menu.global_rotation.y + PI / 2.0 - 0.8
			else:
				stage_dino.position = Vector3(STAGE.x, land.ground(STAGE.x, STAGE.z), STAGE.z)
				stage_dino.rotation.y = 0.95
		stage_dino.build(sp)
		stage_hat = []
		stage_dino.set_badge(Geo.glow(Color("38b6ff")))
		var big: float = [0.42, 0.34, 0.4, 0.2][sp] if fit else 1.0
		stage_dino.scale = Vector3.ONE * 0.6 * big
		create_tween().tween_property(stage_dino, "scale", Vector3.ONE * big, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var on_sp := stage_dino.species
	var hide: int = skin_look if fit and shelf == "skins" else Prefs.worn[on_sp]
	stage_dino.set_skin(hide)
	var wears: Array = Prefs.outfit[on_sp].duplicate()
	if fit and shelf in Skins.OUTFIT:
		wears[Skins.OUTFIT.find(shelf)] = skin_look
	var power := Skins.full_set(hide, wears)
	if stage_hat != [stage_dino, on_sp, wears, power]:
		stage_hat = [stage_dino, on_sp, wears, power]
		Gear.put(stage_dino, wears, power)
	stage_dino.set_team(Species.GREEN_SKIN, Species.TINT[on_sp] if fit and not Skins.COATS.has(hide) else 0.0, 0.0)      # patterns show in the colour you hide in
	stage_dino.mat.set_shader_parameter("lamp", 2.2 if fit else 1.0)
	if fit:
		stage_dino.rotate_y(delta * 0.6)
		stage_dino.animate(delta, 0.0, false, Basis.IDENTITY, Vector3.INF, Vector3.INF, 0.0)
		var mid := stage_dino.position + Vector3.UP * 0.36
		var from := player.cam.global_position
		backdrop.look_at_from_position(mid + (mid - from).normalized() * 0.75, from, Vector3.UP, true)
		return
	if stage_t < 4.6 and stage_t + delta >= 4.6:
		stage_dino.roar = 1.3
		sfx.roar(0, stage_dino.species, Prefs.use.call, stage_dino.position + Vector3.UP * 1.5, -7.0)
	var eye := player.cam.global_position - (stage_dino.position + Vector3.UP * 1.6)
	var turn := clampf(angle_difference(stage_dino.rotation.y, atan2(-eye.x, -eye.z)), -0.8, 0.8)
	stage_dino.animate(delta, 0.0, false, Basis(Vector3.UP, turn), Vector3.INF, Vector3.INF, 0.0)

func _place_menu() -> void:
	if page in ["home", "title"] and player.vr and not aligned:      # face everyone the right way for the home screen
		aligned = true
		var at := player.cam.global_position
		var now := atan2(player.cam.global_basis.z.x, player.cam.global_basis.z.z)
		player.rotate_y(_home_yaw() - now)
		player.global_position += at - player.cam.global_position
	var f := player.look()
	f.y = 0
	f = f.normalized() if f.length() > 0.1 else Vector3.FORWARD
	var eye := player.cam.global_position
	var side := f.cross(Vector3.UP)
	var flat := Basis.looking_at(f, Vector3.UP)
	if player.vr:
		menu.global_transform = Transform3D(flat, eye + f * 1.75 - Vector3.UP * 0.05)
		var g := f.rotated(Vector3.UP, 0.82 if page == "home" else -0.82)      # at home a dino stands on the right
		card.global_transform = Transform3D(Basis.looking_at(g, Vector3.UP), eye + g * 1.95 - Vector3.UP * 0.05)
	else:       # on a monitor: closer, and shifted left when something sits beside it
		var pair := page in WITH_CONTROLS
		var shift := 0.72 if pair else (0.55 if stage_dino != null or page in ["home", "title"] else 0.0)
		menu.global_transform = Transform3D(flat, eye + f * 1.3 - side * shift)
		var low := 0.3 if page in ["home", "title"] else 0.0       # leave the dino's head showing above it
		card.global_transform = Transform3D(flat, eye + f * 1.42 + side * 0.84 - Vector3.UP * low)
		player.pitch = 0.0
	menu.visible = true
	card.visible = page in WITH_CONTROLS
	turned_t = 0.0
	if came_round:
		came_round = false
		menu.pop()
	elif not page in ["goals", "box", "prize"]:       # those have their own way of moving
		menu.arrive()
		if not args.is_empty() and not args.has("arrive"):
			menu.settle()
	else:
		menu.pop()

func _toggle_menu() -> void:
	if player.menu_open:
		if page in ["quests", "road"] and quest_back in ["pause", "trial_pause"]:
			_close_menu()
		elif page in ["pause", "wait", "host", "trial_pause", "school_pause", "voice", "voice1", "voice2"] and (online or not page.begins_with("voice")):
			_close_menu()
		else:
			_place_menu()
	elif school:
		_go("school_pause")
	elif trial:
		_go("trial_pause")
	elif phase == Phase.RESULTS:
		_go("results")
	elif _playing():
		_go("pause")
	else:
		_go("host" if online and _is_host() else ("wait" if online else "home"))

func _close_menu() -> void:
	page = ""
	player.menu_open = false
	menu.visible = false
	card.visible = false
	place_in = 0.0

func _on_click(from: Vector3, dir: Vector3) -> void:
	if not menu.visible:
		return
	var b := menu.button_at(menu.hit(from, dir))
	if b:
		var id: String = b.get_meta("id")
		var was := page
		sfx.ui("click", 0.8 if id.ends_with("_no") or b.text in VRPanel.BACKS else 1.0)       # going back sounds lower
		_press(id)
		if page == was and menu.visible and not menu.over:
			menu.bounce(id)
	else:
		_go_on()

## A, Space or a click anywhere moves these pages along. Pages with a real choice on them wait for their buttons.
func _go_on() -> void:
	if not menu.visible or page_t < TAP_WAIT or not page in ["title", "won", "goals"]:
		return
	sfx.ui("click")
	_press({"title": "first_play", "won": "won_ok", "goals": "goals_ok"}[page])

func _press(id: String) -> void:
	if menu.over:
		menu.lift_over()
		if id == "tour_next" or not id.begins_with("tour_"):       # doing the thing counts as seeing it
			Tour.next(page)
	if id == "tour_next":
		return
	if id == "tour_skip":
		Tour.skip()
		return
	if id.begins_with("key:"):
		_type(id.trim_prefix("key:"))
		return
	if id.begins_with("game:"):
		var k := clampi(int(id.trim_prefix("game:")), 0, 2)
		if not _is_host():
			_want(k, -1)
			return
		game = k as Game
		if online:
			if phase == Phase.LOBBY:
				_fill_cpu()
			_push()
		_go(page)
		return
	if id.begins_with("room:"):
		want_open = false
		_meet(id.trim_prefix("room:"))
		return
	if id.begins_with("mute:"):
		var who := int(id.trim_prefix("mute:"))
		if not muted.erase(who):
			muted[who] = true
		_talk_page()
		return
	if id == "start_solo":
		id = "solo_hide"
	if id.begins_with("map:"):
		var k := clampi(int(id.trim_prefix("map:")), 0, Land.RANDOM)
		if _is_host():
			_choose_map(k)
		else:
			_want(-1, k)
		return
	if id.begins_with("skin_of:"):
		skin_of = clampi(int(id.trim_prefix("skin_of:")), 0, 3)
		skin_look = Skins.wearing(skin_of, shelf)
		_locker()
		return
	if id.begins_with("shelf_page:"):
		shelf_at = int(id.trim_prefix("shelf_page:"))
		_locker()
		return
	if id.begins_with("tier:"):
		inside_tier = clampi(int(id.trim_prefix("tier:")), 0, 2)
		_go("inside")
		return
	if id.begins_with("quest_go:"):
		_quest_go(int(id.trim_prefix("quest_go:")))
		return
	if id.begins_with("see:"):        # a prize that isn't yours yet, on the dino beside the menu
		var bits := id.split(":")
		if bits.size() == 3 and Skins.SHELVES.has(bits[1]) and not _playing() and trial == null:
			skins_back = page
			skin_of = quest_sp
			shelf = bits[1]
			shelf_for = []
			skin_look = clampi(int(bits[2]), 0, Skins.shelf(shelf).size() - 1)
			shelf_for = []
			_go("skins")
		return
	if id.begins_with("quest_of:"):
		quest_sp = clampi(int(id.trim_prefix("quest_of:")), 0, 3)
		_go(page)
		return
	if id.begins_with("own:"):        # put on something you've earned, or take it off
		var bits := id.split(":")
		if bits.size() == 4 and Skins.SHELVES.has(bits[2]):
			Quests.wear(clampi(int(bits[1]), 0, 3), [bits[2], int(bits[3])])
			_wear.rpc_id(1, Skins.look())
			_go(page)
		return
	if id.begins_with("tab:"):
		shelf = id.trim_prefix("tab:")
		skin_look = Skins.wearing(skin_of, shelf)
		_locker()
		return
	if id.begins_with("item:"):
		skin_look = int(id.trim_prefix("item:"))
		if not skin_look in Skins.shelf(shelf):
			skin_look = 0
		if Skins.put_on(skin_of, shelf, skin_look):
			_wear.rpc_id(1, Skins.look())
		if shelf == "call":        # hear it before you choose it
			var who := stage_dino.species if stage_dino else 3
			sfx.roar(0, who, skin_look, player.cam.global_position + player.look() * 2.0, -2.0)
			if stage_dino:
				stage_dino.roar = 1.0
		_locker()
		return
	if id.begins_with("trial_map:") or id.begins_with("trial_sp:"):
		if id.begins_with("trial_map:"):
			trial_map = clampi(int(id.get_slice(":", 1)), 0, 3)
		else:
			trial_sp = clampi(int(id.get_slice(":", 1)), 0, 3)
		Screens.trials(menu, trial_map, trial_sp)
		return
	if id.begins_with("let:"):
		var l := id.trim_prefix("let:")
		typed = typed.left(-1) if l == "<" else (typed + l).left(5)
		Screens.letters(menu, typed, "")
		return
	if id.begins_with("num:"):
		var k := id.trim_prefix("num:")
		typed = typed.left(-1) if k == "<" else (typed + k).left(15)
		Screens.code(menu, typed, "")
		return
	if id.begins_with("ip:"):
		_join(id.trim_prefix("ip:"))
		return
	match id:
		"solo", "join", "rules", "options": _go(id)
		"home":
			if land.kind != Land.JUNGLE and not online:
				_reset()
			else:
				_go(id)
		"trials": _go(id)
		"school": _start_school()
		"school_skip":
			_close_menu()
			school.skip()
		"school_play":
			_reset()
			if first_go:           # a first-timer goes straight into a round
				first_go = false
				_solo(false)
			else:
				_go("solo")
		"first_play":
			Prefs.met = true
			Prefs.save()
			_start_school()
			first_go = true
		"first_skip":
			Prefs.met = true
			Prefs.save()
			_go("home")
		"won_ok": won_t = 0.0
		"goals_ok":
			if goals and not goals.done():
				goals.finish()
			else:
				_past_goals()
		"trial_go": _start_trial()
		"trial_again":
			if trial:
				_line_up()
			else:
				_start_trial()
		"trial_list":
			_end_trial()
			_go("trials")
		"trial_home": _reset()
		"friends":
			finder.stop()
			_go("friends")
		"runs":
			open_page = 0
			rooms.begin()
			_go("open")
		"open_more":
			open_page += 1
			_open_games()
		"open_host", "online_host":
			want_open = id == "open_host"
			_meet()
		"online_code": _go("letters")
		"let_go":
			if Relay.good(typed):
				want_open = false
				_meet(typed)
			else:
				_go("letters", "A code is five letters")
		"quests":
			if not page in ["road", "quests"]:
				quest_back = page
				quest_sp = skin_of if page == "skins" else player.dino.species if player.dino and page != "home" else quest_sp
				if page == "skins":
					VRPanel.theme_pick(Prefs.use.theme)
			_go("quests")
		"quests_no": _go(quest_back)
		"road": _go("road")
		"prize_ok":
			quest_news = {"quests": [], "prizes": []}
			_go(quest_next)
		"maps":
			maps_back = page
			_go("maps")
		"maps_no": _go(maps_back)
		"skins":
			skins_back = page
			skin_of = player.dino.species if player.dino and page != "home" else (stage_dino.species if stage_dino else 0)
			skin_look = Skins.wearing(skin_of, shelf)
			_go("skins")
		"skins_no":
			VRPanel.theme_pick(Prefs.use.theme)
			Screens.controls(card, player.vr)
			_go(skins_back)
		"box":
			if not page in ["box", "inside"]:
				box_back = page
				if page == "skins":
					VRPanel.theme_pick(Prefs.use.theme)
			box = Unbox.new()
			_go("box")
		"box_no": _go(box_back)
		"inside": _go("inside")
		"box_open":
			var x := Skins.open_box()
			if not x.is_empty():
				box.open(x)
		"box_done":
			box = Unbox.new()
			_go("box")
		"box_try":        # straight to the locker, with it on
			var x: Array = box.prize
			if not x.is_empty():
				box = Unbox.new()
				skins_back = "box"
				skin_of = player.dino.species if player.dino and online else Quests.last
				shelf = x[0]
				Skins.put_on(skin_of, shelf, x[1])
				shelf_for = []
				_go("skins")
				_press("item:%d" % x[1])
		"code": _go("code")
		"code_go":
			var m := Finder.mine()
			var ip := Finder.address(typed, "" if m.is_empty() else m[0])
			if ip == "":
				_go("code", "That's two numbers with a dot, like 4.37")
			else:
				_join(ip)
		"refresh":
			finder.start_search()
			join_note = "Searching again from the start"
			note_t = 2.5
			_list_games()
		"cancel":
			var by_code := net != null
			_reset()
			_go("friends" if by_code else "join")
		"name":
			name_back = page
			_go("name")
		"surprise":
			typed = Prefs.surprise()
			Screens.typing(menu, typed)
		"name_done":
			var n := Prefs.clean(typed)
			var bad := DinoId.wrong(n) if n != "" else ""       # nothing typed keeps the old one
			if bad != "":
				Screens.typing(menu, typed, bad)
				return
			if n != "":
				Prefs.player_name = n
				roster[my_id].name = n
				_sync_dinos()
				Prefs.save()
			_go(name_back)
		"set_ring", "set_turn", "set_comfort", "set_mouse", "set_full", "set_sound", "set_stick", "set_buzz":
			match id:
				"set_ring": Prefs.ring = not Prefs.ring
				"set_turn": Prefs.smooth_turn = not Prefs.smooth_turn
				"set_sound":
					Prefs.loud = posmod(Prefs.loud - 1, 5)
					Sfx.set_loud()
				"set_stick":
					Prefs.lefty = not Prefs.lefty
					Screens.controls(card, player.vr)
				"set_buzz":
					Prefs.rumble = not Prefs.rumble
					player.buzz()
				"set_comfort": Prefs.comfort = not Prefs.comfort
				"set_mouse": Prefs.mouse = Prefs.mouse + 0.25 if Prefs.mouse < 1.9 else 0.5
				"set_full":
					Prefs.full = not Prefs.full
					player.full_screen(Prefs.full)
			Prefs.save()
			Screens.options(menu)
		"tour":
			Tour.again()
			_go("home")
		"recentre":
			_face_me()
		"voice":
			voice_back = page
			_go("voice")
		"voice_back": _go(voice_back)
		"voice_ask": _go("voice1")
		"voice_sure": _go("voice2")
		"voice_no": _go("voice")
		"voice_on":
			_voice_on(true)
			_go("voice")
		"voice_off":
			_voice_on(false)
			_go("voice")
		"mic":
			mic = not mic
			_go("voice")
		"auto":
			lob.auto = not lob.auto
			_push()
			_go("host")
		"solo_hide": _solo(false)
		"solo_seek": _solo(true)
		"host": _host()
		"quit": get_tree().quit()
		"start": _begin()
		"again": _again.rpc_id(1)
		"close": _close_menu()
		"explore":
			_close_menu()
			player.say("EXPLORE!", Screens.LIME, 1.8)
			player.show_picker()
		"leave":
			first_go = false
			_leave()
		"settings":
			if online:
				phase = Phase.LOBBY
				_no_crew()
				seekers = {}
				_push()
				_go("host")
			else:
				_leave()
				_go("solo")
		"cpu":
			cpu_seeker = not cpu_seeker
			_fill_cpu()
			_push()
			_go("host")
		"game", "race_dino":
			if id == "game":
				game = (game + 1) % 3 as Game
			else:
				race_sp = (race_sp + 1) % 4
			if online:
				_push()
			_go(page)
		"more", "fewer" when page == "solo":
			Prefs.dome = clampi(Prefs.dome + (1 if id == "more" else -1), 2, MAX_PLAYERS)
			Prefs.save()
			_go("solo")
		"more", "fewer":
			dome = _dome() + (1 if id == "more" else -1)
			dome = _dome()
			Prefs.dome = dome
			Prefs.save()
			_fill_cpu()
			_push()
			_go("host")
		"solo_size":
			Prefs.dome = Prefs.dome + 1 if Prefs.dome < MAX_PLAYERS else 2
			Prefs.save()
			_go("solo")

## Redraws the locker. On the menus shelf, the page tries on the theme you're looking at.
func _locker() -> void:
	VRPanel.theme_pick(skin_look if shelf == "theme" else Prefs.use.theme)
	if shelf_for != [shelf, skin_of]:       # opens at whatever you're looking at
		shelf_for = [shelf, skin_of]
		shelf_at = maxi(0, Skins.order(shelf, skin_of).find(skin_look)) / Skins.PAGE
	Screens.locker(menu, shelf, skin_of, skin_look, shelf_at)

# ---------------------------------------------------------------- Dino School

var school_xp := 0

func _start_school() -> void:
	if online or moving:
		return
	_reset()
	school = School.new()
	add_child(school)
	school.finished.connect(_school_over)
	school.begin(self)
	_close_menu()
	hud_key = ""

func _end_school() -> void:
	if school:
		school.queue_free()
		school = null
	if pointer:
		pointer.visible = false

func _school_over() -> void:
	_end_school()
	_drop(School.DUMMY)
	_sync_dinos()
	school_xp = 0 if Prefs.schooled else School.XP
	Skins.gain(school_xp)
	if school_xp > 0:
		Prefs.tickets += School.TICKETS
	Prefs.schooled = true
	Prefs.save()
	sfx.ui("win")
	_go("school_done")

# ---------------------------------------------------------------- time trials

func _start_trial() -> void:
	if moving or online:
		return
	_end_trial()
	moving = true
	await _move_to(trial_map)
	moving = false
	if online or _playing():
		return
	for id in roster.keys():
		if id != my_id:
			_drop(id)
	seekers = {}
	phase = Phase.LOBBY
	_sync_dinos()
	trial = Trial.new()
	add_child(trial)
	trial.setup(trial_map, trial_sp, land, player.dino)
	trial.passed.connect(func(i: int, of: int):
		sfx.ui("ring", 0.9 + 0.25 * i / of)
		if trial.sp == Species.TRIKE:
			sfx.at("smash", player.dino.global_position, 1.0, 2.0)
		_quest("gate", 1, trial.sp)
		player.buzz(0.6, 0.12))
	trial.finished.connect(_trial_over)
	_line_up()

func _line_up() -> void:
	_quest_round()
	var d := player.dino
	d.set_species(trial.sp, false)
	d.halt()
	d.velocity = Vector3.ZERO
	d.cooldown = 0.0
	d.stamina = 1.0
	d.frozen = 0.0
	trial.again()
	d.global_position = trial.start()
	_face_course(trial.stops[0][0])
	last_beep = -1
	_close_menu()

## Turns you the way the path to the first gate sets off, not into the rock that's in between.
func _face_course(first: Vector3) -> void:
	var at := player.dino.global_position
	var route := land.path(at, Vector2(first.x, first.z))
	var to := Vector2(first.x - at.x, first.z - at.z)
	if route.size() > 5 and player.dino.species != Species.PTERA:
		to = route[5] - Vector2(at.x, at.z)
	var now := atan2(player.cam.global_basis.z.x, player.cam.global_basis.z.z) if player.vr else player.rotation.y
	player.rotate_y(atan2(-to.x, -to.y) - now)
	player.pitch = 0.0

func _end_trial() -> void:
	if trial:
		trial.queue_free()
		trial = null
	if pointer:
		pointer.visible = false

func _trial_over(secs: float) -> void:
	var got := trial.keep(secs)
	trial_news = {"time": secs, "medal": got[1], "new": got[2], "xp": got[3], "best": Prefs.times[Trial.key(trial.map, trial.sp)]}
	got_xp += got[3]
	_quest("trial", 1, trial.sp)
	if got[1] > 0:
		_quest("medal", 1, trial.sp)
	trial_news.xp = got_xp
	sfx.ui("medal" if got[1] > 0 else "win")
	player.buzz(1.0, 0.4)
	if not args.has("trialtest"):
		get_tree().create_timer(0.8).timeout.connect(func():
			if trial and trial.done:
				_after("trial_done"))

# ---------------------------------------------------------------- racing

## Host: sets out the course and a starting grid, two by two behind the last checkpoint.
func _begin_race() -> void:
	var t := Trial.new()
	add_child(t)
	t.plan_race(race_sp if game == Game.SAME else -1, land)
	var stops := t.stops
	t.queue_free()
	var ids := roster.keys()
	ids.shuffle()
	var from: Vector3 = stops[-1][0]
	var to: Vector3 = stops[0][0]
	var f := Vector2(to.x - from.x, to.z - from.z).normalized()
	var used := []
	for i in ids.size():
		var p := Vector2(from.x, from.z) - f * (1.0 + (i / 2) * 2.0) + f.orthogonal() * (1.1 if i % 2 else -1.1)
		var c := land.open_near(p)
		for tries in 40:
			if not Vector2(c) in used and (tries > 25 or not land.covered(Vector3(c.x, 0, c.y))):      # nobody starts inside a bush
				break
			c = land.open_near(p + Vector2.from_angle(tries * 2.4) * (0.6 + tries * 0.12))
		used.append(Vector2(c))
		roster[ids[i]].x = float(c.x)
		roster[ids[i]].z = float(c.y)
		stats[ids[i]].merge({"at": 0, "secs": 0.0, "place": 0, "of": ids.size(), "part": 0.0, "out": false, "caught": 0, "hid": 0.0, "first": false}, true)
	winner = ""
	_course.rpc(stops)
	_state.rpc(Phase.GRID, 4.0, roster, {}, stats, "", land.kind, _extra())

@rpc("authority", "call_local", "reliable")
func _course(stops: Array) -> void:
	way = []
	if stops.size() < 2 or stops.size() > 40:
		return
	for s in stops:
		if not (s is Array and s.size() == 3 and s[0] is Vector3 and s[0].is_finite() and (s[1] is int) and (s[2] is float)):
			way = []
			return
		way.append(s)

func _line_up_race() -> void:
	_end_trial()
	_end_race()
	_close_menu()
	for d in dinos.values():
		if not d.owned:
			continue
		if game == Game.SAME:
			d.set_species(race_sp, false)
		elif d.pid < 0:
			d.set_species([Species.RAPTOR, Species.PTERA, Species.REX, Species.TRIKE][randi() % 4], false)
		_spawn(d)
	_quest_round()
	in_it = way.size() > 1 and stats.has(my_id) and player.dino != null
	if way.is_empty():
		return
	for d in dinos.values():
		if not d.owned:
			continue
		var t := Trial.new()
		add_child(t)
		t.join_race(race_sp if game == Game.SAME else -1, way, d, d.pid == my_id)
		if d.pid == my_id:
			race = t
			t.passed.connect(func(i: int, of: int):
				sfx.ui("ring", 0.9 + 0.25 * i / of)
				if not t.wild and t.sp == Species.TRIKE:
					sfx.at("smash", player.dino.global_position, 1.0, 2.0)
				player.buzz(0.6, 0.12)
				_quest("gate", 1, player.dino.species)
				if t.laps > 1 and i < of and i % way.size() == 0:
					player.say("LAST LAP!" if i / way.size() == t.laps - 1 else "LAP %d" % (i / way.size() + 1), Color("ffd23a"), 1.6)
				_gate.rpc_id(1, i, race_t))
			t.finished.connect(func(_s: float):
				sfx.ui("medal")
				player.buzz(1.0, 0.4)
				player.say("FINISHED!", Species.GREEN, 2.5))
		else:
			rigs[d.pid] = t
			t.passed.connect(func(i: int, _of: int): _passed(d.pid, i, race_t))
		for c in d.get_children():
			if c is Bot:
				c.racing = t
				c.bound = -1
				c.verve = 1.0 if d.pid == my_id else randf_range(0.86, 1.0)
	_face_course(way[0][0])
	player.show_picker()

func _race_go() -> void:
	for t in rigs.values() + ([race] if race else []):
		t.running = true
	if race:
		player.say("GO!", Species.GREEN, 0.9)
	sfx.ui("go")

func _end_race() -> void:
	for t in rigs.values() + ([race] if race else []):
		t.queue_free()
	rigs = {}
	race = null
	for d in dinos.values():
		d.boost = 1.0
		for c in d.get_children():
			if c is Bot:
				c.racing = null
	if pointer and trial == null:
		pointer.visible = false

## Everyone reports their own checkpoints; the host keeps count, in order.
@rpc("any_peer", "call_local", "reliable")
func _gate(i: int, secs: float) -> void:
	if _is_host():
		_passed(multiplayer.get_remote_sender_id(), i, secs)

func _passed(id: int, i: int, secs: float) -> void:
	if phase != Phase.RACE or not stats.has(id) or way.is_empty():
		return
	var st: Dictionary = stats[id]
	if st.get("out", true) or i != st.at + 1 or not is_finite(secs):
		return
	st.at = i
	if i == _race_len():
		st.secs = clampf(secs, race_t - 2.0, race_t)       # their own clock, so a slow connection costs nothing
		if id > 0:
			clock = minf(clock, RACE_LAST)
	_push()

func _race_len() -> int:
	return way.size() * (Trial.LAPS if game == Game.WILD else 1)

func _race_host() -> void:
	if phase == Phase.GRID and clock <= 0.0:
		_state.rpc(Phase.RACE, RACE_MOST, roster, seekers, stats, "", land.kind, _extra())
	elif phase == Phase.RACE:
		var going := roster.keys().filter(func(i): return i > 0 and not stats[i].get("out", true) and stats[i].secs <= 0.0)
		if clock <= 0.0 or going.is_empty():
			var order := _order()
			for k in order.size():
				var st: Dictionary = stats[order[k]]
				st.place = k + 1
				st.of = order.size()
				st.part = float(st.at) / _race_len()
			_finish("race")

## Who's ahead: finishers by time, then by checkpoints, then by how near the next one is.
func _order() -> Array:
	var ids := roster.keys().filter(func(i): return stats.has(i) and not stats[i].get("out", true) and dinos.has(i))
	var score := {}
	for id in ids:
		var st: Dictionary = stats[id]
		if st.secs > 0.0:
			score[id] = -st.secs + 1e6
		else:
			var to: Vector3 = way[int(st.at) % way.size()][0]
			score[id] = st.at * 1000.0 - to.distance_to(dinos[id].global_position)
	ids.sort_custom(func(a, b): return score[a] > score[b])
	return ids

func _race_rows() -> Array:
	var rows := []
	for id in roster:
		var st: Dictionary = stats.get(id, {})
		if st.get("place", 0) > 0:
			rows.append({"place": st.place, "name": roster[id].name, "sp": dinos[id].species if dinos.has(id) else 0, "me": id == my_id, "secs": st.secs, "at": st.at, "of": _race_len(), "wins": st.wins, "hat": Skins.outfit(roster[id].skins, dinos[id].species)[0], "badge": roster[id].skins[Skins.BADGE]})
	rows.sort_custom(func(a, b): return a.place < b.place)
	return rows

static func nth(k: int) -> String:
	return "%d%s" % [k, ["TH", "ST", "ND", "RD"][k] if k < 4 else "TH"]

func _race_tick(delta: float) -> void:
	if not _racing():
		return
	if phase == Phase.RACE and not halted:
		race_t += delta
	for t in rigs.values() + ([race] if race else []):
		t.held = halted
	if phase == Phase.GRID:
		for d in dinos.values():
			if d.owned:
				d.frozen = 0.2
		var n := ceili(clock)
		if n != last_beep and n > 0 and n < 4:
			last_beep = n
			player.say(str(n), Color("ffd23a"), 1.0)
			sfx.ui("beep")
	for d in dinos.values():
		d.boost = Trial.EVEN[d.species] if game == Game.WILD else 1.0
	pointer.visible = race != null and page == "" and not race.over()
	if pointer.visible:
		pointer.aim(race.spot())
	var order := _order()
	var place := order.find(my_id) + 1
	var note := "WATCHING THIS ONE"
	var at: int = race.next if race else 0
	if place > 0:
		note = "%s of %d" % [nth(place), order.size()]
		if game == Game.WILD and at < _race_len():
			note += "   |   LAP %d of %d" % [at / way.size() + 1, Trial.LAPS]
	if phase == Phase.RACE and clock < RACE_LAST:
		note += "   |   ENDS IN %d" % ceili(clock)
	var mine: float = stats[my_id].get("secs", 0.0) if stats.has(my_id) else 0.0
	var show := mine if mine > 0.0 else race_t if phase == Phase.RACE else 0.0
	var key := "race %.1f %d %s" % [show, at, note]
	if key != hud_key:
		hud_key = key
		Screens.trial_strip(player.hud, Trial.clock(show), at, _race_len(), note, Trial.METAL[3 if place == 1 else 2 if place == 2 else 1 if place == 3 else 0])

func _trial_tick() -> void:
	if trial == null:
		return
	trial.held = page != "" or away
	pointer.visible = page == "" and not trial.done and trial.next < trial.stops.size()
	if page != "" or trial.done:
		return
	pointer.aim(trial.middle(trial.next))
	if not trial.running:
		var n := ceili(trial.wait)
		if n != last_beep:
			last_beep = n
			player.say(str(n), Color("ffd23a"), 1.0)
			sfx.ui("beep")
	elif last_beep > 0:
		last_beep = 0
		player.say("GO!", Species.GREEN, 0.9)
		sfx.ui("go")
	var aim_for := 3
	while aim_for > 1 and trial.secs > Trial.target(trial.map, trial.sp, aim_for):
		aim_for -= 1
	var late := trial.secs > Trial.target(trial.map, trial.sp, 1)
	var note := "Finish for XP" if late else "%s: %s" % [Trial.MEDALS[aim_for].capitalize(), Trial.clock(Trial.target(trial.map, trial.sp, aim_for))]
	var key := "trial %.1f %d %s" % [trial.secs, trial.next, note]
	if key != hud_key:
		hud_key = key
		Screens.trial_strip(player.hud, Trial.clock(trial.secs), trial.next, trial.stops.size(), note, Trial.METAL[0 if late else aim_for])

func _menu_tick(delta: float) -> void:
	if place_in > 0.0:
		place_in -= minf(delta, 0.02)      # count frames, not loading hiccups
		if place_in <= 0.0 and player.menu_open:
			_place_menu()
	if note_t > 0.0:
		note_t -= delta
		if note_t <= 0.0:
			join_note = ""
	if player.vr and menu.visible:
		_come_round(delta)
	if page == "open":
		_open_games()
	if page in ["host", "wait"]:
		refresh_t -= delta
		if refresh_t <= 0.0:
			refresh_t = 1.0
			_lobby()
	if page == "join":
		refresh_t -= delta
		if refresh_t <= 0.0:
			refresh_t = 0.7
			_list_games()
	if not menu.visible:
		return
	menu.tick(minf(delta, 0.05))
	if menu.over == null and menu.settled():
		Tour.lay(menu, page, player.dino.species if player.dino else 0)
	Tour.tick(menu, delta)
	if page == "home" and args.is_empty():
		menu.beckon("solo")
	if page == "goals" and goals:
		var sound := goals.tick(minf(delta, 0.05))
		if sound != "":
			sfx.ui(sound)
			player.buzz(0.5, 0.12)
	elif page == "box" and box:
		var sound := box.tick(minf(delta, 0.05))
		if sound != "":
			sfx.ui(sound)
			player.buzz(0.4, 0.06)
	elif page == "results" and phase == Phase.RESULTS and str(_crew_now()) != crew_key:
		_scores()
	var b: Button = null
	if player.vr:
		for h in player.hands:
			var spot := menu.hit(h.global_position, -h.global_basis.z)
			if spot.x >= 0.0:
				player.laser_len = clampf(h.global_position.distance_to(menu.global_position), 0.3, 4.0)
			var c := menu.button_at(spot)
			if c:
				b = c
	else:
		var mp := get_viewport().get_mouse_position()
		b = menu.button_at(menu.hit(player.cam.project_ray_origin(mp), player.cam.project_ray_normal(mp)))
	if menu.highlight(b):
		sfx.ui("click", 1.6, -16.0)

func _list_games() -> void:
	if args.has("find") and not finder.found.is_empty() and finder.found.values()[0].count >= MAX_PLAYERS:
		print("found a full game")
	elif args.has("find") and not finder.found.is_empty() and finder.found.values()[0].proto == Finder.PROTO:
		print("found ", finder.found.values()[0].room)
		_join(finder.found.keys()[0])
		return
	var games := []
	var rooms := {}
	for ip in finder.found:
		var g: Dictionary = finder.found[ip]
		if rooms.has(g.id):
			continue
		rooms[g.id] = true
		if g.proto != Finder.PROTO:
			games.append({"id": "", "ok": false, "text": "%s: %s" % [DinoId.room(g.room), "host needs to update to " + VERSION if g.proto < Finder.PROTO else "you need to update"]})
		elif g.count >= MAX_PLAYERS:
			games.append({"id": "", "ok": false, "text": "%s: full" % DinoId.room(g.room)})
		else:
			games.push_front({"id": "ip:" + ip, "ok": true, "text": "%s  (%d/%d)" % [DinoId.room(g.room), g.count, MAX_PLAYERS]})
	var m := Finder.mine()
	var me := "" if m.is_empty() else m[0]
	var slow := finder.searched > 8.0
	var key := str(games, join_note, slow, me)
	if key != list_key:
		list_key = key
		Screens.join(menu, games, join_note, slow, me, VERSION)
		if args.has("log"):
			print("LIST ", games.map(func(x): return x.text))

# ---------------------------------------------------------------- testing: godot --path . -- --shots=folder | --host --auto --log ...

func _test_args() -> void:
	if args.has("talk"):       # pretend microphone: a wav file
		_fake_mic(args.talk)
	if args.has("voicetest"):
		_voice_test()
	if args.has("host"):
		_host()
		cpu_seeker = not args.has("nocpu")
		game = int(args.get("race", "0")) as Game
		race_sp = int(args.get("sp", "0"))
		dome = int(args.get("dome", "1"))
		_fill_cpu()
		_push()
		if args.has("start"):
			get_tree().create_timer(float(args.start)).timeout.connect(_begin)
	elif args.has("find"):
		_go("join")
	elif args.has("code"):
		_go("code")
		typed = args.code
		_press("code_go")
	elif args.has("skins"):
		_skin_test()
	elif args.has("tour"):
		_tour()
	elif args.has("trialtest"):
		_trial_test()
	elif args.has("school"):
		_school_test()
	elif args.has("quests"):
		_quest_test()
	elif args.has("buttons"):
		_button_test()
	elif args.has("pages"):
		_page_shots()
	elif args.has("store"):
		_store_art()
	elif args.has("gear"):
		_gear_shots()
	elif args.has("relay"):
		_relay_test()
	elif args.has("roamtest"):
		_roam_test()
	elif args.has("nettest"):
		_net_test()
	elif args.has("join"):
		_join(args.join)
	elif args.has("solo"):
		game = int(args.get("race", "0")) as Game
		race_sp = int(args.get("sp", "0"))
		_solo(args.solo == "seek")
	if args.has("rounds"):      # play many quick rounds and report how the seeker does
		_measure(int(args.rounds))
	if args.has("again"):
		get_tree().create_timer(float(args.again)).timeout.connect(func(): _again.rpc_id(1))
	if args.has("rules"):
		_rules_test()
	if args.has("ending"):
		_test("run")
	if args.has("crew"):
		_test("crew")
	if args.has("moves"):
		_moves_test()
	if args.has("faces"):
		_faces()
	if args.has("shots"):
		_shots()
	if args.has("jumps"):
		_jumps()
	if args.has("abilities"):
		_abilities()

## Tests that live outside the game itself.
func _test(what: String) -> void:
	var t: Node = load("res://tests/ending.gd").new()
	add_child(t)
	t.call(what, self)

func _pose(sp: int, p: Vector3, yw: float) -> Dino:
	var d := Dino.new()
	add_child(d)
	d.set_species(sp, false)
	d.global_position = p
	d.net_pos = p
	d.net_yaw = yw
	d.yaw = yw
	d.title = ""
	return d

func _faces() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(430, 300)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var c := Camera3D.new()
	c.fov = 28
	vp.add_child(c)
	for i in 4:
		var m := DinoModel.new()
		vp.add_child(m)
		m.build(i)
		m.set_badge(Geo.glow(Color("38b6ff")))
		for k in 30:
			m.animate(0.02, 0.0, false, Basis.IDENTITY, Vector3.INF, Vector3.INF, 0.0)
		m.skel.set_bone_pose_rotation(m.b["jaw"], Quaternion.IDENTITY)
		var h: Vector3 = m.at["head"] + Vector3(0, [-0.02, 0.02, -0.02, 0.0][i], [-0.12, 0.0, -0.1, -0.35][i])
		var dist: float = [2.5, 4.6, 2.9, 5.2][i]
		c.look_at_from_position(h + Vector3(0.85, 0.12, -0.62).normalized() * dist, h)
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://assets/face_%s.png" % Species.of(i).file)
		m.queue_free()
		await get_tree().process_frame
	get_tree().quit()

func _shots() -> void:
	var dir: String = args.shots
	await get_tree().create_timer(0.6).timeout
	await _snap(dir + "/menu.png")
	_go("rules")
	await get_tree().create_timer(0.4).timeout
	await _snap(dir + "/rules.png")
	menu.visible = false
	card.global_transform = Transform3D(player.cam.global_basis, player.cam.global_position - player.cam.global_basis.z * 0.85)
	Screens.controls(card, true)
	await get_tree().create_timer(0.3).timeout
	await _snap(dir + "/vrcard.png")
	Screens.controls(card, player.vr)
	for pg in ["home", "name", "options", "solo", "join", "code", "host"]:
		if pg == "host":
			_host()
			_add(7, "MIGHTY HORN")
			dome = 6
			_fill_cpu()
			_pretend_talk([7])
			_sync_dinos()
			dinos[7].set_species(1, false)
		_go(pg)
		await get_tree().create_timer(0.5).timeout
		await _snap(dir + "/" + pg + ".png")
		if pg == "join":
			finder.found["192.168.4.20"] = {"room": "RUBY'S GAME", "count": 2, "id": "a", "proto": Finder.PROTO, "seen": Time.get_ticks_msec()}
			finder.found["192.168.4.21"] = {"room": "MIGHTY REX'S GAME", "count": 1, "id": "b", "proto": 3, "seen": Time.get_ticks_msec()}
			_list_games()
			await _snap(dir + "/join2.png")
			finder.stop()
	_leave()
	player.vr = true            # how the headset lays it out
	Screens.pc = false
	player.rotation.y = _home_yaw()
	Screens.controls(card, true)
	for pg in ["home", "options", "host"]:
		if pg == "host":
			_host()
		_go(pg)
		await get_tree().create_timer(1.8).timeout
		await _snap(dir + "/vr_" + pg + ".png")
	_close_menu()
	player.show_picker()
	await get_tree().create_timer(0.4).timeout
	await _snap(dir + "/vr_picker.png")
	player.picker_t = 0.0
	player.vr = false
	Screens.pc = true
	Screens.controls(card, false)
	_leave()
	_close_menu()
	card.visible = false
	menu.visible = false
	var cam := Camera3D.new()
	cam.fov = 60
	add_child(cam)
	cam.current = true
	player.hide()
	var spot := Vector3(3.4, 0, 11.9)
	spot.y = land.ground(spot.x, spot.z)
	for i in 4:
		var d := _pose(i, spot, 0.75)
		var far: float = [3.9, 5.2, 4.4, 6.4][i]
		var mid: float = [1.0, 1.0, 1.0, 1.6][i]
		cam.look_at_from_position(spot + Vector3(-0.98, 0.0, 0.2) * far + Vector3.UP * 1.6, spot + Vector3.UP * mid)
		await get_tree().create_timer(0.35).timeout
		await _snap(dir + "/dino%d.png" % i)
		d.queue_free()
	var g1 := _pose(0, spot, 0.9)
	g1.set_team(false, true)
	var g2 := _pose(3, spot + Vector3(2.6, 0, -2.2), 1.2)
	g2.set_team(true, true)
	cam.look_at_from_position(spot + Vector3(-5.4, 1.7, 0.9), spot + Vector3(1.0, 1.3, -0.8))
	await get_tree().create_timer(0.35).timeout
	await _snap(dir + "/teams.png")
	g1.queue_free()
	g2.queue_free()
	for v in [["dome", Vector3(1.2, 9.0, 15.5), Vector3(0, 1.5, -2)], ["path", Vector3(-3, 1.6, 12.8), Vector3(8, 1.8, 8)], ["water", Vector3(-10.5, 1.8, -2.5), Vector3(-19, 2.6, -6.4)], ["tunnel", Vector3(9, 1.6, 0.3), Vector3(0, 1.5, 0)]]:
		cam.look_at_from_position(v[1], v[2])
		await _snap(dir + "/%s.png" % v[0])
	cam.queue_free()
	player.show()
	player.cam.current = true
	Prefs.dome = 6
	_solo(false)
	_pretend_talk([-1, -2])
	for i in 4:
		player.dino.set_species(i)
		player.show_picker()
		await get_tree().create_timer(0.9).timeout
		await _snap(dir + "/fp%d.png" % i)
	seekers[1] = true
	stats[-9].caught = 2
	phase = Phase.SEEK
	player.dino.seen_speed = 6.0
	for i in 3:
		var o: Dino = dinos[[-9, -1, -2][i]]
		o.set_process(false)
		o.noise = [0.9, 0.5, 0.2][i]
		o.global_position = player.cam.global_position + player.look().rotated(Vector3.UP, [0.7, -1.6, 2.9][i]) * [6.0, 5.0, 3.0][i]
	await get_tree().create_timer(0.5).timeout
	await _snap(dir + "/ring.png")
	Screens.strip(player.hud, "1:32", 4, 3, "FIND THE GREEN DINOS", true, 4)
	await _snap(dir + "/loud.png")
	hud_key = ""
	player.picker_t = 0.0
	seekers = {-9: true}
	_sync_dinos()
	for i in 2:
		dinos[-1 - i].set_process(true)
		dinos[-1 - i].global_position = player.dino.global_position + player.look().rotated(Vector3.UP, [0.12, -0.35][i]) * [4.0, 5.0][i]
	await get_tree().create_timer(0.2).timeout
	await _snap(dir + "/talk.png")
	_finish("seeker")
	await get_tree().create_timer(0.5).timeout
	await _snap(dir + "/won.png")
	got_xp = 60
	_go("results")
	await get_tree().create_timer(0.4).timeout
	await _snap(dir + "/results.png")
	_leave()
	Prefs.saving = false
	for k in Prefs.have:
		Prefs.have[k] = 0
	Prefs.xp = 2600            # prizes waiting
	_go("home")
	await get_tree().create_timer(0.4).timeout
	await _snap(dir + "/home_prize.png")
	get_tree().quit()

func _snap(path: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func _measure(n: int) -> void:
	for i in n:
		var trail := []
		var nxt := 170.0
		while phase != Phase.RESULTS:
			await get_tree().process_frame
			if _racing():
				continue
			if phase == Phase.SEEK and clock < nxt and dinos.has(SEEKER_BOT):
				nxt -= 15.0
				var sd: Dino = dinos[SEEKER_BOT]
				trail.append("%.0f,%.1f,%.0f%s" % [sd.global_position.x, sd.global_position.y, sd.global_position.z, "f" if sd.flyer() else ""])
				var bot: Bot = sd.get_children().filter(func(c): return c is Bot)[0]
				var who := ""
				for d in dinos.values():
					if not d.seeker:
						who += " %s@%.0fm" % ["f" if d.flyer() else "g", d.global_position.distance_to(sd.global_position)]
				trail.append("[%s fz%.1f sh%.1f%s]" % ["CHASE" if bot.target else "look", sd.frozen, sd.shift_t, who])
		if winner == "race":
			print("RACE %s sp=%d on %s: %s" % [GAMES[game], race_sp, Land.NAMES[land.kind], _race_rows().map(func(x): return "%d %s %s %.1fs %d/%d%s" % [x.place, x.name, Species.of(x.sp).name, x.secs, x.at, x.of, " (me, +%d XP)" % got_xp if x.me else ""])])
			_begin()
			await get_tree().process_frame
			continue
		if args.has("trail"):
			print("TRAIL ", trail)
		var hid := []
		for id in roster:
			if not stats[id].first:
				hid.append("%d%s" % [int(stats[id].hid), "" if seekers.has(id) else "*"])
		print("ROUND winner=%s found=%d/%d times=%s length=%d" % [winner, seekers.size() - 1, roster.size() - 1, hid, int(ROUND_LEN() - clock)])
		_begin()
		await get_tree().process_frame
	get_tree().quit()

## Checks who can tag whom, and how rounds end.
func _rules_test() -> void:
	var ok := true
	for c in [["raptor tags rex", 0, 3, true], ["raptor tags flyer", 0, 2, false], ["flyer tags raptor", 2, 0, false], ["flyer tags flyer", 2, 2, true]]:
		_reset()
		cpu_seeker = true
		dome = 2
		_fill_cpu()
		_begin()
		phase = Phase.SEEK
		clock = 100.0
		var a: Dino = dinos[SEEKER_BOT]
		var b: Dino = dinos[-1]
		a.set_species(c[1], false)
		b.set_species(c[2], false)
		a.shift_t = 0.0
		a.swap_t = 0.0
		b.swap_t = 0.0
		a.frozen = 0.0
		b.global_position = a.global_position + Vector3(0.5, 0, 0)
		_do_tag(SEEKER_BOT, -1)
		var got := seekers.has(-1)
		ok = ok and got == c[3]
		print("RULE %s: %s %s" % [c[0], got, "ok" if got == c[3] else "WRONG"])
	# last hider caught ends the round for the seekers
	dinos[1].set_species(2, false)
	dinos[1].swap_t = 0.0
	dinos[1].global_position = dinos[SEEKER_BOT].global_position
	_do_tag(SEEKER_BOT, 1)
	print("RULE all found: phase=%s winner=%s" % [Phase.keys()[phase], winner])
	var seek_won := winner == "seeker"
	# mouse and keyboard: standing next to someone isn't enough, you have to click, facing them
	for c in [["no click", 0.0, 1.0, false], ["click facing away", 0.35, -1.0, false], ["click facing them", 0.35, 1.0, true]]:
		_reset()
		cpu_seeker = false
		dome = 2
		_fill_cpu()
		_begin()
		phase = Phase.SEEK
		clock = 100.0
		var me: Dino = dinos[1]
		var o: Dino = dinos[-1]
		me.set_species(0, false)
		o.set_species(0, false)
		me.shift_t = 0.0
		me.frozen = 0.0
		player.cam.rotation = Vector3.ZERO
		player.rotation = Vector3.ZERO
		o.global_position = me.global_position + player.look() * 1.5 * float(c[2])
		player.lunge = c[1]
		tag_t = 0.0
		_my_tag(me, 0.01)
		var got2 := seekers.has(-1)
		ok = ok and got2 == c[3]
		print("RULE mouse %s: %s %s" % [c[0], got2, "ok" if got2 == c[3] else "WRONG"])
	# a charge or lunge catches whoever is in front, no click needed; sprinting past someone doesn't
	for c in [["charge hits hider", 1, 1.0, true], ["charge past hider behind", 1, -1.0, false], ["lunge hits hider", 3, 1.0, true], ["sprint past hider", 0, 1.0, false], ["lunge at flyer", 3, 2.0, false]]:
		_reset()
		cpu_seeker = false
		dome = 2
		_fill_cpu()
		_begin()
		phase = Phase.SEEK
		clock = 100.0
		var me2: Dino = dinos[1]
		var o2: Dino = dinos[-1]
		me2.set_species(c[1], false)
		o2.set_species(Species.PTERA if c[2] == 2.0 else 0, false)
		o2.swap_t = 0.0
		me2.shift_t = 0.0
		me2.frozen = 0.0
		me2.velocity = player.look() * 9.0
		me2.charge = 1.0 if c[1] == 1 else 0.0
		me2.biting = 0.5 if c[1] == 3 else 0.0
		me2.sprinting = c[1] == 0
		player.lunge = 0.0
		o2.global_position = me2.global_position + player.look() * 1.4 * signf(c[2])
		tag_t = 0.0
		_my_tag(me2, 0.01)
		var got3 := seekers.has(-1)
		ok = ok and got3 == c[3]
		print("RULE %s: %s %s" % [c[0], got3, "ok" if got3 == c[3] else "WRONG"])
	var ages := true      # Meta's age group is kept, and voice never comes on by itself
	var was := Prefs.age
	Account.heard("")
	ages = ages and Prefs.age == was      # no answer changes nothing
	Account.heard("CH")
	ages = ages and Prefs.age == "CH"
	Prefs.age = was
	_voice_on(true)
	ages = ages and Prefs.voice == VoiceChat.OFF       # not without a game to talk in
	print("AGES ", "PASS" if ages else "FAIL")
	print("RULES ", "PASS" if ok and seek_won and ages else "FAIL")
	get_tree().quit()

## Measures how movement feels: starting, stopping, slopes, and how smoothly friends glide over patchy wifi.
func _moves_test() -> void:
	player.testing = true
	player.can_move = false
	var d := _pose(0, Vector3.ZERO, 0.0)
	d.set_process(false)
	var dt := 1.0 / 72.0
	for sp in 4:
		d.set_species(sp, false)
		d.global_position = Vector3(12.4, land.ground(12.4, 0) + 0.1, 0)
		d.velocity = Vector3.ZERO
		d.wish = Vector3.ZERO
		for i in 40:
			await get_tree().process_frame
			d.simulate(dt)
		var top: float = d.info().speed
		var a := Vector3(-d.global_position.z, 0, d.global_position.x).normalized()
		var t := 0.0
		d.wish = a
		while Vector2(d.velocity.x, d.velocity.z).length() < top * 0.9 and t < 3.0:
			await get_tree().process_frame
			d.simulate(dt)
			t += dt
		d.wish = Vector3.ZERO
		var from := d.global_position
		var t2 := 0.0
		while Vector2(d.velocity.x, d.velocity.z).length() > 0.1 and t2 < 3.0:
			await get_tree().process_frame
			d.simulate(dt)
			t2 += dt
		print("MOVE %s: up to speed %.2fs, stops in %.2fs over %.2fm" % [d.info().name, t, t2, from.distance_to(d.global_position)])
	d.set_species(0, false)
	for way: float in [-1.0, 1.0]:
		d.global_position = Vector3(0, 0.3, 11.6) if way < 0 else Vector3(0, 3.75, 3.6)
		d.velocity = Vector3.ZERO
		d.wish = Vector3(0, 0, way)
		var flips := 0
		var was := false
		var path_ := 0.0
		var time := 0.0
		for i in 160:
			await get_tree().process_frame
			var b := d.global_position
			d.simulate(dt)
			if absf(d.global_position.z) < 9.8 and absf(d.global_position.z) > 5.4:
				path_ += b.distance_to(d.global_position)
				time += dt
				if d.air != was:
					flips += 1
				was = d.air
		print("MOVE stairs %s: %.2f m/s, on/off ground flickers %d" % ["up" if way < 0 else "down", path_ / maxf(time, 0.01), flips])
	d.queue_free()
	# a friend running in a circle, 20 updates a second arriving up to 40 ms late, 1 in 20 lost
	var r := _pose(0, Vector3(12, 0, 0), 0.0)
	r.set_process(false)
	var clock_ := 0.0
	var next_send := 0.0
	var mail := []
	var last := Vector3.INF
	var speeds := []
	var lag := 0.0
	seed(4)
	for i in 72 * 8:
		clock_ += dt
		if clock_ >= next_send:
			next_send += 0.05
			if randf() > 0.05:
				mail.append([clock_ + 0.005 + randf() * 0.04, clock_])
		var w := 6.0 / 12.0
		while not mail.is_empty() and mail[0][0] <= clock_:
			var m: float = mail.pop_front()[1]
			_feed(r, Vector3(cos(m * w), 0, sin(m * w)) * 12.0, Vector3(-sin(m * w), 0, cos(m * w)) * 6.0, m, clock_)
		if not r.snaps.is_empty():
			r.smooth(clock_)
		if last != Vector3.INF and i > 72:
			speeds.append(r.global_position.distance_to(last) / dt)
			lag = maxf(lag, r.global_position.distance_to(Vector3(cos(clock_ * w), 0, sin(clock_ * w)) * 12.0))
		last = r.global_position
	var mean: float = speeds.reduce(func(x, y): return x + y) / speeds.size()
	var dev := 0.0
	for v in speeds:
		dev += (v - mean) * (v - mean)
	print("MOVE friend over wifi: speed wobble %.0f%% (min %.1f, max %.1f of 6.0 m/s), furthest behind %.2fm" % [sqrt(dev / speeds.size()) / mean * 100.0, speeds.min(), speeds.max(), lag])
	randomize()
	get_tree().quit()

func _feed(r: Dino, p: Vector3, v: Vector3, sent: float, now: float) -> void:
	r.net_update(p, v, 0.0, Quaternion.IDENTITY, Vector3.INF, Vector3.INF, 0, false, sent, now)

## Pictures of each stage of a jump, for checking the poses. Also checks every dino really leaves the ground.
func _jumps() -> void:
	_close_menu()
	player.hide()
	var cam := Camera3D.new()
	cam.fov = 42
	add_child(cam)
	cam.current = true
	var y := land.ground(STAGE.x, STAGE.z)
	for sp in 4:
		var m := DinoModel.new()
		add_child(m)
		m.build(sp)
		m.set_badge(Geo.glow(Color("38b6ff")))
		m.rotation.y = 1.25
		var i := 0
		for st in [["stand", 0.0, 0.0, false], ["prep", 0.0, 0.0, false], ["rise", 5.0, 0.5, true], ["top", 0.0, 1.1, true], ["fall", -4.5, 0.5, true], ["land", 0.0, 0.0, false]]:
			for k in 24:
				if st[0] == "prep":
					m.prep = 0.2
				if st[0] == "land":
					m.land = 0.9
				m.rise = st[1]
				m.animate(0.02, 0.0, st[3], Basis.IDENTITY, Vector3.INF, Vector3.INF, 1.0)
			m.position = Vector3(STAGE.x, y + float(st[2]), STAGE.z)
			var far: float = [5.2, 5.6, 6.2, 8.4][sp]
			cam.look_at_from_position(Vector3(STAGE.x - far * 0.97, y + 1.9, STAGE.z + far * 0.24), Vector3(STAGE.x, y + [1.1, 1.0, 1.2, 1.7][sp], STAGE.z))
			await _snap("%s/j%d%d.png" % [args.jumps, sp, i])
			i += 1
		m.queue_free()
	var d := _pose(0, STAGE, 0.0)
	d.owned = true
	for sp in 4:
		d.set_species(sp, false)
		d.stamina = 1.0
		d.cooldown = 0.0
		d.global_position = STAGE + Vector3.UP * (y + 0.1)
		d.velocity = Vector3.ZERO
		for k in 30:
			await get_tree().physics_frame
			d.simulate(1.0 / 72.0)
		var base := d.global_position.y
		var top := base
		var ok := d.jump()
		for k in 90:
			await get_tree().physics_frame
			d.simulate(1.0 / 72.0)
			top = maxf(top, d.global_position.y)
		print("JUMP %s: started %s, height %.2fm, back down %s" % [d.info().name, ok, top - base, not d.air])
	get_tree().quit()

## Measures the signature moves. With a folder (--abilities=folder) it also takes a picture of each.
func _abilities() -> void:
	player.testing = true
	player.can_move = false
	var dt := 1.0 / 72.0
	var d := _pose(3, Vector3.ZERO, 0.0)
	d.set_process(false)
	var said := []
	d.ability_used.connect(func(k: String): said.append(k))
	var ok := true
	var ready_at := func(sp: int, at: Vector3, face: Vector3) -> void:
		d.set_species(sp, false)
		d.halt()
		d.hold = false
		d.frozen = 0.0
		d.cooldown = 0.0
		d.stamina = 1.0
		d.wish = Vector3.ZERO
		d.aim = face
		d.velocity = Vector3.ZERO
		d.global_position = Vector3(at.x, land.ground(at.x, at.z) + 0.1, at.z)
		for i in 20:
			await get_tree().process_frame
			d.simulate(dt)
		said.clear()
	var lane := Vector3(12.4, 0, 0)       # the ring path, the longest open run
	for secs: float in [0.05, 0.35, 0.8]:
		await ready_at.call(3, lane, Vector3(0, 0, -1))
		var from := d.global_position
		d.hold = true
		for i in int(secs / dt):
			await get_tree().process_frame
			d.simulate(dt)
		d.hold = false
		var t := 0.0
		var again := 0.0
		while t < 2.5:
			await get_tree().process_frame
			d.simulate(dt)
			t += dt
			if again == 0.0 and d.cooldown <= 0.0:
				again = t
		var far := from.distance_to(d.global_position)
		ok = ok and said.has("lunge") and far > 1.5 and far < 10.0 and again < 1.5
		print("ABILITY lunge held %.2fs: %.1fm, ready again after %.1fs" % [secs, far, again])
	await ready_at.call(0, lane, Vector3(0, 0, 1))
	d.hold = true
	var ran := 0.0
	var top := 0.0
	var spent := 0.0
	var back := 0.0
	for i in 72 * 8:
		var p := d.global_position
		d.wish = Vector3(-p.z, 0, p.x).normalized() if not d.winded and spent == 0.0 else Vector3.ZERO
		await get_tree().process_frame
		d.simulate(dt)
		top = maxf(top, Vector2(d.velocity.x, d.velocity.z).length())
		if spent == 0.0:
			ran += p.distance_to(d.global_position)
			if d.winded:
				spent = i * dt
				d.hold = false
		elif back == 0.0 and d.stamina >= 1.0:
			back = i * dt - spent
	ok = ok and top > 8.5 and spent > 2.5 and back > 3.0
	print("ABILITY sprint: top %.1f m/s, lasts %.1fs over %.0fm, full breath back in %.1fs" % [top, spent, ran, back])
	seed(7)
	var dists := []
	var longest := 0.0
	var crashes := 0
	for n in 24:
		var h: Vector2 = land.hides.pick_random()
		var open: Vector2i = land.open_near(h)
		var a := randf() * TAU
		await ready_at.call(1, Vector3(open.x, 0, open.y), Vector3(cos(a), 0, sin(a)))
		var p0 := d.global_position
		d.use_ability()
		var t := 0.0
		while t < 7.0 and not said.has("crash") and d.cooldown <= 0.0:
			await get_tree().process_frame
			d.aim = Vector3(cos(a + t), 0, sin(a + t))      # try to steer round in circles forever
			d.simulate(dt)
			t += dt
		longest = maxf(longest, t)
		crashes += int(said.has("crash"))
		dists.append(p0.distance_to(d.global_position))
	dists.sort()
	ok = ok and crashes == 24
	print("ABILITY charge: %d of 24 ended by hitting something, %.0f to %.0fm (middle %.0fm), longest %.1fs" % [crashes, dists[0], dists[-1], dists[12], longest])
	print("ABILITIES ", "PASS" if ok else "FAIL")
	d.queue_free()
	if args.abilities is String and DirAccess.dir_exists_absolute(args.abilities):
		_close_menu()
		player.hide()
		var cam := Camera3D.new()
		cam.fov = 42
		add_child(cam)
		cam.current = true
		var y := land.ground(STAGE.x, STAGE.z)
		for sh in [["sprint1", 0, 9.0, 0.0, false, 0.0, 30], ["sprint2", 0, 9.0, 0.0, false, 0.0, 37], ["windup", 3, 0.0, 0.0, false, 0.5, 30], ["lunge", 3, 14.0, 2.0, true, 0.0, 30], ["charge1", 1, 11.5, 0.0, false, 0.0, 30], ["charge2", 1, 11.5, 0.0, false, 0.0, 35]]:
			var m := DinoModel.new()
			add_child(m)
			m.build(sh[1])
			m.set_badge(Geo.glow(Color("38b6ff")))
			m.rotation.y = 1.25
			for k in int(sh[6]):
				m.prep = sh[5]
				m.rise = sh[3]
				m.roar = 0.3 if sh[1] == 3 and sh[4] else 0.0
				m.animate(0.014, sh[2], sh[4], Basis.IDENTITY, Vector3.INF, Vector3.INF, 1.0)
			m.position = Vector3(STAGE.x, y + (0.4 if sh[4] else 0.0), STAGE.z)
			var far2: float = [5.2, 5.6, 6.2, 8.4][sh[1]]
			cam.look_at_from_position(Vector3(STAGE.x - far2 * 0.97, y + 1.9, STAGE.z + far2 * 0.24), Vector3(STAGE.x, y + [1.1, 1.0, 1.2, 1.7][sh[1]], STAGE.z))
			await _snap("%s/%s.png" % [args.abilities, sh[0]])
			m.queue_free()
	get_tree().quit()

func _fake_mic(path: String) -> void:
	var w := AudioStreamWAV.load_from_file(path)
	for i in w.data.size() / 2:
		var v := w.data.decode_s16(i * 2) / 32768.0
		voice.fake.append(Vector2(v, v))
	Prefs.voice = VoiceChat.OPEN

func _pretend_talk(ids: Array) -> void:
	voice.listen(true)
	for id in ids:
		voice.hear(id, VoiceChat.pack(PackedFloat32Array(range(VoiceChat.PIECE).map(func(_i): return 0.0)), 1.0))
		voice.talkers[id].last = INF
	voice.sending = true

var heard := {}
## Test log: counts who we heard, and shouts if the other team's speech ever reaches us.
func _note_voice(id: int) -> void:
	var side := "%s %s" % [Phase.keys()[phase], "same" if same_team(id, my_id) else "OTHER TEAM"]
	var k := "%s from %s" % [side, roster[id].name if roster.has(id) else "?"]
	if not heard.has(k):
		heard[k] = 0
		get_tree().create_timer(3.0).timeout.connect(func(): print("VOICE %s heard %s x%d" % [roster[my_id].name, k, heard[k]]))
	heard[k] += 1

## Sends recorded speech through everything except the wifi, and measures what comes out.
func _voice_test() -> void:
	voice.mic_on = true
	voice.set_process(false)
	var clean := voice.fake
	var out: Array[PackedByteArray] = []
	voice.spoke.connect(func(b): out.append(b))
	# quality of the squash alone
	var mono := PackedFloat32Array()
	for v in clean:
		mono.append(v.x)
	var t0 := Time.get_ticks_usec()
	var b := VoiceChat.pack(mono, 1.0)
	var t1 := Time.get_ticks_usec()
	var back := VoiceChat.unpack(b)
	var t2 := Time.get_ticks_usec()
	var sig := 0.0
	var err := 0.0
	for i in mono.size():
		sig += mono[i] * mono[i]
		err += (mono[i] - back[i].x) ** 2
	var snr := 10.0 * log(sig / err) / log(10.0)
	var secs := mono.size() / float(VoiceChat.RATE)
	print("VOICETEST quality %.0f dB over %.1fs, packing %.1f ms and unpacking %.1f ms per second of speech" % [snr, secs, (t1 - t0) / 1000.0 / secs, (t2 - t1) / 1000.0 / secs])
	# a 48 kHz microphone: 2 s of quiet room, the speech, 2 s of quiet room
	var feed := PackedVector2Array()
	for i in 96000:
		feed.append(Vector2.ONE * randf_range(-0.004, 0.004))
	for v in clean:
		for k in 3:
			feed.append(v + Vector2.ONE * randf_range(-0.004, 0.004))
	for i in 96000:
		feed.append(Vector2.ONE * randf_range(-0.004, 0.004))
	Prefs.voice = VoiceChat.OPEN
	var quiet_sent := 0
	var speech_sent := 0
	var spent := 0
	for i in range(0, feed.size(), 667):
		voice.hang = maxf(0.0, voice.hang - 667.0 / 48000.0)
		var n := out.size()
		var a := Time.get_ticks_usec()
		voice._take(feed.slice(i, i + 667), 48000.0)
		spent += Time.get_ticks_usec() - a
		if i < 96000 - 2000 or i > feed.size() - 96000 + 30000:
			quiet_sent += out.size() - n
		else:
			speech_sent += out.size() - n
	print("VOICETEST quiet room sent %d pieces, speech sent %d of about %d, microphone work %.1f ms per second" % [quiet_sent, speech_sent, int(secs * 25), spent / 1000.0 / (feed.size() / 48000.0)])
	# hold to talk
	Prefs.voice = VoiceChat.HOLD
	voice.hang = 0.0
	voice.sending = false
	var n0 := out.size()
	voice.held = false
	voice._take(feed.slice(100000, 148000), 48000.0)
	var closed := out.size() - n0
	voice.held = true
	voice._take(feed.slice(100000, 148000), 48000.0)
	var opened := out.size() - n0 - closed
	print("VOICETEST hold V: %d pieces with it up, %d with it down" % [closed, opened])
	print("VOICETEST ", "PASS" if snr > 25.0 and quiet_sent == 0 and speech_sent > secs * 25 * 0.7 and closed == 0 and opened >= 24 else "FAIL")
	get_tree().quit()

## Checks address and code handling, which can't be tried for real with one computer.
func _net_test() -> void:
	var ok := true
	var n := Finder.neighbours("192.168.6.20")
	for c in [["own block comes first", n[0] == "192.168.6.1"], ["covers a mesh network", "192.168.4.1" in n and "192.168.7.254" in n and n.size() == 1016],
			["doesn't stray", not "192.168.8.1" in n], ["wifi before other networks", Finder.sort_mine(["127.0.0.1", "fe80::1", "10.8.0.2", "169.254.1.1", "192.168.1.5"]) == PackedStringArray(["192.168.1.5", "10.8.0.2"])],
			["short code", Finder.address("4.37", "192.168.6.20") == "192.168.4.37"], ["whole address", Finder.address("10.0.0.7", "192.168.6.20") == "10.0.0.7"],
			["nonsense refused", Finder.address("4", "192.168.6.20") == "" and Finder.address("4.999", "192.168.6.20") == "" and Finder.address("4..1", "192.168.6.20") == "" and Finder.address("", "") == ""]]:
		ok = ok and c[1]
		print("NET %s: %s" % [c[0], "ok" if c[1] else "WRONG"])
	print("NET ", "PASS" if ok else "FAIL")
	get_tree().quit()

## Joins a game, explores while waiting, tags everyone for practice, then waits for the round to pull it back in.
func _roam_test() -> void:
	while page != "wait" and page != "host":
		if page != "joining" and not online:
			if args.has("roamhost"):
				_press("host")
			elif page != "join":
				_go("join")
			elif not finder.found.is_empty():
				_join(finder.found.keys()[0])
		await get_tree().create_timer(0.3).timeout
	await get_tree().create_timer(3.0).timeout
	if args.has("roamshots"):
		await _snap(args.roamshots + "/wait.png")
	_press("explore")
	var from := player.dino.global_position
	player.dino.wish = Vector3.ZERO
	print("ROAM exploring=%s menu=%s" % [_roaming(), menu.visible])
	var me := player.dino
	for down in [true, false]:       # really hold W, so this goes through the same code as a player
		var k := InputEventKey.new()
		k.physical_keycode = KEY_W
		k.keycode = KEY_W
		k.pressed = down
		Input.parse_input_event(k)
		await get_tree().create_timer(1.2).timeout
	if args.has("roamshots"):
		await _snap(args.roamshots + "/roam.png")
	print("ROAM moved %.1f m, hud=%s" % [me.global_position.distance_to(from), player.hud.visible])
	for id in dinos.keys():
		if id == my_id or not dinos.has(id):
			continue
		me.set_species(Species.PTERA if dinos[id].flyer() else Species.REX)
		await get_tree().create_timer(0.8).timeout
		tag_t = 0.0
		me.velocity = Vector3.ZERO
		me.global_position = dinos[id].global_position + Vector3(0.5, 0.05, 0)
		player.lunge = 0.3
		await get_tree().create_timer(0.7).timeout
	print("ROAM done seekers=%d phase=%s" % [seekers.size(), Phase.keys()[phase]])
	if _is_host():
		_toggle_menu()
		await get_tree().create_timer(0.6).timeout
		print("ROAM menu back: page=%s visible=%s" % [page, menu.visible])
		await get_tree().create_timer(3.0).timeout
		_press("start")
	while phase != Phase.HIDE:
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	if args.has("roamshots"):
		_go("results")
		await get_tree().create_timer(0.6).timeout
		await _snap(args.roamshots + "/results_wifi.png")
		_close_menu()
	print("ROAM round began: page='%s' menu=%s exploring=%s" % [page, menu.visible, _roaming()])

## --tour=folder pictures every map and compares how much room, cover and drawing each one has.
func _tour() -> void:
	for k in Land.RANDOM:
		if args.has("map") and int(args.map) != k:
			continue
		await _move_to(k)
		var open := 0
		var cover := 0
		for x in range(-21, 22):
			for z in range(-21, 22):
				if Vector2(x, z).length() < 20.8 and not land.nav.is_point_solid(Vector2i(x, z)):
					open += 1
					cover += int(land.covered(Vector3(x, 0, z)))
		var seen := 0
		var tries := 0
		var far := 0.0
		for i in 1500:       # how far you can see between two random open spots, walls only
			var a := land.open_near(Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 20.0)
			var b := land.open_near(Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 20.0)
			if a != b:
				tries += 1
				if land.sees(Vector3(a.x, land.ground(a.x, a.y) + 1.4, a.y), Vector3(b.x, land.ground(b.x, b.y) + 1.4, b.y)):
					seen += 1
		var lost := 0
		var home := land.from_hill(Vector2(0, Bot.FOOT))
		for h in land.hides:
			var way := land.path(Vector3(home.x, 0, home.y), h)
			if way.is_empty() or way[-1].distance_to(h) > 4.0:
				lost += 1
			else:
				for i in range(1, way.size()):
					far += way[i].distance_to(way[i - 1])
		print("MAP %s: open %d m2, in cover %d%%, clear views %d%%, hiding spots %d (unreachable %d), average walk %.1f m" % [Land.NAMES[k], open, cover * 100 / maxi(1, open), seen * 100 / maxi(1, tries), land.hides.size(), lost, far / maxf(1.0, land.hides.size() - lost)])
		if args.tour == "1":
			continue
		_close_menu()
		stage_dino = null
		player.hide()
		player.hud.visible = false
		var cam := Camera3D.new()
		cam.fov = 72
		add_child(cam)
		cam.current = true
		var mid := Vector3(land.hill.x, 0, land.hill.y)
		var ramp := land.from_hill(Vector2(0.5, 15.5))
		var side := land.from_hill(Vector2(10.5, 0.4))
		var top := land.from_hill(Vector2(1.6, 2.6))
		var fall: Array = land.get_child(0).mesh.get_meta("fall")
		var pool: Array = land.get_child(0).mesh.get_meta("pool")
		var f := Vector3(fall[0][0], 2.6, fall[0][2])
		var back := (Vector3(pool[0], 0, pool[1]) - f)
		back.y = 0
		back = back.normalized()
		var d := _pose(0, Vector3(side.x, 0, side.y), land.hill.z + 1.0)
		var shots := [[Vector3(ramp.x, 2.6, ramp.y), mid + Vector3.UP * 2.0], [Vector3(side.x, 1.7, side.y) + (Vector3(side.x, 0, side.y) - mid).normalized() * 4.5, mid + Vector3.UP * 1.2], [f + back * 10.5 + Vector3.UP * 0.4, f],
			[Vector3(top.x, 5.4, top.y), Vector3(-mid.x * 2.0, 2.0, -mid.z * 2.0) + back * -9.0], [Vector3(3.6, 2.2, 11.0) if k == 1 else Vector3(-mid.x, 2.0, -mid.z + 9.0), Vector3(9.6, 1.2, 10.2) if k == 1 else mid + Vector3.UP], [Vector3(0.1, 11.6, 0.1), Vector3(0, 0, -5)]]
		d.position = Vector3(side.x, land.ground(side.x, side.y), side.y)
		for i in shots.size():
			cam.look_at_from_position(shots[i][0], shots[i][1])
			await get_tree().create_timer(0.4).timeout
			await _snap(args.tour + "/map%d_%d.png" % [k, i])
			print("  view %d: %d triangles, %d draws" % [i, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		d.queue_free()
		cam.queue_free()
		player.show()
	get_tree().quit()

## --skins=folder checks the level sums and unlocking, and pictures every skin on every dino.
func _skin_test() -> void:
	var ok := true
	var total := 0
	for l in range(1, Skins.TOP):
		total += Skins.need(l)
	ok = ok and Skins.level(total) == 50 and Skins.level(total + 99999) == 50 and Skins.level(total - 1) == 49 and Skins.level(0) == 1 and Skins.level(99) == 1 and Skins.level(100) == 2
	print("SKIN 50 levels take %d XP. Good hide %d, caught early %d, seeker who found 3 of 4 %d, seeker who found all 4 %d" % [total, Skins.earned({"caught": 0, "hid": 180.0, "first": false}, true, 4), Skins.earned({"caught": 0, "hid": 20.0, "first": false}, false, 4), Skins.earned({"caught": 3, "hid": 0.0, "first": true}, false, 4), Skins.earned({"caught": 4, "hid": 0.0, "first": true}, true, 4)])
	ok = ok and Skins.clean([99, 8, 7, "x", 3, 77, 9, 5, 6, 1]) == [0, 8, 7, 0, 3, 0, 9, 5, 6, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] and Skins.clean("no") == Skins.clean([])
	print("SKIN checks: ", "ok" if ok else "WRONG")
	Prefs.xp = 260
	Prefs.skins = [16, 0, 0, 0]
	Prefs.worn = [4, 0, 0, 0]
	_go("home")
	await get_tree().create_timer(1.5).timeout
	await _snap(args.skins + "/home.png")
	for id in [2, 3, 4]:
		_add(id, ["MIGHTY FANG", "SNEAKY EGG", "TINY HORN"][id - 2])
	_sync_dinos()
	seekers = {2: true}
	stats[2].first = true
	for c in [["hiders", "won_hiders"], ["seeker", "won_seekers"]]:
		winner = c[0]
		_go("won")
		won_t = 99.0
		await get_tree().create_timer(0.7).timeout
		await _snap(args.skins + "/%s.png" % c[1])
	won_t = WON_SECS
	await get_tree().create_timer(4.5).timeout
	var still := page == "won"
	await get_tree().create_timer(1.0).timeout
	print("WINNER screen: ", "ok" if still and page == "results" else "WRONG")
	got_xp = 130
	_go("results")
	await get_tree().create_timer(0.7).timeout
	await _snap(args.skins + "/results.png")
	seekers = {}
	for id in [2, 3, 4]:
		_drop(id)
	_sync_dinos()
	_go("home")
	await get_tree().create_timer(0.5).timeout
	_press("skins")
	_press("skin_of:3")
	_press("item:2")
	await get_tree().create_timer(1.5).timeout
	await _snap(args.skins + "/page.png")
	_press("skins_no")
	_go("solo")
	_press("maps")
	await get_tree().create_timer(0.7).timeout
	await _snap(args.skins + "/maps.png")
	_close_menu()
	menu.visible = false
	player.hud.visible = false
	player.dino.hide()
	var cam := Camera3D.new()
	cam.fov = 32
	add_child(cam)
	cam.current = true
	for sp in 4:
		var row := []
		for k in range(1, 6):
			var d := DinoModel.new()
			add_child(d)
			d.build(sp)
			d.set_skin(k)
			d.set_team(Species.GREEN_SKIN if k % 2 == 1 else Species.RED_SKIN, Species.TINT[sp], 0.0)
			d.position = Vector3(((k - 1) % 3 - 1) * 3.6 + (1.8 if k > 3 else 0.0), 40 - (k - 1) / 3 * 2.9, 0)
			d.rotation.y = PI / 2 - 0.25
			d.scale = Vector3.ONE * [1.15, 0.95, 1.1, 0.62][sp]
			d.animate(0.02, 0.0, false, Basis.IDENTITY, Vector3.INF, Vector3.INF, 0.0)
			row.append(d)
		cam.look_at_from_position(Vector3(0, 40.6, 10), Vector3(0, 39.6, 0))
		await get_tree().create_timer(0.4).timeout
		await _snap(args.skins + "/dino%d.png" % sp)
		for d in row:
			d.queue_free()
	get_tree().quit()

## --gear=folder pictures every wearable on every dino. --gear=icons makes the locker's pictures.
func _gear_shots() -> void:
	_close_menu()
	player.hide()
	var vp := SubViewport.new()
	var icons: bool = args.gear == "icons"
	vp.size = Vector2i(264, 200) if icons else Vector2i(360, 300)
	vp.transparent_bg = icons
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var c := Camera3D.new()
	c.fov = 28
	vp.add_child(c)
	if icons:
		var all := []
		for kind in Gear.FILES:
			for k in range(1, Gear.FILES[kind].size()):
				all.append([kind, k])
		for look in range(1, 10):       # the epic skins, on a raptor
			var m := DinoModel.new()
			vp.add_child(m)
			m.build(0)
			m.set_skin(Skins.AMBER if look == 9 else Skins.FIRST.skins + look - 1)
			m.animate(0.02, 0.0, false, Basis.IDENTITY, Vector3.INF, Vector3.INF, 0.0)
			var at := Vector3(0, 1.30, -0.30)
			c.look_at_from_position(at + Vector3(1.0, 0.18, -0.55).normalized() * 3.3, at)
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("res://assets/icon_skin_%s.png" % (Skins.LOOKS[look].name as String).to_lower())
			m.free()
		for it in all:
			var kind: String = it[0]
			var k: int = it[1]
			var n := Node3D.new()
			vp.add_child(n)
			n.add_child(Gear._piece(Gear.FILES[kind][k]))
			if kind == "wear" and k == 8:
				var pr := Gear._piece("propeller")
				pr.position.y = 0.72
				n.add_child(pr)
			var box := (n.get_child(0) as MeshInstance3D).get_aabb()
			var mid := box.get_center()
			c.look_at_from_position(mid + Vector3(0.45, 0.28, -1.0).normalized() * maxf(box.size.y, box.size.x * 0.8) * 2.5, mid)
			if kind == "shoes":
				c.look_at_from_position(mid + Vector3(1.0, 0.35, -0.6).normalized() * 2.7, mid)
			elif kind == "pack":
				c.look_at_from_position(mid + Vector3(0.7, 0.3, 1.0).normalized() * maxf(box.size.y, box.size.x) * 2.5, mid)
				if k == 7:
					var fan := Gear._piece("fan")
					fan.rotation.x = PI / 2.0
					fan.position = Vector3(0, 0.48, 0.40)
					n.add_child(fan)
			elif kind == "charm":
				c.look_at_from_position(mid + Vector3(0.45, 0.15, -1.0).normalized() * 2.5, mid)
			elif k in [3, 7]:       # these face sideways
				c.look_at_from_position(mid + Vector3(1.0, 0.3, -0.55).normalized() * box.size.x * 2.0, mid)
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("res://assets/icon_%s.png" % Gear.FILES[kind][k])
			n.queue_free()
		get_tree().quit()
		return
	var sheet := Image.create(360 * 8, 300 * 4, false, Image.FORMAT_RGBA8)
	for sp in 4:          # every pass outfit on every dino, then the general things
		var looks := []
		for i in 4:
			looks.append([9 + i, 5 + i, 5 + i, 5 + i])
		for i in 4:
			looks.append([[1, 2, 3, 5][i], 1 + i, 1 + i, 1 + i])
		for n in 8:
			var m := DinoModel.new()
			vp.add_child(m)
			m.build(sp)
			m.set_skin(6 + n if n < 4 else 0)
			Gear.put(m, looks[n])
			for i in 60:
				m.animate(0.02, 0.0, false, Basis.IDENTITY, Vector3.INF, Vector3.INF, 0.0)
			var h := Vector3(0, [0.95, 1.05, 0.85, 1.65][sp], [0.25, 0.25, 0.0, 0.45][sp])
			c.look_at_from_position(h + Vector3(0.9, 0.28, -0.50).normalized() * [5.9, 7.2, 4.9, 10.9][sp], h)
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(im, Rect2i(0, 0, 360, 300), Vector2i(n * 360, sp * 300))
			m.queue_free()
	sheet.save_png(args.gear + "/gear.png")
	# full epic sets, then the plain Dino Box things
	for what in ["epic", "boxes"]:
		for sp in 4:
			for n in 8:
				var m := DinoModel.new()
				vp.add_child(m)
				m.build(sp)
				m.set_skin((Skins.FIRST.skins if what == "epic" else 11) + n)
				var w := [Skins.FIRST.wear + n, Skins.FIRST.shoes + n, Skins.FIRST.pack + n, Skins.FIRST.charm + n] if what == "epic" else [13 + (n + sp * 2) % 10, 9 + (n + sp) % 6, 9 + n, 9 + n]
				Gear.put(m, w, n + 1 if what == "epic" else 0)
				for i in 40:
					m.animate(0.02, 0.0, false, Basis.IDENTITY, Vector3.INF, Vector3.INF, 0.0)
				var h := Vector3(0, [0.95, 1.05, 0.85, 1.65][sp], [0.25, 0.25, 0.0, 0.45][sp])
				c.look_at_from_position(h + Vector3(0.9, 0.28, -0.50 if sp % 2 == 0 else 0.45).normalized() * [5.9, 7.2, 4.9, 10.9][sp], h)
				for i in (14 if what == "epic" else 3):
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var im := vp.get_texture().get_image()
				im.convert(Image.FORMAT_RGBA8)
				sheet.blit_rect(im, Rect2i(0, 0, 360, 300), Vector2i(n * 360, sp * 300))
				m.free()
		sheet.save_png(args.gear + "/gear_%s.png" % what)
	# the same outfits on the move: four steps of a run, sprinting, then springing up and coming down
	for sp in 4:
		var m := DinoModel.new()
		vp.add_child(m)
		m.build(sp)
		Gear.put(m, [9 + sp, 4, 1 + sp, 1 + sp])
		var h := Vector3(0, [0.95, 1.05, 0.85, 1.65][sp], 0.1)
		c.look_at_from_position(h + Vector3(0.9, 0.28, -0.35).normalized() * [5.8, 7.2, 4.8, 10.8][sp], h)
		for n in 8:
			var air := n >= 6
			m.rise = [0, 0, 0, 0, 0, 0, 4.0, -4.0][n]
			for i in 40:
				m.animate(0.016, 9.0 if n in [4, 5] else 0.0 if air else 4.0, air, Basis.IDENTITY, Vector3.INF, Vector3.INF, 0.0)
			for i in 30:       # stop at a different part of the stride each time
				if air or fposmod(m.phase, TAU) > TAU * [0.0, 0.25, 0.5, 0.75, 0.1, 0.6][n] and fposmod(m.phase, TAU) < TAU * [0.0, 0.25, 0.5, 0.75, 0.1, 0.6][n] + 0.6:
					break
				m.animate(0.016, 9.0 if n in [4, 5] else 4.0, air, Basis.IDENTITY, Vector3.INF, Vector3.INF, 0.0)
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(im, Rect2i(0, 0, 360, 300), Vector2i(n * 360, sp * 300))
		m.queue_free()
	sheet.save_png(args.gear + "/gear_moving.png")
	get_tree().quit()

## --trialtest lets the computer run every course and prints how long it takes. Copy the numbers into PAR in trial.gd.
func _trial_test() -> void:
	_close_menu()
	var all := true
	for m in 4:
		if args.has("map") and int(args.map) != m:
			continue
		var row := []
		for sp in 4:
			if args.has("sp") and int(args.sp) != sp:
				continue
			trial_map = m
			trial_sp = sp
			await _start_trial()
			var d := player.dino
			var b := Bot.new()
			b.dino = d
			b.main = self
			b.skill = 1.0
			b.racing = trial
			d.add_child(b)
			player.autoplay = true
			var at := -1
			var limit := 0.0
			while not trial.done and limit < 150.0:
				await get_tree().process_frame
				limit += get_process_delta_time()
				at = trial.next
			if not trial.done:
				all = false
				print("  stuck at stop %d %s, dino at %s" % [at, trial.stops[at], d.global_position])
			row.append(snappedf(trial.secs, 0.1) if trial.done else 0.0)
			b.queue_free()
			await get_tree().process_frame
		print("PAR %s %s" % [Land.NAMES[m], row])
	print("TRIALS ", "PASS" if all else "FAIL")
	get_tree().quit()

## --relay=ws://... with --meet=host, or --meet=CODE, plays online for real against a local copy of the meeting place.
func _relay_test() -> void:
	game = int(args.get("race", "0")) as Game
	if args.meet == "open":
		_press("open_host")
	elif args.meet == "find":
		_press("runs")
	else:
		_meet("" if args.meet == "host" else args.meet)
	if args.meet == "host" and args.has("start"):
		get_tree().create_timer(float(args.start)).timeout.connect(_begin)
	var t0 := Time.get_ticks_msec()
	while true:
		await get_tree().create_timer(2.0).timeout
		if page == "open" and not rooms.list.is_empty():
			print("LISTED ", rooms.list)
			_press("room:" + rooms.list[0][0])
		if args.has("dome") and _is_host() and dome != int(args.dome):
			dome = int(args.dome)
			_fill_cpu()
			_push()
		if args.has("want") and page == "wait" and not lob.votes.has(my_id):
			_press("game:%d" % int(args.want))
			_press("maps")
			_press("map:%d" % int(args.want))
		if args.has("speak") and online and not lob.open and Prefs.voice == VoiceChat.OFF and page in ["host", "wait"]:
			_voice_on(true)
		if page in ["won", "goals", "prize"]:
			_press({"won": "won_ok", "goals": "goals_ok", "prize": "prize_ok"}[page])
		if args.has("switch") and _is_host() and phase == Phase.RESULTS and page == "results" and _ready_ids().is_empty():
			print("SWITCH to ", args.switch)
			_press("maps")
			_press("game:" + args.switch)
			_press("maps_no")
			_press("again")
		elif phase == Phase.RESULTS and page == "results" and not my_id in _ready_ids():
			_press("again")
		var far := []
		for id in dinos:
			if id != my_id:
				far.append("%d:%d" % [id, dinos[id].snaps.size()])
		print("[%d] page=%s phase=%s people=%d game=%d left=%d votes=%s ears=%s snaps=%s note=%s rate=%.1f" % [my_id, page, Phase.keys()[phase], _people(), game, lob.left, lob.votes, ears.keys(), far, join_note, net.sent * 1000.0 / maxf(1.0, Time.get_ticks_msec() - t0) if net else 0.0])


## --school (or --school=folder, with a window) does every lesson with real key presses, then checks the new settings.
func _school_test() -> void:
	var bad := []
	var ok := func(what: String, yes: bool):
		if not yes:
			bad.append(what)
	var shots: bool = args.school != "1"
	var key := func(k: Key, down: bool):
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
	var until := func(done: Callable, secs: float):       # game time, so it can run faster than real time
		var t := 0.0
		while not done.call() and t < secs:
			await get_tree().process_frame
			t += get_process_delta_time()
		return done.call()
	player.testing = true
	Prefs.xp = 0
	Prefs.schooled = false
	Prefs.tickets = 0
	await get_tree().create_timer(0.6).timeout
	_go("home")
	await get_tree().create_timer(0.4).timeout
	if shots:
		await _snap(args.school + "/home_new.png")
	ok.call("new players are offered school", menu.root.find_children("*", "Button", true, false).any(func(b): return b.get_meta("id") == "school"))
	_press("rules")
	await get_tree().create_timer(0.4).timeout
	if shots:
		await _snap(args.school + "/help.png")
	_press("school")
	ok.call("it starts", school != null and page == "")
	for i in School.LESSONS.size():
		var what: String = School.LESSONS[i][0]
		await until.call(func(): return school.step == i and player.dino.shift_t <= 0.0 and player.dino.is_on_floor(), 6.0)
		if not (school and school.step == i):
			bad.append("never reached " + what)
			break
		if shots:
			await get_tree().create_timer(0.3).timeout
			await _snap(args.school + "/%02d_%s.png" % [i, what])
		if i == 1:
			_cycle(1)
			ok.call("changing dino waits its turn", player.dino.species == 0)
			_toggle_menu()
			ok.call("it can be paused", page == "school_pause")
			if shots:
				await get_tree().create_timer(0.4).timeout
				await _snap(args.school + "/pause.png")
			_toggle_menu()
			ok.call("and carried on", page == "" and school.step == 1)
		var done := func(): return school == null or school.rest > 0.0 or school.step > i
		var turn := func(at: Vector3):
			var d := at - player.dino.global_position
			player.rotation.y = atan2(-d.x, -d.z)
		match what:
			"move", "sneak", "sprint":
				player.rotation.y += 2.4 if what != "move" else 0.0
				if what == "sneak":
					key.call(KEY_SHIFT, true)
				player.special = what == "sprint"
				key.call(KEY_W, true)
				var t := 0
				while not done.call() and t < 900:
					t += 1
					if t % 90 == 0:
						player.rotation.y += 1.9        # turn away from whatever is in the way
					await get_tree().process_frame
				key.call(KEY_W, false)
				key.call(KEY_SHIFT, false)
				player.special = false
			"jump": key.call(KEY_SPACE, true)
			"roar": key.call(KEY_R, true)
			"swap": key.call(KEY_E, true)
			"charge": player._ability(1)
			"lunge":
				player.special = true
				await get_tree().create_timer(0.9).timeout
				player.special = false
			"fly":
				get_tree().create_timer(2.0).timeout.connect(func():
					print("after 2 s of Space: %.1f m up, wings %.2f, key held %s" % [player.dino.global_position.y, player.dino.stamina, Input.is_physical_key_pressed(KEY_SPACE)]))
				key.call(KEY_SPACE, true)
			"hide":
				player.special = false
				for k in 40:
					if done.call() or land.covered(player.dino.global_position):
						break
					turn.call(school._leaves(player.dino.global_position))
					key.call(KEY_W, true)
					await get_tree().create_timer(0.15).timeout
				key.call(KEY_W, false)
			"tag":
				ok.call("someone to tag", dinos.has(School.DUMMY))
				if not dinos.has(School.DUMMY):
					break
				var from := player.dino.global_position
				player.dino.global_position = dinos[School.DUMMY].global_position + (from - dinos[School.DUMMY].global_position).normalized() * 1.5
				turn.call(dinos[School.DUMMY].global_position)
				await get_tree().create_timer(0.3).timeout
				player.swipe()
		if not await until.call(done, 9.0):
			bad.append("%s was never finished (%.1f)" % [what, school.got if school else -1.0])
			school.skip()
		for k in [KEY_SPACE, KEY_R, KEY_E]:
			key.call(k, false)
	await until.call(func(): return page == "school_done", 4.0)
	ok.call("it ends", page == "school_done" and school == null and not roster.has(School.DUMMY))
	ok.call("XP and a free pick", Prefs.xp == 100 and Skins.ready() == 1 and Prefs.schooled)
	await get_tree().create_timer(0.4).timeout
	if shots:
		await _snap(args.school + "/done.png")
	_press("school")
	for i in School.LESSONS.size():
		_toggle_menu()
		_press("school_skip")
	ok.call("skipping works, and XP comes once", page == "school_done" and Prefs.xp == 100 and school_xp == 0)
	_press("school_play")
	ok.call("on to a game", page == "solo" and roster.size() == 1)
	_press("solo_hide")
	ok.call("a normal round starts", phase == Phase.HIDE and roster.size() == Prefs.dome + 1)
	_leave()
	# settings
	_go("options")
	Prefs.loud = 4
	Sfx.set_loud()
	var bus := AudioServer.get_bus_index("Game")
	_press("set_sound")
	ok.call("sounds get quieter", bus > 0 and Prefs.loud == 3 and AudioServer.get_bus_volume_db(bus) < -1.0 and sfx.flat.bus == "Game" and sfx.pool[0].bus == "Game")
	for i in 3:
		_press("set_sound")
	ok.call("and off, but not your friends' voices", Prefs.loud == 0 and AudioServer.is_bus_mute(bus) and not AudioServer.is_bus_mute(0))
	_press("set_sound")
	ok.call("and back", Prefs.loud == 4 and not AudioServer.is_bus_mute(bus))
	_press("set_stick")
	_press("set_buzz")
	ok.call("stick and rumble", Prefs.lefty and not Prefs.rumble and player.stick(0) == player.hands[1] and player.stick(1) == player.hands[0])
	for pc in [true, false]:
		Screens.pc = pc
		_go("options")
		await get_tree().create_timer(0.4).timeout
		if shots:
			await _snap(args.school + "/settings_%s.png" % ("pc" if pc else "vr"))
	Screens.controls(card, true)
	_go("home")
	await get_tree().create_timer(0.4).timeout
	if shots:
		await _snap(args.school + "/card_swapped.png")
	for b in bad:
		print("  WRONG: ", b)
	print("SCHOOL ", "PASS" if bad.is_empty() else "FAIL")
	get_tree().quit()

## --quests (or --quests=folder, with a window) checks the quest books, the prizes, old saves and what counts, and pictures the pages.
func _quest_test() -> void:
	var bad := []
	var ok := func(what: String, yes: bool):
		if not yes:
			bad.append(what)
	var blank := func():
		Prefs.quests = Quests.fresh()
		Prefs.xp = 0
		Prefs.skins = [0, 0, 0, 0]
		Prefs.worn = [0, 0, 0, 0]
		for k in Prefs.have:
			Prefs.have[k] = 0
		for k in Prefs.use:
			Prefs.use[k] = 0
		Prefs.tickets = 0
		Prefs.paid = [0, 0, 0, 0]
		Prefs.hunt = 0
		Prefs.hunted = 0
		Prefs.outfit = [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]]
	blank.call()
	await get_tree().create_timer(0.5).timeout
	# the roads
	var seen := []
	for sp in 4:
		ok.call("16 quests and 10 prizes", Quests.ALL[sp].size() == Quests.STEPS[-1] and Quests.ROADS[sp].size() == 10)
		for x in Quests.ROADS[sp]:
			if x[0] != "tickets":
				ok.call("no prize twice", not x in seen)
				seen.append(x)
		for kind in Skins.OUTFIT + ["skins"]:
			ok.call("a whole outfit and a skin", Quests.ROADS[sp].any(func(x): return x[0] == kind))
		for q in Quests.ALL[sp]:
			ok.call("picture for " + q[2], ResourceLoader.exists("res://assets/ui_%s.svg" % Quests.ICONS.get(q[2], "none")))
	ok.call("passes and boxes make everything", seen.size() == 24 and Skins.pool().size() == 122)
	# one quest
	ok.call("three to begin with", Quests.book(0).now.size() == 3 and Quests.done(0) == 0)
	Quests.event(0, "metres", 500)
	ok.call("a quest that isn't handed out yet doesn't count", Quests.book(0).now.all(func(q): return q[1] == 0))
	var got := Quests.event(0, "tag", 2)
	ok.call("a finished quest gives a prize and a new quest", got.quests.size() == 1 and got.prizes == [["shoes", 5]] and Skins.has("shoes", 5) and Quests.book(0).now.size() == 3 and Prefs.xp == Quests.XP)
	ok.call("only for that dino", Quests.done(1) == 0)
	ok.call("but all four can wear what it earns", range(4).all(func(d): return Skins.put_on(d, "shoes", 5)))
	got = Quests.event(0, "sprint", 100)
	ok.call("tickets along the way", got.prizes == [["tickets", 10]] and Prefs.tickets == 10)
	# all of it
	for sp in 4:
		for i in 40:
			for q in Quests.book(sp).now.duplicate():
				Quests.event(sp, Quests.ALL[sp][q[0]][2], Quests.ALL[sp][q[0]][1])
		ok.call("every quest can be finished", Quests.done(sp) == 16 and Quests.earned(sp) == 10 and Quests.book(sp).now.is_empty())
	ok.call("four lots of tickets on each pass, and 10 for every 100 XP", Prefs.tickets == 400 + Prefs.xp / 100 * 10)
	ok.call("every outfit earned", range(4).all(func(sp): return range(4).all(func(d): return Skins.owned(d, 6 + sp)) and Skins.has("wear", 9 + sp) and Skins.has("pack", 5 + sp) and Skins.has("charm", 5 + sp)))
	# the Jungle Hunt
	ok.call("quests count towards the hunt", Prefs.hunt == Prefs.xp and Prefs.hunt >= 1600 and Prefs.hunted == 0)
	var had := Prefs.tickets
	var xp_had := Prefs.xp
	Skins.in_jungle = false
	Skins.gain(50000)
	ok.call("other maps don't", Prefs.hunt == xp_had and Prefs.hunted == 0)
	Skins.in_jungle = true
	Prefs.xp = 0
	Prefs.tickets = 0
	Skins.gain(4900 - Prefs.hunt)
	ok.call("two lots of 100 at 40 in a hundred", Prefs.hunted == 2 and Prefs.tickets == 200 + Prefs.xp / 100 * 10 and Quests.hunt_news.size() == 2)
	Skins.gain(20000)
	Skins.gain(20000)
	ok.call("then the amber skin, once, for everyone", Prefs.hunted == 5 and range(4).all(func(d): return Skins.owned(d, Skins.AMBER)) and Quests.hunt_news.size() == 5 and Quests.hunt_news[4] == ["skins", Skins.AMBER])
	Quests.hunt_news = []
	Prefs.xp = xp_had
	# epic sets
	for n in range(1, 9):
		var set_ := [Skins.FIRST.wear + n - 1, Skins.FIRST.shoes + n - 1, Skins.FIRST.pack + n - 1, Skins.FIRST.charm + n - 1]
		ok.call("a whole %s set has power" % Skins.LOOKS[n].name, Skins.full_set(Skins.FIRST.skins + n - 1, set_) == n and Skins.full_set(Skins.FIRST.skins + n % 8, set_) == 0 and Skins.full_set(0, set_) == 0)
		for i in 4:
			ok.call("and is really that", Gear.FILES[Skins.OUTFIT[i]][set_[i]] == Gear.FILES[Skins.OUTFIT[i]][Skins.SETS[n - 1][i]] + "_" + (Skins.LOOKS[n].name as String).to_lower() and Skins.tier(Skins.OUTFIT[i], set_[i]) == 2)
	for kind in Skins.OUTFIT:
		ok.call("every %s has a model and a picture" % kind, Gear.FILES[kind].size() == Skins.KINDS[kind].size() and Gear.FILES[kind].slice(1).all(func(f): return ResourceLoader.exists("res://assets/gear_%s.res" % (f as String).split("_")[0]) and ResourceLoader.exists("res://assets/icon_%s.png" % f)))
	ok.call("and every skin", Skins.FILES.size() == Skins.NAMES.size() and Skins.FILES.slice(1).all(func(f): return ResourceLoader.exists("res://assets/skin_%s.png" % f)))
	for i in 200:
		var w := Skins.dressed()
		ok.call("computer dinos dress in real things", w == Skins.clean(w))
	# boxes
	Prefs.tickets = 99
	ok.call("99 tickets open nothing", Skins.ready() == 0 and Skins.open_box().is_empty() and Prefs.tickets == 99)
	Prefs.tickets = 12300
	var opened := []
	var tiers := [0, 0, 0]
	for i in 122:
		var x := Skins.open_box()
		ok.call("always something new", x.size() == 2 and not x in opened and Skins.got(x))
		opened.append(x)
	ok.call("122 boxes give all 122 things, then no more", opened.size() == 122 and Skins.left().is_empty() and Prefs.tickets == 100 and Skins.ready() == 0 and Skins.open_box().is_empty())
	for i in 3000:       # the chances on the page are the real ones
		for k in Prefs.have:
			Prefs.have[k] = 0
		Prefs.skins = [0, 0, 0, 0]
		Prefs.tickets = 100
		var x := Skins.open_box()
		tiers[Skins.tier(x[0], x[1])] += 1
	print("BOXES out of 3000: ", tiers)
	ok.call("odds are as shown", absi(tiers[0] - 1950) < 130 and absi(tiers[1] - 840) < 125 and absi(tiers[2] - 210) < 70)
	await _save_test(ok)
	# saves
	blank.call()
	Quests.event(2, "hide", 60)
	Quests.event(2, "flap", 12)
	var was: Array = Prefs.quests.duplicate(true)
	ok.call("a save comes back the same", Quests.clean(was) == was)
	ok.call("a damaged save still has quests", Quests.clean([3, {"seen": [99, 1, 1, "x"], "now": [[1, 999], [5, 1], "no"]}, null, {}])[1] == {"seen": [1], "now": [[1, 59]]} and Quests.clean("junk") == Quests.fresh())
	var here: Node3D = land
	land = lands.get(Land.VOLCANO, land)
	var kind_was: int = land.kind
	land.kind = Land.VOLCANO
	in_it = true
	_quest("survive", 1, 0)
	ok.call("quests wait for the Jungle Dome", Quests.book(0).now.all(func(q): return q[1] == 0) and tally.is_empty())
	land.kind = kind_was
	land = here
	in_it = false
	# what counts in the game
	blank.call()
	_quest("roar")
	ok.call("nothing counts on the home screen", Quests.book(0).now.all(func(q): return q[1] == 0))
	Prefs.dome = 4
	game = Game.TAG
	args.hide = "1"
	_solo(false)
	await get_tree().create_timer(2.5).timeout
	var me := player.dino
	me.set_species(0, false)
	for i in 5:
		player.roared.emit()
	await get_tree().create_timer(2.0).timeout
	var hid: Array = Quests.book(0).now.filter(func(q): return Quests.ALL[0][q[0]][2] == "hide")
	ok.call("hiding counts seconds", phase == Phase.SEEK and (seekers.has(my_id) or hid[0][1] >= 1))
	# caught, then catch someone while charging
	_go("pause")
	_press("quests")
	await get_tree().process_frame
	await get_tree().process_frame
	ok.call("a solo round waits while you read your quests", halted and quest_back == "pause")
	_press("quests_no")
	_press("close")
	await get_tree().process_frame
	await get_tree().process_frame
	ok.call("and carries on after", not halted and page == "")
	seekers[my_id] = true
	_push()
	me.set_species(1, false)
	var prey: Dino = dinos[-1]
	for d in dinos.values():
		d.set_process(false)
	seekers.erase(-1)
	prey.global_position = me.global_position + Vector3(1, 0, 0)
	ram_t = 1.0
	Prefs.quests[1] = {"seen": [0, 3, 12], "now": [[0, 0], [3, 0], [12, 0]]}
	me.frozen = 0.0
	_do_tag(my_id, -1)
	ok.call("a charging tag counts twice over", Quests.book(1).now == [[0, 0], [3, 1], [12, 1]])
	me.ability_used.emit("charge")
	ok.call("charges count", Quests.book(1).now[0] == [0, 1])
	_quest("charge", 4)
	ok.call("news is kept for the prize page", quest_news.quests.size() == 1 and quest_news.prizes == [[1, ["shoes", 6]]] and player.toast_t > 3.0)
	await get_tree().create_timer(0.3).timeout
	if args.quests != "1":
		await _snap(args.quests + "/toast.png")
	_finish("hiders")
	won_t = 0.05
	await get_tree().create_timer(0.4).timeout
	ok.call("quests fill up first", page == "goals")
	_press("goals_ok")
	_press("goals_ok")
	ok.call("prize page comes before the scores", page == "prize")
	if args.quests != "1":
		await _snap(args.quests + "/prize.png")
	_press("own:1:shoes:6")
	ok.call("USE IT puts it on", Prefs.outfit[1] == [0, 6, 0, 0] and page == "prize")
	_press("prize_ok")
	ok.call("then the scores", page == "results" and quest_news.quests.is_empty())
	_press("skins")
	_press("quests")
	ok.call("locker leads to quests and back", page == "quests")
	_press("quests_no")
	ok.call("back to the locker", page == "skins")
	_press("skins_no")
	_leave()
	_go("home")
	_press("quests")
	for x in [["quests", 0], ["road", 1], ["road", 0]]:
		quest_sp = x[1]
		_press(x[0])
		await get_tree().create_timer(0.4).timeout
		if args.quests != "1":
			await _snap(args.quests + "/%s%d.png" % x)
	quest_news = {"quests": [[3, "Lunge 10 times"]], "prizes": []}
	quest_next = "home"
	_go("prize")
	await get_tree().create_timer(0.4).timeout
	if args.quests != "1":
		await _snap(args.quests + "/prize_none.png")
	for sp in 4:
		for i in 30:
			for q in Quests.book(sp).now.duplicate():
				Quests.event(sp, Quests.ALL[sp][q[0]][2], Quests.ALL[sp][q[0]][1])
	quest_news = {"quests": [[3, "Tag 20 dinos"], [3, "Tag 3 dinos in one round"], [1, "Win a race"]], "prizes": [[3, ["skins", 9]], [3, ["tickets", 25]], [1, ["wear", 10]]]}
	for x in ["prize", "quests", "road"]:
		_go(x)
		await get_tree().create_timer(0.4).timeout
		if args.quests != "1":
			await _snap(args.quests + "/all_%s.png" % x)
	for b in bad:
		print("  WRONG: ", b)
	print("QUESTS ", "PASS" if bad.is_empty() else "FAIL")
	get_tree().quit()

## Old saves keep everything, and get what's new.
func _save_test(ok: Callable) -> void:
	var c := ConfigFile.new()
	c.set_value("you", "name", "OLD REX")
	c.set_value("you", "xp", 1000)          # level 7: picks at 2 and 5
	c.set_value("you", "skins", [2, 0, 0, 0])
	c.set_value("you", "worn", [1, 0, 0, 0])
	c.set_value("unlocked", "wear", 8)
	c.set_value("using", "wear", 3)
	c.set_value("quests", "gift", 1)
	c.set_value("quests", "book", [{"seen": [0, 1, 2, 3, 4], "now": [[2, 0], [3, 0], [4, 0]]}, {"seen": [], "now": []}, {"seen": [], "now": []}, {"seen": [], "now": []}])
	var old := Prefs.FILE
	Prefs.FILE = "user://save_test_%d.cfg" % OS.get_process_id()      # never the real one
	c.save(Prefs.FILE)
	Prefs.load_all()
	ok.call("an old skin and hat stay on", Prefs.worn == [1, 0, 0, 0] and Prefs.outfit[2] == [3, 0, 0, 0] and Prefs.met)
	ok.call("old free picks turn into tickets, and the pass pays what was reached", Prefs.tickets == 310 and Skins.has("shoes", 5) and Prefs.paid == [2, 0, 0, 0])
	Skins.put_on(0, "shoes", 5)
	Prefs.hunt = 2500
	Prefs.hunted = 1
	var was := [Prefs.tickets, Prefs.skins.duplicate(), Prefs.have.duplicate(), Prefs.outfit.duplicate(true), Prefs.paid.duplicate(), Prefs.xp, Prefs.hunt, Prefs.hunted]
	Prefs.saving = true
	Prefs.save()
	Prefs.saving = false
	Prefs.load_all()
	ok.call("a new save comes back the same", was == [Prefs.tickets, Prefs.skins, Prefs.have, Prefs.outfit, Prefs.paid, Prefs.xp, Prefs.hunt, Prefs.hunted])
	DirAccess.remove_absolute(Prefs.FILE)
	Prefs.FILE = old
	Prefs.hunt = 0
	Prefs.hunted = 0

## --buttons presses the menus' buttons for real and checks they do their job, and that no button hides behind another.
func _button_test() -> void:
	Prefs.saving = false
	await get_tree().create_timer(0.6).timeout
	var bad := []
	var look := func():
		var all := []
		for b in menu.root.find_children("*", "Button", true, false):
			var id: String = b.get_meta("id")
			var hit := menu.button_at(b.get_global_rect().get_center())
			if hit != b:
				bad.append("%s: %s is covered" % [page, id])
			if not Rect2(0, 0, 1000, 1000).encloses(b.get_global_rect()):
				bad.append("%s: %s is off the page" % [page, id])
			all.append(id)
		return all
	var tap := func(id: String, ok: Callable):
		if not id in look.call():
			bad.append("%s: no %s button" % [page, id])
		_press(id)
		await get_tree().create_timer(0.1).timeout
		if not ok.call():
			bad.append("%s did nothing (page %s)" % [id, page])
	Prefs.dome = 4
	game = Game.TAG
	_go("home")
	Prefs.tickets = 230
	for k in Prefs.have:
		Prefs.have[k] = 0
	_go("home")
	await tap.call("box", func(): return page == "box")
	await tap.call("inside", func(): return page == "inside")
	await tap.call("tier:2", func(): return inside_tier == 2)
	await tap.call("tier:0", func(): return inside_tier == 0)
	await tap.call("box", func(): return page == "box")
	await tap.call("box_open", func(): return Prefs.tickets == 130 and box.prize.size() == 2)
	await get_tree().create_timer(2.5).timeout
	await tap.call("box_open", func(): return Prefs.tickets == 30)
	await get_tree().create_timer(2.5).timeout
	var won_it: Array = box.prize
	await tap.call("box_try", func(): return page == "skins" and shelf == won_it[0] and Skins.wearing(skin_of, shelf) == won_it[1])
	await tap.call("skins_no", func(): return page == "box")
	await tap.call("box_no", func(): return page == "home")
	await tap.call("skins", func(): return page == "skins")
	for kind in Skins.SHELVES:
		await tap.call("tab:" + kind, func(): return shelf == kind)
	await tap.call("tab:pack", func(): return shelf == "pack")
	await tap.call("skin_of:1", func(): return skin_of == 1)
	await tap.call("item:6", func(): return skin_look == 6 and Prefs.outfit[1][2] == 0)
	await tap.call("shelf_page:1", func(): return shelf_at == 1)
	await tap.call("item:20", func(): return skin_look == 20 and shelf_at == 1)
	await tap.call("shelf_page:0", func(): return shelf_at == 0)
	await tap.call("item:6", func(): return skin_look == 6)
	await tap.call("quests", func(): return page == "quests")
	await tap.call("quests_no", func(): return page == "skins")
	await tap.call("skins_no", func(): return page == "home")
	# straight from a quest into the right game, and a look at prizes that aren't yours yet
	await tap.call("quests", func(): return page == "quests")
	await tap.call("quest_of:1", func(): return quest_sp == 1)
	await tap.call("see:skins:10", func(): return page == "skins" and skin_look == Skins.AMBER and shelf == "skins")
	await tap.call("skins_no", func(): return page == "quests")
	await tap.call("road", func(): return page == "road")
	await tap.call("see:pack:6", func(): return page == "skins" and shelf == "pack" and skin_look == 6 and skin_of == 1)
	await tap.call("skins_no", func(): return page == "road")
	await tap.call("quests", func(): return page == "quests")
	await tap.call("quest_go:0", func(): return phase == Phase.HIDE and player.dino.species == 1 and seekers.has(my_id) and land.kind == Quests.MAP)
	_leave()
	_go("home")
	for x in [["quests", "quests"], ["rules", "rules"], ["options", "options"], ["trials", "trials"], ["friends", "friends"]]:
		await tap.call(x[0], func(): return page == x[1])
		look.call()
		_go("home")
	await tap.call("solo", func(): return page == "solo")
	await tap.call("more", func(): return Prefs.dome == 5 and page == "solo")
	await tap.call("fewer", func(): return Prefs.dome == 4 and page == "solo")
	await tap.call("game:1", func(): return game == Game.SAME and page == "solo")
	var was := race_sp
	await tap.call("race_dino", func(): return race_sp != was and page == "solo")
	await tap.call("maps", func(): return page == "maps")
	await tap.call("map:0", func(): return page == "solo" and pick == 0)
	await tap.call("start_solo", func(): return _racing())
	_leave()
	game = Game.WILD
	_go("solo")
	await tap.call("start_solo", func(): return _racing())
	_leave()
	_go("solo")
	await tap.call("game:0", func(): return game == Game.TAG)
	await tap.call("solo_seek", func(): return phase == Phase.HIDE and seekers.has(my_id))
	_leave()
	# made-up names only, and both ways to play together
	place = "ws://127.0.0.1:9"
	await tap.call("friends", func(): return page == "friends")
	await tap.call("name", func(): return page == "name")
	for rude in ["SH1T", "5551234567", "AB"]:
		for ch in rude:
			_press("key:" + ch)
		await tap.call("name_done", func(): return page == "name" and Prefs.player_name != rude)
		for ch in rude:
			_press("key:<")
	await tap.call("surprise", func(): return DinoId.wrong(typed) == "")
	var picked := typed
	await tap.call("name_done", func(): return page == "friends" and Prefs.player_name == picked)
	for s in ["FUCK YOU", "B1TCH", "FUUUCK", "ASS", "", "12345"]:
		if DinoId.wrong(s) == "" or not DinoId.safe(s).begins_with("DINO "):
			bad.append("name let through: " + s)
	for s in ["MIGHTY HORN", "TINY EGG 2", "GRASS TAIL", "REX 7"]:
		if DinoId.safe(s) != s:
			bad.append("name refused: " + s)
	await tap.call("runs", func(): return page == "open")
	rooms.list = [["BCDFG", 1, 4, 0, 0]]
	_open_games()
	look.call()
	await tap.call("friends", func(): return page == "friends")
	await tap.call("online_code", func(): return page == "letters")
	await tap.call("friends", func(): return page == "friends")
	await tap.call("join", func(): return page == "join")
	await tap.call("friends", func(): return page == "friends" and finder.udp == null)
	await tap.call("host", func(): return page == "host")
	await tap.call("auto", func(): return lob.auto)
	await tap.call("auto", func(): return not lob.auto)
	# voice takes two yeses, and a no at either one leaves it off
	await tap.call("voice", func(): return page == "voice" and Prefs.voice == VoiceChat.OFF)
	await tap.call("voice_ask", func(): return page == "voice1" and Prefs.voice == VoiceChat.OFF)
	await tap.call("voice_no", func(): return page == "voice" and Prefs.voice == VoiceChat.OFF)
	await tap.call("voice_ask", func(): return page == "voice1")
	await tap.call("voice_sure", func(): return page == "voice2" and Prefs.voice == VoiceChat.OFF)
	await tap.call("voice_no", func(): return Prefs.voice == VoiceChat.OFF)
	_press("voice_ask")
	_press("voice_sure")
	await tap.call("voice_on", func(): return page == "voice" and Prefs.voice != VoiceChat.OFF)
	await tap.call("mic", func(): return not mic and not voice.live)
	await tap.call("mic", func(): return mic)
	await tap.call("voice_back", func(): return page == "host")
	lob.open = true
	await get_tree().create_timer(0.1).timeout
	if Prefs.voice != VoiceChat.OFF or _may_talk():
		bad.append("voice stayed on in an open game")
	lob.open = false
	_press("voice")
	_press("voice_ask")
	_press("voice_sure")
	_press("voice_on")
	_leave()
	if Prefs.voice != VoiceChat.OFF:
		bad.append("voice stayed on after leaving")
	_press("host")
	await get_tree().create_timer(0.3).timeout
	await tap.call("more", func(): return dome == 5 and page == "host")
	await tap.call("game:2", func(): return game == Game.WILD and page == "host")
	await tap.call("game:0", func(): return game == Game.TAG and page == "host")
	var cpu := cpu_seeker
	await tap.call("cpu", func(): return cpu_seeker != cpu)
	await tap.call("maps", func(): return page == "maps")
	await tap.call("game:1", func(): return game == Game.SAME and page == "maps")
	await tap.call("game:0", func(): return game == Game.TAG and page == "maps")
	await tap.call("maps_no", func(): return page == "host")
	# from the scores: a different game next, without going back to the lobby
	seekers = {}
	_finish("hiders")
	_go("results")
	await get_tree().create_timer(0.3).timeout
	await tap.call("maps", func(): return page == "maps")
	await tap.call("game:2", func(): return game == Game.WILD and page == "maps" and played == Game.TAG)
	await tap.call("map:0", func(): return pick == 0 and page == "maps")
	await tap.call("maps_no", func(): return page == "results")
	await tap.call("settings", func(): return page == "host" and phase == Phase.LOBBY)
	_press("game:0")
	# the menu tour, all the way through and skipped
	var met := Prefs.met
	Prefs.met = true
	Tour.on = true
	Prefs.toured = {}
	for pg in ["host", "skins", "quests"]:
		_go(pg)
		for k in Tour.STEPS[Tour.at(pg)].size():
			await get_tree().create_timer(0.3).timeout
			if menu.over == null:
				bad.append("no tour on %s, step %d" % [pg, k])
				break
			for t in ["tour_next", "tour_skip"]:
				var b: Button = menu.over.find_children("*", "Button", true, false).filter(func(x): return x.get_meta("id") == t)[0]
				if menu.button_at(b.get_global_rect().get_center()) != b or not Rect2(0, 0, 1000, 1000).encloses(b.get_global_rect()):
					bad.append("tour %s: can't press %s" % [pg, t])
			_press("tour_next")
		await get_tree().create_timer(0.3).timeout
		if menu.over:
			bad.append("the tour of %s never ends" % pg)
	Prefs.toured = {}
	_go("host")
	await get_tree().create_timer(0.3).timeout
	_press("tour_skip")
	_go("skins")
	await get_tree().create_timer(0.3).timeout
	if menu.over:
		bad.append("skipping the tour didn't stop it")
	Tour.on = false
	Prefs.met = met
	_go("host")
	await get_tree().create_timer(0.3).timeout
	await tap.call("explore", func(): return _roaming())
	_leave()
	for b in bad:
		print("  ", b)
	print("BUTTONS ", "PASS" if bad.is_empty() else "FAIL")
	get_tree().quit()

## --pages=folder pictures the locker, trials and online pages, in several themes.
func _page_shots() -> void:
	var dir: String = args.pages
	Prefs.saving = false
	for k in Prefs.have:
		Prefs.have[k] = 0b101110110
	Prefs.xp = 5200
	await get_tree().create_timer(0.6).timeout
	for n in [60, 340]:
		Prefs.tickets = n
		_press("box")
		await get_tree().create_timer(0.3).timeout
		await _snap(dir + "/p_box%d.png" % n)
	_press("box_open")
	await get_tree().create_timer(2.4).timeout
	await _snap(dir + "/p_box_open.png")
	_press("box_try")
	await get_tree().create_timer(0.8).timeout
	await _snap(dir + "/p_box_try.png")
	_press("skins_no")
	_press("inside")
	for t in 3:
		_press("tier:%d" % t)
		await get_tree().create_timer(0.3).timeout
		await _snap(dir + "/p_inside%d.png" % t)
	_press("box")
	_press("box_no")
	_press("skins")
	skin_of = 0
	for k in Prefs.have:
		Prefs.have[k] |= 1 << 24 | 1 << 16 | 1 << 18
	Prefs.skins = [1 << 20 | 1 << 11, 0, 0, 0]
	for x in [["tab:wear", 1, "item:24"], ["tab:shoes", 1, "item:16"], ["tab:pack", 1, "item:18"], ["tab:charm", 1, "item:18"], ["tab:skins", 1, "item:20"]]:
		_press(x[0])
		_press("shelf_page:%d" % x[1])
		_press(x[2])
		await get_tree().create_timer(0.9).timeout
		await _snap(dir + "/p_epic_%s.png" % shelf)
	Prefs.outfit[0] = [0, 0, 0, 0]
	Prefs.worn[0] = 0
	for kind in Skins.SHELVES:
		_press("skins") if page != "skins" else null
		_press("tab:" + kind)
		if kind != "skins":
			_press("item:%d" % [3 if kind != "theme" else 1])
		await get_tree().create_timer(0.5).timeout
		await _snap(dir + "/p_%s.png" % kind)
	for t in range(2, 9):
		_press("tab:theme")
		_press("item:%d" % t)
		await get_tree().create_timer(0.3).timeout
		await _snap(dir + "/p_theme%d.png" % t)
	_press("skins_no")
	for g in 3:
		game = g as Game
		_go("solo")
		await get_tree().create_timer(0.3).timeout
		await _snap(dir + "/p_solo%d.png" % g)
	game = Game.TAG
	_go("maps")
	await get_tree().create_timer(0.4).timeout
	await _snap(dir + "/p_maps.png")
	_go("trials")
	await get_tree().create_timer(0.4).timeout
	await _snap(dir + "/p_trials.png")
	for at in ["", "wss://x"]:
		place = at
		_go("friends")
		await get_tree().create_timer(0.3).timeout
		await _snap(dir + "/p_friends%d.png" % int(at != ""))
	place = ""
	_press("runs")
	await get_tree().create_timer(0.3).timeout
	await _snap(dir + "/p_open_none.png")
	rooms.list = Rooms.read('[["BCDFG",1,4,1,0],["HJKLM",5,6,3,1],["NPQRS",2,3,2,4],["TVWXZ",3,6,1,3],["CDFGH",1,2,3,2],["DFGHJ",4,5,1,0],["FGHJK",1,4,1,0]]')
	await get_tree().create_timer(0.3).timeout
	await _snap(dir + "/p_open.png")
	_go("name")
	for ch in "555 1234":
		_press("key:" + ch)
	_press("name_done")
	await get_tree().create_timer(0.3).timeout
	await _snap(dir + "/p_name.png")
	_go("letters")
	_press("let:B")
	_press("let:X")
	await get_tree().create_timer(0.3).timeout
	await _snap(dir + "/p_letters.png")
	trial_map = 3
	trial_sp = 0
	player.testing = false
	await _start_trial()
	await get_tree().create_timer(1.5).timeout
	await _snap(dir + "/p_run.png")
	await get_tree().create_timer(3.5).timeout
	await _snap(dir + "/p_run2.png")
	_go("trial_pause")
	await get_tree().create_timer(0.4).timeout
	await _snap(dir + "/p_pause.png")
	_end_trial()
	_host()
	_add(7, "MIGHTY HORN")
	_add(8, "TINY FANG")
	dome = 6
	lob.votes = {7: [2, 1], 8: [2, Land.RANDOM]}
	for g in 3:
		game = g as Game
		race_sp = 1
		_fill_cpu()
		_sync_dinos()
		_go("host")
		await get_tree().create_timer(0.4).timeout
		await _snap(dir + "/p_lobby%d.png" % g)
	_press("maps")
	await get_tree().create_timer(0.3).timeout
	await _snap(dir + "/p_vote.png")
	for pg in ["voice", "voice1", "voice2"]:
		_go(pg)
		await get_tree().create_timer(0.3).timeout
		await _snap(dir + "/p_%s.png" % pg)
	_voice_on(true)
	muted[8] = true
	_go("voice")
	await get_tree().create_timer(0.3).timeout
	await _snap(dir + "/p_voice_on.png")
	# the lobby as a guest sees it
	_go("wait")
	Screens.lobby(menu, {"title": "MIGHTY HORN'S GAME", "line": "CODE:  B C D F G", "left": 7, "rows": [{"name": "MIGHTY HORN", "sp": 3, "tag": "Host", "me": false, "cpu": false, "badge": 2, "talk": true, "map": 1}, {"name": "TINY FANG", "sp": 1, "tag": "", "me": true, "cpu": false, "badge": 0, "talk": false, "map": 2}], "host": false, "game": 1, "race_sp": 2, "cpu": true, "most": 6, "map": 1, "auto": true, "open": false, "voice": "ON", "who": [[3, 1, 1], [1, 2, 2]]})
	refresh_t = 9.0
	talk_key = str([], _voice_says())
	await get_tree().create_timer(0.3).timeout
	refresh_t = 9.0
	await _snap(dir + "/p_guest.png")
	_voice_on(false)
	_press("leave")
	Tour.on = true
	var met := Prefs.met
	Prefs.met = true
	for pg in ["home", "friends", "quests", "skins", "options"]:
		Prefs.toured = {}
		_press(pg) if pg != "home" else _go("home")
		for k in Tour.STEPS[pg].size():
			await get_tree().create_timer(0.35).timeout
			await _snap(dir + "/p_tour_%s%d.png" % [pg, k])
			_press("tour_next")
	Tour.on = false
	Prefs.met = met
	_leave()
	_host()
	_add(7, "MIGHTY HORN")
	dome = 6
	game = Game.WILD
	_fill_cpu()
	_sync_dinos()
	pick = Land.VOLCANO
	_begin()
	await get_tree().create_timer(3.5).timeout
	await _snap(dir + "/p_grid.png")
	await get_tree().create_timer(5.0).timeout
	await _snap(dir + "/p_race.png")
	for id in roster:
		stats[id].at = 18 if id != 7 else 11
		stats[id].secs = 58.0 + absi(id) * 3.1 if id != 7 else 0.0
	clock = 0.0
	await get_tree().create_timer(0.8).timeout
	await _snap(dir + "/p_rwon.png")
	_go("results")
	await get_tree().create_timer(0.4).timeout
	await _snap(dir + "/p_rres.png")
	_leave()
	await get_tree().create_timer(0.4).timeout
	trial_news = {"time": 71.2, "medal": 3, "new": true, "xp": 120, "best": 71.2}
	_go("trial_done")
	await get_tree().create_timer(0.4).timeout
	await _snap(dir + "/p_done.png")
	get_tree().quit()

## --store=folder makes the Meta store's pictures at its exact sizes: covers from posed dinos, screenshots from your own eyes in the game.
func _store_art() -> void:
	var dir: String = args.store
	var vp := SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var c := Camera3D.new()
	vp.add_child(c)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vp.add_child(logo)
	var save := func(n: String, size: Vector2i):
		vp.size = size
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.save_png(dir + "/" + n + ".png")
	# covers
	_close_menu()
	player.hide()
	card.visible = false
	var spot := Vector3(3.4, 0, 11.9)
	spot.y = land.ground(spot.x, spot.z)
	var crew := []
	for a in [[Species.REX, Vector3(0.9, 0, -0.9), 1.25, true], [Species.RAPTOR, Vector3(-1.6, 0, 0.9), 0.9, false], [Species.TRIKE, Vector3(-0.6, 0, -2.6), 1.0, false], [Species.PTERA, Vector3(-0.6, 2.9, 2.0), 0.8, false]]:
		var d := _pose(a[0], spot + a[1], a[2])
		d.set_team(a[3], true)
		d.model.roar = 1.0 if a[3] else 0.0
		crew.append(d)
	await get_tree().create_timer(0.4).timeout
	for v in [["cover_landscape", Vector2i(2560, 1440), 7.2, 52.0, Rect2(0.05, 0.12, 0.42, 0.76)], ["cover_square", Vector2i(1440, 1440), 8.6, 56.0, Rect2(0.2, 0.03, 0.6, 0.45)], ["cover_portrait", Vector2i(1008, 1440), 9.4, 62.0, Rect2(0.1, 0.04, 0.8, 0.42)], ["hero", Vector2i(3000, 900), 6.4, 36.0, Rect2(0.06, 0.08, 0.3, 0.84)], ["mini_landscape", Vector2i(1080, 360), 6.4, 36.0, Rect2(0.05, 0.05, 0.32, 0.9)]]:
		c.fov = v[3]
		var tall: bool = v[1].x <= v[1].y
		var mid := spot + Vector3(0.3, 2.9 if tall else 1.6, -0.9)
		var out := Vector3(-0.95, 0.12, 0.35).normalized()
		var side := out.cross(Vector3.UP).normalized()
		c.look_at_from_position(mid + out * v[2] + side * 0.0, mid + (Vector3.ZERO if tall else side * v[2] * 0.26))
		var r: Rect2 = v[4]
		logo.position = r.position * Vector2(v[1])
		logo.size = r.size * Vector2(v[1])
		logo.show()
		for d in crew:
			d.model.roar = 1.0 if d.seeker else 0.0
			d.marker.scale = Vector3.ONE * 0.001
		await save.call(v[0], v[1])
	for d in crew:
		d.queue_free()
	logo.hide()
	player.show()
	# screenshots
	var k := 0
	for v in [[Land.JUNGLE, false, Species.RAPTOR, 0], [Land.VOLCANO, true, Species.REX, 0], [Land.FROST, false, Species.PTERA, 0], [Land.BEDROOM, true, Species.RAPTOR, 0], [Land.VOLCANO, false, Species.RAPTOR, 2]]:
		k += 1
		_reset()
		pick = v[0]
		game = v[3] as Game
		Prefs.dome = 5
		Screens.pc = false
		_solo(v[1])
		while moving or not _playing():
			await get_tree().process_frame
		if game == Game.TAG:
			clock = 0.05
			await get_tree().create_timer(0.6).timeout
			player.dino.set_species(v[2], false)
			var ids := dinos.keys().filter(func(i): return i != my_id)
			var best := Vector3.FORWARD
			var top := -1e9
			var home := player.dino.global_position
			var space := land.get_world_3d().direct_space_state
			for t in 160:            # the clearest place to stand, looking somewhere with room
				var g := Vector2.from_angle(randf() * TAU)
				var at0 := Vector2(land.open_near(Vector2.from_angle(randf() * TAU) * randf_range(6.0, 17.0)))
				var p0 := Vector3(at0.x, land.ground(at0.x, at0.y) + 0.2, at0.y)
				if land.covered(p0):
					continue
				var pts := 0.0
				for q in [3.0, 5.0, 7.0, 9.0, 12.0]:
					var w: Vector2 = at0 + g * q
					if not land.covered(Vector3(w.x, 0, w.y)):
						pts += 1.5
				for turn in [-0.3, -0.15, 0.0, 0.15, 0.3]:
					var g3 := Vector3(g.x, 0, g.y).rotated(Vector3.UP, turn)
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p0 + Vector3.UP * 1.1, p0 + Vector3.UP * 1.1 + g3 * 13.0, 1))
					pts += (13.0 if hit.is_empty() else p0.distance_to(hit.position)) * 0.3
				if pts > top:
					top = pts
					best = Vector3(g.x, 0, g.y)
					home = p0
			player.dino.global_position = home + (Vector3.UP * 2.0 if player.dino.flyer() else Vector3.ZERO)
			player.rotation.y = atan2(-best.x, -best.z)
			for i in ids.size():
				var o: Dino = dinos[ids[i]]
				o.set_process(false)
				for b in o.get_children():
					if b is Bot:
						b.set_process(false)
				var at: Vector3 = player.dino.global_position + best.rotated(Vector3.UP, [0.1, -0.42, 0.4, -0.2, 0.25][i % 5]) * [4.2, 5.5, 6.5, 8.0, 10.0][i % 5]
				at.y = land.ground(at.x, at.z) + (2.5 if o.flyer() else 0.05)
				o.global_position = at
				o.yaw = player.rotation.y + [2.4, 1.2, -1.4, 0.4, 2.0][i % 5]
		else:
			await get_tree().create_timer(4.6).timeout
			player.rotation.y -= 0.0
		player.message.hide()
		player.picker_t = 0.0
		for i in 14:
			await get_tree().process_frame
		c.fov = 78
		c.global_transform = player.cam.global_transform
		vp.size = Vector2i(2560, 1440)
		await save.call("screenshot_%d" % k, Vector2i(2560, 1440))
	get_tree().quit()
