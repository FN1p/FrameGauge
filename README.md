# FrameGauge

**In-game FPS and frametime profiler for Godot — by PFT Studio.**

[**Published beta on the Godot Asset Store**](https://store.godotengine.org/asset/pft-studio/framegauge/)

[![Release](https://img.shields.io/badge/release-1.0.0--rc.2-47BDA6)](https://github.com/FN1p/FrameGauge/releases/tag/v1.0.0-rc.2)
[![Godot](https://img.shields.io/badge/tested%20with-Godot%204.7.2-478cbf)](https://github.com/FN1p/FrameGauge/actions/runs/46299783310)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](https://github.com/FN1p/FrameGauge/blob/main/LICENSE)

[Previous published 0.9.11 beta ZIP](https://github.com/FN1p/FrameGauge/releases/download/v0.9.11-beta/FrameGauge_0.9.11_addon.zip) · [Release notes](https://github.com/FN1p/FrameGauge/releases/tag/v0.9.11-beta) · [Русская документация](README_RU.md) · [Discord](https://discord.gg/PtPa6quYp2)

**[Download RC2 addon ZIP](https://github.com/FN1p/FrameGauge/releases/download/v1.0.0-rc.2/FrameGauge_1.0.0-rc.2_addon.zip)** · [Release notes](RELEASE_NOTES.md)

> Release candidate: Windows tested, Linux headless tested; Linux desktop and macOS native GUI are not yet verified.

![FrameGauge benchmark spike inspector](docs/media/01-benchmark-controlled-spike.png)

FrameGauge helps you monitor a running game, capture performance sessions, inspect frame-time spikes and compare results before and after optimization. It is free and open source, with no account, paid tier or network service required.

## Features

- **Live HUD:** 25 individually selectable metrics, FPS, frame time, average FPS, rolling 1% low, graphs, engine memory and rendering counters.
- **Customization:** layouts, position, scale, opacity, refresh rate, graph settings, configurable shortcuts and target-FPS color indicators.
- **Benchmarking:** timed recordings, automatic countdown, local session history and side-by-side comparison.
- **Session Analyzer:** interactive timeline, retained spike context, CSV/JSON exports, offline HTML and plain-text reports suitable for manual AI-assisted analysis.
- **Hardware monitoring:** experimental Linux and opt-in Windows host counters, including Windows CPU busy, busiest GPU engine and process resident RAM.
- **Editor integration:** settings dock, dedicated results workspace and optional local debug-session telemetry.

## Installation

1. Use the **FrameGauge_1.0.0-rc.2_addon.zip** from the RC2 GitHub release, not the source or demo archive.
2. Extract it into the directory containing your game's `project.godot`. The archive already contains `addons/`. The correct path is `res://addons/pft_benchmark/plugin.cfg`.
3. In Godot, open **Project > Project Settings > Plugins** and enable **FrameGauge Free**.
4. Run the game in debug mode. Open the FrameGauge dock or press **Alt+F9** for runtime settings.

The plugin registers the `PFTBenchmark` autoload. Do not copy the demo's project.godot into your game. Disable the plugin before deleting its directory.

### Updating from 0.8.0 or 0.9.11

Back up the project, stop the game, disable the addon and close Godot. Extract the new ZIP into the project root, replacing files in `addons/pft_benchmark`. Reopen Godot and enable FrameGauge Free if necessary. The original folder, autoload identifier and settings keys are retained.

If you tested versions 0.9.2–0.9.10, disable that addon and remove the alternative `addons/framegauge` folder before installing this candidate. Do not keep both folders. If a stale PFTBenchmark autoload points to a removed directory, remove only that stale entry and re-enable the plugin. Automatic Asset Store updates have not been validated.

## Controls

| Shortcut | Action |
| --- | --- |
| F9 | Show / hide HUD |
| Shift+F9 | Cycle layouts |
| Ctrl+F9 | Reset statistics |
| Alt+F9 | Open settings (configurable) |
| Alt + left mouse drag | Move HUD |
| Ctrl+Shift+F9 | Return HUD to its corner |
| Esc | Cancel uncommitted settings |

The HUD drag position lasts until restart. The settings menu does not pause gameplay.

### Configuration

The editor dock offers Setup, Style, Metrics, Controls and Live options. Apply & save and restart the game to apply project settings. Runtime settings are available via the HUD Settings button or Alt+F9, even when the HUD is hidden.

- Scale: 40–200%; background opacity: 0–100%; overall opacity: 35–100%.
- Metrics: 25 individual switches and Minimal / Standard / Full presets. Manual changes select Custom.
- Target FPS: 15–360; green at target, yellow at 75%, orange at 50%, red below 50%. Color alerts are optional.
- Save & close persists local overrides in `user://pft_benchmark_appearance.cfg`. Apply saves without closing. Cancel, Esc and the close button restore committed settings. Project defaults previews project values; save to retain them.
- Reducing the statistics window can discard older samples; cancelling does not restore them.

The plugin UI is English-only. HUD and editor telemetry are intended for debug use by default. Release-export HUD is opt-in; headless runs do not display it. Editor telemetry uses the local Godot debugger and stops when the HUD is hidden.

## Recording and analyzing performance

**Inspect a recorded spike (local preview).** After stopping a recording, reopen **Alt+F9 → Benchmark**. Click a peak in the frame-time graph to pin the frame, timestamp and measured timings; use Left/Right for neighbouring retained spikes. Amber marks show retained spikes, not every slow frame when more than 100 occurred. N/A means a counter was not recorded. These measurements do not identify a cause.

1. Open **Alt+F9 > Benchmark**, select duration and spike threshold, then Start recording.
2. After a three-second countdown, play the scenario. Recording continues even with the HUD hidden.
3. Stop & export, or let the recording finish. Open local reports folder opens `user://framegauge/reports`.
4. In **History**, inspect a session, select a timeline peak or retained spike, or Ctrl-click two sessions to compare them.
5. Use Export HTML + AI report to create offline reports.

| File | Contents |
| --- | --- |
| summary.json | Average FPS, 1% low, p50/p95/p99 and up to 100 worst spikes with context |
| frames.csv | Recorded frame intervals |
| report.html | Offline human-readable report |
| analysis.txt | Plain-text report for optional manual AI-assisted analysis |

History displays up to 100 local sessions. Capture is capped at 250,000 frames; export is synchronous after capture. Compare identical scenarios and settings. Spike context is a diagnostic clue, not proof of a root cause. No reports are uploaded automatically; review hardware metadata before sharing.

## Hardware monitoring

Windows hardware counters are **experimental and off by default**. In the editor dock, open Setup, enable **Windows hardware counters (experimental)**, apply/save and restart a debug game.

The local worker uses Windows PowerShell 5.1 and WMI/CIM counters (GPU counters require a compatible WDDM driver). Queries run on a background thread, with at most one child process and a 10-second interval after completion. No elevation, network or execution-policy bypass is required. Local temporary JSON checkpoints are cleaned up by the worker. Release builds do not start it.

If counters remain N/A, wait up to 25 seconds and inspect Godot Output for `[FrameGauge Windows]` diagnostics. The counters depend on the OS and driver and may be unavailable.

| Metric | Meaning |
| --- | --- |
| Host CPU busy | System-wide CPU utilization |
| GPU busiest engine | Highest GPU-engine utilization across adapters and processes, not per-game GPU load |
| Process resident RAM | Resident working set, not private memory |
| Render CPU / GPU | Optional root viewport render timing |
| HUD update CPU | Synchronous HUD update cost, not total addon overhead |

On Linux, process resident RAM uses /proc/self/status. Host CPU and readable DRM GPU counters are experimental. Missing or invalid readings remain N/A, never estimated as zero. Temperatures and clock speeds are not implemented.

Frame time measures the interval between process callbacks, not GPU time. Rolling 1% low is the reciprocal of the mean of the slowest ceil(1%) frame intervals (minimum 100 frames, default window 600). Engine static and video memory counters are not whole-process RAM or total VRAM. Draw calls, primitives and rendered objects are engine-wide; primitives are not always triangles. Disable optional render timing if another profiler owns viewport timing. Disable hardware sampling for controlled HUD-only benchmarks unless explicitly measuring its overhead.

## Compatibility & validation

**0.9.11 is a public beta, tested with Godot 4.7.2.**

- [Windows and Linux CI passed for the release commit](https://github.com/FN1p/FrameGauge/actions/runs/46299783310).
- Local checks covered scripts, unit tests, GUI smoke tests, clean installation, 2D/3D demos and migration from 0.8.0.
- Windows hardware sampling was observed working on a developer PC in 0.9.8 and 0.9.9; coverage across hardware configurations and the final 0.9.11 build is limited.
- Earlier Godot versions, mobile/web, other operating systems, automatic store updates, release-export behavior and extended leak testing are not fully validated.

No claim of zero overhead or universal hardware support is made.

### Demo and developer checks

Use the full source repository rather than the addon ZIP. Open its project.godot in Godot 4.7.2 and press F5 for the 3D lab, or open demo/main.tscn and press F6 for the 2D lab. The 3D lab includes workload presets, up to 1,024 rigid bodies and 1,600 render-only meshes, orbit controls, shadows and impulses.

The A/B test measures HUD off/on with a frozen scene, two seconds of warm-up and five seconds of measurement per condition. Enable Uncap FPS and repeat under identical conditions. The 60-second workload test is not a deterministic physics benchmark.

Run `python tools/validate.py` for source checks, or `python tools/validate.py --godot /path/to/godot --gui` for engine and graphical checks. On Windows, CHECK_WINDOWS.cmd helps select the engine and generate FRAMEGAUGE_QA.log. See [validation documentation](https://github.com/FN1p/FrameGauge/blob/main/VALIDATION.md) and [changelog](https://github.com/FN1p/FrameGauge/blob/main/CHANGELOG.md).

## Feedback and license

Report reproducible bugs through [GitHub Issues](https://github.com/FN1p/FrameGauge/issues). Include your Godot version, OS, renderer, steps to reproduce and relevant logs. Review reports for hardware metadata before sharing.

MIT licensed. Developed with AI-assisted coding and design. Runtime performance data comes from Godot, OS counters and measured intervals, not AI-generated values. No external AI API or MCP service is required.

**PFT Studio** · [Telegram](https://t.me/PFT_Studio) · [Discord](https://discord.gg/PtPa6quYp2)
