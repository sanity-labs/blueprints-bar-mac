# BlueprintsBar

A macOS menubar app for browsing [Sanity Blueprints](https://www.sanity.io/docs/blueprints) stacks, resources, operations, and logs. Read-only.

<p align="center">
<img src="./BlueprintsBar.gif">
</p>

## Install

Requires macOS 27 on Apple silicon. On macOS 26 or earlier, use [v0.3.1](../../releases/tag/v0.3.1).

Download `BlueprintsBar.zip` from the [latest release](../../releases/latest), unzip, and move to `/Applications`.

The app is not signed. To open it for the first time, either:

- Run `xattr -cr /Applications/BlueprintsBar.app` in Terminal, then open normally
- Or attempt to open, then go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway**

## Prerequisites

Log in with the [Sanity CLI](https://www.sanity.io/docs/cli) so an auth token exists at `~/.config/sanity/config.json`:

```
npx @sanity/cli login
```

A `SANITY_AUTH_TOKEN` environment variable, when set, takes precedence over the config file.

## Usage

Click the menubar icon to open the popover. Select an organization or project, then browse stacks. A stack shows its resources, operations, and logs. An operation shows its kind, who started it, its messages, and its execution log.

- **Environment**: the menu at the top right switches between sanity.io and sanity.work. An environment shows only when its CLI config directory exists (`~/.config/sanity`, `~/.config/sanity-staging`). The app remembers the last one.
- **Back**: the chevron at the top left, or ⌘[
- **Open in Window**: from the menu, detach into a standalone resizable window
- **Quit**: from the menu, or ⌘Q

## Build from source

```
xcodebuild -project BlueprintsBar.xcodeproj -scheme BlueprintsBar -configuration Release -derivedDataPath build build
```

The app is at `build/Build/Products/Release/BlueprintsBar.app`. Requires Xcode 27 and macOS 27.
