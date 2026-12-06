import XCTest

/// Reads the app sources and fails if a force-quit, signal, or cache-flush
/// tool shows up. The quit path has to stay a normal terminate request.
final class SourceSafetyTests: XCTestCase {
    func testSourcesDoNotOfferForceQuitOrCacheFlushing() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let patterns = [
            #"forceTerminate"#,
            #"\bSIGKILL\b"#,
            #"\bSIGTERM\b"#,
            #"\btask_for_pid\b"#,
            #"\bkillall\b"#,
            #"\bposix_kill\b"#,
            #"\bkill\s*\("#,
            #"AuthorizationExecuteWithPrivileges"#,
            #"\bsudo\b"#,
            #"\bpurge\b"#,
            #"\bosascript\b"#,
            #"\bNSTask\b"#,
            #"\bProcess\s*\("#,
        ]
        let regexes = try patterns.map {
            try NSRegularExpression(pattern: $0, options: [.caseInsensitive])
        }
        let allowedExtensions: Set<String> = ["swift", "c", "h", "m"]
        var offenders: [String] = []

        for directory in ["Sources", "QuitPick"] {
            let url = root.appendingPathComponent(directory)
            guard let files = try? FileManager.default.subpathsOfDirectory(atPath: url.path) else {
                XCTFail("Missing \(directory)")
                continue
            }
            for relative in files {
                let ext = URL(fileURLWithPath: relative).pathExtension.lowercased()
                guard allowedExtensions.contains(ext) else { continue }
                let fileURL = url.appendingPathComponent(relative)
                let text = try String(contentsOf: fileURL, encoding: .utf8)
                let range = NSRange(text.startIndex..., in: text)
                for (regex, pattern) in zip(regexes, patterns) {
                    if regex.firstMatch(in: text, options: [], range: range) != nil {
                        offenders.append("\(directory)/\(relative) matched \(pattern)")
                    }
                }
            }
        }

        XCTAssertTrue(offenders.isEmpty, offenders.joined(separator: "\n"))
    }
}
