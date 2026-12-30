<div align="center">

<img src="docs/logo.png" width="96" alt="Black Icon" />

# Black Icon

### A northern folk-horror card roguelike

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

## Your first turn

1. Check the sword below each enemy to see how hard it will hit. You usually start with 3 energy. The diamond on a card shows its cost.
2. Drag an attack onto an enemy. To defend on a phone, select a shield card and tap **Play**. A shield of 6 reduces an incoming hit of 8 to 2.
3. Check your remaining health on the right, then choose **End turn**.

Hold a card to read its effects. Tap its eye to compare both sides. Tap a status icon for its explanation, or open **Help** and choose **Icon guide**.

## How it plays

- **The goal** is to walk to the boss of each act and defeat it. In a fight, defeat every enemy before your health runs out.
- **Murk is the one meter to watch.** Below 50 you play the Face of your cards. From 50 the hand flips to the Underside: cards are stronger, but enemies hit 3 harder and Murk keeps rising. At 100 a fit takes 10 health.
- **The candle** shows your Murk and moves it. Once a turn, dim it on the Face (+1 energy, +20 Murk) or light it with blood on the Underside (−3 health, −20 Murk).
- **Stitched cards** combine the effects of two cards and take up one slot. Preview the cost and suit bonus before stitching.
- **The forecast** shows the enemy blow, your shield and your health after the enemies act. It is always exact: every enemy shows its next move.
- **Four acts of different shape.** A forest with forks, two river banks, three halls of an ice cathedral, and a short road behind the icon. The whole act is on the map from the start.
- **Six pilgrims** each have two starting decks, a passive bonus and a special skill.
- **Six bosses** guard the first three acts. Another waits behind the icon. There are 21 talismans, difficulty levels 0–5 and discoveries that stay between runs.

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
