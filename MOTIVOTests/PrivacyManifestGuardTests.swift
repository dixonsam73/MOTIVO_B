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

    /// The collected-data declaration is the App Store label list
    /// (`docs/app-store-privacy-disclosures.md` section 1): these types, each
    /// linked, none for tracking, app functionality only. A change here is a
    /// change to the labels, which Samuel publishes.
    func testCollectedDataMatchesTheDeclaredLabels() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let manifest = try XCTUnwrap(NSDictionary(contentsOf: root.appendingPathComponent("MOTIVO/PrivacyInfo.xcprivacy")))
        XCTAssertEqual(manifest["NSPrivacyTracking"] as? Bool, false)
        let collected = try XCTUnwrap(manifest["NSPrivacyCollectedDataTypes"] as? [[String: Any]])
        let types = Set(collected.compactMap { $0["NSPrivacyCollectedDataType"] as? String })
        XCTAssertEqual(types, Set([
            "Name", "EmailAddress", "PhotosorVideos", "AudioData", "OtherUserContent",
            "EmailsOrTextMessages", "CustomerSupport", "UserID", "PurchaseHistory", "ProductInteraction",
            "OtherDataTypes",
        ].map { "NSPrivacyCollectedDataType" + $0 }))
        XCTAssertEqual(types.count, collected.count, "no type twice")
        for entry in collected {
            XCTAssertEqual(entry["NSPrivacyCollectedDataTypeLinked"] as? Bool, true)
            XCTAssertEqual(entry["NSPrivacyCollectedDataTypeTracking"] as? Bool, false)
            XCTAssertEqual(entry["NSPrivacyCollectedDataTypePurposes"] as? [String],
                           ["NSPrivacyCollectedDataTypePurposeAppFunctionality"])
        }
    }

    /// C-225. `ITSAppUsesNonExemptEncryption = NO` rests on the app doing no
    /// encryption of its own: SHA-256 hashing, and Apple's HTTPS, Keychain
    /// and CloudKit. If the app's source starts to encrypt, this fails and
    /// the declaration has to be looked at again.
    func testTheEncryptionDeclarationStillHolds() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let project = try String(contentsOf: root.appendingPathComponent("MOTIVO.xcodeproj/project.pbxproj"), encoding: .utf8)
        XCTAssertEqual(project.components(separatedBy: "INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO;").count - 1, 3,
                       "Debug, Sync Test and Release")

        let ciphers = ["AES.GCM", "ChaChaPoly", "SymmetricKey", "CCCrypt(", "SecKeyCreateEncryptedData",
                       "import CommonCrypto", "CryptoSwift", "OpenSSL", "libsodium"]
        let files = try XCTUnwrap(FileManager.default.enumerator(at: root.appendingPathComponent("MOTIVO"),
                                                                 includingPropertiesForKeys: nil))
        for case let url as URL in files where url.pathExtension == "swift" {
            let text = try String(contentsOf: url, encoding: .utf8)
            for cipher in ciphers {
                XCTAssertFalse(text.contains(cipher), "\(url.lastPathComponent) uses \(cipher)")
            }
        }
    }
}
