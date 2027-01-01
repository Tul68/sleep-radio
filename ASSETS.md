# Assets and third-party code

## Original artwork

- `store/icon.png`, `store/cover.png`, `store/pattern.png`: original vector/geometric artwork generated for this project with `tool/generate_art.py` (night sky, crescent moon and radio waves). MIT, Copyright (c) 2026 18247.
- `store/screenshots/*.png`: real 1024×768 widget renders of this app produced by `test/screenshot_test.dart` via `./scripts/dev.sh capture`.

## Streams

Built-in station URLs point to publicly available, listener-supported internet radio streams from [SomaFM](https://somafm.com/) and [Radio Paradise](https://radioparadise.com/), used for personal listening only. No stream audio is bundled or redistributed. Station names and descriptions are written for this app; trademarks belong to their respective owners. Availability and terms are subject to each broadcaster; custom URLs are user-supplied and stored locally.

## Bundled fonts

- `assets/fonts/Inter-Regular.ttf`, `Inter-SemiBold.ttf`: Inter by Rasmus Andersson, SIL Open Font License 1.1 (`assets/fonts/Inter-OFL.txt`), copied from `gizlet/live`.
- `assets/fonts/DroidSansFallbackFull.ttf`: Droid Sans Fallback by Google, Apache License 2.0 (`assets/fonts/DroidSansFallback-LICENSE.txt`), copied from `gizlet/live`. Provides Simplified Chinese glyphs on every host, including Store screenshot generation.
- `test/fonts/MaterialIcons-Regular.otf`: Material Icons from Flutter 3.47.0's `material_fonts` archive, Apache License 2.0 (`test/fonts/MaterialIcons_LICENSE.txt`). Test-only; loaded by `test/screenshot_test.dart` so golden renders include `Icons.*` glyphs.

## Adapted code (MIT)

- `tool/ci.sh` build harness and the `xyz.luan/audioplayers` radio transport pattern are adapted from [gizlet/live](https://github.com/gizlet/live), MIT License, Copyright (c) 2026 gizlet.
- `lib/src/desktop_input.dart` desktop keyboard fallback is adapted from `gizlet/live`, MIT License, Copyright (c) 2026 gizlet.
- Runtime dependencies: `flutter_gizlet` (MIT) and `gizlet_device_input` (MIT). Their notices are included in the packaged `.gzl` under `runtime-notices/`.
