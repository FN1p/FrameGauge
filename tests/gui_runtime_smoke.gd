extends Node
## Run only in the validator's isolated project copy, with a graphical display.
const FGSession = preload("res://addons/pft_benchmark/session_recorder.gd")
var _failures := 0

func _check(ok: bool, description: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAIL: " + description)

func _ready() -> void:
	await get_tree().process_frame
	var monitor := get_node_or_null("/root/PFTBenchmark")
	if not is_instance_valid(monitor) or not bool(monitor.call("is_monitor_available")):
		push_error("FrameGauge graphical smoke: runtime not available")
		get_tree().quit(1)
		return
	var panel := monitor.get("_panel") as Control
	var menu := monitor.get("_appearance") as Control
	var nav: Array = monitor.get("_nav_buttons")
	_check(nav.size() == 6, "six navigation pages")
	var tabs := monitor.get("_settings_tabs") as TabContainer
	_check(not tabs.tabs_visible, "no clipped tabs")
	var original_locale := TranslationServer.get_locale()
	var fake := Translation.new()
	fake.locale = "ru"
	fake.add_message("Appearance", "Translated appearance")
	fake.add_message("Settings", "Translated settings")
	TranslationServer.add_translation(fake)
	TranslationServer.set_locale("ru")
	await get_tree().process_frame
	_check(not panel.can_auto_translate() and not menu.can_auto_translate(), "English HUD and settings ignore game translations")
	_check(not (nav[0] as Button).can_auto_translate(), "navigation inherits English-only mode")
	_check((nav[0] as Button).text == "Appearance" and tabs.get_tab_title(0) == "Appearance", "English navigation")
	_check(str(monitor.call("_local", "Settings")) == "Settings", "English strings")
	TranslationServer.remove_translation(fake)
	TranslationServer.set_locale(original_locale)
	var broken := ConfigFile.new()
	broken.set_value("hud", "target_fps", [])
	broken.set_value("hud", "status_colors", {})
	_check(broken.save("user://pft_benchmark_appearance.cfg") == OK, "bad config fixture")
	monitor.call("_load_local_appearance")
	_check(float(monitor.get("_target_fps")) == 60.0 and bool(monitor.get("_status_colors")), "invalid local target and color settings ignored")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://pft_benchmark_appearance.cfg"))
	var old_scale := float(monitor.get("_scale_factor"))
	var old_key := str(monitor.call("get_settings_shortcut"))
	monitor.call("set_overlay_visible", false)
	_check(not panel.visible and not monitor.is_processing(), "hidden HUD stops sampling")
	monitor.call("open_settings")
	await get_tree().process_frame
	_check(panel.visible and menu.visible, "settings open from hidden HUD")
	for index in range(nav.size()):
		nav[index].pressed.emit()
		_check(tabs.current_tab == index, "navigation page %d" % index)
		for j in range(nav.size()):
			_check(nav[j].button_pressed == (j == index), "single selected navigation page")
	nav[0].pressed.emit()
	var target := monitor.get("_target_field") as SpinBox
	target.value = 120.0
	_check(float(monitor.get("_target_fps")) == 120.0, "target FPS updates")
	monitor.call("_quick_size", 0.5)
	monitor.call("_appearance_changed", 0.0, "background")
	monitor.call("_choose_runtime_layout", 2)
	monitor.call("_runtime_metric_changed", false, "fps")
	_check(int(monitor.get("_mode")) == 3 and not bool(monitor.call("_wanted", "fps")), "custom metric selection")
	monitor.call("_cancel_appearance")
	_check(not menu.visible and is_equal_approx(float(monitor.get("_scale_factor")), old_scale), "cancel restores appearance")
	_check(float(monitor.get("_target_fps")) == 60.0, "cancel restores performance target")
	monitor.call("open_settings")
	var event := InputEventKey.new()
	event.keycode = KEY_B
	event.ctrl_pressed = true
	event.shift_pressed = true
	event.pressed = true
	monitor.call("_capture_key", event)
	_check(str(monitor.call("get_settings_shortcut")) != old_key, "shortcut changed")
	var seed_cfg := ConfigFile.new()
	seed_cfg.set_value("future", "keep", 42)
	_check(seed_cfg.save("user://pft_benchmark_appearance.cfg") == OK, "seed future config")
	monitor.call("_quick_size", 0.75)
	_check(bool(monitor.call("_save_appearance")), "save settings")
	var cfg := ConfigFile.new()
	_check(cfg.load("user://pft_benchmark_appearance.cfg") == OK, "saved config readable")
	_check(is_equal_approx(float(cfg.get_value("hud", "scale", 0.0)), 0.75), "scale persisted")
	_check(int(cfg.get_value("controls", "menu_key", 0)) == KEY_B, "shortcut persisted")
	_check(int(cfg.get_value("future", "keep", 0)) == 42, "unknown config preserved")
	monitor.call("_close_appearance")
	monitor.call("_input", event)
	_check(menu.visible, "rebound shortcut opens menu")
	monitor.call("_cancel_appearance")
	monitor.call("set_input_locked", true)
	monitor.call("open_settings")
	_check(not menu.visible, "input lock respected")
	monitor.call("set_input_locked", false)
	monitor.call("open_settings")
	_check(menu.visible, "input lock released")
	monitor.call("_cancel_appearance")
	monitor.call("set_mode", 2)
	await get_tree().process_frame
	await get_tree().process_frame
	var bounds := get_viewport().get_visible_rect().size
	_check(panel.position.x >= 0.0 and panel.position.y >= 0.0 and panel.position.x + panel.size.x * panel.scale.x <= bounds.x + 2.0 and panel.position.y + panel.size.y * panel.scale.y <= bounds.y + 2.0, "HUD stays within viewport")
	monitor.set("_measure_render", true)
	monitor.call("open_settings")
	_check(bool(monitor.call("start_session", 1.0, 30.0, 0.0)), "recording can start")
	_check(not menu.visible, "recording closes settings")
	monitor.call("set_overlay_visible", false)
	_check(monitor.is_processing(), "hidden HUD keeps recording")
	await get_tree().create_timer(0.3).timeout
	_check(bool(monitor.get("_owns_measurement")), "hidden recording keeps opt-in render timing")
	var result: Dictionary = monitor.call("stop_session")
	_check(not bool(monitor.get("_owns_measurement")), "hidden stopped recording releases timing")
	_check(bool(result.get("ok", false)), "recording exported")
	if result.get("ok", false):
		_check(int(result.report.frame_count) > 0, "recording collected frames")
		var path: String = result.path
		monitor.call("open_settings")
		nav[4].pressed.emit()
		var history := monitor.get("_history_list") as ItemList
		_check(history.item_count > 0, "history discovers actual report")
		monitor.call("_inspect_history", 0)
		var detail := monitor.get("_history_detail") as Label
		_check(detail.text.contains("Average:"), "history displays actual summary")
		await get_tree().process_frame
		var graph: Control = monitor.get("_history_graph")
		var points: Array = graph.get("points")
		_check(not points.is_empty(), "timeline populated from actual recording")
		if not points.is_empty():
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			click.position = graph.call("_point_position", points[0])
			graph.call("_gui_input", click)
			var selected: Dictionary = graph.get("cursor")
			_check(int(selected.get("frame", -1)) == int(points[0].frame), "timeline selects actual frame")
			_check((monitor.get("_history_point") as Label).text.contains("Frame #"), "selected point detail")
		monitor.call("_export_history")
		_check(FileAccess.file_exists(path.path_join("report.html")) and FileAccess.file_exists(path.path_join("analysis.txt")), "export from history UI")
		var fixture := FGSession.new()
		fixture.start(1.0, 30.0, {"renderer": "test fixture"})
		fixture.push(50.0, {"physics_ms": 30.0})
		var fixture_result := fixture.finish("test")
		_check(fixture_result.get("ok", false), "second comparison fixture")
		if fixture_result.get("ok", false):
			monitor.call("_refresh_history")
			var paths: Array = monitor.get("_history_paths")
			var first := paths.find(path)
			var second := paths.find(fixture_result.path)
			_check(first >= 0 and second >= 0, "both sessions discovered")
			if first >= 0 and second >= 0:
				monitor.call("_inspect_history", second)
				_check((monitor.get("_history_point") as Label).text.contains("Investigate: Physics"), "retained spike selector detail")
				history.select(first, false)
				history.select(second, false)
				monitor.call("_compare_history")
				_check(detail.text.contains("Older") and detail.text.contains("Environment differs"), "comparison UI")
			for name in ["summary.json", "frames.csv"]: DirAccess.remove_absolute(str(fixture_result.path).path_join(name))
			DirAccess.remove_absolute(str(fixture_result.path))
		monitor.call("_cancel_appearance")
		monitor.call("set_overlay_visible", false)
		DirAccess.remove_absolute(path.path_join("summary.json"))
		DirAccess.remove_absolute(path.path_join("frames.csv"))
		DirAccess.remove_absolute(path.path_join("report.html"))
		DirAccess.remove_absolute(path.path_join("analysis.txt"))
		DirAccess.remove_absolute(path)
	_check(not monitor.is_processing(), "hidden HUD stops after recording")
	monitor.call("set_overlay_visible", true)
	_check(bool(monitor.call("start_session", 1.0, 30.0, 3.0)), "countdown starts")
	monitor.call("stop_session")
	_check(int(monitor.get("_session_arm_us")) == 0, "countdown cancelled")
	print("Graphical smoke: %d failure(s)" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)
