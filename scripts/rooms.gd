class_name Rooms
extends HTTPRequest
## The list of open games online. Asked for only while that page is up.
const EVERY := 5.0
const FIRST := ["SPEEDY", "WOBBLY", "BOUNCY", "SNEAKY", "ZIPPY", "SILLY", "MIGHTY", "TURBO", "DIZZY", "JOLLY", "FUZZY", "ROCKET", "SUPER", "LUCKY", "GIGGLY", "COSMIC", "CRISPY", "BRAVE", "SLEEPY", "GOLDEN"]
const LAST := ["SWAMP", "JUNGLE", "CAVE", "NEST", "VOLCANO", "RIVER", "CANYON", "MEADOW", "LAGOON", "FOREST", "ISLAND", "VALLEY", "DESERT", "GLACIER", "MARSH", "RIDGE", "CRATER", "WATERFALL", "GROTTO", "PLAINS"]
var g: Node
var list := []                 # [code, people, size, game, map]
var wait := 0.0
var asked := false             # an answer has come back
var lost := false

func _init(main: Node) -> void:
	g = main
	timeout = 8.0
	body_size_limit = 1 << 16

func _ready() -> void:
	request_completed.connect(func(res: int, code: int, _h, body: PackedByteArray):
		asked = true
		lost = res != RESULT_SUCCESS or code != 200
		list = [] if lost else read(body.get_string_from_utf8()))

func begin() -> void:
	list = []
	asked = false
	lost = false
	wait = 0.0

func _process(d: float) -> void:
	if g.page != "open" or g.place == "":
		return
	wait -= d
	if wait <= 0.0 and get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		wait = EVERY
		request("%s/rooms?v=%d" % [g.place.trim_suffix("/").replace("wss://", "https://").replace("ws://", "http://"), Finder.PROTO])

## Every game gets a made-up name from its code, so nobody's own words ever appear in the list.
static func title(code: String) -> String:
	return "%s %s" % [FIRST[Relay.LETTERS.find(code[0])], LAST[Relay.LETTERS.find(code[1])]]

## Checked before it gets near the screen.
static func read(s: String) -> Array:
	var v: Variant = JSON.parse_string(s)
	var out := []
	if v is Array:
		for r in v:
			if r is Array and r.size() == 5 and r[0] is String and Relay.good(r[0]) and r.slice(1).all(func(n): return n is float):
				out.append([r[0], clampi(int(r[1]), 1, 6), clampi(int(r[2]), 2, 6), clampi(int(r[3]) - 1, 0, 2), clampi(int(r[4]), 0, Land.RANDOM)])
	return out.slice(0, 40)
