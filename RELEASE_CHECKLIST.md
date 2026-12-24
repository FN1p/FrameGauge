# FrameGauge 1.0.0-rc.2 — pre-publication gates

- [x] Actual packaged addon ZIP installed, enabled/disabled/re-enabled three times; conflicting autoload preserved (92 assertions on Windows 4.7.2 and 4.8, real editor; FrameGauge main screen visible).
- [x] Updates 0.8.0 → RC2 and 0.9.11 → RC2 on both Windows versions; preferences byte-identical and real old CSV readable after upgrade.
- [x] Actual debug-template EXE, release-template EXE with HUD off by default, release-template EXE with explicit HUD opt-in on both 4.7.2 and 4.8 (capture and report readback also verified). 228 total migration/export assertions across both versions.
- [x] Linux 4.8 official engine in Ubuntu WSL2: clean headless import with no previous EditorDock/RID leak, parser and all 15 `test_*.gd` scripts passed. Previous Linux 4.7.2 headless pass is from RC1, before the editor-only dock change.
- [x] Existing stress evidence: 1,086 assertions on RC1's capture runtime; RC2 only changes editor dock lifecycle and version labels.
- [x] ZIP contents, MIT license, installation/upgrade notes and local release listing draft prepared. Nothing published.
- [ ] Native macOS Apple Silicon UI and recording test; CI workflow prepared but not run.
- [ ] Native Linux desktop GUI, interactive visible-game A/B and automatic Godot Asset Store update acceptance. Do not promise full platform support before those are checked.
- [ ] Publisher approval for public release candidate. Keep marked unstable; 1.0 Stable remains gated on pending desktop/platform checks.

No Godot 4.9 use.
