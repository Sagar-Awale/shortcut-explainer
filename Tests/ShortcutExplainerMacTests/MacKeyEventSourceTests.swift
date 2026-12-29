import AppKit
import Testing
@testable import ShortcutExplainerCore
@testable import ShortcutExplainerMac

/// Builds the key press in this process only. Nothing is sent to the system.
private func press(_ keyCode: CGKeyCode, _ flags: CGEventFlags) throws -> NSEvent {
    let event = try #require(CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: true))
    event.flags = flags
    return try #require(NSEvent(cgEvent: event))
}

/// Key code 23 is "5" and 50 is "`" only on US-style keyboard layouts.
private let hasUSLayout =
    (try? press(23, [.maskCommand]).characters(byApplyingModifiers: [])) == "5"
    && (try? press(50, [.maskCommand]).characters(byApplyingModifiers: [])) == "`"

@Suite("macOS key event tests")
struct MacKeyEventSourceTests {

    @Test("Shift does not change which key was pressed", .enabled(if: hasUSLayout))
    func shiftedKeysMatchTheCatalogue() throws {
        let explainer = ShortcutExplainer(catalogue: try ShortcutCatalogue.loadBundled())
        let presses: [(code: CGKeyCode, flags: CGEventFlags, keys: String)] = [
            (23, [.maskShift, .maskCommand], "⇧ ⌘ 5"),
            (47, [.maskShift, .maskCommand], "⇧ ⌘ ."),
            (24, [.maskShift, .maskCommand], "⇧ ⌘ ="),
            (6, [.maskShift, .maskCommand], "⇧ ⌘ Z"),
            (50, [.maskCommand], "⌘ `"),
            (28, [.maskControl, .maskAlternate, .maskCommand], "⌃ ⌥ ⌘ 8"),
            (2, [.maskAlternate, .maskCommand], "⌥ ⌘ D")
        ]

        for press in presses {
            var event = try #require(MacKeyEventSource.translate(try ShortcutExplainerMacTests.press(press.code, press.flags)))
            event = KeyEvent(key: event.key, modifiers: event.modifiers, appName: "Finder")
            let explained = explainer.handle(event)
            #expect(explained?.keys == press.keys)
            #expect(explained?.isKnown == true, "\(press.keys) is in the catalogue")
        }
    }

    @Test("Keys that type nothing get a readable name")
    func namedKeys() throws {
        let presses: [(code: CGKeyCode, keys: String)] = [
            (122, "⌃ F1"), (96, "⌃ F5"), (111, "⌃ F12"), (115, "⌃ Home"), (116, "⌃ Page Up"),
            (126, "⌃ ↑"), (53, "⌃ Esc"), (49, "⌃ Space")
        ]
        for press in presses {
            let event = try ShortcutExplainerMacTests.press(press.code, [.maskControl, .maskSecondaryFn])
            #expect(MacKeyEventSource.translate(event)?.displayLabel == press.keys)
        }
    }

    @Test("Normal typing is dropped before the key is read")
    func normalTypingIsDropped() throws {
        for flags: CGEventFlags in [[], [.maskShift], [.maskAlternate], [.maskAlternate, .maskShift]] {
            #expect(MacKeyEventSource.translate(try press(0, flags)) == nil)
        }
    }
}
