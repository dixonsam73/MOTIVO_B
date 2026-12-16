import XCTest
@testable import Etudes

@MainActor
final class UnusedDeliveryUploadTests: XCTestCase {
    private let owner = UUID().uuidString.lowercased()

    private func upload(path: String? = nil, bucket: String = "attachments") -> ConnectedAttachmentUploadReference {
        let id = UUID()
        let file = path ?? "users/\(owner)/connected/\(id.uuidString.lowercased()).pdf"
        return .init(assetID: id, storageBucket: bucket, storagePath: file, filename: "Private title.pdf",
                     attachmentName: "Private title", mimeType: "application/pdf", byteCount: 123, pageCount: 1)
    }

    func testOnlyNewMatchingAssetsAreEligibleAndFailuresRetryForTheirOwner() async throws {
        let suite = UUID().uuidString
        let store = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let cleanup = UnusedDeliveryUploads(defaults: store)
        let file = upload()
        let other = UUID().uuidString.lowercased()
        cleanup.remember(file, owner: owner)
        cleanup.remember(file, owner: owner)
        cleanup.remember(file, owner: other)
        cleanup.remember(upload(bucket: "avatars"), owner: owner)
        cleanup.remember(upload(path: file.storagePath), owner: owner) // wrong asset ID
        cleanup.remember(upload(path: "users/\(owner)/connected/../original.pdf"), owner: owner)
        await cleanup.drain(owner: other) { _ in XCTFail(); return .success(Data()) }
        var calls = [String]()
        await cleanup.drain(owner: owner) { path in
            calls.append(path)
            return .failure(URLError(.notConnectedToInternet))
        }
        XCTAssertEqual(calls, [file.storagePath])
        let resumed = UnusedDeliveryUploads(defaults: store)
        await resumed.drain(owner: owner) { path in
            calls.append(path)
            return .success(Data())
        }
        XCTAssertEqual(calls, [file.storagePath, file.storagePath])
        await resumed.drain(owner: owner) { _ in XCTFail(); return .success(Data()) }
    }

    func testNewWorkDuringRemovalAndAlreadyMissingObject() async throws {
        let suite = UUID().uuidString
        let store = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let cleanup = UnusedDeliveryUploads(defaults: store)
        let first = upload()
        let second = upload()
        cleanup.remember(first, owner: owner)
        var calls = [String]()
        await cleanup.drain(owner: owner) { path in
            calls.append(path)
            if path == first.storagePath {
                cleanup.remember(second, owner: owner)
                await cleanup.drain(owner: owner) { _ in XCTFail(); return .success(Data()) }
                return .failure(NetworkManager.NetworkError.httpError(status: 400, body: #"{"code":"NoSuchKey"}"#))
            }
            return .success(Data())
        }
        XCTAssertEqual(calls, [first.storagePath, second.storagePath])
        await cleanup.drain(owner: owner) { _ in XCTFail(); return .success(Data()) }
    }
}
