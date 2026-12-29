import Foundation

/// Modifier keys that can accompany a key press.
public enum Modifier: String, Codable, CaseIterable, Hashable, Sendable {
    case control
    case option
    case shift
    case command

    /// Canonical display order on macOS menus and tooltips.
    public static let displayOrder: [Modifier] = [.control, .option, .shift, .command]

    public var symbol: String {
        switch self {
        case .control: return "⌃"
        case .option: return "⌥"
        case .shift: return "⇧"
        case .command: return "⌘"
        }
    }
}

/// A platform-independent key press event.
public struct KeyEvent: Equatable, Sendable {
    public let key: String
    public let modifiers: Set<Modifier>
    public let appName: String?

    public init(key: String, modifiers: Set<Modifier>, appName: String? = nil) {
        self.key = key
        self.modifiers = modifiers
        self.appName = appName
    }

    /// Normalized key identifier used for catalogue lookup.
    public var normalizedKey: String {
        Self.normalizeKey(key)
    }

    /// Only key presses that include Command or Control count as shortcuts.
    /// Plain typing, Shift, and Option on its own (used for accented letters)
    /// are treated as normal typing and dropped before storage or logging.
    public var isShortcut: Bool {
        !normalizedKey.isEmpty && (modifiers.contains(.command) || modifiers.contains(.control))
    }

    /// Human-readable representation of the key combination (e.g. "⌘ =").
    public var displayLabel: String {
        let modifierSymbols = Modifier.displayOrder
            .filter { modifiers.contains($0) }
            .map(\.symbol)
        let keyDisplay = Self.displayKey(normalizedKey)
        if modifierSymbols.isEmpty {
            return keyDisplay
        }
        return (modifierSymbols + [keyDisplay]).joined(separator: " ")
    }

    public static func normalizeKey(_ raw: String) -> String {
        let lower = raw.lowercased()
        if lower == " " {
            return "space"
        }
        let trimmed = lower.trimmingCharacters(in: .whitespacesAndNewlines)
        switch trimmed {
        case "+":
            return "="
        case "enter":
            return "return"
        case "delete", "del":
            return "backspace"
        case "esc":
            return "escape"
        case "grave", "backtick":
            return "`"
        default:
            return trimmed
        }
    }

    private static func displayKey(_ normalized: String) -> String {
        switch normalized {
        case "space": return "Space"
        case "return": return "Return"
        case "tab": return "Tab"
        case "backspace": return "Delete"
        case "escape": return "Esc"
        case "up": return "↑"
        case "down": return "↓"
        case "left": return "←"
        case "right": return "→"
        case "home": return "Home"
        case "end": return "End"
        case "pageup": return "Page Up"
        case "pagedown": return "Page Down"
        default:
            return normalized.uppercased()
        }
    }
}

/// Platform adapter interface for feeding key events into the core.
/// macOS, Windows, and Linux frontends each provide a small implementation.
public protocol KeyEventSource: AnyObject {
    func start(onEvent: @escaping @Sendable (KeyEvent) -> Void)
    func stop()
}
