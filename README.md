# Forever Character Data Exporter

<img src="media/logo.png" alt="Forever Character Data Exporter logo" width="128">

Exports your WoW Forever character as plain text.

![The export window](media/screenshot.jpg)

## What it exports

- **Character:** name, level, race, class, time played, hearthstone location, talents and character sheet stats
- **Gear:** equipped items with stats, enchants and durability
- **Skills:** weapon, profession and secondary skills
- **Recipes:** your recipes for each profession
- **Inventory:** everything in your bags and bank
- **Mail:** letters and attachments from your last mailbox visit
- **Auctions:** your auctions and bids from your last auction house visit
- **Market:** the auction house search on screen with its search term and filters, and each item's level, price, quantity and stats, plus your character and gear
- **Addons:** installed addons, their versions and whether each loaded
- **Boosts:** your buffs, debuffs and temporary weapon enchants
- **Group:** your party or raid members with role, guild and zone, and the gear of those in inspect range
- **Quests:** your quest log with objectives, and your completed quests
- **Reputation:** your standing with each faction
- **Spells:** your spellbook at each spell's highest rank, and the spells not learned yet

## Commands

- `/chardata` shows everything at once (`/cd` works too, unless another addon uses it). While an auction house search is showing, it shows that search instead
- `/chardata gear` shows your character, talents, stats, gear and skills
- `/chardata recipes` shows your known recipes
- `/chardata inventory` shows your bags and bank
- `/chardata mail` shows your last recorded mailbox visit
- `/chardata auctions` shows your auctions and bids
- `/chardata market` shows the auction house search on screen
- `/chardata boosts` shows your buffs, debuffs and weapon enchants
- `/chardata group` shows your party or raid and their gear
- `/chardata quests` shows your quest log
- `/chardata reputation` shows your standing with each faction
- `/chardata spells` shows your spellbook
- `/chardata completed` lists your completed quests
- `/chardata addons` lists your installed addons
- `/chardata options` opens the addon's options page

Press Ctrl+C (Cmd+C on a Mac) to copy the export. The **All**, **Gear**, **Recipes**, **Inventory**, **Mail**, **Auctions**, **Market**, **Boosts**, **Group**, **Quests**, **Reputation**, **Spells**, **Addons** and **Completed** tabs switch between exports. By default **All** leaves out the auction house search, the addon list and the completed quest list. The status line under the text counts lines, words and characters, and estimates tokens at 3.5 characters each.

## Options

The game's Options > AddOns > Character Data Exporter page sets:

- which tabs the **All** tab includes
- whether item and buff descriptions are exported
- whether the addon asks for time played
- whether `/chardata` reopens the last tab used
- whether `/cd` opens the window

## Install

Put the `wow-forever-chardata` folder in `World of Warcraft/_forever_/Interface/AddOns/` and restart the game.

From a clone of this repo, `scripts/addon.sh install` links the clone into the AddOns folder, so edits reach the game on the next restart. `scripts/addon.sh uninstall` removes the link and keeps your saved data; `scripts/addon.sh status` shows which is in place. Set `WOW_DIR` if the game is not at `/Applications/World of Warcraft/_forever_`.

## Notes

Mail and auctions can only be read at a mailbox or the auction house, so each visit is recorded. Auctions and bids are recorded when you open the auction house's Auctions or Bids tab. Time played is asked from the server once per session, and the game's chat reply is hidden.

The **Market** tab reads the results the game has already loaded and sends no search of its own. The list loads more as you scroll, so scroll down and press Refresh to include more. The list gives each item's lowest price and total quantity; open an item to export its individual listings. With the Pawn addon installed, each item also shows its Pawn score for every scale you have switched on, and the percentage upgrade over what you own. No percentage means Pawn did not call it an upgrade or could not compare it, as with trinkets. Searches made in Auctionator's Shopping tab are exported too, but without the filters Auctionator applies itself (such as maximum price), and a shopping list with several terms exports only the last one.

Other members' gear can only be read by inspecting them, so the **Group** and **All** tabs inspect everyone in range, one member every 2 seconds, and the text updates when done. Members out of range or offline are marked as not inspected; press Refresh to try again. Inspecting stops while you are in combat or have the game's inspect window open.

The last export is also saved to `WTF/Account/<account>/SavedVariables/ForeverCharacterDataExporter.lua` when you log out or `/reload`.

## Compatibility

Made for and tested on the WoW Forever client.

## License

MIT, see [LICENSE](LICENSE).
