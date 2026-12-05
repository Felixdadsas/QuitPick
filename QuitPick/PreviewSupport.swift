#if DEBUG
import Foundation

@MainActor
enum PreviewFactory {
    static func running() -> AppModel {
        let model = make(candidates: sampleCandidates, footprints: footprints)
        model.refresh()
        model.setChecked(false, "com.spotify.client")
        model.toggleKeep("com.apple.Terminal")
        return model
    }

    static func keepList() -> AppModel {
        let store = MemoryKeepListStore(
            list: KeepList(
                bundleIdentifiers: ["com.apple.Terminal", "com.figma.Desktop"],
                displayNames: [
                    "com.apple.Terminal": "Terminal",
                    "com.figma.Desktop": "Figma",
                ]
            )
        )
        let model = make(
            candidates: sampleCandidates,
            footprints: footprints,
            store: store
        )
        model.refresh()
        model.page = .keepList
        return model
    }

    static func empty() -> AppModel {
        let model = make(candidates: [], footprints: [:])
        model.refresh()
        return model
    }

    private static func make(
        candidates: [AppCandidate],
        footprints: [Int32: UInt64],
        store: MemoryKeepListStore = MemoryKeepListStore()
    ) -> AppModel {
        AppModel(
            source: StaticAppSource(candidates: candidates),
            quitter: StaticQuitter(),
            memoryReader: StaticMemory(footprints: footprints, snapshot: sampleMemory),
            store: store,
            activity: IdleActivityMonitor(),
            currentBundleIdentifier: AppSafety.ownBundleIdentifier,
            quitSelfHandler: {},
            startsUpdating: false
        )
    }

    private static let sampleMemory = MemorySnapshot(
        usedBytes: 12_034_965_504,
        totalBytes: 17_179_869_184,
        pressure: .normal
    )

    private static let footprints: [Int32: UInt64] = [
        101: 1_932_735_283,
        102: 671_088_640,
        103: 293_601_280,
        104: 167_772_160,
        105: 94_371_840,
    ]

    private static let sampleCandidates: [AppCandidate] = [
        AppCandidate(
            bundleIdentifier: "com.google.Chrome",
            bundlePath: "/Applications/Google Chrome.app",
            localizedName: "Google Chrome",
            processIdentifier: 101,
            activation: .regular
        ),
        AppCandidate(
            bundleIdentifier: "com.tinyspeck.slackmacgap",
            bundlePath: "/Applications/Slack.app",
            localizedName: "Slack",
            processIdentifier: 102,
            activation: .regular
        ),
        AppCandidate(
            bundleIdentifier: "com.spotify.client",
            bundlePath: "/Applications/Spotify.app",
            localizedName: "Spotify",
            processIdentifier: 103,
            activation: .regular
        ),
        AppCandidate(
            bundleIdentifier: "com.apple.Notes",
            bundlePath: "/System/Applications/Notes.app",
            localizedName: "Notes",
            processIdentifier: 104,
            activation: .regular
        ),
        AppCandidate(
            bundleIdentifier: "com.apple.Terminal",
            bundlePath: "/System/Applications/Utilities/Terminal.app",
            localizedName: "Terminal",
            processIdentifier: 105,
            activation: .regular
        ),
        AppCandidate(
            bundleIdentifier: "com.apple.finder",
            bundlePath: "/System/Library/CoreServices/Finder.app",
            localizedName: "Finder",
            processIdentifier: 1,
            activation: .regular
        ),
        AppCandidate(
            bundleIdentifier: "com.apple.SystemSettings",
            bundlePath: "/System/Applications/System Settings.app",
            localizedName: "System Settings",
            processIdentifier: 2,
            activation: .regular
        ),
    ]
}

@MainActor
private struct StaticAppSource: RunningAppProviding {
    var candidates: [AppCandidate]
    func snapshot() -> [AppCandidate] { candidates }
}

@MainActor
private struct StaticQuitter: AppQuitRequesting {
    func requestQuit(pid: Int32) -> QuitAttempt { .requested }
}

@MainActor
private struct StaticMemory: MemoryReading {
    var footprints: [Int32: UInt64]
    var snapshot: MemorySnapshot

    func footprint(pid: Int32) -> UInt64? { footprints[pid] }

    func systemSnapshot() -> MemorySnapshot { snapshot }
}
#endif
