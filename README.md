# Docktown

A tiny idle town that lives on top of your Mac's Dock.

Its people start out as cavemen under a bluff on the left of the Dock. While your Mac is on they build a village (after 10 hours), a town (60) and a city (200), one building at a time. Two things never move: the couple's house, and the fire, which ends up as the place that sells or cooks lunch. They are out and about by day, together in the evening and asleep at night, by your Mac's clock. Nothing is lost while the Mac is off.

The town is built the way people build where you are, going by your Mac's time zone, and changes when you travel. In Australia it has timber houses on stumps, jacarandas, an ibis at the bin and a ferry on a brown river. Europe, North America, Latin America, East Asia, South Asia, and Africa and the Middle East each have their own houses, shops, crops, trees, street food, animals and transport.

Seasons follow the half of the world your Mac's time zone is in and change a little each week. Some days bring rain, a picnic, a snowball or water fight, stargazing or a lantern night. The weather is made up.

The town also celebrates New Year, Chinese New Year, Easter, Halloween, Christmas and the national day of some countries, going by your time zone. If you allow it to look at your Mac's calendar, it throws a party for every birthday and for events with a word like party, wedding or concert in their name, and hangs a banner in the calendar's colour for other all-day events. You can also add birthdays under Birthdays and Events in the menu. It only looks at today, and nothing it reads leaves your Mac. macOS may ask again after an update.

## Things to do

- **Click on people** to see their name, work and home. In winter you throw a snowball at them, in summer water. **Name the Couple** is in the menu.
- **Shoo the ibis**, or whatever hangs around the stall where you live. Pat the cat and the kittens.
- **Read the Town Diary** in the menu. Turn on **Show What I Missed** and the town also tells you the latest when you come back to your Mac.
- **Catch the rare visitors.** There are eight, from a whale to a UFO. They stay for 40 minutes; click one while it is there and it goes in your album.
- **Send a traveller** to somebody else with Docktown, with coins or a flower and a note from you. They go as a small file by AirDrop, Messages or Mail, with the traveller's and your town's name and the note in it, and arrive when it is opened.
- **Link two towns** and nobody has to send files. Make a folder in iCloud Drive, [share it](https://support.apple.com/guide/mac-help/mchl91854a7a) with the other person so that they can edit it, and both choose it under **Link Two Towns…** in the menu. Somebody then walks over by themselves once a day with coins, and your own travellers and notes go straight there. Each file is deleted when the traveller arrives. iCloud can take a few minutes.

## Install

1. Download `Docktown.dmg` from the [latest release](https://github.com/Cmdr-duckworthy/docktown/releases/latest), open it and drag Docktown onto Applications.
2. Open it from Applications. macOS will refuse the first time: go to System Settings > Privacy & Security and choose **Open Anyway**.

Look for the house on stumps in the menu bar. The town earns a coin a minute, to spend there on buildings, decorations and flowers for the garden. Flowers take about six weeks of real days to reach full bloom. **Preview for a Minute** shows a later age, a season, a rare visitor, a holiday, a special evening or another part of the world without changing your town. If the town does not start at the left end of your Dock, use Move Left or Move Right. **UI Scale** makes the town smaller or larger, up to what fits on your Dock.

## Updates

Docktown checks for a new release when it opens and every 6 hours, downloads it, and waits until you choose **Restart to Update** in its menu.

## Release a new version

Change the number in `VERSION` and merge to `main`.

## Build it yourself

Needs Apple's command line tools: `scripts/bundle.sh`, then open `dist/Docktown.app`.

The town itself (`Sources/Town`) uses no Apple frameworks, so `swift run preview` also draws it on Linux. See `Sources/preview/main.swift`.
