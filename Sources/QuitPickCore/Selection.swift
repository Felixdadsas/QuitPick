import Foundation

/// Which listed apps are checked.
///
/// Apps on the keep list stay unchecked unless the user checks that row.
/// Other apps follow `preferSelected`, which starts out true so one click
/// can quit the apps the user has not asked to keep.
public struct SelectionModel: Equatable, Sendable {
    public private(set) var preferSelected: Bool
    public private(set) var overrides: [String: Bool]

    public init(preferSelected: Bool = true, overrides: [String: Bool] = [:]) {
        self.preferSelected = preferSelected
        self.overrides = overrides
    }

    public func isSelected(bundleIdentifier: String, keepList: Set<String>) -> Bool {
        if keepList.contains(bundleIdentifier) {
            return overrides[bundleIdentifier] ?? false
        }
        if let override = overrides[bundleIdentifier] {
            return override
        }
        return preferSelected
    }

    public mutating func setSelected(_ selected: Bool, bundleIdentifier: String) {
        overrides[bundleIdentifier] = selected
    }

    public mutating func clearOverride(bundleIdentifier: String) {
        overrides.removeValue(forKey: bundleIdentifier)
    }

    /// Checks every app that is not on the keep list. Kept apps stay unchecked.
    public mutating func selectAll(bundleIdentifiers: [String]) {
        preferSelected = true
        for id in bundleIdentifiers {
            overrides.removeValue(forKey: id)
        }
    }

    public mutating func selectNone(bundleIdentifiers: [String]) {
        preferSelected = false
        for id in bundleIdentifiers {
            overrides.removeValue(forKey: id)
        }
    }

    public func selectedBundleIdentifiers(
        from bundleIdentifiers: [String],
        keepList: Set<String>
    ) -> [String] {
        bundleIdentifiers.filter { isSelected(bundleIdentifier: $0, keepList: keepList) }
    }

    public mutating func prune(keeping bundleIdentifiers: Set<String>) {
        overrides = overrides.filter { bundleIdentifiers.contains($0.key) }
    }
}
