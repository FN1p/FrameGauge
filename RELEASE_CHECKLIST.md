# FrameGauge 0.9.11 — release gates

Status: candidate, not approved for public release. Check only with evidence.

- [x] Source reference, preload alias and metric mapping checks.
- [x] Linux: Godot 4.7.2 editor import and all script parser checks.
- [x] Linux: all ten GDScript unit tests pass.
- [x] Linux / Compatibility / llvmpipe: graphical runtime smoke test and both demo scenes launch.
- [x] English-only runtime HUD and navigation under Russian locale.
- [x] History analyzer: timeline selection, retained context, HTML/text exports, comparison.
- [x] Bounded preview and hidden recording render timing tests.
- [ ] Mobile and Forward+ actual Vulkan testing (environment fell back to Compatibility).
- [x] Linux clean project enable, disable and re-enable; UID ownership.
- [ ] Upgrade old addon without losing project/local config.
- [ ] F5: 25 metrics, all layouts, custom selection, shortcut capture/rebind/conflicts.
- [ ] Settings: preview, Apply, Save & close, Cancel/Esc, restart persistence.
- [ ] Scale 40/75/200%, background 0/50/100%, opacity 35/100%, all corners and drag; 1080p/1440p/4K.
- [ ] Forward+, Mobile, Compatibility; 2D/3D; unavailable counters shown as N/A.
- [ ] Windows and Linux; debug/release export; headless disabled.
- [ ] Editor telemetry, stale session clearing and HUD hide/reopen.
- [ ] Repeat A/B five times uncapped; report median and range; test active workload separately.
- [ ] 60-second workload, cancellation and rerun.
- [ ] Real screenshots; publisher approves name and license.
- [ ] Publish GitHub release and Asset Store listing only after relevant gates; disclose AI assistance.


0.9.0 adds opt-in local benchmark capture, spike diagnostics and CSV/JSON reports. Verify on Windows before submitting this update.

- [ ] Windows: opt-in counters match expected Task Manager/WMI values; verify no lingering child process or temporary JSON after hiding HUD/closing.
- [ ] Measure opt-in worker overhead and review store submission requirements for external process usage.

- [x] Background mailbox: simulated 120 ms query does not block polling; cancelled results discarded.
- [ ] Windows 0.9.11: hardware counters, HUD refresh timing, and repeatable A/B with hardware counters off/on.

- [x] Regression tests for malformed JSON, truncated CSV, invalid saved settings, and the 250,000-frame recorder limit.
