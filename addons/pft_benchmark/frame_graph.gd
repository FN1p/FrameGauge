extends Control

const FGStyle = preload("res://addons/pft_benchmark/ui_style.gd")
var target_fps := 60.0
var color_states := true
var _values := PackedFloat64Array()
const GRID := Color("343c48")
var fps_mode := false
var line_color := Color("81d6b4")
const GUIDE := Color("a78b59")
const FG := Color("a2aebf")

func set_samples(values: PackedFloat64Array) -> void:
	_values = values
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var plot := Rect2(32, 5, maxf(1.0, size.x - 37.0), maxf(1.0, size.y - 21.0))
	var ceiling := target_fps if fps_mode else maxf(33.333, 2000.0 / target_fps)
	for ms in _values:
		ceiling = maxf(ceiling, 1000.0 / maxf(ms, 0.001) if fps_mode else ms)
	for i in range(3):
		var fraction := float(i) / 2.0
		var y := plot.position.y + plot.size.y * fraction
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), GRID)
		draw_string(font, Vector2(1, y + 4), "%.0f" % (ceiling * (1.0 - fraction)), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, FG)
	var target_y := plot.end.y - (target_fps if fps_mode else 1000.0 / target_fps) / ceiling * plot.size.y
	draw_line(Vector2(plot.position.x, target_y), Vector2(plot.end.x, target_y), GUIDE)
	if _values.size() >= 2:
		var points := PackedVector2Array()
		points.resize(_values.size())
		for i in range(_values.size()):
			var x := plot.position.x + plot.size.x * float(i) / float(_values.size() - 1)
			var value := 1000.0 / maxf(_values[i], 0.001) if fps_mode else _values[i]
			var y := plot.end.y - value / ceiling * plot.size.y
			points[i] = Vector2(x, y)
		if color_states:
			# Batch adjacent segments of the same status; keep the original
			# worse-endpoint color rule and every sample, including spikes.
			var run_start := 0
			var run_color := _segment_color(1)
			for i in range(2, points.size()):
				var color := _segment_color(i)
				if color != run_color:
					draw_polyline(points.slice(run_start, i), run_color, 1.5, true)
					run_start = i - 1
					run_color = color
			draw_polyline(points.slice(run_start), run_color, 1.5, true)
		else:
			draw_polyline(points, line_color, 1.5, true)
	draw_string(font, Vector2(plot.position.x, size.y - 2), ("FPS" if fps_mode else "ms") + " / last %d frames" % _values.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, FG)


func _segment_color(index: int) -> Color:
	return FGStyle.state_color(1000.0 / maxf(0.001, maxf(_values[index - 1], _values[index])), target_fps)
