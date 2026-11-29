extends RefCounted
## Experimental opt-in Windows sampling. At most one short-lived local worker.
## No network, administrator access, shell interpolation of game/user input or third-party dependencies.
const INTERVAL_MS := 10000
const TIMEOUT_MS := 20000
var _pid := -1
var _path := ""
var _started := 0
var _next := 0
var _sampled := -1
var _stage := -1
var _expected_stage := 0
var _status := "Waiting for PowerShell"
var _reported := ""
var _cached := {"cpu": -1.0, "gpu": -1.0, "process_ram": -1}

func poll(want_cpu: bool, want_gpu: bool, want_process_ram: bool) -> Dictionary:
	if OS.get_name() != "Windows" or not (want_cpu or want_gpu or want_process_ram):
		stop()
		return normalize(null)
	var now := Time.get_ticks_msec()
	if _pid > 0:
		_collect(now)
		var running := OS.is_process_running(_pid)
		if not running or now - _started >= TIMEOUT_MS:
			if running:
				OS.kill(_pid)
			_collect(now)
			if running:
				_status += "; worker timed out"
			elif _stage < 0:
				_status = "PowerShell exited without readable JSON (check PowerShell/WMI permissions)"
			elif _stage < _expected_stage:
				_status += "; worker exited before all counters were read"
			_cleanup_file()
			_pid = -1
			_next = now + INTERVAL_MS
			_log_status()
	if _pid <= 0 and now >= _next:
		_next = now + INTERVAL_MS
		_launch(want_cpu, want_gpu, want_process_ram)
	var result := _cached.duplicate() if _sampled >= 0 and now - _sampled <= TIMEOUT_MS else normalize(null)
	result["windows_status"] = _status
	result["windows_worker_result_age_ms"] = now - _sampled if _sampled >= 0 and now - _sampled <= TIMEOUT_MS else -1
	if not want_cpu: result["cpu"] = -1.0
	if not want_gpu: result["gpu"] = -1.0
	if not want_process_ram: result["process_ram"] = -1
	return result

func _launch(want_cpu: bool, want_gpu: bool, want_process_ram: bool) -> void:
	var system_root := OS.get_environment("SystemRoot")
	if system_root.is_empty():
		system_root = OS.get_environment("WINDIR")
	if system_root.is_empty():
		_status = "SystemRoot/WINDIR is missing"
		_log_status()
		return
	var exe := system_root.path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	if not FileAccess.file_exists(exe):
		_status = "Windows PowerShell executable not found"
		_log_status()
		return
	_path = ProjectSettings.globalize_path("user://framegauge-metrics-" + Crypto.new().generate_random_bytes(12).hex_encode() + ".json")
	_stage = -1
	_expected_stage = int(want_cpu) + int(want_gpu) + int(want_process_ram)
	var script := build_script(_path, OS.get_process_id(), want_cpu, want_gpu, want_process_ram)
	var encoded := Marshalls.raw_to_base64(script.to_utf16_buffer())
	_pid = OS.create_process(exe, PackedStringArray(["-NoLogo", "-NoProfile", "-NonInteractive", "-EncodedCommand", encoded]), false)
	_started = Time.get_ticks_msec()
	if _pid <= 0:
		_status = "Could not start Windows PowerShell"
		_log_status()
		_cleanup_file()

static func build_script(path: String, process_id: int, want_cpu: bool, want_gpu: bool, want_process_ram: bool) -> String:
	# Checkpoints are local and contain independently collected counters.
	var script := "$ErrorActionPreference='Stop'; try { [Diagnostics.Process]::GetCurrentProcess().PriorityClass='BelowNormal' } catch {}; $r=@{cpu=-1;gpu=-1;process_ram=-1;status='Started'}; $f='%s'; $script:stage=0;\n" % path.replace("'", "''")
	script += "function Save-Checkpoint { $dest=$f+'.'+$script:stage; [IO.File]::WriteAllText($dest+'.tmp',($r | ConvertTo-Json -Compress),[Text.UTF8Encoding]::new($false)); [IO.File]::Move($dest+'.tmp',$dest); $script:stage++ }; Save-Checkpoint;\n"
	if want_process_ram:
		script += "try { $p=Get-Process -Id %d; $r.process_ram=[long]$p.WorkingSet64; $r.status+='; RAM OK' } catch { $r.status+='; RAM: '+$_.Exception.Message }; Save-Checkpoint;\n" % process_id
	if want_cpu:
		script += "try { $c=Get-CimInstance -ClassName Win32_PerfFormattedData_PerfOS_Processor -Filter \"Name='_Total'\" -OperationTimeoutSec 3; if ($null -eq $c.PercentProcessorTime) {throw 'No CPU counter'}; $r.cpu=[double]$c.PercentProcessorTime; $r.status+='; CPU OK' } catch { $r.status+='; CPU: '+$_.Exception.Message }; Save-Checkpoint;\n"
	if want_gpu:
		script += "try { $rows=Get-CimInstance -ClassName Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine -OperationTimeoutSec 3; $eng=@{}; foreach ($row in $rows) { if ($row.Name -match '^pid_[0-9]+_(luid_.+_phys_[0-9]+_eng_[0-9]+_engtype_.+)$' -and $null -ne $row.UtilizationPercentage) { $k=$Matches[1]; $eng[$k]=[double]$eng[$k]+[double]$row.UtilizationPercentage } }; if ($eng.Count -eq 0) {throw 'No GPU engine counters'}; $r.gpu=[Math]::Min(100,[double](($eng.Values | Measure-Object -Maximum).Maximum)); $r.status+='; GPU OK' } catch { $r.status+='; GPU: '+$_.Exception.Message }; Save-Checkpoint;\n"
	return script

func _log_status() -> void:
	if _status != _reported:
		_reported = _status
		print("[FrameGauge Windows] ", _status)

func _collect(now: int) -> void:
	# Each checkpoint has a unique filename, committed only after writing completes.
	for stage in range(3, _stage, -1):
		var path := _path + "." + str(stage)
		if not FileAccess.file_exists(path):
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var parser := JSON.new()
		var error := parser.parse(file.get_as_text())
		file.close()
		if error == OK and parser.data is Dictionary:
			_cached = normalize(parser.data)
			_status = str(parser.data.get("status", "Sample received")).replace("\n", " ").replace("\r", " ").left(600)
			_sampled = now
			_stage = stage
			break

func _cleanup_file() -> void:
	if not _path.is_empty():
		for stage in range(4):
			for suffix in ["", ".tmp"]:
				var path := _path + "." + str(stage) + str(suffix)
				if FileAccess.file_exists(path):
					DirAccess.remove_absolute(path)
	_path = ""
	_stage = -1

func stop() -> void:
	if _pid > 0 and OS.is_process_running(_pid):
		OS.kill(_pid)
	_pid = -1
	_cleanup_file()
	_cached = normalize(null)
	_sampled = -1
	_status = "Waiting for PowerShell"
	_reported = ""
	_next = 0

static func normalize(data: Variant) -> Dictionary:
	var result := {"cpu": -1.0, "gpu": -1.0, "process_ram": -1}
	if not data is Dictionary:
		return result
	for key in ["cpu", "gpu"]:
		var value: Variant = data.get(key)
		if (value is float or value is int) and is_finite(float(value)) and float(value) >= 0.0 and float(value) <= 100.0:
			result[key] = float(value)
	var rss: Variant = data.get("process_ram")
	if (rss is float or rss is int) and is_finite(float(rss)) and float(rss) > 0 and float(rss) < 1.0e15:
		result["process_ram"] = int(rss)
	return result
