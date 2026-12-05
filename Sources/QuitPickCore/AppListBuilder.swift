import Foundation

public struct ProcessSnapshot: Equatable, Sendable {
    public var candidate: AppCandidate
    public var memoryBytes: UInt64?

    public init(candidate: AppCandidate, memoryBytes: UInt64? = nil) {
        self.candidate = candidate
        self.memoryBytes = memoryBytes
    }
}

public struct RunningAppRow: Equatable, Sendable, Identifiable {
    public var bundleIdentifier: String
    public var name: String
    public var bundlePath: String
    public var processIdentifiers: [Int32]
    public var memoryBytes: UInt64?
    public var id: String { bundleIdentifier }

    public init(
        bundleIdentifier: String,
        name: String,
        bundlePath: String,
        processIdentifiers: [Int32],
        memoryBytes: UInt64?
    ) {
        self.bundleIdentifier = bundleIdentifier
        self.name = name
        self.bundlePath = bundlePath
        self.processIdentifiers = processIdentifiers
        self.memoryBytes = memoryBytes
    }
}

public enum AppListBuilder {
    /// Groups eligible apps by bundle id. Ineligible processes are omitted,
    /// so a later quit plan cannot see Finder or other session processes.
    public static func rows(
        from processes: [ProcessSnapshot],
        currentBundleIdentifier: String?
    ) -> [RunningAppRow] {
        struct Accumulator {
            var name: String
            var bundlePath: String
            var pids: [Int32]
            var memory: UInt64?
        }

        var grouped: [String: Accumulator] = [:]
        var order: [String] = []

        for process in processes {
            let candidate = process.candidate
            guard AppSafety.eligibility(
                of: candidate,
                currentBundleIdentifier: currentBundleIdentifier
            ) == .eligible,
                let bundleID = candidate.bundleIdentifier?
                    .trimmingCharacters(in: .whitespacesAndNewlines),
                !bundleID.isEmpty
            else { continue }

            let trimmedName = candidate.localizedName
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let displayName = trimmedName.isEmpty ? bundleID : trimmedName
            let path = PathNormalization.normalize(candidate.bundlePath ?? "")

            if var existing = grouped[bundleID] {
                existing.pids.append(candidate.processIdentifier)
                if let bytes = process.memoryBytes {
                    existing.memory = (existing.memory ?? 0) + bytes
                }
                if existing.name == bundleID, !trimmedName.isEmpty {
                    existing.name = displayName
                }
                grouped[bundleID] = existing
            } else {
                order.append(bundleID)
                grouped[bundleID] = Accumulator(
                    name: displayName,
                    bundlePath: path,
                    pids: [candidate.processIdentifier],
                    memory: process.memoryBytes
                )
            }
        }

        let built = order.compactMap { id -> RunningAppRow? in
            guard let item = grouped[id] else { return nil }
            return RunningAppRow(
                bundleIdentifier: id,
                name: item.name,
                bundlePath: item.bundlePath,
                processIdentifiers: item.pids,
                memoryBytes: item.memory
            )
        }
        return built.sorted(by: isBefore)
    }

    private static func isBefore(_ lhs: RunningAppRow, _ rhs: RunningAppRow) -> Bool {
        switch (lhs.memoryBytes, rhs.memoryBytes) {
        case let (left?, right?) where left != right:
            return left > right
        case (_?, nil):
            return true
        case (nil, _?):
            return false
        default:
            return nameAscending(lhs.name, rhs.name)
        }
    }

    private static func nameAscending(_ lhs: String, _ rhs: String) -> Bool {
        #if canImport(Darwin)
        return lhs.localizedStandardCompare(rhs) == .orderedAscending
        #else
        return lhs.lowercased() < rhs.lowercased()
        #endif
    }
}

public enum QuitPlan {
    /// The only bundle identifiers a click is allowed to quit.
    ///
    /// The result is the intersection of the visible rows and the checkboxes.
    /// Re-check the live process before sending the quit request.
    public static func bundleIdentifiersToQuit(
        rows: [RunningAppRow],
        selection: SelectionModel,
        keepList: Set<String>
    ) -> [String] {
        selection.selectedBundleIdentifiers(
            from: rows.map(\.bundleIdentifier),
            keepList: keepList
        )
    }
}
