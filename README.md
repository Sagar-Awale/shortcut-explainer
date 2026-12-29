# Shortcut explainer

**Problem:** You press a key combination by accident and something changes: the screen flips, the text zooms or a panel vanishes. You don't know what you pressed, so you can't undo it.

**Solution:** A small app shows the last shortcut you pressed, what it did and how to reverse it. It ignores normal typing and keeps everything on your computer.

## How to run it

Requires macOS 13+ with Swift 6 (Xcode or Xcode Command Line Tools).

Run the tests (uses synthetic key events; does not listen to your keyboard):

```bash
swift test
```

Build and run the macOS menu-bar app:

```bash
swift run ShortcutExplainerMac
```

Click the `⌘` icon in the menu bar to open the panel. To let macOS report shortcuts pressed in other apps, grant Accessibility permission to your terminal (or the built binary) in **System Settings → Privacy & Security → Accessibility**. If the app was already running, quit it and start it again.
