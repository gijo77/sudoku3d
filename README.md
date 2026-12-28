# Sudoku 3D

Offline 3D Sudoku for Android, built with Godot 4 (GDScript, Mobile renderer).
Package: `com.aitechplay.sudoku3d`. No internet permission, ads, analytics or accounts.

## Status
- [x] Milestone 1: logic and tests
- [x] Milestone 2: 2D playable prototype
- [x] Milestone 3: 3D board, orbit camera, animations
- [x] Milestone 4: menus, daily puzzle, stats, settings, autosave/resume, pause/win/lose, safe area, back button
- [x] Milestone 5: audio, themes, quality setting, 3D Cube Sudoku (4x4x4)
- [x] Milestone 6: Android export preset, scripts, store assets and release checklist (build itself needs setup, see below)

## Run the tests
Requires Godot 4.7+ (installed at `~/Applications/Godot.app`, or set `GODOT=/path/to/godot`).

    ./scripts_tools/run_tests.sh

Test files live in `tests/test_*.gd`; every `test_*` method is run by `tests/run_tests.gd`.

## Logic (`scripts/logic/`)
- `solver.gd`: validator, conflict finder, MRV backtracking solver, solution counter, hints
- `generator.gd`: seeded generator; clues are removed only while the solution stays unique
- `daily.gd`: date-seeded daily puzzle (Mon/Tue Easy, Wed/Thu Medium, Fri/Sat Hard, Sun Expert)

## Play (3D by default; scenes/game_2d.tscn is the 2D fallback)
Open the project in Godot and press F5, or run:

    ~/Applications/Godot.app/Contents/MacOS/Godot --path .

Desktop shortcuts: 1-9 enter a digit, Backspace erase, arrows move, N notes, Z undo, H hint.

`scripts/game/game_model.gd` holds all game rules (shared by the future 3D view).

## 3D controls
Drag = rotate slightly, pinch (or mouse wheel / trackpad pinch) = zoom, double tap = reset view, tap = select a cell
(ray/plane picking). Screenshot helper: `godot --path . --write-movie out.png -- --demo` (add `--win` for the celebration).
3D code lives in `scripts/board3d/`.

## App flow (M4)
Splash -> Main menu (Continue / New Game / Daily Puzzle / Statistics / Settings) -> Difficulty -> Game
(pause, win, lose overlays). Autoload singletons live in `autoload/` (Settings, Stats, SaveGame, Nav, ThemeManager,
AdsHook - the AdMob hook is a disabled no-op). The game autosaves after every move and when the app loses focus;
Android back button / Esc pauses in-game and goes back in menus. Data is stored in Godot's `user://` folder
(settings.cfg, stats.json, savegame.json).

## Audio, themes, Cube Sudoku (M5)
- Audio is generated, original and CC0: `python3 scripts_tools/generate_audio.py` rewrites `assets/audio/`.
  `autoload/audio.gd` plays SFX (pooled) and the music loop, honouring the Sound / Music settings.
- Themes (Light, Dark, Ocean, Forest, Sunset) are palettes in `autoload/theme_manager.gd` and colour the UI and the 3D tiles.
- Settings -> "High quality graphics" toggles shadows and anti-aliasing for slower phones.
- Bonus mode **Cube Sudoku**: a 4x4x4 cube, digits 1-4. Each of the 4 layers is a 4x4 Sudoku (rows, columns, 2x2 boxes)
  and every vertical pillar contains 1-4 once. Logic: `scripts/logic/cube_sudoku.gd`; view: `scripts/board3d/cube_board_view.gd`.
  `GameModel` is shared by both modes through a small "rules" adapter. Drag to rotate (lower the camera to see the layers).
- Screenshot helpers (dev only): `-- --demo`, `--cube`, `--dark`, `--win`, `--top` after `--write-movie`.

## Rewards and restyled UI (v1.1.0)
- `scripts/game/rewards_data.gd` (unit-tested in `tests/test_rewards.gd`): XP per game, ranks, six medals with
  Bronze / Silver / Gold tiers, and rank-gated themes (Ocean rank 3, Forest rank 6, Sunset rank 10).
  Stored locally in `user://rewards.json` through the `Rewards` autoload. No currency, no purchases, no network.
- `scenes/rewards.tscn`: rank ring, 7-day daily streak, medals grid and theme unlocks. The win overlay shows XP, rank-up, new medals.
- `scripts/ui/glyph_icon.gd`: all icons and medals are drawn in code (no image files). Buttons use a raised-plate style (lip + shadow) from `ThemeManager.make_box`.
- Settings has a Privacy policy button and a theme picker that locks themes by rank.

## Neon Lattice UI (v1.2.0)
Futuristic restyle of every screen, following the "Sudoku 3D Neon UI" design canvas.
- `autoload/theme_manager.gd`: neon palettes (Dark is the default; Light, Ocean, Forest, Sunset keep their rank gates),
  glass panels (`glass()`), glowing fills (`fill()`, `style_primary()`), and fonts. Fonts load from
  `assets/fonts/BricolageGrotesque.ttf` (display and HUD) and `Figtree.ttf` (body text and the 3D tile
  digits) when present, otherwise the engine font is used. Both are variable TTFs from Google Fonts
  (SIL Open Font License 1.1; licence texts in `assets/fonts/OFL-*.txt`, also packed into the app).
- `scripts/ui/ui_kit.gd`: headers, cards, chips, switches, segmented controls, stat tiles and the bottom nav dock.
  `lattice.gd` (grid background + glows), `ring.gd`, `bar.gd`, `iso_art.gd` (menu logo, splash cube) draw in code.
- 3D board: emissive selected tile and player digits, glowing box dividers and rim, bloom when High quality is on.
- Screenshot flags for the game scene: `--demo` plus `--pause`, `--lose`, `--win` or `--cube`.

## Butter Pop UI (v1.4.0)
- New default look **Butter Pop** (theme key `pop`): butter-yellow ground, white panels with thick ink
  outlines and hard offset shadows, lime for the main action and active tab, ink-black selected tile.
  **Midnight Pop** (`pop_dark`) is its dark twin. Both are free; the Neon themes stay selectable.
- Driven by the palette's `"style": "pop"`: `ThemeManager.glass()` / `fill()` return flat outlined boxes,
  `ThemeManager.tint()` gives opaque tints (so the hard shadow never shows through), and
  `action_color()` / `action_ink()` colour primary buttons. The lattice grid, glows and 3D bloom are off.
- Settings moves existing players to Butter Pop once (`look` = 2); they can switch back in Settings.

## More modes, helpers and languages (v1.5.0)
- **Modes:** Killer, Diagonal and Mini 6 × 6 (`scripts/logic/variant.gd`: one rules adapter, solver and generator for all three; `scripts/board3d/variant_board_view.gd` draws dashed cages with sums and lilac diagonals). Extreme level for every mode. Stats keys: Classic 0–4, Cube 10–14, Killer 20–24, Diagonal 30–34, 6 × 6 40–44.
- **Daily archive** (`scenes/archive.tscn`): play past days. They count for the calendar and the monthly badge (20 dailies in a month), not the streak. **Weekly challenge:** one Expert puzzle per ISO week (`Daily.weekly_puzzle`), +100 XP.
- **Helpers:** Auto-notes, smart hints that explain the step (`GameModel.hint_info`), digit lock (long-press a number), optional mistake limit (relaxed mode), first-run tutorial and How to play (`scripts/ui/how_to_play.gd`).
- **Accessibility:** large text (`UI.text_size`), the colour-blind safe "Clear" theme (Okabe-Ito colours), left-handed layout, tablet content width (`UI.MAX_CONTENT_W`), haptics on completion and loss.
- **Languages:** English plus es, pt, de, fr, it, id. Edit `scripts_tools/i18n/translations.py`, then run `python3 scripts_tools/i18n/make_translations.py` (checks placeholders and that every `tr()` key is translated) and re-import. Labels translate automatically; format strings use `tr("...") % args`. Screenshots in a language: `-- --lang de`.
- **Rating prompt:** after 3 wins, once more at 15 if "Not now"; opens the Play Store page. Never tied to rewards.
- **Store:** `store/store_listing.md` (keyword title, descriptions, 6 translated listings, release notes), `store/review_replies.md`, promo video via `scripts_tools/make_promo_video.sh`.

## Google Play Games (v1.3.0)
Optional online layer; the game stays fully playable offline and on desktop every call is a no-op.
- Plugin: `addons/GodotPlayGameServices` (godot-sdk-integrations v3.4.0, MIT), enabled in `project.godot`.
- `autoload/play_games.gd` (`PlayGames`): sign-in, unlocks an achievement per earned medal tier, submits best
  times (ms) and total XP to leaderboards, and backs up stats + rewards to Saved Games after every finished game.
- `scripts/game/cloud_save.gd` (tests in `tests/test_cloud_save.gd`): payload + merge that keeps the better value of
  every field, so restoring on another phone never loses progress.
- IDs from Play Console go in `scripts/game/play_games_ids.gd`; empty IDs are skipped. Setup steps, achievement and
  leaderboard lists: `store/PLAY_GAMES_SETUP.md`. The Rewards screen shows a Play Games card on Android.
- Adds the INTERNET permission (used only by Play Games); the privacy policy covers it.

## Trimmed Android engine (v1.6.1)
The release presets link a smaller Godot 4.7.2 engine built from source without the parts the game
never uses (XR, navigation, physics, CSG/GridMap, networking, video and most image/audio codecs, the
advanced text server and its ICU data; see `scripts_tools/engine/custom.py`). The Android engine library
drops from about 71 MB to 43 MB (arm64), and the AAB from 53.9 MB to 32.9 MB.
- One-time setup and the build itself: `scripts_tools/build_engine.sh` (header lists the commands). It
  compiles arm64 and armv7 and swaps the engine inside `android/build/libs/release/godot-lib.template_release.aar`.
- The official engine is kept next to it as `godot-lib.template_release.aar.stock`; copy it back to undo.
- Re-run the script after reinstalling the Android build template (that restores the stock engine), and
  re-check `custom.py` if the game starts using a removed feature (for example physics bodies or JPG images).

## Android build and release (M6)
Package `com.aitechplay.sudoku3d`, min SDK 24, target SDK 36, portrait, INTERNET (Play Games only) + VIBRATE, arm64 + armv7 (debug also x86_64).
Presets are in `export_presets.cfg`: **Android Debug APK** and **Android Release AAB** (Gradle build).

1. **Toolchain (once):** `scripts_tools/setup_android.sh` installs/checks, asking before each large download:
   Godot export templates (~1 GB), JDK 17 (~190 MB), Android SDK packages (build-tools 35.0.1, platform 35/36, CMake, NDK r28b ~1.5 GB),
   sets the Godot editor Java/SDK paths, installs the Gradle build template into `android/build`, and creates a debug keystore.
   Use `--yes` to skip prompts or `--skip-ndk` to skip the NDK.
2. **Debug APK + device:** `scripts_tools/export_debug.sh`, then `scripts_tools/run_adb.sh install` and `launch`
   (`logs`, `gfx` for frame stats, `shot` for screenshots).
3. **Release keystore (once):** `scripts_tools/make_keystore.sh` creates `~/sudoku3d-keystore/release.keystore` and `keystore.env`
   (outside the repo; `*.keystore`/`*.jks` are also gitignored). **Back it up. Never commit it.**
4. **Signed AAB:** bump `version/code` in `export_presets.cfg`, then `scripts_tools/export_release.sh` -> `build/sudoku3d-release.aab`.
5. **Play Console:** follow `store/RELEASE_CHECKLIST.md`. Listing text: `store/store_listing.md`; privacy policy template:
   `store/privacy_policy.md`; graphics: `store/icon_512.png`, `store/feature_graphic_1024x500.png`, `store/screenshots/`
   (regenerate with `scripts_tools/make_store_assets.sh`).
