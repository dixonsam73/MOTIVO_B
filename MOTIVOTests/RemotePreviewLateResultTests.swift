//
//  RemotePreviewLateResultTests.swift
//  MOTIVOTests
//
//  C-270: a poster that arrives after the Feed row has moved to another
//  attachment must not be drawn. The real `RemoteAttachmentPreview` is put
//  on screen, video A's poster is held back, the post changes to video B,
//  and only then is A's poster released.
//

import XCTest
import SwiftUI
import UIKit
@testable import Etudes

@MainActor
final class RemotePreviewLateResultTests: XCTestCase {

    private final class Shown: ObservableObject {
        @Published var ref: BackendSessionViewModel.BackendAttachmentRef
        @Published var updatedAt: String
        init(ref: BackendSessionViewModel.BackendAttachmentRef, updatedAt: String) {
            self.ref = ref; self.updatedAt = updatedAt
        }
    }

    private struct Host: View {
        @ObservedObject var shown: Shown
        let postID: UUID
        var body: some View {
            RemoteAttachmentPreview(ref: shown.ref, postID: postID, postUpdatedAt: shown.updatedAt)
        }
    }

    private var original: ((URL) -> UIImage?)!
    private var window: UIWindow?

    override func setUp() async throws {
        try await super.setUp()
        original = RemotePreviewCache.makeVideoPoster
    }

    override func tearDown() async throws {
        RemotePreviewCache.makeVideoPoster = original
        window?.isHidden = true
        window = nil
        try await super.tearDown()
    }

    private func solid(_ color: UIColor) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { ctx in
            color.setFill(); ctx.fill(CGRect(x: 0, y: 0, width: 40, height: 40))
        }
    }

    private func pump(_ seconds: TimeInterval = 0.05) async {
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }

    private func wait(_ what: String, until done: () -> Bool) async {
        for _ in 0..<100 where !done() { await pump() }
        XCTAssertTrue(done(), "timed out: \(what)")
    }

    /// How much of what is drawn is A's red poster and how much B's blue.
    private func drawn(_ view: UIView) -> (red: Int, blue: Int) {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(bounds: view.bounds, format: format).image { _ in
            view.drawHierarchy(in: view.bounds, afterScreenUpdates: true)
        }
        guard let cg = image.cgImage else { return (0, 0) }
        let width = cg.width, height = cg.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let ctx = CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                            space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
        var red = 0, blue = 0
        for i in stride(from: 0, to: pixels.count, by: 4) {
            let r = pixels[i], bl = pixels[i + 2]
            if r > 200, bl < 80 { red += 1 }
            if bl > 200, r < 80 { blue += 1 }
        }
        return (red, blue)
    }

    /// Shows `first`, holds its poster back, changes the row to `second`,
    /// then lets the first poster finish.
    private func runLateResult(first: BackendSessionViewModel.BackendAttachmentRef,
                               second: BackendSessionViewModel.BackendAttachmentRef,
                               postID: UUID) async throws {
        let slowURL = URL(fileURLWithPath: "/late-poster-\(postID)/slow.mp4")
        let quickURL = URL(fileURLWithPath: "/late-poster-\(postID)/quick.mp4")
        let firstKey = RemotePreviewCache.key(postID: postID, bucket: first.bucket, path: first.path, postUpdatedAt: "t1")
        let secondKey = RemotePreviewCache.key(postID: postID, bucket: second.bucket, path: second.path, postUpdatedAt: "t2")
        RemoteSignedURLCache.shared.set(firstKey, url: slowURL, ttlSeconds: 300)
        RemoteSignedURLCache.shared.set(secondKey, url: quickURL, ttlSeconds: 300)

        let release = DispatchSemaphore(value: 0)
        let finished = expectation(description: "the first poster was made")
        let red = solid(.red), blue = solid(.blue)
        RemotePreviewCache.makeVideoPoster = { url in
            if url == slowURL {
                release.wait()
                DispatchQueue.main.async { finished.fulfill() }
                return red
            }
            return url == quickURL ? blue : nil
        }

        let shown = Shown(ref: first, updatedAt: "t1")
        let controller = UIHostingController(rootView: Host(shown: shown, postID: postID))
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
                                  "the test host has no window scene to draw in")
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 200, height: 200)
        window.rootViewController = controller
        window.makeKeyAndVisible()
        self.window = window
        await pump(0.3)   // The first poster is now being made, and is held.

        // The post changes: the row is given the second attachment.
        shown.ref = second
        shown.updatedAt = "t2"
        await wait("the second poster") { RemotePreviewCache.videoPosterCache.object(forKey: secondKey as NSString) != nil }
        await pump(0.2)
        let before = drawn(controller.view)
        XCTAssertGreaterThan(before.blue, 1000, "control: the second, blue poster is drawn first")
        XCTAssertEqual(before.red, 0)

        // The first poster arrives late.
        release.signal()
        await fulfillment(of: [finished], timeout: 5)
        await pump(0.4)

        let after = drawn(controller.view)
        XCTAssertGreaterThan(after.blue, 1000, "the second poster is still the one drawn")
        XCTAssertEqual(after.red, 0, "the late poster must not be drawn")
        XCTAssertNotNil(RemotePreviewCache.videoPosterCache.object(forKey: firstKey as NSString),
                        "the late poster is still cached under its own key")
    }

    /// Two shared videos; A is made private and B starred while A loads.
    func testALatePosterForTheOldVideoDoesNotReplaceTheNewOne() async throws {
        let postID = UUID()
        try await runLateResult(
            first: .init(kind: .video, path: "users/u/\(postID)/a.mp4", isThumbnail: true),
            second: .init(kind: .video, path: "users/u/\(postID)/b.mp4", isThumbnail: true),
            postID: postID)
    }

    /// The same video, republished: the earlier edit's poster arrives late.
    func testALatePosterForAnEarlierEditOfTheSameVideoIsNotDrawn() async throws {
        let postID = UUID()
        let video = BackendSessionViewModel.BackendAttachmentRef(kind: .video, path: "users/u/\(postID)/a.mp4")
        try await runLateResult(first: video, second: video, postID: postID)
    }
}
