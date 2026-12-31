# Dead Signal (Godot 4.4.1 — Android APK First)

Native **Godot 4.4.1 (GDScript)** 3D tactical PvE extraction shooter built for locked 60 FPS on mid-range Android devices with **zero manual Godot Editor steps required** for CI builds.

## Key Architecture & Fixes
- **Zero-Allocation Mobile Rendering:** `gl_compatibility` (OpenGL ES 3.0), `sensor_landscape`, `canvas_items`/`expand`, `physics_interpolation=true`, `MultiMeshInstance3D` map props, and pre-allocated tracer/spark pools (`PoolManager.gd`).
- **Fix 1 — Zero-Latency Native Gyroscope (`GyroController.gd`):** Polls `Input.get_gyroscope()` directly inside `_process(delta)` with `0.012 rad/s` deadzone, zero sluggish smoothing, `SCREEN_LANDSCAPE` / `SCREEN_REVERSE_LANDSCAPE` axis flipping, and live telemetry readout in Settings.
- **Fix 2 — Unified Theme (`TacticalTheme.gd`):** Deep Obsidian (`#0B0F14`), Gunmetal (`#141C26`), Tactical Amber (`#F5A623`), and Signal Cyan (`#22D3EE`) applied consistently across every menu, button, and slider.
- **Fix 3 — 1:1 Correlated Layout Editor (`HudLayoutManager.gd`):** Single source of truth `apply_layout_to_control()` shared by both `LayoutEditor.gd` and `MatchHUD.gd` with normalized safe-area coordinates, 2/3/4-Finger Claw presets, and Base64 share codes.
- **Fix 4 — Real Jump (`PlayerController.gd`):** `CharacterBody3D` gravity (`24.0`), jump impulse (`8.2`), Coyote Time (`0.12s`), Jump Buffer (`0.12s`), and instant touch trigger.
- **Fix 5 — Grounded Crouch & Prone:** `RigRoot.position.y == 0.0` invariant, dynamic floor-anchored `CapsuleShape3D`, upward `ShapeCast3D` ceiling check (`LOW CEILING`), and full articulated knee/ankle/spine/neck poses.
- **Fix 6 — True Peek Left/Right:** Articulated waist lean (`LowerSpinePivot` 14° + `UpperChestPivot` 10° + `HeadPivot` counter-roll 8°) + local `SpringArm3D` lateral camera offset. Never rotates or tilts the world in TPP.
- **Articulated Rigs & Enemies:** Full multi-joint humanoid skeleton (`CharacterRig.gd`), 5 modular multi-part weapons (`WeaponModel.gd`), procedural animations (`CharacterAnimator.gd`), and articulated `Echo Stalker`, `Tunnel Lurker`, and `Security Patrol Drone` (`EnemyRig.gd`).
- **Native Zero-Internet LAN Co-op (`NetworkManager.gd`):** `ENetMultiplayerPeer` (port `7777`) + `PacketPeerUDP` LAN auto-discovery (port `7778`).

## Automated Android APK Build (Zero PC Needed)
Every push to `main` runs [`.github/workflows/build-godot-apk.yml`](.github/workflows/build-godot-apk.yml):
1. Installs pinned **Godot `4.4.1-stable`** and export templates (cached).
2. Generates a debug keystore and writes `$HOME/.config/godot/editor_settings-4.4.tres` with absolute paths.
3. Runs headless import and GDScript parse validation.
4. Exports a signed `build/DeadSignal-debug.apk`, verifies with `apksigner verify`, and uploads the artifact **`DeadSignal-Android-APK`**.