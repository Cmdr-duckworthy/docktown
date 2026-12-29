# Docktown

A tiny idle town that lives on top of your Mac's Dock.

Right now it is only the strip the town will stand on, plus updates.

## Install

1. Download `Docktown.dmg` from the [latest release](https://github.com/Cmdr-duckworthy/docktown/releases/latest), open it and drag Docktown onto Applications.
2. Open it from Applications. macOS will refuse the first time: go to System Settings > Privacy & Security and choose **Open Anyway**.

Look for the house in the menu bar. If the strip is not the same width as your Dock, use Wider or Narrower.

## Updates

Docktown checks for a new release when it opens and every 6 hours, downloads it, and waits until you choose **Restart to Update** in its menu.

## Release a new version

Change the number in `VERSION` and merge to `main`.

## Build it yourself

Needs Apple's command line tools: `scripts/bundle.sh`, then open `dist/Docktown.app`.
