extends SceneTree
const FGSession = preload("res://addons/pft_benchmark/session_recorder.gd")
const FGAnalyzer = preload("res://addons/pft_benchmark/session_analyzer.gd")
const FGStats = preload("res://addons/pft_benchmark/frame_stats.gd")
var failures := 0
var checks := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)
func write_file(path: String, data: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(data)
	file.close()
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var id_path := "user://stress-recorder-%d" % Time.get_ticks_usec()
	var ids := {}
	var ring := FGStats.new(1200)
	for iteration in range(3):
		var recorder := FGSession.new()
		recorder.start(600.0, 15.0, {"iteration":iteration})
		var elapsed := 0.0
		var expected_spikes := 0
		var top := PackedFloat64Array()
		var begin := Time.get_ticks_usec()
		for i in range(FGSession.MAX_FRAMES + 100):
			var ms := (20.0 + float(i % 2000) * 0.01) if i % 53 == 13 else (0.25 + float(i % 101) * 0.000123)
			if i < FGSession.MAX_FRAMES:
				elapsed += ms
				if ms >= 15.0:
					expected_spikes += 1
					top.append(ms)
				ring.push(ms)
			recorder.push(ms, {"nodes": float(i)} if recorder.wants_context(ms) else {})
		var report := recorder.summary("limit")
		check(report.frame_count == FGSession.MAX_FRAMES and recorder.should_finish(), "cap reached and enforced")
		check(absf(float(report.duration_ms) - elapsed) < 0.001, "exact elapsed accumulation")
		check(absf(float(report.average_fps) - 1000.0 * FGSession.MAX_FRAMES / elapsed) < 0.001, "exact average FPS")
		check(report.spike_count == expected_spikes and report.retained_spike_count == FGSession.MAX_EVENTS, "all spikes counted, retained events capped")
		top.sort()
		var retained := PackedFloat64Array()
		for event in report.spikes: retained.append(event.frame_ms)
		retained.sort()
		check(retained == top.slice(top.size() - FGSession.MAX_EVENTS), "actual worst 100 events retained")
		check(recorder.preview().size() <= FGSession.PREVIEW_LIMIT and ring.count == 1200, "UI preview and live rolling samples bounded")
		var result := recorder.finish("limit", id_path)
		check(result.get("ok",false), "full-size export")
		if result.get("ok",false):
			check(not ids.has(result.path), "unique report path")
			ids[result.path] = true
			var loaded := FGAnalyzer.load_session(result.path)
			check(loaded.frames.size() == FGSession.MAX_FRAMES, "full CSV reopens")
			if loaded.frames.size() == FGSession.MAX_FRAMES:
				check(absf(loaded.frames[123456] - recorder.frames[123456]) < 0.000001, "CSV value precision")
			check(FGAnalyzer.export_reports(result.path,loaded.summary).get("ok",false), "large report HTML+text exports")
			print("CAP ",iteration+1," frames=",report.frame_count," spikes=",report.spike_count," elapsed_ms=",report.duration_ms," elapsed_test_ms=",(Time.get_ticks_usec()-begin)/1000.0," static_bytes=",int(Performance.get_monitor(Performance.MEMORY_STATIC)))
			for name in ["frames.csv","summary.json","analysis.txt","report.html"]: DirAccess.remove_absolute(str(result.path).path_join(name))
			DirAccess.remove_absolute(result.path)
		check(not recorder.finish("duplicate",id_path).get("ok",false), "double stop rejected")
		recorder = null
		await process_frame
	var folder := ProjectSettings.globalize_path(id_path.path_join("damaged"))
	DirAccess.make_dir_recursive_absolute(folder)
	var json := folder.path_join("summary.json")
	var csv := folder.path_join("frames.csv")
	var valid := {"frame_count":3,"duration_ms":60.0,"spike_threshold_ms":30.0,"spikes":[{"frame":3,"elapsed_ms":60.0,"frame_ms":35.0}]}
	for case in range(100):
		write_file(json, JSON.stringify(valid) if case % 5 != 0 else "{invalid json "+str(case))
		var bodies := ["1,10,10,0\n2,25,15,0\n3,60,35,1\n","1,10,10,0\n2,25,15,0\n","1,10,10,0\n2,24,15,0\n3,60,35,1\n","1,10,10,0\n2,25,15,0\n3,60,35,1\n4,61,1,0\n","1,10,10,0\n2,25,NaN,0\n3,60,35,1\n"]
		var variant := case % 4
		# Every fourth valid-summary probe contains a correct CSV; the others corrupt it.
		write_file(csv,"frame,elapsed_ms,frame_ms,spike\n"+str(bodies[variant]))
		var loaded := FGAnalyzer.load_session(folder)
		if case % 5 == 0: check(loaded.is_empty(),"bad JSON rejected")
		elif variant == 0: check(not loaded.is_empty() and loaded.frames.size()==3,"valid CSV fixture")
		else: check(not loaded.is_empty() and loaded.frames.is_empty(),"malformed CSV retained summary only")
	for file in [json,csv]: DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(id_path))
	print("Recorder stress: ",checks," checks, ",failures," failure(s)")
	quit(0 if failures==0 else 1)
