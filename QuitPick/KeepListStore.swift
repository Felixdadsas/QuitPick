import Foundation

protocol KeepListStoring: AnyObject {
    func load() -> KeepList
    func save(_ list: KeepList)
}

final class UserDefaultsKeepListStore: KeepListStoring {
    static let idsKey = "keepList.bundleIDs"
    static let namesKey = "keepList.displayNames"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> KeepList {
        let ids = defaults.stringArray(forKey: Self.idsKey) ?? []
        let names = defaults.dictionary(forKey: Self.namesKey) as? [String: String] ?? [:]
        return KeepList(bundleIdentifiers: Set(ids), displayNames: names)
    }

    func save(_ list: KeepList) {
        defaults.set(list.bundleIdentifiers.sorted(), forKey: Self.idsKey)
        defaults.set(list.displayNames, forKey: Self.namesKey)
    }
}

final class MemoryKeepListStore: KeepListStoring {
    private var list: KeepList

    init(list: KeepList = KeepList()) {
        self.list = list
    }

    func load() -> KeepList { list }

    func save(_ list: KeepList) {
        self.list = list
    }
}
