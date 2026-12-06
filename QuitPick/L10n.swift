import Foundation

/// Keys match `Localizable.xcstrings`. The app follows the system language.
enum L10n {
    static var menuLabel: String { String(localized: "menu.label") }

    static func usedMemory(_ used: String, _ total: String) -> String {
        String(format: String(localized: "memory.usedOfTotal"), locale: .current, used, total)
    }

    static var pressureNormal: String { String(localized: "pressure.normal") }
    static var pressureWarning: String { String(localized: "pressure.warning") }
    static var pressureCritical: String { String(localized: "pressure.critical") }

    static func quitSelectedCount(_ count: Int) -> String {
        String(format: String(localized: "action.quitSelectedCount"), locale: .current, count)
    }

    static var selectAll: String { String(localized: "action.selectAll") }
    static var selectNone: String { String(localized: "action.selectNone") }
    static var keepList: String { String(localized: "action.keepList") }
    static var back: String { String(localized: "action.back") }
    static var remove: String { String(localized: "action.remove") }
    static var quitSelf: String { String(localized: "action.quitSelf") }

    static var keepBadge: String { String(localized: "keep.badge") }
    static var keepPin: String { String(localized: "keep.pin") }
    static var keepUnpin: String { String(localized: "keep.unpin") }
    static var keepExplanation: String { String(localized: "keep.explanation") }
    static var keepEmpty: String { String(localized: "keep.empty") }
    static var notRunning: String { String(localized: "keep.notRunning") }

    static var emptyRunning: String { String(localized: "empty.running") }
    static var needSelection: String { String(localized: "status.needSelection") }
    static var alreadyGone: String { String(localized: "status.alreadyGone") }
    static var footerNote: String { String(localized: "footer.note") }
    static var selectAllHelp: String { String(localized: "help.selectAll") }
    static var selectNoneHelp: String { String(localized: "help.selectNone") }
    static var quitHelp: String { String(localized: "help.quit") }
    static var unknownMemory: String { String(localized: "memory.unknown") }

    static func asked(_ count: Int) -> String {
        if count == 1 {
            return String(localized: "status.asked.one")
        }
        return String(format: String(localized: "status.asked.other"), locale: .current, count)
    }

    static func partial(_ count: Int, _ names: [String]) -> String {
        String(
            format: String(localized: "status.partial"),
            locale: .current,
            count,
            joined(names)
        )
    }

    static func failed(_ names: [String]) -> String {
        String(format: String(localized: "status.failed"), locale: .current, joined(names))
    }

    private static func joined(_ names: [String]) -> String {
        if names.count <= 3 {
            return names.joined(separator: ", ")
        }
        let head = names.prefix(3).joined(separator: ", ")
        return "\(head) +\(names.count - 3)"
    }
}
