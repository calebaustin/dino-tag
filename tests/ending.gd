extends Node
## --ending (or --ending=folder, with a window): the first launch, the end of a round and Play Again, with real key presses.
## --crew=host | slow | quick, with --join=127.0.0.1 for the last two: three copies finishing a round and going again.
var g: Node
var bad := []

func ok(what: String, yes: bool) -> void:
	if not yes:
		bad.append(what)

func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout

func until(done: Callable, secs: float) -> bool:
	var t := 0.0
	while not done.call() and t < secs:
		await get_tree().process_frame
		t += get_process_delta_time()
	return done.call()

func space() -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_SPACE
		e.keycode = KEY_SPACE
		e.pressed = down
		Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame

func snap(what: String) -> void:
	if g.args.ending != "1":
		await g._snap(g.args.ending + "/%s.png" % what)

func ids() -> Array:
	return g.menu.root.find_children("*", "Button", true, false).map(func(b): return b.get_meta("id"))

func run(main: Node) -> void:
	g = main
	g.player.testing = true
	Prefs.saving = false
	Prefs.met = false
	Prefs.schooled = false
	Prefs.quests = Quests.fresh()
	Prefs.xp = 0
	Prefs.tickets = 0
	Prefs.paid = [0, 0, 0, 0]
	Prefs.dome = 4
	await wait(0.5)
	# the first launch
	g._go("title")
	await wait(0.3)
	await space()
	ok("a press that's too soon is ignored", g.page == "title")
	await wait(1.0)
	await snap("1_title")
	await space()
	ok("Space starts the lessons", g.school != null and g.page == "" and Prefs.met)
	for i in School.LESSONS.size():
		g._toggle_menu()
		g._press("school_skip")
	ok("lessons end", g.page == "school_done")
	g._press("school_play")
	ok("and lead straight into a round", g.phase == g.Phase.HIDE and not g.seekers.has(1) and not g.first_go)
	g._leave()
	# a round that finishes one quest, moves another and goes up a level
	Prefs.xp = 90
	g.args.hide = "1"
	g._solo(false)
	g.player.dino.set_species(0, false)
	await until(func(): return g.phase == g.Phase.SEEK, 5.0)
	g._quest("sprint", 100)
	g._quest("hide", 25)
	g._finish("hiders")
	await wait(0.4)
	ok("the winner comes first", g.page == "won")
	await wait(0.8)
	await space()
	ok("and can be skipped", g.page == "goals")
	ok("three quests, the finished one on top", g.goals.rows.size() == 3 and g.goals.rows[0].to == 100 and g.goals.rows[0].goal == 100 and g.goals.rows[1].from < g.goals.rows[1].to)
	await wait(0.75)
	await snap("2_goals_filling")
	await until(func(): return g.goals.done(), 6.0)
	await snap("3_goals_done")
	ok("the bar says LEVEL UP", g.goals.title.text == "LEVEL UP!")
	g._press("goals_ok")
	ok("then the prize", g.page == "prize")
	await wait(0.4)
	await snap("4_prize")
	g._press("prize_ok")
	ok("then the scores", g.page == "results" and "again" in ids() and "leave" in ids())
	await wait(1.0)
	await snap("5_scores")
	await space()
	ok("Space doesn't choose for you on the scores", g.page == "results")
	g._press("again")
	ok("alone, Play Again starts at once", await until(func(): return g.phase == g.Phase.HIDE, 1.0))
	# nothing finished: no prize page, and the first press fills the bars at once
	await until(func(): return g.phase == g.Phase.SEEK, 5.0)
	g._finish("seeker")
	g.won_t = 0.01
	await wait(0.3)
	ok("the winner moves on by itself", g.page == "goals")
	g._press("goals_ok")
	ok("one press fills the bars", g.page == "goals" and g.goals.done())
	g._press("goals_ok")
	ok("no prize, so on to the scores", g.page == "results")
	g._press("leave")
	ok("HOME goes home", g.page == "home" and g.phase == g.Phase.LOBBY)
	# only watched
	g.winner = "race"
	g.goal_from = {}
	g._after("results")
	ok("watching skips the quests", g.page == "results")
	# the score page on wifi, as host and as guest
	g._host()
	g._add(7, "MIGHTY HORN")
	g._add(8, "SNEAKY EGG")
	g._sync_dinos()
	g.seekers = {-9: true}
	g.stats[-9].first = true
	g._finish("hiders")
	g._go("results")
	ok("a host can change the game or end it", "settings" in ids() and "leave" in ids() and "explore" in ids())
	await wait(0.5)
	await snap("6_wifi")
	g._press("again")
	await wait(0.6)
	ok("the host waits for the others", g.phase == g.Phase.RESULTS and g._crew_now().ready == 1 and g._crew_now().of == 3 and not "again" in ids())
	await snap("7_wifi_waiting")
	g._drop(7)
	g._drop(8)
	ok("if they all leave, it goes ahead", await until(func(): return g.phase == g.Phase.HIDE, 2.0))
	for b in bad:
		print("  WRONG: ", b)
	print("ENDING ", "PASS" if bad.is_empty() else "FAIL")
	get_tree().quit()

func crew(main: Node) -> void:
	g = main
	var who: String = g.args.crew
	g.args.hide = "1"
	g.args.round = "2"
	if who == "host":
		g._host()
		await until(func(): return g._people() == 3, 20.0)
		await wait(1.0)
		g._begin()
	for turn in 2:
		await until(func(): return g.phase == g.Phase.SEEK, 50.0)
		await until(func(): return g.phase == g.Phase.RESULTS, 30.0)
		var from := Time.get_ticks_msec()
		await wait({"host": 1.0, "quick": 2.0, "slow": 3.0}[who])
		g._go("results")
		if who != "slow" or turn == 1:       # the first time, one of them never presses
			g._press("again")
		if turn == 0:
			await wait(2.5)
			print("CREW %s turn %d sees %s, page %s" % [who, turn, g._crew_now(), g.page])
		await until(func(): return g.phase != g.Phase.RESULTS, 40.0)
		print("CREW %s turn %d went again after %.1f s, phase %s, page '%s'" % [who, turn, (Time.get_ticks_msec() - from) / 1000.0, g.Phase.keys()[g.phase], g.page])
	await wait(8.0 if who == "host" else 1.0)       # the host stays until the others have seen it start
	get_tree().quit()
