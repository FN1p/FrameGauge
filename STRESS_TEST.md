# FrameGauge 1.0.0-rc.1 — stress test 2026-12-24

Environment: Windows, Godot 4.8 Stable Steam, RTX 4060, isolated process desktop and temporary project/user data. Original addon code was not modified. No user-facing game sessions, API calls or publication.

| Test | Result |
|---|---|
| Recorder cap and report integrity | 3 × 250,000 synthetic samples; 4,717 calculated spikes/session; correct largest 100 events, exact duration/FPS, full CSV reload and export; 100 malformed/valid report probes; 136 checks passed. |
| Native 3D demo | 1,024 RigidBody3D and 1,600 additional render-only MeshInstance3D objects; 120 UI open/close + input lock and countdown cancellation cycles; 12 short sessions and one 90.00461s recording. 673 checks passed. |
| Long capture | 10,314 recorded callbacks and 10,314 independently counted callbacks; all 29 deliberately introduced 115ms hitches captured; 120 HUD switches; all 13 filesets reload and export. 114.59 callback FPS at capped 120, not a visible-game performance rating. |
| History pressure | 150 valid sessions plus 50 malformed summaries; latest 100 valid shown; 24 refresh/compare cycles, selection retention and deleted selection recovery; median refresh 12.435ms, max 15.706ms; 249 checks passed. |
| Windows opt-in hardware worker | Actual RAM, CPU and GPU checkpoint obtained; 12 cancel cycles plus shutdown; 13 observed worker PIDs all terminated; no temp JSON leftovers; longest asynchronous poll 1.186ms. 28 checks passed. |

**Total: 1,086 assertions, 0 failures.** No observed hang/crash in these scenarios. Memory: engine node count 5,147 throughout native run, resource count 16 unchanged. Engine static allocation rose from 116,931,273 bytes at warmed baseline to 118,252,221 bytes at completion, then stayed approximately flat throughout the long phase. External process private bytes median in first/last 10 seconds of the long phase: 1,234.74 / 1,234.04 MiB; working set 909.02 / 909.57 MiB. No progressive growth observed; finite test is not a proof of leak absence.

The stress harnesses are in `tests`: `test_stress_recorder.gd`, `test_stress_history.gd`, `stress_windows_worker.gd` (explicit Windows opt-in), `stress_runtime_smoke.tscn` and companion script. Run in an isolated test project/profile because tests create and delete their own report fixtures. Repeat scripts and raw logs in `verification/stress` are excluded from published candidate archives. Test helper sampled only its own Windows process. Actual visible game A/B, 4.8 Linux and macOS release gates still remain; no 4.9 use.
