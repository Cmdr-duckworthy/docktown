# Docktown

A little town that lives on top of your Mac's Dock and grows while you get on with other things.

It starts with a few cavemen camped under a bluff at the left end of the Dock. Leave your Mac on and they'll build a village (after 10 hours), then a town (60), then a city (200), one building at a time. Two things never move. One is the couple's house. The other is the campfire, which ends up as the spot where lunch gets cooked or sold. Everyone follows your Mac's clock, so they're out during the day, together in the evening and asleep at night. You don't lose anything when the Mac is off.

What gets built depends on where you are. Docktown goes by your Mac's time zone, and the town changes if you travel. In Australia you get timber houses on stumps, jacarandas, an ibis at the bin and a ferry on a brown river. Europe, North America, Latin America, East Asia, South Asia, and Africa and the Middle East all have their own houses, shops, crops, trees, street food, animals and transport.

The seasons match your half of the world and shift a little every week. Some days it rains, or there's a picnic, a snowball or water fight, stargazing or a lantern night. The weather is made up, so don't plan your washing around it.

The town celebrates New Year, Chinese New Year, Easter, Halloween, Christmas and some countries' national days, again going by your time zone. If you let it see your Mac's calendar, it throws a party for every birthday and for anything with a word like party, wedding or concert in the name. Other all-day events get a banner in that calendar's colour. You can also type birthdays in yourself under Birthdays and Events in the menu. It only looks at today, and nothing it reads leaves your Mac. macOS might ask for permission again after an update.

## Things to do

- **Click on people** to find out their name, what they do and where they live. You'll also throw a snowball at them in winter, or water in summer. You can name the couple with **Name the Couple** in the menu.
- **Shoo the ibis**, or whatever hangs around the food stall where you live. You can pat the cat and the kittens too.
- **Read the Town Diary** in the menu. If you turn on **Show What I Missed**, you'll get the latest news when you come back to your Mac.
- **Catch the rare visitors.** There are eight, including a whale and a UFO. Each one stays for 40 minutes, and clicking it adds it to your album.
- **Send a traveller** to someone else who has Docktown, with some coins or a flower and a note from you. It's a small file you send by AirDrop, Messages or Mail, and it has the traveller's name, your town's name and your note in it. They arrive when the other person opens it.
- **Link two towns** so you don't have to send files at all. Make a folder in iCloud Drive and [share it](https://support.apple.com/guide/mac-help/mchl91854a7a) with the other person so they can edit it. Then both of you choose it under **Link Two Towns…** in the menu. After that, someone walks over with coins once a day, and any travellers and notes you send go straight there. Each file gets deleted once the traveller arrives. iCloud can take a few minutes.

## Install

1. Download `Docktown.dmg` from the [latest release](https://github.com/Cmdr-duckworthy/docktown/releases/latest), open it and drag Docktown onto Applications.
2. Open it from Applications. macOS will block it the first time, so go to System Settings > Privacy & Security and click **Open Anyway**.

The menu is under the little house on stumps in your menu bar. You earn a coin a minute, and that's where you spend them, on buildings, decorations and flowers for the garden. Flowers take about six weeks (real ones) to fully bloom.

**Preview for a Minute** lets you look at a later age, a season, a rare visitor, a holiday, a special evening or another part of the world without changing your town. If the town isn't sitting at the left end of your Dock, nudge it with Move Left or Move Right. **UI Scale** makes it smaller or bigger, up to whatever fits on your Dock.

## Updates

Docktown checks for a new version when it opens and every 6 hours after that. It downloads the update, then waits for you to choose **Restart to Update** in the menu.

## Release a new version

Add a section for it to `CHANGELOG.md`, change the number in `VERSION` and merge to `main`. The release notes come from the changelog.

## Build it yourself

You'll need Apple's command line tools. Run `scripts/bundle.sh`, then open `dist/Docktown.app`.

The town itself (`Sources/Town`) doesn't use any Apple frameworks, so `swift run preview` can draw it on Linux too. Have a look at `Sources/preview/main.swift`.
