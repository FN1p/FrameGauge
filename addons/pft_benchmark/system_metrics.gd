extends RefCounted
## Slow, best-effort host counters. Windows worker requires explicit opt-in.
const FGWindows = preload("res://addons/pft_benchmark/windows_metrics.gd")
const FGHostWorker = preload("res://addons/pft_benchmark/host_worker.gd")
var _windows := FGWindows.new()
var _worker: FGHostWorker
var _worker_error := false
var _windows_active := false
var _cpu_total_previous: int = -1
var _cpu_idle_previous: int = -1
var _gpu_path := ""
var _gpu_scanned := false

func sample(want_ram: bool = true, want_cpu: bool = true, want_gpu: bool = true, want_process_ram: bool = false, windows_opt_in: bool = false) -> Dictionary:
	if OS.get_name() == "Windows":
		return _sample_windows(want_ram, want_cpu, want_gpu, want_process_ram, windows_opt_in)
	var result := _ram_snapshot(want_ram)
	if OS.get_name() != "Linux":
		return result
	if want_process_ram:
		var status := FileAccess.open("/proc/self/status", FileAccess.READ)
		if status != null:
			while not status.eof_reached():
				var line := status.get_line()
				if line.begins_with("VmRSS:"):
					var fields := line.replace("\t", " ").split(" ", false)
					if fields.size() >= 3 and fields[1].is_valid_int() and fields[2] == "kB":
						result["process_ram"] = int(fields[1]) * 1024
					break
	var stat := FileAccess.open("/proc/stat", FileAccess.READ) if want_cpu else null
	if stat != null:
		var line := stat.get_line().replace("\t", " ").split(" ", false)
		if line.size() >= 9 and line[0] == "cpu":
			var total: int = 0
			for i in range(1, 9):
				total += int(line[i])
			var idle := int(line[4]) + int(line[5])
			result["cpu"] = cpu_busy_percent(_cpu_total_previous, _cpu_idle_previous, total, idle)
			_cpu_total_previous = total
			_cpu_idle_previous = idle
	else:
		_cpu_total_previous = -1
		_cpu_idle_previous = -1
	if want_gpu and not _gpu_scanned:
		_gpu_scanned = true
		var paths: Array[String] = []
		var dir := DirAccess.open("/sys/class/drm")
		if dir != null:
			dir.list_dir_begin()
			var entry := dir.get_next()
			while not entry.is_empty():
				if entry.begins_with("card") and entry.substr(4).is_valid_int():
					var path := "/sys/class/drm/" + entry + "/device/gpu_busy_percent"
					if FileAccess.file_exists(path):
						paths.append(path)
				entry = dir.get_next()
			dir.list_dir_end()
		# Only one readable busy counter; this is host GPU activity, not per-game.
		if paths.size() == 1:
			_gpu_path = paths[0]
	if want_gpu and not _gpu_path.is_empty():
		var gpu := FileAccess.open(_gpu_path, FileAccess.READ)
		if gpu != null:
			var value := gpu.get_line().strip_edges()
			if value.is_valid_float() and float(value) >= 0.0 and float(value) <= 100.0:
				result["gpu"] = float(value)
	return result

## Host-wide Linux CPU activity; unavailable for first sample or reset counters.
static func cpu_busy_percent(previous_total: int, previous_idle: int, total: int, idle: int) -> float:
	if previous_total < 0 or previous_idle < 0 or total <= previous_total or idle < previous_idle:
		return -1.0
	var elapsed := total - previous_total
	var idle_elapsed := idle - previous_idle
	if idle_elapsed > elapsed:
		return -1.0
	return 100.0 * (1.0 - float(idle_elapsed) / float(elapsed))

static func _ram_snapshot(want_ram: bool) -> Dictionary:
	var mem := OS.get_memory_info() if want_ram else {}
	return {"ram_total": int(mem.get("physical", -1)), "ram_free": int(mem.get("free", -1)), "cpu": -1.0, "gpu": -1.0, "process_ram": -1}

func _sample_windows(want_ram: bool, want_cpu: bool, want_gpu: bool, want_process_ram: bool, opt_in: bool) -> Dictionary:
	var result := _ram_snapshot(false)
	if not (want_ram or (opt_in and (want_cpu or want_gpu or want_process_ram))):
		stop()
		return result
	if _worker == null and not _worker_error:
		_worker = FGHostWorker.new()
		if _worker.start(_windows_snapshot, _windows.stop) != OK:
			_worker = null
			_worker_error = true
	if _worker == null:
		result["windows_status"] = "Could not start system sampling thread"
		return result
	_windows_active = true
	var snapshot := _worker.request([want_ram, want_cpu, want_gpu, want_process_ram, opt_in])
	result.merge(snapshot, true)
	if snapshot.is_empty():
		result["windows_status"] = "Waiting for background system sample"
	if not want_ram:
		result["ram_total"] = -1
		result["ram_free"] = -1
	if not opt_in or not want_cpu: result["cpu"] = -1.0
	if not opt_in or not want_gpu: result["gpu"] = -1.0
	if not opt_in or not want_process_ram: result["process_ram"] = -1
	return result

# Runs only on the background worker, never in the HUD update.
func _windows_snapshot(want_ram: bool, want_cpu: bool, want_gpu: bool, want_process_ram: bool, opt_in: bool) -> Dictionary:
	var result := _ram_snapshot(want_ram)
	if opt_in:
		result.merge(_windows.poll(want_cpu, want_gpu, want_process_ram), true)
	else:
		result["windows_status"] = "Windows hardware counters require opt-in and a debug build."
	return result

func stop() -> void:
	_cpu_total_previous = -1
	_cpu_idle_previous = -1
	_gpu_path = ""
	_gpu_scanned = false
	if _worker != null and _windows_active:
		_worker.cancel()
		_windows_active = false

func shutdown() -> void:
	if _worker != null:
		_worker.shutdown()
		_worker = null
	_windows_active = false
