# FrameGauge — 0.9.11 Beta Candidate

![FrameGauge icon](icon.png) · [Русская документация](README_RU.md)

**Performance monitoring for Godot, by PFT Studio.** Free, MIT, no paid tier or account required. Godot 4.7.2 is the test target. 0.9.7 is an update candidate and needs separate Windows validation before publication.

## Install
Download the **addon ZIP**, not the demo ZIP. Extract it into the folder that contains your game’s `project.godot` (the archive already contains `addons/`). The correct path is `res://addons/pft_benchmark/plugin.cfg`, never `res://addons/addons/pft_benchmark/plugin.cfg`. If manually copying, copy the inner `pft_benchmark` folder into your existing `addons/` folder. Enable **FrameGauge Free** in Project > Project Settings > Plugins. A FrameGauge dock appears and the plugin adds the `PFTBenchmark` autoload. Do not copy the demo's `project.godot` into your game. Disable the plugin before deleting its directory; it removes its own autoload, not an unrelated one.

**Updating from 0.8.0 or earlier:** back up the project, stop the game, close Godot, and extract the addon ZIP into the project root, replacing files in `addons/pft_benchmark`. Reopen Godot and check that FrameGauge Free is enabled and the HUD works. The original folder, autoload name and settings keys are retained. If you tested 0.9.2–0.9.10, first disable that addon and remove `addons/framegauge` before installing this version; do not keep both folders. If a stale PFTBenchmark autoload points to a removed folder, remove only that stale entry and re-enable FrameGauge. Do not replace the game’s project.godot. Automatic Asset Store updates are not yet validated.

## Use
- F9: show/hide; Shift+F9: cycle layouts; Ctrl+F9: reset stats; Alt+left drag: move HUD; Ctrl+Shift+F9: return to corner. Alt+F9 (default) opens the complete settings menu; configurable in Controls. Esc cancels uncommitted changes. Drag position lasts until restart.
- Setup: runtime enable, startup visibility, optional editor telemetry, release export opt-in. Style: layout, corner, size (40–200%), background opacity (0–100%), whole HUD opacity (35–100%), accent color, refresh and history size. The preview uses illustrative values. Metrics: 25 independent switches and Minimal/Standard/Full presets; individual editing selects Custom. Live: latest active reporting debug session.
- Apply & save, then restart the running game. In-game appearance adjustments preview instantly; Save & close writes `user://pft_benchmark_appearance.cfg`, which overrides project HUD, metrics, shortcut and sampling defaults; Project defaults previews the project values and saving commits them. Runtime menu does not pause gameplay. The plugin interface is English only, independent of the game locale.
- Debug builds by default; release exports and headless do not show a HUD by default. Optional telemetry uses the Godot editor debugger only, not an external service, and stops when HUD is hidden.

## What the numbers mean
Frame time is a monotonic interval between process callbacks, not GPU time. FPS is the engine's FPS counter. Average FPS = frames / elapsed interval; rolling 1% low = reciprocal of the mean of the slowest ceil(1%) frame intervals (minimum 100 frames); default window 600 frames. Graph uses the configured recent sample count. Min/max and >33.333 ms spikes are rolling. CPU process/physics times are engine monitors; optional CPU/GPU render time refers to the root viewport. Unsupported timing is N/A. Enable render timing only if no other profiler owns viewport timing. Engine static memory and rendering video memory are engine estimates, not whole-process RAM or total VRAM. Host free/total RAM is OS physical memory; Linux CPU busy and a single readable DRM GPU busy counter are experimental host metrics, not per-game utilization. Windows host CPU busy, GPU busiest engine and process resident RAM are experimental opt-in counters; clocks and temperatures are not implemented. Process resident RAM is the resident set, not private memory. Draw calls, primitives and render objects are engine-wide; primitives do not always mean triangles. HUD update CPU is synchronous update cost only, not full overhead.

## Demo and tests (full project archive)
Import `project.godot` with Godot 4.7 and F5. Select Low/Medium/High/Extreme or set 0–1024 rigid bodies and 0–1600 render-only meshes independently. Reset, Blast, shadows and orbit controls are available. Bodies may sleep. The 2D demo is `demo/main.tscn` (F6).
- Enable Uncap FPS before A/B. The A/B test freezes bodies and camera, warms up for 2 seconds per condition and measures for 5 seconds each, HUD off then on. Repeat under identical conditions. Disable telemetry and render timing for HUD-only measurement. Driver limits, thermals, order and background tasks affect results.
- The 60-second workload test has a 3-second warm-up, periodic impulses, a stationary camera, average FPS, full-run 1% low (N/A beyond 200,000 samples), and slow-frame count. It is not a deterministic physics benchmark.
- Run `python tools/validate.py` for source/package checks. Run `python tools/validate.py --godot /path/to/godot` for engine import and test scripts; graphical checks still required. See VALIDATION.md and RELEASE_CHECKLIST.md.

## License and disclosure
MIT license text included. Developed with AI-assisted coding and design; no AI-generated runtime data. No network dependency or external native module. Optional editor telemetry is local. All runtime metrics are from engine/OS counters or measured frame intervals. Do not treat unavailable hardware measurements as zero. Public distribution requires publisher approval and engine verification.

## Quick HUD settings (0.9.7)
Click **Settings** in the HUD or **HUD settings / size** in the demo lab. The configured shortcut (Alt+F9 by default) works even if the HUD is hidden, and is useful with a captured mouse. Appearance has layout, corner, size presets (50/75/100%), scale and opacity; Metrics lets you select individual visible counters. Editing metrics selects Custom; explicit layout presets restore their default visible metrics. Save & close persists layout, corner, metrics and appearance locally. Controls lets you capture a new settings shortcut (e.g. Ctrl+Shift+B). Advanced configures refresh rate, statistics and graph windows, graph type and render timing. Apply saves without closing; Save & close saves and closes. Cancel, Esc and × restore the last committed settings. Project defaults previews defaults; save to keep them. Changing the statistics window may discard old samples; cancel does not recover discarded samples. The settings panel does not pause the game.

## Release checks
The full project includes a GitHub Actions workflow for Godot 4.7.2 (Linux and Windows). Run `python tools/validate.py --godot /path/to/godot --gui` on a machine with a display to also check runtime settings and load both demos. The validator works in a temporary copy with a unique project name; it does not overwrite your original project settings. CI is a proposed gate, not evidence that engine tests have passed.

Windows: run `CHECK_WINDOWS.cmd` in the full project and select your Godot 4.7.2 executable (Python 3 required). Attach `FRAMEGAUGE_QA.log` when reporting a failed test.

## Local session recording (0.9.7)

Open Alt+F9 → Benchmark, choose duration and spike threshold, then Start recording. A three-second countdown closes the menu; capture continues with the HUD hidden. Stop & export ends the session. Open local reports folder opens `user://framegauge/reports`. Each session contains `summary.json` (average FPS, 1% low, p50/p95/p99, up to 100 worst spikes with context) and `frames.csv` (all recorded intervals). Reports can be shared manually with an AI coding agent. Review hardware names before sharing. No network or automatic uploads. Engine context can be delayed or averaged; it cannot prove a root cause. Capture is capped at 250,000 frames; export is synchronous after capture. Compare identical scenarios and settings.

## Neutral UI and performance alerts

Appearance: adjust target FPS (15–360) and turn color indicators on/off. Green ≥ target, yellow ≥75%, orange ≥50%, red below 50%. Settings and HUD use an independent neutral theme. History lists up to 100 local sessions; select two with Ctrl+click to compare older and newer results. Graphs preserve worst frames per bucket when downsampled; no estimated hardware counters are introduced.

## Experimental Windows hardware counters

Disabled by default. In the FrameGauge editor dock, open Setup, enable **Windows hardware counters (experimental)**, apply/save and restart the game in a debug build. Requires Windows PowerShell 5.1 and working local WMI/CIM performance counters (GPU engine counters require a compatible WDDM driver). The addon launches at most one short-lived local PowerShell process, no more often than every five seconds, without a shell, elevation, network or execution-policy bypass. It collects requested host counters and writes a randomly named temporary JSON file in the game's local user directory, which the addon removes after reading. Hiding the HUD or leaving the game stops the worker. The worker is opt-in even in debug mode; release builds do not start it. Linux process resident RAM uses /proc/self/status.

Host CPU is system-wide processor busy time. GPU busiest engine is the highest utilization among physical GPU engines across adapters, aggregated across processes, not per-game GPU load or necessarily the adapter rendering the game. Missing/invalid data is N/A. Counter polling, WMI and the external worker have overhead not captured by HUD update CPU; disable these counters for controlled benchmarks unless explicitly testing them. The worker result may be delayed. Spike reports include the latest HUD hardware poll and its age when available; the Windows result also carries its result age. No automatic root-cause claim is made. Actual Windows counter availability, worker overhead and cleanup have not been verified. Do not publish as a supported Windows feature until tested.

References: [Microsoft WMI performance monitoring](https://learn.microsoft.com/en-us/windows/win32/wmisdk/wmi-tasks--performance-monitoring), [GPU performance in Task Manager](https://devblogs.microsoft.com/directx/gpus-in-the-task-manager/).

## Session Analyzer (0.9.7)
Open History, select a session, click a peak or choose a retained spike. Context is only available for retained spikes and is not causal proof. Compare two recordings with Ctrl-click. Export HTML + AI report creates offline `report.html` and `analysis.txt` alongside the JSON/CSV. Review hardware metadata before sharing. Older session reports are supported.

## 0.9.7 stability
Benchmark preview uses bounded incremental peak buckets. Context is collected only for retained candidates. If render timing is enabled, capture keeps it active even when the HUD is hidden. Completed summaries are published only after the frame CSV is written. No MCP or network service.

## 0.9.7 HUD efficiency
Native packed-array extraction, batched graph segments and reduced redundant UI updates. All frame samples and status thresholds are preserved. See VALIDATION.md in the full project for measured extraction microbenchmark results; whole-game overhead is not yet measured.

## Windows diagnostics (0.9.8)
Enable Windows hardware counters in Setup, save and restart a debug game. Wait up to 25 seconds and inspect Godot Output for `[FrameGauge Windows]`. RAM is sampled before WMI CPU/GPU; missing values remain N/A. Windows 0.9.8 was observed returning counters on a real PC; the new asynchronous path needs Windows validation.

## 0.9.9 background sampling
Windows system queries run on one low-priority thread, not in HUD updates. PowerShell queries run at most once per 10 seconds after completion. Values are asynchronous; unavailable readings remain N/A. Shutdown waits for cleanup.
