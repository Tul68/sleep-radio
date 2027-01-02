# Sleep Radio（睡眠电台）

A calm internet radio for Gizlet OS handhelds, built for personal bedtime listening. Pick a station from **Relax** or **Stations**, set a fade-out sleep timer, and press FN → "Home, keep playing" to let the sound continue on the home screen.

Confirmed first scope (2027-01-01): two station groups with curated public streams plus custom stream URLs, a sleep timer (off / 15 / 30 / 45 / 60 / 90 min), remembered last station, graceful offline/error handling, and background audio through Gizlet OS's media session. GitHub Store release route, public repository `Tul68/sleep-radio`, Store key `github.com/tul68/sleep-radio`, package id `io.github.tul68.sleep-radio`, MIT license.

Second scope (2027-01-02, `0.2.0`), after a real 720×480 handheld photo showed the app title collapsing into a vertical column: responsive layouts from the actual window size, an offline directory of 65 public streams with keyword/tag search, favorites and recently played views, custom timer minutes / snooze / adjustable fade-out, and a settings + diagnostics sheet.

Third scope (2027-01-02, `0.3.0`), benchmarked against ChunLei-FM and the author's ChunLei-inspired `mengshu-shuffle`: **165** probed offline streams with up to six real backup lines each, automatic line failover and mid-stream recovery with visible status, three low-light themes, six preset slots, backup export/import and M3U playlist import, and a Start main menu. ChunLei features that need Android APIs (real FFT spectrum, notification console, launcher icon swapping, location-based tuning) or a different runner (GStreamer buffering tiers, recording) are deliberately out of scope; see [ASSETS.md](ASSETS.md) and the project log. No local music library, accounts, remote search API, equalizer or sleep stats.

Fourth scope (2027-01-02, `0.4.0`), after benchmarking Gizlet OS's own runtime and GitHub's audio visualizers: **32-band / 30 fps audio-responsive visualizer** with three looks (bars, aurora rings, orbit), theme-aware palettes, an optional GLES3 fragment shader for the aurora look and a Canvas fallback, plus a persisted on/off/style setting. This is deliberately **audio-responsive animation, not a real FFT**: the runner's `xyz.luan/audioplayers` plugin only exposes transport controls, and its GStreamer bus discards `GST_MESSAGE_ELEMENT`, so `spectrum` messages cannot reach Dart without patching `gizlet/flutter-pi`. `SpectrumSource` is the seam for a later native FFT source (Dart FFI to a PipeWire monitor + PFFFT/kissfft, or a runner-side `spectrum` bypass); the diagnostics sheet always states which source is live. ChunLei-FM's real 16-band FFT needs Media3's PCM bypass, and Milkdrop/projectM-class effects need render-to-texture feedback that Flutter's `FragmentShader` does not offer.

There is no browser (`wasm32-unknown-emscripten`) package: playback uses flutter-pi's GStreamer-backed `xyz.luan/audioplayers` protocol, which has no equivalent in the sandboxed gizlet.io web player. The desktop/web target provides a UI preview only; audio playback is verified on Gizlet OS handhelds.

## Controls

Gizlet buttons are read through `gizlet_device_input` v2.4.0 via `GizletInputScope`; never swap `GIZLET_SWAP_AB` in the app.

| Button | Action |
| --- | --- |
| D-pad | Move focus between tabs, station rows, timer options, directory results and the on-screen keyboard |
| A | Play / pause the focused station, confirm, or add the highlighted directory result |
| B | Stop playback, go back from a sheet, or exit to the Launcher |
| X | Open the sleep timer |
| Y | Favorite the focused station; on a focused custom station, delete it |
| L / R | Cycle views: Relax → Stations → Favorites → Recent |
| Select | Mute / unmute; in Search, switch between keyboard and results |
| Start | Open the main menu (search, presets, backup, themes, settings) |

Desktop native fallback uses device-input's default keys (arrows/WASD, Space/Enter/K = A, Backspace/J = B, I = X, U = Y, Q = L, E = R, O = Select, P = Start). System volume keys work on Gizlet OS while playing.

Inside **Search**: L/R cycle tags, X clears the keyword, Y picks the group a station is added to, Start toggles "this group only", Select switches focus region, B returns. Inside **Settings**: L/R adjust volume, X cycles the fade-out length, Y toggles resume-on-start, Start cycles the language, Select cycles the visualizer, B returns. Inside **Presets**: A plays the focused slot, Y stores the current station, X clears it, B returns. The gear button in the now-playing bar also opens Settings.

The **visualizer** is switched from the Start menu or with Select in Settings, cycling `off → bars → aura → orbit`. Off removes the layer and stops its ticker (zero CPU/GPU cost); the other looks are pure functions of a 30 fps tick and a per-station seed, so they never touch the audio thread and the Store screenshots are reproducible. The aurora look additionally tries `shaders/aurora.frag` via `FragmentProgram.fromAsset` and falls back to Canvas if the runner has no GLES3 runtime-effect support. `RepaintBoundary` keeps it off the station grid's repaint path.

The **Start menu** is the single entry point for directory search, adding a custom station, preset slots, theme switching, backup export/import, M3U import (`GIZLET_SHARED_DIR/playlists/*.m3u|m3u8`, 500-station cap) and settings. Backup is `backup.json` in `GIZLET_SHARED_DIR`; the app falls back to `GIZLET_SAVE_DIR` when the shared directory is missing, per the official shared-downloads rules. Themes are night (default), OLED black and warm amber, all low-light.

**Line failover**: a station's `candidates` are its primary URL plus real SomaFM mirrors / low-bitrate variants from the bundled directory. If a line fails to start within 22 s the next candidate is tried; if a stream drops after starting, the media session stays in the playing state so the FN background permission survives, and up to two recovery rounds re-try the candidates with a short backoff. The now-playing bar shows the current line and recovery count.

## Screen sizes

One package runs on 640×480, 720×480, 720×720, 1024×768 and resized desktop windows. `LayoutMetrics` derives breakpoints from `MediaQuery` size; the header stacks its tab chips onto a second row whenever the title would be squeezed, and all header text is single-line with ellipsis so it can never wrap into a column of characters. `test/layout_test.dart` renders the shell at five sizes on every CI run. Store screenshots stay 4:3 at 1024×768 as required by `check-project.py`.

## Commands

Use Flutter **3.47.0** and set `FLUTTER_SDK` or put `flutter` on `PATH`.

| Command | Does |
| --- | --- |
| `./scripts/dev.sh run` | Runs the keyboard-friendly Chrome UI preview |
| `./scripts/dev.sh build` | Builds the Flutter web app into `build/web/` |
| `./scripts/dev.sh test` | Runs `flutter analyze` and unit tests incl. directory, multi-size layout and visualizer budget tests (`tool/ci.sh` bootstraps Flutter 3.47.0 on ARM64 Linux if needed) |
| `./scripts/dev.sh capture` | Renders the real 1024×768 Store screenshots into `dist/screenshots/` |
| `./scripts/dev.sh package` | Builds and verifies the `aarch64-unknown-linux-gnu` `lite` `.gzl` in `dist/` (ARM64 Linux host or CI) |
| `python tool/generate_directory.py [--probe]` | Refreshes `assets/radio_directory.json` (165 curated streams + backup lines) and `assets/directory_health.json` from SomaFM PLS mirrors, Radio Paradise and the Radio Browser community catalogue; `--probe` re-runs the real HTTP reachability check. CI rejects a release whose shipped streams are not all probed OK |

## Key files

- `gizlet.toml` — Store metadata, background audio flag, controls, and the `flutter-pi` package declaration.
- `assets/radio_directory.json` — 165 offline station entries (name, pinyin, tags, genre, group, URL, bitrate, source, `altUrls`).
- `assets/directory_health.json` — real HTTP probe results for every shipped stream; checked by CI.
- `lib/src/backup.dart`, `lib/src/shared_dir*.dart` — backup codec, M3U parser and `GIZLET_SHARED_DIR` access.
- `lib/src/spectrum_source.dart` — `SpectrumSource` seam, `SpectrumFrame`, procedural 32-band source and visualizer style enum.
- `lib/src/ui/visualizer.dart`, `shaders/aurora.frag` — animated layer (Canvas + optional GLES3 shader) and its fallback.
- `lib/src/ui/menu_sheet.dart`, `lib/src/ui/presets_sheet.dart`, `lib/src/ui/theme.dart` — Start menu, preset slots and the three palettes.
- `lib/src/stations.dart` — curated public streams and custom station validation.
- `lib/src/radio_directory.dart` — directory model, tag list and case-insensitive AND search with prefix ranking.
- `lib/src/search_controller.dart` — search state, tag/group filters and focus-region switching.
- `lib/src/radio_controller.dart` — settings, favorites, recent list, playback state, volume and timer fade-out.
- `lib/src/media_session.dart` — `GizletMediaSession` reporting for the FN menu, Now Playing dock and background playback.
- `lib/src/ui/` — responsive shell, directory search sheet, settings/diagnostics sheet, sleep timer sheet, on-screen keyboard and custom station editor.
- `tool/ci.sh` — Flutter 3.47.0 / `flutter_gizlet` pinned build and package verification.
- `.github/workflows/store-ci.yml` — tests, packages and publishes dev/stable releases to the Gizlet Store.

## Storage and language

Custom stations, favorites, recent stations, settings and the last-tuned station live in `GIZLET_SAVE_DIR` (`stations.json`, `favorites.json`, `recent.json`, `settings.json`, `last_station.json`); browser previews use `localStorage`. UI language follows `GIZLET_LANG` (`zh-CN` and English) and can be overridden in Settings. No hardcoded `/data` or `/media/tf1` paths.

## Verification

Desktop / CI: `flutter analyze`, unit tests (directory search, backup/M3U, line failover, five layout sizes with a theme matrix and the two new overlays, deterministic visualizer frames / 32-band 30 fps budget / style cycle / settings round-trip), a `directory_health.json` check that every shipped stream was probed OK, golden captures at 1024×768 with a frozen visualizer tick, `.gzl` checksum and manifest verification, plus Store API release/install checks after publishing. The shader path is optional and device-unverified; Canvas is the verified renderer.

For `v0.2.0` stable the published `.gzl` (16,917,224 B) matched the API sha256 `8d1a8513…e35`; `CHECKSUMS` all passed, `manifest.json` reported version `0.2.0` with `background: ["audio"]`, `entry: flutter-pi`, `flutter-pi.conf` was `logical_size=640x480`, `assets/radio_directory.json` inside the package held all 65 entries, bundled fonts and the four runner channels were present, and the Store page referenced the six final screenshots. `status: ready`, `scan: clean`, `visibility: published` (awaiting editorial approval). The earlier `v0.1.1` release was verified the same way (four screenshots at that time).

For `v0.3.0` stable the published `.gzl` (16,966,030 B) matched the API sha256 `c3efd23c…9c85`; `CHECKSUMS` all passed, `manifest.json` reported `0.3.0` with `background: ["audio"]`, `entry: flutter-pi` and `runtime: 1`, `flutter-pi.conf` was `logical_size=640x480`, `version.json` was `0.3.0`, `assets/radio_directory.json` inside the package held all 165 probed entries (up to six `altUrls` each), the bundled fonts, runtime notices and four runner channels were present, and the Store page referenced the eight final screenshots under `v0.3.0` (a downloaded screenshot matched the local file byte for byte at 1024×768). `status: ready`, `scan: clean`, `visibility: published` (awaiting editorial approval).

For `v0.4.0` stable the published `.gzl` (16,983,178 B) matched the API sha256 `8ccf31c7…b76c`; `CHECKSUMS` all passed, `manifest.json` reported `0.4.0` with `background: ["audio"]`, `entry: flutter-pi` and `runtime: 1`, `version.json` was `0.4.0`, `flutter-pi.conf` was `logical_size=640x480`, the package still held all 165 probed directory entries, bundled fonts and the four runner channels. `shaders/aurora.frag` was bundled as a **compiled IPLR/SPIR-V blob** (6,600 B) alongside Flutter's own two shader blobs, so `flutterpi_tool` successfully compiled the GLSL at build time; whether the handheld runner presents it at runtime is still device-unverified, with the Canvas path as the guaranteed fallback. The Store page referenced the eight final screenshots under `v0.4.0`, all showing the frozen 210-tick visualizer frame. `status: ready`, `scan: clean`, `visibility: published` (awaiting editorial approval).

Real handheld (needs a Gizlet OS device with background play): physical D-pad/A/B/L/R/Start/Select, screen readability at 640×480 and 720×480, live stream audio, timer fade-out, FN menu "Home, keep playing", Now Playing commands, and returning to the Launcher. Items not yet run on a physical device are reported as untested.

## Credits and licenses

See [ASSETS.md](ASSETS.md). Code is MIT; adapted build/transport helpers from `gizlet/live` keep their original MIT attribution. Streams belong to their respective listener-supported broadcasters.

Started with [gizlet/skill](https://github.com/gizlet/skill) at `31b31a6c262aab758027d080fc6b461830c46241`.
