extends Node
const FGAnalyzer = preload("res://addons/pft_benchmark/session_analyzer.gd")
const FGWorkspace = preload("res://addons/pft_benchmark/editor_workspace.gd")
var checks := 0
var failures := 0
func check(ok: bool,label:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: "+label)
func idle_frames(n:int=2) -> void:
	for i in range(n): await get_tree().process_frame
func state() -> Dictionary:
	return {"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),"objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),"resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),"engine_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC)),"draw_calls":int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))}
func _ready() -> void:
	var m := get_node("/root/PFTBenchmark")
	var demo := get_node("Demo3D")
	await idle_frames(8)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=120
	demo._physics_select.select(4)
	demo._render_select.select(4)
	demo._rebuild()
	await get_tree().create_timer(2.0).timeout
	check(demo._bodies.get_child_count()==1024 and demo._geometry.get_child_count()==1600,"high scene actually populated")
	m.set_overlay_visible(false)
	await idle_frames(4)
	var before := state()
	print("BASE ",JSON.stringify(before))
	# Repeated open/close, input lock, layout changes, cancel countdown.
	for i in range(120):
		m.open_settings()
		m._quick_size([0.4,0.75,1.0,2.0][i%4])
		m._choose_runtime_layout(i%4)
		m._nav_buttons[i%6].pressed.emit()
		await idle_frames(2)
		var bounds := get_viewport().get_visible_rect().size
		var panel: Control = m._panel
		var menu: Control = m._appearance
		check(menu.visible and menu.position.x>=-1.0 and menu.position.y>=-1.0 and menu.position.x+menu.size.x*menu.scale.x<=bounds.x+2.0 and menu.position.y+menu.size.y*menu.scale.y<=bounds.y+2.0,"settings remain on screen %d"%i)
		m.set_input_locked(true)
		check(not m._appearance.visible and not m._menu_blocker.visible,"input lock closes both overlays %d"%i)
		m.set_input_locked(false)
		m.set_overlay_visible(false)
		check(not m.is_processing(),"hidden idle %d"%i)
		check(m.start_session(1.0,50.0,3.0),"countdown %d"%i)
		m.stop_session()
		check(not m._session.active and m._session_arm_us==0 and not m.is_processing(),"cancel restores idle %d"%i)
		if i%30==0: print("UI cycle ",i," ",JSON.stringify(state()))
	await idle_frames(10)
	var after_ui := state()
	print("AFTER_UI ",JSON.stringify(after_ui))
	check(after_ui.nodes==before.nodes,"no node growth after 120 menu/HUD cycles")
	# Short runs: both automatic finish and manual stop, while hiding HUD.
	for i in range(12):
		check(m.start_session(1.0,60.0,0.0),"short run %d"%i)
		await get_tree().create_timer(0.20).timeout
		m.set_overlay_visible(true)
		m.set_mode(i%4)
		OS.delay_msec(85)
		m.set_overlay_visible(false)
		if i%2==0:
			await get_tree().create_timer(0.20).timeout
			var result:Dictionary=m.stop_session()
			check(result.get("ok",false),"manual save %d"%i)
		else:
			await get_tree().create_timer(1.1).timeout
			check(not m._session.active,"auto save %d"%i)
		check(not m.is_processing(),"short run returns to idle %d"%i)
		print("SHORT ",i," ",JSON.stringify(state()))
	# Actual opt-in counters, never used in the user's own project or profile.
	m._windows_opt_in=true
	m.set_overlay_visible(true)
	m.set_mode(2)
	var counter_seen:=false
	for i in range(18):
		await get_tree().create_timer(0.5).timeout
		if int(m._host_snapshot.get("process_ram",-1))>0:
			counter_seen=true
			break
	print("REAL_COUNTERS ",JSON.stringify(m._host_snapshot))
	check(counter_seen,"real Windows worker returns process RAM")
	m.set_overlay_visible(false)
	await get_tree().create_timer(0.8).timeout
	var fragments:=0
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("framegauge-metrics-"): fragments+=1
	check(fragments==0,"worker checkpoints cleaned after hide")
	m._windows_opt_in=false
	# 90s actual high-object workload, independent process frame count and injected hitches.
	check(m.start_session(90.0,70.0,0.0),"long stress recording begins")
	while not m._session.active: await get_tree().process_frame
	var started:=Time.get_ticks_usec()
	var ticks:=0
	var next_hitch:=started+3000000
	var next_blast:=started
	var next_hud:=started
	var hitches:=0
	var flips:=0
	var samples:Array=[]
	while m._session.active:
		var now:=Time.get_ticks_usec()
		if now>=next_hitch:
			OS.delay_msec(115)
			next_hitch+=3000000
			hitches+=1
		if now>=next_blast:
			demo._blast()
			next_blast+=5000000
			samples.append(state())
			print("LONG ",roundi(float(now-started)/1000000.0)," ",JSON.stringify(samples[-1]))
		if now>=next_hud:
			m.set_overlay_visible(not m.is_overlay_visible())
			if m.is_overlay_visible():m.set_mode(flips%4)
			flips+=1
			next_hud+=750000
		await get_tree().process_frame
		ticks+=1
	m.set_overlay_visible(false)
	var report:Dictionary=m._session.summary("duration")
	check(report.duration_ms>=90000.0,"90 seconds recorded")
	check(absi(int(report.frame_count)-ticks)<=3,"reference process callbacks match")
	check(int(report.spike_count)>=hitches-1,"injected hitches captured")
	check(not m.is_processing(),"long run returns to idle")
	print("LONG_RESULT ",JSON.stringify({"frames":report.frame_count,"reference":ticks,"hitches":hitches,"spikes":report.spike_count,"duration_ms":report.duration_ms,"fps":report.average_fps,"hud_flips":flips}))
	# Test actual saved sessions open from the editor data path, no damaged/partial CSV.
	var root_path:=ProjectSettings.globalize_path("user://framegauge/reports")
	var paths:=DirAccess.get_directories_at(root_path)
	check(paths.size()==13,"13 independent saved sessions")
	for name in paths:
		var loaded:=FGAnalyzer.load_session(root_path.path_join(name))
		check(not loaded.is_empty() and loaded.frames.size()==int(loaded.summary.frame_count),"report round trip "+name)
		check(FGAnalyzer.export_reports(root_path.path_join(name),loaded.summary).get("ok",false),"report export "+name)
	await idle_frames(5)
	var final_state:=state()
	check(final_state.nodes==before.nodes,"no unexpected live node growth")
	print("FINAL ",JSON.stringify(final_state)," checks=",checks," failures=",failures)
	get_tree().quit(0 if failures==0 else 1)
