import AppKit
import ApplicationServices
import ShortcutExplainerCore

/// macOS-specific key event adapter.
/// Drops normal typing immediately at the OS event boundary before extracting
/// characters or passing anything to the core.
final class MacKeyEventSource: KeyEventSource {
    private var globalMonitor: Any?
    private var localMonitor: Any?

    static var hasAccessibilityPermission: Bool {
        AXIsProcessTrusted()
    }

    func start(onEvent: @escaping @Sendable (KeyEvent) -> Void) {
        stop()

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
            guard let keyEvent = Self.translate(event) else { return }
            onEvent(keyEvent)
        }

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if let keyEvent = Self.translate(event) {
                onEvent(keyEvent)
            }
            return event
        }
    }

    func stop() {
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
            self.globalMonitor = nil
        }
        if let localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }
    }

    deinit {
        stop()
    }

    /// Translates an NSEvent into a portable KeyEvent, returning `nil` immediately
    /// if neither Command nor Control is held (so normal typing is never inspected).
    static func translate(_ event: NSEvent) -> KeyEvent? {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard flags.contains(.command) || flags.contains(.control) else {
            return nil
        }

        var modifiers: Set<Modifier> = []
        if flags.contains(.command) { modifiers.insert(.command) }
        if flags.contains(.control) { modifiers.insert(.control) }
        if flags.contains(.option) { modifiers.insert(.option) }
        if flags.contains(.shift) { modifiers.insert(.shift) }

        guard let key = keyName(from: event), !key.isEmpty else {
            return nil
        }

        let appName = NSWorkspace.shared.frontmostApplication?.localizedName
        return KeyEvent(key: key, modifiers: modifiers, appName: appName)
    }

    /// Keys that type no character, by their key code.
    private static let namedKeys: [UInt16: String] = [
        122: "f1", 120: "f2", 99: "f3", 118: "f4", 96: "f5", 97: "f6",
        98: "f7", 100: "f8", 101: "f9", 109: "f10", 103: "f11", 111: "f12",
        115: "home", 119: "end", 116: "pageup", 121: "pagedown"
    ]

    private static func keyName(from event: NSEvent) -> String? {
        if let name = namedKeys[event.keyCode] {
            return name
        }
        switch event.keyCode {
        case 36, 76: return "return"
        case 48: return "tab"
        case 49: return "space"
        case 51, 117: return "backspace"
        case 53: return "escape"
        case 123: return "left"
        case 124: return "right"
        case 125: return "down"
        case 126: return "up"
        default:
            let typed = event.charactersIgnoringModifiers?.lowercased()
            if let first = typed?.first, first.isLetter || first.isNumber {
                return typed
            }
            // This still includes Shift: Shift+Command+5 arrives as "%". Use the
            // character the key types on its own.
            return event.characters(byApplyingModifiers: [])?.lowercased() ?? typed
        }
    }
}
