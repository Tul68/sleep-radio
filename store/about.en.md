# Sleep Radio

A calm internet radio for Gizlet handhelds. Open it at bedtime, choose a station, set a timer, and put the device down.

## Features

- **Relax and Stations**: curated public streams from SomaFM and Radio Paradise. Relax leans toward ambient drones and downtempo; Stations covers lounge, bossa, folk and light electronic.
- **Sleep timer**: 15 / 30 / 45 / 60 / 90 minutes, or press Y for a quick 30-minute timer. When time is up, playback fades out gently over about 8 seconds before stopping.
- **Custom stations**: press Start to enter a name and an `http(s)` stream URL with the D-pad on-screen keyboard. Custom stations are saved under `GIZLET_SAVE_DIR`; press Y on one to delete it.
- **Background audio**: choose "Home, keep playing" in the FN menu. Sound continues while the Launcher takes the screen, and the Now Playing dock lets you switch stations, pause or stop.
- **Bilingual UI**: follows the system `GIZLET_LANG` (`zh-CN` and English).

## Controls

| Button | Action |
| --- | --- |
| D-pad | Move focus, pick a station, type on the on-screen keyboard |
| A | Play / pause / confirm |
| B | Stop, go back, or exit |
| X | Open the sleep timer |
| Y | Quick 30-minute timer; delete on a custom station |
| L / R | Switch between Relax and Stations |
| Select | Mute / unmute |
| Start | Add a custom station |

Hardware volume keys keep working while playing in the background.

## Tips

- Live radio needs Wi-Fi. If a stream is offline, the status bar shows the error and a Retry action.
- Custom station names accept ASCII letters, digits and common punctuation; built-in stations have both Chinese and English names.
- No audio files are bundled — everything is streamed from public broadcasters or URLs you add yourself.

## Credits

Public streams from [SomaFM](https://somafm.com/) and [Radio Paradise](https://radioparadise.com/). Build and transport patterns adapted from [gizlet/live](https://github.com/gizlet/live) (MIT).
