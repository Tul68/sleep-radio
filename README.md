# Sleep Radio（睡眠电台）

A calm internet radio for Gizlet OS handhelds, built for personal bedtime listening. Pick a station from **Relax** or **Stations**, set a fade-out sleep timer, and press FN → "Home, keep playing" to let the sound continue on the home screen.

Confirmed first scope (2027-01-01): two station groups with curated public streams plus custom stream URLs, a sleep timer (off / 15 / 30 / 45 / 60 / 90 min), remembered last station, graceful offline/error handling, and background audio through Gizlet OS's media session. No local music library, accounts, station search API, equalizer or sleep stats. GitHub Store release route, public repository `Tul68/sleep-radio`, Store key `github.com/tul68/sleep-radio`, package id `io.github.tul68.sleep-radio`, MIT license.

There is no browser (`wasm32-unknown-emscripten`) package: playback uses flutter-pi's GStreamer-backed `xyz.luan/audioplayers` protocol, which has no equivalent in the sandboxed gizlet.io web player. The desktop/web target provides a UI preview only; audio playback is verified on Gizlet OS handhelds.

## Controls

Gizlet buttons are read through `gizlet_device_input` v2.4.0 via `GizletInputScope`; never swap `GIZLET_SWAP_AB` in the app.

| Button | Action |
| --- | --- |
| D-pad | Move focus between tabs, station rows, timer options and the on-screen keyboard |
| A | Play / pause the focused station, or confirm |
| B | Stop playback, go back from a sheet, or exit to the Launcher |
| X | Open the sleep timer |
| Y | Toggle a quick 30-minute timer; on a focused custom station, delete it |
| L / R | Switch between Relax and Stations |
| Select | Mute / unmute |
| Start | Add a custom station |

Desktop native fallback uses device-input's default keys (arrows/WASD, Space/Enter/K = A, Backspace/J = B, I = X, U = Y, Q = L, E = R, O = Select, P = Start). System volume keys work on Gizlet OS while playing.

## Commands

Use Flutter **3.47.0** and set `FLUTTER_SDK` or put `flutter` on `PATH`.

| Command | Does |
| --- | --- |
| `./scripts/dev.sh run` | Runs the keyboard-friendly Chrome UI preview |
| `./scripts/dev.sh build` | Builds the Flutter web app into `build/web/` |
| `./scripts/dev.sh test` | Runs `flutter analyze` and unit tests (`tool/ci.sh` bootstraps Flutter 3.47.0 on ARM64 Linux if needed) |
| `./scripts/dev.sh capture` | Renders the real 1024×768 Store screenshots into `dist/screenshots/` |
| `./scripts/dev.sh package` | Builds and verifies the `aarch64-unknown-linux-gnu` `lite` `.gzl` in `dist/` (ARM64 Linux host or CI) |

## Key files

- `gizlet.toml` — Store metadata, background audio flag, controls, and the `flutter-pi` package declaration.
- `lib/src/stations.dart` — curated public streams and custom station validation.
- `lib/src/radio_backend.dart` — `xyz.luan/audioplayers` GStreamer transport for Gizlet OS and a desktop/web preview backend.
- `lib/src/radio_controller.dart` — playback state, library persistence, volume and timer fade-out.
- `lib/src/media_session.dart` — `GizletMediaSession` reporting for the FN menu, Now Playing dock and background playback.
- `lib/src/ui/` — controller-driven shell, sleep timer sheet, on-screen keyboard and custom station editor.
- `tool/ci.sh` — Flutter 3.47.0 / `flutter_gizlet` pinned build and package verification.
- `.github/workflows/store-ci.yml` — tests, packages and publishes dev/stable releases to the Gizlet Store.

## Storage and language

Custom stations and the last-tuned station live in `GIZLET_SAVE_DIR` (`stations.json`, `last_station.json`); browser previews use `localStorage`. UI language follows `GIZLET_LANG` (`zh-CN` and English). No hardcoded `/data` or `/media/tf1` paths.

## Verification

Desktop / CI: `flutter analyze`, unit tests, golden captures at 1024×768, `.gzl` checksum and manifest verification, plus Store API release/install checks after publishing. For the `v0.1.1` stable release, the `.gzl` downloaded from Gizlet Store matched the API sha256; its `CHECKSUMS`, `manifest.json` (version `0.1.1`, `background: ["audio"]`, `entry: flutter-pi`), `flutter-pi.conf`, bundled fonts and runner channels were verified, and the Store page served the four final screenshots.

Real handheld (needs a Gizlet OS device with background play): physical D-pad/A/B/L/R/Start/Select, screen readability at 640×480, live stream audio, timer fade-out, FN menu "Home, keep playing", Now Playing commands, and returning to the Launcher. Items not yet run on a physical device are reported as untested.

## Credits and licenses

See [ASSETS.md](ASSETS.md). Code is MIT; adapted build/transport helpers from `gizlet/live` keep their original MIT attribution. Streams belong to their respective listener-supported broadcasters.

Started with [gizlet/skill](https://github.com/gizlet/skill) at `31b31a6c262aab758027d080fc6b461830c46241`.
