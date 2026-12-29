import Foundation

/// The user-facing explanation of a single shortcut press.
public struct ExplainedShortcut: Equatable, Sendable, Identifiable {
    public static let unknownMessage = "This shortcut isn't in the catalogue yet."

    public let id: UUID
    public let keys: String
    public let appName: String?
    public let appliesTo: String?
    public let whatItDid: String
    public let howToReverse: String?
    public let isKnown: Bool
    public let timestamp: Date

    public init(
        id: UUID = UUID(),
        keys: String,
        appName: String?,
        appliesTo: String?,
        whatItDid: String,
        howToReverse: String?,
        isKnown: Bool,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.keys = keys
        self.appName = appName
        self.appliesTo = appliesTo
        self.whatItDid = whatItDid
        self.howToReverse = howToReverse
        self.isKnown = isKnown
        self.timestamp = timestamp
    }
}

/// Core shortcut listener and in-memory history.
/// Drops normal typing immediately before storage or callbacks, keeps only
/// the last few shortcuts in RAM, and never touches disk or the network.
public final class ShortcutExplainer {
    public let catalogue: ShortcutCatalogue
    public let maxHistory: Int

    /// Most recent shortcuts first, capped at `maxHistory`.
    public private(set) var recentShortcuts: [ExplainedShortcut] = []

    /// Optional observer invoked only when a real shortcut is processed.
    public var onShortcut: ((ExplainedShortcut) -> Void)?

    public var lastShortcut: ExplainedShortcut? {
        recentShortcuts.first
    }

    public init(catalogue: ShortcutCatalogue, maxHistory: Int = 5) {
        self.catalogue = catalogue
        self.maxHistory = max(1, maxHistory)
    }

    /// Processes a raw key event.
    /// Returns `nil` immediately for normal typing without storing or emitting anything.
    @discardableResult
    public func handle(_ event: KeyEvent, at date: Date = Date()) -> ExplainedShortcut? {
        guard event.isShortcut else {
            return nil
        }

        let explained: ExplainedShortcut
        if let entry = catalogue.lookup(event) {
            explained = ExplainedShortcut(
                keys: event.displayLabel,
                appName: event.appName,
                appliesTo: entry.app,
                whatItDid: entry.does,
                howToReverse: entry.reverse,
                isKnown: true,
                timestamp: date
            )
        } else {
            explained = ExplainedShortcut(
                keys: event.displayLabel,
                appName: event.appName,
                appliesTo: nil,
                whatItDid: ExplainedShortcut.unknownMessage,
                howToReverse: nil,
                isKnown: false,
                timestamp: date
            )
        }

        recentShortcuts.insert(explained, at: 0)
        if recentShortcuts.count > maxHistory {
            recentShortcuts.removeLast(recentShortcuts.count - maxHistory)
        }

        onShortcut?(explained)
        return explained
    }

    /// Clears the in-memory shortcut history.
    public func clear() {
        recentShortcuts.removeAll()
    }
}
