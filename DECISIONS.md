# Decisions

Key choices made for this initial framework, kept as close to `README.md` as possible:

1. **Swift Package Manager with zero external dependencies**
   - Uses only Swift's standard library and `Foundation` for `ShortcutExplainerCore`, and native `AppKit` / `SwiftUI` for `ShortcutExplainerMac`.
   - Avoids third-party packages, Electron, or heavy build tooling while staying simple and well-known on macOS.

2. **Core separated from the macOS UI**
   - `ShortcutExplainerCore` has no `AppKit` or macOS-only imports and defines a `KeyEventSource` protocol (`start` / `stop`).
   - Windows and Linux frontends can be added later by implementing a small platform event adapter and tray UI on top of the same core and `catalogue.json`.

3. **Two-layer normal-typing drop**
   - `MacKeyEventSource.translate(_:)` immediately returns `nil` when neither Command nor Control is held, before even reading the key character.
   - `ShortcutExplainer.handle(_:)` enforces the same rule (`event.isShortcut`) as its very first guard so any future platform adapter gets the same guarantee, and unit tests prove normal typing (including Shift and Option-only accented letters) leaves zero trace.

4. **Plain JSON catalogue (`Sources/ShortcutExplainerCore/Resources/catalogue.json`)**
   - JSON is plain text, human-editable, and requires no parser dependency.
   - Lookup checks for an exact app match first (e.g. `Safari` or `Google Chrome`), then falls back to universal entries (`Any app` / `macOS`).
   - `+` normalizes to `=`, and `Shift+Command+=` falls back to `Command+=` when no shifted entry exists, so pressing Zoom In matches regardless of keyboard layout.
   - On macOS a key is named by what it types without Shift. macOS reports `⇧⌘5` as `%`, which would never match the catalogue.

5. **In-memory history only (max 5 shortcuts), no disk or network**
   - `ShortcutExplainer` keeps at most the last 5 shortcuts in RAM (`maxHistory = 5`). Nothing is written to disk, logged, or sent over the network.

6. **Menu-bar app via `NSStatusItem` + `NSPopover` with `.accessory` policy**
   - Works directly from `swift run` without needing an `.app` bundle or `Info.plist`, stays out of the Dock, and shows a compact popover panel from the menu bar.
   - Global key observation on macOS uses `NSEvent.addGlobalMonitorForEvents(matching: .keyDown)`, which requires macOS Accessibility permission; the panel shows a simple notice with a button to open Accessibility Settings if permission isn't granted yet.
   - **Still to confirm on a Mac with the permission granted:** this monitor receives the key presses macOS passes on to other apps, so shortcuts that macOS handles itself (such as `⌘Tab` or `⌘Space`) may not reach it. If they don't, a listen-only `CGEventTap` is the alternative.
