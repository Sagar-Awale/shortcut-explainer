import Foundation

/// One entry in the plain-data shortcut catalogue.
public struct ShortcutEntry: Codable, Equatable, Sendable {
    public let app: String
    public let modifiers: [Modifier]
    public let key: String
    public let does: String
    public let reverse: String

    public init(
        app: String,
        modifiers: [Modifier],
        key: String,
        does: String,
        reverse: String
    ) {
        self.app = app
        self.modifiers = modifiers
        self.key = key
        self.does = does
        self.reverse = reverse
    }

    public var modifierSet: Set<Modifier> {
        Set(modifiers)
    }

    public var normalizedKey: String {
        KeyEvent.normalizeKey(key)
    }

    public var isUniversal: Bool {
        let lower = app.lowercased()
        return lower == "any app" || lower == "macos" || lower == "*"
    }
}

public enum CatalogueError: Error, LocalizedError {
    case bundledCatalogueMissing

    public var errorDescription: String? {
        switch self {
        case .bundledCatalogueMissing:
            return "The bundled shortcut catalogue (catalogue.json) could not be found."
        }
    }
}

/// In-memory lookup table loaded from a plain JSON data file.
public struct ShortcutCatalogue: Sendable {
    public let entries: [ShortcutEntry]

    public init(entries: [ShortcutEntry]) {
        self.entries = entries
    }

    public static func loadBundled() throws -> ShortcutCatalogue {
        guard let url = Bundle.module.url(forResource: "catalogue", withExtension: "json") else {
            throw CatalogueError.bundledCatalogueMissing
        }
        return try load(from: url)
    }

    public static func load(from url: URL) throws -> ShortcutCatalogue {
        let data = try Data(contentsOf: url)
        return try load(from: data)
    }

    public static func load(from data: Data) throws -> ShortcutCatalogue {
        let entries = try JSONDecoder().decode([ShortcutEntry].self, from: data)
        return ShortcutCatalogue(entries: entries)
    }

    /// Finds the best matching catalogue entry for a shortcut event.
    /// Prefers an exact app match before falling back to universal ("Any app" / "macOS") entries.
    public func lookup(_ event: KeyEvent) -> ShortcutEntry? {
        guard event.isShortcut else {
            return nil
        }

        if let exact = match(modifiers: event.modifiers, key: event.normalizedKey, appName: event.appName) {
            return exact
        }

        // On many keyboards, typing "+" requires holding Shift with "=".
        // Treat Shift+Command+= (and Option+Shift+Command+=) as Command+= if no shifted entry exists.
        if event.normalizedKey == "=", event.modifiers.contains(.shift) {
            let withoutShift = event.modifiers.subtracting([.shift])
            if let fallback = match(modifiers: withoutShift, key: "=", appName: event.appName) {
                return fallback
            }
        }

        return nil
    }

    private func match(modifiers: Set<Modifier>, key: String, appName: String?) -> ShortcutEntry? {
        let candidates = entries.filter {
            $0.modifierSet == modifiers && $0.normalizedKey == key
        }
        guard !candidates.isEmpty else {
            return nil
        }

        if let appName, !appName.isEmpty {
            let lowerApp = appName.lowercased()
            if let appMatch = candidates.first(where: { $0.app.lowercased() == lowerApp }) {
                return appMatch
            }
        }

        return candidates.first(where: \.isUniversal)
    }
}
