import Foundation

/// Apps that stay unchecked and are not quit unless the user checks them.
public struct KeepList: Equatable, Sendable {
    public private(set) var bundleIdentifiers: Set<String>
    public private(set) var displayNames: [String: String]

    public init(
        bundleIdentifiers: Set<String> = [],
        displayNames: [String: String] = [:]
    ) {
        let ids = Set(
            bundleIdentifiers.compactMap { Self.cleaned($0) }
        )
        var names: [String: String] = [:]
        for (key, value) in displayNames {
            guard let id = Self.cleaned(key), ids.contains(id) else { continue }
            guard let name = Self.cleaned(value) else { continue }
            names[id] = name
        }
        self.bundleIdentifiers = ids
        self.displayNames = names
    }

    public func contains(_ bundleIdentifier: String) -> Bool {
        guard let id = Self.cleaned(bundleIdentifier) else { return false }
        return bundleIdentifiers.contains(id)
    }

    public mutating func pin(bundleIdentifier: String, displayName: String) {
        guard let id = Self.cleaned(bundleIdentifier) else { return }
        bundleIdentifiers.insert(id)
        if let name = Self.cleaned(displayName) {
            displayNames[id] = name
        }
    }

    public mutating func unpin(bundleIdentifier: String) {
        guard let id = Self.cleaned(bundleIdentifier) else { return }
        bundleIdentifiers.remove(id)
        displayNames.removeValue(forKey: id)
    }

    private static func cleaned(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
