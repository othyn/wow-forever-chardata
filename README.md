# Forever Character Data Exporter

<img src="media/logo.png" alt="Forever Character Data Exporter logo" width="128">

Exports your WoW Forever character as plain text.

![The export window](media/screenshot.jpg)

## What it exports

- **Character:** name, level, race, class, talents and character sheet stats
- **Gear:** equipped items with stats and enchants
- **Skills:** weapon, profession and secondary skills
- **Recipes:** your recipes for each profession
- **Inventory:** everything in your bags and bank
- **Boosts:** your buffs, debuffs and temporary weapon enchants
- **Quests:** your quest log with objectives, and your completed quests

## Commands

- `/chardata` shows everything at once (`/cd` works too, unless another addon uses it)
- `/chardata gear` shows your character, talents, stats, gear and skills
- `/chardata recipes` shows your known recipes
- `/chardata inventory` shows your bags and bank
- `/chardata boosts` shows your buffs, debuffs and weapon enchants
- `/chardata quests` shows your quest log
- `/chardata completed` lists your completed quests

Press Ctrl+C (Cmd+C on a Mac) to copy the export. The **All**, **Gear**, **Recipes**, **Inventory**, **Boosts**, **Quests** and **Completed** tabs switch between exports. **All** leaves out the completed quest list.

## Install

Put the `wow-forever-chardata` folder in `World of Warcraft/_forever_/Interface/AddOns/` and restart the game.

From a clone of this repo, `scripts/addon.sh install` links the clone into the AddOns folder, so edits reach the game on the next restart. `scripts/addon.sh uninstall` removes the link and keeps your saved data; `scripts/addon.sh status` shows which is in place. Set `WOW_DIR` if the game is not at `/Applications/World of Warcraft/_forever_`.

## Notes

The last export is also saved to `WTF/Account/<account>/SavedVariables/ForeverCharacterDataExporter.lua` when you log out or `/reload`.

## Compatibility

Made for and tested on the WoW Forever client.

## License

MIT, see [LICENSE](LICENSE).
