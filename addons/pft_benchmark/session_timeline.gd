@tool
extends Control
const FGStyle = preload("res://addons/pft_benchmark/ui_style.gd")
signal point_selected(point: Dictionary)
var points: Array[Dictionary] = []
var markers: Array[Dictionary] = []
var spike_mode := false
var duration_ms := 1.0
var threshold_ms := 33.333
var cursor: Dictionary = {}
var _ceiling := 34.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	if spike_mode:
		focus_mode = Control.FOCUS_ALL
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

func set_timeline(values: Array[Dictionary], duration: float, threshold: float, retained: Array[Dictionary] = []) -> void:
	points = values
	markers = retained
	duration_ms = maxf(1.0, duration)
	threshold_ms = maxf(1.0, threshold)
	cursor = {}
	_ceiling = maxf(16.667, threshold_ms * 1.15)
	for point in points: _ceiling = maxf(_ceiling, float(point.frame_ms) * 1.05)
	for event in markers: _ceiling = maxf(_ceiling, float(event.frame_ms) * 1.05)
	queue_redraw()

func _plot() -> Rect2:
	return Rect2(44, 8, maxf(1, size.x - 52), maxf(1, size.y - 32))

func _point_position(point: Dictionary) -> Vector2:
	var plot := _plot()
	return Vector2(plot.position.x + clampf(float(point.elapsed_ms) / duration_ms, 0, 1) * plot.size.x, plot.end.y - clampf(float(point.frame_ms) / _ceiling, 0, 1) * plot.size.y)

func select_point(point: Dictionary) -> void:
	cursor = point
	queue_redraw()
	point_selected.emit(point)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and (not points.is_empty() or not markers.is_empty()):
		if spike_mode:
			if not _plot().grow(4.0).has_point(event.position): return
			grab_focus()
		var best: Dictionary = {}
		var distance := INF
		for point in points:
			var diff := _point_position(point).distance_squared_to(event.position) if spike_mode else absf(_point_position(point).x - event.position.x)
			if diff < distance:
				distance = diff
				best = point
		for mark in markers:
			var diff := _point_position(mark).distance_squared_to(event.position)
			if diff <= distance:
				distance = diff
				best = mark
		select_point(best)
		accept_event()
	elif spike_mode and event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT, KEY_RIGHT]:
		var options := points if markers.is_empty() else markers
		if options.is_empty(): return
		var forward: bool = event.keycode == KEY_RIGHT
		var frame := int(cursor.get("frame", -1 if forward else 2147483647))
		var choice: Dictionary = options.back() if forward else options.front()
		for i in range(options.size()):
			var candidate: Dictionary = options[i if forward else options.size() - i - 1]
			if (forward and int(candidate.frame) > frame) or (not forward and int(candidate.frame) < frame):
				choice = candidate
				break
		select_point(choice)
		accept_event()

func _draw() -> void:
	var plot := _plot()
	var font := ThemeDB.fallback_font
	var text_color := Color("a2aebf")
	if spike_mode:
		draw_rect(plot, Color("181d23"))
		var budget_y := plot.end.y - (1000.0 / 60.0) / _ceiling * plot.size.y
		draw_dashed_line(Vector2(plot.position.x, budget_y), Vector2(plot.end.x, budget_y), Color("739bc1"), 1.0, 4)
		if has_focus(): draw_rect(plot.grow(2.0), Color("7896ae"), false, 1.0)
	for i in range(4):
		var frac := float(i) / 3.0
		var y := plot.position.y + plot.size.y * frac
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color("414956"))
		draw_string(font, Vector2(1, y + 4), "%.0f" % (_ceiling * (1.0 - frac)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, text_color)
		var x := plot.position.x + plot.size.x * frac
		draw_string(font, Vector2(clampf(x - 10, 40, maxf(40, size.x - 40)), size.y - 5), "%.1fs" % (duration_ms * frac / 1000.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, text_color)
	var ty := plot.end.y - clampf(threshold_ms / _ceiling, 0, 1) * plot.size.y
	draw_line(Vector2(plot.position.x, ty), Vector2(plot.end.x, ty), Color("d8b56e"), 1)
	for i in range(1, points.size()):
		var c := Color("f07878") if maxf(float(points[i-1].frame_ms), float(points[i].frame_ms)) >= threshold_ms else Color("81d6b4")
		draw_line(_point_position(points[i-1]), _point_position(points[i]), c, 1.5, true)
	if points.size() == 1: draw_circle(_point_position(points[0]), 3, Color("81d6b4"))
	for mark in markers:
		draw_circle(_point_position(mark), 2.7, Color("ecad70"))
	if not cursor.is_empty():
		var p := _point_position(cursor)
		draw_line(Vector2(p.x, plot.position.y), Vector2(p.x, plot.end.y), Color("b6c9df"), 1.5)
		draw_circle(p, 4.0, Color("e7edf6"))
	if points.is_empty() and markers.is_empty(): draw_string(font, plot.get_center() - Vector2(70, 0), "No frame samples", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, text_color)
