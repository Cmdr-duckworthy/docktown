# Docktown

A tiny idle town that lives on top of your Mac's Dock.

Right now it is only the strip the town will stand on, plus auto-updates.

## Turn on auto-updates (once)

Updates are signed with a key that only you hold. Do this before installing the app.

1. Download `Sparkle-2.x.tar.xz` from [Sparkle's releases](https://github.com/sparkle-project/Sparkle/releases/latest) and unpack it.
2. In Terminal, inside that folder: `./bin/generate_keys` and then `./bin/generate_keys -x private-key.txt`. If macOS blocks the tool, allow it in System Settings > Privacy & Security.
3. In this repository, open [Settings > Secrets and variables > Actions](https://github.com/Cmdr-duckworthy/docktown/settings/secrets/actions).
   - New repository **secret** `SPARKLE_PRIVATE_KEY`: the contents of `private-key.txt`.
   - On the Variables tab, new **variable** `SPARKLE_PUBLIC_KEY`: the public key printed in step 2.
4. Delete `private-key.txt`. The key stays in your login Keychain.

## Install

1. Download `Docktown.zip` from the [latest release](https://github.com/Cmdr-duckworthy/docktown/releases/latest), unzip it and move Docktown to Applications.
2. Open it. macOS will refuse the first time: go to System Settings > Privacy & Security and choose **Open Anyway**.

Look for the house in the menu bar. If the strip is not the same width as your Dock, use Wider or Narrower.

## Build it yourself

Needs Apple's command line tools: `scripts/bundle.sh`, then open `dist/Docktown.app`.
