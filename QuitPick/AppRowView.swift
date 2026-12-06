import AppKit
import SwiftUI

struct AppRowView: View {
    let row: RunningAppRow
    let checked: Bool
    let kept: Bool
    let onChecked: (Bool) -> Void
    let onToggleKeep: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Toggle(
                isOn: Binding(get: { checked }, set: onChecked)
            ) {
                HStack(spacing: 8) {
                    AppIcon(path: row.bundlePath)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(row.name)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        if kept {
                            Text(L10n.keepBadge)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .toggleStyle(.checkbox)
            .accessibilityValue(Text(memoryText))

            Spacer(minLength: 8)

            Text(memoryText)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(minWidth: 58, alignment: .trailing)
                .accessibilityHidden(true)

            Button(action: onToggleKeep) {
                Image(systemName: kept ? "pin.fill" : "pin")
                    .frame(width: 16, height: 16)
            }
            .buttonStyle(.borderless)
            .foregroundStyle(kept ? Color.accentColor : Color.secondary)
            .help(kept ? L10n.keepUnpin : L10n.keepPin)
            .accessibilityLabel(kept ? L10n.keepUnpin : L10n.keepPin)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 5)
    }

    private var memoryText: String {
        guard let bytes = row.memoryBytes else { return L10n.unknownMemory }
        return ByteFormatting.memoryString(bytes)
    }
}

private struct AppIcon: View {
    var path: String

    var body: some View {
        Image(nsImage: NSWorkspace.shared.icon(forFile: path))
            .resizable()
            .interpolation(.high)
            .frame(width: 20, height: 20)
            .accessibilityHidden(true)
    }
}
