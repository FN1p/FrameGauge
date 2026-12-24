# FrameGauge 1.0 — Release Candidate 2

**A clearer way to find the frame that slowed your game down.** Free, open source, MIT-licensed. No accounts, subscriptions or cloud services.

> Preview release, not final 1.0 Stable. Existing stable-engine support stays at Godot 4.7.2 and 4.8.

![Frame-time spike inspection in the bundled demo](https://raw.githubusercontent.com/FN1p/FrameGauge/release/1.0.0-rc.2/docs/media/01-benchmark-controlled-spike.png)

## What's new since 0.9.11 Beta

- Dedicated editor workspace for recordings, timelines and slow frames.
- Compare two recordings before and after an optimization; warnings for mismatched capture settings.
- Inspect individual spikes with context, export reports, and open the recording folder.
- Safer CSV ingestion: damaged frame data no longer produces a misleading timeline.
- Captures now include actual viewport size, FPS cap and VSync settings.
- Fixed editor dock cleanup on Godot 4.8; preserves old settings and recording history.

![Comparison dialog with two real short test recordings](https://raw.githubusercontent.com/FN1p/FrameGauge/release/1.0.0-rc.2/docs/media/03-compare-two-recordings.png)

The demo spike was deliberately injected. The comparison screenshot uses the real workspace control in a native test harness (not a full editor screenshot).

## Compatibility & testing

| Platform | Result |
| --- | --- |
| Windows 4.7.2 / 4.8 | Native editor, debug, release export and upgrade verified |
| Linux 4.7.2 / 4.8 | WSL2 headless import and unit tests passed |
| Linux desktop / macOS | Native graphical validation pending |
| Godot 4.9 dev | Not targeted |

- 1,086 stress assertions passed against RC1's capture runtime; RC2 additionally fixes editor docking and version labels.
- 320 RC2 installation, migration and export checks passed on Windows.
- Real 3D game regression: 15/15 gameplay process runs passed (old addon, new addon, no addon, active capture, and host/guest ENet loopback).
- The HUD is **off in release builds by default**. Windows host counters are experimental and opt-in. The checks do not guarantee every project or platform is regression-free.

## Install / update

1. Download **FrameGauge_1.0.0-rc.2_addon.zip** below.
2. If upgrading, stop the game, disable the old plugin and close Godot.
3. Extract into your game directory (beside project.godot). It includes addons/pft_benchmark.
4. Open Godot → Project Settings → Plugins → enable **FrameGauge Free**.
5. Run a debug build. **F9** toggles the HUD; **Alt+F9** opens settings.

Do not copy the demo project.godot into your project. To uninstall, disable the plugin before removing its folder. The original autoload name and local preference keys are retained.

[Documentation](https://github.com/FN1p/FrameGauge/tree/release/1.0.0-rc.2#readme) · [Report a bug](https://github.com/FN1p/FrameGauge/issues) · [Previous beta](https://github.com/FN1p/FrameGauge/releases/tag/v0.9.11-beta)

Built by **PFT Studio**.
