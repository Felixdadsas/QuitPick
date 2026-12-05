import SwiftUI

struct KeepListView: View {
    var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Button {
                    model.page = .running
                } label: {
                    Label(L10n.back, systemImage: "chevron.left")
                }
                .buttonStyle(.borderless)
                Spacer()
                Text(L10n.keepList)
                    .font(.headline)
            }
            .padding(.horizontal, 10)
            .padding(.top, 10)
            .padding(.bottom, 6)

            Text(L10n.keepExplanation)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14)
                .padding(.bottom, 8)

            if model.keepEntries.isEmpty {
                Text(L10n.keepEmpty)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
                    .padding(.horizontal, 14)
                    .padding(.top, 8)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(model.keepEntries.enumerated()), id: \.element.id) { index, entry in
                            KeepRow(entry: entry) {
                                model.unpin(entry.bundleIdentifier)
                            }
                            if index < model.keepEntries.count - 1 {
                                Divider().padding(.leading, 14)
                            }
                        }
                    }
                }
                .frame(maxHeight: min(CGFloat(model.keepEntries.count) * 52, 320))
            }

            Spacer(minLength: 0)
            Divider()

            VStack(spacing: 2) {
                Button(L10n.quitSelf) {
                    model.quitSelf()
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .padding(.top, 6)

                Text(model.versionCaption)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity)
        }
        .frame(minHeight: 280)
    }
}

private struct KeepRow: View {
    var entry: KeepEntry
    var onRemove: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.name)
                    .lineLimit(1)
                Text(entry.bundleIdentifier)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if !entry.isRunning {
                    Text(L10n.notRunning)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            Button(L10n.remove, action: onRemove)
                .buttonStyle(.borderless)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
    }
}
