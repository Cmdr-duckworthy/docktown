# Docktown

A tiny idle town that lives on top of your Mac's Dock.

Its people start out as cavemen. For now they live in a camp on the left third of the Dock: they wander about by day, gather round the fire in the evening and sleep at night, by your Mac's clock. Villages, towns and cities come next.

## Install

1. Download `Docktown.dmg` from the [latest release](https://github.com/Cmdr-duckworthy/docktown/releases/latest), open it and drag Docktown onto Applications.
2. Open it from Applications. macOS will refuse the first time: go to System Settings > Privacy & Security and choose **Open Anyway**.

Look for the house in the menu bar. If the town does not start at the left end of your Dock, use Move Left or Move Right.

## Updates

Docktown checks for a new release when it opens and every 6 hours, downloads it, and waits until you choose **Restart to Update** in its menu.

## Release a new version

Change the number in `VERSION` and merge to `main`.

## Build it yourself

Needs Apple's command line tools: `scripts/bundle.sh`, then open `dist/Docktown.app`.

The town itself (`Sources/Town`) uses no Apple frameworks, so `swift run preview` also draws it on Linux. See `Sources/preview/main.swift`.
