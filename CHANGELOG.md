## 1.0.0-rc.2 (local release candidate, 2026-12-24)

- Own the settings and main-screen EditorDock instances explicitly on Godot 4.8, removing them on plugin shutdown. Preserve the legacy 4.7.2 path, addon folder and autoload ID.
- Clarify RC installation, migration and compatibility. No gameplay capture algorithm changes.

## 1.0.0-rc.1 (local candidate, 2026-12-24)

- Editor workspace: compare two saved recordings, export HTML/text, open the selected recording folder, compact comparison dialog.
- Reject inconsistent CSV timestamps or duration even when the frame count is correct; retain the valid JSON summary and events instead of a misleading timeline.
- Comparison warns about different durations, spike thresholds and environment; new sessions capture viewport size, FPS cap and VSync setting.
- Stable Godot 4.7.2 and 4.8 validation; no development versions.
- No changes to the report directory, original addon name, public API or user settings path.

# Changelog

## 0.9.11 — Installation compatibility

- Restore the original `addons/pft_benchmark` installation path for upgrades from the published 0.8.0.
- Preserve the FrameGauge brand, settings and autoload identifier.
- Omit generated UID and import sidecars from the addon ZIP to preserve locally generated identifiers on upgrades.

## 0.9.10 — Regression hardening

- Validate saved report structure and skip malformed spike records.
- Reject incomplete frame CSV data instead of drawing a partial timeline.
- Ignore invalid local FPS target and color settings; guard non-finite capture parameters and enforce the recorder frame cap.

## 0.9.9 — Background hardware sampling

- Move Windows RAM, process launch and checkpoint polling off the HUD thread.
- Single bounded worker mailbox; no queued samples, discard cancelled results.
- Lower priority PowerShell and longer refresh interval.
- Retain the 0.9.8 counter queries and diagnostics.

## 0.9.8 — Windows diagnostic candidate

- Collect working set before WMI queries; publish incremental local results.
- Report worker status and counter errors in Godot Output and HUD tooltips.
- Preserve opt-in and debug-only behavior; Windows validation pending.

## 0.9.7 — HUD efficiency

- Native ring-buffer slicing and shared statistics snapshots.
- Batch adjacent same-color graph segments; preserve every sample and threshold.
- Avoid redundant color updates and idle recorder dispatch.
- No new network or native dependencies.

## 0.9.6 — Clean installation and lifecycle hotfix

- Recognize Godot resource UID autoload paths when disabling or re-enabling FrameGauge.
- Regression checks for installation, dock settings, mouse capture, HUD bounds and auto-stop recording.

## 0.9.5 — Stability & recording efficiency

- Incremental bounded benchmark preview preserves peak frame times.
- Skip contextual counter collection for spikes outside the retained top 100.
- Keep opt-in render timing active during recordings with hidden HUD.
- Publish summary only after successful CSV export; neutral color for unavailable 1% low.
- No MCP or network integration.

## 0.9.4 — Advanced Profiler

- Clickable elapsed-time timeline, peak preservation and retained spike inspection.
- Heuristic timing clues with explicit uncertainty.
- Compare five metrics and flag environment differences.
- Local HTML and plain-text AI reports.

## 0.9.3 — Hardware monitoring candidate

- Experimental opt-in Windows host CPU and busiest GPU engine via local PowerShell/WMI, debug only; no network. Actual Windows sampling not yet validated.
- Process resident RAM on Linux, experimental on Windows. 25 HUD metrics.
- Attach latest host sample and age to spike reports when available.
- Preserve English-only UI, addon path and prior preferences.

## 0.9.2 — English UI and folder migration

- English-only plugin interface, isolated from host-game automatic translations.
- Removed the old HUD language selector and Russian dictionary.
- Renamed the addon folder to `addons/framegauge`; legacy settings, autoload and local report compatibility retained.
- Upgrading requires disabling and removing the old addon directory before installing the new one.

## 0.9.1 — Neutral UI

- Independent neutral runtime theme; six sidebar pages.
- Target-FPS color states on HUD and graphs, persisted with settings.
- Session history, report preview and two-session comparison.
- Benchmark graph, updated editor dock styling.


## 0.9.0 — local diagnostics candidate

- Opt-in benchmark recorder with countdown, duration and spike threshold.
- Capture independent of HUD visibility; bounded spike retention and frame history.
- Local per-session CSV and JSON reports for offline analysis.
- No network services or AI API. Windows utilization remains unavailable.

## 0.8.0 — first public beta candidate
- Clarified installation paths and troubleshooting for nested addons folders.
- Added release packaging metadata, store submission instructions and release notes.
- Runtime algorithms and demo gameplay unchanged from 0.7.1; editor version label updated.
- Prior 0.7.1 manually tested in a Windows 3D game; 0.8.0 engine and CI checks remain pending.

## 0.7.1 — release candidate
- Correct editor hint for render timing.
- Preserve unknown local configuration keys on save.
- Extend graphical smoke test for re-bound shortcut and config compatibility.
- Pin engine validation to Godot 4.7.2; selectable renderer.
- Add Windows validation launcher and CI for Windows and Linux; release archives can be reproduced.
- No engine validation has been run in the build container.

## 0.7.0 — stabilization candidate
- Prefix all script preload aliases with FG to avoid native-class name conflicts.
- Linux host CPU counters retain integer precision; reject invalid deltas.
- Avoid unnecessary resets when HUD visibility is unchanged; refresh host counters after metric selection.
- Restore demo FPS/VSync on exit; keep unavailable HUD controls disabled after tests; check actual uncapped state.
- Add isolated validation runner, fifth unit test, graphical HUD smoke scene and GitHub Actions workflow.
- All 24 metrics and existing features remain free; engine and CI runs pending.

## 0.6.2 Hotfix 1
- Fix native Shortcut class collision.

## 0.6.2 — settings candidate
- Complete runtime settings: Appearance, Metrics, Controls, Advanced.
- Rebind menu shortcut locally or set project defaults in the editor Controls tab.
- Reject reserved combinations; retain Alt+F9 default.
- Live refresh rate, graph and sample windows, render timing opt-in.
- Apply / Save & close / Cancel; restore settings after cancellation; input shield for GUI clicks.
- Physics and benchmark algorithms unchanged. Godot runtime verification pending.

## 0.6.1 — usability candidate
- Visible HUD Settings and demo-lab shortcut; Alt+F9 opens even with hidden HUD.
- Quick size presets, corner/layout controls and runtime metric selection.
- Save local appearance, layout and metric selection; reset to project defaults.
- Editor opens Style first and provides quick size presets.
- Physics and benchmark algorithms unchanged. Engine verification pending.

## 0.6.0 — beta candidate
- FrameGauge brand and SVG icon; PFT Studio remains publisher.
- Preserves addon path, autoload, settings, debugger protocol and appearance config.
- Guards A/B when runtime is unavailable or FPS cap is enabled.
- Rejects non-finite locally saved appearance values.
- Corrected documentation and added validation runner and release checklist.
- All existing features remain free. Engine and GUI validation pending.

## 0.5.0
- Appearance panel, live size/background/overall opacity, compact UI.

## 0.4.0
- 24 individual metrics, layouts and presets.

## 0.3.0
- Editor dock, live debug data, workload presets and 60-second test.
