import XCTest

/// C-213: the privacy manifest declared only UserDefaults while the app had
/// grown to read file timestamps and the system uptime. This fails when the
/// source uses a required-reason API whose category the manifest lacks.
final class PrivacyManifestGuardTests: XCTestCase {
    private static let categories: [(category: String, reason: String, markers: [String])] = [
        ("NSPrivacyAccessedAPICategoryUserDefaults", "CA92.1", ["UserDefaults"]),
        ("NSPrivacyAccessedAPICategoryFileTimestamp", "C617.1",
         [".modificationDate", ".creationDate", "contentModificationDateKey", "creationDateKey",
          "contentModificationDate", "fstat(", "getattrlist("]),
        ("NSPrivacyAccessedAPICategorySystemBootTime", "35F9.1", ["systemUptime", "mach_absolute_time"]),
        ("NSPrivacyAccessedAPICategoryDiskSpace", "E174.1",
         ["volumeAvailableCapacity", "volumeTotalCapacity", "systemFreeSize", "systemSize", "statfs("]),
        ("NSPrivacyAccessedAPICategoryActiveKeyboards", "54BD.1", ["activeInputModes"]),
    ]

    func testEveryRequiredReasonAPIInUseIsDeclared() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let sourceRoot = root.appendingPathComponent("MOTIVO")

        let manifest = try XCTUnwrap(NSDictionary(contentsOf: sourceRoot.appendingPathComponent("PrivacyInfo.xcprivacy")))
        let declared = try XCTUnwrap(manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
        var reasons: [String: [String]] = [:]
        for entry in declared {
            let type = try XCTUnwrap(entry["NSPrivacyAccessedAPIType"] as? String)
            reasons[type] = entry["NSPrivacyAccessedAPITypeReasons"] as? [String] ?? []
        }

        var sources: [(name: String, text: String)] = []
        let files = try XCTUnwrap(FileManager.default.enumerator(at: sourceRoot, includingPropertiesForKeys: nil))
        for case let url as URL in files where url.pathExtension == "swift" {
            sources.append((url.lastPathComponent, try String(contentsOf: url, encoding: .utf8)))
        }
        XCTAssertGreaterThan(sources.count, 100, "the app's source was not found")

        for (category, reason, markers) in Self.categories {
            let user = sources.first { source in markers.contains { source.text.contains($0) } }
            if let user {
                XCTAssertEqual(reasons[category]?.contains(reason), true,
                               "\(user.name) uses \(category), which PrivacyInfo.xcprivacy does not declare with \(reason)")
            } else {
                XCTAssertNil(reasons[category], "\(category) is declared but nothing uses it")
            }
        }
    }
}
