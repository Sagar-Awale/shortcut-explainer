import AppKit
import ShortcutExplainerCore
import SwiftUI

@main
struct ShortcutExplainerApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private var viewModel: ExplainerViewModel?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let catalogue = (try? ShortcutCatalogue.loadBundled()) ?? ShortcutCatalogue(entries: [])
        let explainer = ShortcutExplainer(catalogue: catalogue)
        let source = MacKeyEventSource()
        let viewModel = ExplainerViewModel(explainer: explainer, source: source)
        self.viewModel = viewModel

        popover.contentSize = NSSize(width: 340, height: 260)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: PanelView(viewModel: viewModel))

        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "command", accessibilityDescription: "Shortcut explainer")
            button.action = #selector(togglePopover(_:))
            button.target = self
        }
        self.statusItem = statusItem

        viewModel.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        viewModel?.stop()
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            viewModel?.refreshPermission()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}
