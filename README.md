<div align="center">

<img src="docs/logo.png" width="96" alt="Black Icon" />

# Black Icon

### A northern folk-horror card roguelike: keep the candle alive, stitch broken icons together, mind the Reverse

[Download APK](https://github.com/bigdevwhale/black-icon/releases/latest/download/BlackIcon.apk) · [Download for Windows](https://github.com/bigdevwhale/black-icon/releases/latest/download/BlackIcon-windows.zip) · [Русский](README.ru.md) · [Changelog](CHANGELOG.md)

</div>

Pomorye, 1669. The sun has not risen over the White Sea for forty days. You walk to the cathedral where the Black Icon hangs, with a candle, a red thread and a deck of split icons.

**In English and Russian;** the language is in the settings. No ads, no purchases, no internet.

<p align="center">
<img src="docs/screenshots/0-cover.jpg" width="270" alt="The cover">
<img src="docs/screenshots/1-trail.jpg" width="270" alt="The trail">
<img src="docs/screenshots/2-fight.jpg" width="270" alt="A fight">
<img src="docs/screenshots/3-boss.jpg" width="270" alt="A boss">
<img src="docs/screenshots/4-event.jpg" width="270" alt="An encounter">
<img src="docs/screenshots/5-shop.jpg" width="270" alt="The shop">
</p>

## How it plays

- **The candle.** It lights the foes from left to right. Lit foes show what they will do; those in the dark hide it and hit harder. Snuff the wick for one more point of Will, or light it with blood.
- **Face and Reverse.** Delirium turns your whole hand over: other names, stronger cards, stronger blows from the enemy.
- **Chimeras.** Cut two cards along the diagonal and stitch them into one that keeps both faces, both reverses and a secret seam.
- **An honest forecast.** Hover over a card, or hold a finger on it, to see the damage and your health after the foes answer. When a blow is hidden, the forecast says so.
- **Four acts of different shape.** A forest with forks, two river banks, three halls of an ice cathedral, and a short road behind the icon. The whole act is on the map from the start.
- **Six pilgrims**, each with two starting decks, a tool and a law of their own.
- **Six bosses** for three acts and one more behind the icon, 21 black oklads, omens, vows 0–5 and discoveries that stay between runs.

## Install

- **Android 7.0 or later (arm64):** download `BlackIcon.apk` and open it. The phone will ask to allow installs from your browser or file manager.
- **Windows 10 or later (64-bit):** unpack `BlackIcon-windows.zip` and run `BlackIcon.exe`. The file is not signed, so SmartScreen may warn about an unknown publisher.

## Build

Godot 4.5.1 (GL Compatibility). Open `project.godot`, or run the checks headless:

```
godot --headless --path . --import
godot --headless --path . -s tests/sim.gd         # rules and whole runs played by a bot
godot --headless --path . -s tests/combat_ux.gd   # interface, forecast, touch, saves
```

The tests write their saves to `build/`, so create that folder first. Pushing a `v*` tag builds the signed APK and the Windows archive in GitHub Actions and publishes a release with the notes from `CHANGELOG.md`. Package id: `com.blackicon.game`.

## Privacy

The game collects nothing and asks for no network access: [PRIVACY.md](PRIVACY.md).

## License

MIT. Fonts: Cormorant Garamond and Kurale (SIL OFL, licences in `art/OFL-*.txt`). The pictures were made with the help of a neural network.
