import XCTest
@testable import QuitPickCore

final class EligibilityTests: XCTestCase {
    private let currentBundle = "app.quitpick.mac"

    func testRequiredSessionProcessesAreBlocked() {
        let required = [
            "com.apple.finder",
            "com.apple.dock",
            "com.apple.systempreferences",
            "com.apple.SystemSettings",
            "com.apple.loginwindow",
            "com.apple.WindowServer",
        ]
        for id in required {
            XCTAssertTrue(
                AppSafety.blockedBundleIdentifiers.contains(id),
                id
            )
        }
    }

    func testNamedSessionProcessesAreNeverEligible() {
        let cases: [(String, String, String)] = [
            ("Finder", "com.apple.finder", "/System/Library/CoreServices/Finder.app"),
            ("Dock", "com.apple.dock", "/System/Library/CoreServices/Dock.app"),
            ("System Settings", "com.apple.SystemSettings", "/System/Applications/System Settings.app"),
            ("System Preferences", "com.apple.systempreferences", "/System/Applications/System Preferences.app"),
            ("loginwindow", "com.apple.loginwindow", "/System/Library/CoreServices/loginwindow.app"),
            ("WindowServer", "com.apple.WindowServer", "/System/Library/PrivateFrameworks/SkyLight.framework/Resources/WindowServer"),
            ("Control Center", "com.apple.controlcenter", "/System/Library/CoreServices/ControlCenter.app"),
        ]
        for (name, id, path) in cases {
            let app = make(name, id: id, path: path)
            XCTAssertEqual(
                AppSafety.eligibility(of: app, currentBundleIdentifier: currentBundle),
                .excluded(.blockedBundleIdentifier),
                name
            )
        }
    }

    func testBlockedBundleIdentifierIgnoresCase() {
        let app = make(
            "Finder",
            id: "COM.APPLE.FINDER",
            path: "/Applications/Finder.app"
        )
        XCTAssertEqual(
            AppSafety.eligibility(of: app, currentBundleIdentifier: currentBundle),
            .excluded(.blockedBundleIdentifier)
        )
    }

    func testSystemInternalLocationsAreExcludedEvenWithACustomBundleID() {
        let paths = [
            "/System/Library/CoreServices/Evil.app",
            "/usr/libexec/Evil.app",
            "/bin/Evil.app",
            "/sbin/Evil.app",
            "/Library/Apple/System/Library/CoreServices/Evil.app",
            "/Library/SystemExtensions/Evil.app",
            "/Library/PrivilegedHelperTools/Helper.app",
            "/private/var/db/Evil.app",
            "/Applications/../System/Library/CoreServices/Finder.app",
            "/Users/felix/../../System/Library/CoreServices/Dock.app",
        ]
        for path in paths {
            let app = make("Evil", id: "com.example.evil", path: path)
            XCTAssertEqual(
                AppSafety.eligibility(of: app, currentBundleIdentifier: currentBundle),
                .excluded(.systemLocation),
                path
            )
        }
    }

    func testUserLaunchableAppsAreEligible() {
        let cases: [(String, String, String)] = [
            ("Google Chrome", "com.google.Chrome", "/Applications/Google Chrome.app"),
            ("Safari", "com.apple.Safari", "/System/Applications/Safari.app"),
            ("Terminal", "com.apple.Terminal", "/System/Applications/Utilities/Terminal.app"),
            ("Mail", "com.apple.mail", "/System/Applications/Mail.app"),
            ("Activity Monitor", "com.apple.ActivityMonitor", "/Applications/Utilities/Activity Monitor.app"),
            ("Firefox", "org.mozilla.firefox", "/opt/homebrew/Caskroom/firefox/120/Firefox.app"),
            ("Download", "com.example.demo", "/Users/felix/Downloads/Demo App.app"),
            (
                "Translocated",
                "com.example.translocated",
                "/private/var/folders/ab/cd/T/AppTranslocation/xyz/d/Demo.app"
            ),
            (
                "Safari cryptex",
                "com.apple.Safari",
                "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app"
            ),
            ("Disk image", "com.example.disk", "/Volumes/Demo/Demo.app"),
            ("Temp build", "com.example.tmp", "/tmp/Demo.app"),
        ]
        for (name, id, path) in cases {
            let app = make(name, id: id, path: path, pid: 42)
            XCTAssertEqual(
                AppSafety.eligibility(of: app, currentBundleIdentifier: currentBundle),
                .eligible,
                path
            )
        }
    }

    func testSystemSettingsWouldBeAllowedByPathButTheBundleIDStopsIt() {
        let spoofed = make(
            "Not Really Settings",
            id: "com.example.not-settings",
            path: "/System/Applications/System Settings.app"
        )
        XCTAssertEqual(
            AppSafety.eligibility(of: spoofed, currentBundleIdentifier: currentBundle),
            .eligible
        )

        let real = make(
            "System Settings",
            id: "com.apple.SystemSettings",
            path: "/System/Applications/System Settings.app"
        )
        XCTAssertEqual(
            AppSafety.eligibility(of: real, currentBundleIdentifier: currentBundle),
            .excluded(.blockedBundleIdentifier)
        )
    }

    func testAccessoryAndProhibitedAppsAreExcluded() {
        let accessory = make(
            "Menu Helper",
            id: "com.example.helper",
            path: "/Applications/Helper.app",
            activation: .accessory
        )
        let prohibited = make(
            "Agent",
            id: "com.example.agent",
            path: "/Applications/Agent.app",
            activation: .prohibited
        )
        XCTAssertEqual(
            AppSafety.eligibility(of: accessory, currentBundleIdentifier: currentBundle),
            .excluded(.notUserFacingApp)
        )
        XCTAssertEqual(
            AppSafety.eligibility(of: prohibited, currentBundleIdentifier: currentBundle),
            .excluded(.notUserFacingApp)
        )
    }

    func testABlockedBundleIDIsExcludedBeforeActivationIsConsidered() {
        let dock = make(
            "Dock",
            id: "com.apple.dock",
            path: "/System/Library/CoreServices/Dock.app",
            activation: .accessory
        )
        XCTAssertEqual(
            AppSafety.eligibility(of: dock, currentBundleIdentifier: currentBundle),
            .excluded(.blockedBundleIdentifier)
        )
    }

    func testMissingIdentityIsExcluded() {
        let noID = make("Nameless", id: nil, path: "/Applications/Nameless.app")
        let noPath = make("No Path", id: "com.example.app", path: nil)
        let notAnApp = make("Binary", id: "com.example.bin", path: "/Users/felix/bin/tool")
        let relative = make("Relative", id: "com.example.rel", path: "Demo.app")
        XCTAssertEqual(
            AppSafety.eligibility(of: noID, currentBundleIdentifier: currentBundle),
            .excluded(.missingBundle)
        )
        XCTAssertEqual(
            AppSafety.eligibility(of: noPath, currentBundleIdentifier: currentBundle),
            .excluded(.missingBundle)
        )
        XCTAssertEqual(
            AppSafety.eligibility(of: notAnApp, currentBundleIdentifier: currentBundle),
            .excluded(.missingBundle)
        )
        XCTAssertEqual(
            AppSafety.eligibility(of: relative, currentBundleIdentifier: currentBundle),
            .excluded(.missingBundle)
        )
    }

    func testThisAppIsNeverEligible() {
        let standard = make(
            "QuitPick",
            id: AppSafety.ownBundleIdentifier,
            path: "/Applications/QuitPick.app"
        )
        let renamed = make(
            "QuitPick",
            id: "com.example.quitpick",
            path: "/Applications/QuitPick.app"
        )
        let flagged = make(
            "Other",
            id: "com.example.other",
            path: "/Applications/Other.app",
            isCurrent: true
        )
        XCTAssertEqual(
            AppSafety.eligibility(of: standard, currentBundleIdentifier: nil),
            .excluded(.currentApp)
        )
        XCTAssertEqual(
            AppSafety.eligibility(of: renamed, currentBundleIdentifier: "com.example.quitpick"),
            .excluded(.currentApp)
        )
        XCTAssertEqual(
            AppSafety.eligibility(of: flagged, currentBundleIdentifier: currentBundle),
            .excluded(.currentApp)
        )
    }

    private func make(
        _ name: String,
        id: String?,
        path: String?,
        activation: ActivationKind = .regular,
        pid: Int32 = 10,
        isCurrent: Bool = false
    ) -> AppCandidate {
        AppCandidate(
            bundleIdentifier: id,
            bundlePath: path,
            localizedName: name,
            processIdentifier: pid,
            activation: activation,
            isCurrentApp: isCurrent
        )
    }
}
