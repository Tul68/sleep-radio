# Sleep Radio

A bedtime internet radio with a fade-out sleep timer for Gizlet handhelds. Setup, controls, and key files are in [README.md](README.md).

## Commands

Run these from the repository root. `./scripts/dev.sh test` must pass before each commit. Also run `./scripts/dev.sh package` after changing the build, packaging, assets, or `gizlet.toml`.

| Command | Does |
| --- | --- |
| `./scripts/dev.sh run` | Keyboard-friendly Chrome UI preview |
| `./scripts/dev.sh build` | Flutter web build into `build/web/` |
| `./scripts/dev.sh test` | `flutter analyze` and unit tests |
| `./scripts/dev.sh capture` | Renders real 1024×768 Store screenshots |
| `./scripts/dev.sh package` | Writes the `.gzl` declared in `gizlet.toml` to `dist/` |

## Gizlet rules

- Use Flutter **3.47.0**, `flutter_gizlet >= v0.4.2` and `gizlet_device_input` `ref: v2.4.0`. Keep `id`, the package target/tier, and the save format compatible with released versions.
- Keep `version` in `gizlet.toml` plain (`X.Y.Z`), without `-` or `+`. This project publishes via the GitHub route (`.github/workflows/store-ci.yml` calling `store-channels.yml`); every push to `main` publishes a dev build, and `v<version>` on a commit in `main` publishes stable. Raise `version` only after a stable tag or by agreement.
- Design for D-pad, A and B on every screen, with keyboard equivalents on desktop, through `GizletInputScope`. Never bind Escape, Tab, F1–F12 or modifiers as Gizlet buttons, never read `GIZLET_SWAP_AB` in the app, and never inject `SDL_GAMECONTROLLERCONFIG` or `r36s_Gamepad` overrides.
- Lay out from the actual screen size, never a fixed resolution. Check 640×480, 720×480, 1024×768, a square screen such as 720×720, and a resized desktop window; `test/layout_test.dart` is a CI gate for these sizes.
- Keep `assets/radio_directory.json` and `assets/directory_health.json` in sync with `tool/generate_directory.py`; every shipped stream must have a passing probe, search/tags/favorites must work offline with no network request, and `altUrls` must contain real broadcaster mirrors only.
- Expose only play / pause / stop through `GizletMediaSession`; station switching from the FN menu or Now Playing dock can interrupt the fade-out timer, so keep it in-app.
- Keep state in `GIZLET_SAVE_DIR` and choose localized strings from `GIZLET_LANG`.
- Keep `background = ["audio"]` in `gizlet.toml` and report playback accurately through `GizletMediaSession` so radio keeps playing from the home screen.
- Ship only code and assets the project may redistribute; record third-party sources in [ASSETS.md](ASSETS.md).
- Keep `README.md` and this file current when commands, controls, structure or rules change.

Started with [gizlet/skill](https://github.com/gizlet/skill) at `31b31a6c262aab758027d080fc6b461830c46241`.
