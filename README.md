# Level Up for EllesmereUI

See what changed when you levelled up, how long it took and which spells are worth a trip to your trainer. If you level in the middle of a fight, the report waits until combat ends by default.

**An unofficial plugin for WoW Forever by SkylarKelty.** Requires [EllesmereUI](https://www.curseforge.com/wow/addons/ellesmereui) by Ellesmere. Blizzard Skins+ is optional.

## Your level report

- See gains in health, mana, attributes and talent points, plus your time to level when available.
- Browse newly available trainer spells and see the next level that unlocks more. Hover over a spell for its tooltip.
- Hover over the report to pause the countdown, or click **Pin** to keep it open.
- Gain several levels in quick succession and see the combined gains in one report.

Spell availability comes from your character's spellbook. Prices appear for spells you've seen listed at a trainer and reflect the last cost recorded there.

## Choose a preset

Open `/euilu`, choose a preset and click **Preview**. Change a setting while the preview is open to see its effect. Click **Pin** to keep the preview on screen while you experiment.

| Preset | What you see |
| --- | --- |
| **Standard** | The original 12-second report with all gains, time to level and four spells per page. |
| **Compact** | A smaller 8-second report with health, mana, talent points and time to level. |
| **Minimal** | A 5-second banner with your name and new level. |
| **Trainer** | A pinned report with your class colour, time to level, talent points and up to six spells per page. |

Each preset remembers your edits across sessions. Your existing display settings carry over to **Standard**. **Reset this preset** restores just the selected preset. The options to show reports on level-up and wait for combat to end apply to all four.

On **Display**, change the size, background opacity, font and header tint. Follow the EllesmereUI accent, use your class colour or choose your own. Set a duration from 3 to 60 seconds, start pinned, pause on hover or hide the countdown bar.

On **Details**, choose each stat individually, show or hide time to level, and decide whether to include upcoming spells and trainer prices. Choose 2, 4, 6 or 8 spells per page. Hidden details stay in your saved reports, so you can replay a level with another preset.

## Try it now

- `/euilu test` previews sample gains. When no spells are available, the preview shows labelled examples with sample prices.
- `/euilu` opens **EllesmereUI → Utility Extensions → Level Up**.
- `/euilu details` opens the stat and trainer settings.
- `/euilu replay` shows your latest report again.
- `/euilu history` lets you revisit your last ten reports.

Use **EllesmereUI Unlock Mode** to move the report. Placement and display preferences are shared across your account. Each character keeps a separate history and trainer price list. Previews and replays leave your history untouched.

## Installation

For manual installation, place the `LevelUpForEllesmereUI` folder in `_forever_/Interface/AddOns/` and restart WoW. The file `LevelUpForEllesmereUI.toc` belongs directly inside that folder.

### Upgrading from the early build

If you used `EllesmereUILevelUpForever`, close WoW and back up your settings. Move the old addon folder out of AddOns before installing the new folder. To retain your settings, copy `EllesmereUILevelUpForever.lua` to `LevelUpForEllesmereUI.lua` in both the account and character SavedVariables folders under `_forever_/WTF/Account/`. Keep any existing new file. Check your report’s anchors in Unlock Mode after the switch.

## Support and credits

[Report an issue](https://github.com/SkylarKelty/EllesmereUILevelUpForever/issues) with the addon version, WoW build and steps to reproduce the problem. This independent plugin is available under the MIT License. EllesmereUI is a separate project with its own licence.
