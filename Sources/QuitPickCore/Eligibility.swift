import Foundation

public enum ActivationKind: String, Equatable, Sendable {
    /// An app that shows in the Dock and the app switcher.
    case regular
    /// Menu-bar-only and agent-style apps.
    case accessory
    /// Background processes that are not meant to be visible.
    case prohibited
    case unknown
}

public struct AppCandidate: Equatable, Sendable {
    public var bundleIdentifier: String?
    public var bundlePath: String?
    public var localizedName: String
    public var processIdentifier: Int32
    public var activation: ActivationKind
    /// Set when this process is the running QuitPick instance.
    public var isCurrentApp: Bool

    public init(
        bundleIdentifier: String?,
        bundlePath: String?,
        localizedName: String,
        processIdentifier: Int32,
        activation: ActivationKind,
        isCurrentApp: Bool = false
    ) {
        self.bundleIdentifier = bundleIdentifier
        self.bundlePath = bundlePath
        self.localizedName = localizedName
        self.processIdentifier = processIdentifier
        self.activation = activation
        self.isCurrentApp = isCurrentApp
    }
}

public enum ExclusionReason: String, Equatable, Sendable {
    case currentApp
    case notUserFacingApp
    case blockedBundleIdentifier
    case systemLocation
    case missingBundle
}

public enum Eligibility: Equatable, Sendable {
    case eligible
    case excluded(ExclusionReason)
}

/// Decides whether a running app may be shown and quit.
///
/// Only a normal, user-facing app in a user app location is eligible.
/// Finder, Dock, System Settings, loginwindow, WindowServer, and other
/// session processes are never eligible, so the app cannot offer a way
/// to end the login session.
public enum AppSafety {
    public static let ownBundleIdentifier = "app.quitpick.mac"

    /// Session-critical bundle identifiers. Comparison is case-insensitive.
    public static let blockedBundleIdentifiers: Set<String> = [
        "com.apple.finder",
        "com.apple.dock",
        "com.apple.dock.extra",
        "com.apple.systempreferences",
        "com.apple.SystemSettings",
        "com.apple.loginwindow",
        "com.apple.WindowServer",
        "com.apple.WindowManager",
        "com.apple.controlcenter",
        "com.apple.notificationcenterui",
        "com.apple.UserNotificationCenter",
        "com.apple.Spotlight",
        "com.apple.coreservices.uiagent",
        "com.apple.SecurityAgent",
        "com.apple.screencaptureui",
        "com.apple.SetupAssistant",
        "com.apple.SoftwareUpdate",
        "com.apple.talagent",
        "com.apple.TextInputMenuAgent",
        "com.apple.universalcontrol",
        "com.apple.systemuiserver",
        "com.apple.SystemUIServer",
        "com.apple.AirPlayUIAgent",
    ]

    private static let blockedLowercased: Set<String> = Set(
        blockedBundleIdentifiers.map { $0.lowercased() }
    )

    public static func eligibility(
        of app: AppCandidate,
        currentBundleIdentifier: String?
    ) -> Eligibility {
        if isThisApp(app, currentBundleIdentifier: currentBundleIdentifier) {
            return .excluded(.currentApp)
        }

        let bundleID = trimmed(app.bundleIdentifier)
        if let bundleID, blockedLowercased.contains(bundleID.lowercased()) {
            return .excluded(.blockedBundleIdentifier)
        }

        if app.activation != .regular {
            return .excluded(.notUserFacingApp)
        }

        guard bundleID != nil else {
            return .excluded(.missingBundle)
        }

        guard let rawPath = trimmed(app.bundlePath) else {
            return .excluded(.missingBundle)
        }

        let normalized = PathNormalization.normalize(rawPath)
        guard normalized.hasPrefix("/"), normalized.lowercased().hasSuffix(".app") else {
            return .excluded(.missingBundle)
        }

        guard isUserAppLocation(normalized) else {
            return .excluded(.systemLocation)
        }

        return .eligible
    }

    /// User-launchable app locations. Everything else, including
    /// `/System/Library`, `/usr`, `/bin`, and `/sbin`, is refused.
    ///
    /// `/System/Applications` is allowed on purpose: Safari, Mail, and
    /// Terminal live there, and quitting them is the same as ⌘Q.
    static func isUserAppLocation(_ path: String) -> Bool {
        let normalized = PathNormalization.normalize(path).lowercased()
        guard normalized.hasPrefix("/") else { return false }

        let prefixes = [
            "/applications/",
            "/users/",
            "/opt/",
            "/volumes/",
            "/private/var/folders/",
            "/private/tmp/",
            "/tmp/",
        ]
        if prefixes.contains(where: { normalized.hasPrefix($0) }) {
            return true
        }
        // Also matches cryptex paths that still contain System/Applications.
        return normalized.contains("/system/applications/")
    }

    private static func isThisApp(
        _ app: AppCandidate,
        currentBundleIdentifier: String?
    ) -> Bool {
        if app.isCurrentApp { return true }
        guard let bundleID = trimmed(app.bundleIdentifier)?.lowercased() else {
            return false
        }
        if bundleID == ownBundleIdentifier.lowercased() {
            return true
        }
        if let current = trimmed(currentBundleIdentifier)?.lowercased(),
           bundleID == current {
            return true
        }
        return false
    }

    private static func trimmed(_ value: String?) -> String? {
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

enum PathNormalization {
    /// Collapses duplicate slashes and `.` / `..` without touching the filesystem.
    static func normalize(_ path: String) -> String {
        let slashes = path.replacingOccurrences(of: "\\", with: "/")
        let isAbsolute = slashes.hasPrefix("/")
        let parts = slashes.split(separator: "/", omittingEmptySubsequences: true)
        var stack: [String] = []
        for part in parts {
            if part == "." { continue }
            if part == ".." {
                if !stack.isEmpty {
                    stack.removeLast()
                }
                continue
            }
            stack.append(String(part))
        }
        let joined = stack.joined(separator: "/")
        return isAbsolute ? "/" + joined : joined
    }
}
