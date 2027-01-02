# Sleep Radio

A calm internet radio for Gizlet handhelds. Open it at bedtime, choose a station, set a timer, and put the device down.

## Features

- **Relax and Stations**: curated public streams from SomaFM and Radio Paradise. Relax leans toward ambient drones and downtempo; Stations covers lounge, bossa, folk and light electronic.
- **Offline station directory**: 65 pre-listed public streams with Chinese/English names, pinyin and tags. Press Start, type an English or pinyin keyword with the D-pad keyboard, or browse by tag, then press A to add and play. No account and no search request to any server.
- **Favorites and Recent**: L/R cycles Relax → Stations → Favorites → Recent. Press Y to favorite the focused station.
- **Sleep timer**: 15 / 30 / 45 / 60 / 90 minutes, custom minutes in steps of 5, and a 10-minute snooze. Playback fades out before stopping; the fade length (4–16 s) is adjustable in Settings.
- **Custom stations**: enter a name and an `http(s)` stream URL with the on-screen keyboard. Saved under `GIZLET_SAVE_DIR`; press Y on one to delete it.
- **Background audio**: choose "Home, keep playing" in the FN menu. Sound continues while the Launcher takes the screen, and the Now Playing dock lets you switch stations, pause or stop.
- **Bilingual UI and responsive layout**: follows `GIZLET_LANG` (or override in Settings) and lays out from the actual screen size, from 640×480 and 720×480 to 1024×768 and square displays.
- **Settings & diagnostics**: volume, fade-out length, resume-last-station, language, plus live playback status, current stream URL and error details.

## Controls

| Button | Action |
| --- | --- |
| D-pad | Move focus, pick a station, type on the on-screen keyboard |
| A | Play / pause / confirm / add a directory result |
| B | Stop, go back, or exit |
| X | Open the sleep timer |
| Y | Favorite a station; delete on a custom station |
| L / R | Cycle Relax / Stations / Favorites / Recent |
| Select | Mute / unmute; switch keyboard ↔ results in Search |
| Start | Search the offline station directory |

In Search: L/R cycle tags, X clears the keyword, Y picks the target group, Start filters to this group. In Settings: L/R volume, X fade length, Y resume on start, Start language. The gear icon in the bottom bar opens Settings.

Hardware volume keys keep working while playing in the background.

## Tips

- Live radio needs Wi-Fi. If a stream is offline, the status bar shows the error and a Retry action.
- The on-screen keyboard types ASCII letters, digits and URL punctuation, so search English station names, pinyin or tags; Chinese names are still shown and matched through pinyin/tags.
- Custom station names accept ASCII letters, digits and common punctuation; built-in stations have both Chinese and English names.
- No audio files are bundled — everything is streamed from public broadcasters or URLs you add yourself.

## Credits

Public streams from [SomaFM](https://somafm.com/) and [Radio Paradise](https://radioparadise.com/). Build and transport patterns adapted from [gizlet/live](https://github.com/gizlet/live) (MIT).
