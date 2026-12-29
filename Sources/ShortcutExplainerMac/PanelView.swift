import AppKit
import ShortcutExplainerCore
import SwiftUI

struct PanelView: View {
    @ObservedObject var viewModel: ExplainerViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            if !viewModel.hasAccessibilityPermission {
                permissionNotice
            }

            Divider()

            if let shortcut = viewModel.lastShortcut {
                lastShortcutSection(shortcut)
            } else {
                emptyState
            }

            if viewModel.recentShortcuts.count > 1 {
                Divider()
                earlierSection
            }

            Divider()
            footer
        }
        .padding(14)
        .frame(width: 340)
        .onAppear {
            viewModel.refreshPermission()
        }
    }

    private var header: some View {
        HStack {
            Text("Shortcut explainer")
                .font(.headline)
            Spacer()
            if !viewModel.recentShortcuts.isEmpty {
                Button("Clear") {
                    viewModel.clear()
                }
                .buttonStyle(.borderless)
                .font(.caption)
            }
        }
    }

    private var permissionNotice: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Accessibility permission is needed to notice shortcuts pressed in other apps.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("Open Accessibility Settings") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                    NSWorkspace.shared.open(url)
                }
            }
            .controlSize(.small)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 6))
    }

    private func lastShortcutSection(_ shortcut: ExplainedShortcut) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(shortcut.keys)
                    .font(.system(.title2, design: .monospaced).weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 6))

                Spacer()

                if let app = shortcut.appName ?? shortcut.appliesTo {
                    Text(app)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("What it did")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(shortcut.whatItDid)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let reverse = shortcut.howToReverse {
                VStack(alignment: .leading, spacing: 4) {
                    Text("How to reverse it")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(reverse)
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("No shortcut pressed yet")
                .font(.subheadline.weight(.medium))
            Text("Press any Command or Control shortcut and this panel will explain what it did and how to undo it. Normal typing is ignored.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 6)
    }

    private var earlierSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Earlier")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            ForEach(viewModel.recentShortcuts.dropFirst()) { item in
                HStack(alignment: .top, spacing: 8) {
                    Text(item.keys)
                        .font(.system(.caption, design: .monospaced).weight(.medium))
                        .frame(minWidth: 56, alignment: .leading)
                    Text(item.whatItDid)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
    }

    private var footer: some View {
        HStack {
            Text("Stays on your computer")
                .font(.caption2)
                .foregroundStyle(.tertiary)
            Spacer()
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.borderless)
            .font(.caption)
        }
    }
}
