class_name ControlsArt
extends Control
## Draws the two Quest controllers with a label for every button.
const L := [["STICK", "Run", Vector2(-20, -62)], ["Y", "Last dino", Vector2(38, -92)], ["X", "Roar", Vector2(52, -48)], ["TRIGGER", "Special move", Vector2(-58, -128)], ["MENU", "Open menu", Vector2(20, -20)]]
const R := [["STICK", "Turn", Vector2(20, -62)], ["B", "Next dino", Vector2(-38, -92)], ["A", "Jump", Vector2(-52, -48)], ["TRIGGER", "Special move", Vector2(58, -128)]]

func _draw() -> void:
	_one(Vector2(386, 318), -1.0, L)
	_one(Vector2(614, 318), 1.0, R)

func _one(c: Vector2, s: float, labels: Array) -> void:
	var body := Color("e9ece8")
	var dark := Color("2b322e")
	var hot := Color("ff9a3c")
	# handle, face, trigger
	draw_colored_polygon(PackedVector2Array([c + Vector2(-44, -40), c + Vector2(44, -40), c + Vector2(38 + 16 * s, 130), c + Vector2(20 + 18 * s, 150), c + Vector2(-20 + 18 * s, 150), c + Vector2(-38 + 16 * s, 130)]), body.darkened(0.12))
	draw_colored_polygon(PackedVector2Array([c + Vector2(40 * s, -98), c + Vector2(80 * s, -128), c + Vector2(76 * s, -88), c + Vector2(50 * s, -58)]), hot.darkened(0.1))
	draw_circle(c + Vector2(0, -68), 78, body)
	draw_arc(c + Vector2(0, -68), 78, 0, TAU, 60, body.darkened(0.3), 3, true)
	draw_circle(c + Vector2(20 * s, -62), 27, dark)
	draw_circle(c + Vector2(20 * s, -62), 18, hot)
	for i in 2:
		draw_circle(c + Vector2((-38 if i == 0 else -52) * s, -92 if i == 0 else -48), 15, hot)
	var f := VRPanel.heading()
	var y := 60.0
	for l in labels:
		var to: Vector2 = c + l[2]
		var x := c.x + s * 160
		var at := Vector2(x, y + 24)
		draw_polyline(PackedVector2Array([to, Vector2(c.x + s * 112, at.y), at]), VRPanel.INK, 9, true)
		draw_polyline(PackedVector2Array([to, Vector2(c.x + s * 112, at.y), at]), Color.WHITE, 4, true)
		var tx := x + 12 if s > 0 else x - 177
		var al := HORIZONTAL_ALIGNMENT_LEFT if s > 0 else HORIZONTAL_ALIGNMENT_RIGHT
		for k in 2:
			var t := Vector2(tx, y + 16 + k * 29)
			var s2: String = l[k]
			if k == 1 and Prefs.lefty and l[0] == "STICK":
				s2 = "Turn" if s < 0 else "Run"
			draw_string_outline(f, t, s2, al, 165, [22, 25][k], 9, VRPanel.INK)
			draw_string(f, t, s2, al, 165, [22, 25][k], [Color("ffe650"), Color.WHITE][k])
		y += 72
