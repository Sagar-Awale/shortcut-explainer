import Foundation
import ShortcutExplainerCore

@MainActor
final class ExplainerViewModel: ObservableObject {
    @Published private(set) var lastShortcut: ExplainedShortcut?
    @Published private(set) var recentShortcuts: [ExplainedShortcut] = []
    @Published private(set) var hasAccessibilityPermission: Bool

    private let explainer: ShortcutExplainer
    private let source: KeyEventSource

    init(explainer: ShortcutExplainer, source: KeyEventSource) {
        self.explainer = explainer
        self.source = source
        self.hasAccessibilityPermission = MacKeyEventSource.hasAccessibilityPermission
    }

    func start() {
        refreshPermission()
        source.start { [weak self] event in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.explainer.handle(event) != nil {
                    self.lastShortcut = self.explainer.lastShortcut
                    self.recentShortcuts = self.explainer.recentShortcuts
                }
            }
        }
    }

    func stop() {
        source.stop()
    }

    func clear() {
        explainer.clear()
        lastShortcut = nil
        recentShortcuts = []
    }

    func refreshPermission() {
        hasAccessibilityPermission = MacKeyEventSource.hasAccessibilityPermission
    }
}
