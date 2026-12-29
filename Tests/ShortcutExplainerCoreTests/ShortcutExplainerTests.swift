import Foundation
import Testing
@testable import ShortcutExplainerCore

@Suite("ShortcutExplainerCore Tests")
struct ShortcutExplainerTests {

    @Test("Zoom in shortcut produces the right explanation and undo instructions")
    func zoomInShortcutExplainedAndReversible() throws {
        let catalogue = try ShortcutCatalogue.loadBundled()
        let explainer = ShortcutExplainer(catalogue: catalogue)

        let zoomVariants = [
            KeyEvent(key: "=", modifiers: [.command], appName: "Safari"),
            KeyEvent(key: "+", modifiers: [.command], appName: "Safari"),
            KeyEvent(key: "=", modifiers: [.command, .shift], appName: "Safari")
        ]

        for event in zoomVariants {
            let result = explainer.handle(event)
            #expect(result != nil)
            #expect(result?.isKnown == true)
            #expect(result?.whatItDid.localizedCaseInsensitiveContains("zoomed in") == true)
            #expect(result?.howToReverse?.contains("⌘ -") == true)
            #expect(result?.howToReverse?.contains("⌘ 0") == true)
        }
    }

    @Test("Common accidental shortcuts (hide, full screen, invert colours) are explained")
    func commonAccidentalShortcuts() throws {
        let catalogue = try ShortcutCatalogue.loadBundled()
        let explainer = ShortcutExplainer(catalogue: catalogue)

        let hide = explainer.handle(KeyEvent(key: "h", modifiers: [.command], appName: "Notes"))
        #expect(hide?.isKnown == true)
        #expect(hide?.whatItDid.localizedCaseInsensitiveContains("hid") == true)
        #expect(hide?.howToReverse != nil)

        let fullScreen = explainer.handle(KeyEvent(key: "f", modifiers: [.control, .command], appName: "Safari"))
        #expect(fullScreen?.isKnown == true)
        #expect(fullScreen?.whatItDid.localizedCaseInsensitiveContains("full-screen") == true)
        #expect(fullScreen?.howToReverse?.contains("⌃ ⌘ F") == true)

        let invert = explainer.handle(KeyEvent(key: "8", modifiers: [.control, .option, .command]))
        #expect(invert?.isKnown == true)
        #expect(invert?.whatItDid.localizedCaseInsensitiveContains("inverted") == true)
        #expect(invert?.howToReverse?.contains("⌃ ⌥ ⌘ 8") == true)
    }

    @Test("Ordinary typing including Shift and Option leaves no trace")
    func ordinaryTypingLeavesNoTrace() throws {
        let catalogue = try ShortcutCatalogue.loadBundled()
        let explainer = ShortcutExplainer(catalogue: catalogue)

        var observed: [ExplainedShortcut] = []
        explainer.onShortcut = { observed.append($0) }

        let typingEvents: [KeyEvent] = [
            KeyEvent(key: "h", modifiers: []),
            KeyEvent(key: "e", modifiers: []),
            KeyEvent(key: "l", modifiers: []),
            KeyEvent(key: "l", modifiers: []),
            KeyEvent(key: "o", modifiers: []),
            KeyEvent(key: " ", modifiers: []),
            KeyEvent(key: "A", modifiers: [.shift]),
            KeyEvent(key: "e", modifiers: [.option]),          // accented letter e.g. é
            KeyEvent(key: "n", modifiers: [.option]),          // accented letter e.g. ñ
            KeyEvent(key: "u", modifiers: [.option, .shift]),  // accented uppercase
            KeyEvent(key: "return", modifiers: []),
            KeyEvent(key: "", modifiers: [.command])           // modifier-only without key
        ]

        for event in typingEvents {
            #expect(event.isShortcut == false)
            #expect(explainer.handle(event) == nil)
        }

        #expect(explainer.lastShortcut == nil)
        #expect(explainer.recentShortcuts.isEmpty)
        #expect(observed.isEmpty)

        // Also verify normal typing does not disturb a previously recorded shortcut.
        let zoom = explainer.handle(KeyEvent(key: "=", modifiers: [.command]))
        #expect(zoom != nil)
        #expect(explainer.handle(KeyEvent(key: "e", modifiers: [.option])) == nil)
        #expect(explainer.handle(KeyEvent(key: "x", modifiers: [])) == nil)
        #expect(explainer.lastShortcut == zoom)
        #expect(explainer.recentShortcuts.count == 1)
        #expect(observed.count == 1)
    }

    @Test("Unknown shortcut shows its keys and says it is not known yet")
    func unknownShortcutShowsKeysAndUnknownMessage() throws {
        let catalogue = try ShortcutCatalogue.loadBundled()
        let explainer = ShortcutExplainer(catalogue: catalogue)

        let unknown = explainer.handle(
            KeyEvent(key: "9", modifiers: [.control, .option, .command], appName: "Notes")
        )

        #expect(unknown != nil)
        #expect(unknown?.isKnown == false)
        #expect(unknown?.keys == "⌃ ⌥ ⌘ 9")
        #expect(unknown?.whatItDid == ExplainedShortcut.unknownMessage)
        #expect(unknown?.howToReverse == nil)
        #expect(explainer.lastShortcut == unknown)
    }

    @Test("App-specific catalogue entries take priority over universal entries")
    func appSpecificMatching() throws {
        let catalogue = try ShortcutCatalogue.loadBundled()
        let explainer = ShortcutExplainer(catalogue: catalogue)

        let safariInspector = explainer.handle(
            KeyEvent(key: "i", modifiers: [.option, .command], appName: "Safari")
        )
        #expect(safariInspector?.appliesTo == "Safari")
        #expect(safariInspector?.whatItDid.localizedCaseInsensitiveContains("Web Inspector") == true)

        let chromeDevTools = explainer.handle(
            KeyEvent(key: "i", modifiers: [.option, .command], appName: "Google Chrome")
        )
        #expect(chromeDevTools?.appliesTo == "Google Chrome")
        #expect(chromeDevTools?.whatItDid.localizedCaseInsensitiveContains("DevTools") == true)
    }

    @Test("Only the last few shortcuts are kept in memory")
    func memoryHistoryIsBoundedAndClearable() throws {
        let catalogue = try ShortcutCatalogue.loadBundled()
        let explainer = ShortcutExplainer(catalogue: catalogue, maxHistory: 3)

        let keys = ["=", "-", "0", "h", "m"]
        for key in keys {
            explainer.handle(KeyEvent(key: key, modifiers: [.command]))
        }

        #expect(explainer.recentShortcuts.count == 3)
        #expect(explainer.recentShortcuts.map(\.keys) == ["⌘ M", "⌘ H", "⌘ 0"])
        #expect(explainer.lastShortcut?.keys == "⌘ M")

        explainer.clear()
        #expect(explainer.lastShortcut == nil)
        #expect(explainer.recentShortcuts.isEmpty)
    }

    @Test("Bundled catalogue has about 40+ valid shortcut entries")
    func bundledCatalogueIsValid() throws {
        let catalogue = try ShortcutCatalogue.loadBundled()
        #expect(catalogue.entries.count >= 40)

        for entry in catalogue.entries {
            #expect(!entry.app.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            #expect(!entry.normalizedKey.isEmpty)
            #expect(!entry.does.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            #expect(!entry.reverse.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            #expect(
                entry.modifierSet.contains(.command) || entry.modifierSet.contains(.control),
                "Catalogue entry \(entry.key) must include Command or Control"
            )
        }
    }
}
