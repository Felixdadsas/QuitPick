import XCTest
@testable import QuitPickCore

final class SelectionAndListTests: XCTestCase {
    func testDefaultsCheckUnkeptAppsAndLeaveKeptAppsUnchecked() {
        let selection = SelectionModel()
        let keep: Set<String> = ["com.apple.Terminal"]
        XCTAssertTrue(selection.isSelected(bundleIdentifier: "com.google.Chrome", keepList: keep))
        XCTAssertFalse(selection.isSelected(bundleIdentifier: "com.apple.Terminal", keepList: keep))
    }

    func testAnExplicitCheckCanIncludeAKeptAppForOneQuit() {
        var selection = SelectionModel()
        let keep: Set<String> = ["com.apple.Terminal"]
        selection.setSelected(true, bundleIdentifier: "com.apple.Terminal")
        XCTAssertTrue(selection.isSelected(bundleIdentifier: "com.apple.Terminal", keepList: keep))
        XCTAssertEqual(
            selection.selectedBundleIdentifiers(
                from: ["com.google.Chrome", "com.apple.Terminal"],
                keepList: keep
            ),
            ["com.google.Chrome", "com.apple.Terminal"]
        )
    }

    func testSelectAllSkipsTheKeepListAndSelectNoneClearsChecks() {
        var selection = SelectionModel()
        let ids = ["com.google.Chrome", "com.apple.Terminal", "com.apple.Notes"]
        let keep: Set<String> = ["com.apple.Terminal"]
        selection.setSelected(false, bundleIdentifier: "com.google.Chrome")
        selection.setSelected(true, bundleIdentifier: "com.apple.Terminal")

        selection.selectAll(bundleIdentifiers: ids)
        XCTAssertEqual(
            selection.selectedBundleIdentifiers(from: ids, keepList: keep),
            ["com.google.Chrome", "com.apple.Notes"]
        )

        selection.selectNone(bundleIdentifiers: ids)
        XCTAssertEqual(
            selection.selectedBundleIdentifiers(from: ids, keepList: keep),
            []
        )
        XCTAssertFalse(
            selection.isSelected(bundleIdentifier: "com.example.new", keepList: keep)
        )
    }

    func testSelectAllRestoresTheDefaultForANewApp() {
        var selection = SelectionModel()
        selection.selectNone(bundleIdentifiers: ["com.google.Chrome"])
        selection.selectAll(bundleIdentifiers: ["com.google.Chrome"])
        XCTAssertTrue(
            selection.isSelected(bundleIdentifier: "com.example.later", keepList: [])
        )
    }

    func testClearingAnOverrideReturnsToTheDefault() {
        var selection = SelectionModel()
        selection.setSelected(false, bundleIdentifier: "com.google.Chrome")
        selection.clearOverride(bundleIdentifier: "com.google.Chrome")
        XCTAssertTrue(selection.isSelected(bundleIdentifier: "com.google.Chrome", keepList: []))
    }

    func testPruneDropsOverridesForAppsThatDisappeared() {
        var selection = SelectionModel()
        selection.setSelected(false, bundleIdentifier: "com.google.Chrome")
        selection.setSelected(true, bundleIdentifier: "com.apple.Terminal")
        selection.prune(keeping: ["com.google.Chrome"])
        XCTAssertEqual(selection.overrides["com.google.Chrome"], false)
        XCTAssertNil(selection.overrides["com.apple.Terminal"])
    }

    func testQuitPlanCannotIncludeAnExcludedAppEvenIfItWasMarkedSelected() {
        var selection = SelectionModel()
        selection.setSelected(true, bundleIdentifier: "com.apple.finder")
        selection.setSelected(true, bundleIdentifier: "com.apple.loginwindow")
        selection.setSelected(true, bundleIdentifier: "com.apple.WindowServer")

        let processes = [
            snapshot("Finder", "com.apple.finder", "/System/Library/CoreServices/Finder.app", pid: 1),
            snapshot("loginwindow", "com.apple.loginwindow", "/System/Library/CoreServices/loginwindow.app", pid: 2),
            snapshot("WindowServer", "com.apple.WindowServer", "/System/Library/PrivateFrameworks/SkyLight.framework/Resources/WindowServer", pid: 3),
            snapshot("Dock", "com.apple.dock", "/System/Library/CoreServices/Dock.app", pid: 4, activation: .accessory),
            snapshot("Google Chrome", "com.google.Chrome", "/Applications/Google Chrome.app", pid: 5, bytes: 100),
        ]
        let rows = AppListBuilder.rows(from: processes, currentBundleIdentifier: "app.quitpick.mac")
        let plan = QuitPlan.bundleIdentifiersToQuit(
            rows: rows,
            selection: selection,
            keepList: []
        )
        XCTAssertEqual(plan, ["com.google.Chrome"])
    }

    func testKeptAppStaysOutOfThePlanUntilItIsChecked() {
        let rows = [
            row("com.google.Chrome", bytes: 100),
            row("com.apple.Terminal", bytes: 10),
        ]
        let keep: Set<String> = ["com.apple.Terminal"]
        let untouched = QuitPlan.bundleIdentifiersToQuit(
            rows: rows,
            selection: SelectionModel(),
            keepList: keep
        )
        XCTAssertEqual(untouched, ["com.google.Chrome"])

        var selection = SelectionModel()
        selection.setSelected(true, bundleIdentifier: "com.apple.Terminal")
        XCTAssertEqual(
            QuitPlan.bundleIdentifiersToQuit(rows: rows, selection: selection, keepList: keep),
            ["com.google.Chrome", "com.apple.Terminal"]
        )
    }

    func testBuilderDropsIneligibleAppsMergesMemoryAndSorts() {
        let processes = [
            snapshot("Notes", "com.apple.Notes", "/System/Applications/Notes.app", pid: 3, bytes: 50),
            snapshot("Chrome", "com.google.Chrome", "/Applications/Google Chrome.app", pid: 1, bytes: 80),
            snapshot("Chrome", "com.google.Chrome", "/Applications/Google Chrome.app", pid: 2, bytes: 20),
            snapshot("Mystery", "com.example.mystery", "/Applications/Mystery.app", pid: 4, bytes: nil),
            snapshot("Alpha", "com.example.alpha", "/Applications/Alpha.app", pid: 6, bytes: 50),
            snapshot("Finder", "com.apple.finder", "/System/Library/CoreServices/Finder.app", pid: 7, bytes: 999),
            snapshot("Agent", "com.example.agent", "/Applications/Agent.app", pid: 8, bytes: 999, activation: .accessory),
            snapshot("QuitPick", "app.quitpick.mac", "/Applications/QuitPick.app", pid: 9, bytes: 30),
            snapshot("", "com.example.blank", "/Applications/Blank.app", pid: 10, bytes: 5),
        ]
        let rows = AppListBuilder.rows(from: processes, currentBundleIdentifier: "app.quitpick.mac")
        XCTAssertEqual(
            rows.map(\.bundleIdentifier),
            [
                "com.google.Chrome",
                "com.example.alpha",
                "com.apple.Notes",
                "com.example.blank",
                "com.example.mystery",
            ]
        )
        let chrome = rows[0]
        XCTAssertEqual(chrome.processIdentifiers, [1, 2])
        XCTAssertEqual(chrome.memoryBytes, 100)
        XCTAssertEqual(rows[3].name, "com.example.blank")
        XCTAssertNil(rows[4].memoryBytes)
    }

    func testKeepListPinsUnpinsAndDropsBlankIDs() {
        var list = KeepList(
            bundleIdentifiers: [" com.example.old ", ""],
            displayNames: [
                "com.example.old": " Old ",
                "com.example.missing": "Nope",
            ]
        )
        XCTAssertEqual(list.bundleIdentifiers, ["com.example.old"])
        XCTAssertEqual(list.displayNames["com.example.old"], "Old")
        XCTAssertNil(list.displayNames["com.example.missing"])

        list.pin(bundleIdentifier: "  ", displayName: "Nope")
        list.pin(bundleIdentifier: "com.apple.Terminal", displayName: " Terminal ")
        XCTAssertTrue(list.contains(" com.apple.Terminal "))
        XCTAssertEqual(list.displayNames["com.apple.Terminal"], "Terminal")

        list.unpin(bundleIdentifier: " com.apple.Terminal ")
        XCTAssertFalse(list.contains("com.apple.Terminal"))
        XCTAssertNil(list.displayNames["com.apple.Terminal"])
    }

    private func snapshot(
        _ name: String,
        _ id: String,
        _ path: String,
        pid: Int32,
        bytes: UInt64? = nil,
        activation: ActivationKind = .regular
    ) -> ProcessSnapshot {
        ProcessSnapshot(
            candidate: AppCandidate(
                bundleIdentifier: id,
                bundlePath: path,
                localizedName: name,
                processIdentifier: pid,
                activation: activation
            ),
            memoryBytes: bytes
        )
    }

    private func row(_ id: String, bytes: UInt64) -> RunningAppRow {
        RunningAppRow(
            bundleIdentifier: id,
            name: id,
            bundlePath: "/Applications/\(id).app",
            processIdentifiers: [1],
            memoryBytes: bytes
        )
    }
}
