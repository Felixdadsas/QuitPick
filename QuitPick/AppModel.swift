import AppKit
import Observation

enum PanelPage: Equatable {
    case running
    case keepList
}

struct KeepEntry: Identifiable, Equatable {
    var bundleIdentifier: String
    var name: String
    var isRunning: Bool
    var id: String { bundleIdentifier }
}

@MainActor
@Observable
final class AppModel {
    private(set) var rows: [RunningAppRow] = []
    private(set) var keepList = KeepList()
    private(set) var memory: MemorySnapshot?
    private(set) var banner: String?
    var page: PanelPage = .running

    @ObservationIgnored private var selection = SelectionModel()
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var bannerToken: UUID?
    @ObservationIgnored private var started = false
    @ObservationIgnored private let source: any RunningAppProviding
    @ObservationIgnored private let quitter: any AppQuitRequesting
    @ObservationIgnored private let memoryReader: any MemoryReading
    @ObservationIgnored private let store: any KeepListStoring
    @ObservationIgnored private let activity: any AppLifecycleWatching
    @ObservationIgnored private let currentBundleIdentifier: String?
    @ObservationIgnored var quitSelfHandler: () -> Void

    init(
        source: any RunningAppProviding,
        quitter: any AppQuitRequesting,
        memoryReader: any MemoryReading,
        store: any KeepListStoring,
        activity: any AppLifecycleWatching,
        currentBundleIdentifier: String?,
        quitSelfHandler: @escaping () -> Void,
        startsUpdating: Bool
    ) {
        self.source = source
        self.quitter = quitter
        self.memoryReader = memoryReader
        self.store = store
        self.activity = activity
        self.currentBundleIdentifier = currentBundleIdentifier
        self.quitSelfHandler = quitSelfHandler
        self.keepList = store.load()
        if startsUpdating {
            startUpdatingIfNeeded()
        }
    }

    static func live() -> AppModel {
        AppModel(
            source: WorkspaceAppSource(),
            quitter: WorkspaceQuitter(currentBundleIdentifier: Bundle.main.bundleIdentifier),
            memoryReader: LiveMemoryProbe(),
            store: UserDefaultsKeepListStore(),
            activity: WorkspaceActivityMonitor(),
            currentBundleIdentifier: Bundle.main.bundleIdentifier,
            quitSelfHandler: { NSApplication.shared.terminate(nil) },
            startsUpdating: true
        )
    }

    var selectedCount: Int {
        QuitPlan.bundleIdentifiersToQuit(
            rows: rows,
            selection: selection,
            keepList: keepList.bundleIdentifiers
        ).count
    }

    var keepEntries: [KeepEntry] {
        keepList.bundleIdentifiers.map { id in
            KeepEntry(
                bundleIdentifier: id,
                name: keepList.displayNames[id]
                    ?? rows.first { $0.bundleIdentifier == id }?.name
                    ?? id,
                isRunning: rows.contains { $0.bundleIdentifier == id }
            )
        }
        .sorted { lhs, rhs in
            lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
    }

    var versionCaption: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        return "\(L10n.menuLabel) \(version)"
    }

    func isChecked(_ bundleIdentifier: String) -> Bool {
        selection.isSelected(
            bundleIdentifier: bundleIdentifier,
            keepList: keepList.bundleIdentifiers
        )
    }

    func isKept(_ bundleIdentifier: String) -> Bool {
        keepList.contains(bundleIdentifier)
    }

    func setChecked(_ checked: Bool, _ bundleIdentifier: String) {
        updateSelection { $0.setSelected(checked, bundleIdentifier: bundleIdentifier) }
    }

    func toggleKeep(_ bundleIdentifier: String) {
        updateKeepList { list in
            if list.contains(bundleIdentifier) {
                list.unpin(bundleIdentifier: bundleIdentifier)
            } else {
                let name = rows.first { $0.bundleIdentifier == bundleIdentifier }?.name
                    ?? list.displayNames[bundleIdentifier]
                    ?? bundleIdentifier
                list.pin(bundleIdentifier: bundleIdentifier, displayName: name)
            }
        }
        updateSelection { $0.clearOverride(bundleIdentifier: bundleIdentifier) }
    }

    func unpin(_ bundleIdentifier: String) {
        updateKeepList { $0.unpin(bundleIdentifier: bundleIdentifier) }
        updateSelection { $0.clearOverride(bundleIdentifier: bundleIdentifier) }
    }

    func selectAll() {
        updateSelection { $0.selectAll(bundleIdentifiers: rows.map(\.bundleIdentifier)) }
    }

    func selectNone() {
        updateSelection { $0.selectNone(bundleIdentifiers: rows.map(\.bundleIdentifier)) }
    }

    func quitSelected() {
        let ids = QuitPlan.bundleIdentifiersToQuit(
            rows: rows,
            selection: selection,
            keepList: keepList.bundleIdentifiers
        )
        let targets = rows.filter { ids.contains($0.bundleIdentifier) }
        guard !targets.isEmpty else {
            showBanner(L10n.needSelection)
            return
        }

        var requested = 0
        var refused: [String] = []
        for row in targets {
            var didRequest = false
            var didRefuse = false
            for pid in row.processIdentifiers {
                switch quitter.requestQuit(pid: pid) {
                case .requested:
                    didRequest = true
                case .notRunning:
                    break
                case .refused:
                    didRefuse = true
                }
            }
            if didRefuse {
                refused.append(row.name)
            } else if didRequest {
                requested += 1
            }
        }

        if requested > 0 && refused.isEmpty {
            showBanner(L10n.asked(requested))
        } else if requested > 0 {
            showBanner(L10n.partial(requested, refused))
        } else if !refused.isEmpty {
            showBanner(L10n.failed(refused))
        } else {
            showBanner(L10n.alreadyGone)
        }
        refresh()
    }

    func quitSelf() {
        quitSelfHandler()
    }

    func refresh() {
        let snapshots = source.snapshot().compactMap { candidate -> ProcessSnapshot? in
            guard AppSafety.eligibility(
                of: candidate,
                currentBundleIdentifier: currentBundleIdentifier
            ) == .eligible else {
                return nil
            }
            return ProcessSnapshot(
                candidate: candidate,
                memoryBytes: memoryReader.footprint(pid: candidate.processIdentifier)
            )
        }
        rows = AppListBuilder.rows(
            from: snapshots,
            currentBundleIdentifier: currentBundleIdentifier
        )
        updateSelection { $0.prune(keeping: Set(rows.map(\.bundleIdentifier))) }
        refreshStoredNames()
        memory = memoryReader.systemSnapshot()
    }

    func startUpdatingIfNeeded() {
        guard !started else { return }
        started = true
        refresh()
        activity.start { [weak self] in
            self?.refresh()
        }
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func refreshStoredNames() {
        var changed = false
        var list = keepList
        for row in rows where list.contains(row.bundleIdentifier) {
            if list.displayNames[row.bundleIdentifier] != row.name {
                list.pin(bundleIdentifier: row.bundleIdentifier, displayName: row.name)
                changed = true
            }
        }
        if changed {
            keepList = list
            store.save(list)
        }
    }

    private func updateSelection(_ body: (inout SelectionModel) -> Void) {
        var copy = selection
        body(&copy)
        if copy != selection {
            selection = copy
        }
    }

    private func updateKeepList(_ body: (inout KeepList) -> Void) {
        var copy = keepList
        body(&copy)
        guard copy != keepList else { return }
        keepList = copy
        store.save(copy)
    }

    private func showBanner(_ text: String) {
        banner = text
        let token = UUID()
        bannerToken = token
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(6))
            if bannerToken == token {
                banner = nil
            }
        }
    }
}
