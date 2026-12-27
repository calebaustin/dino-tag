class_name Updater
extends Node
## Looks on GitHub for a newer version and installs it if the player says so.
## A download is only used if it matches the checksum GitHub publishes for that file.

signal changed

const REPO := "calebaustin/dino-tag"
const PAGE := "https://github.com/" + REPO + "/releases/latest"
enum { IDLE, CHECKING, OFFER, LOADING, PROVING, READY, FAILED }
var state := IDLE
var version := ""        # the newer version
var why := ""            # what went wrong
var part := 0.0          # how much has arrived, 0 to 1
var size := 0
var url := ""
var sum := ""
var file := ""
var api := "https://api.github.com/repos/" + REPO + "/releases/latest"
var files := "https://github.com/" + REPO + "/releases/download/"
var asset := "DinoTag.apk" if OS.has_feature("android") else "DinoTag-Windows.exe"
var http: HTTPRequest
var turn := 0            # goes up when a download is cancelled
var asked := -999999

static func newer(a: String, b: String) -> bool:
	var x := a.trim_prefix("v").split(".")
	var y := b.trim_prefix("v").split(".")
	for i in maxi(x.size(), y.size()):
		var p := int(x[i]) if i < x.size() else 0
		var q := int(y[i]) if i < y.size() else 0
		if p != q:
			return p > q
	return false

func offered() -> bool:
	return version != ""

## Quietly look for a newer version. No internet is normal for local play, so failing says nothing.
func check(now: String, force := false) -> void:
	if OS.has_feature("store"):      # the Meta store does its own updates
		return
	if not force and (not (OS.has_feature("android") or OS.has_feature("windows")) or OS.has_feature("editor")):
		return
	if state != IDLE or offered() or Time.get_ticks_msec() - asked < 120000 and not force:
		return
	asked = Time.get_ticks_msec()
	state = CHECKING
	var got: Array = await _fetch(api, "", 8.0)
	if state != CHECKING:
		return
	state = IDLE
	if got[0] == HTTPRequest.RESULT_SUCCESS and got[1] == 200:
		_read((got[3] as PackedByteArray).get_string_from_utf8(), now)
	changed.emit()

func _read(text: String, now: String) -> void:
	var j := JSON.new()
	if j.parse(text) != OK or not j.data is Dictionary:
		return
	var tag := str(j.data.get("tag_name", ""))
	var rx := RegEx.create_from_string("^v?\\d+(\\.\\d+){1,3}$")
	if rx.search(tag) == null or not newer(tag, now) or not j.data.get("assets") is Array:
		return
	for a in j.data.assets:
		if a is Dictionary and a.get("name") == asset:
			var u := str(a.get("browser_download_url", ""))
			var d := str(a.get("digest", ""))
			if u.begins_with(files) and d.begins_with("sha256:") and d.length() == 71:
				url = u
				sum = d.trim_prefix("sha256:")
				size = int(a.get("size", 0))
				version = tag.trim_prefix("v")

func _fetch(what: String, to: String, limit: float) -> Array:
	http = HTTPRequest.new()
	http.timeout = limit
	http.use_threads = true
	http.download_file = to
	http.download_chunk_size = 262144
	add_child(http)
	var mine := http
	var got: Array = [HTTPRequest.RESULT_CANT_CONNECT, 0, [], PackedByteArray()]
	if mine.request(what, ["User-Agent: DinoTag", "Accept: application/octet-stream" if to != "" else "Accept: application/vnd.github+json"]) == OK:
		got = await mine.request_completed
	mine.queue_free()
	if http == mine:
		http = null
	return got

## Where a download goes. On Windows that's beside the game, so it can take its place.
func _spot() -> String:
	return "user://update.apk" if OS.has_feature("android") else OS.get_executable_path().get_base_dir().path_join("DinoTag-update.part")

func download(to := "") -> void:
	if not offered() or state in [LOADING, PROVING]:
		return
	turn += 1
	var mine := turn
	file = to if to != "" else _spot()
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f == null:
		_fail("Can't save the update in this folder. Get it from GitHub instead")
		return
	f.close()
	state = LOADING
	part = 0.0
	changed.emit()
	var got: Array = await _fetch(url, file, 1800.0)
	if mine != turn:
		return
	if got[0] != HTTPRequest.RESULT_SUCCESS or got[1] != 200:
		_drop_file()
		_fail("The download stopped. Check your internet and try again")
		return
	state = PROVING
	changed.emit()
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	f = FileAccess.open(file, FileAccess.READ)
	while f and f.get_position() < f.get_length():
		h.update(f.get_buffer(2097152))
		await get_tree().process_frame
		if mine != turn:
			return
	if f:
		f.close()
	if h.finish().hex_encode() != sum:
		_drop_file()
		_fail("The download was damaged, so it wasn't used. Try again")
		return
	state = READY
	changed.emit()

func cancel() -> void:
	turn += 1
	if http:
		http.cancel_request()
		http.queue_free()
		http = null
	if state in [LOADING, PROVING]:
		_drop_file.call_deferred()
	state = IDLE

func _drop_file() -> void:
	if file != "" and FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))

func _fail(text: String) -> void:
	why = text
	state = FAILED
	changed.emit()

func _process(_d: float) -> void:
	if state == LOADING and http and size > 0:
		var now := clampf(float(http.get_downloaded_bytes()) / size, 0.0, 1.0)
		if int(now * 100) != int(part * 100):
			part = now
			changed.emit()

## Windows: swap the new game in and start it. Quest: hand it to the headset's own installer, which asks first.
func install() -> void:
	if state != READY:
		return
	if OS.has_feature("android"):
		if not _android():
			_fail("This headset won't install it from here. Install it the way you first did")
		return
	var exe := OS.get_executable_path()
	if swap(exe, file):
		OS.create_process(exe, [])
		get_tree().quit()
	else:
		_fail("Windows wouldn't replace the game. Get it from GitHub instead")

static func swap(exe: String, fresh: String) -> bool:
	var old := exe + ".old"
	if FileAccess.file_exists(old):
		DirAccess.remove_absolute(old)
	if DirAccess.rename_absolute(exe, old) != OK:      # Windows lets a running program be renamed, not overwritten
		return false
	if DirAccess.rename_absolute(fresh, exe) != OK:
		DirAccess.rename_absolute(old, exe)
		return false
	return true

func _android() -> bool:
	var rt = Engine.get_singleton("AndroidRuntime")
	if rt == null:
		return false
	var act = rt.getActivity()
	var intent_ = JavaClassWrapper.wrap("android.content.Intent")
	var file_ = JavaClassWrapper.wrap("java.io.File")
	var share = JavaClassWrapper.wrap("androidx.core.content.FileProvider")
	if act == null or intent_ == null or file_ == null or share == null:
		return false
	var uri = share.getUriForFile(act, str(act.getPackageName()) + ".fileprovider", file_.File(ProjectSettings.globalize_path(file)))
	if uri == null:
		return false
	var go = intent_.Intent("android.intent.action.VIEW")
	go.setDataAndType(uri, "application/vnd.android.package-archive")
	go.addFlags(1 | 268435456)      # may read the file, opens in its own window
	act.startActivity(go)
	return JavaClassWrapper.get_exception() == null

## Clears what the last update left behind.
func tidy() -> void:
	if OS.has_feature("editor"):
		return
	await get_tree().create_timer(4.0).timeout
	for f in (["user://update.apk"] if OS.has_feature("android") else [OS.get_executable_path() + ".old"]):
		if state in [IDLE, CHECKING] and FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
