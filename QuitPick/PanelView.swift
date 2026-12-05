import SwiftUI

struct PanelView: View {
    var model: AppModel

    var body: some View {
        Group {
            switch model.page {
            case .running:
                RunningAppsPage(model: model)
            case .keepList:
                KeepListView(model: model)
            }
        }
        .frame(width: 380)
    }
}

private struct RunningAppsPage: View {
    var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()

            if model.rows.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "macwindow")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text(L10n.emptyRunning)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 160)
                .padding(.horizontal, 20)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(model.rows.enumerated()), id: \.element.id) { index, row in
                            AppRowView(
                                row: row,
                                checked: model.isChecked(row.bundleIdentifier),
                                kept: model.isKept(row.bundleIdentifier),
                                onChecked: { model.setChecked($0, row.bundleIdentifier) },
                                onToggleKeep: { model.toggleKeep(row.bundleIdentifier) }
                            )
                            if index < model.rows.count - 1 {
                                Divider().padding(.leading, 36)
                            }
                        }
                    }
                }
                .frame(maxHeight: min(CGFloat(model.rows.count) * 46 + 8, 420))
            }

            Divider()
            footer
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Label(L10n.menuLabel, systemImage: "memorychip")
                    .font(.headline)
                    .labelStyle(.titleAndIcon)
                if let line = memoryLine {
                    Text(line)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            if let pressure = model.memory?.pressure, pressure != .unknown {
                PressurePill(level: pressure)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 10)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Button(L10n.selectAll) { model.selectAll() }
                    .buttonStyle(.borderless)
                    .help(L10n.selectAllHelp)
                Button(L10n.selectNone) { model.selectNone() }
                    .buttonStyle(.borderless)
                    .help(L10n.selectNoneHelp)
                Spacer(minLength: 4)
                Button(L10n.keepList) {
                    model.page = .keepList
                }
                .buttonStyle(.borderless)
            }
            .font(.callout)
            .padding(.horizontal, 6)

            if let banner = model.banner {
                Text(banner)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
            }

            Button(action: model.quitSelected) {
                Text(L10n.quitSelectedCount(model.selectedCount))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(model.selectedCount == 0)
            .keyboardShortcut(.defaultAction)
            .help(L10n.quitHelp)
            .accessibilityIdentifier("quitpick.quitSelected")
            .padding(.horizontal, 14)

            Text(L10n.footerNote)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14)
                .padding(.bottom, 4)
        }
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    private var memoryLine: String? {
        guard let used = model.memory?.usedBytes, let total = model.memory?.totalBytes else {
            return nil
        }
        return L10n.usedMemory(
            ByteFormatting.memoryString(used),
            ByteFormatting.memoryString(total)
        )
    }
}

private struct PressurePill: View {
    var level: PressureLevel

    var body: some View {
        Text(title)
            .font(.caption.weight(.medium))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.14), in: Capsule())
    }

    private var title: String {
        switch level {
        case .normal: L10n.pressureNormal
        case .warning: L10n.pressureWarning
        case .critical: L10n.pressureCritical
        case .unknown: ""
        }
    }

    private var color: Color {
        switch level {
        case .normal: .secondary
        case .warning: .orange
        case .critical: .red
        case .unknown: .secondary
        }
    }
}

#if DEBUG
#Preview("Running") {
    PanelView(model: PreviewFactory.running())
}

#Preview("Keep list") {
    PanelView(model: PreviewFactory.keepList())
}

#Preview("Empty") {
    PanelView(model: PreviewFactory.empty())
}
#endif
