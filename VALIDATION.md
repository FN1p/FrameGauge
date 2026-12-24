# FrameGauge 1.0.0-rc.1 — release gate (Windows)

Local candidate, not published. Core checks: full source/parse and 13 headless unit scripts passed on Windows Godot 4.7.2 and 4.8; after the comparison dialog fix both engines re-tested the affected analyzer and workspace scripts and native dialog. Native 4.8 RTX 4060 smoke: Compatibility, Forward+, Mobile; both normal settings/recording and 130 ms deliberate-stall graph inspection passed (fresh profiles per renderer; initial reused-profile shortcut fixture failed correctly because shortcut was already set, then passed in clean profiles). Godot 4.7.2 native Compatibility smoke passed.

60-second isolated Windows Forward+ callback recording: 124096 recorded/reference callbacks, duration 60000.215 ms; independently sampled wall time 60343.703 ms including synchronous finish/export, mean 2068.259 vs 2056.486 callback FPS (0.57% difference). The 5 paired 2-second static HUD A/B trials had median +0.01035 ms, range -0.01804 to +0.02888 ms. These are private-desktop callback timings, NOT displayed game FPS or proof of GPU overhead. Real interactive 1080p and hardware-counter overhead require additional tests.

Regression proved: corrupted CSV with same row count previously accepted; after fix rejected without losing valid summary. Comparison window measured 480 x 365 inside 1100 x 700, OK button visible. Actual screenshots and logs in `verification` (local only; excluded from release archives).

Linux WSL2 / Ubuntu, official Godot 4.7.2: clean import, parser and all 13 headless unit scripts passed. No Linux GUI test. Godot 4.8 Linux download failed with connection reset; no test result for it.

Before stable 1.0: verify 4.8 Linux and native macOS (new candidate not yet tested on them), test interactive uncapped scene performance and Windows host counter overhead/export, review usability and publish only after approval. Previous 0.9.11 Windows migration/export tests are not evidence of this RC's export. No 4.9 use.

Stress extension (2026-12-24): 1,086 assertions passed in Windows Godot 4.8, including 750,000 cap samples and a 90-second native high-object workload. See STRESS_TEST.md. The addon code is unchanged by the stress pass.

## RC2 release gate, 2026-12-24
The Linux 4.8 headless import originally exposed a real leaked legacy EditorDock wrapper on editor shutdown. Isolated variants with no addon and plugin disabled were clean; the enabled plugin consistently leaked a DPITexture/EditorDock/Object/Image. Freeing the legacy control or replacing the settings dock alone was insufficient. RC2 explicitly owns native settings and main-screen docks on 4.8 and preserves the 4.7.2 legacy path. The final strict Ubuntu WSL2 Godot 4.8 gate passed (clean import, all parser checks and 15 unit scripts, no suppressed leak warning). Native Windows editor tests verified the large workspace is visible and removed on disable; all 92 lifecycle assertions passed, including a conflicting autoload. Earlier direct-child-only test on 4.8 was a test-harness mistake (legacy main screen was reparented), corrected by locating the workspace by script in the actual editor tree.

Migration from 0.8.0 and 0.9.11 to the exact RC2 addon package passed on both 4.7.2 and 4.8 Windows with byte-identical local preferences; old 0.9.11 actual recording reopened. Windows actual debug-default, release-default and release-opt-in EXEs passed both versions: HUD disabled by default in production, opt-in and debug captures and reports verified. Total 228 migration/export checks; actual template fingerprints and output EXE hashes retained locally. Official 4.8 Windows binaries extracted by bounded HTTP byte ranges from the official Godot export template archive, CRC validated and version.txt checked before export; full template ZIP was not downloaded, and engine version was verified at runtime. Previous 4.7.2 matching templates also verified. See verified logs under `verification/release-gate` (not distributed in addon).

macOS native testing and Linux actual desktop graphical test remain pending. Prepared macOS CI workflow is not run. 1.0.0-rc.2 is a public RC candidate, not final 1.0 Stable. No publication or changes to game projects have been performed.

## Real-game compatibility extension

15/15 native Windows gameplay process runs on Godot 4.8 Forward+ passed: old addon, exact RC2 ZIP and no addon (four cases each), active recording (337 measured callbacks) and two ENet loopback clients with physical cargo. Four imports passed. No crashes/script errors. Isolated game copy and save profiles; original game unchanged. Full physical-PC/Steam and macOS/Linux desktop tests pending.
